"""Independent path enumeration, malformed certificates and coverage checks."""

import csv
from pathlib import Path
import tempfile
import unittest

import replay as r


class TurnTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.sites, cls.primes = r.read_sites(r.HERE/"landings.csv")
        cls.result = r.replay()

    def test_enumerate_shortest(self):
        # Enumerate all 720 walks explicitly without using the stored path
        # counts. Reconstruct legal edges from squared distances.
        start = (0, 0)
        walks = [(start,)]
        for layer in self.result["layers"][1:]:
            walks = [w+(q,) for w in walks for q in layer
                     if 0 < (w[-1][0]-q[0])**2 + (w[-1][1]-q[1])**2 <= 34]
        self.assertEqual(len(walks), 720)
        self.assertEqual(len(set(walks)), 720)
        self.assertEqual(len({p for w in walks for p in w}), 60)
        self.assertEqual(len({w[:35] for w in walks}), 120)
        self.assertEqual(len({w[34:] for w in walks}), 6)
        farthest = [min(p[0] for p in w) for w in walks]
        self.assertEqual((farthest.count(-66), farthest.count(-67)), (480, 240))
        for w in walks:
            self.assertEqual((w[-1], len(w), len(set(w))), ((-48, -54), 44, 44))
            self.assertEqual([i for i, p in enumerate(w) if p[0] < -54], list(range(35, 42)))

    def test_all_levels(self):
        d = {p: self.sites[p][0] for p in self.primes}
        self.assertEqual(self.result["rightmost"], [-59, -61, -65, -66, -64, -59, -57])
        d[-54, -40] = 38
        with self.assertRaisesRegex(ValueError, "rightmost"):
            r.outside(d)

    def test_wrong_labels(self):
        for field in (0, 1):
            sites = dict(self.sites)
            label = list(sites[r.Z])
            label[field] -= 1
            sites[r.Z] = tuple(label)
            with self.assertRaisesRegex(ValueError, "wrong distance or count"):
                r.distances(sites, self.primes)

    def test_jump_coverage(self):
        sites = dict(self.sites)
        del sites[5, 3]
        with self.assertRaisesRegex(ValueError, "incomplete"):
            r.distances(sites, self.primes)
        with self.assertRaisesRegex(ValueError, "missing neighbour"):
            r.local_component(sites, self.primes)

    def test_false_prime(self):
        # Both absolute coordinates are even.
        with self.assertRaisesRegex(ValueError, "composite"):
            r.verify_primes({(1, 0)})

    def test_pair_coverage(self):
        sites, primes = r.read_sites(r.HERE/"pair34.csv", pair=True)
        sites[0, 0] = sites.pop((3, -3))
        with self.assertRaisesRegex(ValueError, "missing a possible landing"):
            r.pair_check(sites, primes)

    def test_bad_rows(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp)/"modified.csv"
            for column, value, error in [
                (2, "123456", "wrong norm"),
                (3, "1", "bad divisor"),
                (3, "2", "bad divisor"),
                (3, "589977353865673", "bad divisor"),
            ]:
                with (r.HERE/"pair34.csv").open() as source:
                    rows = list(csv.reader(source))
                rows[1][column] = value
                with path.open("w", newline="") as out:
                    csv.writer(out).writerows(rows)
                with self.assertRaisesRegex(ValueError, error):
                    r.read_sites(path, pair=True)


if __name__ == "__main__":
    unittest.main()
