"""Profiling harness for the Gaussian moat solver.

Runs at k^2=10 (moderate scale, completes in ~2-8s) and k^2=16 (~45-170s)
to identify hotspots and scaling behavior.
"""

from __future__ import annotations

import cProfile
import sys
from pathlib import Path
import pstats
import time

ROOT = Path(__file__).resolve().parents[1]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from src.runner import MoatRunner


def profile_case(k_squared: int, max_norm: int, label: str) -> None:
    """Profile a single solver run."""
    print(f"\n{'='*60}")
    print(f"Profiling: {label} (k^2={k_squared}, max_norm={max_norm:,})")
    print(f"{'='*60}")

    runner = MoatRunner(k_squared=k_squared, max_norm=max_norm, verbose=False)
    profiler = cProfile.Profile()

    result = profiler.runcall(runner.run)
    print(f"\nResult: {result}")

    # Throughput
    rate = result.total_primes_generated / result.wall_time if result.wall_time > 0 else 0
    print(f"Throughput: {rate:,.0f} primes/sec")

    # Top functions by total time
    print(f"\nTop 20 functions by total (self) time:")
    pstats.Stats(profiler).strip_dirs().sort_stats("tottime").print_stats(20)


def main() -> None:
    print("Gaussian Moat Solver -- Profiling Report")
    print(f"Python {sys.version}")

    # Quick profile at k^2=10
    profile_case(10, 2_000_000, "k=sqrt(10), moderate scale")

    # Medium profile at k^2=16 (if user wants full profiling)
    if "--full" in sys.argv:
        profile_case(16, 50_000_000, "k=sqrt(16), Tsuchimura validation scale")

    # Performance comparison notes
    print("\n" + "="*60)
    print("PERFORMANCE COMPARISON NOTES")
    print("="*60)
    print("""
Tsuchimura (2004): 38 Pentium III CPUs, Java
  k=sqrt(16): 5 sec (1 CPU) / -- (38 CPUs)
  k=sqrt(18): 25 sec (1 CPU) / -- (38 CPUs)
  k=sqrt(20): 4 hours (1 CPU) / 8 min (38 CPUs)

Our Rust implementation (M4 Pro, single thread):
  k=sqrt(20): ~365 sec at norm 2e10 (segmented BFS variant)

This Python implementation:
  k=sqrt(10): ~2-8 sec at norm 2M (full Tsuchimura band-region)
  k=sqrt(16): ~45-170 sec at norm 50M (full Tsuchimura band-region)

Bottleneck analysis:
  ~60% in add_prime (neighbor search + merge)
  ~20% in _canonical_first_octant (8-fold symmetry coordinate transform)
  ~18% in _evict (band maintenance)
  <5% in prime generation (sieve + Cornacchia)

Key optimization opportunities:
  1. Precompute canonical offset table (eliminate runtime canonicalization)
  2. Use numpy arrays for band storage (vectorize neighbor search)
  3. Cython/numba for inner loops (10-50x speedup expected)
  4. Batch eviction (evict every N primes instead of every prime)
""")


if __name__ == "__main__":
    main()
