#import "@preview/ilm:3.1.0": *
#import "cover.typ": cover

#set text(lang: "en")

#let title = [NATURAL GAS MARKET ANALYTICS AND PRICE FORECASTING]
#let date = datetime(year: 2026, month: 12, day: 22)
#let members = (
  (name: "Lê Ngọc Mai", id: "20236043"),
  (name: "Lê Hoàng Phương Linh", id: "20236037"),
  (name: "Lê Hoàng Ánh Nguyệt", id: "20236050"),
  (name: "Hoàng Khánh Trình", id: "20236056"),
)

#show: ilm.with(
  title: title,
  authors: members.map(m => m.name),
  date: date,
)

// Our own cover instead of ilm's #cover-page()
#page(header: none, footer: none, cover(
  university: [HANOI UNIVERSITY OF SCIENCE AND TECHNOLOGY],
  school: [SCHOOL OF INFORMATION AND COMMUNICATION TECHNOLOGY],
  logo: image("logo.png", width: 2.4cm),
  report-type: [FINAL PROJECT REPORT],
  course: [Introduction To Data Science (IT4930)],
  title: title,
  instructor: [PhD. Đàm Quang Tuấn],
  group: 12,
  members: members,
  city: [Hanoi],
  date: date,
))

#outline()

= Introduction
Natural gas prices can jump sharply, which affects energy bills, inflation and investment. We study the Henry Hub spot price, the US benchmark. We ask what moves it, and whether we can forecast next month better than assuming no change.

== Objectives
- Collect gas, oil, economic and stock data.
- Clean it and record what was removed.
- Explore patterns and links between series.
- Test forecasts against a "no change" baseline.
- Show the results in a dashboard.

== Work Division
#figure(
  caption: [Work division],
  table(
    columns: (auto, 1fr),
    align: left,
    table.header[*Member*][*Work*],
    [Lê Ngọc Mai], [Data cleaning, source checks, monthly table, report],
    [Lê Hoàng Phương Linh], [Data exploration and slides],
    [Lê Hoàng Ánh Nguyệt], [Data collection and report],
    [Hoàng Khánh Trình], [Features, models and backtest],
  ),
)

= System Architecture
// insert diagram here
#figure(
  align(center)[
    #image("data_system.svg", width: 80%)
  ] 
)
- Layered storage: data/raw/ is an immutable snapshot; data/processed/ holds cleaned daily and monthly tables; reports/ holds generated figures and tables.
- Shared feature layer: src/features.py is used by both EDA and modeling so both use the same transformations.
- Rule-based cleaning: every raw row gets a status, making cleaning auditable rather than silently deleting data.
- Point-in-time monthly data: CPI/unemployment are shifted one month and GDP three months to respect publication delays.
- Evaluation: modeling uses a walk-forward backtest against a no-change baseline, with bootstrap confidence intervals.
The pipeline is a one-way chain of scripts. Each stage reads only what the previous one saved, so any stage can be rerun alone:

$ "collect" arrow.r "clean" arrow.r {"explore", "model"} $

= Data Ingestion
== Raw Input Data
We use two sources. Each series keeps its own frequency.

#figure(
  caption: [FRED series],
  table(
    columns: (auto, 1fr, auto),
    align: left,
    table.header[*Group*][*Series (FRED code)*][*Frequency*],
    [Energy], [Henry Hub gas (`DHHNGSP`), WTI oil (`DCOILWTICO`), Brent oil (`DCOILBRENTEU`)], [Daily],
    [Energy], [US gasoline price (`GASREGW`)], [Weekly],
    [Rates], [Fed funds (`DFF`), prime rate (`DPRIME`), 1 and 10-year Treasury yields (`DGS1`, `DGS10`)], [Daily],
    [Inflation], [Expected inflation over 5 and 10 years (`T5YIE`, `T10YIE`)], [Daily],
    [Economy], [Consumer prices (`CPIAUCSL`), unemployment (`UNRATE`)], [Monthly],
    [Economy], [GDP, not adjusted for inflation (`GDP`)], [Quarterly],
  ),
)

#figure(
  caption: [Yahoo Finance series, all daily],
  table(
    columns: (auto, 1fr),
    align: left,
    table.header[*Group*][*Series (ticker)*],
    [US stocks], [Dow Jones (`^DJI`), Nasdaq (`^IXIC`), S&P 500 (`^GSPC`)],
    [Other stocks], [FTSE 100 (`^FTSE`), DAX (`^GDAXI`), Nikkei 225 (`^N225`)],
    [Futures], [WTI oil (`CL=F`), natural gas (`NG=F`)],
  ),
)

