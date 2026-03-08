#!/usr/bin/env python3
"""Performance baseline benchmark for Gaussian prime operations."""

from __future__ import annotations

import importlib.util
import statistics
from math import isqrt
from pathlib import Path
from time import perf_counter


TRIALS = 3


def median_time(func, *args):
    """Run ``func`` ``TRIALS`` times with ``args`` and return median seconds."""
    timings = []
    for _ in range(TRIALS):
        start = perf_counter()
        func(*args)
        timings.append(perf_counter() - start)
    return statistics.median(timings)


def load_module(path: Path, module_name: str):
    spec = importlib.util.spec_from_file_location(module_name, path)
    if spec is None or spec.loader is None:
        return None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def load_prototype():
    module_path = Path(__file__).resolve().parent / "prototype.py"
    return load_module(module_path, "prototype")


def fallback_is_gaussian_prime(a: int, b: int) -> bool:
    if a == 0 and b == 0:
        return False
    if a == 0 or b == 0:
        c = abs(a) if b == 0 else abs(b)
        if c == 0:
            return False
        if c == 1:
            return False
        return c % 2 == 1 and c % 4 == 3
    norm = a * a + b * b
    if norm <= 1:
        return False
    if norm == 2:
        return False
    for d in range(3, isqrt(norm) + 1, 2):
        if norm % d == 0:
            return False
    return True


def fallback_sieve_of_eratosthenes(limit: int) -> list[bool]:
    if limit < 2:
        return [False] * (limit + 1)
    is_prime = [True] * (limit + 1)
    is_prime[0] = False
    is_prime[1] = False
    for i in range(4, limit + 1, 2):
        is_prime[i] = False
    for p in range(3, isqrt(limit) + 1, 2):
        if is_prime[p]:
            start = p * p
            step = p * 2
            is_prime[start : limit + 1 : step] = [False] * (
                ((limit - start) // step) + 1
            )
    return is_prime


def fallback_gaussian_primes_up_to(norm_bound: int) -> list[tuple[int, int]]:
    limit = isqrt(norm_bound)
    is_prime = fallback_sieve_of_eratosthenes(norm_bound)
    primes: list[tuple[int, int]] = []
    for a in range(-limit, limit + 1):
        for b in range(-limit, limit + 1):
            if a * a + b * b > norm_bound:
                continue
            if (a == 0 and b == 0) or not is_gaussian_prime_with_lookup(a, b, is_prime):
                continue
            primes.append((a, b))
    return primes


def is_gaussian_prime_with_lookup(a: int, b: int, is_prime: list[bool]) -> bool:
    if a == 0 and b == 0:
        return False
    if a == 0 or b == 0:
        c = abs(a) if b == 0 else abs(b)
        return c > 1 and is_prime[c] and c % 4 == 3
    norm = a * a + b * b
    return norm < len(is_prime) and is_prime[norm]


def _find_bfs_fn(module):
    for name in ("moat_bfs", "bfs_flood_fill", "flood_fill", "run_bfs", "compute_moat"):
        fn = getattr(module, name, None)
        if callable(fn):
            return name, fn
    return None, None


def benchmark_sieve(gaussian_primes_up_to, norm_bound: int):
    return median_time(gaussian_primes_up_to, norm_bound)


def benchmark_bfs(bfs_fn, k: float, norm_bound: int):
    # Best effort invocation for unknown signatures.
    def call_once():
        try:
            bfs_fn(k, norm_bound)
            return
        except TypeError:
            bfs_fn(norm_bound, k)
            return

    timings = []
    for _ in range(TRIALS):
        start = perf_counter()
        call_once()
        timings.append(perf_counter() - start)
    return statistics.median(timings)


def load_bfs_module():
    candidates = [
        Path(__file__).resolve().parent / "moat_bfs.py",
        Path(__file__).resolve().parent.parent / "moat_bfs.py",
    ]
    for path in candidates:
        if path.exists():
            return load_module(path, "moat_bfs")
    return None


def print_table(rows: list[tuple[str, str, str | float | None]]):
    header = ("Operation", "Norm Bound", "Time (seconds)")
    width = [len(h) for h in header]
    for op, norm, val in rows:
        width[0] = max(width[0], len(op))
        width[1] = max(width[1], len(norm))
        time_label = "SKIPPED" if val is None else f"{val:.3f}s"
        width[2] = max(width[2], len(time_label))

    print(f"{header[0]:<{width[0]}} | {header[1]:<{width[1]}} | {header[2]:<{width[2]}}")
    print(
        f"{'-' * width[0]}-+-{'-' * width[1]}-+-{'-' * width[2]}"
    )
    for op, norm, val in rows:
        time_label = "SKIPPED" if val is None else f"{val:.3f}s"
        print(f"{op:<{width[0]}} | {norm:<{width[1]}} | {time_label:<{width[2]}}")


def main():
    try:
        proto = load_prototype()
        gaussian_primes_up_to = proto.gaussian_primes_up_to
    except Exception:
        gaussian_primes_up_to = fallback_gaussian_primes_up_to

    rows: list[tuple[str, str, float | None]] = []

    for norm_label, norm_bound in [("10^4", 10_000), ("10^5", 100_000), ("10^6", 1_000_000)]:
        try:
            t = benchmark_sieve(gaussian_primes_up_to, norm_bound)
            rows.append((f"Sieve", norm_label, t))
        except MemoryError:
            rows.append((f"Sieve", norm_label, None))

    bfs_module = load_bfs_module()
    if bfs_module is None:
        rows.append(("BFS k=2", "10^4", None))
        rows.append(("BFS k=3", "10^5", None))
        rows.append(("BFS k=5", "10^6", None))
    else:
        fn_name, bfs_fn = _find_bfs_fn(bfs_module)
        if bfs_fn is None:
            rows.extend(
                [
                    (f"BFS k={k}", label, None)
                    for k, label in ((2, "10^4"), (3, "10^5"), (5.0, "10^6"))
                ]
            )
        else:
            for k, norm_label, norm_bound in [
                (2, "10^4", 10_000),
                (3, "10^5", 100_000),
                (5.0, "10^6", 1_000_000),
            ]:
                try:
                    t = benchmark_bfs(bfs_fn, k, norm_bound)
                    rows.append((f"BFS k={k}", norm_label, t))
                except MemoryError:
                    rows.append((f"BFS k={k}", norm_label, None))
                except Exception:
                    rows.append((f"BFS k={k} ({fn_name})", norm_label, None))

    print_table(rows)


if __name__ == "__main__":
    main()
