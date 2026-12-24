"""Clean raw data with row-level auditability, cross-source validation, and point-in-time monthly alignment.

No row is silently deleted: every raw observation receives a deterministic audit status.
"""

import glob
import os

import numpy as np
import pandas as pd

# Prices/indices that can never be zero or negative.
# WTI and WTI futures are excluded because WTI genuinely traded negative (-$36.98) on 2020-04-20.
MUST_BE_POSITIVE = [
    "gas", "gas_monthly_ref", "eu_gas", "gas_dist",
    "brent", "gasoline", "cpi", "gdp", "gas_futures",
    "dow", "nasdaq", "sp500", "ftse", "dax", "nikkei",
    "vix", "vix_yahoo", "usd_index",
]

# Physical degree-day series can equal zero (e.g. CDD = 0 in winter) but never be negative.
MUST_BE_NON_NEGATIVE = ["us_hdd", "us_cdd"]

PRICES = [
    "gas", "wti", "brent", "gas_futures", "wti_futures",
    "sp500", "nasdaq", "dow", "ftse", "dax", "nikkei",
]

# Publication delays (in months) applied when constructing point-in-time monthly tables.
PUBLICATION_LAGS = {
    "cpi": 1,
    "unemployment": 1,
    "eu_gas": 1,
    "gas_dist": 1,
    "us_hdd": 1,
    "us_cdd": 1,
    "us_tavg": 1,
    "gdp": 3,
}

FFILL_LIMITS = {
    "cpi": 1,
    "unemployment": 1,
    "eu_gas": 1,
    "gas_dist": 1,
    "us_hdd": 1,
    "us_cdd": 1,
    "us_tavg": 1,
    "gdp": 2,
}


def load_raw(raw_dir="data/raw"):
    tables = []
    for path in sorted(glob.glob(os.path.join(raw_dir, "*.csv"))):
        table = pd.read_csv(path, dtype=str, keep_default_na=False)
        tables.append(table)
    if not tables:
        raise FileNotFoundError(f"No raw CSV files found in {raw_dir}")
    return pd.concat(tables, ignore_index=True)


def label_one_series(table):
    """Parse one (source, series) table and assign each row an explicit audit status."""
    table = table.copy()

    text = table["value"].astype(str).str.strip()
    table["date"] = pd.to_datetime(table["date"], errors="coerce")
    table["value"] = pd.to_numeric(text, errors="coerce")

    good = table.dropna(subset=["date", "value"])
    first_date = good["date"].min() if len(good) else pd.NaT
    last_date = good["date"].max() if len(good) else pd.NaT

    name = table["series"].iloc[0]

    # Later rules overwrite earlier ones so the highest-priority rejection reason wins.
    table["status"] = "kept"

    if name in MUST_BE_POSITIVE:
        table.loc[table["value"] <= 0, "status"] = "impossible_price"

    if name in MUST_BE_NON_NEGATIVE:
        table.loc[table["value"] < 0, "status"] = "impossible_negative"

    table.loc[table["date"].duplicated(), "status"] = "duplicate"

    not_number = table["value"].isna() | np.isinf(table["value"])
    table.loc[not_number, "status"] = "not_a_number"

    empty = (text == "") | (text == ".") | (text.str.lower() == "nan")
    table.loc[empty, "status"] = "empty_holiday_or_missing"

    if pd.notna(first_date) and pd.notna(last_date):
        outside = (table["date"] < first_date) | (table["date"] > last_date)
        table.loc[outside, "status"] = "outside_series_range"

    table.loc[table["date"].isna(), "status"] = "bad_date"

    return table


def label_rows(raw):
    """Apply label_one_series to each (source, series) group."""
    tables = []
    for _, table in raw.groupby(["source", "series"], sort=True):
        tables.append(label_one_series(table))
    return pd.concat(tables, ignore_index=True)


def make_audit(kept):
    rows = []
    for (source, series), table in kept.groupby(["source", "series"], sort=True):
        table = table.sort_values("date")
        gaps = table["date"].diff().dt.days
        rows.append({
            "source": source,
            "series": series,
            "rows": int(len(table)),
            "first": table["date"].iloc[0].date(),
            "last": table["date"].iloc[-1].date(),
            "typical_gap_days": float(gaps.median()) if len(gaps) > 1 else np.nan,
            "longest_gap_days": float(gaps.max()) if len(gaps) > 1 else np.nan,
            "min": float(table["value"].min()),
            "max": float(table["value"].max()),
        })
    return pd.DataFrame(rows)


