"""Interactive Streamlit Dashboard: Natural Gas Market Analytics & Next-Month Price Forecasting."""

import json
import os

import lightgbm as lgb
import numpy as np
import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
import streamlit as st
from sklearn.linear_model import HuberRegressor
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import StandardScaler

from src.features import FEATURE_SETS, build_features

st.set_page_config(
    page_title="Henry Hub Natural Gas Analytics & Forecasting",
    page_icon="🔥",
    layout="wide",
)

NAVY = "#1B365D"
TEAL = "#008080"
CORAL = "#D95F02"
CRIMSON = "#B22222"
AMBER = "#E69F00"


@st.cache_data
def load_artifacts():
    daily = pd.read_csv("data/processed/daily.csv", index_col="date", parse_dates=True)
    monthly = pd.read_csv("data/processed/monthly.csv", index_col="date", parse_dates=True)
    features = build_features(monthly)

    def _safe_csv(path, **kwargs):
        return pd.read_csv(path, **kwargs) if os.path.exists(path) else pd.DataFrame()

    tables = {
        "cleaning_log": _safe_csv("reports/tables/cleaning_log.csv"),
        "audit": _safe_csv("reports/tables/audit.csv"),
        "cross_check": _safe_csv("reports/tables/cross_check.csv"),
        "gas_gaps": _safe_csv("reports/tables/gas_gaps.csv"),
        "event_study": _safe_csv("reports/tables/event_study.csv"),
        "stationarity": _safe_csv("reports/tables/stationarity_tests.csv"),
        "granger": _safe_csv("reports/tables/granger_causality.csv"),
        "backtest": _safe_csv("reports/tables/backtest.csv"),
        "ablation": _safe_csv("reports/tables/feature_ablation.csv"),
        "wf_preds": _safe_csv("reports/tables/walkforward_predictions.csv", parse_dates=["feature_month", "target_month"]),
        "regime": _safe_csv("reports/tables/regime_breakdown.csv"),
        "prob": _safe_csv("reports/tables/probabilistic_results.csv"),
        "vol_summary": _safe_csv("reports/tables/volatility_forecast.csv"),
        "vol_series": _safe_csv("reports/tables/volatility_forecast_series.csv", index_col="date", parse_dates=True),
        "shap": _safe_csv("reports/tables/shap_importance.csv"),
        "sensitivity": _safe_csv("reports/tables/sensitivity_analysis.csv"),
        "benchmarks": _safe_csv("reports/tables/system_benchmarks.csv"),
    }
    live_fc = {}
    if os.path.exists("reports/tables/live_forecast.json"):
        with open("reports/tables/live_forecast.json", encoding="utf-8") as f:
            live_fc = json.load(f)
    manifest = {}
    if os.path.exists("data/raw/manifest.json"):
        with open("data/raw/manifest.json", encoding="utf-8") as f:
            manifest = json.load(f)
    return daily, monthly, features, tables, live_fc, manifest


@st.cache_resource
def fit_whatif_models(monthly):
    feats = build_features(monthly)
    cols = FEATURE_SETS["gas_futures"]
    df = feats[cols].copy()
    df["price"] = monthly["gas"]
    df["target"] = np.log(monthly["gas"].shift(-1) / monthly["gas"])
    train = df.dropna()

    huber = make_pipeline(StandardScaler(), HuberRegressor(epsilon=1.35, alpha=10.0, max_iter=500))
    huber.fit(train[cols], train["target"])

    q_mods = {}
    for q in (0.10, 0.50, 0.90):
        qm = lgb.LGBMRegressor(
            objective="quantile", alpha=q, n_estimators=70, max_depth=3,
            num_leaves=7, learning_rate=0.04, min_child_samples=15,
            subsample=0.8, colsample_bytree=0.75, reg_lambda=5.0,
            random_state=42, verbose=-1, n_jobs=1,
        ).fit(train[cols], train["target"])
        q_mods[q] = qm

    latest_x = feats[cols].ffill().iloc[-1].copy()
    latest_price = float(monthly["gas"].dropna().iloc[-1])
    return huber, q_mods, cols, latest_x, latest_price


daily, monthly, features, tables, live_fc, manifest = load_artifacts()

st.title("🔥 Natural Gas Market Analytics & Next-Month Price Forecasting")
st.caption(
    "Group 12 — IT4930 Introduction to Data Science | Live Multi-Source Pipeline (FRED + Yahoo Finance + NOAA NCEI) | "
    "Point-in-Time Walk-Forward Analytics & Conformal Uncertainty Intervals"
)

