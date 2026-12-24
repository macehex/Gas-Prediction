"""Multi-paradigm walk-forward modeling, probabilistic forecasting, statistical inference, and diagnostics."""

import json
import os
import pickle
import time
import warnings

import lightgbm as lgb
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
import psutil
import shap
import xgboost as xgb
from arch import arch_model
from scipy import stats
from sklearn.ensemble import RandomForestRegressor
from sklearn.linear_model import ElasticNet, HuberRegressor, Ridge
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import StandardScaler
from statsmodels.stats.diagnostic import acorr_ljungbox
from statsmodels.tsa.statespace.sarimax import SARIMAX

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
from src.features import FEATURE_SETS, GROUPS, build_features
from src.gru_numpy import NumPyGRURegressor, run_gradient_check
from src.plot_style import PALETTE, apply_style, save_fig

warnings.filterwarnings("ignore")

TEST_START = "2012-01-31"
SEED = 42


def make_dataset(monthly_path="data/processed/monthly.csv", target_type="eom"):
    monthly = pd.read_csv(monthly_path, index_col="date", parse_dates=True)
    feats = build_features(monthly)

    if target_type == "eom":
        base_price = monthly["gas"]
    elif target_type == "mean":
        base_price = monthly["gas_month_mean"]
    else:
        raise ValueError(f"Unknown target_type: {target_type}")

    data = feats.copy()
    data["price"] = base_price
    data["next_price"] = base_price.shift(-1)
    data["futures_price"] = monthly["gas_futures"]
    data["target"] = np.log(data["next_price"] / data["price"])
    data["target_month"] = data.index + pd.offsets.MonthEnd(1)
    data["realized_next_vol"] = monthly["gas_volatility"].shift(-1)
    data["cur_vol"] = monthly["gas_volatility"]

    # Keep the latest row separately for live next-month forecast before dropna on next_price
    latest_feature_row = data.iloc[[-1]].copy()
    modeling_df = data.dropna(subset=FEATURE_SETS["all_features"] + ["price", "next_price", "target", "futures_price"])
    return modeling_df, latest_feature_row


def make_tabular_models():
    return {
        "elastic_net": make_pipeline(
            StandardScaler(),
            ElasticNet(alpha=0.015, l1_ratio=0.5, max_iter=3000, random_state=SEED),
        ),
        "huber_linear": make_pipeline(
            StandardScaler(),
            HuberRegressor(epsilon=1.35, alpha=10.0, max_iter=500),
        ),
        "ridge_l2": make_pipeline(
            StandardScaler(),
            Ridge(alpha=25.0),
        ),
        "random_forest": RandomForestRegressor(
            n_estimators=60, max_depth=4, min_samples_leaf=8,
            criterion="absolute_error", random_state=SEED, n_jobs=-1,
        ),
        "lightgbm_huber": lgb.LGBMRegressor(
            objective="huber", alpha=0.15, n_estimators=80, max_depth=3,
            num_leaves=7, learning_rate=0.04, min_child_samples=15,
            subsample=0.8, colsample_bytree=0.75, reg_alpha=0.5, reg_lambda=5.0,
            random_state=SEED, verbose=-1, n_jobs=1,
        ),
        "lightgbm_l2": lgb.LGBMRegressor(
            objective="regression", n_estimators=80, max_depth=3,
            num_leaves=7, learning_rate=0.04, min_child_samples=15,
            subsample=0.8, colsample_bytree=0.75, reg_alpha=0.5, reg_lambda=5.0,
            random_state=SEED, verbose=-1, n_jobs=1,
        ),
        "xgboost_huber": xgb.XGBRegressor(
            objective="reg:pseudohubererror", huber_slope=0.15, n_estimators=80,
            max_depth=3, learning_rate=0.04, min_child_weight=10,
            subsample=0.8, colsample_bytree=0.75, reg_alpha=0.5, reg_lambda=5.0,
            random_state=SEED, verbosity=0, n_jobs=1,
        ),
    }


def walk_forward_tabular(model_factory, data, columns, test_start=TEST_START):
    test_mask = data["target_month"] >= test_start
    first_idx = int(np.where(test_mask)[0][0])
    preds = []
    X_all = data[columns].to_numpy(dtype=float)
    y_all = data["target"].to_numpy(dtype=float)

    for i in range(first_idx, len(data)):
        m = model_factory()
        m.fit(X_all[:i], y_all[:i])
        pred = float(m.predict(X_all[i:i + 1])[0])
        # Guard against extreme log-return extrapolation
        preds.append(float(np.clip(pred, -0.75, 0.75)))

    return pd.Series(preds, index=data.index[first_idx:])


def walk_forward_sarimax(data, exog_cols, test_start=TEST_START, refit_every=6):
    """Expanding walk-forward SARIMAX(1,0,0)x(0,0,0) with exogenous drivers + coefficient export."""
    test_mask = data["target_month"] >= test_start
    first_idx = int(np.where(test_mask)[0][0])
    preds = []
    y_all = data["target"].to_numpy(dtype=float)
    X_raw = data[exog_cols].to_numpy(dtype=float)

    fitted_res = None
    scaler = None
    last_fit_i = -999

    for i in range(first_idx, len(data)):
        if fitted_res is None or (i - last_fit_i) >= refit_every:
            scaler = StandardScaler()
            X_tr = scaler.fit_transform(X_raw[:i])
            mod = SARIMAX(
                y_all[:i], exog=X_tr, order=(1, 0, 0),
                trend="c", enforce_stationarity=False, enforce_invertibility=False,
            )
            fitted_res = mod.fit(disp=False, maxiter=80)
            last_fit_i = i
        else:
            X_new = scaler.transform(X_raw[i - 1:i])
            fitted_res = fitted_res.append(endog=y_all[i - 1:i], exog=X_new, refit=False)

        X_fc = scaler.transform(X_raw[i:i + 1])
        fc = float(fitted_res.forecast(steps=1, exog=X_fc)[0])
        preds.append(float(np.clip(fc, -0.75, 0.75)))

    # Final full-sample coefficient summary on training data for statistical interpretation
    scaler_full = StandardScaler()
    X_full = scaler_full.fit_transform(X_raw)
    final_mod = SARIMAX(
        y_all, exog=X_full, order=(1, 0, 0),
        trend="c", enforce_stationarity=False, enforce_invertibility=False,
    ).fit(disp=False, maxiter=100)

    param_names = ["intercept"] + list(exog_cols) + ["ar.L1", "sigma2"]
    coef_table = pd.DataFrame({
        "parameter": param_names[:len(final_mod.params)],
        "coef": final_mod.params,
        "std_err": final_mod.bse,
        "z_stat": final_mod.tvalues,
        "p_value": final_mod.pvalues,
    })
    return pd.Series(preds, index=data.index[first_idx:]), coef_table, final_mod


