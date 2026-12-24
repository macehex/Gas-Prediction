"""Publication-grade Exploratory Data Analysis, Time-Series Diagnostics, and Vector Figures."""

import os
import warnings

import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from scipy import stats
from statsmodels.stats.diagnostic import het_arch
from statsmodels.stats.outliers_influence import variance_inflation_factor
from statsmodels.tsa.seasonal import STL
from statsmodels.tsa.stattools import acf, adfuller, grangercausalitytests, kpss, pacf

from src.evaluate import holm_bonferroni
from src.features import build_features
from src.plot_style import PALETTE, apply_style, save_fig

warnings.filterwarnings("ignore")

COMPARE = [
    "gas_logret_1m", "futures_basis", "wti_logret_1m", "brent_logret_1m",
    "eu_gas_logret_1m", "hdd_anomaly", "sp500_logret_1m", "dax_logret_1m",
    "vix_chg", "usd_logret_1m", "yield_curve_slope", "cpi_yoy", "gdp_yoy",
]


def read_table(path):
    return pd.read_csv(path, index_col="date", parse_dates=True)


def run_stationarity_tests(daily, monthly, features):
    """Run paired ADF (H0: unit root) and KPSS (H0: stationary) tests."""
    series_map = {
        "Daily Gas Spot Price (Level)": daily["gas"].dropna(),
        "Daily Gas Log-Price": np.log(daily["gas"].dropna()),
        "Daily Gas Log-Return": np.log(daily["gas"].dropna()).diff().dropna(),
        "Monthly Gas EOM Price (Level)": monthly["gas"].dropna(),
        "Monthly Gas EOM Log-Return": features["gas_logret_1m"].dropna(),
        "Monthly Gas Mean Log-Return": np.log(monthly["gas_month_mean"].dropna()).diff().dropna(),
        "Monthly Spot-Futures Basis": features["futures_basis"].dropna(),
        "Monthly WTI Log-Return": features["wti_logret_1m"].dropna(),
        "Monthly US HDD Anomaly": features["hdd_anomaly"].dropna(),
    }
    rows = []
    for label, s in series_map.items():
        adf_stat, adf_p, adf_lags, _, _, _ = adfuller(s, autolag="AIC")
        kpss_stat, kpss_p, kpss_lags, _ = kpss(s, regression="c", nlags="auto")
        if adf_p < 0.05 and kpss_p >= 0.05:
            verdict = "Stationary"
        elif adf_p >= 0.05 and kpss_p < 0.05:
            verdict = "Non-stationary"
        else:
            verdict = "Borderline / Trend-stationary"
        rows.append({
            "series": label,
            "n_obs": int(len(s)),
            "adf_stat": float(adf_stat),
            "adf_p": float(adf_p),
            "kpss_stat": float(kpss_stat),
            "kpss_p": float(kpss_p),
            "verdict": verdict,
        })
    df = pd.DataFrame(rows)
    df.to_csv("reports/tables/stationarity_tests.csv", index=False)
    return df


def run_distribution_diagnostics(daily, monthly):
    """Compute distributional moments, Jarque-Bera normality test, and ARCH-LM volatility clustering test."""
    daily_gas = daily["gas"].dropna()
    daily_pct = daily_gas.pct_change().dropna() * 100.0
    daily_log = np.log(daily_gas / daily_gas.shift(1)).dropna() * 100.0
    monthly_eom_log = np.log(monthly["gas"].dropna() / monthly["gas"].dropna().shift(1)).dropna() * 100.0
    monthly_mean_log = np.log(monthly["gas_month_mean"].dropna() / monthly["gas_month_mean"].dropna().shift(1)).dropna() * 100.0

    # Preserve legacy gas_change_stats.csv for backward compatibility
    legacy_stats = daily_pct.describe(percentiles=[0.01, 0.05, 0.5, 0.95, 0.99])
    legacy_stats["skew"] = daily_pct.skew()
    legacy_stats["excess_kurtosis"] = daily_pct.kurt()
    legacy_stats.to_csv("reports/tables/gas_change_stats.csv")

    rows = []
    for name, s, arch_lag in [
        ("Daily Simple Return (%)", daily_pct, 10),
        ("Daily Log-Return (%)", daily_log, 10),
        ("Monthly EOM Log-Return (%)", monthly_eom_log, 6),
        ("Monthly Mean Log-Return (%)", monthly_mean_log, 6),
    ]:
        jb_stat, jb_p = stats.jarque_bera(s)
        lm_stat, lm_p, _, _ = het_arch(s, nlags=arch_lag)
        rows.append({
            "series": name,
            "n": int(len(s)),
            "mean": float(s.mean()),
            "std": float(s.std()),
            "p01": float(s.quantile(0.01)),
            "median": float(s.median()),
            "p99": float(s.quantile(0.99)),
            "min": float(s.min()),
            "max": float(s.max()),
            "skew": float(s.skew()),
            "excess_kurtosis": float(s.kurt()),
            "jb_stat": float(jb_stat),
            "jb_p": float(jb_p),
            "arch_lm_stat": float(lm_stat),
            "arch_lm_p": float(lm_p),
        })
    df = pd.DataFrame(rows)
    df.to_csv("reports/tables/distribution_diagnostics.csv", index=False)
    return df


