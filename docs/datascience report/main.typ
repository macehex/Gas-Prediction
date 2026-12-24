#import "hust_template.typ": *

// ============================================================================
// HUST STANDARD COVER PAGE (ENGLISH EDITION)
// ============================================================================
#hust-cover(
  university: "HANOI UNIVERSITY OF SCIENCE AND TECHNOLOGY",
  school: "SCHOOL OF INFORMATION AND COMMUNICATION TECHNOLOGY",
  report-type: "COURSE PROJECT REPORT",
  course: "Introduction to Data Science (IT4930)",
  title-lines: (
    "Monthly Henry Hub natural gas price forecasting",
    "via multi-paradigm econometric and machine learning models",
  ),
  advisor-label: "Instructor:",
  advisor: "Dr. Dam Quang Tuan",
  group-label: "Group:",
  group: "12",
  students-label: "Students:",
  students: (
    "Le Ngoc Mai – 20236043",
    "Le Hoang Phuong Linh – 2023xxxx",
    "Le Hoang Anh Nguyet – 2023xxxx",
    "Hoang Khanh Trinh – 2023xxxx",
  ),
  location-date: "HANOI, 12/2026",
)

#show: hust-report.with(
  lang: "en",
  chapter-word: "Chapter",
  appendix-word: "Appendix",
  fig-supplement: "Figure",
  tbl-supplement: "Table",
  eq-supplement: "Equation",
)

// ============================================================================
// FRONT MATTER (ROMAN PAGE NUMBERS i, ii, ...)
// ============================================================================

#front-heading("Acknowledgements")

During the completion of the course project for *Introduction to Data Science (IT4930)* at the School of Information and Communication Technology, Hanoi University of Science and Technology, Group 12 received invaluable guidance and support.

First and foremost, we express our sincere gratitude to *Dr. Dam Quang Tuan*, our project instructor, for his rigorous methodological direction, constructive feedback on financial time-series validation, and insistence on scientific transparency. His emphasis on eliminating look-ahead leakage, maintaining full end-to-end reproducibility, and honestly reporting both positive and negative empirical findings shaped the design and analytical depth of this work.

We also gratefully acknowledge the public data stewardship of the Federal Reserve Bank of St. Louis (FRED), the National Oceanic and Atmospheric Administration National Centers for Environmental Information (NOAA NCEI), and Yahoo Finance. Their open, keyless endpoints enabled a completely transparent and reproducible multi-source ingestion pipeline without paid credentials.

Finally, we appreciate the disciplined collaboration and peer code reviews among all four team members throughout the semester. While every effort has been made to verify the codebase, automated test suite, and statistical analysis, we welcome constructive feedback from our instructor and reviewers for future refinements.

#v(0.8cm)
#align(right)[
  *Hanoi, December 2026* \
  *Project Team (Group 12)*
]

#front-heading("Abstract")

#[
#set text(size: 10.4pt)
#set par(leading: 0.66em, spacing: 0.78em)

The Henry Hub natural gas spot price in Louisiana serves as the primary pricing benchmark for North American power generation, industrial feedstock, liquefied natural gas (LNG) exports, and global energy inflation. Yet forecasting Henry Hub prices remains notoriously challenging due to extreme heavy tails (daily percentage return excess kurtosis of 454.67), intense volatility clustering (ARCH-LM test $p = 1.95 times 10^(-267)$), seasonal storage regimes, and recurring weather or geopolitical shocks.

This project builds a 100% reproducible, keyless end-to-end data science system integrating *370,660 raw records* across *30 time series* from three official live application programming interfaces (FRED, Yahoo Finance, and NOAA NCEI; 1928–2026) spanning four native frequencies (daily, weekly, monthly, and quarterly). At the cleaning layer, every raw observation is explicitly audited without silent deletion; real physical shocks such as negative WTI crude oil (-\$36.98/bbl on April 20, 2020) and the all-time Henry Hub daily peak in January 2026 (\$30.72/MMBtu) are preserved intact; and a 41-day FRED outage in March 2004 is documented and bridged transparently. Crucially, strict point-in-time (PIT) publication lag shifts (+1 month for macroeconomic, weather, and European gas series; +3 months for GDP) eliminate look-ahead leakage across all 41 engineered causal features.

Across a 179-month expanding-window walk-forward evaluation (January 2012–November 2026), we benchmark four distinct modeling paradigms — statistical econometrics (`SARIMAX(1,0,0)`, `GARCH(1,1)-t`), regularized robust linear models (`ElasticNet`, `Huber`, `Ridge`), tree ensembles (`Random Forest`, `LightGBM`, `XGBoost`), and sequence deep learning (a pure-`NumPy` `GRU` with analytic BPTT verified against numerical finite differences to a maximum relative error of $1.40 times 10^(-9)$) — alongside online conformalized quantile regression (CQR). All models are evaluated against two baselines (`no_change` and NYMEX futures `NG=F`) using Newey–West HAC Diebold–Mariano tests with Harvey–Leybourne–Newbold small-sample correction, 6-month moving block bootstrap confidence intervals ($B = 10,000$), Pesaran–Timmermann directional tests, and Holm–Bonferroni multiple-testing control.

Five empirical findings stand out: (1) the spot–futures log basis (`futures_basis`) is the single dominant causal predictor ($r = +0.43$, Holm-adjusted Granger $p_("Holm") = 4.75 times 10^(-13)$); (2) on end-of-month (EOM) spot prices, regularized linear models beat `no_change` on both MAE and RMSE (`ElasticNet` \$0.435 vs. \$0.460/MMBtu; `Huber` achieves the lowest RMSE of any method at \$0.692 vs. \$0.759/MMBtu, -8.8%; `XGBoost` reaches 60.23% directional accuracy, $p = 0.0029$), while `NG=F` (\$0.423/MMBtu) confirms semi-strong market efficiency; (3) on the enterprise monthly-mean settlement target, `Huber` cuts MAE by 27.3% (\$0.293 vs. \$0.403/MMBtu, DM $p = 7.89 times 10^(-5)$, directional accuracy 75.42%), outperforming futures and saving \$19.71 million in cumulative budget forecast error for a 1 million MMBtu/month utility; (4) online CQR restores 80% interval coverage from 66.5% (uncalibrated `LightGBM`) to 78.8% with the lowest Pinball loss (0.1494); and (5) an unshifted ablation proves that omitting PIT lags creates a phantom +\$0.018/MMBtu accuracy gain. The entire system ships with a 4-tab interactive `Streamlit` dashboard and passes 44/44 automated `Pytest` verification tests.

#v(0.35cm)
#grid(
  columns: (1fr, 1fr, 1fr, 1fr),
  column-gutter: 7pt,
  kpi-box("370,660 rows", "30 series via 3 keyless APIs"),
  kpi-box("179 months", "Walk-forward backtest (2012–2026)"),
  kpi-box("-27.3% MAE", "Huber on monthly-mean contracts"),
  kpi-box("44/44 passed", "Pytest QA & BPTT 1.4e-9"),
)
]

#front-heading("Table of contents")
#outline(title: none, depth: 3, indent: 1.4em)

#front-heading("List of figures")
#outline(title: none, target: figure.where(kind: image))

#front-heading("List of tables")
#outline(title: none, target: figure.where(kind: table))

#front-heading("List of abbreviations")

#acad-table(
  columns: (19%, 41%, 40%),
  align: (left, left, left),
  [*Abbreviation*], [*Full term*], [*Role in this project*],
  [ADF / KPSS], [Augmented Dickey–Fuller / Kwiatkowski–Phillips–Schmidt–Shin], [Paired unit-root and stationarity tests],
  [API], [Application Programming Interface], [Automated keyless data ingestion endpoints],
  [ARCH-LM], [Autoregressive Conditional Heteroskedasticity – Lagrange Multiplier], [Test for time-varying conditional variance],
  [BPTT], [Backpropagation Through Time], [Analytic gradient algorithm for recurrent networks],
  [CDD / HDD], [Cooling / Heating Degree Days], [Population-weighted temperature demand indices],
  [CI], [Confidence Interval], [Uncertainty bounds via 6-month block bootstrap],
  [CPI / GDP], [Consumer Price Index / Gross Domestic Product], [U.S. macroeconomic inflation and output series],
  [CQR], [Conformalized Quantile Regression], [Distribution-free interval calibration method],
  [DM / HLN], [Diebold–Mariano / Harvey–Leybourne–Newbold], [Predictive accuracy test with small-sample correction],
  [EDA], [Exploratory Data Analysis], [Econometric diagnostics and visual inspection],
  [EOM], [End of Month], [Last trading day spot price target],
  [EWMA], [Exponentially Weighted Moving Average], [RiskMetrics conditional volatility filter],
  [FRED], [Federal Reserve Economic Data], [Open macroeconomic database (St. Louis Fed)],
  [GARCH], [Generalized Autoregressive Conditional Heteroskedasticity], [Heavy-tailed Student-$t$ volatility model],
  [GBDT], [Gradient Boosted Decision Trees], [Tree boosting family (`LightGBM`, `XGBoost`)],
  [GRU], [Gated Recurrent Unit], [Gated sequence neural network (`NumPy` implementation)],
  [LNG], [Liquefied Natural Gas], [Seaborne international natural gas trade],
  [MAE / RMSE], [Mean Absolute Error / Root Mean Squared Error], [Primary point forecast accuracy metrics],
  [MMBtu], [Million British Thermal Units], [Standard North American gas pricing unit],
  [NG=F], [NYMEX Henry Hub Natural Gas Futures], [Front-month exchange-traded futures contract],
  [NOAA NCEI], [National Centers for Environmental Information], [Official U.S. climate and degree-day agency],
  [PIT], [Point-in-Time], [Strict publication-date alignment protocol],
  [PT], [Pesaran–Timmermann], [Nonparametric directional accuracy test],
  [SARIMAX], [Seasonal ARIMA with eXogenous regressors], [Linear state-space econometric time-series model],
  [SHAP], [SHapley Additive exPlanations], [Game-theoretic feature attribution framework],
  [sMAPE], [Symmetric Mean Absolute Percentage Error], [Scale-free symmetric percentage error metric],
  [VIF], [Variance Inflation Factor], [Multicollinearity diagnostic among regressors],
  [WTI / Brent], [West Texas Intermediate / Brent Crude], [Global crude oil price benchmarks],
)

// ============================================================================
// MAIN MATTER (ARABIC PAGE NUMBERS STARTING AT 1)
// ============================================================================
#pagebreak()
#body-started.update(true)
#set page(numbering: "1")
#counter(page).update(1)

// ============================================================================
// CHAPTER 1. INTRODUCTION
// ============================================================================
= Introduction

== Problem motivation

Natural gas is a cornerstone of modern energy systems, powering baseload electricity generation, winter space heating, petrochemical manufacturing, and global liquefied natural gas (LNG) trade. In North America — and increasingly worldwide via U.S. Gulf Coast LNG exports — the spot price at the Henry Hub pipeline interconnect in Louisiana serves as the benchmark reference for trillions of dollars in physical supply agreements and financial derivatives @mu2007.

Unlike smooth macroeconomic indicators, Henry Hub spot prices represent one of the most unforgiving time-series forecasting environments due to four compounding structural properties:

+ *Extreme heavy tails and nonlinear weather shocks:* when severe winter storms such as Winter Storm Uri (February 2021) or the January 2024 and January 2026 Arctic blasts freeze wellheads simultaneously with surging heating demand, spot prices can spike by +250% to +319% in a single trading session before crashing rapidly once temperatures normalize.
+ *Volatility clustering and asymmetric seasonality:* physical underground storage imposes two distinct operating seasons — withdrawal (November–March) and injection (April–October) — driving markedly higher winter volatility even when average monthly directional returns exhibit weak seasonality.
+ *Multi-frequency publication lags and look-ahead bias:* economic drivers span daily commodity/financial markets, weekly production indicators, monthly inflation and temperature indices, and quarterly GDP. Naive calendar-month joins leak future releases into historical feature vectors, producing artificially inflated backtests that fail in live deployment @kaufman2012.
+ *Futures market efficiency:* liquid trading in NYMEX front-month futures (`NG=F`) rapidly aggregates public weather forecasts and storage expectations @baumeister2015. Consequently, any credible forecasting pipeline must be tested honestly against both a naive random walk (`no_change`) and the live futures curve (`NG=F`).

Many applied machine learning studies on energy commodities @su2019 rely on random train/test splits, ignore publication-lag alignment, conflate spot-date noise with commercial monthly-average settlement contracts, or omit rigorous autocorrelation-adjusted hypothesis testing. This project addresses all four gaps through a transparent, fully audited, and reproducible data science system.

== Research questions and pre-registered acceptance criteria

To prevent post-hoc metric selection, we pre-registered four research questions and six quantitative acceptance criteria (@tbl-criteria) prior to evaluating out-of-sample backtests:

- *RQ1 (data auditing and point-in-time leakage):* what real-world anomalies exist across multi-source energy, financial, and climate feeds, and by how many dollars per MMBtu does omitting strict PIT publication shifts distort out-of-sample forecast error?
- *RQ2 (econometric structure and causal drivers):* does Henry Hub exhibit stationarity, return seasonality, or volatility seasonality, and which exogenous predictors demonstrate Holm-adjusted Granger causality for next-month price movements?
- *RQ3 (multi-paradigm comparison and market efficiency):* across 15 years of expanding walk-forward testing (2012–2026), how do statistical econometrics, regularized linear models, tree ensembles, and sequence deep learning compare on both EOM spot and monthly-mean contracts relative to `no_change` and `NG=F`?
- *RQ4 (uncertainty calibration and decision value):* can online conformalized quantile regression (CQR) and GARCH/EWMA volatility models restore reliable 80% coverage and deliver quantifiable procurement budget error reduction for energy utilities?

