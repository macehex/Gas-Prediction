"""Deep-dive experimental analyses to power Chapter 5 & Chapter 6:
1. Year-by-year MAE & directional accuracy breakdown (2012-2026, 15 individual years)
2. Worst-case error autopsy (Top 10 largest forecast errors with market context)
3. Training window & hyperparameter sweep (Expanding vs Rolling 60/84/120m; ElasticNet alpha; GRU seq_len & convergence)
4. Calendar-month outperformance analysis (Jan-Dec win rates & MAE ratios vs No-Change)
5. Relative RMSE/MAE comparison per paradigm & procurement risk simulation
"""

import os
import warnings

import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from sklearn.linear_model import ElasticNet, HuberRegressor
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import StandardScaler

from src.evaluate import diebold_mariano_test, mae, rmse
from src.features import FEATURE_SETS
from src.gru_numpy import NumPyGRURegressor
from src.model import TEST_START, make_dataset
from src.plot_style import PALETTE, apply_style, save_fig

warnings.filterwarnings("ignore")
SEED = 42


def run_yearly_breakdown(wf):
    """Compute MAE for every test year (2012-2026) across key models."""
    wf = wf.copy()
    wf["year"] = wf["target_month"].dt.year
    models = ["no_change", "market_futures", "elastic_net", "huber_linear", "sarimax", "lightgbm_huber", "numpy_gru", "ensemble_top3"]
    rows = []
    for yr, grp in wf.groupby("year"):
        yt = grp["actual_price"].to_numpy()
        rec = {
            "year": int(yr),
            "months": int(len(grp)),
            "mean_price": float(yt.mean()),
            "max_price": float(yt.max()),
        }
        for m in models:
            rec[f"{m}_mae"] = mae(yt, grp[m].to_numpy())
        # Identify best ML model (excluding baselines)
        ml_list = ["elastic_net", "huber_linear", "sarimax", "lightgbm_huber", "numpy_gru", "ensemble_top3"]
        rec["best_ml"] = min(ml_list, key=lambda x: rec[f"{x}_mae"])
        rec["ml_beats_nc"] = rec["elastic_net_mae"] < rec["no_change_mae"]
        rows.append(rec)
    df = pd.DataFrame(rows)
    df.to_csv("reports/tables/yearly_breakdown.csv", index=False)
    return df


def run_worst_error_autopsy(wf, data_eom):
    """Identify Top 10 largest absolute error months for ElasticNet and compare across baselines."""
    df = wf.copy()
    df["err_nc"] = df["no_change"] - df["actual_price"]
    df["err_fut"] = df["market_futures"] - df["actual_price"]
    df["err_enet"] = df["elastic_net"] - df["actual_price"]
    df["err_huber"] = df["huber_linear"] - df["actual_price"]
    df["abs_err_enet"] = df["err_enet"].abs()
    df["abs_err_nc"] = df["err_nc"].abs()
    df["saved_vs_nc"] = df["abs_err_nc"] - df["abs_err_enet"]
    df["actual_pct_chg"] = (df["actual_price"] / df["cur_price"] - 1.0) * 100.0

    # Merge futures_basis from data_eom
    basis_map = data_eom["futures_basis"].to_dict()
    df["futures_basis"] = df["feature_month"].map(basis_map)

    top10 = df.sort_values("abs_err_enet", ascending=False).head(10).copy()
    cols = [
        "target_month", "cur_price", "actual_price", "actual_pct_chg", "futures_basis",
        "no_change", "market_futures", "elastic_net", "huber_linear",
        "abs_err_nc", "abs_err_enet", "saved_vs_nc",
    ]
    top10[cols].to_csv("reports/tables/worst_errors_top10.csv", index=False)
    return top10[cols]


