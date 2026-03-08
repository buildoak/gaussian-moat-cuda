#!/usr/bin/env python3
"""BFS flood-fill moat detector for Gaussian primes.

This implementation uses a lazy spatial hash to avoid scanning every prime
coordinate globally. Cells are generated on demand during BFS neighbor queries.
"""

from __future__ import annotations

import json
import math
import time
from collections import deque
from pathlib import Path
from typing import Dict, List, Set, Tuple

Coord = Tuple[int, int]
Cell = Tuple[int, int]


def sieve_primes(limit: int) -> bytearray:
    """Sieve of Eratosthenes up to ``limit`` as a bytearray mask."""
    if limit < 2:
        return bytearray(limit + 1)
    is_prime = bytearray(b"\x01") * (limit + 1)
    is_prime[0:2] = b"\x00\x00"
    for i in range(2, math.isqrt(limit) + 1):
        if is_prime[i]:
            start = i * i
            step = i
            is_prime[start : limit + 1 : step] = b"\x00" * (((limit - start) // step) + 1)
    return is_prime


class GaussianPrimeIndex:
    """Lazy spatial hash for Gaussian primes with norm <= norm_bound."""

    def __init__(self, norm_bound: int, is_prime: bytearray, cell_size: int) -> None:
        self.norm_bound = norm_bound
        self.is_prime = is_prime
        self.cell_size = max(1, cell_size)
        self.max_coord = math.isqrt(norm_bound)
        self.cells: Dict[Cell, List[Coord]] = {}
        self.generated_cells = 0
        self.generated_primes = 0

    def cell_of(self, a: int, b: int) -> Cell:
        return (a // self.cell_size, b // self.cell_size)

    def is_gaussian_prime(self, a: int, b: int) -> bool:
        if a == 0 and b == 0:
            return False
        if a == 0:
            ab = abs(b)
            return ab > 1 and bool(self.is_prime[ab]) and (ab % 4 == 3)
        if b == 0:
            ab = abs(a)
            return ab > 1 and bool(self.is_prime[ab]) and (ab % 4 == 3)
        n = a * a + b * b
        return n <= self.norm_bound and bool(self.is_prime[n])

    def _populate_cell(self, cell: Cell) -> None:
        if cell in self.cells:
            return

        cx, cy = cell
        x0 = cx * self.cell_size
        y0 = cy * self.cell_size
        x1 = x0 + self.cell_size - 1
        y1 = y0 + self.cell_size - 1

        # Clip to coordinate range that can satisfy a^2 + b^2 <= norm_bound.
        x0 = max(x0, -self.max_coord)
        y0 = max(y0, -self.max_coord)
        x1 = min(x1, self.max_coord)
        y1 = min(y1, self.max_coord)

        points: List[Coord] = []
        if x0 <= x1 and y0 <= y1:
            for a in range(x0, x1 + 1):
                a2 = a * a
                for b in range(y0, y1 + 1):
                    n = a2 + b * b
                    if n == 0 or n > self.norm_bound:
                        continue
                    if self.is_gaussian_prime(a, b):
                        points.append((a, b))

        self.cells[cell] = points
        self.generated_cells += 1
        self.generated_primes += len(points)

    def points_in_cell(self, cell: Cell) -> List[Coord]:
        self._populate_cell(cell)
        return self.cells[cell]


def bfs_moat(
    index: GaussianPrimeIndex,
    k: float,
    start: Coord = (1, 1),
    time_limit_s: float = 60.0,
) -> Dict:
    """BFS from start prime with step size ``k`` over lazy spatial hash."""
    if not index.is_gaussian_prime(*start):
        return {
            "k": k,
            "reachable_count": 0,
            "max_norm_reached": 0,
            "trapped": True,
            "error": "start not in primes",
            "timed_out": False,
        }

    started = time.perf_counter()
    k_sq = k * k
    visited: Set[Coord] = {start}
    queue = deque([start])
    max_norm = start[0] * start[0] + start[1] * start[1]

    cell_size = index.cell_size
    cell_radius = int(math.ceil(k / cell_size)) + 1

    while queue:
        if time.perf_counter() - started > time_limit_s:
            return {
                "k": k,
                "reachable_count": len(visited),
                "max_norm_reached": max_norm,
                "trapped": False,
                "timed_out": True,
                "note": f"timed out after {time_limit_s:.0f}s",
            }

        a, b = queue.popleft()
        cx, cy = index.cell_of(a, b)

        for dcx in range(-cell_radius, cell_radius + 1):
            for dcy in range(-cell_radius, cell_radius + 1):
                ncell = (cx + dcx, cy + dcy)
                for na, nb in index.points_in_cell(ncell):
                    if (na, nb) in visited:
                        continue
                    da = na - a
                    db = nb - b
                    if da * da + db * db > k_sq:
                        continue
                    visited.add((na, nb))
                    queue.append((na, nb))
                    nn = na * na + nb * nb
                    if nn > max_norm:
                        max_norm = nn

    return {
        "k": k,
        "reachable_count": len(visited),
        "max_norm_reached": max_norm,
        "trapped": True,
        "timed_out": False,
    }


def run_config(k: float, norm_bound: int, time_limit_s: float = 60.0) -> Dict:
    """Run one configuration and enforce timeout fallback if needed."""
    print(f"\nBFS with k={k}, norm_bound={norm_bound}...")

    sieve_started = time.perf_counter()
    is_prime = sieve_primes(norm_bound)
    sieve_elapsed = time.perf_counter() - sieve_started

    cell_size = max(1, int(math.ceil(k)))
    index = GaussianPrimeIndex(norm_bound=norm_bound, is_prime=is_prime, cell_size=cell_size)

    bfs_started = time.perf_counter()
    result = bfs_moat(index=index, k=k, time_limit_s=time_limit_s)
    bfs_elapsed = time.perf_counter() - bfs_started

    result["norm_bound"] = norm_bound
    result["sieve_seconds"] = round(sieve_elapsed, 3)
    result["bfs_seconds"] = round(bfs_elapsed, 3)
    result["generated_cells"] = index.generated_cells
    result["indexed_primes"] = index.generated_primes

    if result["max_norm_reached"] >= int(norm_bound * 0.9):
        result["trapped"] = False
        prior_note = result.get("note")
        boundary_note = "reached boundary, may not be trapped"
        result["note"] = f"{prior_note}; {boundary_note}" if prior_note else boundary_note

    print(
        "  "
        f"reachable={result['reachable_count']}, "
        f"max_norm={result['max_norm_reached']}, "
        f"trapped={result['trapped']}, "
        f"timed_out={result['timed_out']}, "
        f"sieve={result['sieve_seconds']}s, bfs={result['bfs_seconds']}s"
    )

    if result["timed_out"]:
        fallback_bound = max(100_000, norm_bound // 5)
        if fallback_bound < norm_bound:
            print(f"  Time limit exceeded; retrying with reduced norm_bound={fallback_bound}...")
            fallback_result = run_config(k=k, norm_bound=fallback_bound, time_limit_s=time_limit_s)
            fallback_result["limitation"] = (
                f"original norm_bound={norm_bound} exceeded {time_limit_s:.0f}s; "
                f"used reduced norm_bound={fallback_bound}"
            )
            return fallback_result

    return result


def main() -> None:
    print("Running Gaussian-prime BFS moat detector (spatial hash)...")

    # Reduced bounds from task instructions for practical runtime.
    test_configs = [
        (2.0, 10_000),
        (3.0, 100_000),
        (3.5, 5_000_000),
        (4.0, 50_000_000),
        (5.0, 10_000_000),
        (5.1, 10_000_000),
    ]

    results = []
    for k, norm_bound in test_configs:
        results.append(run_config(k, norm_bound, time_limit_s=60.0))

    output = {"results": results}
    outpath = Path(__file__).resolve().parent / "moat_verification_results.json"
    outpath.write_text(json.dumps(output, indent=2) + "\n")

    print(f"\nResults saved to {outpath}")
    print("\nKnown results verification:")
    for r in results:
        note = f", note={r['note']}" if "note" in r else ""
        limitation = f", limitation={r['limitation']}" if "limitation" in r else ""
        print(
            f"  k={r['k']}: "
            f"count={r['reachable_count']}, "
            f"max_norm={r['max_norm_reached']}, "
            f"trapped={r['trapped']}"
            f"{note}{limitation}"
        )


if __name__ == "__main__":
    main()
