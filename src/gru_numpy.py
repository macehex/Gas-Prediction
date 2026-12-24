"""Compact pure-NumPy GRU Sequence Regressor with exact BPTT, Huber Loss, Adam, and Numerical Gradient Check.

Designed for low-sample, heavy-tailed monthly financial time series with strong regularization.
"""

import numpy as np


def _sigmoid(x):
    return 1.0 / (1.0 + np.exp(-np.clip(x, -30.0, 30.0)))


def huber_loss_and_grad(y_pred, y_true, delta=0.15):
    """Mean Huber loss and dL/dy_pred."""
    err = y_pred - y_true
    abs_err = np.abs(err)
    quad = abs_err <= delta
    loss = np.where(quad, 0.5 * err ** 2, delta * (abs_err - 0.5 * delta)).mean()
    grad = np.where(quad, err, delta * np.sign(err)) / len(y_true)
    return float(loss), grad


class NumPyGRURegressor:
    """Single-layer GRU -> Linear readout trained via BPTT + Huber Loss + AdamW-style weight decay."""

    def __init__(
        self,
        input_dim,
        hidden_dim=16,
        lr=0.01,
        weight_decay=1e-2,
        huber_delta=0.15,
        clip_norm=1.0,
        epochs=60,
        batch_size=32,
        seed=42,
    ):
        self.input_dim = int(input_dim)
        self.hidden_dim = int(hidden_dim)
        self.lr = float(lr)
        self.weight_decay = float(weight_decay)
        self.huber_delta = float(huber_delta)
        self.clip_norm = float(clip_norm)
        self.epochs = int(epochs)
        self.batch_size = int(batch_size)
        self.seed = int(seed)
        self._init_params()

    def _init_params(self):
        rng = np.random.default_rng(self.seed)
        H, D = self.hidden_dim, self.input_dim
        lim_gru = np.sqrt(6.0 / ((H + D) + H))
        lim_out = np.sqrt(6.0 / (H + 1))

        self.params = {
            "W_z": rng.uniform(-lim_gru, lim_gru, (H + D, H)),
            "b_z": np.zeros((1, H)),
            "W_r": rng.uniform(-lim_gru, lim_gru, (H + D, H)),
            "b_r": np.zeros((1, H)),
            "W_h": rng.uniform(-lim_gru, lim_gru, (H + D, H)),
            "b_h": np.zeros((1, H)),
            "W_out": rng.uniform(-lim_out, lim_out, (H, 1)),
            "b_out": np.zeros((1, 1)),
        }

    def num_parameters(self):
        return sum(p.size for p in self.params.values())

    def forward(self, X):
        """Forward pass for X of shape (B, T, D). Returns (y_pred (B,), cache)."""
        B, T, D = X.shape
        H = self.hidden_dim
        p = self.params

        h_prev = np.zeros((B, H))
        steps = []

        for t in range(T):
            x_t = X[:, t, :]
            u_t = np.concatenate([h_prev, x_t], axis=1)
            z_t = _sigmoid(u_t @ p["W_z"] + p["b_z"])
            r_t = _sigmoid(u_t @ p["W_r"] + p["b_r"])
            rh_t = r_t * h_prev
            v_t = np.concatenate([rh_t, x_t], axis=1)
            h_tilde = np.tanh(v_t @ p["W_h"] + p["b_h"])
            h_t = (1.0 - z_t) * h_prev + z_t * h_tilde

            steps.append((x_t, h_prev, u_t, z_t, r_t, v_t, h_tilde, h_t))
            h_prev = h_t

        y_pred = (h_prev @ p["W_out"] + p["b_out"]).ravel()
        return y_pred, {"X": X, "steps": steps, "h_last": h_prev}

    def backward(self, d_y_pred, cache):
        """Exact Backpropagation Through Time (BPTT). Returns (grads_dict, dX)."""
        X = cache["X"]
        steps = cache["steps"]
        h_last = cache["h_last"]
        B, T, D = X.shape
        H = self.hidden_dim
        p = self.params

        grads = {k: np.zeros_like(v) for k, v in p.items()}
        dX = np.zeros_like(X)

        dy = d_y_pred.reshape(B, 1)
        grads["W_out"] = h_last.T @ dy
        grads["b_out"] = dy.sum(axis=0, keepdims=True)
        dh_next = dy @ p["W_out"].T

        for t in range(T - 1, -1, -1):
            x_t, h_prev, u_t, z_t, r_t, v_t, h_tilde, h_t = steps[t]

            dh_tilde = dh_next * z_t
            dz_t = dh_next * (h_tilde - h_prev)
            dh_prev_highway = dh_next * (1.0 - z_t)

            da_h = dh_tilde * (1.0 - h_tilde ** 2)
            grads["W_h"] += v_t.T @ da_h
            grads["b_h"] += da_h.sum(axis=0, keepdims=True)
            dv_t = da_h @ p["W_h"].T
            drh_t = dv_t[:, :H]
            dx_h = dv_t[:, H:]

            dr_t = drh_t * h_prev
            dh_prev_cand = drh_t * r_t

            da_z = dz_t * z_t * (1.0 - z_t)
            da_r = dr_t * r_t * (1.0 - r_t)

            grads["W_z"] += u_t.T @ da_z
            grads["b_z"] += da_z.sum(axis=0, keepdims=True)
            grads["W_r"] += u_t.T @ da_r
            grads["b_r"] += da_r.sum(axis=0, keepdims=True)

            du_t = da_z @ p["W_z"].T + da_r @ p["W_r"].T
            dh_prev_gates = du_t[:, :H]
            dx_gates = du_t[:, H:]

            dh_next = dh_prev_highway + dh_prev_cand + dh_prev_gates
            dX[:, t, :] = dx_h + dx_gates

        return grads, dX

    def _clip_grads(self, grads):
        sq_norm = sum(float(np.sum(g ** 2)) for g in grads.values())
        norm = np.sqrt(sq_norm)
        if norm > self.clip_norm:
            scale = self.clip_norm / (norm + 1e-8)
            for k in grads:
                grads[k] = grads[k] * scale

    def fit(self, X_seq, y, val_split=0.15, patience=10):
        """Train with Adam + L2 weight decay + validation early stopping."""
        self._init_params()
        X_seq = np.asarray(X_seq, dtype=float)
        y = np.asarray(y, dtype=float).ravel()
        n = len(y)

        # Chronological validation tail for early stopping (never random shuffle across time)
        n_val = max(6, int(n * val_split)) if n >= 30 else 0
        if n_val > 0:
            X_tr, y_tr = X_seq[:-n_val], y[:-n_val]
            X_va, y_va = X_seq[-n_val:], y[-n_val:]
        else:
            X_tr, y_tr = X_seq, y
            X_va, y_va = None, None

        m = {k: np.zeros_like(v) for k, v in self.params.items()}
        v = {k: np.zeros_like(v_p) for k, v_p in self.params.items()}
        beta1, beta2, eps = 0.9, 0.999, 1e-8
        step = 0

        rng = np.random.default_rng(self.seed)
        best_val = np.inf
        best_params = {k: val.copy() for k, val in self.params.items()}
        wait = 0
        history = {"train_loss": [], "val_loss": []}

        for _ in range(self.epochs):
            idx = rng.permutation(len(y_tr))
            epoch_losses = []
            for start in range(0, len(y_tr), self.batch_size):
                b_idx = idx[start:start + self.batch_size]
                xb, yb = X_tr[b_idx], y_tr[b_idx]
                y_pred, cache = self.forward(xb)
                loss, dy = huber_loss_and_grad(y_pred, yb, self.huber_delta)
                grads, _ = self.backward(dy, cache)

                # L2 weight decay on weight matrices only
                for k in grads:
                    if k.startswith("W_"):
                        grads[k] += self.weight_decay * self.params[k]

                self._clip_grads(grads)

                step += 1
                for k in self.params:
                    m[k] = beta1 * m[k] + (1.0 - beta1) * grads[k]
                    v[k] = beta2 * v[k] + (1.0 - beta2) * (grads[k] ** 2)
                    m_hat = m[k] / (1.0 - beta1 ** step)
                    v_hat = v[k] / (1.0 - beta2 ** step)
                    self.params[k] -= self.lr * m_hat / (np.sqrt(v_hat) + eps)

                epoch_losses.append(loss)

            tr_loss = float(np.mean(epoch_losses))
            history["train_loss"].append(tr_loss)

            if X_va is not None:
                va_pred, _ = self.forward(X_va)
                va_loss, _ = huber_loss_and_grad(va_pred, y_va, self.huber_delta)
                history["val_loss"].append(va_loss)
                if va_loss < best_val - 1e-6:
                    best_val = va_loss
                    best_params = {k: val.copy() for k, val in self.params.items()}
                    wait = 0
                else:
                    wait += 1
                    if wait >= patience:
                        break
            else:
                best_params = {k: val.copy() for k, val in self.params.items()}

        self.params = best_params
        self.history_ = history
        return self

    def predict(self, X_seq):
        y_pred, _ = self.forward(np.asarray(X_seq, dtype=float))
        return y_pred