def run_window_and_hyperparam_sweep(data_eom):
    """Sweep (a) expanding vs rolling training windows, (b) ElasticNet alpha, (c) GRU seq_len."""
    test_mask = data_eom["target_month"] >= TEST_START
    first_idx = int(np.where(test_mask)[0][0])
    p_cur = data_eom["price"].iloc[first_idx:].to_numpy()
    p_next = data_eom["next_price"].iloc[first_idx:].to_numpy()
    e_nc = p_cur - p_next

    # (a) Window strategy sweep on ElasticNet (all_features) & Huber (gas_futures)
    win_rows = []
    for mlabel, cols, factory in [
        ("ElasticNet (all)", FEATURE_SETS["all_features"], lambda: make_pipeline(StandardScaler(), ElasticNet(alpha=0.015, l1_ratio=0.5, max_iter=3000, random_state=SEED))),
        ("Huber (gas+fut)", FEATURE_SETS["gas_futures"], lambda: make_pipeline(StandardScaler(), HuberRegressor(epsilon=1.35, alpha=10.0, max_iter=500))),
    ]:
        X_all = data_eom[cols].to_numpy(dtype=float)
        y_all = data_eom["target"].to_numpy(dtype=float)
        for wname, win_len in [("Expanding (all past)", None), ("Rolling 120m (10y)", 120), ("Rolling 84m (7y)", 84), ("Rolling 60m (5y)", 60)]:
            preds = []
            for i in range(first_idx, len(data_eom)):
                lo = 0 if win_len is None else max(0, i - win_len)
                m = factory()
                m.fit(X_all[lo:i], y_all[lo:i])
                preds.append(float(np.clip(m.predict(X_all[i:i + 1])[0], -0.75, 0.75)))
            p_hat = p_cur * np.exp(np.asarray(preds))
            dm_s, dm_p, gain = diebold_mariano_test(p_hat - p_next, e_nc, loss="abs")
            win_rows.append({
                "model": mlabel, "window": wname,
                "mae": mae(p_next, p_hat), "rmse": rmse(p_next, p_hat),
                "mae_gain": gain, "dm_p": dm_p,
            })
    win_df = pd.DataFrame(win_rows)
    win_df.to_csv("reports/tables/window_sensitivity.csv", index=False)

    # (b) ElasticNet alpha sweep (all_features, expanding)
    alpha_rows = []
    X_all = data_eom[FEATURE_SETS["all_features"]].to_numpy(dtype=float)
    y_all = data_eom["target"].to_numpy(dtype=float)
    for alpha in [0.001, 0.005, 0.010, 0.015, 0.025, 0.040, 0.060, 0.100]:
        preds = []
        nnz_list = []
        for i in range(first_idx, len(data_eom)):
            m = make_pipeline(StandardScaler(), ElasticNet(alpha=alpha, l1_ratio=0.5, max_iter=3000, random_state=SEED))
            m.fit(X_all[:i], y_all[:i])
            preds.append(float(np.clip(m.predict(X_all[i:i + 1])[0], -0.75, 0.75)))
            nnz_list.append(int(np.sum(np.abs(m.named_steps["elasticnet"].coef_) > 1e-6)))
        p_hat = p_cur * np.exp(np.asarray(preds))
        alpha_rows.append({
            "alpha": alpha,
            "avg_active_features": float(np.mean(nnz_list)),
            "mae": mae(p_next, p_hat),
            "rmse": rmse(p_next, p_hat),
            "mae_gain": float(np.mean(np.abs(e_nc)) - mae(p_next, p_hat)),
        })
    alpha_df = pd.DataFrame(alpha_rows)
    alpha_df.to_csv("reports/tables/elasticnet_alpha_sweep.csv", index=False)

    # (c) GRU seq_len sweep & convergence curve export
    cols_g = FEATURE_SETS["gas_futures"]
    Xg_raw = data_eom[cols_g].to_numpy(dtype=float)
    gru_rows = []
    best_hist = None
    for sl in [3, 6, 9, 12]:
        preds = []
        mod = None
        scaler = None
        last_fit = -999
        for i in range(first_idx, len(data_eom)):
            if mod is None or (i - last_fit) >= 12:
                scaler = StandardScaler()
                Xsc = scaler.fit_transform(Xg_raw[:i])
                Xs = np.asarray([Xsc[k - sl + 1:k + 1] for k in range(sl - 1, i)])
                ys = y_all[sl - 1:i]
                mod = NumPyGRURegressor(
                    input_dim=len(cols_g), hidden_dim=16, lr=0.008,
                    weight_decay=0.02, huber_delta=0.15, epochs=60, batch_size=32, seed=SEED,
                ).fit(Xs, ys, val_split=0.15, patience=12)
                last_fit = i
                if sl == 6:
                    best_hist = mod.history_
            Xw = scaler.transform(Xg_raw[i - sl + 1:i + 1])[None, :, :]
            preds.append(float(np.clip(mod.predict(Xw)[0], -0.75, 0.75)))
        p_hat = p_cur * np.exp(np.asarray(preds))
        gru_rows.append({
            "seq_len": sl,
            "mae": mae(p_next, p_hat),
            "rmse": rmse(p_next, p_hat),
            "mae_gain": float(np.mean(np.abs(e_nc)) - mae(p_next, p_hat)),
        })
    gru_df = pd.DataFrame(gru_rows)
    gru_df.to_csv("reports/tables/gru_seqlen_sweep.csv", index=False)

    if best_hist is not None:
        pd.DataFrame({
            "epoch": np.arange(1, len(best_hist["train_loss"]) + 1),
            "train_loss": best_hist["train_loss"],
            "val_loss": best_hist["val_loss"],
        }).to_csv("reports/tables/gru_convergence.csv", index=False)

    return win_df, alpha_df, gru_df, best_hist


