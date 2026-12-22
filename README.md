# NATURAL GAS MARKET ANALYTICS AND PRICE FORECASTING
## Gas price data cleaning and exploration

What moves Henry Hub natural gas prices, and can that predict next month better than assuming no change?

## Run

    uv venv .venv
    uv pip install -r requirements.txt
    source .venv/bin/activate
    python -m src.collect   # downloads to data/raw/
    python -m src.clean     # audit, cleaning, cross-checks
    python -m src.eda       # figures and tables in reports/
    python -m src.model     # walk-forward backtest

Data comes from FRED and Yahoo Finance. EIA is optional and only used as a cross-check: set `EIA_API_KEY`.

## Cleaning rules

- Raw downloads are never edited. Row counts per status are in `reports/tables/cleaning_log.csv`.
- Rows outside a series' first and last value are calendar padding, mostly from Yahoo's shared date index.
- Empty values, unparseable values, duplicates and non-positive prices are excluded. Negative WTI (April 2020) is real and kept.
- Large price moves are flagged in `extreme_moves.csv`, not removed.
- CPI and unemployment are delayed one month and GDP three, to match when they were published.

## Limits

- FRED returns today's revised values, not what was first published, so economic features are slightly optimistic.
- The target is the last spot price of each month.

