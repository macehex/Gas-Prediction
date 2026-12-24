"""Rigorous statistical inference and evaluation utilities for time-series forecasting.

Implements:
- Point accuracy metrics: MAE, RMSE, sMAPE, Direction Accuracy
- Probabilistic metrics: Pinball Loss (Quantile Loss), Empirical Coverage, Interval Width
- Diebold-Mariano (1995) test with Newey-West HAC variance + Harvey-Leybourne-Newbold finite-sample correction
- Moving Block Bootstrap (Politis & Romano) confidence intervals for autocorrelated forecast errors
- Pesaran-Timmermann (1992) non-parametric test for directional predictability
- Holm-Bonferroni (1979) step-down multiple-testing p-value adjustment
"""

import numpy as np
from scipy import stats


def mae(y_true, y_pred):
    return float(np.mean(np.abs(np.asarray(y_true) - np.asarray(y_pred))))


def rmse(y_true, y_pred):
    return float(np.sqrt(np.mean((np.asarray(y_true) - np.asarray(y_pred)) ** 2)))


def smape(y_true, y_pred):
    yt = np.asarray(y_true, dtype=float)
    yp = np.asarray(y_pred, dtype=float)
    denom = np.abs(yt) + np.abs(yp)
    valid = denom > 0
    return float(100.0 * np.mean(2.0 * np.abs(yt[valid] - yp[valid]) / denom[valid]))


def pinball_loss(y_true, y_quantile, q):
    yt = np.asarray(y_true, dtype=float)
    yq = np.asarray(y_quantile, dtype=float)
    diff = yt - yq
    return float(np.mean(np.maximum(q * diff, (q - 1.0) * diff)))


def interval_coverage(y_true, y_low, y_high):
    yt = np.asarray(y_true, dtype=float)
    return float(np.mean((yt >= np.asarray(y_low)) & (yt <= np.asarray(y_high))))


def block_bootstrap_ci(diff_series, block_size=6, n_boot=10000, alpha=0.05, seed=42):
    """Moving Block Bootstrap CI for mean(diff_series), preserving autocorrelation up to `block_size`."""
    d = np.asarray(diff_series, dtype=float)
    n = len(d)
    if n == 0:
        return np.nan, np.nan
    b = min(block_size, n)
    n_blocks = int(np.ceil(n / b))
    rng = np.random.default_rng(seed)

    # Vectorized sampling of block start indices
    max_start = max(1, n - b + 1)
    starts = rng.integers(0, max_start, size=(n_boot, n_blocks))
    offsets = np.arange(b)
    # Build (n_boot, n_blocks * b) index matrix and truncate to n
    idx = (starts[:, :, None] + offsets[None, None, :]).reshape(n_boot, -1)[:, :n]
    means = d[idx].mean(axis=1)

    low = float(np.quantile(means, alpha / 2.0))
    high = float(np.quantile(means, 1.0 - alpha / 2.0))
    return low, high


def diebold_mariano_test(e_model, e_bench, loss="abs", h=1, max_lag=None):
    """Two-sided Diebold-Mariano test with Newey-West HAC variance and HLN (1997) adjustment.

    Positive DM statistic means `e_bench` has LARGER loss than `e_model` (i.e. model beats benchmark).
    Returns (dm_stat, p_value, mean_gain).
    """
    em = np.asarray(e_model, dtype=float)
    eb = np.asarray(e_bench, dtype=float)
    n = len(em)
    if n < 5:
        return np.nan, np.nan, np.nan

    if loss == "abs":
        d = np.abs(eb) - np.abs(em)
    elif loss == "sq":
        d = (eb ** 2) - (em ** 2)
    else:
        raise ValueError(f"Unknown loss: {loss}")

    d_mean = float(np.mean(d))
    d_centered = d - d_mean

    # Newey-West Bartlett-kernel HAC long-run variance
    if max_lag is None:
        max_lag = max(h - 1, int(np.floor(n ** (1.0 / 3.0))))
    gamma0 = float(np.dot(d_centered, d_centered) / n)
    var_d = gamma0
    for k in range(1, max_lag + 1):
        weight = 1.0 - k / (max_lag + 1.0)
        gamma_k = float(np.dot(d_centered[k:], d_centered[:-k]) / n)
        var_d += 2.0 * weight * gamma_k

    if var_d <= 1e-18:
        return 0.0, 1.0, d_mean

    dm_raw = d_mean / np.sqrt(var_d / n)
    # Harvey, Leybourne & Newbold (1997) small-sample adjustment using Student-t(n-1)
    hln_factor = np.sqrt((n + 1.0 - 2.0 * h + h * (h - 1.0) / n) / n)
    dm_stat = float(dm_raw * hln_factor)
    p_val = float(2.0 * stats.t.sf(np.abs(dm_stat), df=n - 1))
    return dm_stat, p_val, d_mean


def pesaran_timmermann_test(y_true_ret, y_pred_ret):
    """Pesaran-Timmermann (1992) test for directional market timing accuracy.

    Returns (accuracy, pt_stat, p_value_one_sided).
    """
    yt = np.asarray(y_true_ret, dtype=float)
    yp = np.asarray(y_pred_ret, dtype=float)
    valid = (yt != 0) & (yp != 0)
    yt, yp = yt[valid], yp[valid]
    n = len(yt)
    if n < 10:
        return np.nan, np.nan, np.nan

    sy = (yt > 0).astype(float)
    sp = (yp > 0).astype(float)

    py = float(sy.mean())
    pp = float(sp.mean())
    p_hat = float((sy == sp).mean())
    p_star = py * pp + (1.0 - py) * (1.0 - pp)

    var_p = p_star * (1.0 - p_star) / n
    var_p_star = (
        ((2.0 * py - 1.0) ** 2) * pp * (1.0 - pp) / n
        + ((2.0 * pp - 1.0) ** 2) * py * (1.0 - py) / n
        + 4.0 * py * pp * (1.0 - py) * (1.0 - pp) / (n ** 2)
    )
    denom = np.sqrt(max(var_p - var_p_star, 1e-12))
    pt_stat = float((p_hat - p_star) / denom)
    p_val = float(stats.norm.sf(pt_stat))  # one-sided: better than chance
    return p_hat, pt_stat, p_val


def holm_bonferroni(p_values):
    """Step-down Holm-Bonferroni multiple-testing correction. Preserves NaNs."""
    p = np.asarray(p_values, dtype=float)
    adjusted = np.full_like(p, np.nan)
    valid_idx = np.where(~np.isnan(p))[0]
    m = len(valid_idx)
    if m == 0:
        return adjusted

    valid_p = p[valid_idx]
    order = np.argsort(valid_p)
    sorted_p = valid_p[order]

    adj_sorted = np.empty(m, dtype=float)
    running_max = 0.0
    for i, pv in enumerate(sorted_p):
        val = min(1.0, (m - i) * pv)
        running_max = max(running_max, val)
        adj_sorted[i] = running_max

    adjusted[valid_idx[order]] = adj_sorted
    return adjusted