== Collection
`src/collect.py` downloads 13 FRED series and 8 Yahoo Finance tickers into `data/raw/`. Values are saved as downloaded, and the download time is recorded. All cleaning happens later. EIA data is an optional cross-check that we did not use.

FRED series are requested one at a time as CSV and read as text, so the raw files keep exactly what the source sent. The eight Yahoo tickers are downloaded together and reshaped into the same five columns: `source`, `series_id`, `series`, `date` and `value`. A ticker that returns nothing stops the run instead of leaving a silent hole. The optional EIA client pages through results 5,000 rows at a time and never prints the request URL, which contains the API key.

= Data Cleaning and Processing
#figure(
  caption: [data pipeline example with 5 rows],
  image("pipeline_example.png")
)
There are 6 stages from collecting raw data to labelling the rows and all the way to vectorizing the data and finally making the next-month prediction.
  
== Data Quality Audit
Each row gets one label. If several rules match, the one lower in the table wins.

#figure(
  caption: [Row labels],
  table(
    columns: 2,
    align: left,
    table.header[*Rule*][*Label*],
    [No problem found], [`kept`],
    [Zero or negative where that is impossible], [`impossible_price`],
    [Date already seen], [`duplicate`],
    [Value is not a number], [`not_a_number`],
    [Value is empty or "."], [`empty_holiday_or_missing`],
    [Date is before the first or after the last value], [`outside_series_range`],
    [Date cannot be read], [`bad_date`],
  ),
)

The labels are applied one series at a time. Every row starts as `kept`, then each rule overwrites the label in turn, so later rules take priority. The valid date range is found first, which separates calendar padding from real gaps. An audit table then records each series' row count, first and last date, typical and longest gap in days, minimum and maximum.

== Cleaning Rules and Excluded Rows
Raw files are never edited. Only rows marked `kept` move on. Negative WTI prices (April 2020) are real, so we keep them.

== Extreme Moves and Source Cross-Checks
Unusually large daily price moves are flagged. Flagged moves are kept, not removed.

Where two sources give a similar price, we compare them on shared days.

Let $r_t = P_t / P_(t-1) - 1$ be the daily change and $m_(t-1)$ the median of $|r|$ over the previous 250 observations (at least 60). A move is flagged when both conditions hold:

$ |r_t| > 0.08 quad "and" quad |r_t| / m_(t-1) > 10 $

The median is lagged one day, so a spike cannot raise its own threshold, and it is less affected by earlier spikes than a standard deviation would be.

For each cross-check pair we compute the relative gap $d_t = 100 |a_t - b_t| \/ |b_t|$ on shared days, then report its median, its 99th percentile, the number of days above 10% and the Pearson correlation.

== Daily and Monthly Aggregation
The daily table has one column per series. The monthly table takes the last value of each month, and adds the average gas price and the volatility of daily gas changes. The unfinished month is dropped.

== Publication Lags and Point-in-Time Alignment
Economic data comes out late. We shift CPI and unemployment by one month and GDP by three, so a forecast only uses numbers that were already published. Short gaps are filled with the last value.

== Feature Engineering and Feature Groups valuation
Prices become percent changes, and rates become differences. The 22 features form four groups: gas (8), oil (4), economy (6) and stocks (4). We test gas alone, gas plus each other group, and everything together, to see what each group adds.

#figure(
  caption: [The 22 model features],
  table(
    columns: (auto, 1fr),
    align: left,
    table.header[*Group*][*Features at month end $t$*],
    [Gas (8)], [1, 3 and 12-month changes; price against its 12-month average; price against the month's average; daily volatility within the month; sine and cosine of the month],
    [Oil (4)], [1 and 3-month changes for WTI and Brent],
    [Economy (6)], [Monthly differences of the Fed funds rate, 10-year yield, 10-year expected inflation and unemployment; yearly growth of CPI and GDP],
    [Stocks (4)], [1-month changes of the S&P 500, Nasdaq, DAX and Nikkei 225],
  ),
)

The month is encoded as a point on a circle, so December and January sit next to each other:

$ s_t = sin((2 pi m_t) / 12), quad c_t = cos((2 pi m_t) / 12) $

Volatility is the standard deviation of daily gas changes within month $t$. Publication delays are applied before any change is computed. Short gaps are filled for at most one month for CPI and unemployment, and two for GDP. Rows with any missing feature are dropped, leaving 270 usable months from February 2003 to October 2026.