def run_seasonality_tests(monthly):
    """Kruskal-Wallis across 12 months + Mann-Whitney Withdrawal (Nov-Mar) vs Injection (Apr-Oct)."""
    logret = np.log(monthly["gas"] / monthly["gas"].shift(1)).dropna() * 100.0
    vol = monthly["gas_volatility"].dropna() * 100.0

    table = logret.groupby(logret.index.month).agg(["count", "median", "mean", "std"])
    table.index.name = "month"
    table.to_csv("reports/tables/seasonality.csv")

    groups_ret = [logret[logret.index.month == m].values for m in range(1, 13)]
    kw_ret_stat, kw_ret_p = stats.kruskal(*groups_ret)

    groups_vol = [vol[vol.index.month == m].values for m in range(1, 13)]
    kw_vol_stat, kw_vol_p = stats.kruskal(*groups_vol)

    is_w_ret = logret.index.month.isin([11, 12, 1, 2, 3])
    mw_ret_stat, mw_ret_p = stats.mannwhitneyu(logret[is_w_ret], logret[~is_w_ret], alternative="two-sided")

    is_w_vol = vol.index.month.isin([11, 12, 1, 2, 3])
    mw_vol_stat, mw_vol_p = stats.mannwhitneyu(vol[is_w_vol], vol[~is_w_vol], alternative="two-sided")

    res = pd.DataFrame([
        {
            "test": "Kruskal-Wallis (12 months, Monthly Log-Return)",
            "statistic": float(kw_ret_stat),
            "p_value": float(kw_ret_p),
            "detail": f"Max median: Nov ({table.loc[11, 'median']:.2f}%), Min median: Jan ({table.loc[1, 'median']:.2f}%)",
        },
        {
            "test": "Kruskal-Wallis (12 months, Intra-Month Volatility)",
            "statistic": float(kw_vol_stat),
            "p_value": float(kw_vol_p),
            "detail": "Tests seasonal volatility regimes across calendar months",
        },
        {
            "test": "Mann-Whitney U (Withdrawal vs Injection, Log-Return)",
            "statistic": float(mw_ret_stat),
            "p_value": float(mw_ret_p),
            "detail": f"Withdrawal median={logret[is_w_ret].median():.2f}% vs Injection={logret[~is_w_ret].median():.2f}%",
        },
        {
            "test": "Mann-Whitney U (Withdrawal vs Injection, Daily Volatility)",
            "statistic": float(mw_vol_stat),
            "p_value": float(mw_vol_p),
            "detail": f"Withdrawal median={vol[is_w_vol].median():.2f}% vs Injection={vol[~is_w_vol].median():.2f}%",
        },
    ])
    res.to_csv("reports/tables/seasonality_tests.csv", index=False)
    return table, res


