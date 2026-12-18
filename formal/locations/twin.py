"""Produce the second drawing in Appendix C.2.

The only seed is a lattice point. We run an ordinary breadth-first
search on a deliberately weak predicate. Every point on the proposed
list other than the seed must then supply its own primality proof.
"""
from collections import deque
from pathlib import Path
import re
import shutil
import sys

Z = (280907479, 807638314)
A = (280907477, 807638310)
B = (280907477, 807638318)
LOW = (280907407, 807638294)
WIDTH, HEIGHT = 128, 143
STEPS = [(i, j) for i in range(-6, 7) for j in range(-6, 7) if i*i + j*j <= 40]


def norm(z):
    x, y = z
    return x*x + y*y


def explore():
    queue = deque([Z])
    points = [Z]
    seen = set()
    while queue:
        x, y = queue.popleft()
        for i, j in STEPS:
            q = (x+i, y+j)
            if q in seen:
                continue
            seen.add(q)
            n = norm(q)
            if q != Z and pow(2, n-1, n) == 1:
                points.append(q)
                if len(points) > 206:
                    raise ValueError("extra landing near the second dot")
                queue.append(q)
    return points, seen


def bits(seen):
    result = 0
    for x, y in seen:
        if not (0 <= x-LOW[0] < WIDTH and 0 <= y-LOW[1] < HEIGHT):
            raise ValueError("site outside the rectangle")
        result |= 1 << (x-LOW[0] + WIDTH*(y-LOW[1]))
    return result


def write(work, name, lines):
    path = work / (name + ".lean")
    path.write_text("\n".join(lines + ["", "end TileOp.Twin", ""]), encoding="utf-8")
    return path.read_text(encoding="utf-8")


def data(work, points, seen, v):
    """List the proposed dots and a single integer encoding the union of their disks."""
    v.require(points[:3] == [Z, A, B] and len(points) == 206, "unexpected component")
    v.require(len(seen) == 6966 and len(STEPS) == 129, "unexpected number of sites")
    txt = write(work, "TwinData", [
        "import TileOp.FalseBridge", "",
        "namespace TileOp.Twin", "open Radial", "",
        f"def Z' : Point := {Z}", f"def A : Point := {A}", f"def B : Point := {B}", "",
        "def branch : List Point :=", "  "+v.literal(list(map(str, points[3:])), 3),
        "", "def crew := B :: branch", "def dots := A :: crew", "def board := Z' :: dots",
        "", "def picture : Nat :=", f"  0x{bits(seen):x}"])
    got = [(int(x), int(y)) for x, y in re.findall(r"\((\d+), (\d+)\)", txt)]
    word = int(txt.split("0x")[1].split()[0], 16)
    places = {(LOW[0]+i%WIDTH, LOW[1]+i//WIDTH)
              for i in range(word.bit_length()) if (word >> i) & 1}
    v.require(points == got and places == seen, "drawing readback")


def proofs(work, points, v):
    """Certify the 205 primes in the same order as the points on the drawing."""
    values = [norm(q) for q in points[1:]]
    certs = v.lucas(values)
    lines = [
        "import TwinGrid", "",
        "namespace TileOp.Twin", "open Radial Lucas", "",
        "set_option Elab.async false", "set_option maxRecDepth 8192", ""]
    for p, (a, fs) in sorted(certs.items()):
        args = ", ".join(f"p{q}" for q in fs)
        lines.append(f"private def p{p} := Lucas.certify {p} {a} [{args}] rfl")
    lines.extend(["", "private def primes : List Prime :=",
                  "  "+v.literal([f"p{q}" for q in values], 4), "",
                  "theorem real {p : Point} (h : p ∈ dots) : GPrime p :=",
                  "  match_dots dots primes (by decide +kernel) h"])
    write(work, "TwinPrimes", lines)
    return len(certs)


def check(work, seen, v):
    """Charge a site to its row once, however many jump circles cover it."""
    lines = ["import TwinGrid", "", "namespace TileOp.Twin", "open Radial", "",
             "set_option Elab.async false", "set_option maxRecDepth 4096", ""]
    parts = []
    for j in range(HEIGHT):
        count = sum(y == LOW[1]+j for x, y in seen)
        name = f"line{j}"
        lines.extend([f"private theorem {name} : Done {j*WIDTH} {WIDTH} {count} :=",
                      "  by unfold Done; decide +kernel"])
        parts.append(name)
    lines.extend(["", f"theorem complete : Done 0 {WIDTH*HEIGHT} {len(seen)} :=",
                  "  "+v.balanced(parts, lambda a, b: f"(Done.join {a} {b})")])
    write(work, "TwinRows", lines)


def emit(work: Path, formal: Path):
    sys.path.insert(0, str(formal))
    from paths import verify as v
    for stem in ["TwinGrid", "TwinWalk", "Twin"]:
        shutil.copyfile(Path(__file__).with_name(stem+".lean"), work / (stem+".lean"))
    points, seen = explore()
    data(work, points, seen, v)
    check(work, seen, v)
    return proofs(work, points, v)