def run_calendar_month_breakdown(wf):
    """Analyze MAE by calendar month (Jan-Dec) for No-Change vs Futures vs ElasticNet vs Huber."""
    df = wf.copy()
    df["cal_month"] = df["target_month"].dt.month
    rows = []
    for m in range(1, 13):
        grp = df[df["cal_month"] == m]
        yt = grp["actual_price"].to_numpy()
        rows.append({
            "month": m,
            "n": int(len(grp)),
            "no_change_mae": mae(yt, grp["no_change"].to_numpy()),
            "futures_mae": mae(yt, grp["market_futures"].to_numpy()),
            "elastic_net_mae": mae(yt, grp["elastic_net"].to_numpy()),
            "huber_mae": mae(yt, grp["huber_linear"].to_numpy()),
            "cqr_coverage_pct": float(100.0 * np.mean((yt >= grp["p10_cal"]) & (yt <= grp["p90_cal"]))),
        })
    out = pd.DataFrame(rows)
    out.to_csv("reports/tables/calendar_month_errors.csv", index=False)
    return out


# ---------------------------------------------------------------------------
# New Publication Vector Figures (17 -> 20)
# ---------------------------------------------------------------------------

def plot_yearly_heatmap(yr_df):
    cols = ["no_change_mae", "market_futures_mae", "elastic_net_mae", "huber_linear_mae", "sarimax_mae", "lightgbm_huber_mae", "numpy_gru_mae", "ensemble_top3_mae"]
    labels = ["No-Change", "Futures (NG=F)", "ElasticNet", "Huber", "SARIMAX", "LightGBM", "NumPy GRU", "Ensemble-3"]
    mat = yr_df[cols].to_numpy()
    # Normalize each row by No-Change MAE so < 1.0 = beats No-Change (blue), > 1.0 = worse (red)
    rel = mat / mat[:, [0]]

    fig, ax = plt.subplots(figsize=(9.8, 5.4))
    im = ax.imshow(rel, cmap="RdBu_r", vmin=0.70, vmax=1.30, aspect="auto")
    ax.grid(False)
    ax.set_xticks(range(len(labels)))
    ax.set_xticklabels(labels, rotation=25, ha="right", fontsize=8.4)
    ax.set_yticks(range(len(yr_df)))
    ax.set_yticklabels([str(y) for y in yr_df["year"]], fontsize=8.4)

    for r in range(mat.shape[0]):
        for c in range(mat.shape[1]):
            val = mat[r, c]
            rv = rel[r, c]
            tc = "white" if abs(rv - 1.0) > 0.16 else "#111111"
            ax.text(c, r, f"{val:.2f}", ha="center", va="center", color=tc, fontsize=7.5)

    fig.colorbar(im, ax=ax, fraction=0.035, pad=0.02, label="Relative MAE vs. No-Change (<1.0 = better)")
    ax.set_title("Year-by-Year Walk-Forward MAE ($/MMBtu, 2012–2026) — Color Scaled Relative to No-Change")
    save_fig(fig, "17_yearly_mae_heatmap")


