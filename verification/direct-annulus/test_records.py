# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Exercise the public single and split-run interfaces and reject corrupted evidence."""
from __future__ import annotations

from copy import deepcopy
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from records import CASES, HERE, compile_one, digest, original_bytes, parse
from receipts import collect, verify_execution
from verify import check_sweep_log


class Records(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        work = tempfile.TemporaryDirectory()
        cls.addClassCleanup(work.cleanup)
        cls.root = Path(work.name)
        cls.geo = compile_one(HERE/"geometry.cpp", cls.root/"geometry")
        cls.pieces = cls.root/"pieces"
        cls.name = "demo40"
        cls.case = CASES[cls.name]
        for mode, extra in [
            ("single", []), ("chunks", ["--all-chunks"]),
            ("merge", ["--merge-dir", str(cls.pieces)]),
        ]:
            dest = cls.pieces if mode == "chunks" else cls.root/mode
            subprocess.run([sys.executable, "-B", str(HERE/"reproduce.py"), "--case", cls.name,
                            "--mode", mode, "--chunks", "8", "--out", str(dest), *extra],
                           stdout=subprocess.DEVNULL, check=True)
        cls.raw = (cls.root/"merge"/f"{cls.name}.json").read_bytes()
        cls.manifest = parse((cls.root/"merge"/f"{cls.name}.manifest.json").read_bytes())

    def verify(self, data: bytes, manifest: dict) -> None:
        verify_execution(self.name, self.case, data, manifest, self.geo)

    def test_whole_sweep_log(self) -> None:
        folder = HERE/"evidence"
        record = (folder/"high.json").read_bytes()
        manifest = parse((folder/"high.manifest.json").read_bytes())
        log = (folder/"high.slab64.txt").read_bytes()
        check_sweep_log(record, manifest, log)
        for altered in (b"changed\n"+log, log.split(b"\n", 1)[0]):
            with self.assertRaises(ValueError):
                check_sweep_log(record, manifest, altered)
        manifest["runs"] = manifest["runs"][:2]
        with self.assertRaises(ValueError):
            check_sweep_log(record, manifest, log)

    def test_same_output(self) -> None:
        self.assertEqual(self.raw, (self.root/"single"/f"{self.name}.json").read_bytes())
        self.assertEqual(original_bytes(parse(self.raw)), self.raw)
        self.verify(self.raw, self.manifest)

    def test_central_machine_map(self) -> None:
        path = self.pieces/"machines.json"
        machines = {f"{i:03d}": parse((self.pieces/f"{i:03d}.machine.json").read_bytes())
                    for i in range(8)}
        try:
            path.write_text(json.dumps(machines))
            dest = self.root/"central"
            subprocess.run([sys.executable, "-B", str(HERE/"reproduce.py"), "--case", self.name,
                            "--mode", "merge", "--chunks", "8", "--merge-dir", str(self.pieces),
                            "--out", str(dest)], stdout=subprocess.DEVNULL, check=True)
            self.assertEqual((dest/f"{self.name}.json").read_bytes(), self.raw)
            self.assertEqual(parse((dest/f"{self.name}.manifest.json").read_bytes()), self.manifest)
            machines.pop("006")
            path.write_text(json.dumps(machines))
            with self.assertRaises(ValueError):
                collect(self.pieces, self.name, self.case, 8, Path("must-never-run"), self.geo)
        finally:
            path.unlink(missing_ok=True)

    def test_reject_duplicate_key(self) -> None:
        with self.assertRaises(ValueError):
            parse(b'{"inner": 0, "inner": 981}')

    def test_reject_rehashed_record_changes(self) -> None:
        original = parse(self.raw)
        changes = {"schema": "other", "inner": 982, "outer": 1949,
                   "x_begin": False, "x_end": original["x_end"]-1,
                   "vertices": float(original["vertices"]), "axis_primes": 0,
                   "lattice_sites": original["lattice_sites"]+1, "farthest": [1, 1],
                   "first_outer_without_candidate_crossing": 1236,
                   "result": "NO_CROSSING_IN_SUPERGRAPH", "nested": []}
        for field, value in changes.items():
            with self.subTest(field=field), self.assertRaises(ValueError):
                data = original_bytes({**original, field: value})
                self.verify(data, {**self.manifest, "record_sha256": digest(data)})

    def test_reject_manifest_changes(self) -> None:
        for what in ("missing", "duplicate", "source", "host", "timing", "log", "seam",
                     "status", "coordinate", "edge", "union", "nested", "digest"):
            bad = deepcopy(self.manifest)
            parts = bad["pieces"]
            row = parts[1]
            run = row["run"]
            if what == "missing":
                parts.pop()
            elif what == "duplicate":
                parts[2] = row
            elif what == "source":
                run["source_sha256"] = "0"*64
            elif what == "host":
                run["host"]["jobs"] = 0
            elif what == "timing":
                run["resources"]["slabs"] += 1
            elif what == "log":
                run["log_sha256"] = ""
            elif what == "seam":
                row["receipt_sha256"] = parts[0]["receipt_sha256"]
            elif what == "status":
                row["record"]["result"] = "NO_CROSSING_IN_SUPERGRAPH"
            elif what == "coordinate":
                row["record"]["sum_x"] += 2
            elif what == "edge":
                bad["seam_edges"] += 1
            elif what == "union":
                bad["seam_unions"] += 1
            elif what == "nested":
                row["record"]["nested"] = [{"outer": 1234}]
            elif what == "digest":
                run["record_sha256"] = "0"*64
            with self.subTest(what=what), self.assertRaises(ValueError):
                self.verify(self.raw, bad)

    def test_reject_wrong_file_digests_before_merge(self) -> None:
        path = self.pieces/"000.sha256"
        original = path.read_bytes()
        try:
            for suffix in ("json", "log", "seam"):
                file = self.pieces/f"000.{suffix}"
                bad = original.replace(digest(file.read_bytes()).encode(), b"0"*64)
                self.assertNotEqual(bad, original)
                path.write_bytes(bad)
                with self.subTest(suffix=suffix), self.assertRaises(ValueError):
                    collect(self.pieces, self.name, self.case, 8, Path("must-never-run"), self.geo)
        finally:
            path.write_bytes(original)


if __name__ == "__main__":
    unittest.main()
