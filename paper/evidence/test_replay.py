"""Small exhaustive comparisons for the integer formulas in this supplement."""
from math import isqrt
import unittest

from bz import exclusion, intervals
from grid import towers


def enumerate_tiles(inner, outer, side):
    """Visit each lattice point, including both owners of a shared edge."""
    result = set()
    for x in range(outer + 1):
        for y in range(x, outer + 1):
            if inner * inner <= x * x + y * y <= outer * outer:
                for i in range(max(0, (x - 1) // side), x // side + 1):
                    for j in range(max(0, (y - 1) // side), y // side + 1):
                        result.add((i, j))
    return result


def compare(n, x, y):
    """Sign of n - (sqrt(x) + sqrt(y))², without rounding a square root."""
    d = n - x - y
    if d < 0:
        return -1
    gap = d * d - 4 * x * y
    return (gap > 0) - (gap < 0)


class IntegerTests(unittest.TestCase):
    def test_closed_squares(self):
        for outer in range(3, 24):
            for inner in range(1, outer - 1):
                for side in range(1, 8):
                    actual = {(i, j) for i, (lo, hi) in enumerate(towers(inner, outer, side))
                              for j in range(lo, hi + 1)}
                    self.assertEqual(actual, enumerate_tiles(inner, outer, side),
                                     (inner, outer, side))

    def test_open_and_closed_endpoints(self):
        for k in range(1, 41):
            for inner in range(isqrt(k - 1) + 1, 13):
                for outer in range(inner + 1, inner + 5):
                    a, b = inner**2, outer**2
                    points = range(4 * b + 1)
                    expected = {
                        "BZ_I": [n for n in points if compare(n, a - 1, k) > 0
                                 and compare(n, a, k) <= 0],
                        "BZ_O": [n for n in points if compare(b, n, k) <= 0
                                 and compare(b + 1, n, k) > 0],
                    }
                    self.assertEqual(intervals(k, inner, outer), expected, (k, inner, outer))

    def test_prime_norms_stay_unresolved(self):
        # Include 1+i, off-axis norms, and axis primes with norm p².
        for n in (2, 5, 9, 13, 17, 29, 49, 121):
            with self.assertRaises(ValueError):
                exclusion(n)

    def test_composite_reasons(self):
        for n in (3, 4, 6, 21, 25, 81, 15**2):
            self.assertTrue(exclusion(n))


if __name__ == "__main__":
    unittest.main()
