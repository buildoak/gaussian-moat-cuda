"""Small checks of the endpoint experiment. No large annulus is scanned."""
from pathlib import Path
import subprocess
import tempfile
import unittest

from records import Case, HERE, check_record, compile_one, digest, limit, parse
from tips import TIPS, WIDTHS, compile_program, geometry, meets, norm, report, run, verify


class Endpoint(unittest.TestCase):
    def test_one_unit_less_is_inconclusive(self):
        for k, tip in TIPS.items():
            case = geometry(k, WIDTHS[k])
            self.assertLess(limit(k, case.outer-1), norm(tip))
            self.assertGreater(limit(k, case.outer), norm(tip))
            self.assertEqual(case.outer, {34: 24289458, 36: 66869534}[k])
            with self.assertRaises(ValueError):
                geometry(k, 12)
            with self.assertRaises(ValueError):
                geometry(k, 262145)

    def test_equality_alone_does_not_suffice(self):
        for k, tip in TIPS.items():
            case = geometry(k, WIDTHS[k])
            data = {"record": {"farthest": list(tip)}}
            meets(data, case, norm(tip))
            with self.assertRaises(ValueError):
                meets(data, Case(k, case.inner, case.outer-1), norm(tip))
            for wrong in (norm(tip)+1, norm(tip)-1, float(norm(tip))):
                with self.assertRaises(ValueError):
                    meets(data, case, wrong)

    def test_slices_and_replay(self):
        # Both 110-column slices reach across the last prime. Neither alone
        # reaches it *from the inner marks*. The rest of the ring matters.
        samples = {34: "a32fa6d150c928b22cb2f545e102de4b703b6eca0a24188b4d8c1619776a5b74",
                   36: "953704675247f93983256f0f86ab01024071d455a588bf4e0a2ed267136997a2"}
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            geo = compile_one(HERE/"geometry.cpp", root/"geometry")
            for k, (x, _) in TIPS.items():
                target = root/str(k)
                binary = compile_program(target, k)
                case = geometry(k, WIDTHS[k])
                args = [binary, *case.args(), "--x-begin", str(x-55), "--x-end", str(x+55)]
                raw = subprocess.check_output(args, stderr=subprocess.DEVNULL)
                self.assertEqual(digest(raw), samples[k])
                check_record(parse(raw), case, geo, (x-55, x+55))
                self.assertNotEqual(parse(raw)["farthest"], list(TIPS[k]))
                small = Case(k, 981, 1948)
                run(binary, small, target/"trial", 2, "local")
                data = report(target/"trial", small)
                verify(data, small, geo)
                data["execution"]["source_sha256"] = "b"*64
                with self.assertRaises(ValueError):
                    verify(data, small, geo)


if __name__ == "__main__":
    unittest.main()
