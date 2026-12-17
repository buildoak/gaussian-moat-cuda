"""Local checks for the second use of Tinsman's K=36 region."""
import unittest
import json

import below


class InsideOrTrapped(unittest.TestCase):
    def test_intervals(self):
        pts = below.cells(b"18 31 33\n18 35 35\n19 34 35\n")
        self.assertEqual(pts, {(18,31), (18,32), (18,33), (18,35), (19,34), (19,35)})
        for bad in (b"18 34 30\n", b"18 31 34\n18 33 36\n", b"19 41 42\n19 43 45\n",
                    b"18 26 72\n", b"18 31 70000000\n", b"19 35 36\n18 32 34\n"):
            with self.subTest(bad=bad), self.assertRaises(ValueError):
                below.cells(bad)

    def test_bound(self):
        b = (below.HERE / "below.txt").read_bytes()
        outside = below.cells(b)
        self.assertEqual(below.tally(outside), [31667, 31825, 31977, 32144])
        self.assertIn(below.FIRST, outside)
        self.assertIn(below.SECOND, outside)
        record = json.loads((below.HERE / "below.json").read_bytes())
        for name, p in (("first", below.FIRST), ("second", below.SECOND)):
            self.assertEqual(record[name], [*p, below.norm(p)])
        with self.assertRaisesRegex(ValueError, "changed"):
            below.recalculate(b.split(b"\n", 1)[1])

    def test_isolated(self):
        p = (39409447, 53308602)
        self.assertTrue(below.prime(below.norm(p)))
        self.assertEqual(len(set(below.MOVES)), 112)
        self.assertEqual(below.components({p})[0], [p])

    def test_search_leaves_start_list(self):
        # Only two primes from a component of seven are supplied.
        group = {(39436233,53289098), (39436230,53289101), (39436238,53289093),
                 (39436235,53289094), (39436229,53289100), (39436232,53289103),
                 (39436232,53289105)}
        out, parts = below.components({(39436233,53289098), (39436238,53289093)})
        self.assertEqual(set(out), group)
        self.assertEqual(len(parts), 1)
        self.assertEqual(parts[0][:2], (7, 2))
        self.assertGreater(parts[0][3], below.LIMIT)

    def test_witness(self):
        with self.assertRaisesRegex(ValueError, "joined"):
            below.components({below.FIRST})
        with self.assertRaisesRegex(ValueError, "outer"):
            below.components({(40043789,53553980)})


if __name__ == "__main__":
    unittest.main()
