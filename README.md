# Natural Gas Market Analytics and Price Forecasting

> **Can multi-source energy, weather, futures, and macroeconomic signals predict next-month Henry Hub natural gas prices and risk better than a random walk or NYMEX futures?**

## Highlights
- **3 Live Keyless Data Sources (30 Series, 370k+ Audited Raw Rows, 1928–2026):** FRED (18 energy/macro/risk series), Yahoo Finance (9 equity & futures series), and NOAA NCEI (3 U.S. Heating/Cooling Degree Days & temperature series), harmonized across 4 frequencies (daily, weekly, monthly, quarterly) with SHA-256 provenance manifest (`data/raw/manifest.json`).
- **Auditable Point-in-Time Cleaning:** Zero silent deletions (`reports/tables/cleaning_log.csv`), preservation of genuine extreme events (e.g., April 20, 2020 WTI `-$36.98/bbl` and Jan 2026 Henry Hub `$30.72/MMBtu`), 4-pair cross-source verification, and strict publication-lag shifting (`CPI`, `Unemployment`, `EU Gas`, `Gas Distribution`, `NOAA Weather` shifted +1m; `GDP` shifted +3m) to prevent look-ahead bias.
- **Statistical Diagnostics & Publication Vector Visuals:** Paired ADF/KPSS stationarity tests, STL decomposition, Jarque–Bera & ARCH-LM tail/volatility tests, Kruskal–Wallis & Mann–Whitney seasonality tests, Holm-adjusted Granger causality, VIF diagnostics, and annotated historical event study.
- **Multi-Paradigm Walk-Forward Modeling (179 Months, 2012–2026):** Compares 2 strict baselines (`No-Change` and `Market Futures NG=F`) against 4 paradigms (`SARIMAX` + `GARCH(1,1)-t`, `ElasticNet` & `Huber`, `Random Forest` / `LightGBM` / `XGBoost`, and a **pure-NumPy GRU with verified BPTT `< 1e-6`**), plus **Conformalized Quantile Regression (P10–P90)**, Diebold–Mariano (HAC) tests, Moving Block Bootstrap (6-month blocks), Pesaran–Timmermann directional tests, Holm–Bonferroni multiple-testing correction, SHAP explainability, sensitivity experiments, and system benchmarks.
- **Interactive Dashboard & Bilingual Typst Reports:** 4-tab Streamlit dashboard (`app.py`) with a What-If scenario stress simulator, plus publication-ready Typst reports in both English (`docs/datascience report/main.typ`) and Vietnamese (`docs/datascience report/main_vi.typ`).

## Quickstart & Reproducibility

```bash
uv venv .venv
uv pip install --python .venv/Scripts/python.exe -r requirements.txt

# 1. End-to-end data, EDA, and modeling pipeline
python -m src.collect     # downloads raw data + manifest.json to data/raw/
python -m src.clean       # row-level audit, cross-checks, daily & point-in-time monthly tables
python -m src.eda         # statistical tests + publication vector figures (SVG/PNG)
python -m src.model       # 179-month walk-forward backtest, GARCH, conformal quantiles, SHAP

# 2. Automated QA & anti-leakage unit tests
pytest -v

# 3. Launch interactive dashboard
streamlit run app.py
```

## Repository Structure

```text
Gas-Prediction/
├── app.py                        # 4-tab interactive Streamlit analytics & What-If dashboard
├── src/
│   ├── collect.py                # Live ingestion: FRED, Yahoo Finance, NOAA NCEI (+ optional EIA)
│   ├── clean.py                  # Auditable cleaning, cross-checks, gap audit, point-in-time monthly
│   ├── features.py               # 41 features across 5 domain groups (strictly causal)
│   ├── eda.py                    # Econometric tests (ADF/KPSS/Granger/ARCH/STL) + SVG figures
│   ├── evaluate.py               # DM-test (HAC), Block Bootstrap, Pesaran-Timmermann, Holm, Pinball
│   ├── gru_numpy.py              # Pure-NumPy GRU with exact BPTT & numerical gradient check
│   ├── model.py                  # Multi-paradigm walk-forward backtest, CQR, GARCH, SHAP, benchmarks
│   └── plot_style.py             # Unified publication vector plotting theme
├── tests/
│   ├── test_pipeline.py          # Cleaning, anti-leakage, causal anomaly & GRU gradient checks
│   └── test_evaluate.py          # Metric, DM-test, Holm, bootstrap & live artifact integrity tests
├── reports/
│   ├── figures/                  # Publication SVG & PNG figures (01 through 15)
│   └── tables/                   # All audit, statistical test, backtest & benchmark CSV/JSON outputs
└── docs/datascience report/
    ├── main.typ                  # English academic report (Typst)
    ├── main_vi.typ               # Vietnamese academic report (Typst)
    └── refs.bib                  # Verified econometric & ML bibliography
```