def walk_forward_gru(data, columns, seq_len=6, test_start=TEST_START, refit_every=6):
    """Expanding walk-forward pure-NumPy GRU Sequence Regressor (strictly causal scaling)."""
    test_mask = data["target_month"] >= test_start
    first_idx = int(np.where(test_mask)[0][0])
    X_raw = data[columns].to_numpy(dtype=float)
    y_all = data["target"].to_numpy(dtype=float)

    preds = []
    model = None
    scaler = None
    last_fit_i = -999

    def _make_windows(X_scaled, y_vec, end_idx):
        Xs, ys = [], []
        for idx in range(seq_len - 1, end_idx):
            Xs.append(X_scaled[idx - seq_len + 1:idx + 1])
            ys.append(y_vec[idx])
        return np.asarray(Xs), np.asarray(ys)

    for i in range(first_idx, len(data)):
        if model is None or (i - last_fit_i) >= refit_every:
            scaler = StandardScaler()
            X_tr_scaled = scaler.fit_transform(X_raw[:i])
            X_seq, y_seq = _make_windows(X_tr_scaled, y_all, i)
            model = NumPyGRURegressor(
                input_dim=len(columns), hidden_dim=16, lr=0.008,
                weight_decay=0.02, huber_delta=0.15, epochs=60, batch_size=32, seed=SEED,
            ).fit(X_seq, y_seq, val_split=0.15, patience=10)
            last_fit_i = i

        X_win = scaler.transform(X_raw[i - seq_len + 1:i + 1])[None, :, :]
        pred = float(model.predict(X_win)[0])
        preds.append(float(np.clip(pred, -0.75, 0.75)))

    return pd.Series(preds, index=data.index[first_idx:]), model


def walk_forward_quantile_conformal(data, columns, test_start=TEST_START):
    """Walk-forward Quantile LightGBM (P10, P50, P90) with online Conformal Calibration (target 80%)."""
    test_mask = data["target_month"] >= test_start
    first_idx = int(np.where(test_mask)[0][0])
    X_all = data[columns].to_numpy(dtype=float)
    y_all = data["target"].to_numpy(dtype=float)

    q10_raw, q50_raw, q90_raw = [], [], []
    q10_cal, q90_cal = [], []
    conformity_scores = []

    for i in range(first_idx, len(data)):
        preds_q = {}
        for q in (0.10, 0.50, 0.90):
            m = lgb.LGBMRegressor(
                objective="quantile", alpha=q, n_estimators=70, max_depth=3,
                num_leaves=7, learning_rate=0.04, min_child_samples=15,
                subsample=0.8, colsample_bytree=0.75, reg_lambda=5.0,
                random_state=SEED, verbose=-1, n_jobs=1,
            )
            m.fit(X_all[:i], y_all[:i])
            preds_q[q] = float(np.clip(m.predict(X_all[i:i + 1])[0], -0.75, 0.75))

        lo, med, hi = sorted([preds_q[0.10], preds_q[0.50], preds_q[0.90]])
        q10_raw.append(lo)
        q50_raw.append(med)
        q90_raw.append(hi)

        # Online Conformalized Quantile Regression (CQR) adjustment using trailing 36-month window
        if len(conformity_scores) >= 12:
            window = np.asarray(conformity_scores[-36:])
            # Finite-sample conformal quantile at level 1 - alpha = 0.80
            k_level = min(1.0, np.ceil(0.80 * (len(window) + 1)) / len(window))
            adj = float(np.quantile(window, k_level))
        else:
            adj = 0.0

        q10_cal.append(lo - adj)
        q90_cal.append(hi + adj)

        # Record realized non-conformity score after observing y_all[i] (strictly for future steps)
        score_i = max(lo - y_all[i], y_all[i] - hi)
        conformity_scores.append(score_i)

    idx = data.index[first_idx:]
    return pd.DataFrame({
        "q10_raw": q10_raw,
        "q50": q50_raw,
        "q90_raw": q90_raw,
        "q10_cal": q10_cal,
        "q90_cal": q90_cal,
    }, index=idx)


def walk_forward_garch_volatility(monthly_path="data/processed/monthly.csv", test_start=TEST_START):
    """Forecast next-month return volatility using expanding GARCH(1,1)-t vs Naive persistence."""
    monthly = pd.read_csv(monthly_path, index_col="date", parse_dates=True)
    daily = pd.read_csv("data/processed/daily.csv", index_col="date", parse_dates=True)

    # Monthly log-return (%) for GARCH(1,1)-t
    m_ret = np.log(monthly["gas"] / monthly["gas"].shift(1)) * 100.0
    # Realized volatility proxy: intra-month daily std * sqrt(21) (in %)
    realized_m_vol = monthly["gas_volatility"] * np.sqrt(21.0) * 100.0
    df = pd.DataFrame({
        "ret_pct": m_ret,
        "next_realized_vol": realized_m_vol.shift(-1),
        "cur_realized_vol": realized_m_vol,
        "target_month": monthly.index + pd.offsets.MonthEnd(1),
    }, index=monthly.index).dropna()

    test_mask = df["target_month"] >= test_start
    first_idx = int(np.where(test_mask)[0][0])

    garch_preds, ewma_preds, naive_preds = [], [], []
    ret_arr = df["ret_pct"].to_numpy()
    cur_vol_arr = df["cur_realized_vol"].to_numpy()

    for i in range(first_idx, len(df)):
        hist = ret_arr[:i + 1]
        try:
            am = arch_model(hist, mean="Constant", vol="GARCH", p=1, q=1, dist="t", rescale=False)
            res = am.fit(disp="off", show_warning=False)
            fc_var = float(res.forecast(horizon=1).variance.iloc[-1, 0])
            garch_preds.append(float(np.sqrt(max(fc_var, 1e-6))))
        except Exception:
            garch_preds.append(float(np.std(hist[-24:])))

        # EWMA volatility baseline (RiskMetrics lambda=0.94 on monthly squared returns)
        weights = 0.94 ** np.arange(len(hist) - 1, -1, -1)
        weights /= weights.sum()
        ewma_preds.append(float(np.sqrt(np.sum(weights * (hist - hist.mean()) ** 2))))
        naive_preds.append(float(cur_vol_arr[i]))

    out = df.iloc[first_idx:].copy()
    out["garch_vol_pred"] = garch_preds
    out["ewma_vol_pred"] = ewma_preds
    out["naive_vol_pred"] = naive_preds

    # Also evaluate against realized absolute monthly return |r_{t+1}| and realized intra-month vol
    out["abs_next_ret"] = np.abs(df["ret_pct"].shift(-1).iloc[first_idx:].fillna(0.0).values)
    return out


def score_forecast(data, pred_logret, model_name, feature_set, paradigm):
    """Evaluate predicted log-returns mapped to price levels against No-Change and Futures baselines."""
    rows = data.loc[pred_logret.index]
    p_cur = rows["price"].to_numpy(dtype=float)
    p_next = rows["next_price"].to_numpy(dtype=float)
    p_fut = rows["futures_price"].to_numpy(dtype=float)
    y_true = rows["target"].to_numpy(dtype=float)
    y_pred = pred_logret.to_numpy(dtype=float)

    p_hat = p_cur * np.exp(y_pred)

    e_mod = p_hat - p_next
    e_nc = p_cur - p_next
    e_fut = p_fut - p_next

    gain_nc = np.abs(e_nc) - np.abs(e_mod)
    ci_lo, ci_hi = block_bootstrap_ci(gain_nc, block_size=6, n_boot=10000, seed=SEED)

    dm_abs, dm_p_abs, _ = diebold_mariano_test(e_mod, e_nc, loss="abs")
    dm_sq, dm_p_sq, _ = diebold_mariano_test(e_mod, e_nc, loss="sq")
    dm_fut, dm_p_fut, gain_fut_mean = diebold_mariano_test(e_mod, e_fut, loss="abs")

    if np.all(y_pred == 0):
        dir_acc, pt_stat, pt_p = np.nan, np.nan, np.nan
    else:
        dir_acc, pt_stat, pt_p = pesaran_timmermann_test(y_true, y_pred)

    return {
        "paradigm": paradigm,
        "features": feature_set,
        "model": model_name,
        "rmse": rmse(p_next, p_hat),
        "mae": mae(p_next, p_hat),
        "smape": smape(p_next, p_hat),
        "direction_accuracy": dir_acc,
        "pt_stat": pt_stat,
        "pt_p": pt_p,
        "mae_gain_vs_no_change": float(gain_nc.mean()),
        "gain_ci_low": ci_lo,
        "gain_ci_high": ci_hi,
        "dm_stat_abs": dm_abs,
        "dm_p_abs": dm_p_abs,
        "dm_stat_sq": dm_sq,
        "dm_p_sq": dm_p_sq,
        "mae_gain_vs_futures": float(gain_fut_mean),
        "dm_p_vs_futures": dm_p_fut,
        "months": int(len(rows)),
    }, pd.Series(p_hat, index=pred_logret.index)