= Results
== Data Cleaning and Quality Results
The only rows removed were empty values and rows outside a series' date range. We found no duplicates, bad dates or impossible prices. For gas, 5,751 daily prices were kept and 2,059 empty rows removed (January 1997 to December 2026).

#figure(
  caption: [Cross-source checks],
  table(
    columns: 5,
    table.header[*Pair*][*Shared days*][*Median gap*][*Days over 10% apart*][*Correlation*],
    [Gas spot vs futures], [5,364], [2.6%], [587], [0.945],
    [WTI spot vs futures], [6,230], [0.1%], [10], [0.9995],
  ),
)

Oil prices agree closely. Gas spot and futures differ much more often.

== Exploratory Data Analysis
=== Price History, Distribution, and Seasonality
#figure(caption: [Daily gas and oil prices], image("figures/02_prices.png", width: 90%))

Gas ranged from \$1.21 to \$30.72, with short, sharp spikes. Most daily changes are small, but a few are huge (from -75% to +319%).

#figure(caption: [Monthly gas change by calendar month], image("figures/05_seasonality.png", width: 90%))

These figures show box plots corresponding to each month in a year. Each box plot consists of a central box, the two whiskers on either end, and some outliers. The central box indicates the range from the upper quartile to the lower quartile, containing half of the data points. The orange horizontal line in the box indicates the median value. The two whiskers on either end indicate the smallest and largest values within 1.5 of the inter-quartile range (upper quartile - lower quartile). And values outside of that range are indicated explicitly with the hollow dots. 

As can be seen in the box plots, monthly changes swing most from October to February. April is the calmest. The swings within each month are much larger than the differences between months.

=== Volatility, Correlations, and Lags
#figure(caption: [Correlation between monthly changes], image("figures/07_correlations.png", width: 75%))

In the same month, gas has almost no link to oil, stocks or the economy (all within 0.1 of zero). Looking back up to six months, the links stay weak. The largest is 0.22, for the unemployment change five months earlier, which may be chance.

=== Largest Price Movements
We flagged 219 extreme daily moves across all price series, 62 of them in gas. The highest gas price was \$30.72 on 23 January 2026. The largest monthly rises were 86% (November 2024), 83% (October 2020) and 79% (January 2026).
== Models
We predict the percent change from one month-end price to the next, then turn it into a price:
$ hat(P)_(t+1) = P_t (1 + hat(r)_(t+1)) $

- *No change:* next month's price equals today's. This is the bar to beat.
- *Linear (ElasticNet):* a simple weighted sum that shrinks weak inputs.
- *Random forest:* the average of 100 shallow decision trees.
- *Gradient boosting:* 60 small trees, each fixing the errors of the ones before.

The linear model standardizes its inputs on each training window, then solves

$ min_(w, b) 1 / (2n) sum_(i=1)^n (y_i - b - w^top x_i)^2 + alpha rho norm(w)_1 + (alpha (1 - rho)) / 2 norm(w)_2^2 $

with $alpha = 0.02$ and $rho = 0.5$. The first penalty can set weak inputs exactly to zero, and the second keeps correlated inputs such as WTI and Brent stable.

#figure(
  caption: [Model settings, fixed for all input groups],
  table(
    columns: (auto, 1fr),
    align: left,
    table.header[*Model*][*Settings*],
    [ElasticNet], [$alpha = 0.02$, L1 ratio 0.5, standardized inputs],
    [Random forest], [100 trees, maximum depth 4, seed 42],
    [Gradient boosting], [60 trees, maximum depth 3, learning rate 0.05, seed 42],
  ),
)

== Backtest
For each month, a model trains only on earlier months and predicts the next one. We test 179 months, starting in January 2012. We report:
- *RMSE and MAE:* the size of the price error. Lower is better. RMSE punishes big misses more.
- *Direction:* how often up or down was right.
- *Gain:* how much lower the MAE is than "no change", with a 95% range from resampling 6-month blocks.

The procedure for each model and input group is:

+ Take the next test month $t$.
+ Fit the model, including any scaling, on the months before $t$ only. Their outcomes are all known by then.
+ Predict $hat(r)_(t+1)$ and convert it to a price.
+ Store the error and move forward one month.

The first fit uses 91 months, and the window grows by one each step. Five input groups and three models give $5 times 3 times 179 = 2685$ separate fits.

With $e_t = hat(P)_t - P_t$ over $T$ test months, the errors and gain are

