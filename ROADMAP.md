# Roadmap

## 1. Collect
- [ ] Download FRED and Yahoo Finance series into `data/raw/`
- [ ] Optional: EIA download

## 2. Clean
- [ ] Audit each series: date range, gaps, duplicates, types
- [ ] Handle holidays, empty values and late-starting series
- [ ] Investigate extreme moves, keep real ones
- [ ] Cross-check sources
- [ ] Build a monthly table using only values published at the time

## 3. Explore
- [ ] Price history, distributions, seasonality, volatility
- [ ] Correlations and lags
- [ ] Largest price spikes

## 4. Model
- [ ] "No change" baseline
- [ ] Linear, random forest, gradient boosting
- [ ] Walk-forward backtest

## Later
- [ ] Report
- [ ] Dashboard