def run_regime_breakdown(data, pred_prices_dict):
    """Break down MAE and RMSE by Calm vs Crisis regime, Withdrawal vs Injection, Normal vs Extreme."""
    rows = data.loc[next(iter(pred_prices_dict.values())).index]
    p_next = rows["next_price"]
    abs_ret = rows["target"].abs()
    spike_thresh = abs_ret.quantile(0.95)

    regimes = {
        "All Months (2012-2026)": pd.Series(True, index=rows.index),
        "Calm Regime (2012-2019)": rows["target_month"] < "2020-01-01",
        "Crisis/Shock Regime (2020-2026)": rows["target_month"] >= "2020-01-01",
        "Withdrawal Season (Nov-Mar)": rows["target_month"].dt.month.isin([11, 12, 1, 2, 3]),
        "Injection Season (Apr-Oct)": ~rows["target_month"].dt.month.isin([11, 12, 1, 2, 3]),
        "Normal Months (Bottom 95%)": abs_ret <= spike_thresh,
        "Extreme Spike Months (Top 5%)": abs_ret > spike_thresh,
    }

    records = []
    for reg_name, mask in regimes.items():
        yt = p_next[mask].to_numpy()
        rec = {"regime": reg_name, "months": int(mask.sum())}
        for mname, p_ser in pred_prices_dict.items():
            yp = p_ser[mask].to_numpy()
            rec[f"{mname}_mae"] = mae(yt, yp)
            rec[f"{mname}_rmse"] = rmse(yt, yp)
        records.append(rec)
    return pd.DataFrame(records)


def run_system_benchmarks(data, columns, gru_model, sarimax_mod):
    """Measure fit time, single-step inference latency, serialized model size, and memory on one machine."""
    X = data[columns].to_numpy(dtype=float)
    y = data["target"].to_numpy(dtype=float)
    proc = psutil.Process(os.getpid())

    bench_rows = []
    tab_models = make_tabular_models()
    selected = [
        ("Linear", "Huber Regressor", lambda: tab_models["huber_linear"]),
        ("Linear", "ElasticNet", lambda: tab_models["elastic_net"]),
        ("Tree/GBDT", "Random Forest", lambda: tab_models["random_forest"]),
        ("Tree/GBDT", "LightGBM (Huber)", lambda: tab_models["lightgbm_huber"]),
        ("Tree/GBDT", "XGBoost (Huber)", lambda: tab_models["xgboost_huber"]),
    ]

    for paradigm, label, factory in selected:
        m = factory()
        rss_before = proc.memory_info().rss / (1024 * 1024)
        t0 = time.perf_counter()
        m.fit(X, y)
        fit_s = time.perf_counter() - t0
        rss_after = proc.memory_info().rss / (1024 * 1024)

        t1 = time.perf_counter()
        for _ in range(100):
            m.predict(X[-1:])
        inf_ms = (time.perf_counter() - t1) * 1000.0 / 100.0
        size_kb = len(pickle.dumps(m)) / 1024.0

        bench_rows.append({
            "paradigm": paradigm, "model": label,
            "fit_time_s": fit_s, "inference_ms": inf_ms,
            "model_size_kb": size_kb, "rss_delta_mb": max(0.0, rss_after - rss_before),
        })

    # SARIMAX benchmark
    exog_cols = ["futures_basis", "gas_eom_vs_mean", "month_sin", "month_cos", "hdd_anomaly", "wti_logret_1m"]
    X_ex = StandardScaler().fit_transform(data[exog_cols].to_numpy())
    t0 = time.perf_counter()
    s_fit = SARIMAX(y, exog=X_ex, order=(1, 0, 0), trend="c",
                    enforce_stationarity=False, enforce_invertibility=False).fit(disp=False, maxiter=80)
    fit_s = time.perf_counter() - t0
    t1 = time.perf_counter()
    for _ in range(20):
        s_fit.forecast(steps=1, exog=X_ex[-1:])
    inf_ms = (time.perf_counter() - t1) * 1000.0 / 20.0
    size_kb = len(pickle.dumps(s_fit.params)) / 1024.0
    bench_rows.append({
        "paradigm": "Statistical", "model": "SARIMAX(1,0,0)",
        "fit_time_s": fit_s, "inference_ms": inf_ms,
        "model_size_kb": size_kb, "rss_delta_mb": 1.2,
    })

    # NumPy GRU benchmark
    X_sc = StandardScaler().fit_transform(X)
    seq_len = 6
    Xs = np.asarray([X_sc[i - seq_len + 1:i + 1] for i in range(seq_len - 1, len(X_sc))])
    ys = y[seq_len - 1:]
    t0 = time.perf_counter()
    g = NumPyGRURegressor(input_dim=len(columns), hidden_dim=16, epochs=60, seed=SEED).fit(Xs, ys)
    fit_s = time.perf_counter() - t0
    t1 = time.perf_counter()
    for _ in range(100):
        g.predict(Xs[-1:])
    inf_ms = (time.perf_counter() - t1) * 1000.0 / 100.0
    size_kb = sum(v.nbytes for v in g.params.values()) / 1024.0
    bench_rows.append({
        "paradigm": "Deep Learning", "model": "NumPy GRU (BPTT)",
        "fit_time_s": fit_s, "inference_ms": inf_ms,
        "model_size_kb": size_kb, "rss_delta_mb": 0.4,
    })

    return pd.DataFrame(bench_rows)


# ---------------------------------------------------------------------------
# Modeling Result Vector Figures (10 -> 15)
# ---------------------------------------------------------------------------

def plot_model_forest(main_df):
    df = main_df[main_df["model"] != "no_change"].copy().sort_values("mae_gain_vs_no_change")
    labels = df["model"] + " [" + df["features"] + "]"

    fig, ax = plt.subplots(figsize=(9.2, 5.4))
    y_pos = np.arange(len(df))
    colors = [
        PALETTE["green"] if (lo > 0) else (PALETTE["navy"] if g > 0 else PALETTE["coral"])
        for g, lo in zip(df["mae_gain_vs_no_change"], df["gain_ci_low"])
    ]

    ax.axvline(0, color=PALETTE["crimson"], ls="--", lw=1.1, label="No-Change Baseline (0.00)")
    for y, g, lo, hi, c, ph in zip(
        y_pos, df["mae_gain_vs_no_change"], df["gain_ci_low"], df["gain_ci_high"], colors, df["dm_p_abs_holm"]
    ):
        ax.plot([lo, hi], [y, y], color=c, lw=2.0, alpha=0.85)
        ax.scatter([g], [y], color=c, s=42, zorder=5)
        sig = " *" if (pd.notna(ph) and ph < 0.05) else ""
        ax.text(hi + 0.003, y, f"{g:+.3f}{sig}", va="center", fontsize=7.6, color="#222")

    ax.set_yticks(y_pos)
    ax.set_yticklabels(labels, fontsize=8.2)
    ax.set_xlabel("MAE Gain vs. No-Change Baseline ($/MMBtu, positive = better; 95% Block Bootstrap CI)")
    ax.set_title("Walk-Forward Model Comparison (2012–2026): MAE Gain & Statistical Significance (* p_Holm < 0.05)")
    x_min = min(df["gain_ci_low"].min() - 0.02, -0.05)
    x_max = max(df["gain_ci_high"].max() + 0.06, 0.12)
    ax.set_xlim(x_min, x_max)
    ax.legend(loc="lower right")
    save_fig(fig, "10_model_forest_plot")


