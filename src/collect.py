"""Download the data and save it in data/raw/ without changing it."""

import os
from datetime import datetime, timezone
from io import StringIO

import pandas as pd
import requests
import yfinance as yf

FRED_SERIES = {
    "DHHNGSP": "gas",
    "DCOILWTICO": "wti",
    "DCOILBRENTEU": "brent",
    "GASREGW": "gasoline",
    "DFF": "fed_funds",
    "DPRIME": "prime_rate",
    "DGS1": "yield_1y",
    "DGS10": "yield_10y",
    "T5YIE": "breakeven_5y",
    "T10YIE": "breakeven_10y",
    "CPIAUCSL": "cpi",
    "UNRATE": "unemployment",
    "GDP": "gdp",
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
}

EIA_SERIES = {
    "NG.RNGWHHD.D": "gas",
    "PET.RWTC.D": "wti",
    "PET.RBRTE.D": "brent",
}

COLUMNS = ["source", "series_id", "series", "date", "value"]


def download_fred():
    tables = []

    for series_id, name in FRED_SERIES.items():
        url = "https://fred.stlouisfed.org/graph/fredgraph.csv"
        response = requests.get(url, params={"id": series_id}, timeout=60)
        response.raise_for_status()

        # read everything as text so nothing gets changed
        text = StringIO(response.text)
        table = pd.read_csv(text, dtype=str, keep_default_na=False)
        table.columns = ["date", "value"]

        table["source"] = "fred"
        table["series_id"] = series_id
        table["series"] = name
        tables.append(table)

    result = pd.concat(tables)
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

    result = pd.concat(tables)
    return result[COLUMNS]


def download_eia(api_key):
    tables = []

    for series_id, name in EIA_SERIES.items():
        url = "https://api.eia.gov/v2/seriesid/" + series_id
        dates = []
        values = []
        offset = 0

        # the API only gives 5000 rows at a time
        while True:
            params = {"api_key": api_key, "length": 5000, "offset": offset}
            response = requests.get(url, params=params, timeout=60)

            # don't print the URL because the key is in it
            if not response.ok:
                raise RuntimeError("EIA error " + str(response.status_code))

            rows = response.json()["response"]["data"]

            for row in rows:
                dates.append(row["period"])
                values.append(row["value"])

            offset = offset + len(rows)

            if len(rows) < 5000:
                break

        table = pd.DataFrame()
        table["date"] = dates
        table["value"] = values
        table["source"] = "eia"
        table["series_id"] = series_id
        table["series"] = name
        tables.append(table)

    result = pd.concat(tables)
    return result[COLUMNS]


def save(table, name):
    table.to_csv("data/raw/" + name + ".csv", index=False)
    print(name, len(table), "rows")


def main():
    os.makedirs("data/raw", exist_ok=True)

    save(download_fred(), "fred")
    save(download_yahoo(), "yahoo")

    api_key = os.environ.get("EIA_API_KEY")

    if api_key:
        save(download_eia(api_key), "eia")
    else:
        print("EIA_API_KEY not set, skipping EIA")

    now = datetime.now(timezone.utc)

    with open("data/raw/downloaded_at.txt", "w") as file:
        file.write(now.isoformat(timespec="seconds") + "\n")


if __name__ == "__main__":
    main()