# Top KPI Strip
k1, k2, k3, k4, k5 = st.columns(5)
if live_fc:
    cur_p = live_fc["current_spot_usd"]
    fc_p = live_fc["huber_forecast_usd"]
    delta_pct = (fc_p / cur_p - 1.0) * 100.0
    k1.metric("Latest Henry Hub EOM", f"${cur_p:.2f}/MMBtu", f"As of {live_fc['as_of_month']}")
    k2.metric(f"Forecast ({live_fc['forecast_target_month'][:7]})", f"${fc_p:.2f}/MMBtu", f"{delta_pct:+.1f}% vs spot")
    k3.metric("Calibrated 80% Band", f"${live_fc['conformal_p10_usd']:.2f} – ${live_fc['conformal_p90_usd']:.2f}", "Conformal P10–P90")
    k4.metric("GARCH Next-Month Vol", f"{live_fc['garch_next_vol_pct']:.1f}%", "Student-t GARCH(1,1)")
if manifest:
    k5.metric("Audited Raw Rows", f"{manifest.get('total_rows', 0):,}", f"{manifest.get('total_series', 0)} series / 3 sources")

tab1, tab2, tab3, tab4 = st.tabs([
    "📊 1. Market & Data Audit",
    "🔬 2. EDA & Drivers",
    "🤖 3. Walk-Forward Backtest",
    "🎯 4. Forecast & What-If Simulator",
])

# ---------------------------------------------------------------------------
# TAB 1: Market Overview & Data Quality Audit
# ---------------------------------------------------------------------------
with tab1:
    st.subheader("Henry Hub Spot vs. Front-Month Futures & Global Benchmarks")
    min_yr = int(daily["gas"].dropna().index.min().year)
    max_yr = int(daily["gas"].dropna().index.max().year)
    yr_range = st.slider("Select Date Range", min_yr, max_yr, (2000, max_yr))

    sub_d = daily.loc[f"{yr_range[0]}-01-01":f"{yr_range[1]}-12-31"]
    fig_p = go.Figure()
    fig_p.add_trace(go.Scatter(x=sub_d.index, y=sub_d["gas"], name="Henry Hub Spot (FRED)", line=dict(color=NAVY, width=1.6)))
    if "gas_futures" in sub_d.columns:
        fig_p.add_trace(go.Scatter(x=sub_d.index, y=sub_d["gas_futures"], name="Front-Month Futures (NG=F)", line=dict(color=CORAL, width=1.2, dash="dot")))
    fig_p.update_layout(height=390, yaxis_title="$/MMBtu", margin=dict(l=20, r=20, t=30, b=20), legend=dict(orientation="h", y=1.08))
    st.plotly_chart(fig_p, use_container_width=True)

    c1, c2 = st.columns(2)
    with c1:
        st.markdown("#### Cross-Source Verification (FRED vs. Yahoo vs. Monthly Ref)")
        st.dataframe(tables["cross_check"], use_container_width=True, hide_index=True)
        st.markdown("#### Major Historical Shock Episodes (Event Study)")
        st.dataframe(tables["event_study"], use_container_width=True, hide_index=True)
    with c2:
        st.markdown("#### Row-Level Data Cleaning Audit Log")
        st.dataframe(tables["cleaning_log"], use_container_width=True, hide_index=True)

# ---------------------------------------------------------------------------
# TAB 2: Interactive EDA & Fundamental Drivers
# ---------------------------------------------------------------------------
with tab2:
    st.subheader("Dynamic Market Linkages & Statistical Diagnostics")
    c_left, c_right = st.columns([1.25, 1.0])

    with c_left:
        win = st.slider("Rolling Correlation Window (months)", 12, 60, 36, step=6)
        gas_lr = np.log(monthly["gas"] / monthly["gas"].shift(1))
        drivers = {
            "WTI Crude": np.log(monthly["wti"].where(monthly["wti"] > 0) / monthly["wti"].where(monthly["wti"] > 0).shift(1)),
            "EU Natural Gas": np.log(monthly["eu_gas"] / monthly["eu_gas"].shift(1)),
            "S&P 500": np.log(monthly["sp500"] / monthly["sp500"].shift(1)),
            "USD Index": np.log(monthly["usd_index"] / monthly["usd_index"].shift(1)),
        }
        fig_rc = go.Figure()
        for name, ser in drivers.items():
            rc = gas_lr.rolling(win).corr(ser).loc["2000":]
            fig_rc.add_trace(go.Scatter(x=rc.index, y=rc.values, name=name))
        fig_rc.add_hline(y=0, line_dash="dash", line_color="gray")
        fig_rc.update_layout(
            title=f"{win}-Month Rolling Correlation with Henry Hub Monthly Log-Return",
            yaxis_title="Pearson r", height=370, margin=dict(l=20, r=20, t=40, b=20),
        )
        st.plotly_chart(fig_rc, use_container_width=True)

    with c_right:
        seas_df = pd.DataFrame({
            "Month": monthly.index.month,
            "LogReturnPct": np.log(monthly["gas"] / monthly["gas"].shift(1)) * 100.0,
        }).dropna()
        seas_df["Season"] = np.where(seas_df["Month"].isin([11, 12, 1, 2, 3]), "Withdrawal (Nov–Mar)", "Injection (Apr–Oct)")
        fig_s = px.box(
            seas_df, x="Month", y="LogReturnPct", color="Season",
            color_discrete_map={"Withdrawal (Nov–Mar)": TEAL, "Injection (Apr–Oct)": "#8CA9C4"},
            title="Monthly Log-Return Seasonality (Withdrawal vs. Injection)",
        )
        fig_s.add_hline(y=0, line_dash="dash", line_color=CRIMSON)
        fig_s.update_layout(height=370, yaxis_title="Monthly Log-Return (%)", margin=dict(l=20, r=20, t=40, b=20))
        st.plotly_chart(fig_s, use_container_width=True)

    c_stat, c_gr = st.columns(2)
    with c_stat:
        st.markdown("#### Paired Stationarity Tests (ADF & KPSS)")
        st.dataframe(tables["stationarity"], use_container_width=True, hide_index=True)
    with c_gr:
        st.markdown("#### Granger Causality Tests (Top Predictive Drivers, Holm-Adjusted)")
        if not tables["granger"].empty:
            st.dataframe(tables["granger"].sort_values("min_p").head(12), use_container_width=True, hide_index=True)