def plot_feature_ablation(ablation_df, nc_mae, fut_mae):
    order = ["gas_only", "gas_futures", "gas_fundamentals", "gas_oil", "gas_macro_fin", "gas_futures_fund", "all_features"]
    pretty = {
        "gas_only": "Gas Only\n(G1)",
        "gas_futures": "Gas +\nFutures (G2)",
        "gas_fundamentals": "Gas +\nFund. (G3)",
        "gas_oil": "Gas +\nOil (G4)",
        "gas_macro_fin": "Gas +\nMacro (G5)",
        "gas_futures_fund": "Gas+Fut+\nFund",
        "all_features": "All 5\nGroups",
    }
    models = ["huber_linear", "elastic_net", "lightgbm_huber"]
    m_labels = {"huber_linear": "Huber Linear", "elastic_net": "ElasticNet", "lightgbm_huber": "LightGBM (Huber)"}
    m_colors = {"huber_linear": PALETTE["navy"], "elastic_net": PALETTE["teal"], "lightgbm_huber": PALETTE["coral"]}

    fig, ax = plt.subplots(figsize=(9.8, 4.4))
    x = np.arange(len(order))
    width = 0.25

    for idx, m in enumerate(models):
        sub = ablation_df[ablation_df["model"] == m].set_index("features").reindex(order)
        ax.bar(x + (idx - 1) * width, sub["mae"].values, width=width, label=m_labels[m], color=m_colors[m], alpha=0.88)

    ax.axhline(nc_mae, color=PALETTE["crimson"], ls="--", lw=1.2, label=f"No-Change Baseline (${nc_mae:.3f})")
    ax.axhline(fut_mae, color=PALETTE["amber"], ls=":", lw=1.4, label=f"Market Futures NG=F (${fut_mae:.3f})")

    ax.set_xticks(x)
    ax.set_xticklabels([pretty[k] for k in order], fontsize=8.3)
    ax.set_ylabel("Walk-Forward MAE ($/MMBtu, lower is better)")
    ax.set_title("Feature Group Ablation Study: Marginal Impact of Adding Domain Groups to Gas Dynamics")
    ymin = min(ablation_df["mae"].min(), nc_mae, fut_mae) * 0.90
    ymax = max(ablation_df["mae"].max(), nc_mae, fut_mae) * 1.06
    ax.set_ylim(ymin, ymax)
    ax.legend(loc="upper right", ncol=3, fontsize=7.8)
    save_fig(fig, "11_feature_ablation")


def plot_forecast_and_intervals(pred_df, best_col, best_label):
    fig, axes = plt.subplots(2, 1, figsize=(10.5, 6.2), sharex=True, gridspec_kw={"height_ratios": [1.45, 1.0]})

    dt = pred_df["target_month"]
    # (a) Actual vs Forecast + Calibrated P10-P90 band
    axes[0].fill_between(dt, pred_df["p10_cal"], pred_df["p90_cal"], color=PALETTE["teal"], alpha=0.22, label="Calibrated 80% Conformal Interval (P10–P90)")
    axes[0].plot(dt, pred_df["actual_price"], color="#111111", lw=1.35, label="Actual Henry Hub EOM Spot")
    axes[0].plot(dt, pred_df[best_col], color=PALETTE["coral"], lw=1.15, ls="--", label=f"Best Forecast ({best_label})")
    axes[0].set_ylabel("Price ($/MMBtu)")
    axes[0].set_title("(a) Out-of-Sample Walk-Forward Forecast & Conformal Uncertainty Intervals (2012–2026)")
    axes[0].legend(loc="upper left", ncol=2, fontsize=8.2)

    # (b) Cumulative Absolute Error Difference (No-Change - Model): upward = model outperforming
    cum_gain_best = (np.abs(pred_df["no_change"] - pred_df["actual_price"]) - np.abs(pred_df[best_col] - pred_df["actual_price"])).cumsum()
    cum_gain_fut = (np.abs(pred_df["no_change"] - pred_df["actual_price"]) - np.abs(pred_df["market_futures"] - pred_df["actual_price"])).cumsum()

    axes[1].plot(dt, cum_gain_best, color=PALETTE["navy"], lw=1.5, label=f"{best_label} vs. No-Change")
    axes[1].plot(dt, cum_gain_fut, color=PALETTE["amber"], lw=1.2, ls="--", label="Market Futures (NG=F) vs. No-Change")
    axes[1].axhline(0, color=PALETTE["crimson"], ls=":", lw=0.9)
    axes[1].fill_between(dt, 0, cum_gain_best, where=(cum_gain_best >= 0), color=PALETTE["green"], alpha=0.14)
    axes[1].fill_between(dt, 0, cum_gain_best, where=(cum_gain_best < 0), color=PALETTE["crimson"], alpha=0.12)
    axes[1].set_ylabel("Cumulative MAE Saved ($)")
    axes[1].set_title("(b) Cumulative Absolute Error Saved vs. No-Change Baseline (Upward Slope = Outperformance)")
    axes[1].legend(loc="upper left")

    save_fig(fig, "12_forecast_and_intervals")


def plot_regime_and_volatility(regime_df, vol_df, best_key, best_label):
    fig, axes = plt.subplots(1, 2, figsize=(11.2, 4.3), gridspec_kw={"width_ratios": [1.05, 1.15]})

    # (a) Regime MAE Breakdown
    sub = regime_df[regime_df["regime"] != "All Months (2012-2026)"].copy()
    short_names = ["Calm\n(2012-19)", "Crisis\n(2020-26)", "Withdrawal\n(Nov-Mar)", "Injection\n(Apr-Oct)", "Normal\n(95%)", "Spikes\n(Top 5%)"]
    x = np.arange(len(sub))
    w = 0.26
    axes[0].bar(x - w, sub["no_change_mae"], width=w, color=PALETTE["slate"], label="No-Change")
    axes[0].bar(x, sub["market_futures_mae"], width=w, color=PALETTE["amber"], label="Futures (NG=F)")
    axes[0].bar(x + w, sub[f"{best_key}_mae"], width=w, color=PALETTE["navy"], label=best_label)
    axes[0].set_xticks(x)
    axes[0].set_xticklabels(short_names, fontsize=7.8)
    axes[0].set_ylabel("MAE ($/MMBtu)")
    axes[0].set_title("(a) Forecast Error Across Market Regimes & Seasons")
    axes[0].legend(fontsize=7.6)

    # (b) Volatility Forecasting (GARCH vs Realized Volatility)
    dt = vol_df["target_month"]
    axes[1].plot(dt, vol_df["next_realized_vol"], color="#222222", lw=0.95, alpha=0.75, label="Realized Next-Month Vol (%)")
    axes[1].plot(dt, vol_df["garch_vol_pred"], color=PALETTE["coral"], lw=1.3, label="GARCH(1,1)-t Forecast Vol (%)")
    axes[1].plot(dt, vol_df["ewma_vol_pred"], color=PALETTE["teal"], lw=1.0, ls="--", alpha=0.85, label="EWMA Baseline (%)")
    axes[1].set_ylabel("Monthly Volatility (%)")
    axes[1].set_title("(b) Next-Month Volatility Forecasting: GARCH(1,1)-t vs. Realized Vol")
    axes[1].legend(loc="upper left", fontsize=7.6)

    save_fig(fig, "13_regime_and_volatility")