def investigate_gas_gaps(daily, min_gap_days=7):
    """Record every multi-day gap in Henry Hub daily spot gas for transparent auditing."""
    if "gas" not in daily.columns:
        return pd.DataFrame(columns=["gap_start", "gap_end", "gap_days", "price_before", "price_after"])
    gas = daily["gas"].dropna().sort_index()
    diffs = gas.index.to_series().diff().dt.days
    big = diffs[diffs >= min_gap_days]
    rows = []
    for end_date, gap_days in big.items():
        pos = gas.index.get_loc(end_date)
        start_date = gas.index[pos - 1]
        rows.append({
            "gap_start": start_date.date(),
            "gap_end": end_date.date(),
            "gap_days": int(gap_days),
            "price_before": float(gas.iloc[pos - 1]),
            "price_after": float(gas.iloc[pos]),
        })
    return pd.DataFrame(rows)


def find_extreme_moves(daily):
    """Flag extreme daily moves (>10x trailing 250-day median abs move and >8% absolute change).
    Flagged for investigation only; real shocks are never deleted.
    """
    tables = []
    for name in PRICES:
        if name not in daily.columns:
            continue
        price = daily[name].dropna()
        previous = price.shift(1)
        change = price.pct_change()

        normal_move = change.abs().rolling(250, min_periods=60).median().shift(1)
        score = change.abs() / normal_move.replace(0, np.nan)
        big = (score > 10) & (change.abs() > 0.08)

        table = pd.DataFrame({
            "series": name,
            "date": price.index[big],
            "price": price[big].values,
            "previous": previous[big].values,
            "change_pct": change[big].values * 100,
        })
        tables.append(table)

    if not tables:
        return pd.DataFrame(columns=["series", "date", "price", "previous", "change_pct"])
    result = pd.concat(tables, ignore_index=True)
    return result.sort_values(["date", "series"]).reset_index(drop=True)


def get_series(kept, source, name):
    table = kept[(kept["source"] == source) & (kept["series"] == name)]
    if table.empty:
        return pd.Series(dtype=float)
    return table.set_index("date")["value"].sort_index()


def cross_check(kept):
    """Compare overlapping series across independent sources and aggregation frequencies."""
    pairs = [
        ("fred", "gas", "yahoo", "gas_futures", "daily"),
        ("fred", "wti", "yahoo", "wti_futures", "daily"),
        ("fred", "vix", "yahoo", "vix_yahoo", "daily"),
        ("fred", "gas", "eia", "gas", "daily"),
        ("fred", "wti", "eia", "wti", "daily"),
        ("fred", "brent", "eia", "brent", "daily"),
    ]
    rows = []

    for source_a, name_a, source_b, name_b, freq in pairs:
        a = get_series(kept, source_a, name_a)
        b = get_series(kept, source_b, name_b)
        if len(a) == 0 or len(b) == 0:
            continue

        both = pd.DataFrame({"a": a, "b": b}).dropna()
        if both.empty:
            continue

        difference = (both["a"] - both["b"]).abs()
        difference_pct = difference / both["b"].abs().replace(0, np.nan) * 100

        rows.append({
            "a": f"{source_a} {name_a}",
            "b": f"{source_b} {name_b}",
            "freq": freq,
            "shared_obs": int(len(both)),
            "median_diff_pct": float(difference_pct.median()),
            "p99_diff_pct": float(difference_pct.quantile(0.99)),
            "obs_over_10pct": int((difference_pct > 10).sum()),
            "correlation": float(both["a"].corr(both["b"])),
        })

    # Monthly cross-check: daily FRED gas resampled to monthly mean vs FRED MHHNGSP reference
    daily_gas = get_series(kept, "fred", "gas")
    monthly_ref = get_series(kept, "fred", "gas_monthly_ref")
    if len(daily_gas) > 0 and len(monthly_ref) > 0:
        calc_mean = daily_gas.resample("ME").mean()
        ref_me = monthly_ref.resample("ME").last()
        both = pd.DataFrame({"a": calc_mean, "b": ref_me}).dropna()
        if len(both) > 0:
            diff_pct = (both["a"] - both["b"]).abs() / both["b"].abs() * 100
            rows.append({
                "a": "fred gas (daily->monthly mean)",
                "b": "fred gas_monthly_ref (MHHNGSP)",
                "freq": "monthly",
                "shared_obs": int(len(both)),
                "median_diff_pct": float(diff_pct.median()),
                "p99_diff_pct": float(diff_pct.quantile(0.99)),
                "obs_over_10pct": int((diff_pct > 10).sum()),
                "correlation": float(both["a"].corr(both["b"])),
            })

    return pd.DataFrame(rows)


