# /// script
# requires-python = ">=3.9"
# dependencies = []
# ///
"""Small checks for the long-walk proof, including deliberate false statements."""

from contextlib import redirect_stdout
import csv
import gzip
from hashlib import sha256
import io
from itertools import accumulate
import json
from math import isqrt
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import unittest

from verify import (
    DIRECT,
    EVIDENCE,
    FORMAL,
    GUEST36,
    HISTORICAL,
    WIDE_EDGE,
    Route,
    check_axioms,
    count,
    divisors,
    endpoint,
    factors,
    island,
    lucas,
    positions,
    read_back,
    read_piece,
    read_route,
    run_lean,
    sources,
    step_counts,
    threshold,
    verify,
    witness,
)
from verify_axis import AXIS, INPUT, joined, read_branch, read_tail
from verify_finishes import F_INDEX, endings, exits, final_counts, in_slice
from verify_grid import COLUMNS, INNER, OUTER, SIDE, rows
from verify_peak import VIA_J, VIA_L, VIA_H, peak

# The six points in the detached example make a crossing at K = 4.
EXAMPLE = Route(4, 46, 58, [(19, 44), (19, 46), (20, 47), (20, 49), (20, 51), (20, 53)])


def variants(route=EXAMPLE):
    return dict(sources(route, lucas(route.values), jumps=2))


