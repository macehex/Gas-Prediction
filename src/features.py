"""Shared monthly feature engineering organized into 5 domain-grounded feature groups.

Every feature at row t uses strictly information published on or before month-end t.
"""

import numpy as np
import pandas as pd

GROUPS = {
    "gas": [
        "gas_logret_1m", "gas_logret_3m", "gas_logret_6m", "gas_logret_12m",
        "gas_vs_12m_ma", "gas_eom_vs_mean", "gas_volatility",
        "gas_max_daily_shock", "month_sin", "month_cos", "is_withdrawal",
    ],
    "futures": [
        "futures_basis", "gas_fut_logret_1m", "gas_fut_logret_3m", "oil_gas_log_ratio",
    ],
    "fundamentals": [
        "hdd_anomaly", "cdd_anomaly", "tavg_anomaly",
        "gas_dist_yoy", "eu_gas_logret_1m", "eu_us_log_spread",
    ],
    "oil": [
        "wti_logret_1m", "wti_logret_3m", "brent_logret_1m", "brent_logret_3m",
        "gasoline_logret_1m", "brent_wti_spread",
    ],
    "macro_fin": [
        "yield_curve_slope", "real_yield_10y", "fed_funds_chg", "yield_10y_chg",
        "breakeven_10y_chg", "unemployment_chg", "cpi_yoy", "gdp_yoy",
        "sp500_logret_1m", "dax_logret_1m", "nikkei_logret_1m",
        "vix_level", "vix_chg", "usd_logret_1m",
    ],
}

FEATURE_SETS = {
    "gas_only": GROUPS["gas"],
    "gas_futures": GROUPS["gas"] + GROUPS["futures"],
    "gas_fundamentals": GROUPS["gas"] + GROUPS["fundamentals"],
    "gas_oil": GROUPS["gas"] + GROUPS["oil"],
    "gas_macro_fin": GROUPS["gas"] + GROUPS["macro_fin"],
    "gas_futures_fund": GROUPS["gas"] + GROUPS["futures"] + GROUPS["fundamentals"],
    "all_features": (
        GROUPS["gas"] + GROUPS["futures"] + GROUPS["fundamentals"]
        + GROUPS["oil"] + GROUPS["macro_fin"]
    ),
}


def log_return(series, months):
    """Symmetric log-return over `months` periods; safe for strictly positive prices."""
    s = series.where(series > 0)
    return np.log(s / s.shift(months))


def pct_change_n(series, months):
    return series / series.shift(months) - 1.0


def causal_seasonal_anomaly(series, window_years=5, min_years=3):
    """Deviation of each calendar month from its strictly trailing `window_years` average."""
    def _anom(group):
        trailing_mean = group.shift(1).rolling(window_years, min_periods=min_years).mean()
        return group - trailing_mean
    return series.groupby(series.index.month).transform(_anom)


def build_features(monthly):
    features = pd.DataFrame(index=monthly.index)
    gas = monthly["gas"]

    # 1. Gas dynamics & seasonality
    features["gas_logret_1m"] = log_return(gas, 1)
    features["gas_logret_3m"] = log_return(gas, 3)
    features["gas_logret_6m"] = log_return(gas, 6)
    features["gas_logret_12m"] = log_return(gas, 12)
    features["gas_vs_12m_ma"] = np.log(gas / gas.rolling(12).mean())
    features["gas_eom_vs_mean"] = np.log(gas / monthly["gas_month_mean"])
    features["gas_volatility"] = monthly["gas_volatility"]
    features["gas_max_daily_shock"] = monthly["gas_max_daily_shock"]

    month_num = monthly.index.month
    angle = 2 * np.pi * month_num / 12.0
    features["month_sin"] = np.sin(angle)
    features["month_cos"] = np.cos(angle)
    # US natural gas storage withdrawal season: November through March
    features["is_withdrawal"] = month_num.isin([11, 12, 1, 2, 3]).astype(float)

    # 2. Futures & market expectations
    gas_fut = monthly["gas_futures"]
    features["futures_basis"] = np.log(gas_fut / gas)
    features["gas_fut_logret_1m"] = log_return(gas_fut, 1)
    features["gas_fut_logret_3m"] = log_return(gas_fut, 3)
    wti_pos = monthly["wti"].where(monthly["wti"] > 0)
    features["oil_gas_log_ratio"] = np.log(wti_pos / gas)

    # 3. Physical fundamentals & weather (already point-in-time shifted in clean.py)
    features["hdd_anomaly"] = causal_seasonal_anomaly(monthly["us_hdd"])
    features["cdd_anomaly"] = causal_seasonal_anomaly(monthly["us_cdd"])
    features["tavg_anomaly"] = causal_seasonal_anomaly(monthly["us_tavg"])
    features["gas_dist_yoy"] = pct_change_n(monthly["gas_dist"], 12)
    features["eu_gas_logret_1m"] = log_return(monthly["eu_gas"], 1)
    features["eu_us_log_spread"] = np.log(monthly["eu_gas"].where(monthly["eu_gas"] > 0) / gas)

    # 4. Oil & refined energy
    features["wti_logret_1m"] = log_return(monthly["wti"], 1)
    features["wti_logret_3m"] = log_return(monthly["wti"], 3)
    features["brent_logret_1m"] = log_return(monthly["brent"], 1)
    features["brent_logret_3m"] = log_return(monthly["brent"], 3)
    features["gasoline_logret_1m"] = log_return(monthly["gasoline"], 1)
    features["brent_wti_spread"] = monthly["brent"] - monthly["wti"]

    # 5. Macroeconomic & financial markets
    features["yield_curve_slope"] = monthly["yield_10y"] - monthly["yield_1y"]
    features["real_yield_10y"] = monthly["yield_10y"] - monthly["breakeven_10y"]
    features["fed_funds_chg"] = monthly["fed_funds"].diff()
    features["yield_10y_chg"] = monthly["yield_10y"].diff()
    features["breakeven_10y_chg"] = monthly["breakeven_10y"].diff()
    features["unemployment_chg"] = monthly["unemployment"].diff()
    features["cpi_yoy"] = pct_change_n(monthly["cpi"], 12)
    features["gdp_yoy"] = pct_change_n(monthly["gdp"], 12)
    features["sp500_logret_1m"] = log_return(monthly["sp500"], 1)
    features["dax_logret_1m"] = log_return(monthly["dax"], 1)
    features["nikkei_logret_1m"] = log_return(monthly["nikkei"], 1)
    features["vix_level"] = monthly["vix"]
    features["vix_chg"] = monthly["vix"].diff()
    features["usd_logret_1m"] = log_return(monthly["usd_index"], 1)

    return features