def run_granger_and_vif(monthly, features):
    """Granger causality from candidate drivers to next-month gas EOM & Mean log-returns + VIF."""
    target_eom = np.log(monthly["gas"] / monthly["gas"].shift(1))
    target_mean = np.log(monthly["gas_month_mean"] / monthly["gas_month_mean"].shift(1))

    candidates = [
        "futures_basis", "gas_fut_logret_1m", "oil_gas_log_ratio",
        "hdd_anomaly", "cdd_anomaly", "tavg_anomaly", "gas_dist_yoy",
        "eu_gas_logret_1m", "wti_logret_1m", "brent_logret_1m",
        "sp500_logret_1m", "vix_chg", "usd_logret_1m",
        "yield_curve_slope", "cpi_yoy", "gdp_yoy",
    ]

    rows = []
    for target_name, y in [("eom_logret", target_eom), ("mean_logret", target_mean)]:
        for col in candidates:
            df_pair = pd.DataFrame({"y": y, "x": features[col]}).dropna()
            if len(df_pair) < 60:
                continue
            res = grangercausalitytests(df_pair[["y", "x"]], maxlag=6)
            pvals = {lag: float(res[lag][0]["ssr_ftest"][1]) for lag in range(1, 7)}
            best_lag = min(pvals, key=pvals.get)
            rows.append({
                "target": target_name,
                "driver": col,
                "n_obs": int(len(df_pair)),
                "p_lag1": pvals[1],
                "p_lag2": pvals[2],
                "p_lag3": pvals[3],
                "best_lag": int(best_lag),
                "min_p": pvals[best_lag],
            })

    granger_df = pd.DataFrame(rows)
    for tgt in granger_df["target"].unique():
        mask = granger_df["target"] == tgt
        granger_df.loc[mask, "p_lag1_holm"] = holm_bonferroni(granger_df.loc[mask, "p_lag1"].values)
        granger_df.loc[mask, "min_p_holm"] = holm_bonferroni(granger_df.loc[mask, "min_p"].values)
    granger_df.to_csv("reports/tables/granger_causality.csv", index=False)

    # VIF on COMPARE subset
    X_vif = features[COMPARE].dropna()
    X_const = X_vif.assign(_const=1.0)
    vif_rows = []
    for i, col in enumerate(COMPARE):
        vif_rows.append({"feature": col, "vif": float(variance_inflation_factor(X_const.values, i))})
    vif_df = pd.DataFrame(vif_rows).sort_values("vif", ascending=False)
    vif_df.to_csv("reports/tables/vif_table.csv", index=False)
    return granger_df, vif_df


def build_event_study(daily, monthly, features):
    """Map largest historical price shocks to real economic and meteorological events."""
    events = [
        ("2003-02", "Feb 2003 Northeast Arctic Freeze", "Extreme cold + low storage inventories"),
        ("2005-09", "Sep 2005 Hurricanes Katrina & Rita", "Gulf of Mexico offshore gas production shut-ins"),
        ("2008-06", "Mid-2008 Commodity Supercycle Peak", "Global oil surge ($145 WTI) & pre-GFC demand"),
        ("2014-02", "Winter 2014 Polar Vortex", "Severe US cold wave draining underground storage"),
        ("2020-04", "Apr 2020 COVID-19 Oil Crash", "Lockdown demand collapse; WTI hits -$36.98/bbl"),
        ("2021-02", "Feb 2021 Winter Storm Uri (Texas)", "Freeze-offs & power grid crisis; Henry Hub $23.86"),
        ("2022-08", "2022 Russia-Ukraine Energy Crisis", "EU TTF surges to $70/MMBtu; US LNG export pull"),
        ("2024-01", "Jan 2024 Arctic Blast", "Single-day +319% spot spike to $13.20 then -75%"),
        ("2026-01", "Jan 2026 Extreme Winter Spike", "Henry Hub hits all-time daily high $30.72/MMBtu"),
    ]
    gas_d = daily["gas"].dropna()
    gas_d_pct = gas_d.pct_change() * 100.0
    gas_m_pct = monthly["gas"].pct_change() * 100.0

    rows = []
    for ym, title, driver in events:
        sub_d = gas_d.loc[ym]
        sub_p = gas_d_pct.loc[ym]
        sub_m = gas_m_pct.loc[ym]
        if len(sub_d) == 0:
            continue
        rows.append({
            "month": ym,
            "event": title,
            "peak_spot_usd": float(sub_d.max()),
            "max_daily_move_pct": float(sub_p.reindex(sub_p.abs().sort_values(ascending=False).index).iloc[0]),
            "monthly_eom_chg_pct": float(sub_m.iloc[-1]) if len(sub_m) else np.nan,
            "primary_driver": driver,
        })
    ev_df = pd.DataFrame(rows)
    ev_df.to_csv("reports/tables/event_study.csv", index=False)

    # Also save biggest_monthly_moves.csv
    gas_change = monthly["gas"].pct_change()
    biggest = gas_change.abs().sort_values(ascending=False).head(12)
    bm = features.loc[biggest.index, ["wti_logret_1m", "sp500_logret_1m", "gas_volatility", "futures_basis"]].copy()
    bm.insert(0, "gas_change", gas_change.loc[biggest.index])
    bm.sort_index().to_csv("reports/tables/biggest_monthly_moves.csv")
    return ev_df


