"""Exercise the §D.4 check on four pieces of a walk small enough to see.

Use the six points in §1.5 and repeat the first two jumps back and forth.
These extra jumps force joins. The route and crossing proofs allow repeated
visits. A proof of distinctness would fail on this example.
"""

import argparse
import contextlib
import io
import json
import os
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import adjacent as proof


class Assembly(unittest.TestCase):
    def test_four_pieces(self):
        with (
            tempfile.TemporaryDirectory() as tmp,
            patch.dict(os.environ),
            patch.object(proof.v, "LEAN_FLAGS", list(proof.v.LEAN_FLAGS)),
        ):
            root = Path(tmp).resolve()
            path = root / "walk.json"
            points = [(19, 44), (19, 46)] * 385 + [(20, 47), (20, 49), (20, 51), (20, 53)]
            doc = {
                "schema_version": 1,
                "k_sq": 4,
                "region": "full-octant",
                "r_inner": 46,
                "r_outer": 58,
                "path": [{"a": x, "b": y} for x, y in points],
            }
            path.write_text(json.dumps(doc))
            w = root / "work"
            a = argparse.Namespace(
                input=path,
                out=w,
                geometry=(4, 46, 58),
                jobs=2,
                resume=False,
                sha256=proof.digest(path),
            )
            proof.emit(a.input, a.sha256, a.geometry, w)
            proof.prove(a)
            summary = json.loads((w / "VERIFIED.json").read_text())
            self.assertEqual(summary["jumps"], 773)
            self.assertEqual(summary["pieces"], 4)
            self.assertEqual(summary["conclusions"], ["route", "span"])
            self.assertIn("Crosses GPrime 4 46 58", summary["audit"])

            # Rebuild a damaged module from the unchanged source.
            a.resume = True
            (w / "Piece2.olean").write_bytes(b"damaged object")
            stream = io.StringIO()
            with contextlib.redirect_stdout(stream):
                proof.prove(a)
            self.assertIn("Remaining pieces 1 reused 3", stream.getvalue())

            a.geometry = (4, 46, 57)
            with self.assertRaisesRegex(ValueError, "geometry mismatch"):
                proof.prove(a)
            a.geometry = (4, 46, 58)
            (w / "Piece1.lean").write_text("import Shared\n")
            with self.assertRaisesRegex(ValueError, "source changed"):
                proof.prove(a)


if __name__ == "__main__":
    unittest.main()
