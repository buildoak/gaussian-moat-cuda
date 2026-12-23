# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Tamper tests for the release supplement. Use --build and --ranks for native tests."""
from __future__ import annotations

import argparse
from copy import deepcopy
import csv
import gzip
from heapq import nsmallest
from io import StringIO
import json
from pathlib import Path
import shutil
import tempfile
import unittest

from verify import (HERE, HISTORY, QUOTAS, check_ranks, check_record,
                    checksum_text, expected_bz, file_name, packet, parse, replay, sample_map,
                    sample_rank, towers, verify)

BUILD = RANKS = None
FOLDER = HERE / "measurements"


class Inventory(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.folder = FOLDER
        cls.ledger = parse((cls.folder / "records.json").read_bytes())
        cls.attempt = cls.ledger["baseline"]
        cls.row = next(r for r in cls.attempt["rows"] if r["id"] == "k36-span")
        keys = cls.row["original_sha256"]
        cls.raw = gzip.decompress((cls.folder / file_name(keys["samples.tiles.jsonl"], "samples")).read_bytes())
        cls.cert = gzip.decompress((cls.folder / file_name(keys["span-cert.json"], "path")).read_bytes())

    def test_data_checksum_and_index(self):
        with tempfile.TemporaryDirectory() as td:
            base = Path(td)
            (base / "unknown").write_bytes(b"")
            (base / "SHA256SUMS").write_bytes(b"")
            with self.assertRaisesRegex(ValueError, "checksum mismatch"):
                verify(base)
            shutil.copytree(self.folder, base, dirs_exist_ok=True)
            (base / "runs.csv").write_text("corrupt")
            (base / "SHA256SUMS").write_text(checksum_text(base))
            with self.assertRaisesRegex(ValueError, "index disagrees"):
                verify(base)

    def test_clock_guards(self):
        scans = self.ledger["replay32"]
        for field, key in (("timings_seconds", "cuda_k1_k5"),
                           ("cuda_stage_timings_seconds", "mr")):
            altered = deepcopy(scans["rows"][1])
            p = altered["measurement"]
            p[field][key] = p["timings_seconds"]["total"] + 1.0
            with self.assertRaises(ValueError):
                check_record(altered, scans)
        for field in ("wall", "total"):
            altered = deepcopy(scans["rows"][2])
            if field == "wall":
                altered["external_wall_seconds"] = 1e-6
            else:
                altered["measurement"]["timings_seconds"]["total"] = 1e-6
            with self.assertRaises(ValueError):
                check_record(altered, scans)

    def test_record_guards(self):
        check_record(self.row, self.attempt)
        for field, key, value in [
            ("tiles", "ingested", 1),
            ("tiles", "active", True),
            ("host_tileop_counters", "emitted_overflow_bit_count", False),
            ("overflow_counters", "k4_prime_overflow_count", 1),
            ("bz", "override_used", True),
            ("bz", "bz_i_candidates", [6400000960000035]),
            ("stats_v2", "sample_seed", 0),
            ("radii", "r_outer", 80015790),
            ("hashes", "mr_witness", "a" * 64),
            ("build", "identity", "unknown"),
        ]:
            row = deepcopy(self.row)
            row["measurement"][field][key] = value
            with self.subTest(field=field, key=key), self.assertRaises(ValueError):
                check_record(row, self.attempt)

    def test_ledger_does_not_hide_binding_warning(self):
        row = deepcopy(self.row)
        row["report"]["warnings"] = []
        with self.assertRaisesRegex(ValueError, "binding"):
            check_record(row, self.attempt)

    def test_sample_guards(self):
        sample_map(self.raw, self.row)
        lines = self.raw.splitlines()
        for altered in (lines[1:], [lines[0], *lines[:-1]], [lines[1], lines[0], *lines[2:]]):
            with self.assertRaises(ValueError):
                sample_map(b"\n".join(altered), self.row)
        first = parse(lines[0])
        self.assertEqual(len(packet(first["tileop"])), 229)
        first["tileop"]["n"][0] = 256
        with self.assertRaisesRegex(ValueError, "byte"):
            packet(first["tileop"])
        with self.assertRaisesRegex(ValueError, "duplicate key"):
            parse('{"x":1,"x":2}')

    def test_integer_k40(self):
        bz = expected_bz((40, 855000001, 855262145))
        self.assertEqual(bz["bz_i_candidates"], [731025012524989651])
        self.assertEqual(bz["bz_o_candidates"], [731473325851695567])
        self.assertFalse(bz["override_used"])

    def test_published_coverage(self):
        # Verify the union sizes in the three-shell comparison in README.md.
        def locations(file):
            points = [parse(line)["tile"] for line in gzip.decompress(file.read_bytes()).splitlines()]
            return {(p["i"], p["j"]) for p in points}

        ledger = parse((self.folder / "records.json").read_bytes())
        observed = {}
        for run in ("baseline", "corrected", "spread"):
            for row in ledger[run]["rows"]:
                stem = row["manifest"]["claim_id"]
                key = row["original_sha256"]["samples.tiles.jsonl"]
                observed.setdefault(stem, set()).update(locations(self.folder / file_name(key, "samples")))
        for stem, expected in {
            "k36-r80000000-w15782": (834, 187, 1159),
            "k36-r80000000-w15790": (837, 191, 1158),
            "k36-r72739560-w32768": (811, 234, 1089),
        }.items():
            old = locations(HISTORY / "samples" / f"{stem}.jsonl.gz")
            new = observed[stem]
            self.assertEqual((len(new), len(old & new), len(old | new)), expected)

    def test_coordinate_rejection(self):
        if not BUILD:
            self.skipTest("specify --build")
        cert = parse(self.cert)
        cert["path"][1] = cert["path"][-1]  # Still a prime in this shell, impossibly far from point 0.
        with self.assertRaisesRegex(ValueError, "span_cert_check failed"):
            replay(self.row, self.raw, json.dumps(cert).encode(), BUILD)

    def test_report_rejection(self):
        if not BUILD:
            self.skipTest("specify --build")
        lines = self.raw.splitlines()
        first = parse(lines[0])
        first["tileop"]["inner_flags"][0] ^= 1
        lines[0] = json.dumps(first).encode()
        with self.assertRaisesRegex(ValueError, "tile_sample_check failed"):
            replay(self.row, b"\n".join(lines), self.cert, BUILD)

    def test_rank_scan(self):
        if not RANKS:
            self.skipTest("specify --ranks")
        # Artificial class memberships on a small grid. The C++ check only
        # uses membership in the first, second and fifth strata to exclude
        # those already selected, so these three can be arbitrary here.
        ri, ro, seed = 10000, 48000, 17564399373017656491
        columns = list(towers(ri, ro))
        sites = {(i, j) for i, (lo, hi) in enumerate(columns) for j in range(lo, hi+1)}
        for version in ("v1", "tile-rank-v2"):
            experiment = dict(measurement=dict(radii=dict(k_sq=36, r_inner=ri, r_outer=ro),
                                               tiles=dict(active=len(sites), columns_ingested=len(columns))),
                              seed_decimal=str(seed), manifest={"sample_plan": {"rank_algorithm": version}})
            seen, records = set(), []
            for kind, quota in QUOTAS.items():
                eligible = (s for s in sites-seen if (kind != "axis" or s[0] == 0)
                            and (kind != "diagonal" or s[0] == s[1]))
                ranked = nsmallest(quota+1, eligible,
                                   key=lambda s, k=kind: sample_rank(version, seed, k, *s, ri, ro, 1))
                for i, j in ranked[:quota]:
                    seen.add((i, j))
                    records.append(json.dumps(dict(sample_class=kind, tile=dict(i=i, j=j))).encode())
            check_ranks(RANKS, experiment, b"\n".join(records))
            i, j = ranked[-1]
            records[-1] = json.dumps(dict(sample_class="deterministic_random", tile=dict(i=i, j=j))).encode()
            with self.assertRaisesRegex(ValueError, "higher-ranking eligible tile omitted"):
                check_ranks(RANKS, experiment, b"\n".join(records))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--folder", type=Path, default=FOLDER, help="alternate combined measurements folder")
    parser.add_argument("--build", type=Path)
    parser.add_argument("--ranks", type=Path)
    options = parser.parse_args()
    BUILD, RANKS, FOLDER = options.build, options.ranks, options.folder
    unittest.main(argv=["test_verify.py"])
