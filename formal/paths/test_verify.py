"""Exercise the core checker on short walks, including deliberate failures."""

from contextlib import redirect_stdout
import csv
from hashlib import sha256
import io
import json
from math import isqrt
from pathlib import Path
from shutil import copytree
import subprocess
from tempfile import TemporaryDirectory
import unittest

from verify import (
    HISTORICAL, JUMPS_PER_PIECE, Route, check_axioms, count, divisors, factors, lucas, positions, prepare,
    read_back, read_route, run_lean, sources, verify, witness,
)


# The six points in the detached example make a crossing at K = 4.
EXAMPLE = Route(4, 46, 58, [(19, 44), (19, 46), (20, 47), (20, 49), (20, 51), (20, 53)])


def variants(route=EXAMPLE):
    return dict(sources(route, lucas(route.values), jumps=2))


class SourceTests(unittest.TestCase):
    def test_recorded_walks(self):
        with Path(__file__).with_name("checked.csv").open(newline="", encoding="ascii") as f:
            rows = list(csv.DictReader(f))
        self.assertCountEqual([row["source"] for row in rows], HISTORICAL)
        for row in rows:
            with self.subTest(source=row["source"]):
                file, digest = witness(row["source"])
                route = read_route(file, digest)
                self.assertEqual(row["path_sha256"], digest)
                self.assertEqual(route.geometry, f"{row['k_sq']} {row['r_inner']} {row['r_outer']}")
                self.assertEqual(len(route.points), int(row["points"]))
                self.assertEqual(len(route.points) - 1, int(row["jumps"]))
                starts = range(0, len(route.points) - 1, JUMPS_PER_PIECE)
                self.assertEqual(len(starts), int(row["pieces"]))
                self.assertRegex(row["manifest_sha256"], r"^[0-9a-f]{64}$")
                vector = "".join(f"{x},{y}\n" for x, y in route.points).encode("ascii")
                self.assertEqual(sha256(vector).hexdigest(), row["coordinates_sha256"])

    def test_trial_division_block(self):
        # Test both sides of a seam.
        seam = (1 << 22) + 2
        end = seam + 100
        actual = divisors(2 * (end - 2) ** 2)
        expected = [n for n in range(seam - 100, end) if all(n % q for q in range(2, isqrt(n) + 1))]
        self.assertEqual([p for p in actual if p >= seam - 100], expected)

    def test_carmichael_remainder(self):
        # A Fermat test alone cannot justify stopping at 410,041.
        n = 4_920_493
        expected = [2, 2, 3, 41, 73, 137]
        self.assertEqual(list(factors(n, divisors(n))), expected)
        self.assertEqual(lucas([n])[n][1], expected)

    def test_digest_and_json(self):
        obj = dict(
            k_sq=4,
            r_inner=46,
            r_outer=58,
            region="full-octant",
            schema_version=1,
            path=[dict(a=a, b=b) for a, b in EXAMPLE.points],
        )
        with TemporaryDirectory() as tmp:
            path = Path(tmp) / "tiny.json"
            data = json.dumps(obj).encode()
            digest = sha256(data).hexdigest()
            path.write_bytes(data)
            self.assertEqual(read_route(path, digest), EXAMPLE)
            path.write_bytes(data + b"\n")
            with self.assertRaisesRegex(ValueError, "wrong SHA"):
                read_route(path, digest)
            wrong = data.replace(b'"k_sq": 4', b'"k_sq": 4, "k_sq": 36')
            path.write_bytes(wrong)
            with self.assertRaisesRegex(ValueError, "duplicate JSON"):
                read_route(path, sha256(wrong).hexdigest())

            for key, value in (("k_sq", True), ("r_inner", 46.0), ("r_outer", -1),
                               ("path", [{"a": 1.0, "b": 2}, {"a": 7, "b": 8}]),
                               ("path", [{"a": 1, "b": 2}, {"a": 7, "b": 6}]),
                               ("path", [{"a": 1, "b": 2}, {"a": 7, "b": 8, "c": 9}])):
                with self.subTest(key=key, value=value):
                    bad = json.dumps({**obj, key: value}).encode()
                    path.write_bytes(bad)
                    with self.assertRaises(ValueError):
                        read_route(path, sha256(bad).hexdigest())

    def test_axioms(self):
        empty = "'TileOp.PaperRoute.clean' does not depend on any axioms"
        check_axioms(empty, ("clean",))
        with self.assertRaisesRegex(ValueError, "axiom audit"):
            check_axioms(empty + "\n" + empty, ("clean",))
        with self.assertRaisesRegex(ValueError, "axiom audit"):
            check_axioms("'TileOp.PaperRoute.route' depends on axioms: [unapproved]", ("route",))
        with self.assertRaisesRegex(ValueError, "axiom audit"):
            check_axioms(empty, ("missing",))

    def test_coordinate_readback(self):
        with TemporaryDirectory() as tmp:
            root = Path(tmp)
            modules = variants()
            for name, text in modules.items():
                (root / (name + ".lean")).write_text(text, encoding="utf-8")
            read_back(root, EXAMPLE)
            # Change only a middle coordinate, keeping joins and lengths intact.
            altered = modules["Piece0"].replace("(19, 46)", "(20, 45)")
            (root / "Piece0.lean").write_text(altered, encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "coordinates differ"):
                read_back(root, EXAMPLE)

    def test_piece_order(self):
        with TemporaryDirectory() as tmp:
            folder = Path(tmp)
            for name, text in variants().items():
                (folder / (name + ".lean")).write_text(text, encoding="utf-8")
            read_back(folder, EXAMPLE)
            crossing = folder / "Crossing.lean"
            wrong = crossing.read_text().replace("(xs1 ++ xs2)", "(xs2 ++ xs1)")
            crossing.write_text(wrong)
            with self.assertRaisesRegex(ValueError, "pieces out of order"):
                read_back(folder, EXAMPLE)

    def test_revisit(self):
        xs = EXAMPLE.points
        repeated = Route(4, 46, 58, xs[:2] + xs)
        with self.assertRaisesRegex(ValueError, "repeated squared norm"):
            verify(repeated)


class LeanTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        folder = TemporaryDirectory()
        cls.addClassCleanup(folder.cleanup)
        cls.library = Path(folder.name).resolve()
        with redirect_stdout(io.StringIO()):
            prepare(cls.library)

    def check(self, modules, reject=None):
        with TemporaryDirectory() as tmp, redirect_stdout(io.StringIO()):
            directory = Path(tmp).resolve() / "example"
            copytree(self.library, directory)
            for name, text in modules.items():
                (directory / (name + ".lean")).write_text(text, encoding="utf-8")
                if name == reject:
                    with self.assertRaises(subprocess.CalledProcessError) as error:
                        run_lean(directory, name)
                    self.assertIn("error:", error.exception.output)
                    return
                run_lean(directory, name)
            self.assertIsNone(reject, "missing module named for rejection")

    def test_k4(self):
        self.check(variants())

    def test_walk_can_revisit(self):
        xs = EXAMPLE.points
        self.check(variants(Route(4, 46, 58, xs[:2] + xs)))

    def test_corrupt_position(self):
        files = variants()
        files["Positions"] = positions(EXAMPLE).replace("(.leaf 2)", "(.leaf 0)")
        files["Count"] = count(EXAMPLE, jumps=2)
        self.check(files, "Count")

    def test_axis(self):
        tiny = Route(2, 1, 9, [(1, 2), (0, 3), (1, 4), (2, 5), (1, 6), (2, 7), (3, 8)])
        self.check(variants(tiny))

    def test_calibration_prefix(self):
        # The first three published coordinates cross a much narrower shell.
        route = Route(
            36,
            80_000_000,
            80_000_018,
            [(6_703_874, 79_718_621), (6_703_871, 79_718_626), (6_703_870, 79_718_631)],
        )
        with TemporaryDirectory() as tmp, redirect_stdout(io.StringIO()):
            save = Path(tmp) / "sources"
            verify(route, save)
            manifest = (save / "SHA256SUMS").read_text().splitlines()
            self.assertEqual(len(manifest), 5)
            for line in manifest:
                digest, name = line.split()
                self.assertEqual(sha256((save / name).read_bytes()).hexdigest(), digest)
            self.assertIn("Indexed routeIndex 0 3", (save / "Count.lean").read_text())
            self.assertIn("Crosses GPrime 36 80000000 80000018", (save / "Crossing.lean").read_text())

    def test_bad_lucas_base(self):
        files = variants()
        files["Shared"] = files["Shared"].replace("check_sound 2 1", "check_sound 2 0")
        self.check(files, "Shared")

    def test_bad_site(self):
        files = variants()
        # The modified jumps have squared lengths 2 and 4. Both are legal,
        # but the new site's norm is 2425 and its certificate is wrong.
        files["Piece0"] = files["Piece0"].replace("(19, 46)", "(20, 45)")
        self.check(files, "Piece0")

    def test_missing_certificate(self):
        files = variants()
        files["Piece0"] = files["Piece0"].replace("⟨2477, p2477⟩,", "")
        self.check(files, "Piece0")

    def test_bad_axis_prime(self):
        # The coordinate 5 is prime, but is 1 modulo 4.
        self.check(variants(Route(36, 1, 16, [(1, 2), (0, 5)])), "Piece0")

    def test_zero_jump(self):
        xs = EXAMPLE.points
        self.check(variants(Route(4, 46, 58, xs[:1] + xs)), "Piece0")

    def test_long_jump(self):
        # All points are genuine Gaussian primes, but the jump from the
        # first straight to the third has squared distance 10 > 4.
        xs = EXAMPLE.points
        self.check(variants(Route(4, 46, 58, xs[:1] + xs[2:])), "Piece0")

    def test_broken_join(self):
        files = variants()
        files["Crossing"] = files["Crossing"].replace("piece1 piece2", "piece2 piece1")
        self.check(files, "Crossing")

    def test_false_count(self):
        files = variants()
        files["Crossing"] = files["Crossing"].replace(" 5 landings", " 6 landings")
        self.check(files, "Crossing")

    def test_wrong_inner_collar(self):
        self.check(variants(Route(4, 45, 58, EXAMPLE.points)), "Crossing")

    def test_wrong_outer_collar(self):
        # (20,53) is under radius 57, outside the changed collar.
        self.check(variants(Route(4, 46, 59, EXAMPLE.points)), "Crossing")


if __name__ == "__main__":
    unittest.main()