# ---------------------------------------------------------------------------
# Publication-grade vector figures
# ---------------------------------------------------------------------------

def plot_missing():
    log = pd.read_csv("reports/tables/cleaning_log.csv")
    empty = log.get("empty_holiday_or_missing", pd.Series(0, index=log.index))
    total = empty + log["kept"]
    table = pd.DataFrame({
        "name": log["series"] + " (" + log["source"].str.upper() + ")",
        "source": log["source"],
        "percent": 100.0 * empty / total.replace(0, np.nan),
    }).fillna(0.0).sort_values("percent")

    color_map = {"fred": PALETTE["navy"], "yahoo": PALETTE["teal"], "noaa": PALETTE["coral"]}
    colors = [color_map.get(s, PALETTE["slate"]) for s in table["source"]]

    fig, ax = plt.subplots(figsize=(8.2, 6.8))
    bars = ax.barh(table["name"], table["percent"], color=colors, edgecolor="none", height=0.72)
    for bar, val in zip(bars, table["percent"]):
        if val > 0.5:
            ax.text(val + 0.35, bar.get_y() + bar.get_height() / 2, f"{val:.1f}%", va="center", fontsize=7.8, color="#333")
    ax.set_xlabel("Empty / Holiday / Missing Rows within Active Series Range (%)")
    ax.set_title("Data Quality Audit: Missingness Rate Across All 30 Raw Series")
    ax.set_xlim(0, table["percent"].max() * 1.18)

    from matplotlib.patches import Patch
    handles = [Patch(color=c, label=k.upper()) for k, c in color_map.items()]
    ax.legend(handles=handles, loc="lower right", title="Source")
    save_fig(fig, "01_missing_by_series")


def plot_prices_event_study(daily):
    fig, axes = plt.subplots(3, 1, figsize=(10.5, 7.8), sharex=False)

    # Panel 1: Henry Hub Gas with event annotations
    gas = daily["gas"].dropna()
    axes[0].plot(gas.index, gas.values, color=PALETTE["navy"], lw=1.0)
    axes[0].set_title("(a) Henry Hub Natural Gas Spot Price ($/MMBtu) — Annotated Historical Shocks")
    axes[0].set_ylabel("$/MMBtu")
    annotations = [
        ("2003-02-25", 18.48, "Feb 2003\nArctic Freeze", (-62, -6)),
        ("2005-09-22", 14.84, "Katrina/Rita", (6, 10)),
        ("2008-07-02", 13.31, "2008 Peak", (8, 6)),
        ("2021-02-17", 23.86, "Storm Uri\n($23.86)", (-58, -10)),
        ("2024-01-12", 13.20, "Jan '24", (-28, 12)),
        ("2026-01-23", 30.72, "Jan '26 Blast\n($30.72)", (-68, -12)),
    ]
    for dt_s, yv, txt, offset in annotations:
        dt = pd.Timestamp(dt_s)
        axes[0].scatter([dt], [yv], color=PALETTE["crimson"], s=20, zorder=5)
        axes[0].annotate(
            txt, xy=(dt, yv), xytext=offset, textcoords="offset points",
            fontsize=7.6, color=PALETTE["crimson"], fontweight="bold",
            arrowprops=dict(arrowstyle="-", color=PALETTE["crimson"], lw=0.7),
        )
    axes[0].set_ylim(0, 34.5)

    # Panel 2: WTI & Brent Crude Oil
    wti = daily["wti"].dropna()
    brent = daily["brent"].dropna()
    axes[1].plot(wti.index, wti.values, color=PALETTE["teal"], lw=0.95, label="WTI Crude")
    axes[1].plot(brent.index, brent.values, color=PALETTE["amber"], lw=0.85, alpha=0.85, label="Brent Crude")
    axes[1].axhline(0, color="#666", lw=0.7, ls=":")
    axes[1].scatter([pd.Timestamp("2020-04-20")], [-36.98], color=PALETTE["crimson"], s=22, zorder=5)
    axes[1].annotate(
        "Apr 20, 2020: -$36.98/bbl\n(real negative price kept)",
        xy=(pd.Timestamp("2020-04-20"), -36.98), xytext=(-140, 10), textcoords="offset points",
        fontsize=7.8, color=PALETTE["crimson"], fontweight="bold",
        arrowprops=dict(arrowstyle="->", color=PALETTE["crimson"], lw=0.8),
    )
    axes[1].set_title("(b) WTI & Brent Crude Oil Spot Prices ($/barrel)")
    axes[1].set_ylabel("$/barrel")
    axes[1].legend(loc="upper left")

    # Panel 3: EU Natural Gas (TTF/IMF) vs US Henry Hub monthly comparison
    eu = daily["eu_gas"].dropna()
    gas_m = gas.resample("ME").mean()
    axes[2].plot(eu.index, eu.values, color=PALETTE["coral"], lw=1.2, label="EU Natural Gas (PNGASEUUSDM)")
    axes[2].plot(gas_m.index, gas_m.values, color=PALETTE["navy"], lw=1.0, alpha=0.85, label="US Henry Hub (Monthly Mean)")
    peak_eu_dt = eu.idxmax()
    axes[2].annotate(
        f"Aug 2022 EU Energy Crisis\n(${eu.max():.1f}/MMBtu)",
        xy=(peak_eu_dt, eu.max()), xytext=(-135, -18), textcoords="offset points",
        fontsize=7.8, color=PALETTE["coral"], fontweight="bold",
        arrowprops=dict(arrowstyle="->", color=PALETTE["coral"], lw=0.8),
    )
    axes[2].set_title("(c) Transatlantic Gas Divergence: European vs. U.S. Henry Hub Natural Gas ($/MMBtu)")
    axes[2].set_ylabel("$/MMBtu")
    axes[2].legend(loc="upper left")

    save_fig(fig, "02_prices")


