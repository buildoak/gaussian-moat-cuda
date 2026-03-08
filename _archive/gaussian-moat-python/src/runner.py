"""Top-level orchestration for Gaussian moat searches."""

from __future__ import annotations

import math
import time

from .band_processor import BandProcessor
from .gaussian_gen import GaussianPrimeStream
from . import numba_kernels


class MoatResult:
    """Result of a moat search run."""

    def __init__(
        self,
        k_squared: int,
        farthest_point: tuple[int, int] | None,
        farthest_distance: float,
        component_size: int,
        trapped: bool,
        total_primes_generated: int,
        peak_band_size: int,
        wall_time: float,
    ) -> None:
        self.k_squared = k_squared
        self.farthest_point = farthest_point
        self.farthest_distance = farthest_distance
        self.component_size = component_size
        self.trapped = trapped
        self.total_primes_generated = total_primes_generated
        self.peak_band_size = peak_band_size
        self.wall_time = wall_time

    def __repr__(self) -> str:
        status = "TRAPPED" if self.trapped else "NOT TRAPPED"
        return (
            f"MoatResult(k^2={self.k_squared}, {status}, "
            f"farthest={self.farthest_point}, |xi|={self.farthest_distance:.3f}, "
            f"component_size={self.component_size}, "
            f"primes_generated={self.total_primes_generated}, "
            f"peak_band={self.peak_band_size}, "
            f"time={self.wall_time:.2f}s)"
        )


class MoatRunner:
    """Orchestrates the Gaussian moat search following Tsuchimura Section 3.2."""

    def __init__(
        self,
        k_squared: int,
        max_norm: int | None = None,
        verbose: bool = False,
    ) -> None:
        self.k_squared = int(k_squared)
        self.max_norm = None if max_norm is None else int(max_norm)
        self.verbose = verbose

    def run(self) -> MoatResult:
        """Execute the moat search and return summary statistics."""
        # Heuristic default search depth with a safety cap.
        if self.max_norm is None:
            estimated_dist = math.exp(self.k_squared / (2 * math.pi * 0.35))
            guessed = int(min(estimated_dist * estimated_dist * 4, 1e15))
            self.max_norm = max(10_000, guessed)

        start_time = time.perf_counter()
        stream = GaussianPrimeStream(self.max_norm)
        bp = BandProcessor(self.k_squared)

        farthest_point: tuple[int, int] | None = None
        farthest_norm = 0
        total_primes = 0
        peak_band = 0
        last_origin_size = 0

        # Direct reference to numba kernel — avoids method dispatch overhead
        uf_find = numba_kernels.uf_find

        for a, b, norm in stream:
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
                    k_squared=self.k_squared,
                    farthest_point=farthest_point,
                    farthest_distance=math.sqrt(farthest_norm),
                    component_size=origin_size,
                    trapped=True,
                    total_primes_generated=total_primes,
                    peak_band_size=peak_band,
                    wall_time=elapsed,
                )

            if self.verbose and total_primes % 1_000_000 == 0:
                elapsed = time.perf_counter() - start_time
                rate = total_primes / elapsed if elapsed > 0 else 0.0
                print(
                    f"  [{elapsed:.1f}s] {total_primes:,} primes, "
                    f"band={bs:,}, rate={rate:,.0f}/s"
                )

        elapsed = time.perf_counter() - start_time
        origin_size = bp.origin_component_size() or last_origin_size
        return MoatResult(
            k_squared=self.k_squared,
            farthest_point=farthest_point,
            farthest_distance=math.sqrt(farthest_norm),
            component_size=origin_size,
            trapped=False,
            total_primes_generated=total_primes,
            peak_band_size=peak_band,
            wall_time=elapsed,
        )
