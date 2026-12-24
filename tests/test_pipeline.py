"""Comprehensive unit & anti-leakage test suite for the Gas-Prediction pipeline."""

import numpy as np
import pandas as pd
import pytest

from src.clean import (
    PUBLICATION_LAGS,
    cross_check,
    find_extreme_moves,
    investigate_gas_gaps,
    label_one_series,
    label_rows,
    make_audit,
    make_monthly,
)
from src.features import GROUPS, build_features, causal_seasonal_anomaly, log_return
from src.gru_numpy import NumPyGRURegressor, huber_loss_and_grad, run_gradient_check


# ---------------------------------------------------------------------------
# 1. Data cleaning & audit status tests
# ---------------------------------------------------------------------------

def _raw_series(series_name, rows, source="fred"):
    return pd.DataFrame([
        {"source": source, "series_id": series_name.upper(), "series": series_name, "date": d, "value": v}
        for d, v in rows
    ])


def test_label_keeps_valid_positive_gas():
    df = _raw_series("gas", [("2020-01-02", "2.15"), ("2020-01-03", "2.20")])
    out = label_one_series(df)
    assert (out["status"] == "kept").all()


def test_label_rejects_impossible_non_positive_gas():
    df = _raw_series("gas", [("2020-01-02", "2.15"), ("2020-01-03", "0"), ("2020-01-04", "-1.5"), ("2020-01-05", "2.30")])
    out = label_one_series(df)
    assert list(out["status"]) == ["kept", "impossible_price", "impossible_price", "kept"]


def test_label_preserves_negative_wti_april_2020():
    df = _raw_series("wti", [("2020-04-17", "18.31"), ("2020-04-20", "-36.98"), ("2020-04-21", "8.91")])
    out = label_one_series(df)
    assert (out["status"] == "kept").all()
    assert out.loc[out["date"] == pd.Timestamp("2020-04-20"), "value"].iloc[0] == pytest.approx(-36.98)


def test_label_allows_zero_cdd_rejects_negative_cdd():
    df = _raw_series("us_cdd", [("2020-01-01", "0"), ("2020-02-01", "-5"), ("2020-07-01", "350")], source="noaa")
    out = label_one_series(df)
    assert list(out["status"]) == ["kept", "impossible_negative", "kept"]


def test_label_detects_bad_date_empty_nan_duplicate_and_outside_range():
    df = _raw_series("gas", [
        ("2019-12-31", ""),          # outside_series_range (before first valid date)
        ("2020-01-02", "2.10"),      # kept
        ("2020-01-02", "2.12"),      # duplicate
        ("2020-01-03", "."),         # empty_holiday_or_missing
        ("2020-01-04", "abc"),       # not_a_number
        ("not-a-date", "2.15"),      # bad_date
        ("2020-01-06", "2.25"),      # kept
        ("2020-01-07", ""),          # outside_series_range (after last valid date)
    ])
    out = label_one_series(df)
    assert list(out["status"]) == [
        "outside_series_range",
        "kept",
        "duplicate",
        "empty_holiday_or_missing",
        "not_a_number",
        "bad_date",
        "kept",
        "outside_series_range",
    ]


def test_label_rows_isolates_groups_independently():
    df = pd.concat([
        _raw_series("gas", [("2020-01-01", "2.0"), ("2020-01-02", "-1.0")]),
        _raw_series("wti", [("2020-01-01", "60.0"), ("2020-01-02", "-36.98")]),
    ], ignore_index=True)
    out = label_rows(df)
    gas_st = out[out["series"] == "gas"]["status"].tolist()
    wti_st = out[out["series"] == "wti"]["status"].tolist()
    assert gas_st == ["kept", "impossible_price"]
    assert wti_st == ["kept", "kept"]


def test_make_audit_computes_bounds_and_gaps():
    kept = label_rows(_raw_series("gas", [("2020-01-01", "2.0"), ("2020-01-02", "3.0"), ("2020-01-12", "2.5")]))
    kept = kept[kept["status"] == "kept"]
    audit = make_audit(kept)
    assert audit.loc[0, "rows"] == 3
    assert audit.loc[0, "min"] == 2.0
    assert audit.loc[0, "max"] == 3.0
    assert audit.loc[0, "longest_gap_days"] == 10.0


def test_investigate_gas_gaps_finds_large_gaps():
    idx = pd.to_datetime(["2020-01-01", "2020-01-02", "2020-01-20", "2020-01-21"])
    daily = pd.DataFrame({"gas": [2.0, 2.1, 2.5, 2.4]}, index=idx)
    gaps = investigate_gas_gaps(daily, min_gap_days=7)
    assert len(gaps) == 1
    assert gaps.loc[0, "gap_days"] == 18