# ---------------------------------------------------------------------------
# TAB 3: Walk-Forward Backtest & Regime Explorer
# ---------------------------------------------------------------------------
with tab3:
    st.subheader("Expanding Walk-Forward Backtest (2012–2026) & Statistical Inference")

    if not tables["backtest"].empty:
        st.dataframe(
            tables["backtest"][[
                "paradigm", "model", "features", "mae", "rmse", "smape",
                "direction_accuracy", "mae_gain_vs_no_change", "gain_ci_low", "gain_ci_high",
                "dm_p_abs", "dm_p_abs_holm",
            ]].round(4),
            use_container_width=True,
            hide_index=True,
        )

    wf = tables["wf_preds"]
    if not wf.empty:
        regime_filter = st.radio(
            "Filter Evaluation Regime:",
            ["All (2012–2026)", "Calm (2012–2019)", "Crisis/Shock (2020–2026)", "Withdrawal (Nov–Mar)", "Injection (Apr–Oct)"],
            horizontal=True,
        )
        sub_wf = wf.copy()
        if regime_filter == "Calm (2012–2019)":
            sub_wf = sub_wf[sub_wf["target_month"] < "2020-01-01"]
        elif regime_filter == "Crisis/Shock (2020–2026)":
            sub_wf = sub_wf[sub_wf["target_month"] >= "2020-01-01"]
        elif regime_filter == "Withdrawal (Nov–Mar)":
            sub_wf = sub_wf[sub_wf["target_month"].dt.month.isin([11, 12, 1, 2, 3])]
        elif regime_filter == "Injection (Apr–Oct)":
            sub_wf = sub_wf[~sub_wf["target_month"].dt.month.isin([11, 12, 1, 2, 3])]

        model_choices = st.multiselect(
            "Models to Overlay:",
            ["no_change", "market_futures", "huber_linear", "lightgbm_huber", "sarimax", "numpy_gru", "ensemble_top3"],
            default=["market_futures", "huber_linear", "ensemble_top3"],
        )

        fig_wf = go.Figure()
        fig_wf.add_trace(go.Scatter(
            x=pd.concat([sub_wf["target_month"], sub_wf["target_month"][::-1]]),
            y=pd.concat([sub_wf["p90_cal"], sub_wf["p10_cal"][::-1]]),
            fill="toself", fillcolor="rgba(0,128,128,0.16)", line=dict(color="rgba(0,0,0,0)"),
            name="Calibrated 80% Conformal Band (P10–P90)",
        ))
        fig_wf.add_trace(go.Scatter(x=sub_wf["target_month"], y=sub_wf["actual_price"], name="Actual Spot", line=dict(color="#111111", width=2.0)))
        palette_line = {"no_change": "#888", "market_futures": AMBER, "huber_linear": CORAL, "lightgbm_huber": TEAL, "sarimax": "#7570B3", "numpy_gru": CRIMSON, "ensemble_top3": NAVY}
        for mc in model_choices:
            if mc in sub_wf.columns:
                fig_wf.add_trace(go.Scatter(x=sub_wf["target_month"], y=sub_wf[mc], name=mc, line=dict(color=palette_line.get(mc, NAVY), width=1.4, dash="dot")))
        fig_wf.update_layout(height=400, yaxis_title="$/MMBtu", title=f"Walk-Forward Forecast — {regime_filter}", margin=dict(l=20, r=20, t=40, b=20))
        st.plotly_chart(fig_wf, use_container_width=True)

    c_prob, c_shap = st.columns(2)
    with c_prob:
        st.markdown("#### Probabilistic Intervals & Volatility Forecast")
        st.dataframe(tables["prob"].round(4), use_container_width=True, hide_index=True)
        st.dataframe(tables["vol_summary"].round(4), use_container_width=True, hide_index=True)
    with c_shap:
        st.markdown("#### Feature Explainability (Top LightGBM SHAP Drivers)")
        if not tables["shap"].empty:
            fig_sh = px.bar(
                tables["shap"].head(10).iloc[::-1],
                x="mean_abs_shap", y="feature", orientation="h",
                color_discrete_sequence=[NAVY],
                title="Top 10 Mean |SHAP| Impact on Next-Month Log-Return",
            )
            fig_sh.update_layout(height=340, margin=dict(l=10, r=10, t=35, b=10))
            st.plotly_chart(fig_sh, use_container_width=True)

