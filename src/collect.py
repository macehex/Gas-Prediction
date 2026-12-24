"""Download raw multi-source data into data/raw/ without modifying it, with SHA-256 manifest."""

import hashlib
import json
import os
import time
from datetime import datetime, timezone
from io import StringIO

import pandas as pd
import requests
import yfinance as yf

FRED_SERIES = {
    "DHHNGSP": "gas",
    "MHHNGSP": "gas_monthly_ref",
    "DCOILWTICO": "wti",
    "DCOILBRENTEU": "brent",
    "GASREGW": "gasoline",
    "PNGASEUUSDM": "eu_gas",
    "IPG2212S": "gas_dist",
    "DFF": "fed_funds",
    "DPRIME": "prime_rate",
    "DGS1": "yield_1y",
    "DGS10": "yield_10y",
    "T5YIE": "breakeven_5y",
    "T10YIE": "breakeven_10y",
    "CPIAUCSL": "cpi",
    "UNRATE": "unemployment",
    "GDP": "gdp",
    "VIXCLS": "vix",
    "DTWEXBGS": "usd_index",
}

YAHOO_TICKERS = {
    "^DJI": "dow",
    "^IXIC": "nasdaq",
    "^GSPC": "sp500",
    "^FTSE": "ftse",
    "^GDAXI": "dax",
    "^N225": "nikkei",
    "CL=F": "wti_futures",
    "NG=F": "gas_futures",
    "^VIX": "vix_yahoo",
}

NOAA_SERIES = {
    "110-hdd-1-0-1990-2026": "us_hdd",
    "110-cdd-1-0-1990-2026": "us_cdd",
    "110-tavg-1-0-1990-2026": "us_tavg",
}

EIA_SERIES = {
    "NG.RNGWHHD.D": "gas",
    "PET.RWTC.D": "wti",
    "PET.RBRTE.D": "brent",
}

COLUMNS = ["source", "series_id", "series", "date", "value"]


def _get_with_retry(url, params=None, timeout=60, retries=3):
    last_err = None
    for attempt in range(retries):
        try:
            response = requests.get(url, params=params, timeout=timeout)
            response.raise_for_status()
            return response
        except Exception as err:
            last_err = err
            if attempt < retries - 1:
                time.sleep(2 * (attempt + 1))
    raise RuntimeError(f"Failed to fetch {url} ({params}): {last_err}") from last_err


def download_fred():
    tables = []
    for series_id, name in FRED_SERIES.items():
        url = "https://fred.stlouisfed.org/graph/fredgraph.csv"
        response = _get_with_retry(url, params={"id": series_id}, timeout=60)
        text = StringIO(response.text)
        table = pd.read_csv(text, dtype=str, keep_default_na=False)
        table.columns = ["date", "value"]
        table["source"] = "fred"
        table["series_id"] = series_id
        table["series"] = name
        tables.append(table)
    result = pd.concat(tables, ignore_index=True)
    return result[COLUMNS]


def download_yahoo():
    tickers = list(YAHOO_TICKERS)
    data = yf.download(tickers, period="max", interval="1d", auto_adjust=False, progress=False)
    close = data["Close"]
    tables = []
    for ticker, name in YAHOO_TICKERS.items():
        if ticker not in close or close[ticker].isna().all():
            raise RuntimeError("Yahoo returned nothing for " + ticker)
        table = pd.DataFrame()
        table["date"] = close.index.strftime("%Y-%m-%d")
        table["value"] = close[ticker].values
        table["source"] = "yahoo"
        table["series_id"] = ticker
        table["series"] = name
        tables.append(table)
    result = pd.concat(tables, ignore_index=True)
    return result[COLUMNS]


def download_noaa():
    """Download Contiguous U.S. monthly HDD, CDD, and average temperature from NOAA NCEI."""
    tables = []
    for series_id, name in NOAA_SERIES.items():
        url = f"https://www.ncei.noaa.gov/access/monitoring/climate-at-a-glance/national/time-series/{series_id}.csv"
        response = _get_with_retry(url, timeout=45)
        lines = [ln for ln in response.text.splitlines() if not ln.startswith("#") and ln.strip()]
        table = pd.read_csv(StringIO("\n".join(lines)), dtype=str, keep_default_na=False)
        table = table.iloc[:, :2].copy()
        table.columns = ["raw_date", "value"]
        # Convert YYYYMM -> YYYY-MM-01 so standard date parser handles it
        table["date"] = table["raw_date"].str.strip().apply(
            lambda s: f"{s[:4]}-{s[4:6]}-01" if len(s) == 6 and s.isdigit() else s
        )
        table["source"] = "noaa"
        table["series_id"] = series_id
        table["series"] = name
        tables.append(table[COLUMNS])
    result = pd.concat(tables, ignore_index=True)
    return result[COLUMNS]


def download_eia(api_key):
    tables = []
    for series_id, name in EIA_SERIES.items():
        url = "https://api.eia.gov/v2/seriesid/" + series_id
        dates = []
        values = []
        offset = 0
        while True:
            params = {"api_key": api_key, "length": 5000, "offset": offset}
            response = requests.get(url, params=params, timeout=60)
            if not response.ok:
                raise RuntimeError("EIA error " + str(response.status_code))
            rows = response.json()["response"]["data"]
            for row in rows:
                dates.append(row["period"])
                values.append(row["value"])
            offset += len(rows)
            if len(rows) < 5000:
                break
        table = pd.DataFrame({
            "source": "eia",
            "series_id": series_id,
            "series": name,
            "date": dates,
            "value": values,
        })
        tables.append(table[COLUMNS])
    return pd.concat(tables, ignore_index=True)[COLUMNS]


def _sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def save(table, name):
    path = os.path.join("data", "raw", f"{name}.csv")
    table.to_csv(path, index=False)
    info = {
        "file": path.replace("\\", "/"),
        "rows": int(len(table)),
        "series_count": int(table["series"].nunique()),
        "bytes": int(os.path.getsize(path)),
        "sha256": _sha256_file(path),
    }
    print(f"{name}: {info['rows']:,} rows ({info['series_count']} series), sha256={info['sha256'][:12]}")
    return info


def main():
    os.makedirs("data/raw", exist_ok=True)
    manifest = {"sources": {}}

    manifest["sources"]["fred"] = save(download_fred(), "fred")
    manifest["sources"]["yahoo"] = save(download_yahoo(), "yahoo")
    manifest["sources"]["noaa"] = save(download_noaa(), "noaa")

    api_key = os.environ.get("EIA_API_KEY")
    if api_key:
        manifest["sources"]["eia"] = save(download_eia(api_key), "eia")
    else:
        print("EIA_API_KEY not set, skipping optional EIA API (FRED + Yahoo + NOAA collected)")

    now = datetime.now(timezone.utc)
    ts = now.isoformat(timespec="seconds")
    manifest["downloaded_at_utc"] = ts
    manifest["total_rows"] = sum(v["rows"] for v in manifest["sources"].values())
    manifest["total_series"] = sum(v["series_count"] for v in manifest["sources"].values())

    with open("data/raw/downloaded_at.txt", "w", encoding="utf-8") as file:
        file.write(ts + "\n")

    with open("data/raw/manifest.json", "w", encoding="utf-8") as file:
        json.dump(manifest, file, indent=2)

    print(f"Manifest saved: {manifest['total_rows']:,} total raw rows across {manifest['total_series']} series.")


if __name__ == "__main__":
    main()
