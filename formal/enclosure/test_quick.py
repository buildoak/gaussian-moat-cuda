"""Try to break the enclosure and the walk without changing any file."""

import json
import unittest

import quick as q


class Enclosure(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.raw = (q.CURVES / "below.txt").read_bytes()
        cls.sites, cls.primes = q.starts(cls.raw)
        cls.shape = (q.HERE / "shape.json").read_bytes()
        cls.A, cls.B = q.columns(json.loads(cls.shape))
        cls.divisors = (q.HERE / "divisors.txt").read_bytes()
        cls.path = q.read_path((q.HERE / "road.csv").read_bytes())

    def test_the_two_files(self):
        rows, path = q.check()
        self.assertEqual(rows, json.loads(self.shape))
        self.assertEqual(path, self.path)
        self.assertIsInstance(path[0], tuple)

    def test_missing_interval(self):
        with self.assertRaisesRegex(ValueError, "number of intervals"):
            q.starts(self.raw.split(b"\n", 1)[1])

    def test_repeated_column(self):
        rows = json.loads(self.shape)
        with self.assertRaisesRegex(ValueError, "column"):
            q.columns([rows[0], *rows])

    def test_non_integer_bound(self):
        rows = json.loads(self.shape)
        rows[0][2][0][0] = float(rows[0][2][0][0])
        with self.assertRaisesRegex(ValueError, "invalid"):
            q.columns(rows)

    def test_missing_composite(self):
        # Above P there is one more site in the given interval.
        x, y = q.P
        self.assertIn((x, y+1), self.sites - self.primes)
        b = {**self.B, x: self.B[x][:-1]}
        with self.assertRaisesRegex(ValueError, "coverage"):
            q.cover(self.A, b, self.sites, self.primes)

    def test_wrongly_include_P(self):
        x, y = q.P
        b = {**self.B, x: [*self.B[x], [y, y]]}
        with self.assertRaisesRegex(ValueError, "coverage"):
            q.cover(self.A, b, self.sites, self.primes)

    def test_losing_a_prime(self):
        a = {**self.A, q.RUNNER[0]: []}
        with self.assertRaisesRegex(ValueError, "outside A"):
            q.cover(a, self.B, self.sites, self.primes)

    def test_six_to_the_left(self):
        # A contains (39408844,53309591). Its westernmost possible landing
        # has norm divisible by 5. Even that landing must be marked in B.
        self.assertEqual(self.A[39_408_844], [[53_309_591, 53_309_591]])
        self.assertEqual(q.norm((39_408_838, 53_309_591)) % 5, 0)
        with self.assertRaisesRegex(ValueError, "dx = -6"):
            q.jumps(self.A, {**self.B, 39_408_838: []})

    def test_too_far_or_too_short(self):
        for delta, reason in [(1, "bound at H"), (-1, "attain the bound")]:
            with self.subTest(delta=delta):
                rows = json.loads(self.shape)
                top = next(a[-1] for x, a, _ in rows if x == q.H[0])
                self.assertEqual(top[1], q.H[1])
                top[1] += delta
                with self.assertRaisesRegex(ValueError, reason):
                    q.columns(rows)

    def test_wrong_divisor(self):
        # Fermat would still rule out this landing. The first check must
        # catch a forged divisor, including the two trivial divisors.
        first, rest = self.divisors.split(b"\n", 1)
        self.assertEqual(first, b"39408838 5")
        for d in (0, 1, 2, q.norm((39_408_838, 53_309_591))):
            with self.subTest(d=d):
                bad = f"39408838 {d}\n".encode() + rest
                with self.assertRaisesRegex(ValueError, "bad divisor"):
                    q.margin(self.A, self.B, bad)

    def test_missing_divisor(self):
        bad = self.divisors.replace(b"39408838 5\n", b"39408838\n", 1)
        with self.assertRaisesRegex(ValueError, "divisor row"):
            q.margin(self.A, self.B, bad)

    def test_passes_fermat_despite_proper_divisor(self):
        # 9² + 32² = 1105 = 5 × 13 × 17. The second check has its own
        # failure mode. Passing Fermat does not establish primality.
        self.assertFalse(q.prime(1_105))
        self.assertEqual(pow(2, 1_104, 1_105), 1)
        with self.assertRaisesRegex(ValueError, "no exclusion"):
            q.margin({9: []}, {9: [[32, 32]]}, b"9 5\n")

    def test_composite_detour(self):
        path = self.path.copy()
        path[1] = (39_409_466, 53_308_594)
        # Now the first two jumps both have length five.
        self.assertTrue(q.contains(self.A, path[1]))
        with self.assertRaisesRegex(ValueError, "composite at position 1"):
            q.road(path, self.A, self.primes)

    def test_too_far_in_one_jump(self):
        path = self.path.copy()
        path[1], path[2] = path[2], path[1]
        with self.assertRaisesRegex(ValueError, "bad jump 1"):
            q.road(path, self.A, self.primes)

    def test_start_at_the_wrong_point(self):
        path = self.path.copy()
        path[116], path[117] = path[117], path[116]
        with self.assertRaisesRegex(ValueError, "landmarks"):
            q.road(path, self.A, self.primes)


if __name__ == "__main__":
    unittest.main()