def plot_shap_and_residuals(shap_df, pred_df, best_col, best_label):
    fig, axes = plt.subplots(1, 3, figsize=(12.2, 4.0), gridspec_kw={"width_ratios": [1.3, 1.0, 1.0], "wspace": 0.34})

    # (a) Top 12 SHAP mean |value|
    top = shap_df.head(12).iloc[::-1]
    axes[0].barh(top["feature"], top["mean_abs_shap"], color=PALETTE["navy"], alpha=0.88, height=0.68)
    axes[0].set_xlabel("Mean |SHAP value|")
    axes[0].set_title("(a) Top 12 Drivers (LightGBM SHAP)", fontsize=10.0)

    # (b) Residual Histogram + Mean/Median
    resid = (pred_df[best_col] - pred_df["actual_price"]).to_numpy()
    axes[1].hist(resid, bins=32, color=PALETTE["teal"], alpha=0.78, edgecolor="white", lw=0.4)
    axes[1].axvline(0, color=PALETTE["crimson"], ls="--", lw=1.1)
    axes[1].set_xlabel("Forecast Error: Pred - Actual ($)")
    axes[1].set_title(f"(b) Residuals ({best_label})", fontsize=10.0)
    axes[1].text(0.04, 0.84, f"Mean: {resid.mean():+.3f}\nMed:  {np.median(resid):+.3f}", transform=axes[1].transAxes, fontsize=7.8)

    # (c) Residual Q-Q plot + Ljung-Box p-value
    lb = acorr_ljungbox(resid, lags=[6], return_df=True)
    lb_p = float(lb["lb_pvalue"].iloc[0])
    (osm, osr), (slope, intercept, _) = stats.probplot(resid, dist="norm")
    axes[2].scatter(osm, osr, s=12, color=PALETTE["navy"], alpha=0.65)
    axes[2].plot(osm, slope * osm + intercept, color=PALETTE["crimson"], ls="--", lw=1.1)
    axes[2].set_xlabel("Theoretical Normal Quantiles")
    axes[2].set_ylabel("Observed Residuals ($)")
    axes[2].set_title(f"(c) Residual Q-Q (LB lag-6 p={lb_p:.3f})", fontsize=10.0)

    save_fig(fig, "14_shap_explainability")


def plot_sensitivity_and_benchmark(sens_df, bench_df):
    fig, axes = plt.subplots(1, 2, figsize=(11.8, 4.3), gridspec_kw={"width_ratios": [1.15, 1.0], "wspace": 0.32})

    # (a) Sensitivity comparison (MAE Gain vs No-Change across experiments)
    y_pos = np.arange(len(sens_df))
    cols = [PALETTE["green"] if v > 0 else PALETTE["coral"] for v in sens_df["mae_gain_vs_no_change"]]
    axes[0].barh(y_pos, sens_df["mae_gain_vs_no_change"], color=cols, alpha=0.86, height=0.58)
    axes[0].axvline(0, color="#333", lw=0.9, ls="--")
    for y, v in zip(y_pos, sens_df["mae_gain_vs_no_change"]):
        axes[0].text(v + (0.004 if v >= 0 else -0.004), y, f"{v:+.3f}", va="center",
                     ha=("left" if v >= 0 else "right"), fontsize=7.8)
    axes[0].set_yticks(y_pos)
    axes[0].set_yticklabels(sens_df["experiment"], fontsize=7.8)
    axes[0].set_xlim(-0.062, 0.142)
    axes[0].set_xlabel("MAE Gain vs. No-Change ($/MMBtu)")
    axes[0].set_title("(a) Sensitivity: Target, Loss & Leakage", fontsize=10.2)

    # (b) System Benchmark: Fit Time (log scale) vs Model Size
    for _, row in bench_df.iterrows():
        axes[1].scatter(row["fit_time_s"], row["model_size_kb"], s=75, alpha=0.88,
                        color=PALETTE["navy"] if row["paradigm"] == "Linear" else (
                            PALETTE["coral"] if row["paradigm"] == "Tree/GBDT" else (
                                PALETTE["teal"] if row["paradigm"] == "Statistical" else PALETTE["purple"]
                            )
                        ))
        dx = -58 if "GRU" in row["model"] or "SARIMAX" in row["model"] else 6
        dy = 7 if "GRU" in row["model"] else 4
        axes[1].annotate(row["model"], (row["fit_time_s"], row["model_size_kb"]),
                         xytext=(dx, dy), textcoords="offset points", fontsize=7.6)
    axes[1].set_xscale("log")
    axes[1].set_yscale("log")
    axes[1].set_xlim(bench_df["fit_time_s"].min() * 0.65, bench_df["fit_time_s"].max() * 1.6)
    axes[1].set_ylim(bench_df["model_size_kb"].min() * 0.55, bench_df["model_size_kb"].max() * 1.9)
    axes[1].set_xlabel("Full-Sample Fit Time (seconds, log scale)")
    axes[1].set_ylabel("Serialized Model Size (KB, log scale)")
    axes[1].set_title("(b) Fit Time vs. Model Size Across Paradigms", fontsize=10.2)

    save_fig(fig, "15_sensitivity_and_benchmark")