def plot_hyperparam_and_convergence(alpha_df, win_df, best_hist):
    fig, axes = plt.subplots(1, 3, figsize=(12.2, 3.8), gridspec_kw={"wspace": 0.32})

    # (a) ElasticNet alpha sweep vs MAE and active features
    ax = axes[0]
    ax.plot(alpha_df["alpha"], alpha_df["mae"], marker="o", color=PALETTE["navy"], lw=1.6, label="Walk-Forward MAE")
    ax.axhline(0.4603, color=PALETTE["crimson"], ls="--", lw=1.0, label="No-Change ($0.460)")
    ax.set_xscale("log")
    ax.set_xlabel("Regularization Strength α (log)")
    ax.set_ylabel("MAE ($/MMBtu)")
    ax.set_title("(a) ElasticNet α & Sparsity Sweep", fontsize=9.8)
    ax2 = ax.twinx()
    ax2.spines["top"].set_visible(False)
    ax2.plot(alpha_df["alpha"], alpha_df["avg_active_features"], marker="s", color=PALETTE["teal"], ls=":", lw=1.2, label="Active Features")
    ax2.set_ylabel("Avg Active Features", color=PALETTE["teal"], fontsize=8.5)
    ax.legend(loc="upper right", fontsize=7.2)

    # (b) Expanding vs Rolling window comparison
    axb = axes[1]
    order = ["Expanding (all past)", "Rolling 120m (10y)", "Rolling 84m (7y)", "Rolling 60m (5y)"]
    short = ["Expanding", "Roll 10y", "Roll 7y", "Roll 5y"]
    en_sub = win_df[win_df["model"] == "ElasticNet (all)"].set_index("window").reindex(order)
    hu_sub = win_df[win_df["model"] == "Huber (gas+fut)"].set_index("window").reindex(order)
    x = np.arange(len(order))
    w = 0.34
    axb.bar(x - w / 2, en_sub["mae"], width=w, color=PALETTE["navy"], label="ElasticNet")
    axb.bar(x + w / 2, hu_sub["mae"], width=w, color=PALETTE["coral"], label="Huber")
    axb.axhline(0.4603, color=PALETTE["crimson"], ls="--", lw=1.0)
    axb.set_xticks(x)
    axb.set_xticklabels(short, fontsize=8.0)
    axb.set_ylim(0.40, 0.50)
    axb.set_ylabel("MAE ($/MMBtu)")
    axb.set_title("(b) Expanding vs. Rolling Window", fontsize=9.8)
    axb.legend(fontsize=7.6)

    # (c) NumPy GRU Huber Loss convergence
    axc = axes[2]
    if best_hist is not None:
        ep = np.arange(1, len(best_hist["train_loss"]) + 1)
        axc.plot(ep, best_hist["train_loss"], color=PALETTE["navy"], lw=1.5, label="Train Huber Loss")
        axc.plot(ep, best_hist["val_loss"], color=PALETTE["coral"], lw=1.5, ls="--", label="Val Huber Loss")
        best_ep = int(np.argmin(best_hist["val_loss"])) + 1
        axc.axvline(best_ep, color=PALETTE["green"], ls=":", lw=1.1, label=f"Best Epoch ({best_ep})")
    axc.set_xlabel("Epoch")
    axc.set_ylabel("Huber Loss")
    axc.set_title("(c) NumPy GRU Convergence (seq=6)", fontsize=9.8)
    axc.legend(fontsize=7.4)

    save_fig(fig, "18_hyperparam_and_gru")


