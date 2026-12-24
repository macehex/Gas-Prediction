# Quickstart — Natural Gas Market Analytics & Forecasting

What moves Henry Hub natural gas prices, and can multi-source energy, futures, weather, and macroeconomic signals beat a random walk or NYMEX futures?

## Data Sources (100% Keyless & Reproducible)
- **FRED (18 series):** Henry Hub spot, EU gas, gas distribution IP, WTI/Brent, gasoline, interest rates, breakevens, CPI, unemployment, GDP, VIX, USD index
- **Yahoo Finance (9 series):** Front-month natural gas (`NG=F`) & WTI (`CL=F`) futures, 6 global stock indices, VIX cross-check
- **NOAA NCEI (3 series):** Contiguous U.S. Heating Degree Days (HDD), Cooling Degree Days (CDD), average temperature
- **EIA (optional):** Set `EIA_API_KEY` to enable additional spot cross-checks

## Run Locally
```bash
uv venv .venv
uv pip install --python .venv/Scripts/python.exe -r requirements.txt
.venv/Scripts/python.exe -m src.collect
.venv/Scripts/python.exe -m src.clean
.venv/Scripts/python.exe -m src.eda
.venv/Scripts/python.exe -m src.model
.venv/Scripts/python.exe -m pytest -v
.venv/Scripts/streamlit.exe run app.py
```
