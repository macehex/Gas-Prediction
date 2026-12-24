"""Generate crisp publication-grade SVG architecture and pipeline walkthrough diagrams for the Typst reports."""

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch

from src.plot_style import PALETTE, apply_style


def _box(ax, x, y, w, h, title, body, fc, ec, title_color="white"):
    patch = FancyBboxPatch(
        (x, y), w, h, boxstyle="round,pad=0.015,rounding_size=0.02",
        facecolor=fc, edgecolor=ec, linewidth=1.3,
    )
    ax.add_patch(patch)
    # Header strip
    hdr_h = h * 0.30
    hdr = FancyBboxPatch(
        (x, y + h - hdr_h), w, hdr_h, boxstyle="round,pad=0.015,rounding_size=0.02",
        facecolor=ec, edgecolor=ec, linewidth=1.0,
    )
    ax.add_patch(hdr)
    ax.text(x + w / 2, y + h - hdr_h / 2, title, ha="center", va="center",
            color=title_color, fontsize=8.8, fontweight="bold")
    ax.text(x + w / 2, y + (h - hdr_h) / 2, body, ha="center", va="center",
            color="#1E293B", fontsize=7.6, linespacing=1.35)


def _arrow(ax, x1, y1, x2, y2):
    ax.annotate(
        "", xy=(x2, y2), xytext=(x1, y1),
        arrowprops=dict(arrowstyle="-|>,head_length=0.55,head_width=0.32", color="#475569", lw=1.4),
    )


def make_architecture_diagram():
    apply_style()
    fig, ax = plt.subplots(figsize=(11.2, 4.4))
    ax.set_xlim(0, 1.0)
    ax.set_ylim(0, 0.56)
    ax.axis("off")

    # Layer 1: Sources
    _box(ax, 0.01, 0.31, 0.20, 0.21, "1. Raw Sources (APIs)",
         "FRED (18 series)\nYahoo Finance (9 series)\nNOAA NCEI (3 weather)\n370,660 raw rows\nSHA-256 manifest.json",
         "#F1F5F9", PALETTE["navy"])

    # Layer 2: Cleaning & Audit
    _box(ax, 0.26, 0.31, 0.20, 0.21, "2. Auditable Cleaning",
         "Row-level status audit\nPreserve WTI -$36.98\n4-pair cross-source check\nPoint-in-time lags (+1/+3m)\n40+ pytest QA checks",
         "#F0FDFA", PALETTE["teal"])

    # Layer 3: Shared Feature Store
    _box(ax, 0.51, 0.31, 0.21, 0.21, "3. Causal Feature Layer",
         "41 monthly features (5 groups)\nGas + Futures Basis (NG=F)\nNOAA HDD/CDD anomalies\nOil + Macro/Financial\nZero look-ahead verified",
         "#FFF7ED", PALETTE["coral"])

    # Layer 4: Multi-Paradigm Models
    _box(ax, 0.77, 0.31, 0.22, 0.21, "4. Walk-Forward Engine",
         "179-month expanding backtest\nSARIMAX + GARCH(1,1)-t\nHuber / ElasticNet / GBDT\nPure-NumPy GRU (BPTT)\nConformal Quantiles (P10-90)",
         "#EFF6FF", PALETTE["navy"])

    # Bottom Outputs
    _box(ax, 0.14, 0.03, 0.24, 0.19, "Statistical EDA & Diagnostics",
         "ADF/KPSS, STL, ARCH-LM\nGranger (Holm), VIF, Events\n15 publication SVG figures",
         "#F8FAFC", PALETTE["slate"])

    _box(ax, 0.43, 0.03, 0.25, 0.19, "Rigorous Inference & Audit",
         "Diebold-Mariano (HAC) + Holm\nMoving Block Bootstrap (6m)\nSHAP, Regime & Leakage checks",
         "#F8FAFC", PALETTE["purple"])

    _box(ax, 0.73, 0.03, 0.25, 0.19, "Product & Bilingual Reports",
         "4-tab Streamlit Dashboard\nWhat-If Scenario Simulator\nTypst PDF Reports (EN & VI)",
         "#F0FDF4", PALETTE["green"])

    # Arrows
    _arrow(ax, 0.205, 0.415, 0.245, 0.415)
    _arrow(ax, 0.465, 0.415, 0.505, 0.415)
    _arrow(ax, 0.725, 0.415, 0.765, 0.415)

    _arrow(ax, 0.355, 0.305, 0.26, 0.225)
    _arrow(ax, 0.615, 0.305, 0.30, 0.225)
    _arrow(ax, 0.85, 0.305, 0.56, 0.225)
    _arrow(ax, 0.88, 0.305, 0.86, 0.225)
    _arrow(ax, 0.685, 0.125, 0.725, 0.125)

    fig.savefig("docs/datascience report/system_architecture.svg", format="svg", bbox_inches="tight")
    fig.savefig("docs/datascience report/system_architecture.png", format="png", dpi=220, bbox_inches="tight")
    plt.close(fig)
    print("Saved system_architecture.svg/.png")


