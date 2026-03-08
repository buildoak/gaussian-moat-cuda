"""Hybrid Rust->Python Gaussian moat runner reading primes from stdin."""

from __future__ import annotations

import argparse
import math
import os
import sys
import time

if __package__ is None or __package__ == "":
    sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

from src import numba_kernels
from src.band_processor import BandProcessor
from src.runner import MoatResult
from src.stdin_reader import primes_from_stdin


def run_from_stdin(k_squared: int) -> MoatResult:
    start_time = time.perf_counter()
    bp = BandProcessor(k_squared)

    farthest_point: tuple[int, int] | None = None
    farthest_norm = 0
    total_primes = 0
    peak_band = 0
    last_origin_size = 0

    # Direct reference to numba kernel — avoids method dispatch overhead
    uf_find = numba_kernels.uf_find

    for a, b, norm in primes_from_stdin():
        total_primes += 1
        node_id = bp.add_prime(a, b, norm)

        # Re-fetch arrays each iteration (they may be reallocated by _ensure_capacity)
        uf_parent = bp._uf_parent
        uf_size = bp._uf_size

        origin_root_id = bp.origin_root_id
        if origin_root_id is not None and not bp._origin_root_evicted:
            orid = int(origin_root_id)
            if bp._active[orid]:
                origin_root = int(uf_find(uf_parent, orid))
                node_root = int(uf_find(uf_parent, node_id))
                if node_root == origin_root and norm > farthest_norm:
                    farthest_norm = norm
                    farthest_point = (a, b)
                last_origin_size = int(uf_size[origin_root])
            else:
                # Origin root was evicted
                pass

        bs = bp.band_size()
        if bs > peak_band:
            peak_band = bs

        if bp.is_origin_trapped():
            elapsed = time.perf_counter() - start_time
            origin_size = bp.origin_component_size() or last_origin_size
            return MoatResult(
                k_squared=k_squared,
                farthest_point=farthest_point,
                farthest_distance=math.sqrt(farthest_norm),
                component_size=origin_size,
                trapped=True,
                total_primes_generated=total_primes,
                peak_band_size=peak_band,
                wall_time=elapsed,
            )

        if total_primes % 100_000 == 0:
            elapsed = time.perf_counter() - start_time
            rate = total_primes / elapsed if elapsed > 0 else 0.0
            print(
                f"  [{elapsed:.1f}s] {total_primes:,} primes, "
                f"band={bs:,}, rate={rate:,.0f}/s"
            )

    elapsed = time.perf_counter() - start_time
    origin_size = bp.origin_component_size() or last_origin_size
    return MoatResult(
        k_squared=k_squared,
        farthest_point=farthest_point,
        farthest_distance=math.sqrt(farthest_norm),
        component_size=origin_size,
        trapped=False,
        total_primes_generated=total_primes,
        peak_band_size=peak_band,
        wall_time=elapsed,
    )


def print_result(result: MoatResult) -> None:
    status = "TRAPPED" if result.trapped else "NOT TRAPPED"
    farthest = (
        f"({result.farthest_point[0]}, {result.farthest_point[1]})"
        if result.farthest_point is not None
        else "None"
    )
    rate = (
        result.total_primes_generated / result.wall_time if result.wall_time > 0 else 0.0
    )

    print(f"RESULT k^2={result.k_squared} {status}")
    print(
        f"farthest={farthest} |xi|={result.farthest_distance:.3f} "
        f"component_size={result.component_size}"
    )
    print(
        f"primes={result.total_primes_generated} peak_band={result.peak_band_size} "
        f"time={result.wall_time:.2f}s rate={rate:,.0f}/s"
    )


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--k-squared", type=int, required=True)
    args = parser.parse_args()

    numba_kernels.warmup()
    result = run_from_stdin(int(args.k_squared))
    print_result(result)
    return 0 if result.trapped else 1


if __name__ == "__main__":
    raise SystemExit(main())