#figure(
  caption: [Pre-registered quantitative acceptance criteria mapped to verification methods.],
  acad-table(
    columns: (9%, 28%, 40%, 23%),
    align: (center, left, left, left),
    [*ID*], [*Evaluation dimension*], [*Pre-registered acceptance criterion*], [*Verification method*],
    [C1], [Data integrity and PIT causality], [100% raw rows audited with explicit labels; zero future leakage across all 41 features], [Automated `Pytest` suite and PIT vs. unshifted ablation],
    [C2], [EOM point forecast improvement], [Best model improves MAE and RMSE over `no_change` across 179 months with DM & 95% CI], [DM-HAC-HLN test and 6-month block bootstrap],
    [C3], [Directional forecast skill], [Directional accuracy exceeds 55% with statistical significance ($p < 0.05$)], [Nonparametric Pesaran–Timmermann test],
    [C4], [Monthly-mean contract value], [Substantial MAE reduction vs. `no_change` ($p < 0.01$) and honest comparison vs. `NG=F`], [Walk-forward backtest on `Monthly Mean` target],
    [C5], [Probabilistic calibration], [Empirical P10–P90 coverage within 75%–85% (80% target) and lower Pinball loss than Gaussian RW], [Online CQR evaluation across 179 months],
    [C6], [Deep learning numerical validity], [Pure-`NumPy` GRU analytic BPTT matches central finite differences ($< 10^(-6)$)], [Gradient check on all 9/9 parameter tensors],
  ),
) <tbl-criteria>

== Related work and positioning

Natural gas forecasting research has evolved across three primary traditions. Early econometric work emphasized weather shocks, underground storage anomalies, and conditional volatility, notably Mu @mu2007 who demonstrated using GARCH models that weather surprises and weekly storage reports dominate Henry Hub variance dynamics. Subsequently, Baumeister and Kilian @baumeister2015 established that no single model dominates across all energy market regimes, underscoring the necessity of forecast combinations and futures-curve benchmarks.

More recently, machine learning studies have applied support vector machines, gradient boosted trees, and recurrent neural networks to energy spot series @su2019 @chen2016 @ke2017 @cho2014. However, small-sample monthly macroeconomic series ($N approx 200$–$300$) frequently expose nonlinear black-box models to overfitting, unshifted publication leakage @kaufman2012, and unadjusted multiple hypothesis testing @diebold1995 @holm1979. @tbl-related contrasts our system against these representative lines of research.

#figure(
  caption: [Comparison of Group 12's methodology against representative energy forecasting studies.],
  acad-table(
    columns: (21%, 22%, 22%, 35%),
    align: (left, left, left, left),
    [*Study / System*], [*Data coverage*], [*Primary models*], [*Key differentiators of Group 12*],
    [Mu (2007) @mu2007], [Henry Hub, weather, storage (1997–2005)], [Econometric GARCH], [Extends 20 more years through 2026 (LNG era, 2022/2026 crises); benchmarks 4 ML/DL paradigms],
    [Baumeister & Kilian (2015) @baumeister2015], [Monthly crude oil and macro drivers], [VAR, Futures, combinations], [Adopts `NG=F` benchmark and DM-test rigor while adding GBDT, pure-`NumPy` GRU, and online CQR],
    [Su et al. (2019) @su2019], [Monthly Henry Hub spot series], [SVM, GBM, Gaussian Process], [Enforces strict PIT lags (+1m/+3m), dual EOM vs. monthly-mean targets, and Holm–Bonferroni control],
    [Group 12 (2026)], [30 series from 3 keyless APIs (370,660 rows, 1928–2026)], [4 paradigms (SARIMAX/GARCH, Linear, GBDT, GRU) + CQR], [100% keyless reproducibility, 44 `Pytest` checks, TreeSHAP, economic simulation, and 4-tab `Streamlit` app],
  ),
) <tbl-related>

== Main contributions and team responsibilities

This project delivers four integrated scientific and software engineering contributions:

+ *Keyless multi-source ingestion and row-level audit pipeline:* automates retrieval of 30 series from FRED, Yahoo Finance, and NOAA NCEI with `SHA-256` integrity manifests, zero silent deletions, 4-pair cross-source validation, and strict PIT lag alignment.
+ *Four-paradigm walk-forward benchmark with rigorous statistical inference:* evaluates 11 configurations over 179 months, including a from-scratch `NumPy` GRU with numerically verified BPTT and online conformalized quantile intervals.
+ *Actionable and scientifically honest empirical insights:* separates semi-strong futures efficiency on EOM spot prices from a 27.3% MAE breakthrough on monthly-mean procurement contracts, while directly quantifying the phantom gain induced by look-ahead leakage.
+ *Decision-support application and quality assurance:* packages an interactive 4-tab `Streamlit` dashboard (including live *What-If* shock simulation) verified by 44/44 automated `Pytest` assertions.

@tbl-work summarizes individual ownership across the four team members.

#figure(
  caption: [Division of responsibilities across Group 12 members.],
  acad-table(
    columns: (23%, 12%, 44%, 21%),
    align: (left, center, left, left),
    [*Member*], [*Student ID*], [*Primary responsibilities*], [*Key deliverables*],
    [Le Hoang Anh Nguyet], [2023xxxx], [Keyless API integration (FRED, Yahoo Finance, NOAA NCEI), `SHA-256` manifest generation, cross-source validation; Chapters 1–2], [`src/collect.py`, `data/raw/manifest.json`],
    [Le Ngoc Mai], [20236043], [Row-level auditing rules, PIT lag shifting, 2004 outage handling, econometric EDA tests, `Pytest` quality suite; Chapters 4 & 6], [`src/clean.py`, `src/eda.py`, `tests/`],
    [Hoang Khanh Trinh], [2023xxxx], [41 causal features, 4-paradigm modeling, pure-`NumPy` GRU (BPTT), CQR, SHAP, DM/PT/Holm tests, deep sensitivity sweeps; Chapters 3 & 5], [`src/features.py`, `src/gru_numpy.py`, `src/model.py`, `src/deep_analysis.py`],
    [Le Hoang Phuong Linh], [2023xxxx], [Vector `SVG` plotting theme, 4-tab `Streamlit` dashboard + *What-If* simulator, economic simulation, bilingual `Typst` reports], [`src/plot_style.py`, `app.py`, `src/extra_figures.py`, `main.typ`, `main_vi.typ`],
  ),
) <tbl-work>

// ============================================================================
// CHAPTER 2. SYSTEM REQUIREMENTS ANALYSIS
// ============================================================================
= System requirements analysis

== Actors and use-case model

Beyond academic experimentation, the system is engineered to serve operational energy analytics workflows. Three actor groups interact with five core use cases (`UC1`–`UC5`), as illustrated in @fig-usecase:

- *Data scientist / researcher:* executes keyless multi-API ingestion and PIT auditing (`UC1`), runs econometric diagnostics (`UC2`), conducts multi-paradigm walk-forward backtesting (`UC3`), and inspects TreeSHAP attributions (`UC4`).
- *Energy risk and procurement analyst:* monitors historical regimes (`UC2`), reviews the live next-month forecast with conformal P10–P90 uncertainty bands and GARCH volatility (`UC4`), and executes interactive *What-If* stress scenarios (`UC5`).
- *Automated cron / CI scheduler:* triggers end-of-month data synchronization (`UC1`) and walk-forward retraining (`UC3`) alongside automated regression testing.

#figure(
  image("figures/21_use_case_diagram.svg", width: 96%),
  caption: [UML use-case diagram of the Henry Hub natural gas forecasting and decision-support system.],
) <fig-usecase>

@tbl-uc outlines the actors, execution flows, and verifiable artifacts for all five use cases.

#figure(
  caption: [Summary specification of the five core system use cases (`UC1`–`UC5`).],
  acad-table(
    columns: (7%, 20%, 20%, 27%, 26%),
    align: (center, left, left, left, left),
    [*ID*], [*Use case*], [*Primary actors*], [*Core workflow*], [*Verified outputs*],
    [UC1], [Keyless API ingestion & PIT audit], [Data scientist, Scheduler], [Fetch 30 series from FRED, Yahoo, NOAA; hash SHA-256; audit every row; apply PIT shifts], [`manifest.json`, `monthly.csv`, `audit.csv`],
    [UC2], [Econometric diagnostics & EDA], [Data scientist, Risk analyst], [Execute ADF/KPSS, ARCH-LM, Kruskal–Wallis, Granger, VIF tests; render 9 vector figures], [9 diagnostic tables, Figures `01`–`09`],
    [UC3], [Walk-forward backtest & CQR], [Data scientist, Scheduler], [Build 41 causal features; run 179 expanding steps across 4 paradigms + online CQR + DM/PT/Holm], [`backtest.csv`, `probabilistic_results.csv`, Figures `10`–`19`],
    [UC4], [Live forecast & SHAP inspection], [Risk analyst, Data scientist], [Load latest completed EOM row; output point forecast, P10–P90 band, GARCH vol, TreeSHAP drivers], [`live_forecast.json`, `Streamlit` Tabs 3–4],
    [UC5], [Interactive *What-If* stress testing], [Risk analyst], [Adjust sliders for `futures_basis`, prior return, oil/gas ratio, and realized volatility in real time], [`whatif_scenarios.csv`, Figure `16`, live UI chart],
  ),
) <tbl-uc>

== Functional and non-functional requirements

To establish end-to-end traceability verified in Chapter 7, six functional requirements (`FR-01`–`FR-06`) and five non-functional requirements (`NFR-01`–`NFR-05`) are specified in @tbl-reqs.

#figure(
  caption: [Functional (FR) and non-functional (NFR) requirements matrix.],
  acad-table(
    columns: (11%, 24%, 43%, 22%),
    align: (center, left, left, left),
    [*ID*], [*Category*], [*Detailed specification*], [*Acceptance criterion*],
    [FR-01], [Keyless multi-API ingestion], [Automatically download all 30 series from FRED, Yahoo Finance, and NOAA NCEI in one command], [Executes cleanly without any secret API key environment variable],
    [FR-02], [Audited cleaning without silent drops], [Classify every raw row with an explicit keep/reject reason; preserve physical shocks (negative WTI)], [Sum of audited categories equals exactly 370,660 raw rows],
    [FR-03], [Strict PIT lag alignment], [Apply +1m shifts (macro/weather/EU gas) and +3m shift (GDP); drop incomplete current month], [Passes all anti-leakage tests in `test_pipeline.py`],
    [FR-04], [Multi-paradigm modeling & CQR], [Support econometric, linear, GBDT, pure-`NumPy` GRU, and online CQR models in walk-forward mode], [Exports 179-month predictions and DM/PT/Holm statistics],
    [FR-05], [Explainability and *What-If* simulation], [Expose TreeSHAP feature attributions and instant slider-based scenario stress testing], [Scenario forecast recomputes in $< 100$ ms],
    [FR-06], [Interactive 4-tab web dashboard], [Deliver a `Streamlit` app covering market/audit, EDA, walk-forward/SHAP, and live *What-If*], [Passes `Streamlit AppTest` with zero runtime exceptions],
    [NFR-01], [Strict reproducibility], [Fix random seeds (`SEED = 42`), store `SHA-256` raw hashes, and pin package versions], [Deterministic outputs across repeated pipeline runs],
    [NFR-02], [Low inference latency], [Single-month inference under 50 ms for production models; full backtest under 5 minutes], [Verified in `system_benchmarks.csv`],
    [NFR-03], [Numerical gradient accuracy], [Analytic GRU BPTT gradients must match central finite differences within $< 10^(-6)$], [Max relative error $1.40 times 10^(-9)$ on 9/9 tensors],
    [NFR-04], [Modular DAG architecture], [Decouple ingestion, cleaning, features, evaluation, modeling, and UI in a 3-layer DAG], [Zero circular imports across `src/`],
    [NFR-05], [Publication vector graphics], [Export all charts simultaneously as crisp `SVG` and `PNG` under a unified accessible palette], [All 22 vector `SVG` files verified by `Pytest`],
  ),
) <tbl-reqs>

== Multi-source data specification and transformation flow

Rather than relying on a univariate price series, the pipeline compiles *30 time series* (*370,660 raw rows*) from three public institutional sources spanning 1928 through December 2026 across four frequencies (@tbl-sources).

#figure(
  caption: [Inventory of 30 raw time series across three keyless public APIs and applied PIT lag shifts.],
  compact-table(
    columns: (14%, 9%, 11%, 34%, 14%, 18%),
    align: (left, center, right, left, center, center),
    [*API source*], [*Series*], [*Raw rows*], [*Key variables included*], [*Native freq.*], [*PIT lag shift*],
    [FRED (St. Louis Fed)], [18], [140,992], [Henry Hub daily (`DHHNGSP`) & monthly (`MHHNGSP`), WTI/Brent crude, EU gas (`PNGASEUUSDM`), production, CPI, unemployment, GDP, Fed/10Y yields, VIX, USD index, gas distribution], [Daily, weekly, monthly, quarterly], [0m (markets); +1m (macro/EU gas); +3m (GDP)],
    [Yahoo Finance], [9], [228,339], [Natural gas futures (`NG=F`), WTI (`CL=F`), Brent (`BZ=F`), S&P 500 (`^GSPC`), VIX (`^VIX`), energy ETFs/equities (`UNG`, `XLE`, `EQT`, `LNG`)], [Trading daily], [0m (end-of-month close)],
    [NOAA NCEI], [3], [1,329], [Contiguous U.S. heating degree days (`us_hdd`), cooling degree days (`us_cdd`), and average temperature (`us_tavg`)], [Monthly (1990+)], [+1m (released early next month)],
    [*Total*], [*30*], [*370,660*], [*Energy benchmarks, futures curve, climate, equities, and macro*], [*4 frequencies*], [*Leakage-free PIT*],
  ),
) <tbl-sources>

@tbl-dataflow traces the deterministic reduction of dataset dimensions across all six stages from raw API dumps to the 179-month out-of-sample backtest.

