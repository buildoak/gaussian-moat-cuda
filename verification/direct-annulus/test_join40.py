# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Native miniature receipts, direct point-set controls and corruption tests."""
from copy import deepcopy
from hashlib import sha256
from pathlib import Path
from struct import pack, unpack_from
import subprocess
import tempfile
import unittest

from join40 import join, packet
from records import MAXIMUM, SHARED, Case, build, member, parse


def signed(body):
    return body + sha256(body).digest()


def sites(case, a, b):
    # Small controls only. Try every point and use integer disk inequalities.
    return [(x, y) for x in range(a, b) for y in range(max(x, case.inner-x), case.outer+1)
            if case.inner**2 <= x*x+y*y <= case.outer**2 and member(case, x, y)]


class Contact(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        folder = tempfile.TemporaryDirectory()
        cls.addClassCleanup(folder.cleanup)
        cls.tmp = Path(folder.name)
        cls.binary = build(cls.tmp, 40)
        cls.example = cls.control(Case(40, 127, 202), (0, 73, 143))

    @classmethod
    def control(cls, case, cuts):
        def run(a, b, *args):
            command = [str(cls.binary), *case.args(), "--x-begin", str(a), "--x-end", str(b)]
            return parse(subprocess.check_output([*command, *args], stderr=subprocess.DEVNULL))

        rows, packets, receipts, merge = [], [], [], []
        for a, b, side in zip(cuts, cuts[1:], ["right", "left"]):
            path = cls.tmp / f"{case.inner}-{a}-{b}.seam"
            row = run(a, b, "--save", str(path))
            raw = path.read_bytes()
            rows.append(row)
            packets.append(packet(raw, case, (a, b), SHARED, side, row))
            receipts.append(raw)
            merge.extend(["--merge", str(path)])
        return case, rows, packets, receipts, run(cuts[0], cuts[2], *merge)

    def test_native_and_contact_replay(self):
        for case, rows, packets, _, merged in (
            self.example,
            self.control(Case(40, 1, 57), (0, 6, 14)),            # axis, (1,1), overlapping cuts
            self.control(Case(40, 127, 202), (104, 110, 117)),   # no inner marks
            self.control(Case(40, 855000001, 855000014), (30, 36, 42)),  # isolated inner group
        ):
            with self.subTest(case=case, start=rows[0]["x_begin"]):
                answer = join(case, *rows, *packets)
                x = rows[1]["x_begin"]
                a, b = sites(case, x-6, x), sites(case, x, x+6)
                for p, points in zip(packets, [a, b]):
                    data = b"".join(pack("<II", *v) for v in points)
                    self.assertEqual(p["positions_sha256"], sha256(data).hexdigest())
                self.assertEqual(answer["contact_sites"], [len(a), len(b)])
                self.assertEqual(answer["seam_edges"], sum((x-u)**2+(y-v)**2 <= 40
                                                          for x, y in a for u, v in b))
                self.assertEqual(answer["seam_edges"], merged["edges"]-sum(r["edges"] for r in rows))
                self.assertEqual(answer["seam_unions"],
                                 sum(r["components"] for r in rows)-merged["components"])
                for key in (MAXIMUM, "farthest"):
                    self.assertEqual(answer[key], merged[key])
                self.assertEqual(answer["max_reached_at_seam"], merged["farthest"])
                if case.inner == 855000001:
                    self.assertEqual(answer["seam_edges"], 0)
                    self.assertEqual(answer["contact_groups"], [1, 1])
                    self.assertEqual(answer["max_reached_at_seam"], [32, 855000013])

    def test_sealed_maximum_and_gap(self):
        case = Case(40, 855000001, 855000014)
        _, rows, packets, _, merged = self.control(case, (0, 42, 48))
        answer = join(case, *rows, *packets)
        self.assertEqual(answer["max_reached_at_seam"], [45, 855000008])
        self.assertEqual(answer["farthest"], [32, 855000013])
        self.assertEqual(answer["farthest"], merged["farthest"])
        _, later, cuts, _, _ = self.control(case, (48, 54, 60))
        with self.assertRaisesRegex(ValueError, "nonadjacent"):
            join(case, rows[0], later[1], packets[0], cuts[1])

    def test_reject_bad_native_receipts(self):
        case, rows, packets, raws, _ = self.example
        row, raw = rows[0], raws[0]
        body = raw[:-32]
        roots, = unpack_from("<I", body, 224)
        at = 228+9*roots+4  # first y, on the unselected tail

        def read(data, source=SHARED, bounds=(0, 73)):
            return packet(data, case, bounds, source, "right", row)

        with self.assertRaises(ValueError):
            read(raw, "f"*64)
        with self.assertRaises(ValueError):
            read(raw, bounds=(1, 73))
        # A separate build can generate a valid receipt with its own identity.
        alternate = b"f"*64
        self.assertEqual(read(signed(body[:8]+alternate+body[72:]), alternate.decode()), packets[0])
        corrupt = [raw[:-1]+bytes([raw[-1]^1]), signed(body+b"x"), signed(body[:-1]),
                   signed(body[:at]+b"\x80\0"+body[at:]),
                   signed(body[:at]+b"\xff"*5+body[at:])]
        for pos in (0, 72, 88, 96, 152, 184, 200, 216, 224, 228, 236, at-4, at, len(body)-1):
            corrupt.append(signed(body[:pos]+bytes([body[pos]^2])+body[pos+1:]))
        for i, data in enumerate(corrupt):
            with self.subTest(i=i), self.assertRaises(ValueError):
                read(data)

    def test_reject_bad_packets(self):
        case, rows, packets, _, _ = self.example
        for key, value in (("side", "left"), ("bounds", [0, 74]), ("sites", 0),
                           ("record_sha256", "0"*64), ("positions_sha256", "0"*64),
                           ("ids", [[]]*6), ("groups", []), ("extra", True)):
            with self.subTest(key=key), self.assertRaises(ValueError):
                join(case, *rows, {**packets[0], key: value}, packets[1])
        for key, i, value in (("ids", 0, True), ("ids", 0, -1), ("ids", 0, 1),
                              ("groups", 0, 0), ("groups", 2, 1), ("groups", 2, False)):
            p = deepcopy(packets[0])
            p[key][0][i] = value
            with self.subTest(key=key, value=value), self.assertRaises(ValueError):
                join(case, *rows, p, packets[1])
        with self.assertRaises(ValueError):
            join(case, *rows, *reversed(packets))
        with self.assertRaises(ValueError):
            join(case, {**rows[0], "edges": 0}, rows[1], *packets)


if __name__ == "__main__":
    unittest.main()