def make_monthly(daily, download_date, apply_publication_lags=True):
    """Build one row per finished calendar month with strict point-in-time alignment."""
    monthly = daily.resample("ME").last()

    # Intra-month Henry Hub statistics (known by month-end t)
    if "gas" in daily.columns:
        gas_daily = daily["gas"].dropna()
        monthly["gas_month_mean"] = gas_daily.resample("ME").mean()
        monthly["gas_month_median"] = gas_daily.resample("ME").median()
        monthly["gas_month_max"] = gas_daily.resample("ME").max()
        monthly["gas_month_min"] = gas_daily.resample("ME").min()
        monthly["gas_obs_days"] = gas_daily.resample("ME").count()

        # Daily log-returns inside each month (robust against +300%/-75% asymmetry)
        gas_logret = np.log(gas_daily / gas_daily.shift(1))
        monthly["gas_volatility"] = gas_logret.resample("ME").std()
        monthly["gas_max_daily_shock"] = gas_logret.abs().resample("ME").max()

        # Transparent single-month gap handling: if FRED daily spot has 0 observations in a month
        # (e.g. a multi-week series outage), check if MHHNGSP or gas_futures exists and flag it.
        monthly["gas_imputed_flag"] = 0
        missing_gas_months = monthly["gas"].isna() & (monthly.index >= gas_daily.index.min())
        if missing_gas_months.any():
            # Record where daily gas was missing; fill strictly from past or contemporaneous futures
            # ONLY for non-target continuity if needed, otherwise keep transparent flag.
            if "gas_futures" in monthly.columns:
                fillable = missing_gas_months & monthly["gas_futures"].notna()
                monthly.loc[fillable, "gas"] = monthly.loc[fillable, "gas_futures"]
                monthly.loc[fillable, "gas_month_mean"] = monthly.loc[fillable, "gas_futures"]
                monthly.loc[fillable, "gas_imputed_flag"] = 1

    # Respect publication delays for macro, international gas, and weather series
    if apply_publication_lags:
        for col, lag in PUBLICATION_LAGS.items():
            if col in monthly.columns:
                monthly[col] = monthly[col].shift(lag)
                limit = FFILL_LIMITS.get(col, 1)
                monthly[col] = monthly[col].ffill(limit=limit)
    else:
        # Leaky baseline for sensitivity analysis ONLY: forward-fill quarterly GDP without lag
        for col, limit in FFILL_LIMITS.items():
            if col in monthly.columns:
                monthly[col] = monthly[col].ffill(limit=limit)

    # Drop the current unfinished calendar month
    finished = monthly.index < download_date
    return monthly[finished]


def main():
    os.makedirs("data/processed", exist_ok=True)
    os.makedirs("reports/tables", exist_ok=True)

    rows = label_rows(load_raw())

    log = rows.groupby(["source", "series", "status"]).size().unstack(fill_value=0)
    log.to_csv("reports/tables/cleaning_log.csv")

    kept = rows[rows["status"] == "kept"]

    make_audit(kept).to_csv("reports/tables/audit.csv", index=False)
    cross_check(kept).to_csv("reports/tables/cross_check.csv", index=False)

    # Exclude redundant cross-check-only series from the primary daily modeling table
    exclude_pairs = {("eia", "gas"), ("eia", "wti"), ("eia", "brent"), ("yahoo", "vix_yahoo"), ("fred", "gas_monthly_ref")}
    mask = ~kept.apply(lambda r: (r["source"], r["series"]) in exclude_pairs, axis=1)
    primary = kept[mask]
    daily = primary.pivot(index="date", columns="series", values="value").sort_index()

    investigate_gas_gaps(daily).to_csv("reports/tables/gas_gaps.csv", index=False)
    find_extreme_moves(daily).to_csv("reports/tables/extreme_moves.csv", index=False)

    with open("data/raw/downloaded_at.txt", encoding="utf-8") as file:
        download_date = pd.Timestamp(file.read().strip()[:10])

    daily.to_csv("data/processed/daily.csv")
    monthly = make_monthly(daily, download_date, apply_publication_lags=True)
    monthly.to_csv("data/processed/monthly.csv")

    # Save unshifted monthly table exclusively for the Look-Ahead Leakage sensitivity experiment
    monthly_leaky = make_monthly(daily, download_date, apply_publication_lags=False)
    monthly_leaky.to_csv("data/processed/monthly_leaky.csv")

    print("Status summary:")
    print(rows["status"].value_counts())
    print(f"Daily shape: {daily.shape}, Monthly shape: {monthly.shape}")
    if "gas_imputed_flag" in monthly.columns:
        print(f"Imputed missing-month gas rows: {int(monthly['gas_imputed_flag'].sum())}")


if __name__ == "__main__":
    main()