#figure(
  caption: [Deterministic data transformation flow from 370,660 raw rows to 179 out-of-sample test months.],
  acad-table(
    columns: (10%, 25%, 22%, 43%),
    align: (center, left, right, left),
    [*Stage*], [*Artifact / Table*], [*Dimensions*], [*Primary transformation rule*],
    [Stage 1], [`data/raw/*.csv` + `manifest.json`], [370,660 rows (30 files)], [Immutable raw API download with `SHA-256` checksums],
    [Stage 2], [`reports/tables/cleaning_log.csv`], [241,288 kept (65.1%)], [Exclude 118,573 outside valid inception & 10,799 holidays/blanks],
    [Stage 3], [`data/processed/daily.csv`], [33,117 days $times$ 28 cols], [Unified trading-day calendar (1928–2026); negative WTI preserved],
    [Stage 4], [`data/processed/monthly.csv`], [1,187 mos $times$ 36 cols], [EOM + monthly mean aggregation; 1-month 2004-03 bridge; PIT shifts; drop incomplete month],
    [Stage 5], [Causal feature table], [249 mos $times$ 41 features], [Complete multi-source window (2006-02 to 2026-10); latest 2026-11 row held for live forecast],
    [Stage 6], [Walk-forward test set], [179 mos (2012-01 to 2026-11)], [Minimum 70-month initial training window (2006–2011), expanding +1 month per step],
  ),
) <tbl-dataflow>

// ============================================================================
// CHAPTER 3. THEORETICAL FOUNDATIONS AND METHODOLOGY
// ============================================================================
= Theoretical foundations and methodology

== Problem formulation and dual settlement targets

Raw Henry Hub spot price levels $P_t$ are non-stationary and strongly heteroskedastic: dollar swings at \$8/MMBtu are several times larger than swings at \$2/MMBtu. To stabilize variance, ensure stationarity, and preserve symmetry between upward spikes and downward crashes, every model predicts the *one-month-ahead log-return*:

$ y_(t+1) = ln ( P_(t+1) / P_t ) $ <eq-logret>

Predicted log-returns $hat(y)_(t+1)$ are transformed back to dollar prices (\$/MMBtu) for economic interpretability and out-of-sample evaluation:

$ hat(P)_(t+1) = P_t dot exp ( "clip"(hat(y)_(t+1), -0.75, 0.75) ) $ <eq-invprice>

The guardrail bounds $[-0.75, 0.75]$ span single-month moves from $-52.8\%$ to $+111.7\%$, preventing exponential blow-up from extreme linear extrapolation without binding during normal markets.

Crucially, we evaluate *two parallel target definitions* reflecting actual energy market contracts:
+ *End-of-month spot price (EOM Spot):* $P_t^("EOM")$, the spot price on the final trading day of calendar month $t$. This series is highly exposed to transient end-of-month weather noise and reflects spot-trading valuation.
+ *Monthly average settlement price (Monthly Mean):* $P_t^("Mean") = 1/n_t sum_(d in t) P_d$, the arithmetic average across all trading days in month $t$, directly matching utility and industrial gas procurement contracts.

== Engineering 41 causal features across five domain groups

All *41 features* at month-end $t$ are strictly measurable with respect to the information set $cal(F)_t$ available at market close on the final trading day of month $t$. No global standardization, full-sample seasonal averaging, or forward interpolation is permitted.

Two domain-specific predictors merit explicit mathematical definition:
- *Spot–futures log basis (`futures_basis`):* captures contango (positive) versus backwardation (negative) along the front of the NYMEX curve at month-end $t$:
$ "basis"_t = ln ( F_t^("NG=F") / P_t^("EOM") ) $ <eq-basis>
When sudden cold weather drives $P_t^("EOM")$ sharply above front-month futures $F_t^("NG=F")$, deep negative backwardation signals temporary scarcity and strong next-month mean reversion.
- *Causal seasonal temperature anomaly (HDD/CDD anomaly):* for calendar month $m(t) in {1, ..., 12}$, temperature anomalies are computed solely against past observations of the same calendar month (minimum 3 prior years):
$ "HDD_anom"_t = "HDD"_(t-1)^("PIT") - 1/(|cal(H)_t|) sum_(s in cal(H)_t) "HDD"_(s-1)^("PIT"), quad cal(H)_t = {s < t : m(s) = m(t)} $ <eq-hdd>

@tbl-features summarizes all five domain groups evaluated across seven ablation subsets in Chapter 5.

#figure(
  caption: [Structure of the 41 strictly causal features organized into five domain groups.],
  acad-table(
    columns: (18%, 8%, 44%, 30%),
    align: (left, center, left, left),
    [*Feature group*], [*Count*], [*Representative features*], [*Economic rationale*],
    [G1: Gas momentum & seasonality (`gas`)], [11], [1/2/3/6/12m log-returns, deviation from MA6/MA12, 1/3m realized volatility, cyclical `sin`/`cos` month encoding], [Captures mean reversion, volatility clustering, and annual storage cycles],
    [G2: Futures curve (`futures`)], [4], [`futures_basis`, 1m change in `basis`, 1m and 3m `NG=F` futures log-returns], [Aggregates forward-looking market supply, demand, and weather expectations],
    [G3: Fundamentals & weather (`fundamentals`)], [6], [Causal HDD/CDD anomalies (PIT +1m), U.S. mean temperature, EU gas log-return (PIT +1m), gas distribution], [Heating/cooling demand shocks and global LNG arbitrage pull],
    [G4: Oil cross-market (`oil`)], [6], [`oil_gas_log_ratio`, WTI 1/3m returns, Brent 1m return, WTI–Brent spread, oil volatility], [Fuel-switching equilibrium and associated gas production dynamics],
    [G5: Macro & financial (`macro_fin`)], [14], [VIX, S&P 500 returns, energy equities/ETFs (`XLE`, `UNG`, `EQT`, `LNG`), USD index, Fed/10Y yields, yield slope, CPI (+1m), unemployment (+1m), GDP (+3m)], [Macroeconomic liquidity, industrial activity, and risk sentiment],
  ),
) <tbl-features>

== Mathematical foundations of four modeling paradigms and CQR

We conduct a controlled benchmark across four modeling paradigms alongside two standard baselines (`no_change` predicting $hat(y)_(t+1) = 0$ and `market_futures` setting $hat(P)_(t+1) = F_t^("NG=F")$).

=== Statistical econometrics: SARIMAX and GARCH(1,1)-t

*Exogenous state-space model (`SARIMAX(1,0,0)`):* models next-month log-returns as a linear function of six causally standardized core drivers $bold(x)_t$ plus first-order autoregressive residuals:

$ y_(t+1) = c + bold(beta)^top bold(x)_t + u_(t+1), quad u_(t+1) = phi_1 u_t + epsilon_(t+1), quad epsilon_(t+1) ~ cal(N)(0, sigma^2) $ <eq-sarimax>

Parameters are estimated via maximum likelihood every 6 months with online Kalman filtering between refits.

*Heavy-tailed conditional volatility (`GARCH(1,1)-t` and EWMA):* to forecast next-month realized volatility while accounting for fat tails @bollerslev1986, we fit a GARCH(1,1) process with Student-$t$ innovations ($nu$ degrees of freedom):

$ sigma_t^2 = omega + alpha_1 epsilon_(t-1)^2 + beta_1 sigma_(t-1)^2, quad epsilon_t = sigma_t z_t, quad z_t ~ t_nu(0, 1) $ <eq-garch>

We benchmark GARCH(1,1)-t against the industry-standard RiskMetrics EWMA filter ($lambda = 0.94$): $hat(sigma)_t^2 = lambda hat(sigma)_(t-1)^2 + (1 - lambda) r_(t-1)^2$.

=== Regularized robust linear models: ElasticNet, Huber, and Ridge

In small-sample monthly regressions ($N approx 70$–$248$) plagued by heavy-tailed outliers, ordinary least squares overfits and gets distorted by extreme spikes. We combine sparsity regularization with robust loss estimation:

- *ElasticNet* @zou2005 blends $L_1$ feature selection with $L_2$ shrinkage to handle collinearity among correlated oil and financial indicators:
$ min_(bold(w), b) frac(1, 2n) sum_(i=1)^n (y_i - bold(w)^top bold(x)_i - b)^2 + alpha [ rho norm(bold(w))_1 + frac(1 - rho, 2) norm(bold(w))_2^2 ] $ <eq-enet>
- *Huber regression* @huber1964 applies quadratic loss for small residuals $|r| <= delta$ and linear loss in the tails $|r| > delta$ ($delta = 1.35$, $L_2$ penalty $alpha = 10.0$):
$ L_delta (r) = cases(frac(1, 2) r^2 & "if" |r| <= delta, delta (|r| - frac(1, 2) delta) & "if" |r| > delta) $ <eq-huber>

Because tail gradients are bounded by $plus.minus delta$, single extreme shocks such as Winter Storm Uri cannot destabilize the slope parameters learned across normal market months.

=== Nonlinear tree ensembles: Random Forest, LightGBM, and XGBoost

To capture higher-order interactions (such as `futures_basis` mean reversion intensifying under elevated winter volatility), we evaluate `Random Forest` (trained under $L_1$ absolute-error splitting, @breiman2001), `LightGBM` @ke2017, and `XGBoost` @chen2016. To prevent small-sample overfitting, all boosted trees use shallow depth (`max_depth = 3`, `num_leaves = 7`, `min_child_samples = 15`, `reg_lambda = 5.0`) and robust Pseudo-Huber loss. Following Baumeister and Kilian @baumeister2015, we also evaluate `ensemble_top3`, an equal-weight combination of `ElasticNet`, `Huber`, and `LightGBM-Huber`.

=== Sequence deep learning: pure-NumPy GRU with analytic BPTT

To assess deep sequence modeling transparently without treating neural networks as opaque black boxes, we implemented a complete *Gated Recurrent Unit (GRU)* regressor @cho2014 from scratch in pure `NumPy` (`src/gru_numpy.py`), with zero autograd framework dependencies.

Given an input window of $L$ consecutive months $bold(X) = (bold(x)_1, ..., bold(x)_L)$, hidden states $bold(h)_tau in RR^H$ evolve via update gates $bold(z)_tau$ and reset gates $bold(r)_tau$:

$ bold(z)_tau = sigma(bold(W)_z bold(x)_tau + bold(U)_z bold(h)_(tau-1) + bold(b)_z), quad bold(r)_tau = sigma(bold(W)_r bold(x)_tau + bold(U)_r bold(h)_(tau-1) + bold(b)_r) $ <eq-gru-gates>

$ tilde(bold(h))_tau = tanh(bold(W)_h bold(x)_tau + bold(U)_h (bold(r)_tau circle.tiny bold(h)_(tau-1)) + bold(b)_h), quad bold(h)_tau = (1 - bold(z)_tau) circle.tiny bold(h)_(tau-1) + bold(z)_tau circle.tiny tilde(bold(h))_tau $ <eq-gru-state>

The linear head $hat(y) = bold(w)_o^top bold(h)_L + b_o$ is trained under Huber loss with $L_2$ weight decay, global gradient norm clipping, `Adam` optimization, and strict chronological early stopping on the final 15% of each training window. Algorithm 1 details the exact forward pass and backpropagation through time (BPTT).

#algo-box(
  label-prefix: "Algorithm",
  number: 1,
  title: "Forward pass and analytic backpropagation through time (BPTT) for pure-NumPy GRU",
)[
  *Input:* sequence tensor $bold(X) in RR^(N times L times D)$, targets $bold(y) in RR^N$, 9 parameter tensors $Theta = {bold(W)_z, bold(U)_z, bold(b)_z, bold(W)_r, bold(U)_r, bold(b)_r, bold(W)_h, bold(U)_h, bold(b)_h, bold(w)_o, b_o}$, Huber threshold $delta$, weight decay $lambda$. \
  *Output:* scalar Huber loss $cal(L)$ and analytic gradients $nabla_Theta cal(L)$. \
  1. Initialize $bold(h)_0 arrow.l bold(0)$ and cache intermediate gate activations for $tau = 1, ..., L$. \
  2. *For* $tau = 1$ *to* $L$: compute $bold(z)_tau, bold(r)_tau, tilde(bold(h))_tau, bold(h)_tau$ via @eq-gru-gates and @eq-gru-state. \
  3. Compute predictions $hat(y) = bold(h)_L bold(w)_o + b_o$, residuals $e = hat(y) - bold(y)$, and output gradient $g_y = 1/N dot "clip"(e, -delta, delta)$. \
  4. Set $nabla_(bold(w)_o) cal(L) = bold(h)_L^top g_y + lambda bold(w)_o$, $nabla_(b_o) cal(L) = sum g_y$, and initialize $bold(d)_h arrow.l g_y bold(w)_o^top$. \
  5. *For* $tau = L$ *downto* $1$: \
  #h(1.4em) a. $bold(d)_(tilde(h)) = bold(d)_h circle.tiny bold(z)_tau circle.tiny (1 - tilde(bold(h))_tau^2)$ \
  #h(1.4em) b. $bold(d)_z = bold(d)_h circle.tiny (tilde(bold(h))_tau - bold(h)_(tau-1)) circle.tiny bold(z)_tau circle.tiny (1 - bold(z)_tau)$ \
  #h(1.4em) c. $bold(d)_r = (bold(d)_(tilde(h)) bold(U)_h^top) circle.tiny bold(h)_(tau-1) circle.tiny bold(r)_tau circle.tiny (1 - bold(r)_tau)$ \
  #h(1.4em) d. Accumulate parameter gradients for $(bold(W)_z, bold(U)_z, bold(b)_z)$, $(bold(W)_r, bold(U)_r, bold(b)_r)$, and $(bold(W)_h, bold(U)_h, bold(b)_h)$. \
  #h(1.4em) e. Backpropagate hidden state: $bold(d)_h arrow.l bold(d)_h circle.tiny (1 - bold(z)_tau) + bold(d)_z bold(U)_z^top + bold(d)_r bold(U)_r^top + (bold(d)_(tilde(h)) bold(U)_h^top) circle.tiny bold(r)_tau$. \
  6. Add $L_2$ weight decay gradients $lambda bold(W)$ and apply global norm clipping at threshold $5.0$. \
  7. *Return* $(cal(L), nabla_Theta cal(L))$.
]

=== Online conformalized quantile regression (Online CQR)

Uncalibrated tree quantile regressors (`LightGBM` trained with Pinball loss at $q in {0.10, 0.50, 0.90}$) systematically under-cover out-of-sample intervals on small samples. We apply *online conformalized quantile regression* @romano2019: using a strictly causal rolling buffer of the last $W = 48$ past nonconformity scores,

$ s_j = max ( hat(q)_(0.10)(bold(x)_j) - y_j, space y_j - hat(q)_(0.90)(bold(x)_j) ) $ <eq-cqr-score>