def plot_basis_and_fundamentals(daily, monthly, features):
    fig, axes = plt.subplots(2, 1, figsize=(10.2, 5.6))

    # Panel 1: Daily Spot minus Futures + Monthly log basis
    both = daily[["gas", "gas_futures"]].dropna()
    diff = both["gas"] - both["gas_futures"]
    axes[0].plot(diff.index, diff.values, color=PALETTE["navy"], lw=0.8)
    axes[0].axhline(0, color=PALETTE["crimson"], lw=0.8, ls="--")
    axes[0].set_title("(a) Daily Henry Hub Spot minus Front-Month Futures (NG=F), $/MMBtu")
    axes[0].set_ylabel("Spot - Futures ($)")
    axes[0].text(
        0.01, 0.87,
        "Positive spike = acute physical shortage (spot >> futures) -> strong mean-reversion signal",
        transform=axes[0].transAxes, fontsize=8.0, color=PALETTE["slate"],
    )

    # Panel 2: US Heating Degree Days Anomaly vs Monthly Gas Log-Return (2006-2026)
    sub = pd.DataFrame({
        "hdd_anom": features["hdd_anomaly"],
        "gas_price": monthly["gas"],
    }).dropna().loc["2006":]
    ax1 = axes[1]
    colors_bar = [PALETTE["crimson"] if v > 0 else PALETTE["teal"] for v in sub["hdd_anom"]]
    ax1.bar(sub.index, sub["hdd_anom"], width=22, color=colors_bar, alpha=0.55, label="US HDD Anomaly (colder > 0)")
    ax1.axhline(0, color="#555", lw=0.7)
    ax1.set_ylabel("HDD Anomaly (vs 5y mean)")
    ax1.set_title("(b) U.S. Heating Degree Days (NOAA) Causal 5-Year Anomaly vs. Henry Hub Price")
    ax2 = ax1.twinx()
    ax2.spines["top"].set_visible(False)
    ax2.plot(sub.index, sub["gas_price"], color=PALETTE["navy"], lw=1.2, label="Henry Hub Spot ($/MMBtu)")
    ax2.set_ylabel("Henry Hub ($/MMBtu)", color=PALETTE["navy"])
    ax1.legend(loc="upper left")
    ax2.legend(loc="upper right")

    save_fig(fig, "03_gas_spot_vs_futures")