def run_gradient_check(eps=1e-5, seed=123):
    """Verify analytical BPTT gradients against central finite differences for all tensors."""
    rng = np.random.default_rng(seed)
    B, T, D, H = 3, 4, 5, 4
    X = rng.normal(size=(B, T, D))
    y = rng.normal(size=(B,))

    model = NumPyGRURegressor(input_dim=D, hidden_dim=H, huber_delta=0.5, seed=seed)
    y_pred, cache = model.forward(X)
    _, dy = huber_loss_and_grad(y_pred, y, delta=0.5)
    grads, dX = model.backward(dy, cache)

    errors = {}

    # Check all parameter tensors
    for name, param in model.params.items():
        num_grad = np.zeros_like(param)
        it = np.nditer(param, flags=["multi_index"], op_flags=["readwrite"])
        while not it.finished:
            idx = it.multi_index
            orig = param[idx]
            param[idx] = orig + eps
            lp, _ = huber_loss_and_grad(model.forward(X)[0], y, delta=0.5)
            param[idx] = orig - eps
            lm, _ = huber_loss_and_grad(model.forward(X)[0], y, delta=0.5)
            param[idx] = orig
            num_grad[idx] = (lp - lm) / (2.0 * eps)
            it.iternext()
        ana = grads[name]
        rel_err = np.linalg.norm(ana - num_grad) / (np.linalg.norm(ana) + np.linalg.norm(num_grad) + 1e-12)
        errors[name] = float(rel_err)

    # Check input tensor X
    num_dX = np.zeros_like(X)
    it = np.nditer(X, flags=["multi_index"], op_flags=["readwrite"])
    while not it.finished:
        idx = it.multi_index
        orig = X[idx]
        X[idx] = orig + eps
        lp, _ = huber_loss_and_grad(model.forward(X)[0], y, delta=0.5)
        X[idx] = orig - eps
        lm, _ = huber_loss_and_grad(model.forward(X)[0], y, delta=0.5)
        X[idx] = orig
        num_dX[idx] = (lp - lm) / (2.0 * eps)
        it.iternext()
    errors["input_X"] = float(
        np.linalg.norm(dX - num_dX) / (np.linalg.norm(dX) + np.linalg.norm(num_dX) + 1e-12)
    )
    return errors