# ---------------------------------------------------------------------------
# TAB 4: Live Next-Month Forecast & What-If Scenario Simulator
# ---------------------------------------------------------------------------
with tab4:
    st.subheader("Interactive What-If Scenario Stress Testing")
    st.markdown(
        "Adjust key market drivers relative to the latest observed month to see how the trained **Huber Linear** "
        "and **Quantile LightGBM (P10 / P50 / P90)** models update their next-month Henry Hub forecast."
    )

    huber_mod, q_mods, cols_wf, base_x, base_price = fit_whatif_models(monthly)

    sc1, sc2, sc3, sc4 = st.columns(4)
    delta_basis = sc1.slider("Spot–Futures Basis Shift (log %)", -30.0, 30.0, 0.0, step=2.5) / 100.0
    delta_ret1m = sc2.slider("Prior-Month Gas Return Shock (%)", -40.0, 40.0, 0.0, step=5.0) / 100.0
    delta_vol = sc3.slider("Intra-Month Volatility Multiplier", 0.5, 2.5, 1.0, step=0.1)
    delta_oil_ratio = sc4.slider("Oil/Gas Ratio Shift (log %)", -30.0, 30.0, 0.0, step=5.0) / 100.0

    scen_x = base_x.copy()
    scen_x["futures_basis"] = base_x["futures_basis"] + delta_basis
    scen_x["gas_logret_1m"] = base_x["gas_logret_1m"] + delta_ret1m
    scen_x["gas_volatility"] = base_x["gas_volatility"] * delta_vol
    scen_x["oil_gas_log_ratio"] = base_x["oil_gas_log_ratio"] + delta_oil_ratio

    X_base_df = pd.DataFrame([base_x[cols_wf]])
    X_scen_df = pd.DataFrame([scen_x[cols_wf]])

    base_hat = base_price * np.exp(float(np.clip(huber_mod.predict(X_base_df)[0], -0.75, 0.75)))
    scen_hat = base_price * np.exp(float(np.clip(huber_mod.predict(X_scen_df)[0], -0.75, 0.75)))
    scen_p10 = base_price * np.exp(float(q_mods[0.10].predict(X_scen_df)[0]))
    scen_p50 = base_price * np.exp(float(q_mods[0.50].predict(X_scen_df)[0]))
    scen_p90 = base_price * np.exp(float(q_mods[0.90].predict(X_scen_df)[0]))

    m1, m2, m3, m4 = st.columns(4)
    m1.metric("Current Spot", f"${base_price:.2f}")
    m2.metric("Baseline Forecast", f"${base_hat:.2f}")
    m3.metric("What-If Huber Forecast", f"${scen_hat:.2f}", f"{(scen_hat - base_hat):+.2f} vs baseline")
    m4.metric("What-If Quantile Band", f"${min(scen_p10, scen_p50):.2f} – ${max(scen_p90, scen_p50):.2f}", f"Median ${scen_p50:.2f}")

    comp_bar = pd.DataFrame({
        "Estimate": ["Current Spot", "Baseline Forecast", "What-If P10", "What-If Huber", "What-If P90"],
        "Price ($/MMBtu)": [base_price, base_hat, min(scen_p10, scen_p50), scen_hat, max(scen_p90, scen_p50)],
        "Color": ["#5B6C7D", NAVY, TEAL, CORAL, CRIMSON],
    })
    fig_sc = px.bar(comp_bar, x="Estimate", y="Price ($/MMBtu)", color="Estimate",
                    color_discrete_sequence=comp_bar["Color"].tolist(),
                    text_auto=".2f", title="Scenario Forecast Comparison ($/MMBtu)")
    fig_sc.update_layout(showlegend=False, height=340, margin=dict(l=20, r=20, t=40, b=20))
    st.plotly_chart(fig_sc, use_container_width=True)