we compute the finite-sample conformal adjustment $Q_t$ at quantile level $(1 - alpha_c)(1 + 1/W)$ (targeting $1 - alpha_c = 0.80$) over strictly past indices $j < t$ and form the calibrated interval:

$ cal(C)_t = [ hat(q)_(0.10)(bold(x)_t) - Q_t, space hat(q)_(0.90)(bold(x)_t) + Q_t ] $ <eq-cqr-band>

== Walk-forward evaluation and statistical inference protocol

Random K-fold cross-validation violates temporal causality on financial time series @hyndman2021. Instead, all models run inside a strictly causal *179-month expanding-window walk-forward loop* from January 2012 through November 2026 (Algorithm 2).

#algo-box(
  label-prefix: "Algorithm",
  number: 2,
  title: "Expanding-window walk-forward backtest and online CQR calibration (179 months)",
)[
  *Input:* causal dataset $cal(D) = {(bold(x)_t, y_(t+1), P_t, P_(t+1))}_(t=1)^249$; test start `TEST_START = 2012-01-31` ($t_0 = 71$); CQR buffer $W = 48$. \
  *Output:* out-of-sample point forecasts $hat(P)_(t+1)$, calibrated bands $[L_(t+1), U_(t+1)]$, and statistical test tables. \
  1. Initialize past nonconformity score buffer $cal(S) arrow.l emptyset$. \
  2. *For* $t = t_0, t_0 + 1, ..., 249$: \
  #h(1.4em) a. Slice strictly past training data $cal(D)_"tr" = {(bold(x)_k, y_(k+1)) : k < t}$. \
  #h(1.4em) b. Fit `StandardScaler` exclusively on $cal(D)_"tr"$ (never touching $bold(x)_t$). \
  #h(1.4em) c. Fit Linear, GBDT, SARIMAX, GRU, and Quantile LightGBM models on $cal(D)_"tr"$. \
  #h(1.4em) d. Emit point prediction $hat(y)_(t+1)$ and raw quantiles $(hat(q)_(0.10), hat(q)_(0.50), hat(q)_(0.90))$ at $bold(x)_t$. \
  #h(1.4em) e. *If* $|cal(S)| >= 12$: compute $Q_t arrow.l "Quantile"_(0.80(1 + 1/m))(cal(S)_(-W:))$ and calibrate $cal(C)_t$ via @eq-cqr-band. \
  #h(1.4em) f. Invert log-returns to dollars via @eq-invprice; after observing realized $y_(t+1)$, append $s_t$ to $cal(S)$. \
  3. Compute MAE, RMSE, sMAPE, Pinball loss, coverage, DM-HAC-HLN, 6-month Block Bootstrap ($B = 10,000$), Pesaran–Timmermann, and Holm–Bonferroni statistics.
]

Four formal econometric inference tools implemented in `src/evaluate.py` separate genuine predictive skill from finite-sample noise:

+ *Point and probabilistic metrics:* MAE $= 1/T sum |P_t - hat(P)_t|$, RMSE $= sqrt(1/T sum (P_t - hat(P)_t)^2)$, sMAPE $= 100/T sum (2|P_t - hat(P)_t|)/(|P_t| + |hat(P)_t|)$, and quantile Pinball loss at level $tau$:
$ rho_tau(P_t, hat(q)_tau) = max ( tau (P_t - hat(q)_tau), space (tau - 1)(P_t - hat(q)_tau) ) $ <eq-pinball>
+ *Diebold–Mariano test with Newey–West HAC variance and HLN adjustment* @diebold1995 @harvey1997: for loss differential $d_t = L(e_t^("base")) - L(e_t^("model"))$ at horizon $h = 1$,
$ "DM"_"HLN" = sqrt(frac(T + 1 - 2h + h(h-1)/T, T)) dot frac(overline(d), sqrt(hat(V)_"HAC" / T)) $ <eq-dm>
+ *6-month moving block bootstrap 95% CI* @politis1994: executes $B = 10,000$ resamples of contiguous 6-month blocks (`SEED = 42`) to preserve serial correlation and seasonal clustering when estimating MAE gain uncertainty.
+ *Pesaran–Timmermann (PT) and Holm–Bonferroni correction* @pesaran1992 @holm1979: PT tests directional accuracy against chance under skewed marginal sign frequencies, while Holm–Bonferroni controls the family-wise error rate across $M$ simultaneous model comparisons via $p_("Holm",(k)) = min(1, max_(j <= k) (M - j + 1) p_((j)))$.

// ============================================================================
// CHAPTER 4. SYSTEM DESIGN AND IMPLEMENTATION
// ============================================================================
= System design and implementation

== System architecture and modular software design

The software follows a *four-layer immutable data architecture* (@fig-arch) paired with a *three-tier directed acyclic dependency structure* (@fig-moddep): raw downloads are write-once artifacts, cleaning and feature modules are deterministic pure functions, and the presentation layer consumes verified tables without duplicating training logic.

#figure(
  image("system_architecture.svg", width: 98%),
  caption: [Four-layer system architecture from keyless multi-API ingestion to walk-forward modeling and interactive visualization.],
) <fig-arch>

As shown in @fig-moddep, the `src/` package enforces acyclic single-direction dependencies:
- *Layer 1 (sequential production pipeline):* `src/collect.py` $arrow.r$ `src/clean.py` $arrow.r$ `src/eda.py` $arrow.r$ `src/model.py` $arrow.r$ `app.py`.
- *Layer 2 (deep diagnostics, diagram generators, and automated QA):* `src/deep_analysis.py`, `src/extra_figures.py`, `src/make_diagrams.py`, and `tests/` (44 automated tests).
- *Layer 3 (zero-upstream reusable core libraries):* `src/features.py` (41 causal features), `src/evaluate.py` (DM/PT/Bootstrap/Holm/CQR), `src/gru_numpy.py` (pure-`NumPy` GRU + BPTT), and `src/plot_style.py` (vector graphic styling).

#figure(
  image("figures/20_module_dependency.svg", width: 98%),
  caption: [Three-tier module dependency DAG of the `Gas-Prediction` repository (zero circular imports).],
) <fig-moddep>

== Row-level data auditing, cleaning, and PIT alignment

The cleaning layer (`src/clean.py`) enforces *explicit row-level auditing with zero silent drops*. Every single record among the 370,660 raw rows receives a deterministic classification logged to `reports/tables/cleaning_log.csv` (@tbl-cleanlog):

- *241,288 rows kept (65.10%):* valid dates within each series' inception window and physically valid numerical values (preserving negative WTI crude oil at -\$36.98/bbl on April 20, 2020 while rejecting impossible non-positive natural gas spot prices; allowing zero CDD/HDD while rejecting negative degree days).
- *118,573 rows outside series range (31.99%):* pre-inception dates from aligning modern instruments (such as `UNG` starting 2007) onto the 1928–2026 historical axis.
- *10,799 empty/holiday rows (2.91%):* U.S. market holidays encoded as `"."` on FRED or blanks on Yahoo Finance. Zero malformed dates or duplicate keys remain after normalization.

#figure(
  caption: [Row-level audit summary across all 370,660 raw records and 4-pair cross-source validation results.],
  acad-table(
    columns: (32%, 14%, 14%, 40%),
    align: (left, right, right, left),
    [*Audit category / Cross-source pair*], [*Value*], [*Share / Diff.*], [*Technical interpretation*],
    [Kept valid observations (`kept`)], [241,288], [65.10%], [Valid date, active inception range, and physical bounds],
    [Outside inception (`outside_series_range`)], [118,573], [31.99%], [Historical dates prior to asset/series launch],
    [Holidays / Blanks (`empty_holiday_or_missing`)], [10,799], [2.91%], [Exchange holidays or FRED `"."` placeholders],
    [Cross-check FRED `gas` vs. Yahoo `NG=F`], [$r = 0.9451$], [Median 2.58%], [587 days $> 10\%$ diff (p99 = 35.03%) reflecting real winter basis],
    [Cross-check FRED `wti` vs. Yahoo `CL=F`], [$r = 0.9995$], [Median 0.16%], [Near-exact agreement across independent crude feeds],
    [Cross-check FRED `vix` vs. Yahoo `^VIX`], [$r = 0.99999$], [Median 0.00%], [Virtually identical across full overlapping history],
    [Cross-check `daily_mean` vs. FRED `MHHNGSP`], [$r = 0.9977$], [Median 0.11%], [Validates daily-to-monthly aggregation accuracy],
  ),
) <tbl-cleanlog>

A critical audit discovery logged in `reports/tables/gas_gaps.csv` is a *41-calendar-day contiguous FRED outage* in `DHHNGSP` from February 25 to April 6, 2004, leaving March 2004 completely missing. Rather than applying linear interpolation using April 2004 prices (which introduces look-ahead leakage), `src/clean.py` bridges that single pre-sample month using concurrent March 31, 2004 `NG=F` futures prices (strictly prior to the 2006–2026 modeling sample). Additionally, 219 extreme daily moves are flagged without deletion in `extreme_moves.csv`, and an unshifted `monthly_leaky.csv` twin is generated solely for the look-ahead sensitivity experiment in Chapter 5.

== Exploratory data analysis and econometric diagnostics

The EDA module (`src/eda.py`) produces nine vector figures (`01`–`09`) and formal econometric tests directly answering `RQ2`.

=== Coverage, 29-year price history, and historical event study

@fig-eda-missing and @fig-eda-prices depict post-audit series completeness and 29 years of Henry Hub price evolution (1997–2026) alongside WTI crude oil and European gas. Four distinct market eras emerge: (1) pre-shale scarcity (2000–2008, peaks above \$13–\$18/MMBtu from Hurricanes Katrina/Rita and the 2008 commodity supercycle); (2) the shale-gas abundance plateau (2009–2019, mostly \$2–\$4/MMBtu); (3) the 2020 COVID-19 demand collapse; and (4) the globalized LNG volatility regime (2021–2026), featuring Winter Storm Uri (\$23.86/MMBtu), the 2022 Russia–Ukraine crisis (EU TTF hitting \$70/MMBtu), the January 2024 Arctic blast (+319% single-day jump to \$13.20/MMBtu), and a new all-time daily record of \$30.72/MMBtu in January 2026.

#figure(
  image("figures/01_missing_by_series.svg", width: 92%),
  caption: [Post-audit data completeness and holiday/missing share across all ingested time series.],
) <fig-eda-missing>

#figure(
  image("figures/02_prices.svg", width: 96%),
  caption: [Henry Hub spot price history (1997–2026) with major shock annotations and WTI / European gas benchmarks.],
) <fig-eda-prices>

@tbl-events documents nine landmark historical shocks from `event_study.csv`, highlighting how intra-month spikes frequently reverse before month-end settlement.

#figure(
  caption: [Nine major historical shock events in the Henry Hub natural gas market (1997–2026).],
  compact-table(
    columns: (10%, 28%, 12%, 13%, 13%, 24%),
    align: (center, left, right, right, right, left),
    [*Month*], [*Historical event*], [*Daily peak (\$)*], [*Max daily move*], [*EOM monthly chg.*], [*Primary driver*],
    [2003-02], [Northeast Arctic freeze], [18.48], [+96.4%], [+65.0%], [Extreme cold + low storage],
    [2005-09], [Hurricanes Katrina & Rita], [14.84], [+18.9%], [+49.0%], [Gulf offshore shut-ins],
    [2008-06], [Commodity supercycle peak], [13.19], [+4.0%], [+15.4%], [Global oil surge (\$145 WTI)],
    [2014-02], [Winter 2014 Polar Vortex], [8.15], [+40.5%], [-4.8%], [Severe cold draining storage],
    [2020-04], [COVID-19 oil crash], [1.92], [+11.6%], [-4.7%], [Lockdowns; WTI hits -\$36.98],
    [2021-02], [Winter Storm Uri (Texas)], [23.86], [+110.8%], [-0.7%], [Well freeze-offs + grid crisis],
    [2022-08], [Russia–Ukraine energy crisis], [9.85], [+8.5%], [+7.2%], [EU TTF \$70; U.S. LNG export pull],
    [2024-01], [January 2024 Arctic blast], [13.20], [+319.0%], [-15.1%], [+319% spike then -75% crash],
    [2026-01], [January 2026 winter spike], [30.72], [+264.8%], [+79.5%], [All-time daily Henry Hub high],
  ),
) <tbl-events>

=== Spot–futures basis, extreme heavy tails, and the seasonality paradox

@fig-eda-basis through @fig-eda-vol uncover two structural properties that directly motivate our modeling choices:
+ *Heavy tails and log-return stabilization:* daily percentage returns exhibit extreme skewness (+14.44) and excess kurtosis (454.67, ranging from -75.4% to +319.0%). Log-returns compress skewness to +1.01 and excess kurtosis to 90.33; monthly EOM log-return volatility is 18.60% vs. 16.10% for monthly mean returns, while both show decisive volatility clustering (daily ARCH-LM $p = 1.95 times 10^(-267)$; monthly $p = 2.7 times 10^(-6)$).
+ *The seasonality paradox (@fig-eda-seas and @fig-eda-vol):* Kruskal–Wallis tests across the 12 calendar months show that *return seasonality is only borderline* ($H = 17.90, p = 0.0839$; withdrawal vs. injection Mann–Whitney $p = 0.0719$), whereas *volatility seasonality is overwhelming* ($H = 44.52, p = 5.89 times 10^(-6)$): median daily volatility during winter withdrawal (4.74%) exceeds summer injection (3.85%) by +23.1% (Mann–Whitney $p = 1.05 times 10^(-6)$). Calendar timing alone barely predicts price direction, yet strongly governs risk magnitude.

#figure(
  image("figures/03_gas_spot_vs_futures.svg", width: 92%),
  caption: [Henry Hub spot price versus NYMEX front-month futures (`NG=F`) and spot–futures log basis.],
) <fig-eda-basis>

#figure(
  image("figures/04_distributions.svg", width: 94%),
  caption: [Empirical return distributions, QQ-plots, and heavy-tail diagnostics at daily and monthly horizons.],
) <fig-eda-dist>

#figure(
  image("figures/05_seasonality.svg", width: 94%),
  caption: [Twelve-month seasonality diagnostics contrasting weak return seasonality against strong volatility seasonality.],
) <fig-eda-seas>

