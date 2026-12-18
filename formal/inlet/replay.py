"""Prove the crossing in §6.19 starting with the saved coordinates.

Each piece has at most 256 jumps. Compile the common prime certificates
in order, the pieces in any order, and the final two modules last.
"""
from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
from dataclasses import replace
from hashlib import sha256
from pathlib import Path
import re
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
FORMAL = HERE.parent
sys.path.insert(0, str(FORMAL / "paths"))
import verify as v

FILE = FORMAL.parent / "verification/direct-walk/inlet36.json.gz"
DIGEST = "ae869e92906fae94284493528a70e5573f069d7bd8c45dadf1604993e0862321"
POINTS = "0a40304ab6e8ca030bd27c69d1cb51bed612de992105e155d0fa2c88ea606ea7"
SOURCE_RING = "36 66294372 66869534"
RING = "36 66294377 66869534"
SUPPLEMENT = ("inlet", "first_two", "on_the_dot", "given_sweep", "given_line",
              "choices", "whole_band")


def input_route():
    route = v.read_route(FILE, DIGEST)
    v.require(route.geometry == SOURCE_RING and len(route.points) == 860_104,
              "wrong annulus or length")
    v.require(route.points[:2] == [(39436262, 53289077), (39436265, 53289076)]
              and route.points[-1] == (40043789, 53553980), "wrong endpoints")
    return route


def common_parts(text, size=6144):
    """Cut only between theorems. Import the preceding part for its factors."""
    first, rest = text.split("\n", 1)
    v.require(first == "import TileOp.Walk" and size >= 1, "common header")
    prefix, body = rest.split("theorem p", 1)
    body, end = ("theorem p" + body).rsplit("\nend TileOp.PaperRoute\n", 1)
    v.require(not end, "common trailer")
    declarations = re.split(r"\n(?=theorem p)", body)
    parent = "TileOp.Walk"
    for i in range(0, len(declarations), size):
        name = "Shared" if i + size >= len(declarations) else f"Factors{i // size}"
        yield name, (f"import {parent}\n" + prefix + "\n".join(declarations[i:i+size])
                     + "\nend TileOp.PaperRoute\n")
        parent = name


def tighten(modules):
    """Ask for a stronger assertion than the inner circle in the record.

    The new lower radius is checked at *every* landing. There is no
    inference from a list of sites in the larger region to the smaller one.
    """
    for name, src in modules:
        if name == "Shared":
            yield from common_parts(src)
        else:
            v.require(src.count(SOURCE_RING) == (2 if name == "Crossing" else 1),
                      "unexpected geometry")
            if name == "Crossing":
                src = src.replace("set_option maxRecDepth 4096",
                                  "set_option maxRecDepth 4096\nset_option maxHeartbeats 8000000")
            yield name, src.replace(SOURCE_RING, RING)


def emit(work, route, modules):
    files, groups, pieces = [], [], []
    for name, src in tighten(modules):
        raw = src.encode()
        with (work / (name + ".lean")).open("xb") as out:
            out.write(raw)
        files.append(f"{sha256(raw).hexdigest()}  {name}.lean\n")
        if name == "Shared" or name.startswith("Factors"):
            groups.append(name)
        elif name.startswith("Piece"):
            pieces.append(name)
    v.require(groups[-1] == "Shared" and pieces == [f"Piece{i}" for i in range(3360)],
              "wrong modules")
    manifest = "".join(files).encode("ascii")
    (work / "SHA256SUMS").write_bytes(manifest)
    v.require(v.read_back(work, replace(route, ri=66_294_377)) == POINTS, "changed walk")
    print("Coordinate SHA-256", POINTS, flush=True)
    print("Source manifest SHA-256", sha256(manifest).hexdigest(), flush=True)
    return groups, pieces


def run(work, jobs, generate):
    route = input_route()
    if not generate:
        subprocess.run(["lake", "build", "TileOp.Below"], cwd=FORMAL, check=True)
    certs = v.lucas(route.values)
    print("Proposed prime certificates", len(certs), flush=True)
    groups, pieces = emit(work, route, v.sources(route, certs))
    del certs
    (work / "Inlet.lean").write_bytes((HERE / "Inlet.lean").read_bytes())
    if generate:
        print("Sources only. No Lean checks have run.")
        return

    def compile_module(key):
        v.run_lean(work, key)
        print("Checked", key, flush=True)

    for name in groups:
        compile_module(name)
    with ThreadPoolExecutor(max_workers=jobs) as pool:
        list(pool.map(compile_module, pieces))
    compile_module("Crossing")
    result = v.run_lean(work, "Inlet")
    v.check_axioms(result, SUPPLEMENT)
    print("Checked the walk and its consequences. The two exclusions remain hypotheses.")


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--jobs", type=int, default=1, help="number of independent piece workers")
    ap.add_argument("--out", type=Path, help="keep files in a fresh directory")
    ap.add_argument("--generate", action="store_true", help="write the Lean input only")
    opt = ap.parse_args()
    if opt.jobs < 1 or (opt.generate and not opt.out):
        ap.error("--jobs must be positive and --generate needs --out")
    if opt.out:
        work = opt.out.resolve()
        work.mkdir(parents=True)
        run(work, opt.jobs, opt.generate)
    else:
        with tempfile.TemporaryDirectory() as folder:
            run(Path(folder), opt.jobs, False)


if __name__ == "__main__":
    main()