def plot_calendar_and_relative_rmse(cal_df, bt_df):
    fig, axes = plt.subplots(1, 2, figsize=(11.4, 4.1), gridspec_kw={"wspace": 0.28})

    # (a) MAE by calendar month
    ax = axes[0]
    m_lbls = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    ax.axvspan(-0.5, 2.5, color=PALETTE["navy"], alpha=0.07)
    ax.axvspan(9.5, 11.5, color=PALETTE["navy"], alpha=0.07, label="Withdrawal (Nov–Mar)")
    x = np.arange(12)
    ax.plot(x, cal_df["no_change_mae"], marker="o", color=PALETTE["slate"], lw=1.4, ls="--", label="No-Change")
    ax.plot(x, cal_df["futures_mae"], marker="s", color=PALETTE["amber"], lw=1.5, label="Futures (NG=F)")
    ax.plot(x, cal_df["elastic_net_mae"], marker="^", color=PALETTE["navy"], lw=1.6, label="ElasticNet")
    ax.plot(x, cal_df["huber_mae"], marker="d", color=PALETTE["coral"], lw=1.3, alpha=0.85, label="Huber")
    ax.set_xticks(x)
    ax.set_xticklabels(m_lbls, fontsize=8.0)
    ax.set_ylabel("MAE ($/MMBtu)")
    ax.set_title("(a) Forecast MAE by Calendar Month (2012–2026)", fontsize=10.0)
    ax.legend(loc="upper center", ncol=2, fontsize=7.3)

    # (b) Relative RMSE & MAE ratio vs No-Change across all paradigms
    axb = axes[1]
    nc_row = bt_df[bt_df["model"] == "no_change"].iloc[0]
    sub = bt_df[bt_df["model"] != "no_change"].copy().sort_values("rmse")
    y = np.arange(len(sub))
    rel_rmse = sub["rmse"].values / nc_row["rmse"]
    rel_mae = sub["mae"].values / nc_row["mae"]
    h = 0.36
    axb.barh(y - h / 2, rel_rmse, height=h, color=PALETTE["navy"], alpha=0.88, label="RMSE / No-Change")
    axb.barh(y + h / 2, rel_mae, height=h, color=PALETTE["teal"], alpha=0.82, label="MAE / No-Change")
    axb.axvline(1.0, color=PALETTE["crimson"], ls="--", lw=1.1)
    for yi, rr in zip(y, rel_rmse):
        axb.text(rr + 0.004, yi - h / 2, f"{rr:.3f}", va="center", fontsize=7.0, color="#222")
    axb.set_yticks(y)
    axb.set_yticklabels(sub["model"], fontsize=8.0)
    axb.set_xlim(0.85, 1.07)
    axb.set_xlabel("Error Ratio vs. No-Change (< 1.0 = Improvement)")
    axb.set_title("(b) Relative RMSE & MAE Ratios Across Paradigms", fontsize=10.0)
    axb.legend(loc="lower right", fontsize=7.5)

    save_fig(fig, "19_calendar_and_relative_ratios")


