"""Unified publication-grade matplotlib styling and vector figure saving."""

import os
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

PALETTE = {
    "navy": "#1B365D",
    "teal": "#008080",
    "coral": "#D95F02",
    "amber": "#E69F00",
    "slate": "#5B6C7D",
    "crimson": "#B22222",
    "green": "#2E8B57",
    "purple": "#7570B3",
    "light_gray": "#E5E8EC",
    "dark_gray": "#2C3E50",
}


def apply_style():
    plt.rcParams.update({
        "figure.facecolor": "white",
        "axes.facecolor": "white",
        "axes.edgecolor": "#CCCCCC",
        "axes.linewidth": 0.8,
        "axes.spines.top": False,
        "axes.spines.right": False,
        "axes.grid": True,
        "grid.color": "#D5DBE0",
        "grid.linestyle": "--",
        "grid.linewidth": 0.6,
        "grid.alpha": 0.6,
        "font.family": "sans-serif",
        "font.sans-serif": ["DejaVu Sans", "Arial", "Helvetica"],
        "font.size": 9.5,
        "axes.titlesize": 11,
        "axes.titleweight": "bold",
        "axes.titlepad": 8,
        "axes.labelsize": 9.5,
        "axes.labelcolor": "#222222",
        "xtick.labelsize": 8.5,
        "ytick.labelsize": 8.5,
        "xtick.color": "#333333",
        "ytick.color": "#333333",
        "legend.fontsize": 8.5,
        "legend.frameon": False,
        "savefig.dpi": 240,
        "savefig.bbox": "tight",
        "svg.fonttype": "none",
    })


def save_fig(fig, name, directory="reports/figures"):
    os.makedirs(directory, exist_ok=True)
    fig.tight_layout()
    fig.savefig(os.path.join(directory, f"{name}.svg"), format="svg", bbox_inches="tight")
    fig.savefig(os.path.join(directory, f"{name}.png"), format="png", dpi=220, bbox_inches="tight")
    plt.close(fig)
