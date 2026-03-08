#!/usr/bin/env python3
"""Generate reference visualizations for Gaussian primes and moat BFS behavior."""

from __future__ import annotations

import math
from collections import deque
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

try:
    from prototype import gaussian_primes_up_to  # type: ignore
except Exception:
    def _sieve(limit: int) -> list[bool]:
        if limit < 1:
            return [False] * (limit + 1)
        table = [True] * (limit + 1)
        table[0] = False
        table[1] = False
        for p in range(2, int(math.isqrt(limit)) + 1):
            if table[p]:
                table[p * p : limit + 1 : p] = [False] * (((limit - (p * p)) // p) + 1)
        return table

    def is_gaussian_prime(a: int, b: int, is_prime: list[bool]) -> bool:
        if a == 0 and b == 0:
            return False
        if a == 0 or b == 0:
            c = abs(a) if b == 0 else abs(b)
            return c < len(is_prime) and is_prime[c] and (c % 4 == 3)
        n = a * a + b * b
        return n < len(is_prime) and is_prime[n]

    def gaussian_primes_up_to(norm_bound: int) -> list[tuple[int, int]]:
        if norm_bound < 2:
            return []
        is_prime = _sieve(norm_bound)
        m = int(math.isqrt(norm_bound))
        out: list[tuple[int, int]] = []
        for a in range(0, m + 1):
            b_start = 1 if a == 0 else 0
            for b in range(b_start, m + 1):
                if a * a + b * b <= norm_bound and is_gaussian_prime(a, b, is_prime):
                    out.append((a, b))
        out.sort(key=lambda p: (p[0] * p[0] + p[1] * p[1], -p[0], p[1]))
        return out

try:
    import moat_bfs  # type: ignore  # optional dependency, fallback used if unavailable
except Exception:
    moat_bfs = None


def expand_to_full_plane(first_quadrant: list[tuple[int, int]]) -> list[tuple[int, int]]:
    points: set[tuple[int, int]] = set()
    for a, b in first_quadrant:
        if a == 0:
            points.add((0, b))
            points.add((0, -b))
        elif b == 0:
            points.add((a, 0))
            points.add((-a, 0))
        else:
            points.add((a, b))
            points.add((a, -b))
            points.add((-a, b))
            points.add((-a, -b))
    return sorted(points)


def bfs_reachable(points: list[tuple[int, int]], k: float, start: tuple[int, int] = (1, 1)) -> set[tuple[int, int]]:
    if start not in points:
        raise ValueError(f"start point {start} is not a Gaussian prime in the provided set")
    kk = k * k + 1e-12
    r = int(k)
    offsets = [(dx, dy) for dx in range(-r, r + 1) for dy in range(-r, r + 1) if dx * dx + dy * dy <= kk]
    points_set = set(points)

    seen: set[tuple[int, int]] = {start}
    q: deque[tuple[int, int]] = deque([start])

    while q:
        x, y = q.popleft()
        for dx, dy in offsets:
            nxt = (x + dx, y + dy)
            if nxt in points_set and nxt not in seen:
                seen.add(nxt)
                q.append(nxt)

    return seen


def _scatter_axes(ax: plt.Axes, xs: np.ndarray, ys: np.ndarray, **kwargs: object) -> None:
    ax.scatter(xs, ys, **kwargs)
    ax.axhline(0, color="black", linewidth=0.8, alpha=0.5)
    ax.axvline(0, color="black", linewidth=0.8, alpha=0.5)
    ax.set_aspect("equal", adjustable="box")
    ax.set_xlabel("Re")
    ax.set_ylabel("Im")


def main() -> None:
    repo_root = Path(__file__).resolve().parent.parent
    out_dir = repo_root / "validation" / "reference_plots"
    out_dir.mkdir(parents=True, exist_ok=True)

    norm_bound = 1000
    first_quadrant = gaussian_primes_up_to(norm_bound)
    all_primes = expand_to_full_plane(first_quadrant)
    points = np.array(all_primes, dtype=np.int32)
    xs = points[:, 0]
    ys = points[:, 1]
    norms = (xs * xs + ys * ys).astype(float)

    # Plot 1: all Gaussian primes colored by norm.
    fig1 = plt.figure(figsize=(12, 12))
    ax1 = fig1.add_subplot(1, 1, 1)
    sc = ax1.scatter(xs, ys, c=norms, cmap="viridis", s=16)
    ax1.axhline(0, color="black", linewidth=0.8, alpha=0.5)
    ax1.axvline(0, color="black", linewidth=0.8, alpha=0.5)
    ax1.set_aspect("equal", adjustable="box")
    ax1.set_xlabel("Re")
    ax1.set_ylabel("Im")
    ax1.set_title("Gaussian Primes (norm <= 1000)")
    fig1.colorbar(sc, ax=ax1, label="Norm")
    plot1_path = out_dir / "primes_norm_1000.png"
    fig1.savefig(plot1_path, dpi=150, bbox_inches="tight")
    plt.close(fig1)

    # Plot 2: reachable sets at three k values.
    bfs_norm_bound = 50_000
    first_quadrant_bfs = gaussian_primes_up_to(bfs_norm_bound)
    all_primes_bfs = expand_to_full_plane(first_quadrant_bfs)
    bfs_points = np.array(all_primes_bfs, dtype=np.int32)
    bfs_xs = bfs_points[:, 0]
    bfs_ys = bfs_points[:, 1]

    fig2 = plt.figure(figsize=(12, 12))
    k_values = [5.0, 5.2, 6.1]
    reachables: dict[float, set[tuple[int, int]]] = {}
    lim = int(max(abs(bfs_xs).max(), abs(bfs_ys).max())) + 1
    for i, k in enumerate(k_values, start=1):
        reachable = bfs_reachable(all_primes_bfs, k, start=(1, 1))
        reachables[k] = reachable
        mask = np.array([p in reachable for p in all_primes_bfs], dtype=bool)
        ax = fig2.add_subplot(1, 3, i)
        _scatter_axes(ax, bfs_xs[~mask], bfs_ys[~mask], s=10, c="lightgray", alpha=0.8)
        _scatter_axes(ax, bfs_xs[mask], bfs_ys[mask], s=14, c="royalblue", alpha=0.95)
        ax.set_title(f"k={k:.1f}, reachable={int(mask.sum())}")
        ax.set_xlim(-lim, lim)
        ax.set_ylim(-lim, lim)
    fig2.suptitle("BFS Reachable Gaussian Primes")
    plot2_path = out_dir / "bfs_comparison.png"
    fig2.savefig(plot2_path, dpi=150, bbox_inches="tight")
    plt.close(fig2)

    # Plot 3: moat boundary around k=5.0 near sqrt(26).
    k0 = 5.0
    reachable = reachables[k0]
    unreachable_pts = [p for p in all_primes_bfs if p not in reachable]
    if not unreachable_pts:
        raise RuntimeError("No unreachable points at k=5.0; increase bfs_norm_bound to expose moat boundary.")
    reachable_pts = list(reachable)
    r = np.array(reachable_pts, dtype=np.int32)
    u = np.array(unreachable_pts, dtype=np.int32)
    d = np.sqrt(np.sum((r[:, None, :] - u[None, :, :]) ** 2, axis=2))
    min_idx = np.unravel_index(np.argmin(d), d.shape)
    rp = tuple(int(v) for v in r[min_idx[0]])
    up = tuple(int(v) for v in u[min_idx[1]])
    moat_gap = float(d[min_idx])

    nearest_unreachable = d.min(axis=1)
    frontier_mask = nearest_unreachable <= moat_gap + 0.35
    frontier = r[frontier_mask]

    midpoint = (np.array(rp) + np.array(up)) / 2.0
    win = 14.0
    local_mask = (np.abs(bfs_xs - midpoint[0]) <= win) & (np.abs(bfs_ys - midpoint[1]) <= win)
    local_reach_mask = np.array([p in reachable for p in all_primes_bfs], dtype=bool) & local_mask
    local_frontier_mask = (np.abs(frontier[:, 0] - midpoint[0]) <= win) & (np.abs(frontier[:, 1] - midpoint[1]) <= win)
    local_frontier = frontier[local_frontier_mask]

    fig3 = plt.figure(figsize=(12, 12))
    ax3 = fig3.add_subplot(1, 1, 1)
    _scatter_axes(ax3, bfs_xs[local_mask], bfs_ys[local_mask], s=24, c="lightgray", alpha=0.9)
    _scatter_axes(ax3, bfs_xs[local_reach_mask], bfs_ys[local_reach_mask], s=28, c="royalblue", alpha=0.95)
    if local_frontier.size:
        ax3.scatter(local_frontier[:, 0], local_frontier[:, 1], s=40, c="orange", label="Frontier (k=5.0)", zorder=5)
    ax3.scatter([rp[0], up[0]], [rp[1], up[1]], s=90, c="red", zorder=6)
    ax3.plot([rp[0], up[0]], [rp[1], up[1]], color="red", linewidth=2.5, zorder=6, label="Moat gap")
    ax3.set_xlim(midpoint[0] - win, midpoint[0] + win)
    ax3.set_ylim(midpoint[1] - win, midpoint[1] + win)
    ax3.set_title(f"Moat Boundary Near sqrt(26): k=5.0, gap={moat_gap:.4f}")
    ax3.legend(loc="upper right")
    plot3_path = out_dir / "moat_boundary.png"
    fig3.savefig(plot3_path, dpi=150, bbox_inches="tight")
    plt.close(fig3)

    print(f"Saved: {plot1_path}")
    print(f"Saved: {plot2_path}")
    print(f"Saved: {plot3_path}")


if __name__ == "__main__":
    main()