def plot_module_dependency():
    """Generate clean module dependency DAG (inspired by HUST software engineering reports)."""
    apply_style()
    fig, ax = plt.subplots(figsize=(9.6, 3.5))
    ax.set_xlim(0, 1.0)
    ax.set_ylim(0, 0.45)
    ax.axis("off")

    from matplotlib.patches import FancyBboxPatch

    def node(x, y, w, h, txt, fc, ec):
        ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.012,rounding_size=0.015",
                                    facecolor=fc, edgecolor=ec, lw=1.3))
        ax.text(x + w / 2, y + h / 2, txt, ha="center", va="center", fontsize=8.1, fontweight="bold", color="#1E293B")

    def edge(x1, y1, x2, y2):
        ax.annotate("", xy=(x2, y2), xytext=(x1, y1),
                    arrowprops=dict(arrowstyle="-|>,head_length=0.5,head_width=0.28", color="#475569", lw=1.2))

    # Top: Entrypoints / consumers
    node(0.03, 0.32, 0.16, 0.09, "src/collect.py\n(FRED/Yahoo/NOAA)", "#F1F5F9", PALETTE["navy"])
    node(0.24, 0.32, 0.16, 0.09, "src/clean.py\n(Audit & PIT Lags)", "#F0FDFA", PALETTE["teal"])
    node(0.45, 0.32, 0.16, 0.09, "src/eda.py\n(Tests & Fig 01–09)", "#FFF7ED", PALETTE["coral"])
    node(0.66, 0.32, 0.15, 0.09, "src/model.py\n(WF & Fig 10–15)", "#EFF6FF", PALETTE["navy"])
    node(0.84, 0.32, 0.14, 0.09, "app.py\n(Streamlit 4-Tab)", "#F0FDF4", PALETTE["green"])

    # Middle: Deep analysis & tests
    node(0.64, 0.17, 0.19, 0.08, "src/deep_analysis.py\n(Yearly/Sweep/Fig 17–19)", "#F5F3FF", PALETTE["purple"])
    node(0.85, 0.17, 0.13, 0.08, "tests/ (43)\n(Pytest QA)", "#FEF2F2", PALETTE["crimson"])

    # Bottom: Shared core libraries (single-direction dependency foundation)
    node(0.14, 0.02, 0.18, 0.09, "src/features.py\n(41 Causal Features)", "#FEF3C7", PALETTE["amber"])
    node(0.37, 0.02, 0.18, 0.09, "src/evaluate.py\n(DM/Boot/PT/Holm)", "#E0F2FE", PALETTE["navy"])
    node(0.60, 0.02, 0.17, 0.09, "src/gru_numpy.py\n(Pure-NumPy BPTT)", "#FCE7F3", PALETTE["crimson"])
    node(0.81, 0.02, 0.16, 0.09, "src/plot_style.py\n(Vector SVG Theme)", "#F1F5F9", PALETTE["slate"])

    # Arrows (flow & imports)
    edge(0.20, 0.365, 0.235, 0.365)
    edge(0.41, 0.365, 0.445, 0.365)
    edge(0.53, 0.315, 0.26, 0.118)   # eda -> features
    edge(0.55, 0.315, 0.46, 0.118)   # eda -> evaluate
    edge(0.71, 0.315, 0.30, 0.118)   # model -> features
    edge(0.73, 0.315, 0.50, 0.118)   # model -> evaluate
    edge(0.74, 0.315, 0.68, 0.118)   # model -> gru_numpy
    edge(0.77, 0.315, 0.86, 0.118)   # model -> plot_style
    edge(0.73, 0.255, 0.73, 0.315)   # deep_analysis -> model
    edge(0.90, 0.315, 0.90, 0.258)   # tests -> app
    edge(0.88, 0.315, 0.32, 0.118)   # app -> features

    fig.savefig("docs/datascience report/figures/20_module_dependency.svg", format="svg", bbox_inches="tight")
    fig.savefig("reports/figures/20_module_dependency.svg", format="svg", bbox_inches="tight")
    fig.savefig("reports/figures/20_module_dependency.png", format="png", dpi=220, bbox_inches="tight")
    plt.close(fig)


def main():
    apply_style()
    os.makedirs("reports/tables", exist_ok=True)
    os.makedirs("reports/figures", exist_ok=True)

    data_eom, _ = make_dataset("data/processed/monthly.csv", target_type="eom")
    wf = pd.read_csv("reports/tables/walkforward_predictions.csv", parse_dates=["feature_month", "target_month"])
    bt = pd.read_csv("reports/tables/backtest.csv")

    print("1. Computing year-by-year breakdown (2012-2026)...")
    yr_df = run_yearly_breakdown(wf)
    print(yr_df[["year", "months", "no_change_mae", "market_futures_mae", "elastic_net_mae", "huber_linear_mae", "best_ml"]].round(3).to_string(index=False))

    print("\n2. Computing Top 10 worst-case error autopsy...")
    top10 = run_worst_error_autopsy(wf, data_eom)
    print(top10[["target_month", "cur_price", "actual_price", "futures_basis", "abs_err_nc", "abs_err_enet", "saved_vs_nc"]].round(3).to_string(index=False))

    print("\n3. Running window & hyperparameter sweeps (Rolling/Expanding, ElasticNet alpha, GRU seq_len)...")
    win_df, alpha_df, gru_df, best_hist = run_window_and_hyperparam_sweep(data_eom)
    print("\nWindow sensitivity:")
    print(win_df.round(4).to_string(index=False))
    print("\nElasticNet alpha sweep:")
    print(alpha_df.round(4).to_string(index=False))
    print("\nGRU seq_len sweep:")
    print(gru_df.round(4).to_string(index=False))

    print("\n4. Computing calendar-month breakdown...")
    cal_df = run_calendar_month_breakdown(wf)
    print(cal_df.round(3).to_string(index=False))

    print("\n5. Generating deep-dive vector figures (17 -> 20)...")
    plot_yearly_heatmap(yr_df)
    plot_hyperparam_and_convergence(alpha_df, win_df, best_hist)
    plot_calendar_and_relative_rmse(cal_df, bt)
    plot_module_dependency()
    print("Deep analysis complete!")


if __name__ == "__main__":
    main()
