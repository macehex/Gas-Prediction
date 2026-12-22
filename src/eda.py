"""Make the EDA figures and tables."""

import os

import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt
import pandas as pd

from src.features import build_features

COMPARE = [
    "gas_ret_1m", "wti_ret_1m", "brent_ret_1m", "sp500_ret_1m", "dax_ret_1m",
    "fed_funds_chg", "yield_10y_chg", "breakeven_10y_chg", "unemployment_chg",
    "cpi_yoy", "gdp_yoy",
]


def read_table(path):
    return pd.read_csv(path, index_col="date", parse_dates=True)


def save(name):
    plt.tight_layout()
    plt.savefig("reports/figures/" + name + ".png")
    plt.close()


def plot_missing():
    log = pd.read_csv("reports/tables/cleaning_log.csv")

    names = log["series"] + " (" + log["source"] + ")"
    empty = log["empty_holiday_or_missing"]
    total = empty + log["kept"]

    table = pd.DataFrame({"name": names, "percent": 100 * empty / total})
    table = table.sort_values("percent")

    plt.figure(figsize=(8, 6))
    plt.barh(table["name"], table["percent"])
    plt.title("Empty rows (holidays or missing), %")
    save("01_missing_by_series")


def plot_prices(daily):
    names = ["gas", "wti", "brent"]
    titles = ["Henry Hub gas, $/MMBtu", "WTI oil, $/barrel", "Brent oil, $/barrel"]

    plt.figure(figsize=(10, 7))

    for i in range(3):
        price = daily[names[i]].dropna()
        plt.subplot(3, 1, i + 1)
        plt.plot(price)
        plt.title(titles[i])

    save("02_prices")


def plot_spot_vs_futures(daily):
    both = daily[["gas", "gas_futures"]].dropna()
    difference = both["gas"] - both["gas_futures"]

    plt.figure(figsize=(10, 3))
    plt.plot(difference)
    plt.title("Gas spot price minus futures price, $/MMBtu")
    save("03_gas_spot_vs_futures")


def plot_distributions(daily):
    price = daily["gas"].dropna()
    change = price.pct_change().dropna() * 100

    plt.figure(figsize=(10, 4))

    plt.subplot(1, 2, 1)
    plt.hist(price, bins=60)
    plt.title("Daily gas price")

    plt.subplot(1, 2, 2)
    plt.hist(change.clip(-20, 20), bins=80)
    plt.yscale("log")
    plt.title("Daily change % (clipped at 20)")

    save("04_distributions")

    stats = change.describe(percentiles=[0.01, 0.05, 0.5, 0.95, 0.99])
    stats["skew"] = change.skew()
    stats["excess_kurtosis"] = change.kurt()
    stats.to_csv("reports/tables/gas_change_stats.csv")


def plot_seasonality(monthly):
    change = monthly["gas"].pct_change().dropna() * 100

    by_month = []
    for month in range(1, 13):
        by_month.append(change[change.index.month == month])

    plt.figure(figsize=(10, 4))
    plt.boxplot(by_month)
    plt.title("Gas monthly change % by calendar month")
    plt.xlabel("month")
    save("05_seasonality")

    table = change.groupby(change.index.month).agg(["count", "median", "mean", "std"])
    table.to_csv("reports/tables/seasonality.csv")


def plot_volatility(daily):
    change = daily["gas"].dropna().pct_change() * 100
    volatility = change.rolling(90).std()

    plt.figure(figsize=(10, 3))
    plt.plot(volatility)
    plt.title("Gas volatility (90 day std of daily change, %)")
    save("06_volatility")


def plot_heatmap(table, limit, title, name):
    plt.figure(figsize=(9, 7))
    plt.imshow(table, vmin=-limit, vmax=limit, aspect="auto")
    plt.colorbar(label="correlation")
    plt.xticks(range(len(table.columns)), table.columns, rotation=45, ha="right")
    plt.yticks(range(len(table.index)), table.index)

    # write the number in each box
    for row in range(len(table.index)):
        for column in range(len(table.columns)):
            value = table.iloc[row, column]

            color = "black"
            if value < 0:
                color = "white"

            plt.text(column, row, round(value, 2), ha="center", va="center", color=color, fontsize=7)

    plt.title(title)
    save(name)


def plot_correlations(monthly, features):
    table = features[COMPARE].dropna().corr()
    plot_heatmap(table, 1.0, "Correlation between monthly changes", "07_correlations")

    # correlation between a feature and the gas change some months later
    gas_change = monthly["gas"].pct_change()
    lags = pd.DataFrame()

    for months in range(0, 7):
        shifted = features[COMPARE].shift(months)
        lags[str(months) + "m before"] = shifted.corrwith(gas_change)

    lags.to_csv("reports/tables/lag_correlations.csv")
    plot_heatmap(lags, 0.4, "Correlation with the gas change months later", "08_lags")


def plot_rolling_correlation(monthly):
    gas = monthly["gas"].pct_change()
    oil = monthly["wti"].pct_change()
    stocks = monthly["sp500"].pct_change()

    plt.figure(figsize=(10, 5))

    plt.subplot(2, 1, 1)
    plt.plot(gas.rolling(36).corr(oil))
    plt.title("Gas vs WTI oil (36 month rolling correlation)")

    plt.subplot(2, 1, 2)
    plt.plot(gas.rolling(36).corr(stocks))
    plt.title("Gas vs S&P 500 (36 month rolling correlation)")

    save("09_rolling_correlation")


def save_biggest_moves(monthly, features):
    gas_change = monthly["gas"].pct_change()
    biggest = gas_change.abs().sort_values(ascending=False).head(12)

    table = features.loc[biggest.index, ["wti_ret_1m", "sp500_ret_1m", "gas_volatility"]]
    table.insert(0, "gas_change", gas_change.loc[biggest.index])
    table = table.sort_index()
    table.to_csv("reports/tables/biggest_monthly_moves.csv")


def main():
    os.makedirs("reports/figures", exist_ok=True)

    daily = read_table("data/processed/daily.csv")
    monthly = read_table("data/processed/monthly.csv")
    features = build_features(monthly)

    plot_missing()
    plot_prices(daily)
    plot_spot_vs_futures(daily)
    plot_distributions(daily)
    plot_seasonality(monthly)
    plot_volatility(daily)
    plot_correlations(monthly, features)
    plot_rolling_correlation(monthly)
    save_biggest_moves(monthly, features)

    print("done, see reports/")


if __name__ == "__main__":
    main()