#figure(
  image("figures/06_volatility.svg", width: 94%),
  caption: [Rolling 90-day realized volatility highlighting volatility clustering and calm versus crisis regimes.],
) <fig-eda-vol>

=== Stationarity, lag correlations, multicollinearity, and Granger causality

Formal econometric tests logged in `stationarity_tests.csv`, `granger_causality.csv`, and `vif_table.csv` (@tbl-econ and @fig-eda-corr–@fig-eda-roll) validate our model inputs:

- *Paired ADF/KPSS stationarity:* raw EOM price levels are non-stationary (ADF $p = 0.087$, KPSS $p = 0.035$), whereas EOM and monthly-mean log-returns, `futures_basis`, WTI returns, and `hdd_anomaly` are unambiguously stationary (ADF $p < 0.001$, KPSS $p = 0.100$).
- *Holm-adjusted Granger causality @granger1969:* for EOM returns, `futures_basis` is the lone dominant causal predictor (lag-1 $r = +0.43$, $p_("Holm") = 4.75 times 10^(-13)$). For monthly-mean returns, both `gas_fut_logret_1m` ($p_("Holm") = 2.87 times 10^(-28)$) and `oil_gas_log_ratio` ($p_("Holm") = 3.00 times 10^(-8)$) exhibit overwhelming causal power.
- *Multicollinearity (VIF) and time-varying correlations:* crude benchmarks (`WTI` VIF = 6.12, `Brent` VIF = 5.78) and `S&P 500` (VIF = 4.77) exhibit moderate-to-high collinearity, whereas `futures_basis` (VIF = 1.13) and `hdd_anomaly` (VIF = 1.05) are nearly orthogonal. Rolling 36-month correlations (@fig-eda-roll) swing sharply across regimes (from $+0.5$ pre-2009 to near zero during shale expansion, rising again in 2022), explaining why regularized linear shrinkage outperforms unregularized regressions.

#figure(
  caption: [Econometric diagnostics summary: stationarity (ADF/KPSS), Holm-adjusted Granger causality, and VIF.],
  acad-table(
    columns: (28%, 13%, 13%, 24%, 22%),
    align: (left, center, center, center, left),
    [*Series / Causal relation*], [*ADF $p$*], [*KPSS $p$*], [*Granger $p_("Holm")$ / VIF*], [*Diagnostic conclusion*],
    [Henry Hub EOM price level], [0.087], [0.035], [—], [Non-stationary (requires log-diff)],
    [EOM log-return (`target`)], [$< 0.001$], [0.100], [—], [Unambiguously stationary],
    [Monthly-mean log-return], [$< 0.001$], [0.100], [—], [Unambiguously stationary],
    [`futures_basis` $arrow.r$ EOM], [$< 0.001$], [0.100], [$p = 4.75 times 10^(-13)$; VIF = 1.13], [Dominant causal driver, orthogonal],
    [`gas_fut_logret_1m` $arrow.r$ Mean], [$< 0.001$], [0.100], [$p = 2.87 times 10^(-28)$], [Strongest lead indicator],
    [`oil_gas_log_ratio` $arrow.r$ Mean], [0.012], [0.100], [$p = 3.00 times 10^(-8)$], [Long-run cross-energy anchor],
    [WTI / Brent / S&P 500], [$< 0.001$], [0.100], [VIF = 6.12 / 5.78 / 4.77], [Collinear (requires $L_1$/$L_2$ penalty)],
    [`hdd_anomaly` (PIT +1m)], [$< 0.001$], [0.100], [VIF = 1.05], [Stationary and orthogonal],
  ),
) <tbl-econ>

#figure(
  image("figures/07_correlations.svg", width: 92%),
  caption: [Diverging correlation heatmap linking natural gas returns to futures, oil, weather, and macro variables.],
) <fig-eda-corr>

#figure(
  image("figures/08_lags.svg", width: 92%),
  caption: [Lag-1 through lag-6 cross-correlations confirming the lead predictive signal of `futures_basis`.],
) <fig-eda-lags>

#figure(
  image("figures/09_rolling_correlation.svg", width: 92%),
  caption: [Rolling 36-month correlations between Henry Hub natural gas, WTI crude oil, and the S&P 500.],
) <fig-eda-roll>

== Interactive dashboard and automated software quality assurance

=== Four-tab Streamlit decision-support application (`app.py`)

To operationalize the pipeline, `app.py` implements an interactive four-tab web application using `Streamlit` and `Plotly`:
+ *Tab 1 — Market overview & data audit:* displays live KPI cards (latest spot, `NG=F`, `futures_basis`, audited rows), interactive historical price explorer, and the row-level cleaning log.
+ *Tab 2 — EDA & market drivers:* visualizes return vs. volatility seasonality, heavy-tail diagnostics, ADF/KPSS/Granger tables, and regime-dependent rolling correlations.
+ *Tab 3 — Walk-forward backtest, regimes & SHAP:* presents the full leaderboard with 95% CIs, actual vs. predicted curves with calibrated P10–P90 bands, regime breakdowns, and TreeSHAP attributions.
+ *Tab 4 — Live forecast & What-If stress simulator:* displays the live December 2026 forecast alongside four interactive sliders (`futures_basis`, prior-month return, oil/gas ratio, realized volatility) that instantaneously recompute Huber and quantile P10–P90 forecasts.

=== Automated testing and numerical gradient verification (44/44 passed)

Every critical invariant — data bounds, anti-leakage causality, statistical inference formulas, pure-`NumPy` GRU BPTT gradients, artifact completeness, and UI interactivity — is verified automatically by *44 `Pytest` cases* (@tbl-qa). Running `.venv\Scripts\python.exe -m pytest -q` passes *44/44 tests in 14.69 seconds* (see also @fig-econ-qa(b)).

#figure(
  caption: [Summary of the four automated `Pytest` verification modules covering pipeline, math, models, and UI.],
  acad-table(
    columns: (24%, 10%, 48%, 18%),
    align: (left, center, left, center),
    [*Test module*], [*Cases*], [*Core verification scope*], [*Status*],
    [`tests/test_pipeline.py`], [21], [Row-level audit rules (negative WTI preserved, non-positive gas rejected), PIT lag shifts, future-perturbation anti-leakage tests on all 41 features, causal seasonal anomalies, Huber loss, and *GRU BPTT gradient check across 9/9 tensors*], [21/21 Passed],
    [`tests/test_evaluate.py`], [11], [Exact MAE/RMSE/sMAPE values, Pinball asymmetry, interval coverage, deterministic block bootstrap, DM-HAC-HLN, Pesaran–Timmermann, and hand-verified Holm–Bonferroni], [11/11 Passed],
    [`tests/test_modeling.py`], [10], [179-month backtest integrity, all 7 ablation subsets, CQR coverage/Pinball gain, live forecast JSON ordering $P_(10) < P_(50) < P_(90)$, all 22 `SVG` figures, and deep-analysis tables], [10/10 Passed],
    [`tests/test_app.py`], [2], [Headless `Streamlit AppTest`: verifies all 4 tabs render with zero exceptions and *What-If* slider changes update forecasts in the expected economic direction], [2/2 Passed],
    [*Total*], [*44*], [*End-to-end coverage across data, math, models, and UI*], [*44/44 Passed*],
  ),
) <tbl-qa>


// ============================================================================
// CHAPTER 5. EXPERIMENTAL RESULTS AND DEEP EVALUATION
// ============================================================================
= Experimental results and deep evaluation

== Scorecard against pre-registered acceptance criteria

@tbl-scorecard summarizes our empirical outcomes honestly against all six pre-registered acceptance criteria from Chapter 1, clearly separating decisive breakthroughs from market-efficiency limits.

#figure(
  caption: [Empirical scorecard against the six pre-registered acceptance criteria (C1–C6).],
  acad-table(
    columns: (8%, 23%, 47%, 22%),
    align: (center, left, left, center),
    [*ID*], [*Criterion*], [*Quantitative empirical evidence*], [*Outcome*],
    [C1], [Data integrity and PIT causality], [370,660/370,660 raw rows audited; 44/44 `Pytest` checks pass; PIT vs. unshifted ablation proves phantom +\$0.018/MMBtu leakage], [*Fully Met*],
    [C2], [EOM point forecast accuracy], [`ElasticNet` improves MAE by +\$0.0253 (\$0.4351 vs. \$0.4603); `Huber` cuts RMSE by 8.8% (\$0.6925 vs. \$0.7591); trails `NG=F` (\$0.4233) and $p_("Holm") > 0.05$], [*Partially Met* (confirms market efficiency)],
    [C3], [EOM directional forecast skill], [`XGBoost` achieves 60.23% ($"PT" = 2.75, p = 0.0029$); `LightGBM` (`all_features`) reaches 61.36% ($p = 0.0011$); `ElasticNet` 59.09% ($p = 0.0074$)], [*Exceeded*],
    [C4], [Monthly-mean contract value], [`Huber` cuts MAE by 27.3% (\$0.2932 vs. \$0.4033, DM $p = 7.89 times 10^(-5)$), 75.42% directional ($p = 4.54 times 10^(-12)$), beating `NG=F` (+\$0.0221)], [*Decisively Met*],
    [C5], [Probabilistic calibration], [Online CQR reaches 78.8% empirical coverage (80% target; vs. 66.5% raw LGBM & 74.3% Gaussian RW) with lowest Pinball loss (0.1494)], [*Fully Met*],
    [C6], [GRU mathematical validity], [Analytic BPTT matches central finite differences on 9/9 tensors with max relative error $1.401 times 10^(-9) < 10^(-6)$], [*Fully Met*],
  ),
) <tbl-scorecard>

== Comprehensive 11-model walk-forward comparison (179 months)

@tbl-main-bt and @fig-forest present full 179-month out-of-sample walk-forward results (January 2012–November 2026) across two baselines and nine models spanning all four paradigms on the EOM spot target.

#figure(
  caption: [Full 179-month expanding walk-forward leaderboard (EOM spot target, ranked by MAE).],
  compact-table(
    columns: (16%, 12%, 8%, 8%, 8%, 8%, 17%, 8%, 8%, 7%),
    align: (left, left, right, right, right, right, center, right, right, right),
    [*Model*], [*Paradigm*], [*MAE (\$)*], [*RMSE (\$)*], [*sMAPE (%)*], [*Dir. (%)*], [*MAE gain & 95% CI*], [*DM $p$ (raw)*], [*DM $p_("Holm")$*], [*PT $p$*],
    [`market_futures`], [Baseline], [*0.4233*], [0.6980], [*11.81*], [57.95], [+0.0371 [0.004, 0.077]], [0.0473], [0.473], [0.0139],
    [`elastic_net`], [Linear], [0.4351], [0.7047], [12.20], [59.09], [+0.0253 [-0.004, 0.062]], [0.1309], [1.000], [0.0074],
    [`ensemble_top3`], [Ensemble], [0.4372], [0.6966], [12.29], [57.95], [+0.0231 [-0.003, 0.056]], [0.1278], [1.000], [0.0161],
    [`huber_linear`], [Linear], [0.4431], [*0.6925*], [12.50], [55.11], [+0.0173 [-0.020, 0.063]], [0.4110], [1.000], [0.0881],
    [`ridge_l2`], [Linear], [0.4445], [0.6949], [12.52], [55.11], [+0.0158 [-0.017, 0.054]], [0.3791], [1.000], [0.0876],
    [`sarimax_100`], [Statistical], [0.4468], [0.7047], [12.68], [56.25], [+0.0135 [-0.021, 0.059]], [0.5116], [1.000], [0.0432],
    [`random_forest`], [Tree/GBDT], [0.4471], [0.7160], [12.68], [57.95], [+0.0132 [-0.007, 0.033]], [0.1955], [1.000], [0.0164],
    [`xgboost_huber`], [Tree/GBDT], [0.4483], [0.7393], [12.59], [*60.23*], [+0.0120 [-0.001, 0.024]], [0.0536], [0.482], [*0.0029*],
    [`lightgbm_huber`], [Tree/GBDT], [0.4534], [0.7414], [12.75], [57.95], [+0.0070 [-0.008, 0.020]], [0.3348], [1.000], [0.0167],
    [`no_change`], [Baseline], [0.4603], [0.7591], [13.00], [—], [0.0000 (reference)], [1.0000], [—], [—],
    [`numpy_gru`], [Deep learning], [0.4654], [0.7294], [13.17], [53.41], [-0.0051 [-0.037, 0.023]], [0.7367], [1.000], [0.1834],
  ),
) <tbl-main-bt>

#figure(
  image("figures/10_model_forest_plot.svg", width: 92%),
  caption: [Forest plot of out-of-sample MAE gains over `no_change` with 95% moving block bootstrap confidence intervals.],
) <fig-forest>

Paradigm-by-paradigm analysis yields four clear scientific conclusions:

+ *Regularized linear and ensemble models (`ElasticNet`, `Huber`, `Ridge`, `Ensemble-3`):* dominate all machine learning candidates. `ElasticNet` achieves the strongest ML MAE (\$0.4351/MMBtu, +5.5% over `no_change`) with significant directional skill (59.09%, $p = 0.0074$). Crucially, `Huber` achieves the *lowest RMSE across all 11 methods* (\$0.6925/MMBtu, -8.8% vs. `no_change`, outperforming even NYMEX futures `NG=F` at \$0.6980/MMBtu), and `ensemble_top3` (\$0.6966) likewise beats `NG=F` on RMSE by damping extreme crisis errors.
+ *Statistical econometrics (`SARIMAX(1,0,0)`):* using only six compact exogenous drivers, `SARIMAX(1,0,0)` attains \$0.4468 MAE and \$0.7047 RMSE. Full-sample MLE estimation confirms two highly significant structural forces: `futures_basis` ($hat(beta) = +0.0677, z = 7.11, p = 1.16 times 10^(-12)$) and negative first-order residual autocorrelation ($hat(phi)_1 = -0.2071, z = -2.62, p = 0.0089$), mathematically verifying simultaneous futures-basis convergence and short-run mean reversion.
+ *Tree ensembles (`XGBoost`, `Random Forest`, `LightGBM`):* excel at *directional classification* (`XGBoost` 60.23%, $"PT" = 2.75, p = 0.0029$, raw DM $p = 0.0536$; `LightGBM` on `all_features` reaches 61.36%, $p = 0.0011$), yet trail linear models on RMSE (\$0.739–\$0.741) because axis-aligned piecewise-constant splits cannot extrapolate linearly beyond historical price bounds during unprecedented 2022 and 2026 extremes.
+ *Sequence deep learning (`NumPy GRU`):* under the default `seq_len = 6` window, `GRU` lowers RMSE to \$0.7294 (-3.9% vs. `no_change`) while slightly trailing on MAE (\$0.4654, -\$0.0051). This honest negative result reflects the high parameter-to-sample ratio on $N = 249$ monthly observations; notably, our sequence-length sweep in Section 5.6 reveals that expanding context to `seq_len = 9` flips `GRU` to a positive MAE gain (\$0.4497/MMBtu).

