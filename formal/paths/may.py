# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check the §6.2 walk and apply it to all 129 annuli in the May interval."""

import argparse
import json
import os
import re
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

import adjacent
import check_translate
import verify as v

HERE = Path(__file__).resolve().parent
INPUT = v.EVIDENCE / "search-cost/translate.json"
GEOMETRY = (36, 72739432, 72772312)
EXPECTED = {
    "json": "84d9ccfab98ca9a0f4d2a8bdbe9fed9fc73f0bb7265da0390addd71e0e08bea4",
    "geometry": " ".join(map(str, GEOMETRY)),
    "coordinate_sha256": "7b128da6014acfa8690da7bba8ee6ed9a7a7da435b2d9cee33114326e4852fd2",
    "manifest_sha256": "e57ffbee476ecdc7f8af8ad883832018314d45c1ccc97bef041fd8b00e48c760",
    "certificates": 113129,
    "points": 36955,
    "jumps": 36954,
    "pieces": 145,
}


def match_inputs(record):
    for key, value in EXPECTED.items():
        v.require(record[key] == value, "different " + key)


def link(walk, work, module, names):
    """Compile the named file against the checked crossing and audit its conclusions."""
    src = work / (module + ".lean")
    src.write_bytes((HERE / src.name).read_bytes())
    v.check.index(src.read_text(), modules=re.compile(r"Translate|" + v.IMPORTS.pattern))
    env = dict(os.environ, LEAN_PATH=os.pathsep.join(map(str, (work, walk))))
    run = subprocess.run(
        ["lean", *v.LEAN_FLAGS, f"--root={work}", "-o", str(src.with_suffix(".olean")), str(src)],
        cwd=v.FORMAL,
        env=env,
        text=True,
        check=False,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
    )
    print(run.stdout, end="", flush=True)
    run.check_returncode()
    v.check_axioms(run.stdout, names)
    return run.stdout


def apply(walk, work):
    """Derive the 129 decisions and check the exact cut made in the last positive walk."""
    check_translate.prepare(work)
    modules = v.check.prepare(
        work, "Translate", re.compile(r"Thresholds|" + v.check.MODULE.pattern)
    )
    v.check.verify(work, modules)
    for src in (walk / "TileOp").glob("*.lean"):
        common = work / "TileOp" / src.name
        v.require(common.read_bytes() == src.read_bytes(), "different dependency " + src.name)
    names = ["mayPositive", "mayExact"]
    trim = ["mayEntry", "mayTrim", "mayTrimCrossing", "mayDistances"]
    audit = link(walk, work, "LinkMay", names)
    trim_audit = link(walk, work, "TrimMay", trim)
    return {
        "walk": adjacent.digest(walk / "VERIFIED.json"),
        "case": "may",
        "theorems": names,
        "sources": {
            str(f.relative_to(work)): adjacent.digest(f) for f in sorted(work.rglob("*.lean"))
        },
        "audit": audit,
        "trim_theorems": trim,
        "trim_audit": trim_audit,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True, help="a new directory for this walk")
    parser.add_argument("--jobs", type=int, default=1, help="concurrent Lean processes")
    parser.add_argument("--resume", action="store_true", help="reuse only your own local build")
    args = parser.parse_args()
    if args.jobs < 1:
        parser.error("--jobs must be positive")
    args.input, args.geometry, args.sha256 = INPUT, GEOMETRY, EXPECTED["json"]
    args.out = args.out.resolve()
    if not args.resume:
        adjacent.emit(INPUT, args.sha256, GEOMETRY, args.out)
    match_inputs(json.loads((args.out / "READY.json").read_bytes()))
    adjacent.prove(args)
    match_inputs(json.loads((args.out / "VERIFIED.json").read_bytes()))
    with TemporaryDirectory(prefix="tileop-may-") as name:
        report = apply(args.out, Path(name).resolve())
    tmp = args.out / "LINKED.tmp"
    tmp.write_text(json.dumps(report, sort_keys=True, indent=2) + "\n")
    tmp.replace(args.out / "LINKED.json")
    print("PASS mayPositive and mayExact (the latter assumes the CPU upper bound)")
    print("PASS first 42 points removed, 36,912 jumps retained and three distances checked")


if __name__ == "__main__":
    main()
