"""Small corruption controls for the three crossings in §D.4."""

import json
import unittest

import check as c


class Walk(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.good = c.load("high")
        cls.row = c.positive("high", cls.good)
        cls.scan = json.loads((c.HERE.parent / "evidence/high.json").read_bytes())

    def bad(self, point, reason):
        path = list(self.good["path"])
        path[1] = point
        with self.assertRaisesRegex(ValueError, reason):
            c.positive("high", dict(self.good, path=path))

    def test_endpoint(self):
        self.assertEqual(self.row["endpoint"], (6707370, 79734161))
        self.assertEqual(self.row["maximum"], 6402525242690821)
        self.assertEqual(self.row["jumps"], 10332)
        self.assertEqual(c.compare(self.row, self.scan), 126380703)

    def test_composite_inside_reach(self):
        # Squared jump 20 to an off-axis composite in the annulus.
        self.bad({"a": 6703870, "b": 79718619}, "nonprime at 1")

    def test_zero_step(self):
        self.bad(self.good["path"][0], "jump at 1")

    def test_long_jump(self):
        self.bad(self.good["path"][-1], "jump at 1")

    def test_type(self):
        self.bad({"a": True, "b": 79718621}, "octant at 1")

    def test_inner(self):
        self.bad({"a": 6703871, "b": 79718611}, "annulus at 1")

    def test_duplicate_key(self):
        with self.assertRaisesRegex(ValueError, "duplicate"):
            json.loads('{"a":1,"a":1}', object_pairs_hook=c.unique)

    def test_shorter_outer_radius(self):
        with self.assertRaisesRegex(ValueError, "walk geometry"):
            c.positive("high", dict(self.good, r_outer=80015786))

    def test_broken_bounds(self):
        changes = [
            ("scope", "CHUNK", "scan scope"),
            ("inner", 80000001, "scan geometry"),
            ("outer", 80015787, "scan geometry"),
            ("farthest", [1, 1], "scan maximum"),
            ("max_inner_connected_norm_sq", self.row["maximum"] + 1, "scan maximum"),
            ("first_outer_without_candidate_crossing", 80015789, "first excluded"),
        ]
        for key, bad, reason in changes:
            with self.subTest(key=key), self.assertRaisesRegex(ValueError, reason):
                c.compare(self.row, {**self.scan, key: bad})

    def test_nonsquare(self):
        m = 731380735381615493
        self.assertEqual(m - c.outer(40, 855208013), 699828061)
        self.assertEqual(c.outer(40, 855208014) - m, 1010587954)


if __name__ == "__main__":
    unittest.main()