def make_whatif_case_study():
    import lightgbm as lgb
    import numpy as np
    import pandas as pd
    from sklearn.linear_model import HuberRegressor
    from sklearn.pipeline import make_pipeline
    from sklearn.preprocessing import StandardScaler
    from src.features import FEATURE_SETS, build_features
    from src.plot_style import save_fig

    apply_style()
    monthly = pd.read_csv("data/processed/monthly.csv", index_col="date", parse_dates=True)
    feats = build_features(monthly)
    cols = FEATURE_SETS["gas_futures"]
    df = feats[cols].copy()
    df["price"] = monthly["gas"]
    df["target"] = np.log(monthly["gas"].shift(-1) / monthly["gas"])
    train = df.dropna()

    huber = make_pipeline(StandardScaler(), HuberRegressor(epsilon=1.35, alpha=10.0, max_iter=500)).fit(train[cols], train["target"])
    q_mods = {}
    for q in (0.10, 0.50, 0.90):
        q_mods[q] = lgb.LGBMRegressor(
            objective="quantile", alpha=q, n_estimators=70, max_depth=3, num_leaves=7,
            learning_rate=0.04, min_child_samples=15, subsample=0.8, colsample_bytree=0.75,
            reg_lambda=5.0, random_state=42, verbose=-1, n_jobs=1,
        ).fit(train[cols], train["target"])

    base_x = feats[cols].ffill().iloc[-1].copy()
    base_p = float(monthly["gas"].dropna().iloc[-1])

    scenarios = [
        ("Baseline (Nov 2026 Actuals)", {}),
        ("Scenario A: Post-Freeze Reversion\n(Basis -20%, Prior Ret +30%)", {"futures_basis": -0.20, "gas_logret_1m": 0.30}),
        ("Scenario B: Tightening Contango\n(Basis +15%, Oil/Gas +20%)", {"futures_basis": 0.15, "oil_gas_log_ratio": 0.20}),
        ("Scenario C: High-Vol Mild Winter\n(Vol x1.8, Basis -10%)", {"futures_basis": -0.10, "vol_mult": 1.8}),
    ]

    rows = []
    for name, mods in scenarios:
        x = base_x.copy()
        for k, v in mods.items():
            if k == "vol_mult":
                x["gas_volatility"] = base_x["gas_volatility"] * v
            else:
                x[k] = base_x[k] + v
        Xdf = pd.DataFrame([x[cols]])
        ph = base_p * np.exp(float(np.clip(huber.predict(Xdf)[0], -0.75, 0.75)))
        p10 = base_p * np.exp(float(q_mods[0.10].predict(Xdf)[0]))
        p50 = base_p * np.exp(float(q_mods[0.50].predict(Xdf)[0]))
        p90 = base_p * np.exp(float(q_mods[0.90].predict(Xdf)[0]))
        rows.append({
            "scenario": name.replace("\n", " "),
            "short": name,
            "huber_usd": ph,
            "p10_usd": min(p10, p50),
            "p50_usd": p50,
            "p90_usd": max(p90, p50),
            "delta_vs_spot_pct": (ph / base_p - 1.0) * 100.0,
        })

    res = pd.DataFrame(rows)
    res.drop(columns=["short"]).to_csv("reports/tables/whatif_scenarios.csv", index=False)
    print(res[["scenario", "huber_usd", "p10_usd", "p50_usd", "p90_usd", "delta_vs_spot_pct"]].round(3).to_string(index=False))

    fig, ax = plt.subplots(figsize=(9.6, 3.8))
    y = np.arange(len(res))
    ax.axvline(base_p, color=PALETTE["slate"], ls="--", lw=1.2, label=f"Current Spot (${base_p:.2f})")
    for i, r in res.iterrows():
        ax.plot([r["p10_usd"], r["p90_usd"]], [i, i], color=PALETTE["teal"], lw=4.5, alpha=0.45, solid_capstyle="round",
                label="Quantile P10–P90 Band" if i == 0 else None)
        ax.scatter([r["huber_usd"]], [i], color=PALETTE["coral"], s=68, zorder=5,
                   label="Huber Point Forecast" if i == 0 else None)
        ax.scatter([r["p50_usd"]], [i], color=PALETTE["navy"], marker="D", s=40, zorder=5,
                   label="Quantile P50 Median" if i == 0 else None)
        lbl = f"${r['huber_usd']:.2f}  [${r['p10_usd']:.2f}, ${r['p90_usd']:.2f}]"
        ax.text(r["p90_usd"] + 0.08, i, lbl, va="center", fontsize=8.0, color="#222")
    ax.set_yticks(y)
    ax.set_yticklabels(res["short"], fontsize=8.2)
    ax.set_xlabel("Next-Month Henry Hub Price Forecast ($/MMBtu)")
    ax.set_title("Dashboard What-If Stress Test: December 2026 Forecast Scenarios")
    ax.set_xlim(1.85, 5.25)
    ax.legend(loc="lower right", fontsize=8.0)
    save_fig(fig, "16_whatif_case_study")


if __name__ == "__main__":
    make_architecture_diagram()
    make_whatif_case_study()
