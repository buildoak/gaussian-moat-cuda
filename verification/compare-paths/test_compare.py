# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Small positive and negative tests. No Zenodo files required."""

from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import unittest
from zipfile import ZipFile

import compare


BINARY = Path(__file__).with_name("path")
CANONICAL = b"1,1\n3,0\n3,2\n"
SHA = sha256(CANONICAL).hexdigest()
# A valid path through an axis prime. Two jumps, (2,-1) then (0,2).
VALID = b"20 3 2 13 1 1 3 2 2 -1 0 2\n\x00\x01"


def fixture():
    def npy(dtype, shape, payload):
        fields = "{'descr': '%s', 'fortran_order': False, 'shape': %s, }" % (dtype, shape)
        return b"\x93NUMPY\x01\x00v\x00" + fields.encode("ascii").ljust(117) + b"\n" + payload

    data = json.dumps(
        dict(
            kind="gaussian_prime_path",
            format_version=1,
            form="compact",
            coord_dtype="uint32",
            target_radius=13**0.5,
            target_sq=20,
            start=[1, 1],
            target=[3, 2],
            n_primes=3,
            sha256_canonical_text=SHA,
        )
    )
    return {
        "start.npy": npy("<u4", "(2,)", struct.pack("<II", 1, 1)),
        "offsets.npy": npy("|i1", "(2, 2)", struct.pack("bbbb", 2, -1, 0, 2)),
        "steps.npy": npy("|u1", "(2,)", b"\x00\x01"),
        "metadata.npy": npy(f"<U{len(data)}", "()", data.encode("utf-32-le")),
    }


def replay(files, expected=SHA):
    packed = BytesIO()
    with ZipFile(packed, "w") as z:
        for name, body in files.items():
            z.writestr(name, body)
    with ZipFile(packed) as z, tempfile.TemporaryFile() as src:
        compare.prepare(z, 20, [1, 1], [3, 2], 3, SHA, src)
        joined = sha256()
        row = compare.arithmetic(BINARY, src, [1, 1], 3, expected, joined, True)
        return row, joined.hexdigest()


class TestPaths(unittest.TestCase):
    def test_native(self):
        subprocess.run([BINARY, "--self-test"], check=True)
        valid = subprocess.run([BINARY], input=VALID, capture_output=True, check=True)
        self.assertEqual(valid.stdout, CANONICAL)

    def test_native_mutations(self):
        for bad, reason in [
            (VALID[:-1], b"invalid index"),
            (VALID + b"\x01", b"trailing index"),
            (VALID[:-1] + b"\x02", b"invalid index"),
            (VALID.replace(b"3 2 2", b"3 1 2"), b"endpoint"),
            (VALID.replace(b" 13 ", b" 12 "), b"beyond final norm"),
            (VALID.replace(b" 13 ", b" 1152921504606846976 "), b"header range"),
            (VALID.replace(b"2 -1", b"0 0"), b"invalid jump"),
            (VALID.replace(b"2 -1", b"5 -1"), b"invalid jump"),
            (VALID.replace(b"2 -1", b"0 1"), b"coordinate bounds"),
            (VALID.replace(b"2 -1", b"1 -1"), b"axis prime"),
            (VALID.replace(b"2 -1", b"1 1"), b"off-axis prime"),
            (VALID.replace(b" 13 ", b" 100 ").replace(b"2 -1", b"3 2"), b"off-axis prime"),
        ]:
            with self.subTest(case=bad):
                p = subprocess.run([BINARY], input=bad, capture_output=True)
                self.assertEqual(p.returncode, 1)
                self.assertIn(reason, p.stderr)

    def test_compact(self):
        row, digest = replay(fixture())
        self.assertEqual(digest, SHA)
        self.assertEqual((row["max_step_sq"], row["max_norm"]), (5, 13))
        with self.assertRaisesRegex(ValueError, "canonical SHA"):
            replay(fixture(), "0" * 64)

    def test_array_mutations(self):
        for name, before, after in [
            ("start.npy", b"<u4", b">u4"),
            ("start.npy", b"False", b"True "),
            ("start.npy", b"\x01\0\0\0", b"\x02\0\0\0"),
            ("steps.npy", b"|u1", b"|i1"),
            ("steps.npy", b"(2,)", b"(3,)"),
            ("metadata.npy", "20".encode("utf-32-le"), "21".encode("utf-32-le")),
            ("offsets.npy", b"(2, 2)", b"(2, 1)"),
        ]:
            with self.subTest(name=name, before=before):
                files = fixture()
                self.assertIn(before, files[name])
                files[name] = files[name].replace(before, after, 1)
                with self.assertRaises(ValueError):
                    replay(files)
        with self.assertRaises(ValueError):
            replay(dict(fixture(), extra=b""))

    def test_links(self):
        rows = [([1, 1], [3, 2], 3, SHA), ([3, 2], [6, 1], 2, SHA)]
        compare.check_links(rows, [6, 1], 4)
        for bad in [list(reversed(rows)), rows + rows, [rows[0], ([3, 0], [6, 1], 2, SHA)]]:
            with self.assertRaises(ValueError):
                compare.check_links(bad, [6, 1], 4)
        with self.assertRaises(ValueError):
            compare.check_links(rows, [6, 1], 5)  # duplicated seam


if __name__ == "__main__":
    BINARY = Path(sys.argv.pop(1)).resolve(strict=True)
    unittest.main()