def test_find_extreme_moves_flags_shock_without_removing():
    idx = pd.date_range("2020-01-01", periods=100, freq="B")
    rng = np.random.default_rng(0)
    prices = 3.0 + rng.normal(0, 0.02, size=100)
    prices[80] = 6.0  # +100% shock
    daily = pd.DataFrame({"gas": prices}, index=idx)
    ext = find_extreme_moves(daily)
    assert len(ext) >= 1
    assert pd.Timestamp(ext["date"].iloc[0]) == idx[80]
    assert len(daily) == 100


def test_cross_check_computes_high_correlation_and_median_diff():
    dates = [f"2020-01-{d:02d}" for d in range(1, 21)]
    vals_a = [f"{2.0 + 0.05 * i:.3f}" for i in range(20)]
    vals_b = [f"{(2.0 + 0.05 * i) * 1.02:.3f}" for i in range(20)]
    raw = pd.concat([
        _raw_series("gas", list(zip(dates, vals_a)), source="fred"),
        _raw_series("gas_futures", list(zip(dates, vals_b)), source="yahoo"),
    ], ignore_index=True)
    kept = label_rows(raw)
    kept = kept[kept["status"] == "kept"]
    cc = cross_check(kept)
    assert len(cc) == 1
    assert cc.loc[0, "correlation"] == pytest.approx(1.0, abs=1e-6)
    assert cc.loc[0, "median_diff_pct"] == pytest.approx(100.0 * (1 - 1 / 1.02), abs=0.05)


# ---------------------------------------------------------------------------
# 2. Point-in-time & Anti-Leakage tests
# ---------------------------------------------------------------------------

def _synthetic_daily(n_months=96):
    dates = pd.date_range("2015-01-01", periods=n_months * 22, freq="B")
    rng = np.random.default_rng(42)
    df = pd.DataFrame(index=dates)
    for col, base in [
        ("gas", 3.5), ("gas_futures", 3.6), ("wti", 65.0), ("brent", 70.0),
        ("gasoline", 2.8), ("eu_gas", 10.0), ("gas_dist", 100.0),
        ("fed_funds", 2.5), ("prime_rate", 5.5), ("yield_1y", 2.8), ("yield_10y", 3.5),
        ("breakeven_5y", 2.1), ("breakeven_10y", 2.2), ("cpi", 260.0), ("unemployment", 4.5),
        ("gdp", 22000.0), ("sp500", 3500.0), ("nasdaq", 11000.0), ("dow", 30000.0),
        ("ftse", 7200.0), ("dax", 14000.0), ("nikkei", 25000.0),
        ("vix", 18.0), ("usd_index", 115.0), ("us_hdd", 300.0), ("us_cdd", 120.0), ("us_tavg", 55.0),
    ]:
        noise = rng.normal(0, 0.01 * base, size=len(dates))
        df[col] = np.maximum(0.5, base + np.cumsum(noise * 0.05))
    return df


def test_publication_lags_shift_macro_and_weather_forward():
    daily = _synthetic_daily(48)
    dl = daily.index[-1] + pd.Timedelta(days=40)
    m_pit = make_monthly(daily, dl, apply_publication_lags=True)
    m_raw = make_monthly(daily, dl, apply_publication_lags=False)
    for col, lag in PUBLICATION_LAGS.items():
        if col == "gdp":
            assert m_pit[col].iloc[10] == pytest.approx(m_raw[col].iloc[10 - lag])
        else:
            assert m_pit[col].iloc[10] == pytest.approx(m_raw[col].iloc[10 - lag])


def test_make_monthly_strictly_no_future_leakage():
    """Perturbing daily values in month t+1 must not alter ANY column of monthly at <= t."""
    daily_base = _synthetic_daily(48)
    dl = daily_base.index[-1] + pd.Timedelta(days=40)
    m_base = make_monthly(daily_base, dl, apply_publication_lags=True)

    cutoff = m_base.index[30]
    daily_pert = daily_base.copy()
    daily_pert.loc[daily_pert.index > cutoff, :] *= 2.5
    m_pert = make_monthly(daily_pert, dl, apply_publication_lags=True)

    pd.testing.assert_frame_equal(
        m_base.loc[:cutoff],
        m_pert.loc[:cutoff],
        check_exact=False,
        rtol=1e-12,
    )


def test_make_monthly_drops_unfinished_current_month():
    daily = _synthetic_daily(24)
    mid_month = daily.index[-1] - pd.Timedelta(days=5)
    m = make_monthly(daily, mid_month, apply_publication_lags=True)
    assert (m.index < mid_month).all()


