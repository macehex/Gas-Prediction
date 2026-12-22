"""Make the monthly features. They are in groups so we can compare the groups."""

import numpy as np
import pandas as pd

GROUPS = {
    "gas": [
        "gas_ret_1m", "gas_ret_3m", "gas_ret_12m", "gas_vs_12m_avg",
        "gas_vs_month_avg", "gas_volatility", "month_sin", "month_cos",
    ],
    "oil": ["wti_ret_1m", "wti_ret_3m", "brent_ret_1m", "brent_ret_3m"],
    "economy": [
        "fed_funds_chg", "yield_10y_chg", "breakeven_10y_chg",
        "unemployment_chg", "cpi_yoy", "gdp_yoy",
    ],
    "stocks": ["sp500_ret_1m", "nasdaq_ret_1m", "dax_ret_1m", "nikkei_ret_1m"],
}


def change(series, months):
    """Percent change over some number of months."""
    return series / series.shift(months) - 1


def build_features(monthly):
    features = pd.DataFrame(index=monthly.index)
    gas = monthly["gas"]

    # gas
    features["gas_ret_1m"] = change(gas, 1)
    features["gas_ret_3m"] = change(gas, 3)
    features["gas_ret_12m"] = change(gas, 12)
    features["gas_vs_12m_avg"] = gas / gas.rolling(12).mean() - 1
    features["gas_vs_month_avg"] = gas / monthly["gas_month_mean"] - 1
    features["gas_volatility"] = monthly["gas_volatility"]

    # month of the year as a circle, so December is next to January
    angle = 2 * np.pi * monthly.index.month / 12
    features["month_sin"] = np.sin(angle)
    features["month_cos"] = np.cos(angle)

    # oil
    features["wti_ret_1m"] = change(monthly["wti"], 1)
    features["wti_ret_3m"] = change(monthly["wti"], 3)
    features["brent_ret_1m"] = change(monthly["brent"], 1)
    features["brent_ret_3m"] = change(monthly["brent"], 3)

    # economy
    features["fed_funds_chg"] = monthly["fed_funds"].diff()
    features["yield_10y_chg"] = monthly["yield_10y"].diff()
    features["breakeven_10y_chg"] = monthly["breakeven_10y"].diff()
    features["unemployment_chg"] = monthly["unemployment"].diff()
    features["cpi_yoy"] = change(monthly["cpi"], 12)
    features["gdp_yoy"] = change(monthly["gdp"], 12)

    # stocks
    features["sp500_ret_1m"] = change(monthly["sp500"], 1)
    features["nasdaq_ret_1m"] = change(monthly["nasdaq"], 1)
    features["dax_ret_1m"] = change(monthly["dax"], 1)
    features["nikkei_ret_1m"] = change(monthly["nikkei"], 1)

    return features
