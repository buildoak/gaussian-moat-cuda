#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Small, archive-free tests of the complete sweep. Pass the curve binary."""

import hashlib
import json
import struct
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

import check


# Synthetic straight chain from (8,-1) to (8,8), one raw zstd block.
# The selected integer points in the octant are b <= x <= 8.
def frame(moves=b"\x01" * 9):
    raw = (
        b"\x28\xb5\x2f\xfd\x00\x58" + (8 * len(moves) + 1).to_bytes(3, "little") + moves
    )
    return b"MCFZ" + struct.pack("<IQQ", 1, len(moves), len(raw)) + raw


def canonical():
    h = hashlib.sha256(b"moat-curve-certificate v1 K=1 P=8,7 n_lo=42 n_hi=197\n")
    for b in range(9):
        left = next(x for x in range(b, 9) if x * x + b * b >= 42)
        h.update(struct.pack("<qqq", b, left, 8))
    return h.hexdigest()


class Tiny(unittest.TestCase):
    def invoke(
        self,
        *,
        data=None,
        header="1 8 7 8 -1 8 8 9 1",
        box="9 8 -1 -1 8 8 8",
        sha=None,
        jobs=1,
    ):
        data = frame() if data is None else data
        sha = sha or hashlib.sha256(data).hexdigest()
        plan = f"{header}\n0 {len(data)} 9 1 {sha}\n{box}\n"
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "test.u8z"
            path.write_bytes(data)
            return subprocess.run(
                [BINARY, path, str(jobs)], input=plan, text=True, capture_output=True
            )

    def reject(self, expected, **options):
        run = self.invoke(**options)
        self.assertNotEqual(run.returncode, 0)
        self.assertIn(expected, run.stderr)
        self.assertFalse(run.stdout)

    def test_direct_hash(self):
        result = self.invoke()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, self.invoke(jobs=2).stdout)
        row = json.loads(result.stdout)
        self.assertEqual(row["canonical_sha256"], canonical())
        self.assertEqual((row["runs"], row["cells_past_P"]), (9, 1))

    def test_prime_exit(self):
        # 8+3i and 9+4i have prime norms 73 and 97. The edge has squared length 2.
        self.reject("prime exit 8,3 to 9,4", header="2 8 7 8 -1 8 8 9 1")
        self.reject("prime exit", header="2 8 7 8 -1 8 8 9 1", jobs=2)

    def test_bad_cap(self):
        self.reject("prime past cap 8,7", header="1 8 5 8 -1 8 8 9 1")
        self.reject("cap point is composite", header="1 8 8 8 -1 8 8 9 1")
        self.reject("endpoint membership", header="1 11 4 8 -1 8 8 9 1")

    def test_framing_and_chain(self):
        self.reject("part hash", sha="0" * 64)
        self.reject("record lengths", data=frame()[:-1])
        self.reject("truncated record", data=frame() + b"\x00")
        self.reject("invalid move", data=frame(b"\x01" * 8 + b"\x04"))
        self.reject("segment bounds", box="9 8 -1 -1 7 8 8")
        self.reject("unjoined segment", box="9 7 -1 -1 8 8 8")
        self.reject("chain endpoint", header="1 8 7 8 -1 9 9 9 1")

    def test_part_coverage(self):
        part = dict(path="files/f000000.u8z", a=0, b=9, moves=9, reverse=False, pre=[])
        segs = [dict(part=0, moves=5, offset=0), dict(part=0, moves=4, offset=5)]
        check.part_plan(part, segs, 0)
        with self.assertRaisesRegex(ValueError, "full forward"):
            check.part_plan(dict(part, reverse=True), segs, 0)
        with self.assertRaisesRegex(ValueError, "segment coverage"):
            check.part_plan(part, [segs[0], dict(segs[1], offset=4)], 0)
        with self.assertRaisesRegex(ValueError, "part length"):
            check.part_plan(part, segs[:1], 0)


if __name__ == "__main__":
    BINARY = Path(sys.argv.pop(1)).resolve()
    unittest.main()
