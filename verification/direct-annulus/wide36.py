"""Recreate the wide annulus test from the version with saved seams.

The ordinary K=36 program refuses annuli wider than 65,536. Raise the
limit to 600,000 and carry one extra point on each group. Now we can
also work backwards from the outer collar. Leave the sources of the
first calculation intact and use a new identity for both changes.
"""
import argparse
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from records import EVIDENCE, HERE, SHARED, SOURCE, checksums, digest, exact, source_check

NAME = "wide36"
INNER = 66269534
OUTER = 66869534
PARTS = 24
WIDE_SOURCE = "bd5ebd1cf00e3798345adc0dc9ddc582d532ebb6abfa09b6ad62d47be3e99d5a"
CHANGES = {
    "direct.cpp": "7c131126ff2ec1abe8ce09e4524c017f0caa0896faffc3857f0cfaabff968abc",
    "seam.hpp": "b7f802dfe7f8815b9ce3a624462cdbf7482b2d5ab498ae215aadbed8b1ca5b35",
    "test_direct.cpp": "9da7d5d3c22c404264f4fbc82a50ec2d68986725c2f26e1e8de764b6f861eb37",
}


def once(text, src, dst):
    exact(text.count(src), 1, "unique replacement for " + src)
    return text.replace(src, dst)


def stage(dest):
    source_check()
    dest = dest.resolve()
    dest.mkdir(parents=True)
    (dest / "evidence").mkdir()
    hashes = checksums(HERE / "chunks.sha256")
    for file in [*hashes, "records.py", "receipts.py", "reproduce.py", "cuts.py",
                 "join40.py", "wide_replay.py",
                 "geometry.cpp", "evidence/k36-original.patch"]:
        if file in CHANGES:
            delta = (HERE / f"wide-{file}.patch").read_bytes()
            exact(digest(delta), CHANGES[file], "change to " + file)
            subprocess.run(["patch", "-s", "-f", "-o", str(dest/file), str(HERE/file)],
                           input=delta, cwd=dest, check=True)
            hashes[file] = digest((dest / file).read_bytes())
        else:
            shutil.copyfile(HERE / file, dest / file)
    tag = digest(b"".join((dest / f).read_bytes() for f in SOURCE))
    exact(tag, WIDE_SOURCE, "source for the two directions")
    (dest / "chunks.sha256").write_text("".join(
        f"{h}  {f}\n" for f, h in sorted(hashes.items())))
    records = dest / "records.py"
    text = once(records.read_text(), SHARED, tag)
    records.write_text(once(text, "CASES = {",
                            f'CASES = {{\n    "{NAME}": Case(36, {INNER}, {OUTER}),'))
    reproduce = dest / "reproduce.py"
    reproduce.write_text(once(reproduce.read_text(), '"--progress", "8192"', '"--progress", "1024"'))
    cuts = dest / "cuts.py"
    text = once(cuts.read_text(), "data = read(folder/name, 2*MIB)", "data = read(folder/name, 4*MIB)")
    cuts.write_text(once(text, "meta.size <= 2*MIB", "meta.size <= 4*MIB"))
    return tag


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--stage", type=Path, help="prepare a new directory for a full run")
    p.add_argument("--evidence", type=Path, default=EVIDENCE)
    p.add_argument("--pack", type=Path, help="original directory of seams and logs")
    p.add_argument("--python", action="store_true", help="also join the pieces independently")
    opt = p.parse_args()
    if opt.stage:
        if opt.pack or opt.python or opt.evidence != EVIDENCE:
            p.error("use --stage by itself")
        print(stage(opt.stage))
    else:
        with tempfile.TemporaryDirectory() as tmp:
            staged = Path(tmp) / "wide"
            stage(staged)
            cmd = [sys.executable, "-B", staged / "wide_replay.py",
                   str(PARTS), str(opt.evidence.resolve())]
            if opt.evidence.resolve() == EVIDENCE.resolve():
                if opt.pack:
                    p.error("use a fresh --evidence directory for packing")
                cmd.append("--published")
            if opt.pack:
                cmd.extend(["--pack", str(opt.pack.resolve())])
            if opt.python:
                cmd.append("--python")
            subprocess.run(cmd, check=True)