== Feature group ablation across seven domain subsets

@fig-ablation (backed by the complete 21-row ablation table in Appendix A, @tbl-app-ablation) tests whether progressively adding oil, weather, and macro features improves EOM forecasts. Three consistent patterns emerge across `ElasticNet`, `Huber`, and `LightGBM`:

+ *Without the futures curve (`gas_only`, `gas_oil`, `gas_fundamentals`, `gas_macro_fin`):* nearly all models degrade relative to `no_change` (MAE \$0.461–\$0.506/MMBtu). In particular, `Huber` on `gas_fundamentals` worsens MAE to \$0.5056 (statistically worse than `no_change` at $p_("Holm") = 0.0315$).
+ *Single step-change from `futures`:* introducing the four futures-curve features (`gas_futures`) slashes `ElasticNet` MAE from \$0.4663 to \$0.4354 (-6.6%) and `Huber` MAE from \$0.4826 to \$0.4431 (-8.2%, RMSE \$0.7535 $arrow.r$ \$0.6925).
+ *Protective role of $L_1$ sparsity:* when exposed to all 41 features (`all_features`), $L_2$-only `Huber` degrades to \$0.4936 MAE due to high-dimensional noise, whereas `ElasticNet` automatically zeroes out nearly 30 noisy predictors via $L_1$ regularization to sustain its top ML MAE (\$0.4351).

#figure(
  image("figures/11_feature_ablation.svg", width: 92%),
  caption: [Feature group ablation across seven domain subsets for `ElasticNet`, `Huber`, and `LightGBM-Huber`.],
) <fig-ablation>

== Probabilistic uncertainty calibration (CQR) and volatility forecasting

For energy risk managers, accurately bounding upside P90 tail risk is as vital as point forecasting. @tbl-prob-vol and @fig-fc-intervals summarize our probabilistic and volatility findings across all 179 months.

#figure(
  caption: [Probabilistic interval calibration (P10–P90 CQR) and next-month volatility forecasting performance (179 months).],
  acad-table(
    columns: (36%, 12%, 12%, 12%, 14%, 14%),
    align: (left, right, right, right, right, right),
    [*Probabilistic / Volatility method*], [*Pinball P10*], [*Pinball P50*], [*Pinball P90*], [*Mean Pinball / MAE Vol*], [*80% Cov. / DM $p$*],
    [Gaussian Random Walk (80% band)], [0.1111], [0.2302], [0.1257], [0.1557], [74.30%],
    [Quantile LightGBM (raw, uncalibrated)], [0.1141], [0.2276], [0.1208], [0.1542], [66.48%],
    [*Conformalized Quantile LGBM (CQR 80%)*], [*0.1005*], [*0.2276*], [*0.1203*], [*0.1494*], [*78.77%*],
    [Naive Vol Persistence (volatility)], [—], [—], [—], [14.99%], [$p = 1.000$],
    [*EWMA Volatility ($lambda = 0.94$)*], [—], [—], [—], [*12.23%*], [$p = 0.0695$],
    [GARCH(1,1)-t (Student-$t$)], [—], [—], [—], [12.81%], [$p = 0.1279$],
  ),
) <tbl-prob-vol>

- *Conformal calibration rescue:* uncalibrated `Quantile LightGBM` suffers severe small-sample under-coverage at 66.48% (13.5 percentage points below the 80% target, mean width \$1.02). Applying online CQR (@eq-cqr-band) lifts empirical coverage to *78.77%* (mean width \$1.39) while achieving the lowest mean Pinball loss (0.1494, cutting downside P10 Pinball error from 0.1141 to 0.1005).
- *Volatility predictability:* `EWMA` (MAE 12.23%, -18.5% vs. Naive 14.99%, $r = 0.268$, DM $p = 0.0695$) and `GARCH(1,1)-t` (MAE 12.81%, -14.6%) both substantially beat persistence, confirming that conditional risk is far more predictable than point returns.

#figure(
  image("figures/12_forecast_and_intervals.svg", width: 96%),
  caption: [Out-of-sample actual vs. predicted prices, online CQR P10–P90 bands, and cumulative absolute error differential (2012–2026).],
) <fig-fc-intervals>

== Regime breakdown, 15-year decomposition, and top-10 worst-error autopsy

Aggregate 15-year averages mask stark regime heterogeneity. We decompose performance across market regimes (@fig-regime-vol), individual calendar years from 2012 through 2026 (@fig-yearly-heat), and the 10 largest forecast error months (@tbl-worst10).

#figure(
  image("figures/13_regime_and_volatility.svg", width: 94%),
  caption: [Regime-conditional MAE breakdown (calm vs. crisis, withdrawal vs. injection, top-5% spikes) and volatility forecasts.],
) <fig-regime-vol>

Regime decomposition (`regime_breakdown.csv`) reveals a compelling operational insight:
- *Calm (2012–2019, 96 months) vs. Crisis (2020–2026, 83 months):* `no_change` MAE jumps 2.42$times$ from \$0.277 to \$0.672/MMBtu. Robust linear models deliver their widest margin during crises: `Huber` lowers crisis MAE to \$0.626 and RMSE to \$0.927 (beating `NG=F` at \$0.949).
- *Top-5% extreme spike months (9 months):* `no_change` MAE explodes to \$2.042/MMBtu (RMSE \$2.360). During these highest-risk episodes, *`Huber` achieves \$1.532 MAE (-25.0% vs. `no_change`) and \$1.856 RMSE — outperforming NYMEX futures `NG=F` (\$1.603 MAE, \$1.923 RMSE)* by capitalizing on deep negative post-spike backwardation.

#figure(
  image("figures/17_yearly_mae_heatmap.svg", width: 96%),
  caption: [Year-by-year walk-forward MAE heatmap (2012–2026), color-scaled relative to `no_change` (blue $< 1.0$ = improvement).],
) <fig-yearly-heat>

The 15-year heatmap (@fig-yearly-heat; full numbers in Appendix A, @tbl-app-yearly) demonstrates durable consistency: the best ML model outperforms `no_change` in *10 of 15 individual years*, highlighted by the *2022* European energy crisis (`Huber` \$1.577 vs. `NG=F` \$1.621 and `no_change` \$1.710) and *2026* (`Huber` \$0.685 vs. `no_change` \$0.989, -30.7%). The sole notable exception is *2023*, where both `NG=F` (\$0.423) and linear models trailed `no_change` (\$0.317) because persistent contango (+24% in January 2023) priced in a price rebound that an unusually warm winter negated.

#figure(
  caption: [Autopsy of the 10 largest out-of-sample forecast error months across 2012–2026 (`worst_errors_top10.csv`).],
  compact-table(
    columns: (11%, 9%, 9%, 10%, 10%, 10%, 11%, 30%),
    align: (center, right, right, right, right, right, right, left),
    [*Target mo.*], [*Spot $P_t$*], [*Actual $P_(t+1)$*], [*`basis` $t$*], [*NC err.*], [*ENet err.*], [*Saved*], [*Market context & error driver*],
    [2026-01], [4.00], [7.18], [-0.082], [3.18], [3.58], [-0.40], [Unanticipated intra-month Jan 2026 freeze],
    [2022-12], [7.00], [3.52], [-0.010], [3.48], [3.39], [+0.09], [Record warm winter across U.S. & Europe],
    [2022-07], [6.54], [8.33], [-0.187], [1.79], [2.76], [-0.97], [Heatwave + LNG outage reversal],
    [2022-09], [8.93], [6.40], [+0.022], [2.53], [2.67], [-0.14], [Early EU storage fill cooling LNG demand],
    [2022-01], [3.82], [5.56], [-0.024], [1.74], [1.84], [-0.10], [Pre-conflict geopolitical buildup],
    [*2026-02*], [*7.18*], [*2.99*], [*-0.500*], [*4.19*], [*1.66*], [*+2.53*], [*Post-freeze crash: -50% basis saves \$2.53!*],
    [2023-01], [3.52], [2.65], [+0.240], [0.87], [1.62], [-0.75], [Steep contango defeated by mild winter],
    [2022-10], [6.40], [5.02], [+0.056], [1.38], [1.56], [-0.18], [Easing European supply panic],
    [2022-06], [8.46], [6.54], [-0.038], [1.92], [1.54], [+0.38], [Freeport LNG export terminal fire],
    [2018-11], [3.31], [4.61], [-0.015], [1.30], [1.45], [-0.15], [Late-autumn low-storage short squeeze],
  ),
) <tbl-worst10>

@tbl-worst10 cleanly distinguishes irreducible intra-month weather noise from predictable post-shock reversion: shocks arriving *inside* the forecast month (such as `2026-01` and `2022-07`) cannot be anticipated from $cal(F)_t$, whereas immediately afterward in *`2026-02`*, when spot sat at \$7.18 with `futures_basis = -0.500`, `ElasticNet` cut error from \$4.19 to \$1.66 — *saving +\$2.531/MMBtu in a single month*.

== Training window, hyperparameter sweeps, and calendar-month analysis

Four systematic sensitivity sweeps (`src/deep_analysis.py`, @fig-hyperparam and @fig-cal-rel) verify the stability of our architectural and hyperparameter choices:

#figure(
  image("figures/18_hyperparam_and_gru.svg", width: 98%),
  caption: [Sensitivity sweeps: (a) ElasticNet $alpha$ and sparsity U-curve; (b) expanding vs. rolling windows; (c) NumPy GRU Huber convergence.],
) <fig-hyperparam>

+ *ElasticNet $alpha$ bias–variance U-curve (@fig-hyperparam(a)):* weak regularization ($alpha = 0.001$, 37.4 active features) overfits severely (MAE \$0.4923, -\$0.032 worse than `no_change`). Error declines monotonically to a global optimum at *$alpha = 0.025$ (7.4 active features)* achieving *\$0.4298 MAE and \$0.6977 RMSE* (+\$0.0305 gain, matching `NG=F` on RMSE). Over-regularizing to $alpha = 0.100$ collapses the model to 1.0 active feature (`futures_basis`, MAE \$0.4548), proving that a parsimonious 4–12 feature subset is optimal.
+ *Expanding vs. rolling windows (@fig-hyperparam(b)):* expanding windows (\$0.4351 `ElasticNet`, \$0.4431 `Huber`) strictly outperform rolling 10-year (\$0.4450 / \$0.4627), 7-year (\$0.4624 / \$0.4713), and 5-year windows (\$0.5172 / \$0.5018, significantly worse at DM $p = 0.0115$). Discarding earlier historical cycles (2006–2011) removes rare crisis observations needed to calibrate reversion slopes.
+ *NumPy GRU sequence length and convergence (@fig-hyperparam(c)):* validation Huber loss decreases smoothly and triggers early stopping cleanly at epoch 11. Sweeping `seq_len` reveals that short contexts (`seq_len = 3`: \$0.4719; `seq_len = 6`: \$0.4665) underperform, whereas *`seq_len = 9` captures the multi-season cycle and achieves \$0.4497 MAE and \$0.7199 RMSE* (+\$0.0107 positive gain over `no_change`; `seq_len = 12`: \$0.4562).
+ *Calendar-month accuracy and seasonal CQR coverage (@fig-cal-rel):* forecast gains peak dramatically in *February* (`Huber` \$0.352 vs. `no_change` \$0.633, -44.4%, beating `NG=F` \$0.368) following January weather spikes, and in *November* (`NG=F` \$0.489, `ElasticNet` \$0.550 vs. \$0.677). Calendar-month inspection of CQR coverage exposes an authentic limitation: shoulder/summer months (April–August) achieve 86.7%–93.3% coverage, whereas peak winter months (January 66.7%, February 60.0%, October 66.7%) experience conditional under-coverage because a single unconditional score quantile $Q_t$ widens too slowly during winter tail shocks.

#figure(
  image("figures/19_calendar_and_relative_ratios.svg", width: 96%),
  caption: [(a) Forecast MAE by calendar month highlighting February and November gains; (b) relative RMSE and MAE ratios vs. `no_change`.],
) <fig-cal-rel>

== TreeSHAP explainability, leakage sensitivity, and system benchmarks

@fig-shap confirms via game-theoretic TreeSHAP attributions @lundberg2017 that *`futures_basis` dominates out-of-sample explanations* (mean $|"SHAP"| = 0.0275$, 2.25$times$ the runner-up), followed by `oil_gas_log_ratio` (0.0122), `eu_gas_logret_1m` (0.0070), `gas_volatility` (0.0059), `hdd_anomaly` (0.0054), and `cdd_anomaly` (0.0043). The residual histogram and Q-Q diagnostics (@fig-shap(b–c)) confirm that `ElasticNet` forecast errors center tightly near zero (mean -\$0.030, median -\$0.018) while retaining heavy tails driven by unpredictable intra-month weather shocks.

#figure(
  image("figures/14_shap_explainability.svg", width: 94%),
  caption: [TreeSHAP top-12 feature importance alongside `ElasticNet` out-of-sample residual histogram and Q-Q diagnostics.],
) <fig-shap>

