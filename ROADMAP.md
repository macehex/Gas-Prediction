# Roadmap

## 1. Collect & Provenance
- [x] Download FRED (18 series), Yahoo Finance (9 series), and NOAA NCEI weather (3 series) into `data/raw/`
- [x] Generate SHA-256 checksum provenance manifest (`data/raw/manifest.json`)
- [ ] Optional: EIA API download (enabled automatically when `EIA_API_KEY` is set)

## 2. Clean & Quality Assurance
- [x] Row-level auditable status labeling (`cleaning_log.csv`)
- [x] Preserve genuine extreme shocks (e.g., negative WTI April 2020) and flag extreme moves
- [x] Cross-check overlapping sources (FRED vs. Yahoo Gas, WTI, VIX & daily-to-monthly Henry Hub reference)
- [x] Audit Henry Hub data gaps (`gas_gaps.csv`) and handle March 2004 outage transparently
- [x] Build strict point-in-time monthly table respecting publication lags (+ unshifted table for leakage sensitivity)
- [x] Automated unit & anti-leakage test suite (`pytest`)

## 3. Statistical EDA & Vector Visuals
- [x] Stationarity tests (ADF + KPSS), STL decomposition, Jarque–Bera & ARCH-LM tail/volatility tests
- [x] Seasonality tests (Kruskal–Wallis & Mann–Whitney Withdrawal vs. Injection)
- [x] Granger causality (Holm-adjusted), VIF multicollinearity, and historical Event Study
- [x] Publication-grade vector SVG figures (`01` through `09`)

## 4. Multi-Paradigm Modeling & Rigorous Evaluation
- [x] Baselines: Random Walk (`No-Change`) & Market-Implied Front-Month Futures (`NG=F`)
- [x] 4 Paradigms: SARIMAX + GARCH(1,1)-t, ElasticNet/Huber/Ridge, RF/LightGBM/XGBoost, Pure-NumPy GRU (BPTT verified `< 1e-6`)
- [x] Probabilistic forecasting: Conformalized Quantile Regression (P10–P90)
- [x] Walk-forward inference: Diebold–Mariano (HAC), Moving Block Bootstrap (6m), Pesaran–Timmermann, Holm–Bonferroni
- [x] Feature ablation, regime breakdown, SHAP explainability, dual-target & leakage sensitivity, system benchmarks

## 5. Product & Bilingual Academic Reports
- [x] Interactive 4-tab Streamlit Dashboard with What-If stress simulator (`app.py`)
- [x] English (`main.typ`) & Vietnamese (`main_vi.typ`) Typst reports compiled to PDF
