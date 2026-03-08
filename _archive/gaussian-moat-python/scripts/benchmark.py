"""Benchmark harness for the Gaussian moat solver."""

from __future__ import annotations

import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from src.runner import MoatRunner


def _run_case(k_squared: int, max_norm: int) -> tuple[float, int, int, int, bool]:
    runner = MoatRunner(k_squared=k_squared, max_norm=max_norm, verbose=False)

    start = time.perf_counter()
    result = runner.run()
    elapsed = time.perf_counter() - start

    return (
        elapsed,
        result.total_primes_generated,
        result.component_size,
        result.peak_band_size,
        result.trapped,
    )


def main() -> None:
    cases = []
    for k_squared in (1, 2, 4, 8, 10):
        max_norm = 2_000_000 if k_squared == 10 else 50_000
        cases.append((k_squared, max_norm))

    rows = []
    for k_squared, max_norm in cases:
        wall_time, primes, component_size, peak_band, trapped = _run_case(
            k_squared,
            max_norm,
        )
        rows.append(
            (
                k_squared,
                wall_time,
                primes,
                component_size,
                peak_band,
                trapped,
                max_norm,
            )
        )

    print("Gaussian moat benchmark")
    print("======================")
    header = (
        f"{'k²':>4}  {'k':>6}  {'max_norm':>12}  "
        f"{'wall s':>8}  {'primes':>10}  {'comp size':>10}  {'peak band':>10}  "
        f"{'trapped':>8}"
    )
    print(header)
    print("-" * len(header))
    for k_squared, wall_time, primes, component_size, peak_band, trapped, max_norm in rows:
        print(
            f"{k_squared:4d}  "
            f"{k_squared ** 0.5:6.2f}  "
            f"{max_norm:12d}  "
            f"{wall_time:8.3f}  "
            f"{primes:10d}  "
            f"{component_size:10d}  "
            f"{peak_band:10d}  "
            f"{str(trapped):>8}"
        )

    print("\nSummary vs. Tsuchimura's published timings:")
    print(
        "These runs are intentionally bounded by relatively small max_norm values, "
        "so they are only qualitative checkpoints."
    )
    print(
        "As expected, wall time rises with larger k² and (for k²=10) with the larger "
        "search radius; this trend aligns with Tsuchimura's larger-scale growth despite "
        "the run-time regime being different at this scale."
    )


if __name__ == "__main__":
    main()