$ "RMSE" = sqrt(1 / T sum_t e_t^2), quad "MAE" = 1 / T sum_t |e_t|, quad g_t = |e_t^"base"| - |e_t^"model"| $

Monthly errors are related to their neighbours, so single months are not resampled. Each of 5,000 bootstrap samples draws 29 blocks of 6 consecutive months, with replacement, and averages $g_t$. The 2.5th and 97.5th percentiles of those averages form the 95% range.

== Models Comparison
#figure(
  text(size: 8pt)[
    #table(
      columns: (1.25fr, 1.1fr, 0.7fr, 0.7fr, 0.8fr, 0.7fr, 1.4fr),
      align: (left, left, right, right, right, right, center),
      stroke: 0.5pt + luma(200),
      table.header[*Inputs*][*Model*][*RMSE*][*MAE*][*Direction*][*Gain*][*95% range*],
      [-], [no change], [0.759], [0.460], [-], [0.000], [(0.000, 0.000)],
      [gas only], [linear], [0.740], [0.465], [0.520], [-0.005], [(-0.019, 0.010)],
      [gas only], [RF], [0.759], [0.475], [0.503], [-0.014], [(-0.048, 0.015)],
      [gas only], [GBR], [0.741], [0.476], [0.469], [-0.016], [(-0.047, 0.025)],
      [gas + oil], [linear], [0.727], [*0.460*], [*0.553*], [*0.001*], [(-0.015, 0.016)],
      [gas + oil], [RF], [0.730], [0.466], [0.547], [-0.005], [(-0.033, 0.022)],
      [gas + oil], [GBR], [*0.721*], [0.475], [0.486], [-0.014], [(-0.042, 0.019)],
      [gas + econ], [linear], [0.743], [0.467], [0.531], [-0.007], [(-0.023, 0.009)],
      [gas + econ], [RF], [0.752], [0.469], [0.520], [-0.009], [(-0.030, 0.013)],
      [gas + econ], [GBR], [0.762], [0.484], [0.469], [-0.023], [(-0.054, 0.011)],
      [gas + stocks], [linear], [0.742], [0.466], [0.486], [-0.006], [(-0.021, 0.009)],
      [gas + stocks], [RF], [0.762], [0.479], [0.525], [-0.019], [(-0.054, 0.007)],
      [gas + stocks], [GBR], [0.751], [0.489], [0.514], [-0.028], [(-0.063, 0.005)],
      [everything], [linear], [0.733], [0.463], [0.536], [-0.003], [(-0.018, 0.014)],
      [everything], [RF], [0.755], [0.471], [0.525], [-0.011], [(-0.030, 0.009)],
      [everything], [GBR], [0.743], [0.470], [0.486], [-0.010], [(-0.040, 0.026)],
    )
  ],
  caption: [Backtest over 179 months. RF is random forest, GBR is gradient boosting. Best values are bold.],
)

== Main Findings
- Only linear with gas and oil beats "no change" on MAE, and only by 0.001. It also gets direction right most often (55.3%).
- Every 95% range includes zero, so no gain is reliable.
- Gas and oil with gradient boosting has the lowest RMSE (0.721), but its MAE is worse than "no change".
- The linear model has the lowest MAE in every input group.
- Using all inputs is not better than gas and oil, except slightly for gradient boosting MAE (0.470 against 0.475).
- Gradient boosting with stock inputs has the worst MAE (0.489).

== Can Models Beat No Change?
Not in a reliable way. Gas prices are often driven by weather, outages and supply shocks, which our inputs likely do not capture. Also, FRED gives today's revised values, so the economic inputs look a bit better than they would have in real time.

So for now, a more complex model is not worth using over "no change".

= Conclusion
We built a pipeline that collects, cleans and explores the data, then tests monthly forecasts. Gas prices have large spikes and only weak links to the other series. No model clearly beat the no-change baseline.

*Future work:*
- Add data closer to gas supply and demand, such as weather and storage.
- Use first-published economic values instead of revised ones.
- Try an easier target, such as volatility.

#appendix[
  = Repository Structure
  - `src/`: code to collect, clean, explore and model
  - `reports/`: result tables and figures
  - `data/`: raw and cleaned data, created when the code runs

  The code is on #link("https://github.com/macehex/Gas-Prediction")[GitHub].

  == Installation and Usage
  ```
  uv venv .venv
  uv pip install -r requirements.txt
  source .venv/bin/activate
  python -m src.collect
  python -m src.clean
  python -m src.eda
  python -m src.model
  ```
]

#list-of-tables()
// #bibliography("refs.bib")