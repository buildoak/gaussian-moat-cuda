# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Run `uv run tests/test_integer_bz.py` on a CPU host with a C++20 compiler.

Check the production boundary function against direct inequalities in unbounded
integers. This does not invoke the GPU, the separate verifier or the compositor.
"""

import math
import os
from pathlib import Path
import random
import shlex
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
MAX_RADIUS = 2_147_483_391  # int32 closed halo at S=256, C=6
SHELL = (40, 855_000_001, 855_262_145)
PROBE = r"""
#include <iostream>
#include "cuda_campaign/integer_bz.h"

int main() {
  using namespace cuda_campaign::integer_bz;
  if (isqrt(0) != 0 || isqrt(~Wide{0}) != UINT64_MAX) return 1;
  std::uint64_t k, ri, ro;
  while (std::cin >> k >> ri >> ro) {
    try {
      const auto b = check(k, ri, ro);
      for (auto n : b.inner) std::cout << n << ' ';
      std::cout << '|';
      for (auto n : b.outer) std::cout << n << ' ';
      std::cout << '|' << b.bad_norm_count << '\n';
    } catch (const std::invalid_argument&) {
      std::cout << "invalid\n";
    }
  }
}
"""


def prime(n):
    """Deterministic Miller–Rabin with the first twelve prime bases."""
    if n < 2:
        return False
    d = n - 1
    while d % 2 == 0:
        d //= 2
    for p in (2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37):
        if n % p == 0:
            return n == p
        if pow(p, d, n) == 1:
            continue
        exponent = d
        while exponent < n - 1 and pow(p, exponent, n) != n - 1:
            exponent *= 2
        if exponent == n - 1:
            return False
    return True


def gaussian_norm(n):
    p = math.isqrt(n)
    return (
        n == 2 or (n % 4 == 1 and prime(n)) or (n == p * p and p % 4 == 3 and prime(p))
    )


def first_true(predicate):
    lo, hi = 0, 1 << 63
    while lo < hi:
        mid = (lo + hi) // 2
        if predicate(mid):
            hi = mid
        else:
            lo = mid + 1
    return lo


def oracle(k, ri, ro):
    # Search the entire norm domain using the *real* endpoint comparisons,
    # with signs checked before squaring. No floor-root band formulas here.
    def above_plus(x):
        base = x + k
        return first_true(lambda n: n > base and (n - base) ** 2 > 4 * k * x)

    def at_least_minus(x):
        base = x + k
        return first_true(lambda n: n >= base or (base - n) ** 2 <= 4 * k * x)

    inner = list(range(above_plus(ri**2 - 1), above_plus(ri**2)))
    outer = list(range(at_least_minus(ro**2), at_least_minus(ro**2 + 1)))
    return inner, outer, sum(map(gaussian_norm, inner + outer))


def cases():
    yield SHELL
    # Both open endpoints are integral: 2*(3^2-1)=4^2, 2*(1393^2+1)=1970^2.
    yield 2, 3, 1393
    yield 36, 80_000_000, 80_015_790
    yield 40, 13, 513  # inner prime 373, no outer candidate
    yield 40, 48, 548  # outer prime 293413
    yield 40, 1381, 1881  # dirty on both sides
    yield 36, 13, 513  # 19^2 is an axis-prime norm
    rng = random.Random(0xB040)
    for k in (1, 2, 26, 34, 36, 38, 40, 998001, 999999):
        start = math.isqrt(2 * k) + 1
        yield k, MAX_RADIUS - 1, MAX_RADIUS
        for ri in range(start, start + 128):
            yield k, ri, ri + 500
    for _ in range(10_000):
        k = rng.choice(
            (36, 40, rng.randrange(1, 1000) ** 2, rng.randrange(1, 1_000_000))
        )
        ri = rng.randrange(math.isqrt(2 * k) + 1, MAX_RADIUS)
        yield k, ri, rng.randint(ri + 1, MAX_RADIUS)


class IntegerBzTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        directory = tempfile.TemporaryDirectory()
        cls.addClassCleanup(directory.cleanup)
        cls.probe = Path(directory.name) / "probe"
        cxx = shlex.split(os.environ.get("CXX", "c++"))
        subprocess.run(
            [
                *cxx,
                "-std=c++20",
                "-O2",
                "-DK_SQ=40",
                "-Iinclude",
                "-I../cpp-campaign-v2/include",
                "-x",
                "c++",
                "-",
                "../cpp-campaign-v2/src/sieve.cpp",
                "../cpp-campaign-v2/src/primality.cpp",
                "-o",
                cls.probe,
            ],
            input=PROBE,
            text=True,
            check=True,
            cwd=ROOT,
        )

    def evaluate(self, rows):
        data = "".join(f"{k} {ri} {ro}\n" for k, ri, ro in rows)
        output = subprocess.check_output(
            [self.probe], input=data, text=True
        ).splitlines()
        self.assertEqual(len(output), len(rows))
        return output

    def test_boundaries(self):
        rows = list(cases())
        for row, line in zip(rows, self.evaluate(rows)):
            inner, outer, bad = line.split("|")
            got = list(map(int, inner.split())), list(map(int, outer.split())), int(bad)
            self.assertEqual(got, oracle(*row), row)
            if row == SHELL:
                # Both candidates are 3 mod 4, so neither is a sum of two squares.
                self.assertEqual(got, ([731025012524989651], [731473325851695567], 0))
            if row == (2, 3, 1393):
                self.assertEqual(got, ([19], [], 0))

    def test_invalid_inputs(self):
        big = 2**64 - 1
        rows = [
            (0, 10, 510),
            (1_000_000, 2000, 3000),
            (big, 10, 510),
            (40, 0, 10),
            (40, 8, 510),
            (40, 10, 10),
            (40, big, 10),
            (40, 10, MAX_RADIUS + 1),
            (40, big - 1, big),
        ]
        self.assertEqual(self.evaluate(rows), ["invalid"] * len(rows))


if __name__ == "__main__":
    unittest.main()