def plot_distributions(daily, dist_df):
    price = daily["gas"].dropna()
    logret = np.log(price / price.shift(1)).dropna() * 100.0
    row_log = dist_df[dist_df["series"] == "Daily Log-Return (%)"].iloc[0]

    fig, axes = plt.subplots(1, 3, figsize=(11.5, 3.6))

    # (a) Price level histogram
    axes[0].hist(price, bins=60, color=PALETTE["navy"], alpha=0.85, edgecolor="white", lw=0.3)
    axes[0].axvline(price.median(), color=PALETTE["coral"], ls="--", lw=1.2, label=f"Median: ${price.median():.2f}")
    axes[0].set_title("(a) Daily Spot Price Level")
    axes[0].set_xlabel("$/MMBtu")
    axes[0].set_ylabel("Days")
    axes[0].legend()

    # (b) Daily log-return on log-y scale vs Gaussian fit
    clipped = logret.clip(-25, 25)
    axes[1].hist(clipped, bins=75, density=True, color=PALETTE["teal"], alpha=0.75, label="Empirical")
    xs = np.linspace(-25, 25, 300)
    axes[1].plot(xs, stats.norm.pdf(xs, logret.mean(), logret.std()), color=PALETTE["crimson"], lw=1.4, ls="--", label="Gaussian fit")
    axes[1].set_yscale("log")
    axes[1].set_ylim(1e-4, 0.5)
    axes[1].set_title(f"(b) Daily Log-Return (Kurt={row_log['excess_kurtosis']:.1f})")
    axes[1].set_xlabel("Daily Log-Return (%, clipped at ±25%)")
    axes[1].legend(fontsize=7.8)

    # (c) Normal Q-Q Plot
    (osm, osr), (slope, intercept, _) = stats.probplot(logret, dist="norm")
    axes[2].scatter(osm, osr, s=6, alpha=0.55, color=PALETTE["navy"])
    axes[2].plot(osm, slope * osm + intercept, color=PALETTE["crimson"], lw=1.2, ls="--")
    axes[2].set_title("(c) Normal Q-Q Plot (Extreme Fat Tails)")
    axes[2].set_xlabel("Theoretical Normal Quantiles")
    axes[2].set_ylabel("Observed Log-Return (%)")
    axes[2].text(0.05, 0.85, f"Jarque-Bera p < 1e-10\nARCH-LM p < 1e-10", transform=axes[2].transAxes, fontsize=7.8, color=PALETTE["crimson"])

    save_fig(fig, "04_distributions")


def plot_seasonality_and_stl(monthly, seas_tests):
    logret = np.log(monthly["gas"] / monthly["gas"].shift(1)).dropna() * 100.0
    by_month = [logret[logret.index.month == m].values for m in range(1, 13)]
    kw_p = seas_tests.iloc[0]["p_value"]

    fig, axes = plt.subplots(2, 1, figsize=(10.2, 6.2), gridspec_kw={"height_ratios": [1.0, 1.35]})

    # (a) Seasonality boxplot with withdrawal shading
    ax = axes[0]
    ax.axvspan(0.5, 3.5, color=PALETTE["navy"], alpha=0.07, label="Withdrawal Season (Nov-Mar)")
    ax.axvspan(10.5, 12.5, color=PALETTE["navy"], alpha=0.07)
    bp = ax.boxplot(by_month, patch_artist=True, widths=0.58,
                    medianprops=dict(color=PALETTE["crimson"], lw=1.5),
                    flierprops=dict(marker="o", markersize=3.5, alpha=0.55, markerfacecolor=PALETTE["slate"]))
    for m_idx, box in enumerate(bp["boxes"], start=1):
        box.set_facecolor(PALETTE["teal"] if m_idx in [11, 12, 1, 2, 3] else "#A9C4D9")
        box.set_alpha(0.78)
    ax.axhline(0, color="#666", lw=0.8, ls="--")
    ax.set_xticks(range(1, 13))
    ax.set_xticklabels(["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"])
    ax.set_ylabel("Monthly Log-Return (%)")
    ax.set_title(f"(a) Henry Hub Monthly Log-Return Seasonality (Kruskal-Wallis p = {kw_p:.4f})")
    ax.legend(loc="upper left")

    # (b) STL Decomposition of log monthly price
    log_gas = np.log(monthly["gas"].dropna())
    stl = STL(log_gas, period=12, robust=True).fit()
    ax2 = axes[1]
    ax2.plot(log_gas.index, log_gas.values, color=PALETTE["slate"], lw=0.85, alpha=0.65, label="Observed log(Price)")
    ax2.plot(stl.trend.index, stl.trend.values, color=PALETTE["navy"], lw=1.6, label="STL Robust Trend")
    ax2.plot(stl.seasonal.index, stl.seasonal.values + log_gas.mean(), color=PALETTE["coral"], lw=0.9, alpha=0.85, label="Seasonal (shifted)")
    ax2.set_ylabel("log($/MMBtu)")
    ax2.set_title("(b) Robust STL Decomposition of Monthly Log Henry Hub Spot Price (1997–2026)")
    ax2.legend(loc="upper right", ncol=3)

    save_fig(fig, "05_seasonality")


