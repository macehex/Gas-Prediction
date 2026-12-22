"""Predict the gas price at the next month end, using only earlier months."""

import numpy as np
import pandas as pd
from sklearn.ensemble import GradientBoostingRegressor, RandomForestRegressor
from sklearn.linear_model import ElasticNet
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import StandardScaler

from src.features import GROUPS, build_features

TEST_START = "2012-01-31"


def make_data():
    monthly = pd.read_csv("data/processed/monthly.csv", index_col="date", parse_dates=True)
    data = build_features(monthly)

    data["price"] = monthly["gas"]
    data["next_price"] = monthly["gas"].shift(-1)
    data["target"] = data["next_price"] / data["price"] - 1
    data["target_month"] = data.index + pd.offsets.MonthEnd(1)

    return data.dropna()


def make_models():
    linear = make_pipeline(StandardScaler(), ElasticNet(alpha=0.02, l1_ratio=0.5))
    forest = RandomForestRegressor(n_estimators=100, max_depth=4, random_state=42, n_jobs=-1)
    boosting = GradientBoostingRegressor(n_estimators=60, max_depth=3, learning_rate=0.05, random_state=42)

    models = {}
    models["linear"] = linear
    models["random_forest"] = forest
    models["gradient_boosting"] = boosting
    return models


def backtest(model, data, columns):
    """Go month by month. Train on the past, then predict one month."""
    test_months = data[data["target_month"] >= TEST_START]
    first_test_row = len(data) - len(test_months)

    predictions = []

    for i in range(first_test_row, len(data)):
        past = data.iloc[:i]
        now = data.iloc[i:i + 1]

        model.fit(past[columns], past["target"])
        prediction = model.predict(now[columns])
        predictions.append(prediction[0])

    return pd.Series(predictions, index=test_months.index)


def confidence_interval(gain):
    """Bootstrap using blocks of 6 months, because months next to each other are related."""
    random = np.random.default_rng(42)
    blocks = len(gain) // 6
    starts = random.integers(0, len(gain) - 5, size=(5000, blocks))

    means = []

    for row in starts:
        sample = []

        for start in row:
            sample.extend(gain[start:start + 6])

        means.append(np.mean(sample))

    low = np.quantile(means, 0.025)
    high = np.quantile(means, 0.975)
    return low, high


def score(data, predicted):
    rows = data.loc[predicted.index]

    predicted_price = rows["price"] * (1 + predicted)
    error = (predicted_price - rows["next_price"]).to_numpy()
    no_change_error = (rows["price"] - rows["next_price"]).to_numpy()

    # positive means the model was closer than "no change"
    gain = np.abs(no_change_error) - np.abs(error)
    low, high = confidence_interval(gain)

    # how often up or down was right
    moved = predicted != 0
    accuracy = np.nan

    if moved.any():
        same_direction = np.sign(predicted[moved]) == np.sign(rows["target"][moved])
        accuracy = same_direction.mean()

    result = {}
    result["rmse"] = np.sqrt(np.mean(error ** 2))
    result["mae"] = np.abs(error).mean()
    result["direction_accuracy"] = accuracy
    result["mae_gain_vs_no_change"] = gain.mean()
    result["gain_ci_low"] = low
    result["gain_ci_high"] = high
    result["months"] = len(gain)
    return result


def main():
    data = make_data()

    feature_sets = {}
    feature_sets["gas only"] = GROUPS["gas"]
    feature_sets["gas + oil"] = GROUPS["gas"] + GROUPS["oil"]
    feature_sets["gas + economy"] = GROUPS["gas"] + GROUPS["economy"]
    feature_sets["gas + stocks"] = GROUPS["gas"] + GROUPS["stocks"]
    feature_sets["everything"] = GROUPS["gas"] + GROUPS["oil"] + GROUPS["economy"] + GROUPS["stocks"]

    results = []

    # baseline: the price stays the same
    test_months = data[data["target_month"] >= TEST_START]
    zero = pd.Series(0.0, index=test_months.index)

    row = {"features": "-", "model": "no_change"}
    row.update(score(data, zero))
    results.append(row)

    for set_name, columns in feature_sets.items():
        for model_name, model in make_models().items():
            predicted = backtest(model, data, columns)

            row = {"features": set_name, "model": model_name}
            row.update(score(data, predicted))
            results.append(row)

            print("finished", set_name, "/", model_name)

    table = pd.DataFrame(results)
    table.to_csv("reports/tables/backtest.csv", index=False)

    print(len(data), "months from", data.index[0].date(), "to", data.index[-1].date())
    print(table.round(3).to_string(index=False))


if __name__ == "__main__":
    main()
