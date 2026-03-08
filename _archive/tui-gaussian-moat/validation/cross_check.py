#!/usr/bin/env python3
"""Cross-validate Python Gaussian prime output against C++ reference datasets."""

from __future__ import annotations

import csv
import json
from math import isqrt
from pathlib import Path

from prototype import gaussian_primes_up_to

Coord = tuple[int, int]


def load_csv_coords(path: Path) -> set[Coord]:
    """Load (a, b) coordinates from CSV, tolerating an optional header row."""
    coords: set[Coord] = set()
    with path.open(newline="") as handle:
        reader = csv.reader(handle)
        for row in reader:
            if len(row) < 2:
                continue
            try:
                a = int(row[0].strip())
                b = int(row[1].strip())
            except ValueError:
                continue
            coords.add((a, b))
    return coords


def format_coord_list(coords: list[Coord]) -> str:
    if not coords:
        return "none"
    return ", ".join(f"({a},{b})" for a, b in coords)


def is_rational_prime(n: int) -> bool:
    if n < 2:
        return False
    if n == 2:
        return True
    if n % 2 == 0:
        return False
    for d in range(3, isqrt(n) + 1, 2):
        if n % d == 0:
            return False
    return True


def compare_sets(norm_bound: int, cxx_coords: set[Coord], py_coords: set[Coord]) -> bool:
    # zebengberg C++ works in first octant (a > 0, a >= b >= 0) and excludes
    # the imaginary axis (a=0). Filter Python set to the same convention.
    py_first_octant = {(a, b) for a, b in py_coords if a > 0}

    matches = cxx_coords & py_first_octant
    missing_in_python = sorted(cxx_coords - py_first_octant)
    extra_in_python = sorted(py_first_octant - cxx_coords)

    passed = not missing_in_python and not extra_in_python

    axis_primes = {(a, b) for a, b in py_coords if a == 0}

    print(f"=== Norm <= {norm_bound} ===")
    print(f"C++ total (first octant, a>0): {len(cxx_coords)}")
    print(f"Python total (first quadrant): {len(py_coords)}")
    print(f"Python (a>0 only, matching C++ convention): {len(py_first_octant)}")
    print(f"Python imaginary-axis primes excluded: {len(axis_primes)}")
    print(f"Matches: {len(matches)}")
    print(f"In C++ but not Python ({len(missing_in_python)}): {format_coord_list(missing_in_python)}")
    print(f"In Python but not C++ ({len(extra_in_python)}): {format_coord_list(extra_in_python)}")
    print("Result:", "PASS" if passed else "FAIL")
    print()

    return passed


def run_oeis_checks(py_coords_10000: set[Coord], fixture_path: Path) -> bool:
    with fixture_path.open() as handle:
        fixtures = json.load(handle)

    mod4_three_primes: list[int] = fixtures["mod4_three_primes_up_to_10000"]
    mod4_one_primes: list[int] = fixtures["mod4_one_primes_up_to_10000"]

    missing_mod4_three: list[int] = []
    for p in mod4_three_primes:
        if not (is_rational_prime(p) and p % 4 == 3):
            missing_mod4_three.append(p)

    split_norms_present = {
        a * a + b * b
        for a, b in py_coords_10000
        if a != 0 and b != 0
    }
    missing_mod4_one = [p for p in mod4_one_primes if p not in split_norms_present]

    mod4_three_ok = len(missing_mod4_three) == 0
    mod4_one_ok = len(missing_mod4_one) == 0
    passed = mod4_three_ok and mod4_one_ok

    print("=== OEIS Fixture Verification (<= 10000) ===")
    print(f"mod 4 == 3 primes checked: {len(mod4_three_primes)}")
    print(f"Missing axis representations ({len(missing_mod4_three)}): {missing_mod4_three if missing_mod4_three else 'none'}")
    print(f"mod 4 == 1 primes checked: {len(mod4_one_primes)}")
    print(f"Missing split representations ({len(missing_mod4_one)}): {missing_mod4_one if missing_mod4_one else 'none'}")
    print("Result:", "PASS" if passed else "FAIL")
    print()

    return passed


def main() -> int:
    repo_root = Path(__file__).resolve().parent.parent
    reference_dir = repo_root / "validation" / "reference"
    fixture_path = repo_root / "validation" / "oeis_fixtures" / "combined_test_vectors.json"

    all_passed = True

    for norm_bound in (1000, 10000):
        cxx_path = reference_dir / f"primes_norm_{norm_bound}.csv"
        py_path = reference_dir / f"py_primes_norm_{norm_bound}.csv"

        cxx_coords = load_csv_coords(cxx_path)
        py_coords = load_csv_coords(py_path)
        all_passed = compare_sets(norm_bound, cxx_coords, py_coords) and all_passed

    cxx_coords_100000 = load_csv_coords(reference_dir / "primes_norm_100000.csv")
    py_coords_100000 = set(gaussian_primes_up_to(100000))
    all_passed = compare_sets(100000, cxx_coords_100000, py_coords_100000) and all_passed

    py_coords_10000_generated = set(gaussian_primes_up_to(10000))
    all_passed = run_oeis_checks(py_coords_10000_generated, fixture_path) and all_passed

    print("Overall:", "PASS" if all_passed else "FAIL")
    return 0 if all_passed else 1


if __name__ == "__main__":
    raise SystemExit(main())
