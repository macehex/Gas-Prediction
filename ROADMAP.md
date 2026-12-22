# Roadmap

## 1. Collect
- [x] Download FRED and Yahoo Finance series into `data/raw/`
- [ ] Optional: EIA download

## 2. Clean
- [x] Audit each series: date range, gaps, duplicates, types
- [x] Handle holidays, empty values and late-starting series
- [x] Investigate extreme moves, keep real ones
- [x] Cross-check sources
- [x] Build a monthly table using only values published at the time

## 3. Explore
- [x] Price history, distributions, seasonality, volatility
- [x] Correlations and lags
- [x] Largest price spikes

## 4. Model
- [ ] "No change" baseline
- [ ] Linear, random forest, gradient boosting
- [ ] Walk-forward backtest

## Later
- [ ] Report
- [ ] Dashboard