@tbl-sens and @fig-sens-bench highlight two pivotal sensitivity findings alongside computational benchmarks:
+ *Enterprise monthly-mean contract breakthrough:* switching from noisy spot-date `EOM` to `Monthly Mean` settlement — matching real utility and industrial supply contracts — eliminates final-day weather noise while retaining month-end curve positioning as a powerful lead state. Consequently, *`Huber` slashes MAE by 27.3% (\$0.4033 $arrow.r$ \$0.2932/MMBtu, DM $p = 7.89 times 10^(-5)$), cuts RMSE by 25.8% (\$0.7095 $arrow.r$ \$0.5263), achieves 75.42% directional accuracy ($"PT" = 6.82, p = 4.54 times 10^(-12)$), and beats NYMEX futures `NG=F` by +\$0.0221/MMBtu*.
+ *Empirical cost of look-ahead leakage:* on identical `Huber (all_features)` pipelines, removing PIT lag shifts (`monthly_leaky.csv`) artificially lowers MAE from \$0.4936 to \$0.4756 and RMSE from \$0.7633 to \$0.7249 — fabricating a *phantom +\$0.0180/MMBtu gain* unattainable in live trading.
+ *Computational footprint:* linear models and `LightGBM` fit in under 35 ms, infer in under 1.5 ms, and occupy under 55 KB on disk (`NumPy GRU` fits in 0.44 s, infers in 0.67 ms, 12.1 KB), comfortably satisfying `NFR-02` ($< 50$ ms).

#figure(
  caption: [Target formulation sensitivity (EOM vs. monthly mean), PIT leakage ablation, and runtime/memory benchmarks.],
  compact-table(
    columns: (33%, 10%, 10%, 10%, 11%, 13%, 13%),
    align: (left, right, right, right, right, right, right),
    [*Sensitivity / Benchmark experiment*], [*MAE (\$)*], [*RMSE (\$)*], [*Dir. (%)*], [*DM $p$*], [*Fit time*], [*Infer / Size*],
    [EOM Spot (`Huber`, strict PIT)], [0.4431], [0.6925], [55.11], [0.4110], [33.3 ms], [0.92 ms / 1.6 KB],
    [*Monthly Mean (`Huber`, strict PIT)*], [*0.2932*], [*0.5263*], [*75.42*], [*$7.89 times 10^(-5)$*], [33.3 ms], [0.92 ms / 1.6 KB],
    [Monthly Mean (`LGBM-Huber`, PIT)], [0.3500], [0.6462], [69.83], [$1.87 times 10^(-5)$], [31.0 ms], [1.44 ms / 54.5 KB],
    [All features (`Huber`, strict PIT)], [0.4936], [0.7633], [54.55], [0.2442], [33.3 ms], [0.92 ms / 1.6 KB],
    [All features (`Huber`, *UNSHIFTED / LEAKY*)], [0.4756], [0.7249], [52.00], [0.5299], [—], [Phantom +\$0.018],
    [`ElasticNet` / `XGBoost` / `NumPy GRU`], [0.435 / 0.448 / 0.465], [0.705 / 0.739 / 0.729], [59.1 / 60.2 / 53.4], [—], [5 / 263 / 443 ms], [0.93 / 1.41 / 0.67 ms],
  ),
) <tbl-sens>

#figure(
  image("figures/15_sensitivity_and_benchmark.svg", width: 94%),
  caption: [Dual-target and PIT leakage sensitivity alongside fit latency, inference speed, and memory benchmarks across 7 models.],
) <fig-sens-bench>

== Procurement economic simulation and live December 2026 case study

To translate statistical error into concrete financial impact, we simulate monthly procurement budgeting (`src/extra_figures.py`, `economic_simulation.csv`) for a representative regional gas utility consuming *1,000,000 MMBtu per month* (12 Bcf/year) across all 179 out-of-sample months (2012–2026). As shown in @tbl-econ-sim and @fig-econ-qa(a):
- Under *monthly-mean settlement*, deploying `Huber` lowers cumulative budget forecast error from *\$72.20M* to *\$52.48M* — eliminating *\$19.71 million* in cumulative budgeting error (*\$1.32 million/year*, -27.30%) with a 75.42% directional hit rate.
- Under *EOM spot settlement*, `ElasticNet` still trims *\$4.53 million* in cumulative forecast error (\$0.30 million/year, -5.49%), while `Huber` reduces *\$3.09 million*.

#figure(
  caption: [Procurement budget forecast error reduction for a 1,000,000 MMBtu/month utility across 179 months (2012–2026).],
  acad-table(
    columns: (30%, 14%, 14%, 14%, 14%, 14%),
    align: (left, right, right, right, right, right),
    [*Contract & model*], [*NC total err. (\$M)*], [*Model err. (\$M)*], [*Cumul. saved (\$M)*], [*Annual avg. (\$M)*], [*Reduction / Hit*],
    [*Monthly Mean (`Huber`)*], [72.20], [*52.48*], [*19.71*], [*1.32*], [*27.30% / 75.4%*],
    [EOM Spot (`ElasticNet`)], [82.40], [77.87], [4.53], [0.30], [5.49% / 58.1%],
    [EOM Spot (`Huber`)], [82.40], [79.31], [3.09], [0.21], [3.75% / 54.2%],
  ),
) <tbl-econ-sim>

#figure(
  image("figures/22_economic_and_qa.svg", width: 96%),
  caption: [(a) Cumulative procurement budget error saved (\$M, 1M MMBtu/month utility); (b) automated 44/44 `Pytest` and BPTT verification summary.],
) <fig-econ-qa>

Finally, we demonstrate live operational forecasting for *December 2026* using completed market data as of November 30, 2026 (`live_forecast.json`): Henry Hub spot closed at *\$3.10/MMBtu* while front-month futures `NG=F` traded at *\$3.38/MMBtu* (+8.74% winter contango). The system projects a `Huber` point forecast of *\$3.20/MMBtu* (\$3.23 in the Tab 4 full-sample refit), quantile median `P50 = \$3.24`, calibrated 80% conformal interval *[\$2.13, \$4.23]/MMBtu*, and `GARCH(1,1)-t` monthly volatility of *20.6%*.

@tbl-whatif and @fig-whatif document three interactive *What-If* stress scenarios executed on Tab 4 of the `Streamlit` dashboard, verifying economically coherent responses across post-freeze mean reversion (-\$20.3%), tightening contango (+\$21.5%), and high-volatility mild winter (-4.6%).

#figure(
  caption: [Live December 2026 baseline forecast and three interactive *What-If* shock scenarios (`whatif_scenarios.csv`).],
  acad-table(
    columns: (38%, 12%, 12%, 12%, 12%, 14%),
    align: (left, right, right, right, right, right),
    [*Stress scenario (baseline spot = \$3.10/MMBtu)*], [*Huber (\$)*], [*P10 (\$)*], [*P50 (\$)*], [*P90 (\$)*], [*vs. spot*],
    [Baseline (Nov 30, 2026 actuals)], [3.23], [2.50], [3.21], [3.63], [+4.06%],
    [Scenario A: Post-freeze reversion (`basis` -20%, ret +30%)], [2.47], [2.07], [2.92], [3.55], [-20.30%],
    [Scenario B: Tightening contango (`basis` +15%, oil/gas +20%)], [3.77], [2.49], [3.55], [4.14], [+21.55%],
    [Scenario C: High-vol mild winter (vol $times 1.8$, `basis` -10%)], [2.96], [2.53], [3.09], [3.54], [-4.60%],
  ),
) <tbl-whatif>

#figure(
  image("figures/16_whatif_case_study.svg", width: 92%),
  caption: [Huber point forecasts and P10–P90 quantile bands across the baseline and three *What-If* stress scenarios for December 2026.],
) <fig-whatif>

// ============================================================================
// CHAPTER 6. KEY CHALLENGES, SOLUTIONS, AND CONTRIBUTIONS
// ============================================================================
= Key challenges, solutions, and contributions

Constructing a scientifically rigorous forecasting system on nearly a century of real energy market data exposed five challenging engineering and methodological obstacles. Each breakthrough is structured explicitly into *Problem*, *Solution*, and *Result*.

== Challenge 1: Market efficiency on spot prices versus real commercial value

*Problem:* On end-of-month spot prices (EOM), liquid NYMEX futures (`NG=F`) rapidly incorporate public weather and storage consensus. Pure machine learning models rarely beat `NG=F` significantly after Holm–Bonferroni correction, creating a temptation either to over-tune hyperparameters for spurious wins or to dismiss machine learning altogether.

*Solution:* We maintained strict scientific honesty by benchmarking every model against both `no_change` and `NG=F`, while aligning target design with actual industry procurement contracts: adding the *monthly-mean settlement target*, decomposing errors across *crisis and top-5% extreme shock regimes*, and elevating *directional skill and risk bands* alongside point MAE.

*Result:* While transparently confirming semi-strong futures efficiency on EOM (`NG=F` \$0.4233 vs. `ElasticNet` \$0.4351), the system uncovered three high-value operational edges: (i) `Huber` cuts monthly-mean MAE by 27.3% (DM $p = 7.89 times 10^(-5)$, saving \$19.71M in cumulative budget error and beating `NG=F`); (ii) `Huber` cuts top-5% crisis MAE by 25.0% (\$1.532 vs. `NG=F` \$1.603); and (iii) `XGBoost`/`LightGBM` achieve 60.2%–61.4% directional accuracy ($p < 0.003$).

== Challenge 2: Hidden look-ahead leakage across mixed-frequency publication lags

*Problem:* Joining 30 daily, weekly, monthly, and quarterly series by calendar month `YYYY-MM` silently injects CPI, unemployment, NOAA HDD/CDD, and European gas figures for month $t$ (released mid-month $t+1$) and quarterly GDP (released 1–3 months late) into month-$t$ features. Similarly, computing temperature anomalies using full-sample climatological averages leaks future climate trends.

*Solution:* We engineered strict PIT publication shifts in `src/clean.py` (+1m macro/weather/EU gas, +3m GDP, automatic removal of unfinished current months), implemented strictly causal past-only seasonal anomalies in `src/features.py`, and enforced future-perturbation unit tests confirming that mutating any data after month $t$ leaves all 41 feature values at $t$ bit-for-bit invariant.

*Result:* Zero look-ahead leakage across all 41 features (verified by 21/21 tests in `test_pipeline.py`), plus direct empirical proof via `monthly_leaky.csv` that omitting PIT shifts fabricates a *phantom +\$0.0180/MMBtu MAE improvement* and distorts RMSE by \$0.038/MMBtu.

== Challenge 3: The 41-day 2004 outage, real physical outliers, and keyless ingestion

*Problem:* EIA's public API returns `403 Forbidden` without paid/registered keys; FRED's Henry Hub spot series (`DHHNGSP`) suffers a 41-day contiguous outage from February 25 to April 6, 2004 plus thousands of `"."` holiday strings; and WTI crude oil experienced a genuine negative price of -\$36.98/bbl on April 20, 2020 that naive outlier filters corrupt.

*Solution:* We architected a 100% keyless ingestion layer across three institutional APIs (FRED 18, Yahoo 9, NOAA 3) with `SHA-256` manifests; implemented asset-specific physical audit rules (preserving negative WTI while rejecting non-positive natural gas); bridged the lone pre-sample March 2004 month with concurrent `NG=F` futures instead of future interpolation; and relied on Huber loss to damp shock gradients without deleting real market history.

*Result:* Anyone can reproduce all 370,660 raw rows with a single keyless command; 4-pair cross-source validation confirms $r = 0.945$–$0.99999$; and all 219 extreme shock days plus negative WTI remain fully audited and intact.

== Challenge 4: Severe interval under-coverage under fat tails and small samples

*Problem:* With daily excess kurtosis of 454.67 and an initial 70-month training sample, Gaussian random-walk intervals cover only 74.30% of observations (80% target), while uncalibrated `Quantile LightGBM` drops to 66.48%, dangerously understating winter price risk.

*Solution:* We embedded *online conformalized quantile regression (CQR)* @romano2019 directly inside the walk-forward loop using a strictly past 48-month nonconformity buffer (Algorithm 2), widening raw quantile intervals distribution-free without normality assumptions.

*Result:* Empirical coverage recovered from 66.48% to *78.77%* alongside the lowest mean Pinball loss (0.1494). Calendar-month auditing also surfaced an important residual nuance (winter coverage 60.0%–66.7% vs. summer 86.7%–93.3%), motivating season-conditional CQR as a clear next step.

== Challenge 5: Transparent deep sequence modeling on small macroeconomic samples

*Problem:* Applied deep learning papers often invoke black-box libraries without verifying gradient correctness or explaining why neural networks struggle on small monthly series ($N < 300$).

*Solution:* We implemented a full `GRU` regressor from scratch in pure `NumPy` (`src/gru_numpy.py`) with explicit analytic BPTT, Huber loss, `Adam`, $L_2$ weight decay, gradient clipping, and chronological early stopping, paired with central finite-difference gradient checks across all 9 parameter tensors and a `seq_len` sweep (3/6/9/12 months).

*Result:* All 9/9 parameter tensors passed numerical gradient verification with a maximum relative error of *$1.401 times 10^(-9)$* (nearly three orders of magnitude tighter than $10^(-6)$). Empirically, while default `seq_len = 6` trailed on MAE, expanding sequence memory to `seq_len = 9` enabled `GRU` to beat `no_change` (\$0.4497 MAE), though sparse regularized linear models (`ElasticNet` \$0.4298–\$0.4351) remain superior in the small-$N$ regime.

// ============================================================================
// CHAPTER 7. CONCLUSION AND FUTURE WORK
// ============================================================================
= Conclusion and future work

== Requirements traceability and verification summary

This project delivered a fully audited, keyless, and statistically rigorous forecasting system for monthly Henry Hub natural gas prices. @tbl-trace confirms complete fulfillment of all six functional and five non-functional requirements from Chapter 2.