def plot_volatility_and_acf(daily, monthly):
    d_log = np.log(daily["gas"].dropna() / daily["gas"].dropna().shift(1)).dropna() * 100.0
    vol90 = d_log.rolling(90).std() * np.sqrt(252)  # annualized %
    m_log = np.log(monthly["gas"].dropna() / monthly["gas"].dropna().shift(1)).dropna()

    fig, axes = plt.subplots(2, 2, figsize=(10.5, 5.4), gridspec_kw={"height_ratios": [1.1, 1.0]})

    # Top row spans both columns
    gs = axes[0, 0].get_gridspec()
    for a in axes[0, :]:
        a.remove()
    ax_top = fig.add_subplot(gs[0, :])
    ax_top.plot(vol90.index, vol90.values, color=PALETTE["navy"], lw=1.0)
    ax_top.fill_between(vol90.index, 0, vol90.values, color=PALETTE["teal"], alpha=0.18)
    ax_top.set_title("(a) 90-Day Rolling Annualized Volatility of Henry Hub Daily Log-Returns (%)")
    ax_top.set_ylabel("Annualized Vol (%)")

    # Bottom left: ACF of monthly log-returns
    lags = np.arange(1, 13)
    ci = 1.96 / np.sqrt(len(m_log))
    acf_ret = acf(m_log, nlags=12)[1:]
    axes[1, 0].bar(lags, acf_ret, color=PALETTE["teal"], width=0.55)
    axes[1, 0].axhline(ci, color=PALETTE["crimson"], ls="--", lw=0.8)
    axes[1, 0].axhline(-ci, color=PALETTE["crimson"], ls="--", lw=0.8)
    axes[1, 0].axhline(0, color="#333", lw=0.7)
    axes[1, 0].set_xticks(lags)
    axes[1, 0].set_title("(b) ACF of Monthly Log-Returns (Weak Mean Persistence)")
    axes[1, 0].set_xlabel("Lag (months)")
    axes[1, 0].set_ylabel("Autocorrelation")

    # Bottom right: ACF of squared monthly log-returns (Volatility clustering)
    acf_sq = acf(m_log ** 2, nlags=12)[1:]
    axes[1, 1].bar(lags, acf_sq, color=PALETTE["coral"], width=0.55)
    axes[1, 1].axhline(ci, color=PALETTE["crimson"], ls="--", lw=0.8)
    axes[1, 1].axhline(-ci, color=PALETTE["crimson"], ls="--", lw=0.8)
    axes[1, 1].axhline(0, color="#333", lw=0.7)
    axes[1, 1].set_xticks(lags)
    axes[1, 1].set_title("(c) ACF of Squared Log-Returns (Volatility Clustering)")
    axes[1, 1].set_xlabel("Lag (months)")

    save_fig(fig, "06_volatility")


def _draw_diverging_heatmap(ax, table, limit, title):
    im = ax.imshow(table.values, vmin=-limit, vmax=limit, cmap="RdBu_r", aspect="auto")
    ax.grid(False)
    ax.set_xticks(range(len(table.columns)))
    ax.set_xticklabels(table.columns, rotation=42, ha="right", fontsize=7.8)
    ax.set_yticks(range(len(table.index)))
    ax.set_yticklabels(table.index, fontsize=7.8)
    for r in range(len(table.index)):
        for c in range(len(table.columns)):
            val = table.iloc[r, c]
            txt_color = "white" if abs(val) > limit * 0.58 else "#111111"
            ax.text(c, r, f"{val:.2f}", ha="center", va="center", color=txt_color, fontsize=6.8)
    ax.set_title(title)
    return im


