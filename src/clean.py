"""Clean the raw data and make a daily table and a monthly table.

No row is silently deleted. Every row gets a status and the counts are saved.
"""

import glob
import os

import numpy as np
import pandas as pd

# these can never be zero or negative
# (WTI is not in the list because it really was negative in April 2020)
MUST_BE_POSITIVE = [
    "gas", "brent", "gasoline", "cpi", "gdp", "gas_futures",
    "dow", "nasdaq", "sp500", "ftse", "dax", "nikkei",
]

PRICES = [
    "gas", "wti", "brent", "gas_futures", "wti_futures",
    "sp500", "nasdaq", "dow", "ftse", "dax", "nikkei",
]


def load_raw():
    tables = []

    for path in sorted(glob.glob("data/raw/*.csv")):
        table = pd.read_csv(path, dtype=str, keep_default_na=False)
        tables.append(table)

    return pd.concat(tables, ignore_index=True)


def label_one_series(table):
    """Parse one series and give each row a status: kept or the reason to drop it."""
    table = table.copy()

    text = table["value"].str.strip()
    table["date"] = pd.to_datetime(table["date"], errors="coerce")
    table["value"] = pd.to_numeric(text, errors="coerce")

    # first and last date that actually have a value
    good = table.dropna(subset=["date", "value"])
    first_date = good["date"].min()
    last_date = good["date"].max()

    name = table["series"].iloc[0]

    # the later lines overwrite the earlier ones, so the most important rule is last
    table["status"] = "kept"

    if name in MUST_BE_POSITIVE:
        table.loc[table["value"] <= 0, "status"] = "impossible_price"

    table.loc[table["date"].duplicated(), "status"] = "duplicate"

    not_number = table["value"].isna() | np.isinf(table["value"])
    table.loc[not_number, "status"] = "not_a_number"

    empty = (text == "") | (text == ".")
    table.loc[empty, "status"] = "empty_holiday_or_missing"

    outside = (table["date"] < first_date) | (table["date"] > last_date)
    table.loc[outside, "status"] = "outside_series_range"

    table.loc[table["date"].isna(), "status"] = "bad_date"

    return table


def label_rows(raw):
    """Apply label_one_series to each source/series group and join the results."""
    tables = []

    for key, table in raw.groupby(["source", "series"]):
        tables.append(label_one_series(table))

    return pd.concat(tables)


def make_audit(kept):
    rows = []

    for (source, series), table in kept.groupby(["source", "series"]):
        table = table.sort_values("date")
        gaps = table["date"].diff().dt.days

        row = {}
        row["source"] = source
        row["series"] = series
        row["rows"] = len(table)
        row["first"] = table["date"].iloc[0].date()
        row["last"] = table["date"].iloc[-1].date()
        row["typical_gap_days"] = gaps.median()
        row["longest_gap_days"] = gaps.max()
        row["min"] = table["value"].min()
        row["max"] = table["value"].max()
        rows.append(row)

    return pd.DataFrame(rows)


def find_extreme_moves(daily):
    """Flag very big daily moves. We only flag them, we don't remove them."""
    tables = []

    for name in PRICES:
        price = daily[name].dropna()
        previous = price.shift(1)
        change = price.pct_change()

        # how big a normal move was in the last 250 days
        normal_move = change.abs().rolling(250, min_periods=60).median()
        normal_move = normal_move.shift(1)

        score = change.abs() / normal_move
        big = (score > 10) & (change.abs() > 0.08)

        table = pd.DataFrame()
        table["date"] = price.index[big]
        table["series"] = name
        table["price"] = price[big].values
        table["previous"] = previous[big].values
        table["change_pct"] = change[big].values * 100
        tables.append(table)

    result = pd.concat(tables)
    result = result[["series", "date", "price", "previous", "change_pct"]]
    return result.sort_values(["date", "series"])


def get_series(kept, source, name):
    table = kept[(kept["source"] == source) & (kept["series"] == name)]
    table = table.set_index("date")
    return table["value"].sort_index()


def cross_check(kept):
    """Compare the same price from two different sources."""
    pairs = [
        ("fred", "gas", "yahoo", "gas_futures"),
        ("fred", "wti", "yahoo", "wti_futures"),
        ("fred", "gas", "eia", "gas"),
        ("fred", "wti", "eia", "wti"),
        ("fred", "brent", "eia", "brent"),
    ]
    rows = []

    for source_a, name_a, source_b, name_b in pairs:
        a = get_series(kept, source_a, name_a)
        b = get_series(kept, source_b, name_b)

        # EIA is optional
        if len(a) == 0 or len(b) == 0:
            continue

        both = pd.DataFrame({"a": a, "b": b}).dropna()

        difference = (both["a"] - both["b"]).abs()
        difference_pct = difference / both["b"].abs() * 100

        row = {}
        row["a"] = source_a + " " + name_a
        row["b"] = source_b + " " + name_b
        row["shared_days"] = len(both)
        row["median_diff_pct"] = difference_pct.median()
        row["p99_diff_pct"] = difference_pct.quantile(0.99)
        row["days_over_10pct"] = (difference_pct > 10).sum()
        row["correlation"] = both["a"].corr(both["b"])
        rows.append(row)

    return pd.DataFrame(rows)


def make_monthly(daily, download_date):
    """One row per finished month, with only what was known at the end of that month."""
    monthly = daily.resample("ME").last()

    monthly["gas_month_mean"] = daily["gas"].resample("ME").mean()

    gas_change = daily["gas"].dropna().pct_change()
    monthly["gas_volatility"] = gas_change.resample("ME").std()

    # these are published late, so move them forward
    monthly["cpi"] = monthly["cpi"].shift(1)
    monthly["unemployment"] = monthly["unemployment"].shift(1)
    monthly["gdp"] = monthly["gdp"].shift(3)

    # fill short holes with the last value
    monthly["cpi"] = monthly["cpi"].ffill(limit=1)
    monthly["unemployment"] = monthly["unemployment"].ffill(limit=1)
    monthly["gdp"] = monthly["gdp"].ffill(limit=2)

    # drop the month that isn't finished yet
    finished = monthly.index < download_date
    return monthly[finished]


def main():
    os.makedirs("data/processed", exist_ok=True)
    os.makedirs("reports/tables", exist_ok=True)

    rows = label_rows(load_raw())

    log = rows.groupby(["source", "series", "status"]).size()
    log = log.unstack(fill_value=0)
    log.to_csv("reports/tables/cleaning_log.csv")

    kept = rows[rows["status"] == "kept"]

    make_audit(kept).to_csv("reports/tables/audit.csv", index=False)
    cross_check(kept).to_csv("reports/tables/cross_check.csv", index=False)

    # one column per series. EIA is the same data as FRED so leave it out
    not_eia = kept[kept["source"] != "eia"]
    daily = not_eia.pivot(index="date", columns="series", values="value")
    daily = daily.sort_index()

    find_extreme_moves(daily).to_csv("reports/tables/extreme_moves.csv", index=False)

    with open("data/raw/downloaded_at.txt") as file:
        text = file.read()

    download_date = pd.Timestamp(text[:10])

    daily.to_csv("data/processed/daily.csv")
    make_monthly(daily, download_date).to_csv("data/processed/monthly.csv")

    print(rows["status"].value_counts())


if __name__ == "__main__":
    main()