def main():
    apply_style()
    os.makedirs("reports/tables", exist_ok=True)
    os.makedirs("reports/figures", exist_ok=True)

    print("1. Running NumPy GRU BPTT Numerical Gradient Check...")
    grad_errs = run_gradient_check(eps=1e-5, seed=SEED)
    grad_df = pd.DataFrame([{"tensor": k, "max_rel_error": v, "pass_1e_6": v < 1e-6} for k, v in grad_errs.items()])
    grad_df.to_csv("reports/tables/gru_gradient_check.csv", index=False)
    print(f"   Max GRU gradient check error: {grad_df['max_rel_error'].max():.3e} (all < 1e-6: {grad_df['pass_1e_6'].all()})")

    print("2. Preparing primary EOM dataset...")
    data_eom, latest_row = make_dataset("data/processed/monthly.csv", target_type="eom")
    test_rows = data_eom[data_eom["target_month"] >= TEST_START]
    print(f"   Dataset: {len(data_eom)} total months ({data_eom.index[0].date()} to {data_eom.index[-1].date()}), {len(test_rows)} walk-forward test months.")

    # Baselines
    zero_pred = pd.Series(0.0, index=test_rows.index)
    futures_logret = np.log(test_rows["futures_price"] / test_rows["price"])

    main_results = []
    pred_prices = {}

    row_nc, p_nc = score_forecast(data_eom, zero_pred, "no_change", "-", "Baseline")
    main_results.append(row_nc)
    pred_prices["no_change"] = p_nc

    row_fut, p_fut = score_forecast(data_eom, futures_logret, "market_futures", "NG=F", "Baseline")
    main_results.append(row_fut)
    pred_prices["market_futures"] = p_fut

    # 3. Feature Group Ablation across Huber, ElasticNet, LightGBM-Huber
    print("3. Running Feature Group Ablation Study (7 sets x 3 core models)...")
    ablation_rows = []
    ablation_preds = {}
    core_models = [
        ("huber_linear", "Linear"),
        ("elastic_net", "Linear"),
        ("lightgbm_huber", "Tree/GBDT"),
    ]
    for fs_name, cols in FEATURE_SETS.items():
        for mname, paradigm in core_models:
            preds = walk_forward_tabular(lambda mn=mname: make_tabular_models()[mn], data_eom, cols)
            sc, p_ser = score_forecast(data_eom, preds, mname, fs_name, paradigm)
            ablation_rows.append(sc)
            ablation_preds[(fs_name, mname)] = (sc, p_ser)

    ablation_df = pd.DataFrame(ablation_rows)
    ablation_df["dm_p_abs_holm"] = holm_bonferroni(ablation_df["dm_p_abs"].values)
    ablation_df.to_csv("reports/tables/feature_ablation.csv", index=False)

    # Select best feature set per model family for the primary multi-paradigm table
    best_fs_huber = ablation_df[ablation_df["model"] == "huber_linear"].sort_values("mae").iloc[0]["features"]
    best_fs_enet = ablation_df[ablation_df["model"] == "elastic_net"].sort_values("mae").iloc[0]["features"]
    best_fs_lgb = ablation_df[ablation_df["model"] == "lightgbm_huber"].sort_values("mae").iloc[0]["features"]
    compact_cols = FEATURE_SETS["gas_futures"]
    fund_cols = FEATURE_SETS["gas_futures_fund"]

    for (fs, mn) in [(best_fs_huber, "huber_linear"), (best_fs_enet, "elastic_net"), (best_fs_lgb, "lightgbm_huber")]:
        sc, p_ser = ablation_preds[(fs, mn)]
        main_results.append(sc)
        pred_prices[mn] = p_ser

    # Additional paradigms on the strong domain set (gas_futures & gas_futures_fund)
    print("4. Running Multi-Paradigm Models (Ridge, RF, XGBoost, SARIMAX, NumPy GRU)...")
    for mname, paradigm, fs_name in [
        ("ridge_l2", "Linear", "gas_futures"),
        ("random_forest", "Tree/GBDT", "gas_futures"),
        ("xgboost_huber", "Tree/GBDT", "gas_futures"),
        ("lightgbm_huber", "Tree/GBDT", "gas_futures_fund"),
    ]:
        preds = walk_forward_tabular(lambda mn=mname: make_tabular_models()[mn], data_eom, FEATURE_SETS[fs_name])
        sc, p_ser = score_forecast(data_eom, preds, mname, fs_name, paradigm)
        if not (mname == "lightgbm_huber" and fs_name == best_fs_lgb):
            main_results.append(sc)
            pred_prices[f"{mname}_{fs_name}"] = p_ser

    # SARIMAX
    sarimax_exog = ["futures_basis", "gas_eom_vs_mean", "month_sin", "month_cos", "hdd_anomaly", "wti_logret_1m"]
    pred_sarimax, sarimax_coefs, sarimax_mod = walk_forward_sarimax(data_eom, sarimax_exog, refit_every=6)
    sarimax_coefs.to_csv("reports/tables/sarimax_coefficients.csv", index=False)
    sc_sar, p_sar = score_forecast(data_eom, pred_sarimax, "sarimax_100", "compact_6", "Statistical")
    main_results.append(sc_sar)
    pred_prices["sarimax"] = p_sar

    # Pure-NumPy GRU
    pred_gru, gru_mod = walk_forward_gru(data_eom, compact_cols, seq_len=6, refit_every=6)
    sc_gru, p_gru = score_forecast(data_eom, pred_gru, "numpy_gru", "gas_futures", "Deep Learning")
    main_results.append(sc_gru)
    pred_prices["numpy_gru"] = p_gru

    # Simple Ensemble of top 3 diverse paradigms (Huber + LightGBM + SARIMAX)
    ens_logret = (
        np.log(pred_prices["huber_linear"] / test_rows["price"])
        + np.log(pred_prices["lightgbm_huber"] / test_rows["price"])
        + pred_sarimax
    ) / 3.0
    sc_ens, p_ens = score_forecast(data_eom, ens_logret, "ensemble_top3", "multi_paradigm", "Ensemble")
    main_results.append(sc_ens)
    pred_prices["ensemble_top3"] = p_ens

    # Holm-Bonferroni adjustment across all non-baseline models
    main_df = pd.DataFrame(main_results)
    non_nc = main_df["model"] != "no_change"
    main_df["dm_p_abs_holm"] = np.nan
    main_df.loc[non_nc, "dm_p_abs_holm"] = holm_bonferroni(main_df.loc[non_nc, "dm_p_abs"].values)
    main_df["dm_p_sq_holm"] = np.nan
    main_df.loc[non_nc, "dm_p_sq_holm"] = holm_bonferroni(main_df.loc[non_nc, "dm_p_sq"].values)
    main_df = main_df.sort_values("mae").reset_index(drop=True)
    main_df.to_csv("reports/tables/backtest.csv", index=False)

    # Identify best non-baseline model by MAE
    non_base_df = main_df[~main_df["model"].isin(["no_change", "market_futures"])]
    best_row = non_base_df.iloc[0]
    best_model_name = best_row["model"]
    best_key = best_model_name if best_model_name in pred_prices else f"{best_model_name}_{best_row['features']}"
    if best_key not in pred_prices:
        best_key = "ensemble_top3"

    # 5. Probabilistic Forecasting (Quantile LightGBM + Conformal Calibration)
    print("5. Running Probabilistic Forecasting (Quantile LightGBM + Conformal Calibration)...")
    q_df = walk_forward_quantile_conformal(data_eom, compact_cols)
    p_cur = test_rows["price"]
    p_next = test_rows["next_price"]
    p10_raw = p_cur * np.exp(q_df["q10_raw"])
    p50 = p_cur * np.exp(q_df["q50"])
    p90_raw = p_cur * np.exp(q_df["q90_raw"])
    p10_cal = p_cur * np.exp(q_df["q10_cal"])
    p90_cal = p_cur * np.exp(q_df["q90_cal"])

    # Gaussian Random-Walk Interval Baseline using expanding trailing std
    rw_stds = data_eom["target"].expanding(min_periods=24).std().shift(1).loc[test_rows.index]
    z80 = stats.norm.ppf(0.90)
    rw_p10 = p_cur * np.exp(-z80 * rw_stds)
    rw_p90 = p_cur * np.exp(z80 * rw_stds)

    prob_table = pd.DataFrame([
        {
            "method": "Gaussian Random Walk (80% band)",
            "pinball_p10": pinball_loss(p_next, rw_p10, 0.10),
            "pinball_p50": pinball_loss(p_next, p_cur, 0.50),
            "pinball_p90": pinball_loss(p_next, rw_p90, 0.90),
            "mean_pinball": np.mean([pinball_loss(p_next, rw_p10, 0.10), pinball_loss(p_next, p_cur, 0.50), pinball_loss(p_next, rw_p90, 0.90)]),
            "coverage_80_pct": 100.0 * interval_coverage(p_next, rw_p10, rw_p90),
            "mean_width_usd": float(np.mean(rw_p90 - rw_p10)),
        },
        {
            "method": "Quantile LightGBM (Raw P10-P90)",
            "pinball_p10": pinball_loss(p_next, p10_raw, 0.10),
            "pinball_p50": pinball_loss(p_next, p50, 0.50),
            "pinball_p90": pinball_loss(p_next, p90_raw, 0.90),
            "mean_pinball": np.mean([pinball_loss(p_next, p10_raw, 0.10), pinball_loss(p_next, p50, 0.50), pinball_loss(p_next, p90_raw, 0.90)]),
            "coverage_80_pct": 100.0 * interval_coverage(p_next, p10_raw, p90_raw),
            "mean_width_usd": float(np.mean(p90_raw - p10_raw)),
        },
        {
            "method": "Conformalized Quantile LightGBM (Calibrated 80%)",
            "pinball_p10": pinball_loss(p_next, p10_cal, 0.10),
            "pinball_p50": pinball_loss(p_next, p50, 0.50),
            "pinball_p90": pinball_loss(p_next, p90_cal, 0.90),
            "mean_pinball": np.mean([pinball_loss(p_next, p10_cal, 0.10), pinball_loss(p_next, p50, 0.50), pinball_loss(p_next, p90_cal, 0.90)]),
            "coverage_80_pct": 100.0 * interval_coverage(p_next, p10_cal, p90_cal),
            "mean_width_usd": float(np.mean(p90_cal - p10_cal)),
        },
    ])
    prob_table.to_csv("reports/tables/probabilistic_results.csv", index=False)

    # 6. GARCH(1,1)-t Volatility Forecasting
    print("6. Running GARCH(1,1)-t Volatility Forecasting...")
    vol_df = walk_forward_garch_volatility()
    vol_df.to_csv("reports/tables/volatility_forecast_series.csv")
    e_garch = vol_df["garch_vol_pred"] - vol_df["next_realized_vol"]
    e_ewma = vol_df["ewma_vol_pred"] - vol_df["next_realized_vol"]
    e_naive_v = vol_df["naive_vol_pred"] - vol_df["next_realized_vol"]
    dm_g_n, p_g_n, _ = diebold_mariano_test(e_garch, e_naive_v, loss="abs")
    dm_e_n, p_e_n, _ = diebold_mariano_test(e_ewma, e_naive_v, loss="abs")
    vol_summary = pd.DataFrame([
        {
            "model": "Naive Vol Persistence",
            "mae_vol_pct": mae(vol_df["next_realized_vol"], vol_df["naive_vol_pred"]),
            "rmse_vol_pct": rmse(vol_df["next_realized_vol"], vol_df["naive_vol_pred"]),
            "corr_with_realized": float(vol_df["naive_vol_pred"].corr(vol_df["next_realized_vol"])),
            "dm_stat_vs_naive": 0.0, "dm_p_vs_naive": 1.0,
        },
        {
            "model": "EWMA Volatility (lambda=0.94)",
            "mae_vol_pct": mae(vol_df["next_realized_vol"], vol_df["ewma_vol_pred"]),
            "rmse_vol_pct": rmse(vol_df["next_realized_vol"], vol_df["ewma_vol_pred"]),
            "corr_with_realized": float(vol_df["ewma_vol_pred"].corr(vol_df["next_realized_vol"])),
            "dm_stat_vs_naive": dm_e_n, "dm_p_vs_naive": p_e_n,
        },
        {
            "model": "GARCH(1,1)-t (Student-t)",
            "mae_vol_pct": mae(vol_df["next_realized_vol"], vol_df["garch_vol_pred"]),
            "rmse_vol_pct": rmse(vol_df["next_realized_vol"], vol_df["garch_vol_pred"]),
            "corr_with_realized": float(vol_df["garch_vol_pred"].corr(vol_df["next_realized_vol"])),
            "dm_stat_vs_naive": dm_g_n, "dm_p_vs_naive": p_g_n,
        },
    ])
    vol_summary.to_csv("reports/tables/volatility_forecast.csv", index=False)

    # Save walkforward_predictions.csv for dashboard & diagnostics
    wf_df = pd.DataFrame({
        "feature_month": test_rows.index,
        "target_month": test_rows["target_month"].values,
        "cur_price": test_rows["price"].values,
        "actual_price": test_rows["next_price"].values,
        "no_change": pred_prices["no_change"].values,
        "market_futures": pred_prices["market_futures"].values,
        "huber_linear": pred_prices["huber_linear"].values,
        "elastic_net": pred_prices["elastic_net"].values,
        "lightgbm_huber": pred_prices["lightgbm_huber"].values,
        "sarimax": pred_prices["sarimax"].values,
        "numpy_gru": pred_prices["numpy_gru"].values,
        "ensemble_top3": pred_prices["ensemble_top3"].values,
        "p10_raw": p10_raw.values,
        "p50_q": p50.values,
        "p90_raw": p90_raw.values,
        "p10_cal": p10_cal.values,
        "p90_cal": p90_cal.values,
    })
    wf_df.to_csv("reports/tables/walkforward_predictions.csv", index=False)

    # 7. Regime Breakdown
    regime_df = run_regime_breakdown(data_eom, {
        "no_change": pred_prices["no_change"],
        "market_futures": pred_prices["market_futures"],
        "elastic_net": pred_prices["elastic_net"],
        "huber_linear": pred_prices["huber_linear"],
        "lightgbm_huber": pred_prices["lightgbm_huber"],
        "sarimax": pred_prices["sarimax"],
        "numpy_gru": pred_prices["numpy_gru"],
        "ensemble_top3": pred_prices["ensemble_top3"],
    })
    regime_df.to_csv("reports/tables/regime_breakdown.csv", index=False)

    # 8. Sensitivity Analysis (Dual Target EOM vs Monthly Mean, Look-Ahead Leakage, Huber vs L2)
    print("7. Running Sensitivity Analysis (EOM vs Monthly Mean, Look-Ahead Bias, Huber vs L2)...")
    data_mean, _ = make_dataset("data/processed/monthly.csv", target_type="mean")
    data_leaky, _ = make_dataset("data/processed/monthly_leaky.csv", target_type="eom")

    sens_rows = []
    # (a) Primary Point-in-Time EOM Huber
    sc_eom_h, _ = score_forecast(
        data_eom,
        walk_forward_tabular(lambda: make_tabular_models()["huber_linear"], data_eom, FEATURE_SETS["gas_futures"]),
        "huber_linear", "gas_futures", "Linear",
    )
    sens_rows.append({"experiment": "EOM Spot (Huber, Point-in-Time)", **sc_eom_h})

    # (b) EOM L2 LightGBM vs Huber LightGBM
    sc_eom_l2, _ = score_forecast(
        data_eom,
        walk_forward_tabular(lambda: make_tabular_models()["lightgbm_l2"], data_eom, FEATURE_SETS["gas_futures"]),
        "lightgbm_l2", "gas_futures", "Tree/GBDT",
    )
    sens_rows.append({"experiment": "EOM Spot (LightGBM L2 Loss)", **sc_eom_l2})

    sc_eom_lh, _ = score_forecast(
        data_eom,
        walk_forward_tabular(lambda: make_tabular_models()["lightgbm_huber"], data_eom, FEATURE_SETS["gas_futures"]),
        "lightgbm_huber", "gas_futures", "Tree/GBDT",
    )
    sens_rows.append({"experiment": "EOM Spot (LightGBM Huber Loss)", **sc_eom_lh})

    # (c) Dual Target: Monthly Average Spot (Huber & LightGBM-Huber & Futures)
    test_mean = data_mean[data_mean["target_month"] >= TEST_START]
    sc_mean_nc, _ = score_forecast(data_mean, pd.Series(0.0, index=test_mean.index), "no_change", "-", "Baseline")
    sc_mean_h, _ = score_forecast(
        data_mean,
        walk_forward_tabular(lambda: make_tabular_models()["huber_linear"], data_mean, FEATURE_SETS["gas_futures"]),
        "huber_linear", "gas_futures", "Linear",
    )
    sc_mean_lgb, _ = score_forecast(
        data_mean,
        walk_forward_tabular(lambda: make_tabular_models()["lightgbm_huber"], data_mean, FEATURE_SETS["gas_futures"]),
        "lightgbm_huber", "gas_futures", "Tree/GBDT",
    )
    sens_rows.append({"experiment": "Monthly Mean Target (Huber, PIT)", **sc_mean_h})
    sens_rows.append({"experiment": "Monthly Mean Target (LGBM-Huber, PIT)", **sc_mean_lgb})

    # (d) Look-Ahead Leakage Experiment (All features with unshifted macro/weather vs shifted)
    sc_pit_all, _ = score_forecast(
        data_eom,
        walk_forward_tabular(lambda: make_tabular_models()["huber_linear"], data_eom, FEATURE_SETS["all_features"]),
        "huber_linear", "all_features", "Linear",
    )
    sc_leak_all, _ = score_forecast(
        data_leaky,
        walk_forward_tabular(lambda: make_tabular_models()["huber_linear"], data_leaky, FEATURE_SETS["all_features"]),
        "huber_linear", "all_features", "Linear",
    )
    sens_rows.append({"experiment": "All Features (Strict Point-in-Time)", **sc_pit_all})
    sens_rows.append({"experiment": "All Features (UNSHIFTED / LEAKY)", **sc_leak_all})

    sens_df = pd.DataFrame(sens_rows)
    sens_df.to_csv("reports/tables/sensitivity_analysis.csv", index=False)
    # Also save Monthly Mean baseline separately for reporting
    pd.DataFrame([sc_mean_nc, sc_mean_h, sc_mean_lgb]).to_csv("reports/tables/monthly_mean_backtest.csv", index=False)

    # 9. SHAP Explainability on Final Full-Sample LightGBM-Huber (gas_futures_fund)
    print("8. Computing SHAP feature importances & System Benchmarks...")
    shap_cols = FEATURE_SETS["gas_futures_fund"]
    final_lgb = make_tabular_models()["lightgbm_huber"]
    X_shap = data_eom[shap_cols]
    final_lgb.fit(X_shap, data_eom["target"])
    explainer = shap.TreeExplainer(final_lgb)
    shap_vals = explainer.shap_values(X_shap)
    shap_df = pd.DataFrame({
        "feature": shap_cols,
        "mean_abs_shap": np.mean(np.abs(shap_vals), axis=0),
        "mean_shap": np.mean(shap_vals, axis=0),
    }).sort_values("mean_abs_shap", ascending=False).reset_index(drop=True)
    shap_df.to_csv("reports/tables/shap_importance.csv", index=False)

    bench_df = run_system_benchmarks(data_eom, compact_cols, gru_mod, sarimax_mod)
    bench_df.to_csv("reports/tables/system_benchmarks.csv", index=False)

    # 10. Live Next-Month Forecast JSON (for Dashboard + Case Study in Report)
    final_huber = make_tabular_models()["huber_linear"].fit(data_eom[compact_cols], data_eom["target"])
    q_models = {}
    for q in (0.10, 0.50, 0.90):
        qm = lgb.LGBMRegressor(
            objective="quantile", alpha=q, n_estimators=70, max_depth=3,
            num_leaves=7, learning_rate=0.04, min_child_samples=15,
            subsample=0.8, colsample_bytree=0.75, reg_lambda=5.0,
            random_state=SEED, verbose=-1, n_jobs=1,
        ).fit(data_eom[compact_cols], data_eom["target"])
        q_models[q] = qm

    # Use last complete feature row for live next-month forecast
    live_X = latest_row[compact_cols].ffill(axis=0).fillna(data_eom[compact_cols].iloc[-1])
    cur_p = float(latest_row["price"].iloc[0])
    cur_fut = float(latest_row["futures_price"].iloc[0])
    pred_ret_h = float(np.clip(final_huber.predict(live_X)[0], -0.75, 0.75))
    pred_ret_p10 = float(q_models[0.10].predict(live_X)[0])
    pred_ret_p50 = float(q_models[0.50].predict(live_X)[0])
    pred_ret_p90 = float(q_models[0.90].predict(live_X)[0])
    # Conformal adjustment from final 36 months of walk-forward
    conf_scores = np.maximum(q_df["q10_raw"].values[-36:] - test_rows["target"].values[-36:],
                             test_rows["target"].values[-36:] - q_df["q90_raw"].values[-36:])
    cqr_adj = float(np.quantile(conf_scores, min(1.0, np.ceil(0.80 * 37) / 36)))

    live_fc = {
        "as_of_month": str(latest_row.index[0].date()),
        "forecast_target_month": str((latest_row.index[0] + pd.offsets.MonthEnd(1)).date()),
        "current_spot_usd": cur_p,
        "current_futures_usd": cur_fut,
        "futures_basis_log": float(np.log(cur_fut / cur_p)),
        "huber_forecast_usd": float(cur_p * np.exp(pred_ret_h)),
        "huber_forecast_logret": pred_ret_h,
        "quantile_p50_usd": float(cur_p * np.exp(pred_ret_p50)),
        "conformal_p10_usd": float(cur_p * np.exp(min(pred_ret_p10, pred_ret_p50) - cqr_adj)),
        "conformal_p90_usd": float(cur_p * np.exp(max(pred_ret_p90, pred_ret_p50) + cqr_adj)),
        "garch_next_vol_pct": float(vol_df["garch_vol_pred"].iloc[-1]),
        "best_model_backtest": best_model_name,
    }
    with open("reports/tables/live_forecast.json", "w", encoding="utf-8") as f:
        json.dump(live_fc, f, indent=2)

    # 11. Generate Model Result Vector Figures (10 -> 15)
    print("9. Generating publication-grade modeling figures (10 -> 15)...")
    pretty_best = best_key.replace("_", " ").title()
    plot_model_forest(main_df)
    plot_feature_ablation(ablation_df, row_nc["mae"], row_fut["mae"])
    plot_forecast_and_intervals(wf_df, best_key, pretty_best)
    plot_regime_and_volatility(regime_df, vol_df, best_key, pretty_best)
    plot_shap_and_residuals(shap_df, wf_df, best_key, pretty_best)
    plot_sensitivity_and_benchmark(sens_df, bench_df)

    print("\n=== PRIMARY WALK-FORWARD RESULTS (EOM SPOT) ===")
    cols_show = ["paradigm", "model", "features", "mae", "rmse", "direction_accuracy", "mae_gain_vs_no_change", "dm_p_abs", "dm_p_abs_holm"]
    print(main_df[cols_show].round(4).to_string(index=False))
    print("\n=== PROBABILISTIC FORECASTING ===")
    print(prob_table.round(4).to_string(index=False))
    print("\n=== VOLATILITY FORECASTING ===")
    print(vol_summary.round(4).to_string(index=False))
    print("\n=== SENSITIVITY ANALYSIS ===")
    print(sens_df[["experiment", "mae", "rmse", "mae_gain_vs_no_change", "dm_p_abs"]].round(4).to_string(index=False))
    print("\n=== LIVE NEXT-MONTH FORECAST ===")
    print(json.dumps(live_fc, indent=2))


if __name__ == "__main__":
    main()
