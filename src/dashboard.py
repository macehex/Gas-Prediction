"""Small dashboard for the gas price project.

Run:  uv run --with streamlit --with pandas --with scikit-learn streamlit run dashboard.py
"""

import io
import subprocess
from pathlib import Path

import numpy as np
import pandas as pd
import streamlit as st
from sklearn.linear_model import ElasticNet
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import StandardScaler

# the version of the results that the report uses
REPORT_COMMIT = "215f3eb"
FRED = "https://fred.stlouisfed.org/graph/fredgraph.csv?id="
SERIES = {"Natural gas": "DHHNGSP", "WTI oil": "DCOILWTICO", "Brent oil": "DCOILBRENTEU"}


@st.cache_data(ttl=3600)
def load_prices():
    columns = {}
    for name, code in SERIES.items():
        table = pd.read_csv(FRED + code, index_col=0, parse_dates=True, na_values=".")
        columns[name] = table.iloc[:, 0]
    return pd.DataFrame(columns).sort_index()


def load_backtest():
    text = subprocess.check_output(
        ["git", "show", REPORT_COMMIT + ":reports/tables/backtest.csv"],
        cwd=Path(__file__).parent,
        text=True,
    )
    return pd.read_csv(io.StringIO(text))


def forecast_next_month(daily):
    """The report's best model: linear (ElasticNet) with gas and oil inputs."""
    monthly = daily.resample("ME").last()
    gas = monthly["Natural gas"]
    month_mean = daily["Natural gas"].resample("ME").mean()
    volatility = daily["Natural gas"].dropna().pct_change().resample("ME").std()

    x = pd.DataFrame(index=monthly.index)
    for months in (1, 3, 12):
        x[f"gas_{months}m"] = gas / gas.shift(months) - 1
    x["gas_vs_year"] = gas / gas.rolling(12).mean() - 1
    x["gas_vs_month"] = gas / month_mean - 1
    x["volatility"] = volatility
    angle = 2 * np.pi * monthly.index.month / 12
    x["sin"] = np.sin(angle)
    x["cos"] = np.cos(angle)
    for name in ("WTI oil", "Brent oil"):
        for months in (1, 3):
            x[f"{name}_{months}m"] = monthly[name] / monthly[name].shift(months) - 1

    # use finished months only
    finished = x.index < pd.Timestamp.today().normalize()
    x, gas = x[finished], gas[finished]
    target = gas.shift(-1) / gas - 1

    # the report trains from February 2003, when all of its inputs exist
    train = x.notna().all(axis=1) & target.notna() & (x.index >= "2003-02-01")
    model = make_pipeline(StandardScaler(), ElasticNet(alpha=0.02, l1_ratio=0.5))
    model.fit(x[train], target[train])

    latest = x.dropna().iloc[[-1]]
    month = latest.index[0]
    change = model.predict(latest)[0]
    return month, gas[month], gas[month] * (1 + change)


st.set_page_config(page_title="Natural gas prices", layout="wide")
st.title("Natural gas prices")

try:
    daily = load_prices()
except Exception as error:
    st.error(f"Could not download prices from FRED: {error}")
    st.stop()

gas = daily["Natural gas"].dropna()
month, price, predicted = forecast_next_month(daily)
next_month = month + pd.offsets.MonthEnd(1)

left, middle, right = st.columns(3)
left.metric(f"Latest price ({gas.index[-1]:%d %b %Y})", f"${gas.iloc[-1]:.2f}")
middle.metric(f"End of {month:%B %Y}", f"${price:.2f}")
right.metric(f"Forecast for end of {next_month:%B %Y}", f"${predicted:.2f}", f"{predicted / price - 1:+.1%}")
st.caption(
    "Prices are Henry Hub, $ per million BTU. In testing, this forecast was "
    "not clearly better than assuming the price stays the same."
)

st.subheader("Price history")
name = st.selectbox("Series", list(SERIES))
series = daily[name].dropna()
first, last = series.index[0].year, series.index[-1].year
start, end = st.slider("Years", first, last, (max(first, last - 10), last))
st.line_chart(series[str(start) : str(end)])

st.subheader("How the models did (from the report)")
try:
    results = load_backtest()
except (OSError, subprocess.CalledProcessError):
    st.warning(f"Could not read the results from git commit {REPORT_COMMIT}.")
else:
    models = results[results["model"] != "no_change"]
    baseline = results.loc[results["model"] == "no_change", "mae"].iloc[0]
    st.write(f"Average miss (MAE) in dollars. Lower is better. No change: {baseline:.3f}")
    st.bar_chart(models.pivot(index="features", columns="model", values="mae"), stack=False)
    st.dataframe(results.round(3), hide_index=True)
