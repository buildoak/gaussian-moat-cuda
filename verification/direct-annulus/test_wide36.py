"""Check the wider source and joins without repeating the wide search."""
from pathlib import Path
import subprocess
import tempfile
import unittest

from hashlib import sha256
from struct import unpack_from
from records import Case, MAXIMUM, build, parse, source_check
from wide36 import WIDE_SOURCE, stage
from wide_replay import native, reconnect


class Join(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        tmp = tempfile.TemporaryDirectory()
        cls.addClassCleanup(tmp.cleanup)
        cls.root = Path(tmp.name)
        cls.src = cls.root / "wide"
        if stage(cls.src) != WIDE_SOURCE:
            raise ValueError("source changed")
        subprocess.run(["sh", "build.sh", "36"], cwd=cls.src, check=True)
        cls.program = cls.src / "direct36"

    def test_extension(self):
        source_check()
        case = Case(36, 66269534, 66869534)
        cmd = [*case.args(), "--slab", "8", "--x-begin", "33129136", "--x-end", "33129142"]
        trial = subprocess.run([build(self.root, 36), *cmd], capture_output=True)
        self.assertNotEqual(trial.returncode, 0)
        self.assertIn(b"width exceeds", trial.stderr)
        data = parse(subprocess.check_output([self.program, *cmd], stderr=subprocess.DEVNULL))
        self.assertEqual(data["outer"]-data["inner"], 600000)
        self.assertEqual(data["scope"], "SLICE")

    def test_reconnect(self):
        for case, count in ((Case(36, 1, 57), 6), (Case(36, 127, 202), 7),
                            (Case(36, 20000, 20013), 4)):
            cmd = [self.program, *case.args(), "--slab", "10"]
            raw = subprocess.check_output(cmd, stderr=subprocess.DEVNULL)
            full = parse(raw)
            records, files = [], []
            for i in range(count):
                path = self.root / f"cut-{case.inner}-{i}.seam"
                args = [*cmd, "--chunks", str(count), "--chunk", str(i), "--save", path]
                records.append(parse(subprocess.check_output(args, stderr=subprocess.DEVNULL)))
                files.append(path.read_bytes())
            stitched = reconnect(case, records, files, WIDE_SOURCE)
            temp = self.root/f"both-{case.inner}"
            temp.mkdir()
            via_merge = native(self.program, case, files, raw, temp)
            self.assertEqual(stitched["nearest"], via_merge)
            direct = temp / "single.seam"
            subprocess.run([*cmd, "--save", direct], check=True, capture_output=True)
            data = direct.read_bytes()
            n, = unpack_from("<I", data, 224)
            tag, x, y = unpack_from("<8sII", data, len(data)-32-16-8*n)
            self.assertEqual(tag, b"GMINLET1")
            self.assertEqual(via_merge, [x, y] if y else None)
            self.assertEqual(stitched["min_outer_connected_norm_sq"], x*x+y*y)
            for name in ("farthest", MAXIMUM):
                self.assertEqual(stitched[name], full[name])
            self.assertEqual(stitched["seam_edges"] + sum(r["edges"] for r in records),
                             full["edges"])
            self.assertEqual(sum(r["components"] for r in records) - stitched["seam_unions"],
                             full["components"])
            if case.inner == 127:
                self.assertGreater(stitched["both_strips"], 0)
            with self.assertRaises(ValueError):
                reconnect(case, records, files[::-1], WIDE_SOURCE)
            with self.assertRaises(ValueError):
                reconnect(case, records, files, "0"*64)
            # A well-hashed lie about the outer minimum, both global and per group.
            for field in (8, 16):
                buf = bytearray(files[0][:-32])
                pos = buf.rindex(b"GMINLET1") + field
                buf[pos:pos+8] = b"\xff"*8
                broken = bytes(buf) + sha256(buf).digest()
                with self.assertRaises(ValueError):
                    reconnect(case, records, [broken, *files[1:]], WIDE_SOURCE)
                bad = temp/f"bad-{field}"
                bad.mkdir()
                with self.assertRaises(subprocess.CalledProcessError):
                    native(self.program, case, [broken, *files[1:]], raw, bad)


if __name__ == "__main__":
    unittest.main()
