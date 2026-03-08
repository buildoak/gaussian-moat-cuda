#!/usr/bin/env python3
"""Gaussian prime sieve prototype based on rational prime precomputation."""

from __future__ import annotations

import csv
from math import isqrt
from pathlib import Path

_PRIME_TABLE: list[bool] = [False, False]
_PRIME_TABLE_LIMIT = 1


def sieve_of_eratosthenes(limit: int) -> list[bool]:
    """Return primality lookup for all integers in [0, limit]."""
    if limit < 1:
        return [False] * (limit + 1)

    is_prime = [True] * (limit + 1)
    is_prime[0] = False
    is_prime[1] = False

    for p in range(2, isqrt(limit) + 1):
        if is_prime[p]:
            start = p * p
            step = p
            is_prime[start : limit + 1 : step] = [False] * (((limit - start) // step) + 1)

    return is_prime


def _ensure_prime_table(limit: int) -> None:
    global _PRIME_TABLE, _PRIME_TABLE_LIMIT
    if limit <= _PRIME_TABLE_LIMIT:
        return
    _PRIME_TABLE = sieve_of_eratosthenes(limit)
    _PRIME_TABLE_LIMIT = limit


def _is_gaussian_prime_with_lookup(a: int, b: int, is_prime: list[bool]) -> bool:
    if a == 0 and b == 0:
        return False

    if a == 0 or b == 0:
        c = abs(a) if b == 0 else abs(b)
        return c < len(is_prime) and is_prime[c] and (c % 4 == 3)

    norm = a * a + b * b
    return norm < len(is_prime) and is_prime[norm]


def is_gaussian_prime(a: int, b: int) -> bool:
    """Classify a + bi as Gaussian prime using the exact rule set."""
    if a == 0 and b == 0:
        return False
    bound = max(abs(a), abs(b), a * a + b * b)
    _ensure_prime_table(bound)
    return _is_gaussian_prime_with_lookup(a, b, _PRIME_TABLE)


def _first_quadrant_rows(norm_bound: int) -> list[tuple[int, int, int]]:
    if norm_bound < 2:
        return []

    is_prime = sieve_of_eratosthenes(norm_bound)
    max_coord = isqrt(norm_bound)
    rows: list[tuple[int, int, int]] = []

    for a in range(0, max_coord + 1):
        b_start = 1 if a == 0 else 0
        for b in range(b_start, max_coord + 1):
            norm = a * a + b * b
            if norm > norm_bound:
                continue
            if _is_gaussian_prime_with_lookup(a, b, is_prime):
                rows.append((a, b, norm))

    # Match reference-style ordering: by norm ascending, then larger a first.
    rows.sort(key=lambda row: (row[2], -row[0], row[1]))
    return rows


def gaussian_primes_up_to(norm_bound: int) -> list[tuple[int, int]]:
    """
    Return Gaussian primes with norm <= norm_bound in first quadrant form:
    a > 0, b >= 0 plus positive imaginary axis (0, b), b > 0.
    """
    return [(a, b) for a, b, _ in _first_quadrant_rows(norm_bound)]


def prime_count(norm_bound: int) -> int:
    """pi_G(N): count Gaussian primes with norm <= N over all quadrants and axes."""
    if norm_bound < 2:
        return 0

    is_prime = sieve_of_eratosthenes(norm_bound)
    max_coord = isqrt(norm_bound)
    count = 0

    for a in range(-max_coord, max_coord + 1):
        a2 = a * a
        max_b = isqrt(norm_bound - a2)
        for b in range(-max_b, max_b + 1):
            if _is_gaussian_prime_with_lookup(a, b, is_prime):
                count += 1

    return count


def _write_rows_csv(path: Path, rows: list[tuple[int, int, int]]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="") as f:
        writer = csv.writer(f)
        writer.writerows(rows)


def main() -> None:
    repo_root = Path(__file__).resolve().parent.parent
    reference_dir = repo_root / "validation" / "reference"

    counts_expected = {
        10: 16,
        100: 100,
        1000: 668,
        10000: 4928,
        100000: 38404,
    }

    print("Gaussian prime counts (all quadrants + axes):")
    all_ok = True
    for norm_bound, expected in counts_expected.items():
        observed = prime_count(norm_bound)
        ok = observed == expected
        all_ok = all_ok and ok
        status = "OK" if ok else "MISMATCH"
        print(f"norm {norm_bound:>6}: observed={observed:>6} expected={expected:>6} [{status}]")

    for norm_bound in (1000, 10000):
        rows = _first_quadrant_rows(norm_bound)
        out_path = reference_dir / f"py_primes_norm_{norm_bound}.csv"
        _write_rows_csv(out_path, rows)
        print(f"wrote {len(rows):>5} rows -> {out_path}")

    print("verification:", "PASS" if all_ok else "FAIL")


if __name__ == "__main__":
    main()
