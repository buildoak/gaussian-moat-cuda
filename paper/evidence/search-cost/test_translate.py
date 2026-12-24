"""Control cases for the interval in §D.4. Run alongside translate.py."""

import unittest
from math import isqrt

import translate as t


class Translation(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.doc = t.record(t.HERE / "translate.json", t.WALK)
        cls.norms = [p["a"] ** 2 + p["b"] ** 2 for p in cls.doc["path"]]
        cls.scan = t.record(t.DIRECT / "evidence/lower.json", t.SCAN)

    def test_two_neighbours(self):
        r = 72_739_544
        self.assertEqual(t.trim(self.norms, r), (42, 36_954))
        self.assertLess(self.norms[41], r**2)
        self.assertGreaterEqual(min(self.norms[42:]), r**2)
        self.assertLessEqual(self.norms[42], (r + t.D) ** 2)
        self.assertEqual(max(self.norms), t.M)
        self.assertEqual(isqrt(t.M * 10**6), 72_772_306_690)
        self.assertEqual(r + 1 + t.W - t.D, 72_772_307)
        self.assertEqual((r + 1 + t.W - t.D) ** 2 - t.M, 45_055_488)
        t.exclude(self.scan, r + 1)
        with self.assertRaisesRegex(ValueError, "does not contain"):
            t.exclude(self.scan, r)

    def test_both_ends_of_the_interval(self):
        self.assertEqual(t.trim(self.norms, t.A), (0, 36_870))
        self.assertEqual(t.trim(self.norms, t.B - 64), (18, 36_911))
        t.exclude(self.scan, t.B)
        with self.assertRaisesRegex(ValueError, "does not contain"):
            t.exclude(self.scan, t.B + 1)

    def test_may_samples(self):
        samples = t.may_positions()
        self.assertEqual(sorted(samples), [72_739_432, 72_739_496, 72_739_560])
        self.assertEqual(list(samples.values()), [(30, "SPANNING"), (31, "MOAT"), (32, "SPANNING")])

    def test_missing_slab(self):
        with self.assertRaisesRegex(ValueError, "scope"):
            t.exclude(dict(self.scan, scope="PARTIAL"), 72_739_545)

    def test_wrong_maximum(self):
        with self.assertRaisesRegex(ValueError, "upper bound"):
            t.exclude(dict(self.scan, max_inner_connected_norm_sq=t.M - 1), 72_739_545)

    def test_return_inside_inner_circle(self):
        # A test of radial trimming only. After first entering at radius 101
        # the sequence goes back to 99. It must start afresh at 102.
        radii = [99, 101, 99, 102, 108, *range(114, 100 + t.W, 6)]
        i, j = t.trim([r * r for r in radii], 100)
        self.assertEqual(i, 3)
        self.assertEqual(j, len(radii) - 1)


if __name__ == "__main__":
    unittest.main()