# ---------------------------------------------------------------------------
# 3. Feature engineering & causal anomaly tests
# ---------------------------------------------------------------------------

def test_build_features_contains_all_five_groups():
    daily = _synthetic_daily(96)
    m = make_monthly(daily, daily.index[-1] + pd.Timedelta(days=40))
    feats = build_features(m)
    expected_cols = [c for cols in GROUPS.values() for c in cols]
    assert set(expected_cols).issubset(set(feats.columns))
    assert len(expected_cols) == 41


def test_build_features_strictly_no_future_leakage():
    """Perturbing monthly data after month t must NEVER alter features at <= t."""
    daily = _synthetic_daily(96)
    m_base = make_monthly(daily, daily.index[-1] + pd.Timedelta(days=40))
    f_base = build_features(m_base)

    cutoff = m_base.index[65]
    m_pert = m_base.copy()
    m_pert.loc[m_pert.index > cutoff, :] *= 3.0
    f_pert = build_features(m_pert)

    pd.testing.assert_frame_equal(
        f_base.loc[:cutoff],
        f_pert.loc[:cutoff],
        check_exact=False,
        rtol=1e-12,
    )


def test_causal_seasonal_anomaly_only_uses_past_same_month():
    idx = pd.date_range("2010-01-31", periods=72, freq="ME")
    s = pd.Series(np.arange(1.0, 73.0), index=idx)
    anom = causal_seasonal_anomaly(s, window_years=5, min_years=3)
    # First 3 years should be NaN because < min_years prior observations of same month
    assert anom.iloc[:36].isna().all()
    # Year 4 Jan (idx 36, val=37) minus mean of Years 1..3 Jan (1, 13, 25 -> mean 13) = 24
    assert anom.iloc[36] == pytest.approx(37.0 - 13.0)


def test_cyclical_month_encoding_december_january_distance():
    daily = _synthetic_daily(24)
    m = make_monthly(daily, daily.index[-1] + pd.Timedelta(days=40))
    feats = build_features(m)
    dec = feats[feats.index.month == 12][["month_sin", "month_cos"]].iloc[0].to_numpy()
    jan = feats[feats.index.month == 1][["month_sin", "month_cos"]].iloc[0].to_numpy()
    feb = feats[feats.index.month == 2][["month_sin", "month_cos"]].iloc[0].to_numpy()
    assert np.linalg.norm(dec - jan) == pytest.approx(np.linalg.norm(jan - feb), abs=1e-12)


def test_log_return_symmetry_and_non_positive_safety():
    s = pd.Series([2.0, 4.0, 2.0, -5.0, 2.0])
    lr = log_return(s, 1)
    assert lr.iloc[1] == pytest.approx(-lr.iloc[2], abs=1e-12)
    assert np.isnan(lr.iloc[3])


# ---------------------------------------------------------------------------
# 4. NumPy GRU BPTT & mathematical verification tests
# ---------------------------------------------------------------------------

def test_huber_loss_matches_mse_near_zero_and_linear_in_tails():
    y_true = np.array([0.0, 0.0])
    y_small = np.array([0.05, -0.05])
    loss_s, grad_s = huber_loss_and_grad(y_small, y_true, delta=0.2)
    assert loss_s == pytest.approx(0.5 * 0.05 ** 2)
    assert np.allclose(grad_s, y_small / 2.0)

    y_big = np.array([2.0, -2.0])
    _, grad_b = huber_loss_and_grad(y_big, y_true, delta=0.2)
    assert np.allclose(grad_b, np.array([0.2, -0.2]) / 2.0)


def test_numpy_gru_bptt_numerical_gradient_check():
    """All 9 analytical BPTT gradient tensors must match finite differences within < 1e-6."""
    errors = run_gradient_check(eps=1e-5, seed=42)
    assert len(errors) == 9
    for name, rel_err in errors.items():
        assert rel_err < 1e-6, f"Gradient check failed for {name}: rel_err={rel_err:.2e}"


def test_numpy_gru_trains_and_reduces_loss_deterministically():
    rng = np.random.default_rng(7)
    X = rng.normal(size=(80, 6, 4))
    y = 0.4 * X[:, -1, 0] - 0.3 * X[:, -2, 1] + rng.normal(0, 0.05, size=80)

    m1 = NumPyGRURegressor(input_dim=4, hidden_dim=8, epochs=40, seed=42).fit(X, y)
    m2 = NumPyGRURegressor(input_dim=4, hidden_dim=8, epochs=40, seed=42).fit(X, y)

    p1 = m1.predict(X)
    p2 = m2.predict(X)
    assert np.allclose(p1, p2)
    assert m1.history_["train_loss"][-1] < m1.history_["train_loss"][0]