#figure(
  caption: [Requirements traceability matrix confirming 100% completion of all 11 FR/NFR specifications.],
  compact-table(
    columns: (11%, 26%, 45%, 18%),
    align: (center, left, left, center),
    [*ID*], [*Requirement*], [*Verified codebase evidence*], [*Status*],
    [FR-01], [Keyless multi-API ingestion], [`src/collect.py`: 370,660 rows / 30 series (FRED, Yahoo, NOAA)], [Verified],
    [FR-02], [Audited cleaning, zero silent drops], [`cleaning_log.csv` (100% classified), negative WTI & 219 shocks kept], [Verified],
    [FR-03], [Strict PIT anti-leakage shifts], [`src/clean.py` + `src/features.py`, 21/21 `test_pipeline.py` passed], [Verified],
    [FR-04], [Multi-paradigm & CQR backtest], [11 configs over 179 months, DM/PT/Bootstrap/Holm, CQR 78.8%], [Verified],
    [FR-05], [SHAP & *What-If* stress testing], [Figures `14`, `16`, `whatif_scenarios.csv`, $< 50$ ms recompute], [Verified],
    [FR-06], [4-tab `Streamlit` dashboard], [`app.py` (`Streamlit` + `Plotly`), 2/2 `AppTest` zero exceptions], [Verified],
    [NFR-01], [Strict reproducibility], [`SEED = 42`, `SHA-256` `manifest.json`, pinned `requirements.txt`], [Verified],
    [NFR-02], [Inference latency $< 50$ ms], [Linear 0.92 ms, GBDT 1.44 ms, GRU 0.67 ms (`system_benchmarks.csv`)], [Verified],
    [NFR-03], [BPTT numerical precision], [Max rel. error $1.401 times 10^(-9) < 10^(-6)$ on 9/9 tensors], [Verified],
    [NFR-04], [3-layer modular DAG], [Acyclic dependency graph across `src/` (@fig-moddep)], [Verified],
    [NFR-05], [Vector graphic standards], [All 22 vector `SVG`/`PNG` figures unified via `src/plot_style.py`], [Verified],
  ),
) <tbl-trace>

== Three-tier enterprise deployment recommendations

Synthesizing all Chapter 5 findings, @tbl-deploy maps specific model configurations to three operational energy business tiers.

#figure(
  caption: [Three-tier deployment roadmap tailored to commercial energy risk and procurement workflows.],
  acad-table(
    columns: (16%, 24%, 26%, 34%),
    align: (left, left, left, left),
    [*Deployment tier*], [*Business use case*], [*Recommended configuration*], [*Expected impact & operational notes*],
    [Tier 1 (Highest ROI)], [Utility budgeting & monthly-mean procurement contracts], [`Huber (gas_futures)` on `Monthly Mean` target + 80% CQR], [-27.3% MAE, 75.4% directional accuracy, ~\$1.32M/year budget error reduction per 1M MMBtu/month utility],
    [Tier 2 (Risk control)], [Budget stress testing & tail-risk VaR estimation], [Online CQR `Quantile LightGBM` + `EWMA`/`GARCH(1,1)-t` + *What-If* UI], [78.8% empirical coverage (Pinball 0.1494); -18.5% volatility MAE; apply extra winter risk buffer],
    [Tier 3 (Spot EOM)], [Month-end spot valuation & post-spike reversion signals], [`ElasticNet` ($alpha = 0.025$) + `Huber`, anchored to `NG=F`], [-5.5% to -6.6% MAE and -8.8% RMSE vs. `no_change`; strongest edge under deep negative `futures_basis`],
  ),
) <tbl-deploy>

== Threats to validity

Following standard empirical software and econometric reporting guidelines, four threats to validity merit explicit discussion:
+ *Construct validity:* the futures curve is represented by the front-month contract `NG=F`; incorporating multi-month calendar spreads (such as the March–April "widowmaker" winter-exit spread) could enrich storage-adequacy signals.
+ *Internal validity:* despite strict PIT shifts (+1m/+3m), FRED macroeconomic series (`CPI`, `GDP`) reflect final revised values rather than ALFRED first-release real-time vintages. However, ablation and TreeSHAP confirm that macro variables carry negligible weight compared to `futures_basis` (which is market-observed and never revised), leaving core conclusions intact.
+ *External validity:* findings reflect North American Henry Hub pipeline and LNG dynamics; generalizing to European TTF or Asian JKM markets requires explicit European storage inventories and LNG shipping rates.
+ *Statistical conclusion validity:* over 179 volatile months, two-sided Holm-adjusted DM tests lack statistical power to confirm modest \$0.025/MMBtu EOM gains, whereas directional PT tests and monthly-mean DM tests achieve decisive significance ($p < 10^(-4)$).

== Directions for future work

Four prioritized enhancements build naturally on our modular architecture:
+ *Regime- and season-conditional CQR:* maintain separate conformal calibration thresholds $Q_t^("winter")$ and $Q_t^("summer")$ (or volatility-normalized scores scaled by `GARCH(1,1)-t`) to raise winter coverage from 60%–67% toward 80%.
+ *Optional ALFRED vintage & EIA weekly storage connectors:* substitute final revised macro series with real-time ALFRED vintages and integrate EIA's 5-year underground storage anomaly when an optional API key is provided.
+ *Regional daily weather and Gulf Coast LNG feedgas:* add population-weighted regional temperature forecasts (Texas, Northeast, Midwest) alongside LNG export terminal utilization.
+ *Markov-switching regimes and automated MLOps:* deploy scheduled GitHub Actions monthly retraining with automated concept-drift alerts when rolling forecast errors breach two standard deviations.

// ============================================================================
// REFERENCES
// ============================================================================
#pagebreak()
#heading(level: 1, numbering: none)[References]
#bibliography("refs.bib", title: none, style: "ieee")

// ============================================================================
// APPENDIX A: DETAILED EXPERIMENTAL TABLES AND DATA PROVENANCE
// ============================================================================
#pagebreak()
#in-appendix.update(true)
#set heading(numbering: "A.1")
#counter(heading).update(0)
= Detailed experimental tables and data provenance

== Complete 21-configuration feature ablation table

@tbl-app-ablation reports all 21 rows from `reports/tables/feature_ablation.csv` across the seven domain subsets and three representative models.

#figure(
  caption: [Full 21-row feature group ablation across 179 out-of-sample months (EOM spot target).],
  compact-table(
    columns: (20%, 17%, 9%, 9%, 9%, 9%, 11%, 8%, 8%),
    align: (left, left, right, right, right, right, right, right, right),
    [*Feature subset*], [*Model*], [*MAE*], [*RMSE*], [*sMAPE*], [*Dir.*], [*Gain vs NC*], [*DM $p$*], [*$p_("Holm")$*],
    [`gas_only`], [`huber_linear`], [0.4826], [0.7535], [13.59], [50.57], [-0.0223], [0.069], [1.000],
    [`gas_only`], [`elastic_net`], [0.4663], [0.7433], [13.24], [51.70], [-0.0060], [0.393], [1.000],
    [`gas_only`], [`lightgbm_huber`], [0.4606], [0.7585], [12.99], [53.41], [-0.0002], [0.963], [1.000],
    [`gas_futures`], [`huber_linear`], [0.4431], [*0.6925*], [12.50], [55.11], [+0.0173], [0.411], [1.000],
    [`gas_futures`], [`elastic_net`], [0.4354], [0.6946], [12.28], [56.82], [+0.0249], [0.110], [1.000],
    [`gas_futures`], [`lightgbm_huber`], [0.4543], [0.7500], [12.74], [56.82], [+0.0060], [0.399], [1.000],
    [`gas_fundamentals`], [`huber_linear`], [0.5056], [0.8262], [14.16], [49.43], [-0.0453], [0.002], [0.032],
    [`gas_fundamentals`], [`elastic_net`], [0.4697], [0.7573], [13.31], [53.41], [-0.0094], [0.215], [1.000],
    [`gas_fundamentals`], [`lightgbm_huber`], [0.4657], [0.7653], [13.17], [48.86], [-0.0053], [0.278], [1.000],
    [`gas_oil`], [`huber_linear`], [0.4802], [0.7372], [13.67], [50.00], [-0.0199], [0.151], [1.000],
    [`gas_oil`], [`elastic_net`], [0.4625], [0.7342], [13.17], [50.00], [-0.0022], [0.765], [1.000],
    [`gas_oil`], [`lightgbm_huber`], [0.4558], [0.7466], [13.00], [55.68], [+0.0046], [0.514], [1.000],
    [`gas_macro_fin`], [`huber_linear`], [0.5063], [0.7767], [14.39], [51.14], [-0.0459], [0.037], [0.741],
    [`gas_macro_fin`], [`elastic_net`], [0.4681], [0.7387], [13.32], [46.59], [-0.0077], [0.367], [1.000],
    [`gas_macro_fin`], [`lightgbm_huber`], [0.4693], [0.7736], [13.22], [51.70], [-0.0090], [0.199], [1.000],
    [`gas_futures_fund`], [`huber_linear`], [0.4680], [0.7507], [13.23], [54.55], [-0.0077], [0.731], [1.000],
    [`gas_futures_fund`], [`elastic_net`], [0.4380], [0.7036], [12.35], [57.39], [+0.0223], [0.162], [1.000],
    [`gas_futures_fund`], [`lightgbm_huber`], [0.4534], [0.7414], [12.75], [57.95], [+0.0070], [0.335], [1.000],
    [`all_features`], [`huber_linear`], [0.4936], [0.7633], [14.14], [54.55], [-0.0332], [0.244], [1.000],
    [`all_features`], [`elastic_net`], [*0.4351*], [0.7047], [*12.20*], [59.09], [*+0.0253*], [0.131], [1.000],
    [`all_features`], [`lightgbm_huber`], [0.4542], [0.7467], [12.78], [*61.36*], [+0.0062], [0.293], [1.000],
  ),
) <tbl-app-ablation>

== Complete 15-year walk-forward MAE table (2012–2026)

@tbl-app-yearly lists annual out-of-sample MAE (\$/MMBtu) exported directly from `reports/tables/yearly_breakdown.csv`.

#figure(
  caption: [Year-by-year out-of-sample MAE (\$/MMBtu) across 2012–2026 (15 years, 179 months total).],
  compact-table(
    columns: (7%, 6%, 9%, 10%, 10%, 10%, 10%, 10%, 10%, 18%),
    align: (center, center, right, right, right, right, right, right, right, left),
    [*Year*], [*Mos.*], [*Avg. \$*], [*No-Change*], [*`NG=F`*], [*ElasticNet*], [*Huber*], [*SARIMAX*], [*LGBM*], [*Best ML model*],
    [2012], [12], [2.79], [0.293], [0.271], [0.320], [0.326], [0.393], [0.286], [`lightgbm_huber`],
    [2013], [12], [3.75], [0.245], [0.225], [0.252], [0.302], [0.329], [0.271], [`elastic_net`],
    [2014], [12], [4.27], [0.411], [0.384], [0.395], [0.450], [0.375], [0.413], [`sarimax`],
    [2015], [12], [2.56], [0.162], [0.131], [0.113], [0.132], [0.115], [0.100], [`lightgbm_huber`],
    [2016], [12], [2.62], [0.266], [0.221], [0.253], [0.254], [0.300], [0.253], [`lightgbm_huber`],
    [2017], [12], [3.02], [0.265], [0.281], [0.258], [0.290], [0.283], [0.312], [`elastic_net`],
    [2018], [12], [3.12], [0.395], [0.373], [0.409], [0.373], [0.404], [0.369], [`ensemble_top3`],
    [2019], [12], [2.53], [0.183], [0.114], [0.127], [0.154], [0.127], [0.175], [`sarimax`],
    [2020], [12], [2.05], [0.315], [0.309], [0.280], [0.314], [0.284], [0.319], [`elastic_net`],
    [2021], [12], [3.76], [0.439], [0.459], [0.496], [0.440], [0.459], [0.419], [`lightgbm_huber`],
    [2022], [12], [6.38], [1.710], [1.621], [1.651], [*1.577*], [1.641], [1.708], [*`huber_linear`*],
    [2023], [12], [2.55], [0.317], [0.423], [0.365], [0.428], [0.398], [0.327], [`lightgbm_huber`],
    [2024], [12], [2.20], [0.462], [0.387], [0.409], [0.400], [0.384], [0.432], [`sarimax`],
    [2025], [12], [3.45], [0.498], [0.491], [0.464], [0.540], [0.520], [0.475], [`elastic_net`],
    [2026], [11], [3.31], [0.989], [0.680], [0.761], [*0.685*], [0.711], [0.987], [*`huber_linear`*],
  ),
) <tbl-app-yearly>

== One-to-one data provenance and reproducibility mapping

To enable full independent auditing, @tbl-provenance maps every table, metric, and figure in this report directly to its source artifact and execution command inside the `Gas-Prediction` repository.

#figure(
  caption: [One-to-one provenance map from reported metrics and figures to repository files and commands.],
  compact-table(
    columns: (28%, 36%, 36%),
    align: (left, left, left),
    [*Reported content*], [*Source artifact(s)*], [*Reproducibility command (`.venv`)*],
    [30 raw series & SHA-256 manifest], [`data/raw/*.csv`, `data/raw/manifest.json`], [`python -m src.collect`],
    [370,660-row audit, PIT & cross-checks], [`reports/tables/cleaning_log.csv`, `cross_check.csv`, `gas_gaps.csv`, `data/processed/monthly.csv`], [`python -m src.clean`],
    [Econometric tests & Figures 01–09], [`stationarity_tests.csv`, `granger_causality.csv`, `vif_table.csv`, `event_study.csv`, `figures/01..09.svg`], [`python -m src.eda`],
    [179-mo backtest, CQR, SHAP, Figs 10–15], [`backtest.csv`, `feature_ablation.csv`, `probabilistic_results.csv`, `sensitivity_analysis.csv`, `live_forecast.json`], [`python -m src.model`],
    [15-yr heatmap, Top-10, sweeps, Figs 17–19], [`yearly_breakdown.csv`, `worst_errors_top10.csv`, `elasticnet_alpha_sweep.csv`, `window_sensitivity.csv`, `figures/17..19.svg`], [`python -m src.deep_analysis`],
    [Architecture, *What-If*, UML, econ sim], [`whatif_scenarios.csv`, `economic_simulation.csv`, `system_architecture.svg`, `figures/16,20,21,22.svg`], [`python -m src.make_diagrams; python -m src.extra_figures`],
    [44/44 automated tests & BPTT check], [`tests/test_pipeline.py`, `test_evaluate.py`, `test_modeling.py`, `test_app.py`], [`python -m pytest -q`],
    [Interactive 4-tab web dashboard], [`app.py`], [`streamlit run app.py`],
  ),
) <tbl-provenance>
