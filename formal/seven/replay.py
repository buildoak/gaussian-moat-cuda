# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""A 2,075-jump walk and a proof that six changes of side cannot suffice."""

from __future__ import annotations
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
from pathlib import Path
from tempfile import TemporaryDirectory
import argparse
import lzma
import os
import re
import shutil
import subprocess
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "paths"))
import verify as walk
from verify import check, require

ROUTE = HERE.parents[1] / "paper/evidence/seven/walk.json"
ROUTE_HASH = "8b1e74c7f8d60fd82d464f6d61bf7ca151ed455fee6724ed97125182a58d3d48"
ROW_HASH = "fc7b3cb6a3caac87a2d3eb2d19d8f3051e25025d7a38973c0fae77f198092c38"
ARCHIVE_HASH = "57a1360d2489d71f3c1e9ccbc1054b2a1b8752064f99844f1ca2a5bf8e386ef8"
IMPORTS = re.compile(walk.IMPORTS.pattern + r"|Seven|Proof|Sheet|Strip[0-9]+|AllRows")
BASE, HEIGHT, SIZE = 59091900, 5400, 30
PIECES = range(0, HEIGHT, SIZE)
HEADER = """namespace TileOp.Seven
set_option maxHeartbeats 4000000
set_option maxRecDepth 24000
set_option exponentiation.threshold 4096
set_option Elab.async false
"""
END = "\nend TileOp.Seven\n"


def read_rows():
    data = (HERE/"rows.xz").read_bytes()
    require(sha256(data).hexdigest() == ARCHIVE_HASH, "different row archive")
    raw = lzma.decompress(data)
    require(sha256(raw).hexdigest() == ROW_HASH, "different row certificate")
    rows = {}
    for line in raw.decode("ascii").splitlines():
        y, r, low, count, hints = line.split()
        y, low, count = map(int, (y, low, count))
        require(BASE <= y < BASE+HEIGHT and y not in rows, "row number")
        for value, length in [(r, 7*3000), (hints, count*40)]:
            require(re.fullmatch(r"0x[0-9a-f]+", value) and
                    int(value, 16).bit_length() <= length, "row encoding")
        require(6 <= low < 3000 and 0 <= count <= 3000, "row limits")
        rows[y] = (r, low, count, hints)
    require(len(rows) == 5002 and sum(q[2] for q in rows.values()) == 426644, "inventory")
    return [rows.get(y, ("0", 6, 0, "0")) for y in range(BASE, BASE+HEIGHT)]


def tree(a, b, get):
    """Lookup table on [a,b). Use the same total function in every job."""
    if b == a+1:
        return str(get(a))
    mid = (a+b)//2
    return f"(if y < {mid} then {tree(a,mid,get)} else {tree(mid,b,get)})"


def sheet_source(rows):
    lines = ["import Seven\n", HEADER]
    for i in PIECES:
        body = tree(BASE+i, BASE+i+SIZE, lambda y: rows[y-BASE][0])
        lines.append(f"def group{i} (y : Nat) : Nat :=\n  {body}\n")

    def pick(a, b):
        if b-a == 1:
            return f"group{a*SIZE} y"
        m = (a+b)//2
        return f"(if y < {BASE+m*SIZE} then {pick(a,m)} else {pick(m,b)})"

    lines.extend(["def sheet (y : Nat) : Nat :=\n  if y < 59091900 then 0 else if y < 59097300 then\n   ",
                  pick(0, len(PIECES)), " else 0", END])
    return "".join(lines)


def strip_source(rows, i):
    data = ",".join(f"⟨{a},{b},{c}⟩" for _, a, b, c in rows[i:i+SIZE])
    return f"""import Sheet
{HEADER}def data{i} : List Row := [{data}]
theorem strip{i} : Zone sheet {BASE+i} {SIZE} := by_rows {BASE+i} data{i} rfl
#print axioms strip{i}
""" + END


def full_source():
    imports = "".join(f"import Strip{i}\n" for i in PIECES)
    joins = walk.balanced([f"strip{i}" for i in PIECES], lambda a,b: f"(append {a} {b})")
    return imports + "import Proof\n" + HEADER + f"""theorem complete : Atlas sheet :=
  {joins}
theorem marked : Mark sheet target 0 :=
  ⟨by decide,1503,59097070,rfl,by decide,by decide,by decide,rfl⟩
theorem necessary {{p : Radial.Point}} {{n : Nat}} {{xs : List Radial.Point}}
    (w : ToTarget p n xs) : 7 ≤ changes p xs :=
  lower complete marked (near w.1.2) w.2
#check necessary
#print axioms marked
#print axioms complete
#print axioms necessary
""" + END


