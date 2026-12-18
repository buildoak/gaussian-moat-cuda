"""Three jumps from the four-jump example in §6.15 turned into a crossing and a rounding test."""
import unittest
from unittest.mock import patch

import inlet


class FromRim(unittest.TestCase):
    def setUp(self):
        geom = patch.multiple(inlet, BASE=2, RIM=32)
        geom.start()
        self.addCleanup(geom.stop)
        self.doc = dict(schema_version=1, region="full-octant", source="small test",
                        k_sq=36, r_inner=5, r_outer=32,
                        path=[{"a": x, "b": y} for x, y in [(1, 10), (1, 16), (4, 21), (5, 26)]])
        # Mock the shape of a summary. No lower bound is assumed for this small disk.
        self.summary = dict(schema="direct36-two-directions-v1", k_sq=36, inner=2, outer=32,
                            nearest=[1, 10], min_outer_connected_norm_sq=101)

    def test_crossing(self):
        trip = inlet.inspect(self.doc)
        self.assertEqual((trip["jumps"], trip["six"], trip["short_by"], trip["room"]),
                         (3, 1, 1, 20))
        self.assertEqual(inlet.compare(self.summary, trip), 5)
        with self.assertRaisesRegex(ValueError, "missed inner collar"):
            inlet.inspect(dict(self.doc, r_inner=4))
        with self.assertRaisesRegex(ValueError, "wrong inner radius"):
            inlet.inspect(dict(self.doc, r_inner=6))

    def test_reverse_summary(self):
        trip = inlet.inspect(self.doc)
        for changes in (dict(nearest=[10, 1]), dict(min_outer_connected_norm_sq=100),
                        dict(inner=3), dict(k_sq=34), dict(outer=33),
                        dict(nearest=[1.0, 10]), dict(nearest=[True, 10])):
            with self.subTest(changes=changes), self.assertRaises(ValueError):
                inlet.compare(dict(self.summary, **changes), trip)

    def test_integers_only(self):
        for r in (7, 10, 100, 66492225, 66869528, 10**10):
            self.assertEqual(inlet.start_radius(r*r), r-6)
            self.assertEqual(inlet.start_radius(r*r-1), r-6)
            self.assertEqual(inlet.start_radius(r*r+1), r-5)

    def test_second_start(self):
        walk = dict(inner=5, first=(1, 10), second=(2, 11), squared=101)
        record = dict(first=[1, 10, 101], second=[2, 11, 125])
        inlet.positions(walk, record)
        with self.assertRaisesRegex(ValueError, "second prime"):
            inlet.positions(walk, dict(record, second=[11, 2, 125]))
        with self.assertRaisesRegex(ValueError, "one unit"):
            inlet.positions(dict(walk, second=(1, 16)), dict(record, second=[1, 16, 257]))


if __name__ == "__main__":
    unittest.main()
