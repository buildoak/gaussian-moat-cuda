"""Replay the neighbouring GPU letters and erasures of Figure 17 and Appendix A.

Run with Lean 4.22.0 on PATH. Only the Python standard library and the
checked-in public captures are used. No CUDA, mathlib or Lake cache.
"""
from __future__ import annotations

import argparse
from collections import Counter
from graphlib import TopologicalSorter
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

import roots
import sites
import table

HERE = Path(__file__).resolve().parent
FORMAL = HERE.parent
sys.path.insert(0, str(FORMAL))
import check

SUPPLEMENTS = ("FarmCorner", "Farm", "ThirtyGeometry", "ThirtyPaths", "ThirtyCuts", "Thirty",
               "Choices", "Distances", "Enclosures", "Shortcut", "Appointment", "Eraser", "Pencil",
               "Drawing", "Rectangle", "SmallMeeting", "MeetingPrices", "FirstMeeting", "ReadBoth")
MODULES = re.compile(rf"(?:{check.MODULE.pattern}|(?:Farm|East)(?:Table|Packet|Decode|"
                     rf"Ports|Roots|Sites|Letter)|{'|'.join(SUPPLEMENTS)})")


def generate(work):
    for s in (table.T, table.U):
        t = table.read(s)
        table.emit(work, s, t)
        table.write(work, s, "Ports")
        roots.emit(work, s, t)
        sites.emit(work, s, t)
        # Read the literal back from the file that goes to Lean. Any
        # discrepancy here is a provenance failure, even if Lean succeeds.
        text = (work / f"{s.module}Table.lean").read_text()
        literal = text.split("def wire : List Nat :=\n", 1)[1].split("\n\n", 1)[0]
        table.require(json.loads(literal) == t["dispatch_report"], "wrong recorded bytes")
    for stem in SUPPLEMENTS:
        name = stem + ".lean"
        shutil.copyfile(HERE / name, work / name)


def prepare(work):
    """Stage exactly the import closure in a fresh directory."""
    pending = ["ReadBoth"]
    graph, declarations = {}, {}
    while pending:
        key = pending.pop()
        if key in graph:
            continue
        src = work / (key.replace(".", "/") + ".lean")
        if key.startswith("TileOp."):
            src.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(FORMAL / src.relative_to(work), src)
        imports, names = check.index(src.read_text(), modules=MODULES)
        deps = [m for m in imports if m != "Std"]
        graph[key] = deps
        declarations[key] = src, names
        pending.extend(deps)
    paths = {src for src, names in declarations.values()}
    table.require(paths == set(work.rglob("*.lean")), "unread Lean file")
    fingerprint = sha256()
    for key in sorted(graph):
        fingerprint.update(key.encode()+b"\0"+declarations[key][0].read_bytes()+b"\0")
    print("Source SHA-256", fingerprint.hexdigest(), flush=True)
    return [declarations[key] for key in TopologicalSorter(graph).static_order()]


def verify(work, modules):
    want = (FORMAL / "lean-toolchain").read_text().strip().split(":v")[-1]
    version = subprocess.check_output(["lean", "--version"], cwd=FORMAL, text=True).strip()
    table.require(f"version {want}," in version, f"expected Lean {want}, got {version}")
    print(version, flush=True)
    totals = Counter()
    new = Counter()
    env = dict(os.environ, LEAN_PATH=str(work), LEAN_NUM_THREADS="1")
    for src, names in modules:
        original = src.read_bytes()
        directives = "\n" + "".join(f"#print axioms {n}\n" for n, _ in names)
        cmd = ["lean", "--root="+str(work), "--trust=0", "-j1", "-s131072",
               "-DwarningAsError=true", "-o", str(src.with_suffix(".olean")), str(src)]
        try:
            src.write_bytes(original + directives.encode())
            result = subprocess.run(cmd, cwd=FORMAL, env=env, text=True, stdout=subprocess.PIPE)
        finally:
            src.write_bytes(original)
        if result.returncode:
            print(result.stdout)
            result.check_returncode()
        counts = check.inspect(result.stdout, names)
        totals.update(counts)
        if src.parent == work:
            new.update(counts)
        print("PASS", src.relative_to(work), f"({len(names)})", flush=True)
    print("The two letters and their composition", dict(sorted(new.items())))
    print("With all dependencies", dict(sorted(totals.items())))


def run(work, sources):
    generate(work)
    modules = prepare(work)
    if sources:
        print("Sources only. No Lean proof has been checked.")
    else:
        verify(work, modules)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--out", type=Path, help="keep the expanded proof in a new directory")
    p.add_argument("--sources", action="store_true", help="write sources only, requires --out")
    args = p.parse_args()
    if args.out:
        dst = args.out.resolve()
        dst.mkdir(parents=True, exist_ok=False)
        run(dst, args.sources)
    elif args.sources:
        p.error("--sources requires --out")
    else:
        with tempfile.TemporaryDirectory(prefix="tileop-farm-") as tmp:
            run(Path(tmp).resolve(), False)