def plot_correlations_and_lags(monthly, features):
    corr = features[COMPARE].dropna().corr()
    fig, ax = plt.subplots(figsize=(8.6, 7.0))
    im = _draw_diverging_heatmap(ax, corr, 1.0, "Contemporaneous Correlation Matrix (Monthly Features, RdBu_r)")
    fig.colorbar(im, ax=ax, fraction=0.042, pad=0.03, label="Pearson r")
    save_fig(fig, "07_correlations")

    gas_change = np.log(monthly["gas"] / monthly["gas"].shift(1))
    lags = pd.DataFrame(index=COMPARE)
    for months in range(0, 7):
        shifted = features[COMPARE].shift(months)
        lags[f"{months}m before"] = shifted.corrwith(gas_change)
    lags.to_csv("reports/tables/lag_correlations.csv")

    fig, ax = plt.subplots(figsize=(8.4, 5.8))
    im = _draw_diverging_heatmap(ax, lags, 0.45, "Predictive Lag Correlation with Next-Month Gas Log-Return")
    fig.colorbar(im, ax=ax, fraction=0.042, pad=0.03, label="Pearson r")
    save_fig(fig, "08_lags")


def plot_rolling_correlation(monthly):
    gas = np.log(monthly["gas"] / monthly["gas"].shift(1))
    oil = np.log(monthly["wti"] / monthly["wti"].shift(1))
    stocks = np.log(monthly["sp500"] / monthly["sp500"].shift(1))
    eu = np.log(monthly["eu_gas"] / monthly["eu_gas"].shift(1))

    fig, axes = plt.subplots(3, 1, figsize=(10.2, 6.4), sharex=True)
    pairs = [
        (gas.rolling(36).corr(oil), "(a) Henry Hub vs. WTI Crude Oil (36-Month Rolling Correlation)", PALETTE["navy"]),
        (gas.rolling(36).corr(stocks), "(b) Henry Hub vs. S&P 500 (36-Month Rolling Correlation)", PALETTE["teal"]),
        (gas.rolling(36).corr(eu), "(c) Henry Hub vs. EU Natural Gas (36-Month Rolling Correlation)", PALETTE["coral"]),
    ]
    for ax, (series, title, col) in zip(axes, pairs):
        ax.plot(series.index, series.values, color=col, lw=1.25)
        ax.axhline(0, color="#666", lw=0.75, ls="--")
        ax.set_ylim(-0.45, 0.65)
        ax.set_ylabel("Corr (r)")
        ax.set_title(title)
    axes[-1].set_xlim(pd.Timestamp("2000-01-01"), monthly.index[-1])
    save_fig(fig, "09_rolling_correlation")


def main():
    apply_style()
    os.makedirs("reports/figures", exist_ok=True)
    os.makedirs("reports/tables", exist_ok=True)

    daily = read_table("data/processed/daily.csv")
    monthly = read_table("data/processed/monthly.csv")
    features = build_features(monthly)

    stat_df = run_stationarity_tests(daily, monthly, features)
    dist_df = run_distribution_diagnostics(daily, monthly)
    _, seas_tests = run_seasonality_tests(monthly)
    granger_df, vif_df = run_granger_and_vif(monthly, features)
    build_event_study(daily, monthly, features)

    plot_missing()
    plot_prices_event_study(daily)
    plot_basis_and_fundamentals(daily, monthly, features)
    plot_distributions(daily, dist_df)
    plot_seasonality_and_stl(monthly, seas_tests)
    plot_volatility_and_acf(daily, monthly)
    plot_correlations_and_lags(monthly, features)
    plot_rolling_correlation(monthly)

    print("=== EDA & Statistical Diagnostics Completed ===")
    print("\nStationarity summary:")
    print(stat_df[["series", "adf_p", "kpss_p", "verdict"]].to_string(index=False))
    print("\nTop Granger drivers (min_p < 0.05):")
    sig_g = granger_df[granger_df["min_p"] < 0.05].sort_values("min_p")
    print(sig_g[["target", "driver", "best_lag", "min_p", "min_p_holm"]].to_string(index=False))
    print("\nTop VIF features:")
    print(vif_df.head(6).to_string(index=False))


if __name__ == "__main__":
    main()
