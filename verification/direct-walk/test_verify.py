# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Exercise the path checker independently of file hashes and search code."""

import json
from hashlib import sha256
from itertools import pairwise
from pathlib import Path
import tempfile
import unittest

from verify import (
    CASES, EVIDENCE, HERE, bound_bytes, check_one_more, check_path, checksums, cutoff,
    load_sweep, match_far40, match_k40, match_sweep, match_tip, norm, outer_threshold, point, prime,
    record_interval, record_tip, search_options, unique,
)


def tiny():
    points = [(0, 23), (2, 27), (2, 33), (3, 38), (0, 43), (0, 47)]
    return dict(schema_version=1, k_sq=36, region="full-octant", source="test",
                r_inner=19, r_outer=53, path=[dict(a=x, b=y) for x, y in points])


def short40():
    # A seven-site K=40 crossing obtained from a 256-column slice near the axis.
    points = [(92, 7), (97, 10), (99, 16), (97, 18), (95, 24), (100, 27), (97, 32)]
    return dict(schema_version=1, k_sq=40, region="full-octant", source="test",
                r_inner=855000001, r_outer=855000038,
                path=[dict(a=x, b=855000000+y) for x, y in points])


def partial(a=0, b=256):
    # Only the fields consumed by the path checker.
    return dict(schema="direct40-superset-v1", k_sq=40, inner=855000001, outer=855262145,
                scope="SLICE", result="SLICE_ONLY", x_begin=a, x_end=b, full_x_end=604761663,
                max_inner_connected_norm_sq=731025054720010433, farthest=[97, 855000032],
                first_outer_without_candidate_crossing=None, nested=[])