def final_source():
    return "import AllRows\nimport Crossing\n" + HEADER + """open PaperRoute
theorem count : changes (53926705,59092396) landings = 7 := by decide +kernel
theorem seven : Exact := both complete marked route (by decide) count
#print target
#print right
#print ToTarget
#print Exact
#check seven
#print axioms count
#print axioms seven
""" + END


def compile_module(work, name, text, names=()):
    check.index(text, modules=IMPORTS)
    src = work/f"{name}.lean"
    src.write_text(text, encoding="utf-8")
    cmd = ["lean", "--trust=0", "-j1", "-s262144", "-DautoImplicit=false",
           "-DwarningAsError=true", f"--root={work}", "-o", str(src.with_suffix(".olean")),
           str(src)]
    result = subprocess.run(cmd, cwd=HERE.parent, text=True, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, env=dict(os.environ, LEAN_PATH=str(work)))
    if result.returncode:
        print(result.stdout[:2500], flush=True)
        result.check_returncode()
    for theorem in names:
        prefix = re.escape(f"'TileOp.Seven.{theorem}' ")
        suffix = r"(?:does not depend on any axioms|depends on axioms: \[([^\]\n]+)\])"
        match = re.findall("^"+prefix+suffix+"$", result.stdout, re.M)
        require(len(match) == 1 and (not match[0] or
                set(match[0].split(", ")) <= check.ALLOWED), "axiom audit failed for "+theorem)
    if name in ("AllRows", "Together"):
        print(result.stdout, end="", flush=True)
    return result.stdout


def lower_bound(work, jobs):
    rows = read_rows()
    print("Checking the common sheet", flush=True)
    compile_module(work, "Sheet", sheet_source(rows))

    def part(i):
        compile_module(work, f"Strip{i}", strip_source(rows, i), [f"strip{i}"])
        return i

    with ThreadPoolExecutor(jobs) as workers:
        for k, i in enumerate(workers.map(part, PIECES), 1):
            require(i == PIECES[k-1], "strip order")
            if k == 1 or k % 10 == 0:
                print(f"Checked {k}/{len(PIECES)} strips of {SIZE} rows", flush=True)
    compile_module(work, "AllRows", full_source(), ["marked", "complete", "necessary"])


def upper_bound(work):
    route = walk.read_route(ROUTE, ROUTE_HASH)
    require(route.geometry == "36 80000000 80004131" and len(route.points) == 2076,
            "unexpected witness geometry")
    certs = walk.lucas(route.values)
    print(f"Checking {len(certs):,} Lucas certificates", flush=True)
    for name, text in walk.sources(route, certs):
        print("Checking", name, flush=True)
        (work/f"{name}.lean").write_text(text, encoding="utf-8")
        walk.run_lean(work, name)
    print("Coordinate SHA-256", walk.read_back(work, route), flush=True)
    shutil.copyfile(HERE.parent/"paths/WalkDistinct.lean", work/"WalkDistinct.lean")
    walk.run_lean(work, "WalkDistinct")
    (work/"Positions.lean").write_text(walk.positions(route), encoding="utf-8")
    walk.run_lean(work, "Positions")
    (work/"Count.lean").write_text(walk.count(route), encoding="utf-8")
    log = walk.run_lean(work, "Count")
    walk.check_axioms(log, ("ordered", "different"))


def prove(work, jobs, save):
    for name in ("Proof.lean", "Seven.lean"):
        shutil.copyfile(HERE/name, work/name)
    check.verify(work, check.prepare(work, "Proof", IMPORTS))
    upper_bound(work)
    lower_bound(work, jobs)
    compile_module(work, "Together", final_source(), ["count", "seven"])
    files = sorted(work.rglob("*.lean"))
    manifest = "".join(sha256(p.read_bytes()).hexdigest()+"  "+p.relative_to(work).as_posix()+"\n"
                       for p in files).encode("ascii")
    if save:
        save.mkdir(parents=True, exist_ok=False)
        for src in files:
            dest = save/src.relative_to(work)
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(src, dest)
        (save/"SHA256SUMS").write_bytes(manifest)
    print("Lean source manifest SHA-256", sha256(manifest).hexdigest())
    print("PASS 2,075 jumps. Seven changes of side are possible and necessary.")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--jobs", type=int, default=1, help="simultaneous row proofs")
    p.add_argument("--save", type=Path, help="save the complete Lean sources in a new directory")
    args = p.parse_args()
    require(args.jobs >= 1, "expected at least one worker")
    require(not args.save or not args.save.exists(), "choose a new directory")
    with TemporaryDirectory(prefix="tileop-seven-") as temp:
        prove(Path(temp).resolve(), args.jobs, args.save)