class SourceTests(unittest.TestCase):
    def test_adjacent_grid_hash(self):
        # Recreate tower_table_v1 independently of the campaign executable.
        # The hash is from the width-15,788 profile. See snapshot.cpp.
        low, high = zip(*(rows(i) for i in range(COLUMNS)))
        starts = list(accumulate((b + 1 - a for a, b in zip(low, high)), initial=0))
        self.assertEqual((COLUMNS, starts[-1]), (221_015, 15_450_740))
        table = (
            f"grid_hash_schema=tower_table_v1;R_inner={INNER};R_outer={OUTER}"
            f";R_inner_sq={INNER**2};R_outer_sq={OUTER**2};K=36;S={SIDE};C=6"
            f";offset=0,0;i_min=0;i_max={COLUMNS - 1};tile_count={starts[-1]}"
        )
        for key, values in (("j_low", low), ("j_high", high), ("tower_offset", starts)):
            table += f";{key}=" + ",".join(map(str, values))
        self.assertEqual(
            sha256(table.encode("ascii")).hexdigest(),
            "6e11c1eb7b1ea8ffe73416c17d5c8be784d4aa34ccc7375dff083dfaf618a616",
        )

    def test_recorded_walks(self):
        # The association between public files and Lean literals is outside
        # the kernel. Compare the vectors themselves, including their order.
        with Path(__file__).with_name("checked.csv").open(newline="", encoding="ascii") as f:
            rows = list(csv.DictReader(f))
        filename, digest = HISTORICAL["calibration"]
        original = read_route(EVIDENCE / "witnesses" / filename, digest)
        extended = original.points + [(6_707_370, 79_734_161)]
        manifests = {}
        self.assertTrue(set(HISTORICAL) <= {row["source"] for row in rows})
        for row in rows:
            source, digest = row["source"], row["path_sha256"]
            with self.subTest(source=source, path_sha256=digest):
                if source == "release":
                    self.assertRegex(digest, r"^[0-9a-f]{64}$")
                    file = EVIDENCE / "release" / "measurements" / (digest + ".path.gz")
                elif source in DIRECT or source == "guest36":
                    filename, expected = GUEST36 if source == "guest36" else DIRECT[source][:2]
                    self.assertEqual(digest, expected)
                    file = FORMAL.parent / "verification" / "direct-walk" / filename
                else:
                    filename, expected = HISTORICAL[source]
                    self.assertEqual(digest, expected)
                    file = EVIDENCE / "witnesses" / filename
                route = read_route(file, digest)
                self.assertEqual(route.geometry, f"{row['k_sq']} {row['r_inner']} {row['r_outer']}")
                self.assertEqual(len(route.points), int(row["points"]))
                self.assertEqual(len(route.points) - 1, int(row["jumps"]))
                vector = "".join(f"{x},{y}\n" for x, y in route.points).encode("ascii")
                self.assertEqual(sha256(vector).hexdigest(), row["coordinates_sha256"])
                args = row["arguments"]
                if row["proof"] == "same_vector":
                    self.assertEqual(args.split()[0], "calibration")
                    self.assertEqual((route.k, route.ri), (36, 80_000_000))
                    self.assertTrue(15_782 <= route.ro - route.ri <= 15_787)
                    self.assertEqual(route.points, extended)
                else:
                    self.assertEqual(row["proof"], "route")
                    self.assertEqual(args.split()[0], digest if source == "release" else source)
                    self.assertEqual(witness(args.split()[0]), (file, digest))
                manifest = row["manifest_sha256"]
                self.assertRegex(manifest, r"^[0-9a-f]{64}$")
                self.assertEqual(manifests.setdefault(args, manifest), manifest)

    def test_trial_division_block(self):
        # The larger K40 table spans many blocks. Test both sides of a seam.
        seam = (1 << 22) + 2
        end = seam + 100
        actual = divisors(2 * (end - 2) ** 2)
        expected = [n for n in range(seam - 100, end) if all(n % q for q in range(2, isqrt(n) + 1))]
        self.assertEqual([p for p in actual if p >= seam - 100], expected)

    def test_carmichael_remainder(self):
        # At the 3,210th jump of the walk to J a predecessor leads to
        # 4,920,493. The old Fermat filter stopped too soon on 410,041.
        n = 4_920_493
        expected = [2, 2, 3, 41, 73, 137]
        self.assertEqual(list(factors(n, divisors(n))), expected)
        self.assertEqual(lucas([n])[n][1], expected)

    def test_edge_fork(self):
        folder = EVIDENCE / "release" / "measurements"
        routes = {}
        with (folder / "runs.csv").open(newline="", encoding="ascii") as f:
            for row in csv.DictReader(f):
                if row["row"] not in {"edge36-w32768", "edge36-w65536"}:
                    continue
                digest = row["path_sha256"]
                self.assertRegex(digest, r"^[0-9a-f]{64}$")
                route = read_route(folder / (digest + ".path.gz"), digest)
                width = int(row["width"])
                self.assertEqual((route.k, route.ri), (36, 66_869_528))
                self.assertEqual(route.ro - route.ri, width)
                self.assertEqual(len(route.points), int(row["points"]))
                self.assertEqual(route.points[0], (40_589, 66_869_520))
                self.assertLess(58_086_090**2 + 33_129_139**2, route.ri**2)
                conditional, _ = island(route)
                self.assertIn("(verified : Island.Outline.Checked columns)", conditional)
                routes[width] = route.points
        first, second = routes[32_768], routes[65_536]
        folder = FORMAL.parent / "verification" / "island"
        report = json.loads((folder / "checked.json").read_bytes())
        self.assertEqual(report["k_sq"], 36)
        self.assertEqual(tuple(report["seed"]), first[0])
        self.assertEqual(report["result"], "SEPARATED")
        self.assertEqual(report["tested_sites"], 27_390_657)
        self.assertEqual(
            sha256((folder / "island.cut").read_bytes()).hexdigest(),
            "57a96cb69818be2548144b3b4622de814bc79b08cc9ea4db8128d33bbb75d5e3",
        )
        self.assertEqual((len(first), len(second)), (42_908, 62_636))
        self.assertEqual(first[:42_878], second[:42_878])
        self.assertEqual(first[42_877:42_879], [(892, 66_902_183), (893, 66_902_188)])
        self.assertEqual(second[42_878:42_880], [(888, 66_902_183), (883, 66_902_180)])
        self.assertTrue(set(first[42_878:]).isdisjoint(second[42_878:]))

    def test_reflected_sites(self):
        wide = EVIDENCE / "release" / "measurements" / (WIDE_EDGE + ".path.gz")
        route = read_route(wide, WIDE_EDGE)
        index, branch = read_branch()
        tail = read_tail(route)
        side = joined(route, index, branch, tail)
        self.assertEqual(len(branch) - 1, 91)
        self.assertEqual(len(tail) - 1, 30)
        self.assertEqual(len(side), 121)
        self.assertEqual(branch[-2:], [(1, 66_903_160), AXIS])
        all_sites = route.points + side
        self.assertEqual([p for p in all_sites if p[0] == 0], [AXIS])
        reflected = set(all_sites) | {(-x, y) for x, y in all_sites}
        self.assertEqual(len(reflected), 125_513)
        with self.assertRaisesRegex(ValueError, "mismatched branch"):
            joined(route, index + 1, branch, tail)
        with self.assertRaisesRegex(ValueError, "repeats a squared norm"):
            joined(route, index, branch[:-1] + [route.points[0]], tail)
        with TemporaryDirectory() as tmp:
            altered = Path(tmp) / "branch.json"
            altered.write_bytes(INPUT.read_bytes() + b"\n")
            with self.assertRaisesRegex(ValueError, "wrong axis branch SHA"):
                read_branch(altered)

    def test_moving_collar(self):
        filename, digest, _ = DIRECT["direct-k40"]
        walk = read_route(FORMAL.parent / "verification" / "direct-walk" / filename, digest)
        u, v, d = endings(walk)
        t = walk.points[-1]

        def norm(point):
            return point[0] ** 2 + point[1] ** 2

        def fits(x, y, k):
            excess = x - y - k
            return excess <= 0 or excess * excess <= 4 * k * y

        steps = {x * x + y * y for x in range(8) for y in range(8) if (x + y) % 2 == 0}
        self.assertTrue(steps.isdisjoint(range(41, 50)))
        for k in range(40, 50):
            for inner in (854_999_999, 855_000_000):
                self.assertTrue(fits(norm(walk.points[0]), inner**2, k))
            self.assertTrue(fits(855_184_848**2, norm(t), k))
            self.assertFalse(fits(855_184_850**2, norm(t), k))
            finishes = [p for p in [t, u[-1], v[-1], d[-1]] if fits(855_184_849**2, norm(p), k)]
            self.assertEqual(finishes, [] if k < 42 else [t] if k < 48 else [t, u[-1]])

    def test_alternative_finishes(self):
        filename, digest, _ = DIRECT["direct-k40"]
        folder = FORMAL.parent / "verification" / "direct-walk"
        walk = read_route(folder / filename, digest)
        tails = endings(walk)
        u, v, fourth = tails
        self.assertEqual(u[:23], v[:23])
        self.assertEqual(len(set(u) & set(v)), 23)
        self.assertEqual(walk.points[F_INDEX], (599_595_626, 609_775_445))
        tip = walk.points[-1]
        # The decoder follows the largest split at or below the query.
        # B lies just below U by squared norm, with no original site between.
        b = (tip[0] - 4, tip[1] - 4)
        self.assertEqual(walk.points[162_854], b)
        self.assertNotIn(u[-1], walk.points)
        norm_u = u[-1][0] ** 2 + u[-1][1] ** 2
        self.assertEqual(max(n for n in walk.values if n < norm_u), b[0] ** 2 + b[1] ** 2)
        hidden = {
            (tip[0] + x, tip[1] + y) for x, y in [(-13, -9), (-7, -7), (-4, -4), (-1, -5), (0, 0)]
        }
        cases = [
            (u, (599_595_685, 609_775_474), 162_870, 38_676, 58_068, 855_184_848),
            (v, (599_595_700, 609_775_459), 162_864, 38_674, 58_065, 855_184_848),
            (fourth, (599_595_692, 609_775_465), 162_866, 38_675, 58_066, 855_184_846),
        ]
        for tail, finish, jumps, full, inward, radius in cases:
            pts = walk.points[: F_INDEX + 1] + tail
            lengths = [(x - a) ** 2 + (y - b) ** 2 for (x, y), (a, b) in zip(pts, pts[1:])]
            self.assertEqual((len(lengths), max(lengths), lengths.count(40)), (jumps, 40, full))
            self.assertEqual(len(set(pts)), jumps + 1)
            self.assertEqual(pts[-1], finish)
            self.assertTrue(hidden.isdisjoint(pts))
            norms = [x * x + y * y for x, y in pts]
            self.assertEqual(sum(a > b for a, b in zip(norms, norms[1:])), inward)
            self.assertEqual(max(norms), norms[-1])
            self.assertLessEqual(max(norms), radius**2)
            d = radius**2 - norms[-1] - 40
            self.assertTrue(d <= 0 or d * d <= 160 * norms[-1])
            farther = (radius + 1) ** 2 - norms[-1] - 40
            self.assertTrue(farther > 0 and farther * farther > 160 * norms[-1])
        self.assertEqual(len(set(walk.points) | set(u) | set(v) | hidden), 162_898)
        self.assertEqual(v[:28], fourth[:28])
        self.assertEqual(len(set(walk.points) | set(u) | set(v) | set(fourth) | hidden), 162_901)
        self.assertIn("theorem three", exits(walk, tails)[0])
        extra, _ = final_counts(walk, tails)
        self.assertIn("sites.length = 162898", extra)
        self.assertIn("sites.length = 162901", extra)
        self.assertIn("theorem four_at_D", extra)
        with TemporaryDirectory() as tmp:
            bad = Path(tmp) / "wrong.json"
            bad.write_bytes((folder / "last-metre.json").read_bytes() + b"\n")
            with self.assertRaisesRegex(ValueError, "wrong last-metre SHA"):
                endings(walk, bad)

    def test_direct_forty(self):
        filename, digest, label = DIRECT["direct-k40"]
        self.assertEqual(label, "Forty")
        file = FORMAL.parent / "verification" / "direct-walk" / filename
        route = read_route(file, digest)
        self.assertEqual((route.k, route.ri), (40, 855_000_001))
        pts = route.points
        norms = [x * x + y * y for x, y in pts]
        self.assertEqual(len(set(norms)), len(pts))
        self.assertEqual(max(norms), norms[-1])
        self.assertLessEqual(route.ri**2, min(norms))
        self.assertLessEqual(max(norms), route.ro**2)
        limit = 825_296_609**2 + 125_815_370**2
        self.assertLess(limit, route.ri**2)

        def within(x, y):
            d = x - y - 40
            return d <= 0 or d * d <= 160 * y

        self.assertTrue(within(norms[0], route.ri**2))
        self.assertTrue(within(route.ro**2, norms[-1]))
        self.assertFalse(within((route.ro + 1) ** 2, norms[-1]))
        lengths = [(x - a) ** 2 + (y - b) ** 2 for (x, y), (a, b) in zip(pts, pts[1:])]
        self.assertGreater(min(lengths), 0)
        self.assertEqual(max(lengths), 40)
        statement, _ = endpoint(route, "direct-k40")
        self.assertNotIn("Radius.Forty.Wide", statement)
        self.assertNotIn("theorem exact_integer", statement)
        self.assertIn(f"(le : w ≤ {route.ro - route.ri})", statement)
        self.assertEqual(min(x for x, _ in pts), 599_498_562)
        self.assertTrue(all(x >= 595_312_262 for tail in endings(route) for x, _ in tail))
        restricted, _ = in_slice(route)
        self.assertEqual(restricted.count("private theorem right"), 637)
        self.assertIn("Slice63.Wide (normSq T)", restricted)
        self.assertIn("Slice63.Residual (normSq D)", restricted)
        self.assertIn("Crosses Slice63.Prime", restricted)
        self.assertNotIn("Crosses GPrime", restricted)
        self.assertIn("SeedReach GPrime 40 z → normSq z ≤ normSq", statement)
        with self.assertRaisesRegex(ValueError, "wrong K40 shell"):
            endpoint(EXAMPLE, "direct-k40")

    def test_peak(self):
        filename, digest, _ = DIRECT["direct-far40"]
        file = FORMAL.parent / "verification" / "direct-walk" / filename
        route = read_route(file, digest)
        self.assertEqual(route.geometry, "40 855000001 855208013")
        self.assertEqual(route.points[0], (98_285_235, 849_332_104))
        self.assertEqual(route.points[3210], (98_289_106, 849_338_855))
        self.assertEqual(route.points[-4], (98_423_875, 849_525_428))
        self.assertEqual(route.points[-3:], VIA_J)
        self.assertEqual(min(x for x, y in route.points), 98_285_207)
        self.assertEqual(max(x for x, y in route.points), 98_424_140)
        stem = route.points[:-3]
        self.assertEqual(len(stem), 184_310)
        self.assertEqual(len(set(route.points + VIA_L + VIA_H)), 184_318)

        def fits(x, y, k):
            delta = x - y - k
            return delta <= 0 or delta * delta <= 4 * k * y

        cases = [
            (VIA_J, 184_312, 44_637, 67_136, 731_380_735_381_615_493, 855_208_013),
            (VIA_L, 184_312, 44_637, 67_136, 731_380_734_739_382_369, 855_208_013),
            (VIA_H, 184_313, 44_638, 67_137, 731_380_732_522_367_293, 855_208_011),
        ]
        for ending, jumps, full, inward, m, radius in cases:
            pts = stem + ending
            lengths = [(x - a) ** 2 + (y - b) ** 2 for (x, y), (a, b) in zip(pts, pts[1:])]
            self.assertEqual((len(lengths), max(lengths), lengths.count(40)), (jumps, 40, full))
            self.assertEqual(len(set(pts)), jumps + 1)
            norms = [a * a + b * b for a, b in pts]
            self.assertEqual(sum(a > b for a, b in zip(norms, norms[1:])), inward)
            self.assertGreaterEqual(min(norms), route.ri**2)
            self.assertEqual(norms[-1], m)
            self.assertEqual(max(norms), m)
            self.assertLessEqual(m, 855_208_011**2)
            self.assertTrue(fits(norms[0], route.ri**2, 40))
            self.assertTrue(fits(norms[0], 855_000_000**2, 40))
            self.assertTrue(fits(radius**2, m, 40))
            self.assertFalse(fits((radius + 1) ** 2, m, 40))
            for k in range(40, 50):
                self.assertEqual(fits(855_208_014**2, m, k), ending == VIA_J and k >= 48)
        body, names = endpoint(route, "direct-far40")
        self.assertIn("exact_integer", names)
        self.assertIn("Radius.Forty.Wide 731380735381615493", body)
        self.assertIn("↔ w ≤ 208012", body)
        branch, names = peak(route)
        self.assertIn("above_T", names)
        self.assertIn("¬ Forty.Wide (normSq LastFour.T)", branch)
        self.assertIn("sites.length = 184318", branch)
        self.assertIn("PeakPair.Residual (normSq H)", branch)
        self.assertIn("theorem shifted_flip", branch)
        route.points[-3:] = VIA_L
        with self.assertRaisesRegex(ValueError, "wrong last three jumps"):
            peak(route)

    def test_guest36(self):
        route = read_route(*witness("guest36"))
        self.assertEqual(route.geometry, "36 66607390 66869534")
        self.assertEqual(len(route.points), 280_810)
        self.assertEqual(route.points[0], (12_421_548, 65_438_905))
        self.assertEqual(route.points[-1], (12_460_245, 65_698_378))
        reported = 58_086_090**2 + 33_129_139**2
        norms = [a * a + b * b for a, b in route.points]
        self.assertEqual([i for i, n in enumerate(norms) if n > reported], [280_808, 280_809])
        self.assertEqual(norms[-1], max(norms))
        self.assertEqual(norms[-1] - reported, 874_921_488)
        self.assertEqual(route.ro**2 - norms[-1], 86_247)
        self.assertEqual(isqrt(norms[-1]) + 6 - route.ri, 262_149)
        with self.assertRaisesRegex(ValueError, "known name"):
            witness("guest36.json.gz")

    def test_direct_tips(self):
        for name, (filename, digest, label) in DIRECT.items():
            if label in {"Forty", "FarForty"}:
                continue
            with self.subTest(walk=name):
                file = FORMAL.parent / "verification" / "direct-walk" / filename
                route = read_route(file, digest)
                side = "high" if label == "High" else "lower"
                folder = FORMAL.parent / "verification" / "direct-annulus" / "evidence"
                scan = json.loads((folder / (side + ".json")).read_bytes())
                self.assertEqual(scan["scope"], "FULL")
                self.assertEqual(scan["inner"], route.ri)
                self.assertEqual(tuple(scan["farthest"]), route.points[-1])
                self.assertEqual(scan["first_outer_without_candidate_crossing"], route.ro + 1)
                maximum = scan["max_inner_connected_norm_sq"]
                norms = [x * x + y * y for x, y in route.points]
                self.assertEqual(maximum, norms[-1])
                self.assertEqual(maximum, max(norms))
                self.assertLessEqual((route.ro - 6) ** 2, maximum)
                self.assertLess(maximum, (route.ro - 5) ** 2)
                if label == "High":
                    old_file, old_digest = HISTORICAL["calibration"]
                    old = read_route(EVIDENCE / "witnesses" / old_file, old_digest)
                    extended = old.points + [(6_707_370, 79_734_161)]
                    self.assertNotEqual(extended[0], route.points[0])
                    self.assertEqual(extended[-221:], route.points[-221:])
                    self.assertNotEqual(extended[-222], route.points[-222])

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
            compressed = path.with_suffix(".path.gz")
            compressed.write_bytes(gzip.compress(data))
            self.assertEqual(read_route(compressed, digest), EXAMPLE)
            with self.assertRaisesRegex(ValueError, "wrong SHA"):
                read_route(compressed, sha256(compressed.read_bytes()).hexdigest())
            path.write_bytes(data + b"\n")
            with self.assertRaisesRegex(ValueError, "wrong SHA"):
                read_route(path, digest)
            wrong = data.replace(b'"k_sq": 4', b'"k_sq": 4, "k_sq": 36')
            path.write_bytes(wrong)
            with self.assertRaisesRegex(ValueError, "duplicate JSON"):
                read_route(path, sha256(wrong).hexdigest())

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

    def test_streaming_assembly(self):
        with TemporaryDirectory() as tmp:
            folder = Path(tmp)
            pieces = []
            for name, text in variants().items():
                file = folder / (name + ".lean")
                file.write_text(text, encoding="utf-8")
                if name.startswith("Piece"):
                    first = pieces[-1][-1] if pieces else EXAMPLE.points[0]
                    pieces.append(read_piece(folder, EXAMPLE, len(pieces), first))
                    file.unlink()
            read_back(folder, EXAMPLE, pieces)
            crossing = folder / "Crossing.lean"
            wrong = crossing.read_text().replace("(xs1 ++ xs2)", "(xs2 ++ xs1)")
            crossing.write_text(wrong)
            with self.assertRaisesRegex(ValueError, "pieces out of order"):
                read_back(folder, EXAMPLE, pieces)

    def test_cut_requires_an_adjacent_hypothesis(self):
        with self.assertRaisesRegex(ValueError, "calibration path"):
            threshold(EXAMPLE)
        template = threshold(Route(36, 80_000_000, 80_015_782, [(6_707_371, 79_734_156)]))
        self.assertIn("import Longer", template)
        self.assertIn("(negative : CompleteNegative 15788 (by decide))", template)
        self.assertIn("Calibration v ↔ v ≤ 15787", template)
        alternative = threshold(Route(36, 80_000_000, 80_015_789, []))
        self.assertIn("import Crossing", alternative)
        self.assertIn("(negative : CompleteNegative 15790 (by decide))", alternative)

    def test_revisit(self):
        xs = EXAMPLE.points
        repeated = Route(4, 46, 58, xs[:2] + xs)
        with self.assertRaisesRegex(ValueError, "repeated squared norm"):
            verify(repeated, None, count_sites=True)


class LeanTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        subprocess.run(["lake", "build", "TileOp.WalkExtension"], cwd=FORMAL, check=True)
        subprocess.run(["lake", "build", "TileOp.WalkGrid"], cwd=FORMAL, check=True)

    def check(self, modules, reject=None):
        with TemporaryDirectory() as tmp, redirect_stdout(io.StringIO()):
            directory = Path(tmp).resolve()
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

    def test_one_more_jump(self):
        proof = """import TileOp.WalkExtension
open TileOp Radial Walk Extension

example : Checked 36 80000000 80015782 (6707371,79734156) 1
    [(6707370,79734161)] (6707370,79734161) := extra

example : ∃ z, Edge GPrime 36 previous z ∧ Outer (Oct GPrime) 36 80000000 80015787 z :=
  (one_jump (w := 15787) (by decide)).mpr (by decide)

example : ¬ ∃ z, Edge GPrime 36 previous z ∧ Outer (Oct GPrime) 36 80000000 80015788 z :=
  fun h => (by decide : ¬ 15788 ≤ 15787) ((one_jump (w := 15788) (by decide)).mp h)
"""
        self.check({"OneMore": proof})

    def test_clipped_column_and_wrong_height(self):
        proof = """import TileOp.WalkGrid
open TileOp.Walk.GridAudit

example : hit 48 112 16 2 1 = false := by decide +kernel
example : Tally 80000000 80015788 256 0 1 63 :=
  tally (by decide) (by decide) 312499 312561 1 (by decide +kernel)
"""
        self.check({"Column": proof})
        self.check({"Column": proof.replace("1 63", "1 64")}, "Column")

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

    def test_irrational_jump(self):
        # Norms 13 and 97. The final radius is sqrt(97) + sqrt(40),
        # between 16 and 17. Rounding the jump down to six loses width 13.
        pts = [(2, 3), (4, 9)]
        walk = Route(40, 3, 16, pts)
        files = variants(walk)
        files["StepCounts"] = (
            Path(__file__).with_name("StepCounts.lean").read_text(encoding="utf-8")
        )
        files["Steps"] = step_counts(walk)
        self.check(files)
        self.check(variants(Route(40, 3, 17, pts)), "Crossing")
        self.check(variants(Route(36, 3, 16, pts)), "Piece0")

    def test_false_jump_count(self):
        walk = Route(40, 3, 16, [(2, 3), (4, 9)])
        files = variants(walk)
        files["StepCounts"] = (
            Path(__file__).with_name("StepCounts.lean").read_text(encoding="utf-8")
        )
        files["Steps"] = step_counts(walk).replace("⟨(4, 9), 1, 0⟩", "⟨(4, 9), 1, 1⟩")
        self.check(files, "Steps")

    def test_calibration_prefix(self):
        # The first three published coordinates cross a much narrower shell.
        # Exercise both conditional theorems on this short walk.
        route = Route(
            36,
            80_000_000,
            80_000_018,
            [(6_703_874, 79_718_621), (6_703_871, 79_718_626), (6_703_870, 79_718_631)],
        )
        with TemporaryDirectory() as tmp, redirect_stdout(io.StringIO()):
            save = Path(tmp) / "sources"
            verify(route, save, count_sites=True)
            manifest = (save / "SHA256SUMS").read_text().splitlines()
            self.assertEqual(len(manifest), 6)
            for line in manifest:
                digest, name = line.split()
                self.assertEqual(sha256((save / name).read_bytes()).hexdigest(), digest)
            self.assertNotIn("Lower36Negative", (save / "Crossing.lean").read_text())
            self.assertIn("Lower36Negative", (save / "Separation.lean").read_text())
            self.assertIn("3 ≤ B", (save / "Count.lean").read_text())

    def test_first_landing_beyond_reported(self):
        from verify_guest import last_two

        # Repeat two of the four final primes, then pass the reported radius.
        a, b = (12_460_245, 65_698_366), (12_460_244, 65_698_371)
        c, d = (12_460_249, 65_698_374), (12_460_245, 65_698_378)
        route = Route(36, 66_869_517, 66_869_539, [a, b, a, b, a, b, c, d])
        certs = lucas(route.values)
        extra = last_two(route, jumps=4)
        good = dict(sources(route, certs, jumps=4))
        good["LastTwo"] = extra
        self.check(good)
        # This is still a legal crossing. It now exceeds the distance on jump 2.
        route.points[2] = c
        bad = dict(sources(route, certs, jumps=4))
        bad["LastTwo"] = extra
        self.check(bad, "LastTwo")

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
