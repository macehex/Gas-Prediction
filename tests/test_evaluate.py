"""Unit tests for statistical evaluation, Diebold-Mariano, Block Bootstrap, Holm, and Probabilistic metrics."""

import numpy as np
import pytest

from src.evaluate import (
    block_bootstrap_ci,
    diebold_mariano_test,
    holm_bonferroni,
    interval_coverage,
    mae,
    pesaran_timmermann_test,
    pinball_loss,
    rmse,
    smape,
)


def test_point_metrics_exact_values():
    y = np.array([2.0, 4.0, 6.0])
    p = np.array([2.5, 3.5, 6.0])
    assert mae(y, p) == pytest.approx(1.0 / 3.0)
    assert rmse(y, p) == pytest.approx(np.sqrt(0.5 / 3.0))
    assert smape(y, y) == pytest.approx(0.0)


def test_pinball_loss_median_equals_half_mae():
    y = np.array([1.0, 3.0, 5.0, 7.0])
    p = np.array([2.0, 2.0, 6.0, 6.0])
    assert pinball_loss(y, p, 0.5) == pytest.approx(0.5 * mae(y, p))


def test_pinball_loss_asymmetry():
    y = np.array([10.0])
    # Under-predicting by 2 penalized 0.9*2=1.8 at q=0.9 vs 0.1*2=0.2 at q=0.1
    assert pinball_loss(y, np.array([8.0]), 0.9) == pytest.approx(1.8)
    assert pinball_loss(y, np.array([8.0]), 0.1) == pytest.approx(0.2)


def test_interval_coverage():
    y = np.array([1.0, 2.0, 3.0, 4.0])
    lo = np.array([0.5, 2.5, 2.5, 3.5])
    hi = np.array([1.5, 3.0, 3.5, 4.5])
    assert interval_coverage(y, lo, hi) == pytest.approx(0.75)


def test_block_bootstrap_ci_brackets_mean_and_is_reproducible():
    rng = np.random.default_rng(1)
    d = rng.normal(loc=0.5, scale=0.2, size=120)
    lo1, hi1 = block_bootstrap_ci(d, block_size=6, n_boot=2000, seed=42)
    lo2, hi2 = block_bootstrap_ci(d, block_size=6, n_boot=2000, seed=42)
    assert lo1 == lo2 and hi1 == hi2
    assert lo1 < d.mean() < hi1
    assert lo1 > 0.0


def test_diebold_mariano_detects_clear_improvement():
    rng = np.random.default_rng(10)
    e_bench = rng.normal(0, 1.0, size=200)
    e_model = e_bench * 0.5  # strictly half the error
    dm, p, gain = diebold_mariano_test(e_model, e_bench, loss="abs")
    assert dm > 3.0
    assert p < 0.01
    assert gain > 0.0


def test_diebold_mariano_identical_errors_returns_zero():
    e = np.array([0.1, -0.2, 0.3, -0.1, 0.2, -0.3])
    dm, p, gain = diebold_mariano_test(e, e, loss="abs")
    assert dm == 0.0
    assert p == 1.0
    assert gain == 0.0


def test_pesaran_timmermann_perfect_and_random():
    yt = np.array([0.1, -0.2, 0.3, -0.1, 0.2, -0.3] * 15)
    acc, pt, p = pesaran_timmermann_test(yt, yt)
    assert acc == pytest.approx(1.0)
    assert pt > 5.0
    assert p < 1e-6

    # Constant positive prediction has zero skill above base rate
    acc_c, pt_c, p_c = pesaran_timmermann_test(yt, np.ones_like(yt))
    assert acc_c == pytest.approx(0.5)
    assert p_c >= 0.4


def test_holm_bonferroni_exact_hand_calculation():
    p_vals = np.array([0.01, 0.04, 0.03, 0.005])
    # Sorted: 0.005 (*4=0.02), 0.01 (*3=0.03), 0.03 (*2=0.06), 0.04 (*1=0.04 -> max 0.06)
    adj = holm_bonferroni(p_vals)
    expected = np.array([0.03, 0.06, 0.06, 0.02])
    assert np.allclose(adj, expected)


def test_holm_bonferroni_preserves_nans():
    p_vals = np.array([np.nan, 0.01, 0.04])
    adj = holm_bonferroni(p_vals)
    assert np.isnan(adj[0])
    assert adj[1] == pytest.approx(0.02)
    assert adj[2] == pytest.approx(0.04)


def test_real_data_pipeline_artifacts_integrity():
    """Verify live cleaned outputs satisfy schema, zero negative gas, and point-in-time invariants."""
    import os, json, pandas as pd
    assert os.path.exists("data/raw/manifest.json")
    with open("data/raw/manifest.json", encoding="utf-8") as f:
        m = json.load(f)
    assert m["total_rows"] > 300000
    assert m["total_series"] >= 30

    daily = pd.read_csv("data/processed/daily.csv", index_col="date", parse_dates=True)
    monthly = pd.read_csv("data/processed/monthly.csv", index_col="date", parse_dates=True)

    # Henry Hub gas must always be strictly positive
    assert (daily["gas"].dropna() > 0).all()
    assert (monthly["gas"].dropna() > 0).all()
    # WTI April 20, 2020 negative price must be preserved
    assert daily.loc["2020-04-20", "wti"] < -30.0
    # NOAA HDD/CDD must be non-negative
    assert (daily["us_hdd"].dropna() >= 0).all()
    assert (daily["us_cdd"].dropna() >= 0).all()
    # Monthly table must have no duplicate dates and be strictly monotonic increasing
    assert monthly.index.is_monotonic_increasing
    assert not monthly.index.duplicated().any()
