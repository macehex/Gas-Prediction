"""Integration and verification tests for modeling outputs, probabilistic calibration, and reproducibility."""

import json
import os

import pandas as pd
import pytest


def test_backtest_table_has_all_paradigms_and_179_months():
    df = pd.read_csv("reports/tables/backtest.csv")
    paradigms = set(df["paradigm"].unique())
    assert {"Baseline", "Linear", "Tree/GBDT", "Statistical", "Deep Learning", "Ensemble"}.issubset(paradigms)
    assert (df["months"] == 179).all()
    assert (df["mae"] > 0).all()
    assert (df["rmse"] >= df["mae"]).all()


def test_feature_ablation_covers_all_seven_sets():
    df = pd.read_csv("reports/tables/feature_ablation.csv")
    expected = {
        "gas_only", "gas_futures", "gas_fundamentals",
        "gas_oil", "gas_macro_fin", "gas_futures_fund", "all_features",
    }
    assert set(df["features"].unique()) == expected
    assert len(df) == 21


def test_probabilistic_conformal_improves_coverage_and_pinball():
    df = pd.read_csv("reports/tables/probabilistic_results.csv")
    cqr = df[df["method"].str.contains("Conformalized")].iloc[0]
    raw = df[df["method"].str.contains("Raw")].iloc[0]
    rw = df[df["method"].str.contains("Gaussian")].iloc[0]
    assert cqr["mean_pinball"] < rw["mean_pinball"]
    assert cqr["coverage_80_pct"] > raw["coverage_80_pct"]
    assert 72.0 <= cqr["coverage_80_pct"] <= 88.0


def test_gru_gradient_check_artifact_all_passed():
    df = pd.read_csv("reports/tables/gru_gradient_check.csv")
    assert len(df) == 9
    assert df["pass_1e_6"].all()
    assert df["max_rel_error"].max() < 1e-6


def test_volatility_forecast_table_valid():
    df = pd.read_csv("reports/tables/volatility_forecast.csv")
    assert len(df) == 3
    assert (df["mae_vol_pct"] > 0).all()


def test_sensitivity_and_regime_tables_complete():
    sens = pd.read_csv("reports/tables/sensitivity_analysis.csv")
    reg = pd.read_csv("reports/tables/regime_breakdown.csv")
    assert len(sens) >= 6
    assert len(reg) == 7
    assert reg["months"].iloc[0] == 179


def test_shap_and_system_benchmarks_valid():
    shap_df = pd.read_csv("reports/tables/shap_importance.csv")
    bench_df = pd.read_csv("reports/tables/system_benchmarks.csv")
    assert len(shap_df) >= 15
    assert (shap_df["mean_abs_shap"] >= 0).all()
    assert len(bench_df) >= 6
    assert (bench_df["fit_time_s"] > 0).all()


def test_live_forecast_json_ordering_and_bounds():
    with open("reports/tables/live_forecast.json", encoding="utf-8") as f:
        fc = json.load(f)
    assert fc["current_spot_usd"] > 0
    assert fc["huber_forecast_usd"] > 0
    assert fc["conformal_p10_usd"] <= fc["quantile_p50_usd"] <= fc["conformal_p90_usd"]
    assert fc["garch_next_vol_pct"] > 0


def test_all_fifteen_vector_svg_figures_exist():
    expected = [
        "01_missing_by_series.svg",
        "02_prices.svg",
        "03_gas_spot_vs_futures.svg",
        "04_distributions.svg",
        "05_seasonality.svg",
        "06_volatility.svg",
        "07_correlations.svg",
        "08_lags.svg",
        "09_rolling_correlation.svg",
        "10_model_forest_plot.svg",
        "11_feature_ablation.svg",
        "12_forecast_and_intervals.svg",
        "13_regime_and_volatility.svg",
        "14_shap_explainability.svg",
        "15_sensitivity_and_benchmark.svg",
    ]
    for fn in expected:
        p = os.path.join("reports", "figures", fn)
        assert os.path.exists(p) and os.path.getsize(p) > 5000, f"Missing or tiny SVG: {p}"


def test_deep_analysis_and_economic_artifacts_exist():
    tables = [
        "yearly_breakdown.csv",
        "worst_errors_top10.csv",
        "window_sensitivity.csv",
        "elasticnet_alpha_sweep.csv",
        "gru_seqlen_sweep.csv",
        "gru_convergence.csv",
        "calendar_month_errors.csv",
        "economic_simulation.csv",
    ]
    for fn in tables:
        p = os.path.join("reports", "tables", fn)
        assert os.path.exists(p) and os.path.getsize(p) > 100, f"Missing deep table: {p}"
    for fn in [
        "16_whatif_case_study.svg",
        "17_yearly_mae_heatmap.svg",
        "18_hyperparam_and_gru.svg",
        "19_calendar_and_relative_ratios.svg",
        "20_module_dependency.svg",
        "21_use_case_diagram.svg",
        "22_economic_and_qa.svg",
    ]:
        p = os.path.join("reports", "figures", fn)
        assert os.path.exists(p) and os.path.getsize(p) > 5000, f"Missing deep SVG: {p}"
