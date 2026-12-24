# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Connect a checked list of primes to the results in §D.4.

Use separate local output directories for the three lists. The only extra
hypothesis of each exact result is an upper bound from the wider CPU scan.
Never import a build directory from another person or another source.
"""

import argparse
import csv
import json
import os
import re
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

import adjacent
import check_endpoints
import verify as v

HERE = Path(__file__).resolve().parent
LINKS = {
    "high": ("LinkHigh", "High"),
    "lower": ("LinkLower", "36"),
    "k40": ("Link40", "40"),
}


def select(a):
    if a.case == "high":
        name, a.sha256 = v.HISTORICAL["calibration"]
        a.input = v.EVIDENCE / "witnesses" / name
        a.geometry = (36, 80000000, 80015782)
    else:
        a.sha256, a.geometry = adjacent.CASES[a.case]
        a.input = adjacent.WALKS / (a.case + ".json")
    a.out = a.out.resolve()


def match_inputs(a):
    """Match the generated list and proof sources before using any local objects."""
    manifest = json.loads((a.out / "READY.json").read_bytes())
    with (HERE / "inputs.csv").open(newline="") as file:
        records = list(csv.DictReader(file))
    v.require([row["case"] for row in records] == list(LINKS), "input table order")
    row = next(record for record in records if record["case"] == a.case)
    v.require((row["json_sha256"] == manifest["json"] == a.sha256), "input file digest")
    geometry = " ".join(row[key] for key in ("k_sq", "inner", "outer"))
    v.require(geometry == manifest["geometry"], "input geometry")
    for key in ("jumps", "pieces", "certificates", "coordinate_sha256", "manifest_sha256"):
        v.require(str(manifest[key]) == row[key], "different " + key)


def link(a, work):
    """Compile the two final applications against the proof just checked."""
    check_endpoints.prepare(work)
    allowed = re.compile(r"Thresholds|" + v.check.MODULE.pattern)
    modules = v.check.prepare(work, "Endpoints", allowed)
    v.check.verify(work, modules)

    # Resolve the fresh theory first. The walk directory supplies Shared,
    # its pieces and Crossing. All common modules have the same source.
    for src in (a.out / "TileOp").glob("*.lean"):
        common = work / "TileOp" / src.name
        v.require(common.read_bytes() == src.read_bytes(), "different dependency " + src.name)
    env = dict(os.environ, LEAN_PATH=os.pathsep.join(map(str, (work, a.out))))
    imports = re.compile(r"Calibration|Endpoints|" + v.IMPORTS.pattern)

    def compile_one(name, theorems):
        src = work / (name + ".lean")
        src.write_bytes((HERE / src.name).read_bytes())
        v.check.index(src.read_text(), modules=imports)
        cmd = [
            "lean",
            *v.LEAN_FLAGS,
            f"--root={work}",
            "-o",
            str(src.with_suffix(".olean")),
            str(src),
        ]
        result = subprocess.run(
            cmd,
            cwd=v.FORMAL,
            env=env,
            check=False,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
        )
        print(result.stdout, end="", flush=True)
        result.check_returncode()
        v.check_axioms(result.stdout, theorems)
        return result.stdout

    if a.case == "high":
        compile_one("Calibration", ["extended", "span787", "arrived790", "exclude788"])
    module, tag = LINKS[a.case]
    names = ["reached" + tag, "exact" + tag]
    audit = compile_one(module, names)
    return {
        "walk": adjacent.digest(a.out / "VERIFIED.json"),
        "case": a.case,
        "theorems": names,
        "sources": {
            str(f.relative_to(work)): adjacent.digest(f) for f in sorted(work.rglob("*.lean"))
        },
        "audit": audit,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("case", choices=LINKS)
    parser.add_argument(
        "--out", type=Path, required=True, help="a different directory for each case"
    )
    parser.add_argument("--jobs", type=int, default=1, help="concurrent Lean processes")
    parser.add_argument(
        "--resume", action="store_true", help="reuse only your own local preparation"
    )
    a = parser.parse_args()
    if a.jobs < 1:
        parser.error("--jobs must be positive")
    select(a)
    if not a.resume:
        adjacent.emit(a.input, a.sha256, a.geometry, a.out)
    match_inputs(a)
    adjacent.prove(a)
    with TemporaryDirectory(prefix="tileop-link-") as name:
        report = link(a, Path(name).resolve())
    tmp = a.out / "LINKED.tmp"
    tmp.write_text(json.dumps(report, sort_keys=True, indent=2) + "\n")
    tmp.replace(a.out / "LINKED.json")
    print("PASS", *report["theorems"], "(the latter assumes the scan bound)")


if __name__ == "__main__":
    main()