class WalkTests(unittest.TestCase):
    def test_one_piece_does_not_bound_the_whole_octant(self):
        from three_jumps import endings, stage, translate
        walk = json.loads(bound_bytes(HERE/"far40.json", checksums(HERE/"SHA256SUMS")["far40.json"]))
        peak, inward = check_path(walk)
        match_far40(walk, peak, inward)
        whole = load_sweep("far40")
        match_sweep("far40", walk, peak, whole)
        last = load_sweep("k40", last=True)
        self.assertGreater(peak, last["max_inner_connected_norm_sq"])
        with self.assertRaisesRegex(ValueError, "complete full-octant"):
            match_sweep("far40", walk, peak, last)
        old = json.loads((HERE/"k40.json").read_bytes())
        with self.assertRaises(ValueError):
            match_sweep("k40", old, norm(record_tip(last)), whole)
        stage(3210, point(walk["path"][3210]))
        with self.assertRaises(ValueError):
            stage(3210, point(walk["path"][3209]))
        tails = dict(endings(walk))
        self.assertEqual([len(doc["path"]) for doc in tails.values()], [184313,184313,184314])
        cutoff_h = outer_threshold(855208012, 40)
        # W is in this collar too. Substituting it for J is an illegal jump.
        w = translate((-8, 0))
        self.assertTrue(prime(norm(w)))
        self.assertLess(norm(point(tails["H"]["path"][-1])), cutoff_h)
        self.assertGreater(norm(w), cutoff_h)
        u, v = point(walk["path"][-2])
        self.assertGreater((u-w[0])**2+(v-w[1])**2, 40)
        ends = walk["path"][-4:]
        ends[0] = ends[1]
        with self.assertRaises(ValueError):
            next(endings(dict(walk, path=walk["path"][:-4]+ends)))

    def test_k36_paths_and_one_more(self):
        for name, (record, _, _) in CASES.items():
            with self.subTest(name=name):
                doc = json.loads((HERE/f"{name}.json").read_bytes(), object_pairs_hook=unique)
                sweep = json.loads((EVIDENCE/f"{record}.json").read_bytes(), object_pairs_hook=unique)
                peak, inward = check_path(doc)
                self.assertGreater(inward, 0)
                match_sweep(name, doc, peak, sweep)
                with self.assertRaisesRegex(ValueError, "missed outer collar"):
                    check_path(dict(doc, r_outer=doc["r_outer"]+1))

    def test_k40_crossing_without_sweep(self):
        raw = bound_bytes(HERE/"k40.json", checksums(HERE/"SHA256SUMS")["k40.json"])
        doc = json.loads(raw, object_pairs_hook=unique)
        peak, inward = check_path(doc)
        match_k40(doc, peak, inward)
        self.assertEqual(peak-outer_threshold(855184848, 40), 1565834577)
        self.assertEqual(outer_threshold(855184849, 40)-peak, 144535107)
        check_one_more(doc)
        with self.assertRaisesRegex(ValueError, "illegal jump at 7$"):
            check_path(dict(doc, k_sq=36))
        jumps = ((x-a)**2 + (y-b)**2 for (a, b), (x, y) in pairwise(map(point, doc["path"])))
        self.assertEqual(sum(jump == 40 for jump in jumps), 38672)

        # Disable the file digest for these mutations to test the geometry
        # and primality checks themselves.
        points = doc["path"]
        bad = dict(a=599521888, b=609588814)  # Even norm. Both adjacent jumps still fit.
        with self.assertRaisesRegex(ValueError, "nonprime vertex at 1"):
            check_path(dict(doc, path=[points[0], bad, *points[2:]]))
        with self.assertRaisesRegex(ValueError, "repeated vertex at 1"):
            check_path(dict(doc, path=[points[0], *points]))
        with self.assertRaisesRegex(ValueError, "illegal jump at 1"):
            check_path(dict(doc, path=[points[0], *points[2:]]))
        with self.assertRaisesRegex(ValueError, "missed inner collar"):
            check_path(dict(doc, r_inner=854999998))
        with self.assertRaisesRegex(ValueError, "outside annulus at 0"):
            check_path(dict(doc, r_inner=855000005))
        with self.assertRaisesRegex(ValueError, "wrong K=40 walk counts"):
            match_k40(doc, peak, inward+1)
        with self.assertRaisesRegex(ValueError, "wrong K=40 search"):
            match_k40(dict(doc, source="reverse40 independent prime corridor 2048"), peak, inward)

    def test_replay_source(self):
        prefix = "reverse40 independent prime corridor "
        self.assertEqual(search_options(40, prefix+"8192"), ["--corridor", "8192"])
        for value in ("0", "0128", "42", "8193", "10000", "128 --greedy", "128\n"):
            with self.subTest(value=value), self.assertRaisesRegex(ValueError, "unknown search"):
                search_options(40, prefix+value)
        with self.assertRaisesRegex(ValueError, "unknown search"):
            search_options(36, prefix+"128")

    def test_changed_sweep(self):
        doc = json.loads((HERE/"lower.json").read_bytes())
        sweep = json.loads((EVIDENCE/"lower.json").read_bytes())
        peak = norm(point(doc["path"][-1]))
        for field, value in [
            ("inner", sweep["inner"]+1),
            ("outer", sweep["outer"]+1),
            ("x_end", sweep["x_end"]-1),
            ("scope", "SLICE"),
            ("farthest", sweep["farthest"][::-1]),
            ("max_inner_connected_norm_sq", peak+1),
            ("first_outer_without_candidate_crossing", doc["r_outer"]),
        ]:
            with self.subTest(field=field), self.assertRaises(ValueError):
                match_sweep("lower", doc, peak, {**sweep, field: value})

    def test_axis_and_closed_boundary(self):
        self.assertEqual(check_path(tiny()), (47**2, 0))
        with self.assertRaisesRegex(ValueError, "missed outer collar"):
            check_path(dict(tiny(), r_outer=54))
        with self.assertRaisesRegex(ValueError, "missed inner collar"):
            check_path(dict(tiny(), r_inner=16))

    def test_composites_and_axis_rule(self):
        # Both replacement sites are within reach of both neighbours.
        # 1² + 28² = 5 × 157. On the axis, 29 is 1 modulo 4.
        for a, b in [(1, 28), (0, 29)]:
            doc = tiny()
            doc["path"][1] = dict(a=a, b=b)
            with self.subTest(a=a, b=b), self.assertRaisesRegex(ValueError, "nonprime"):
                check_path(doc)

    def test_backtracking_and_missing_vertex(self):
        points = tiny()["path"]
        with self.assertRaisesRegex(ValueError, "repeated vertex"):
            check_path(dict(tiny(), path=points[:2]+points))
        with self.assertRaisesRegex(ValueError, "illegal jump"):
            check_path(dict(tiny(), path=points[:1]+points[2:]))

    def test_shape_and_primality(self):
        with self.assertRaisesRegex(ValueError, "duplicate"):
            json.loads('{"a":2,"a":2,"b":3}', object_pairs_hook=unique)
        for wrong in [True, 1.0, "1", -1]:
            doc = tiny()
            doc["path"][1]["a"] = wrong
            with self.subTest(a=wrong), self.assertRaises(ValueError):
                check_path(doc)
        # This retained candidate in the high sweep even passes base-2 Fermat.
        n = 56571901 * 113143801
        self.assertEqual(pow(2, n-1, n), 1)
        self.assertFalse(prime(n))
        self.assertTrue(prime(2))
        self.assertFalse(prime(1))
        with self.assertRaises(ValueError):
            prime(2**64)

    def test_nonsquare_cutoff(self):
        for n, t in [(731025183315788897, 855000113), (731025678480888233, 855000403)]:
            self.assertEqual(cutoff(n, 40), t)
            self.assertLessEqual(outer_threshold(t, 40), n)
            self.assertGreater(outer_threshold(t+1, 40), n)
        self.assertEqual(outer_threshold(6, 40), 0)
        doc = short40()
        peak, _ = check_path(doc)
        self.assertEqual(peak, 731025054720010433)
        check_one_more(doc)
        with self.assertRaisesRegex(ValueError, "illegal jump"):
            check_path(dict(doc, k_sq=36, r_inner=855000002))
        with self.assertRaisesRegex(ValueError, "missed inner collar"):
            check_path(dict(doc, r_inner=855000000))

    def test_partial_has_no_upper_bound(self):
        doc, rec = short40(), partial()
        peak, _ = check_path(doc)
        record_interval("k40", rec, full=False)
        match_tip("k40", doc, peak, record_tip(rec))
        with self.assertRaisesRegex(ValueError, "full-octant exclusion"):
            match_sweep("k40", doc, peak, rec)
        with self.assertRaisesRegex(ValueError, "wrong tip"):
            match_tip("k40", doc, peak, (98, 855000032))
        with self.assertRaisesRegex(ValueError, "integer cutoff"):
            match_tip("k40", dict(doc, r_outer=855000037), peak, record_tip(rec))
        for changed in [dict(k_sq=36), dict(x_end=False), dict(result="NO_CROSSING_IN_SUPERGRAPH"),
                        dict(first_outer_without_candidate_crossing=855000039),
                        dict(x_end=604761663), dict(scope="FULL")]:
            with self.subTest(changed=changed), self.assertRaises(ValueError):
                record_interval("k40", dict(rec, **changed), full=False)
        with self.assertRaisesRegex(ValueError, "outside sweep"):
            record_tip(partial(98, 256))
        with self.assertRaisesRegex(ValueError, "norm mismatch"):
            record_tip(dict(rec, max_inner_connected_norm_sq=peak+1))

    def test_manifest_and_record_binding(self):
        # Synthetic partition for testing the interface. The full replay and
        # seam checks live in direct-annulus.
        end = 604761663
        pieces = [dict(index=i, record=partial(i*end//2, (i+1)*end//2)) for i in range(2)]
        pieces[1]["record"].update(max_inner_connected_norm_sq=0, farthest=None)
        doc = short40()
        record = dict(partial(), scope="FULL", result="NO_CROSSING_IN_SUPERGRAPH", x_end=end,
                      first_outer_without_candidate_crossing=855000039,
                      nested=[dict(outer=855262145, threshold_sq=outer_threshold(855262145, 40),
                                   candidate_crossing=False)])
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            data = json.dumps(record).encode()
            path = folder/"k40.json"
            path.write_bytes(data)
            digest = sha256(data).hexdigest()
            manifest = dict(schema="direct-annulus-execution-v1", case="k40", mode="chunks",
                            record_sha256=digest, pieces=pieces)

            def install(**changes):
                payload = json.dumps(dict(manifest, **changes)).encode()
                (folder/"k40.manifest.json").write_bytes(payload)
                (folder/"SHA256SUMS").write_text(
                    f"{digest}  k40.json\n{sha256(payload).hexdigest()}  k40.manifest.json\n")

            install()
            peak, _ = check_path(doc)
            match_sweep("k40", doc, peak, load_sweep("k40", folder))
            for changes in [dict(case="lower"), dict(mode="single"), dict(record_sha256="0"*64),
                            dict(pieces=pieces[::-1]), dict(pieces=[])]:
                install(**changes)
                with self.subTest(changes=changes), self.assertRaises(ValueError):
                    load_sweep("k40", folder)
            high = [97, 855000033]
            lost = dict(pieces[0]["record"], farthest=high, max_inner_connected_norm_sq=norm(high))
            install(pieces=[dict(index=0, record=lost), pieces[1]])
            with self.assertRaisesRegex(ValueError, "lost a slice maximum"):
                load_sweep("k40", folder)
            install()
            path.write_bytes(data+b" ")
            with self.assertRaisesRegex(ValueError, "hash mismatch"):
                load_sweep("k40", folder)
            with self.assertRaisesRegex(ValueError, "hash mismatch"):
                bound_bytes(path, digest)
            index = folder/"SHA256SUMS"
            index.write_bytes(index.read_bytes()*2)
            with self.assertRaisesRegex(ValueError, "bad checksum"):
                checksums(index)


if __name__ == "__main__":
    unittest.main()
