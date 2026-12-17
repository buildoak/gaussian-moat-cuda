# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Which K=40 crossings survive the loss of P to A? Can another prime finish?

Rebuild just the last of 64 disjoint intervals of x. All sites stay in
the graph. Every inter-column edge is considered in increasing x order.
The second experiment keeps all the edges as well. T, U and V may still
belong to a path, but are ineligible when updating its component maximum.
"""
import argparse
from pathlib import Path
import os
import subprocess
import tempfile

from records import (CASES, HERE, SOURCE, check_machine, check_record, compile_one,
                     digest, exact, parse, require, source_check)
from receipts import single_run
from reproduce import execute, encode, create

P = (599595631, 609775506)
A = (599595637, 609775508)
T = (599595644, 609775515)
U = (T[0]+41, T[1]-41)
V = (T[0]+56, T[1]-56)
TIPS = (T, U, V)
CASE = CASES["k40"]
N, PART = 64, 63
LIMITS = CASE.interval(PART, N)
LINK = "                link(a.hits[j].id,v.id,s);"
WITHOUT = """                if (!(a.x==599595631u && b.x==599595637u &&
                      a.hits[j].y==609775506u && v.y==609775508u))
                    link(a.hits[j].id,v.id,s);"""
INSERT = "            const u32 id = f.insert({p,inner});"


def filtered(tips=TIPS):
    # Point{} is the ordinary empty maximum. It never enters a coordinate
    # comparison for edges. No excluded site is an inner mark or an x cut.
    choices = " ||\n                                 ".join(
        f"(x=={x}u && y=={y}u)" for x, y in tips)
    return f"""            const bool omit = {choices};
            const u32 id = f.insert({{omit ? Point{{}} : p,inner}});"""


def modified(other=False, tips=TIPS):
    source_check()
    sources = {name: (HERE / name).read_bytes() for name in SOURCE}
    code = sources["direct.cpp"]
    before, after = (INSERT, filtered(tips)) if other else (LINK, WITHOUT)
    exact(code.count(before.encode()), 1, "location of the single source edit")
    sources["direct.cpp"] = code.replace(before.encode(), after.encode())
    fingerprint = digest(b"".join(sources.values()))
    return sources, fingerprint


def build_variant(tmp, other=False, tips=TIPS):
    sources, fingerprint = modified(other, tips)
    for name, content in sources.items():
        create(tmp / name, content)
    create(tmp / "build.sh", (HERE / "build.sh").read_bytes())
    answer = subprocess.check_output(["sh", "build.sh", "40"], cwd=tmp, text=True)
    exact(answer.strip(), f"Source SHA-256 {fingerprint}", "alternate build")
    return tmp / "direct40", fingerprint


def run(out, jobs, slab, label, other=False):
    host = {"machine": label, "jobs": jobs, "slab": slab}
    check_machine(host)
    first, end = LIMITS
    require(first+6 <= P[0] < A[0] < end-6, "edge must be interior to the last piece")
    exact(sum((x-y)**2 for x, y in zip(P, A)), 40, "squared length")
    require(all(first+6 <= x < end-6 and (CASE.inner+7)**2 < x*x+y*y <= CASE.outer**2
                for x, y in TIPS), "maximum exclusions must be interior, unmarked sites")
    name = "other" if other else "without"
    spec = ({"schema": "other-ends-slice-v1", "ignored_in_maximum": TIPS}
            if other else {"schema": "one-edge-slice-v1", "order": [P, A]})
    out.mkdir(parents=True, exist_ok=True)
    require(not any(out.glob(name+".*")), "choose a fresh output directory")
    with tempfile.TemporaryDirectory() as scratch:
        folder = Path(scratch)
        binary, fingerprint = build_variant(folder, other)
        geometry = compile_one(HERE / "geometry.cpp", folder / "geometry")
        host["compiler"] = subprocess.check_output(
            [os.environ.get("CXX", "c++"), "--version"], text=True).splitlines()[0]
        host["binary_sha256"] = digest(binary.read_bytes())
        log = out / (name+".log")
        receipt = out / (name+".seam")
        cmd = CASE.args() + ["--jobs", str(jobs), "--slab", str(slab), "--progress", "512",
                             "--chunks", str(N), "--chunk", str(PART), "--save", str(receipt)]
        print("K=40", spec, LIMITS, fingerprint, flush=True)
        data, machine = execute(binary, cmd, log, host)
        create(out / (name+".json"), data)
        check_record(parse(data), CASE, geometry, LIMITS)
        cut = receipt.read_bytes()
        exact(cut[:72].hex(), (b"GMSEAM01"+fingerprint.encode()).hex(), "alternate receipt")
        exact(digest(cut[:-32]), cut[-32:].hex(), "alternate receipt checksum")
        run_info = single_run(data, log.read_bytes(), machine, fingerprint)
        create(out / (name+".run.json"), encode({
            **spec, "cut_sha256": digest(cut),
            "record": parse(data), "execution": run_info}))
        print("Last slice", name, digest(data), parse(data)["farthest"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--machine", default="local")
    parser.add_argument("--jobs", type=int, default=1)
    parser.add_argument("--slab", type=int, default=64)
    parser.add_argument("--other-ends", action="store_true",
                        help="keep every jump but ignore T,U,V when taking maxima")
    args = parser.parse_args()
    run(args.out.resolve(), args.jobs, args.slab, args.machine, args.other_ends)
