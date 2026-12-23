# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Prove the existence of an annular crossing from a saved sequence of points.

Python proposes Lucas certificates and writes Lean source. The Lean kernel
checks the primality proofs, coordinates, jumps and two collar inequalities.
Only the path is needed. No GPU, profile, prime table or run log is read.
"""

import argparse
from array import array
from ast import literal_eval
from collections import Counter
from dataclasses import dataclass
from hashlib import sha256
import json
from math import isqrt
import os
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory

FORMAL = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(FORMAL))
import check

EVIDENCE = FORMAL.parent / "paper" / "evidence"
HISTORICAL = {
    "calibration": (
        "k36-r80000000-w15782.json",
        "50baed6d8e78f25c5a905c656aa772af4b1d081e4ce38d36e5ec7b369446a4a2",
    ),
    "appendix": (
        "k36-r73339843-w32768.json",
        "e7e96a2a2b9e2eb260c85e6f8be272c2082f9497f0c213d50ada73218211ed22",
    ),
}

JUMPS_PER_PIECE = 256
IMPORTS = re.compile(r"TileOp\.[A-Za-z0-9]+|Shared|Piece[0-9]+|Crossing|WalkDistinct|Positions|Std")
LEAN_FLAGS = ["--trust=0", "-j2", "-DautoImplicit=false", "-DwarningAsError=true", "-s262144"]
AXIOMS = check.ALLOWED


def require(test, message):
    if not test:
        raise ValueError(message)


def unique_keys(items):
    obj = dict(items)
    require(len(obj) == len(items), "duplicate JSON key")
    return obj


def integer(x):
    # No float conversion or interpolation of unvalidated text in Lean.
    require(type(x) is int and 0 <= x < 2**32, "expected a nonnegative 32-bit integer")
    return x


@dataclass
class Route:
    k: int
    ri: int
    ro: int
    points: list

    @property
    def geometry(self):
        return f"{self.k} {self.ri} {self.ro}"

    @property
    def values(self):
        # In the octant, the only possible axis is a = 0.
        return [a * a + b * b if a else b for a, b in self.points]


def read_route(file, digest):
    raw = file.read_bytes()
    require(sha256(raw).hexdigest() == digest, "wrong SHA-256 of the JSON bytes")
    doc = json.loads(raw, object_pairs_hook=unique_keys)
    require(
        integer(doc["schema_version"]) == 1 and doc["region"] == "full-octant",
        "expected a version 1 full-octant path",
    )
    k, ri, ro = (integer(doc[key]) for key in ("k_sq", "r_inner", "r_outer"))
    require(k and 0 < ri < ro and (ro - ri) ** 2 > 4 * k, "expected disjoint collars")
    path = doc["path"]
    require(type(path) is list and len(path) > 1, "missing path")
    points = []
    for p in path:
        require(type(p) is dict and set(p) == {"a", "b"}, "expected a coordinate pair")
        a, b = integer(p["a"]), integer(p["b"])
        require(a <= b <= ro, "point outside canonical octant or bounding box")
        points.append((a, b))
    return Route(k, ri, ro, points)


def divisors(maximum):
    """Small ordinary primes for trial division of the predecessors."""
    # For an odd prime candidate n, (n - 1)/2 bounds its odd part.
    # Work in blocks so only the primes themselves stay in memory.
    limit = isqrt(maximum // 2) + 2
    top = isqrt(limit - 1) + 1
    sieve = bytearray(b"\x01") * top
    for p in range(2, isqrt(top - 1) + 1):
        if sieve[p]:
            sieve[p * p :: p] = bytes((top - 1) // p - p + 1)
    base = [p for p in range(2, top) if sieve[p]]
    result = array("I")
    block = 1 << 22
    for start in range(2, limit, block):
        end = min(start + block, limit)
        mask = bytearray(b"\x01") * (end - start)
        for p in base:
            if p * p >= end:
                break
            low = max(p * p, start + (-start) % p)
            if low < end:
                mask[low - start :: p] = bytes((end - 1 - low) // p + 1)
        result.extend(i for i, flag in enumerate(mask, start) if flag)
    return result


def prime_hint(x):
    """A Miller-Rabin filter for proposing factors. The proof uses Lucas."""
    if x <= 2 or x % 2 == 0:
        return x == 2
    d = x - 1
    s = 0
    while d % 2 == 0:
        d //= 2
        s += 1
    for a in (2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37):
        if a >= x:
            break
        z = pow(a, d, x)
        if z == 1 or z == x - 1:
            continue
        for _ in range(s - 1):
            z = z * z % x
            if z == x - 1:
                break
        else:
            return False
    return True


def factors(n, primes):
    """Propose a complete factorization of n-1, including repeated factors."""
    x = n - 1
    for q in primes:
        if q * q > x:
            break
        if x % q:
            continue
        while x % q == 0:
            yield q
            x //= q
        # A cheap hint that we can stop trial division. Every factor must
        # still have a complete recursive primality proof, including x.
        if x > 1 and prime_hint(x):
            break
    if x > 1:
        yield x


def lucas(values):
    """Certificates shared by all pieces. Failure to generate proves nothing."""
    require(all(2 <= n < 2**64 and (n == 2 or n % 2) for n in values), "invalid prime candidate")
    primes = divisors(max(values))
    certs = {}

    def visit(n):
        if n in certs:
            return
        fs = list(factors(n, primes))
        distinct = sorted(set(fs))
        for q in distinct:
            visit(q)
        for a in range(1, min(n, 4096)):
            if pow(a, n - 1, n) == 1 and all(pow(a, (n - 1) // q, n) != 1 for q in distinct):
                certs[n] = (a, fs)
                return
        raise ValueError(f"no Lucas certificate found for {n}")

    for n in values:
        visit(n)
    return certs


def dependencies(roots, certs):
    needed = set()
    todo = list(roots)
    while todo:
        x = todo.pop()
        if x not in needed:
            needed.add(x)
            todo.extend(certs[x][1])
    return needed


def proven(n):
    return f"⟨{n}, p{n}⟩"


def literal(items, columns=2):
    """Keep long coordinate and prime lists readable in the generated source."""
    rows = [", ".join(items[i : i + columns]) for i in range(0, len(items), columns)]
    return "[" + ",\n     ".join(rows) + "]"


def preamble(module, needed, certs):
    lines = [
        f"import {module}",
        "",
        "namespace TileOp.PaperRoute",
        "open Lucas Radial Walk",
        "set_option maxRecDepth 4096",
        "",
    ]
    for n in sorted(needed):
        a, fs = certs[n]
        args = [proven(f) for f in fs]
        head = f"theorem p{n} : IsPrime {n} := check_sound {n} {a}"
        line = f"{head} [{', '.join(args)}] rfl"
        if len(line) > 100:
            line = f"{head}\n    {literal(args)} rfl"
        lines.append(line)
    return lines


def balanced(terms, combine):
    if len(terms) == 1:
        return terms[0]
    mid = len(terms) // 2
    return combine(balanced(terms[:mid], combine), balanced(terms[mid:], combine))


def sources(route, certs, jumps=JUMPS_PER_PIECE):
    """Produce ordinary inspectable Lean modules, once per shared prime."""
    points, values = route.points, route.values
    geom = route.geometry
    blocks = [slice(i, i + jumps + 1) for i in range(0, len(points) - 1, jumps)]
    deps = [dependencies(values[s], certs) for s in blocks]
    counts = Counter(n for group in deps for n in group)
    common = {n for n, count in counts.items() if count > 1}
    end = "\nend TileOp.PaperRoute\n"
    yield "Shared", "\n".join(preamble("TileOp.Walk", common, certs)) + end
    for i, s in enumerate(blocks):
        part = points[s]
        body = preamble("Shared", deps[i] - common, certs)
        body += [
            "",
            f"noncomputable def xs{i} : List Point :=",
            f"    {literal(list(map(str, part[1:])), 3)}",
            "",
            f"theorem piece{i} : Checked {geom} {part[0]} {len(part) - 1} xs{i} {part[-1]} :=",
            f"  of_check _ _ _ _ _ xs{i}",
            f"    {literal(list(map(proven, values[s])))} rfl",
        ]
        yield f"Piece{i}", "\n".join(body) + end

    ids = range(len(blocks))
    xs = balanced([f"xs{i}" for i in ids], lambda a, b: f"({a} ++ {b})")
    proof = balanced([f"piece{i}" for i in ids], lambda a, b: f"(Checked.append {a} {b})")
    lines = [f"import Piece{i}" for i in ids] + [
        "",
        "namespace TileOp.PaperRoute",
        "open Radial Walk",
        "set_option maxRecDepth 4096",
        "",
        f"noncomputable def landings : List Point := {xs}",
        f"theorem route : Checked {geom} {points[0]} {len(points) - 1} landings {points[-1]} :=",
        f"  {proof}",
        f"theorem span : Crosses GPrime {geom} :=",
        "  route.crossing (by decide) (by decide)",
        "#check route",
        "#check span",
        "#print axioms route",
        "#print axioms span",
    ]
    yield "Crossing", "\n".join(lines) + end


def check_axioms(log, names=("route", "span")):
    for name in names:
        prefix = re.escape(f"'TileOp.PaperRoute.{name}' ")
        pattern = r"(?:does not depend on any axioms|depends on axioms: \[([^\]\n]+)\])"
        hits = re.findall("^" + prefix + pattern + "$", log, re.MULTILINE)
        require(len(hits) == 1, f"axiom audit failed for {name}")
        if hits[0]:
            require(set(hits[0].split(", ")) <= AXIOMS, f"axiom audit failed for {name}")


def prepare(work, *, calibration=False):
    """Rebuild the walk checker and the distinctness lemma in a clean directory."""
    source = Path(__file__).with_name("WalkDistinct.lean")
    (work / source.name).write_bytes(source.read_bytes())
    root = "WalkDistinct"
    if calibration:
        root = "WalkModules"
        (work / "WalkModules.lean").write_text("import WalkDistinct\nimport TileOp.Overgraph\n")
    check.verify(work, check.prepare(work, root, IMPORTS))


def run_lean(folder, module):
    src = folder / (module + ".lean")
    check.index(src.read_text(encoding="utf-8"), modules=IMPORTS)
    args = ["lean", *LEAN_FLAGS, f"--root={folder}"]
    args.extend(["-o", str(src.with_suffix(".olean"))])
    env = dict(os.environ, LEAN_PATH=str(folder))
    process = subprocess.run(
        [*args, str(src)],
        cwd=FORMAL,
        env=env,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
    )
    if process.stdout:
        print(process.stdout, end="", flush=True)
    process.check_returncode()
    if module == "Crossing":
        check_axioms(process.stdout)
    return process.stdout


def index_tree(entries, indent=2):
    """Decision tree assigning a position to a squared norm."""
    if len(entries) == 1:
        return entries[0][1]
    middle = len(entries) // 2
    gap = " " if len(entries) <= 2 else "\n" + " " * (indent + 2)
    left = index_tree(entries[:middle], indent + 2)
    right = index_tree(entries[middle:], indent + 2)
    return f"(.fork {entries[middle][0]}{gap}{left}{gap}{right})"


def positions(route):
    """Use small definitions for subtrees so Lean can elaborate them separately."""
    points = route.points
    rows = sorted((a * a + b * b, f"(.leaf {i})") for i, (a, b) in enumerate(points))
    sections = []
    out = ["import WalkDistinct", "", "namespace TileOp.PaperRoute", "open Walk", ""]
    for i in range(0, len(rows), 64):
        name = f"part{i // 64}"
        sections.append((rows[i][0], name))
        out += [f"noncomputable def {name} : Decoder :=", "  " + index_tree(rows[i : i + 64]), ""]
    out += [
        "noncomputable def routeIndex : Decoder :=",
        "  " + index_tree(sections),
        "",
        "end TileOp.PaperRoute",
        "",
    ]
    return "\n".join(out)


def count(route, jumps=JUMPS_PER_PIECE):
    """Check the proposed position at every single point, then count vertices."""
    n, p = len(route.points), route.points[0]
    names = []
    out = [
        "import Crossing",
        "import Positions",
        "",
        "namespace TileOp.PaperRoute",
        "open Walk Radial",
        "set_option maxRecDepth 4096",
        "set_option maxHeartbeats 2000000",
        "",
    ]
    for i, j in enumerate(range(1, n, jumps)):
        names.append(f"indices{i}")
        out.append(f"theorem indices{i} : Indexed routeIndex {j} {min(j + jumps, n)} xs{i} := rfl")
    proof = balanced(names, lambda x, y: f"(Indexed.append {x} {y})")
    out += [
        "",
        f"theorem ordered : Indexed routeIndex 0 {n} ({p} :: landings) :=",
        f"  indexed_cons.mpr ⟨rfl, {proof}⟩",
        "",
        f"theorem different : ({p} :: landings).Nodup := ordered.nodup",
        "",
        "#check ordered",
        "#check different",
        "#print axioms ordered",
        "#print axioms different",
        "",
        "end TileOp.PaperRoute",
        "",
    ]
    return "\n".join(out)


def read_piece(work, route, i, first):
    source = (work / f"Piece{i}.lean").read_text(encoding="utf-8")
    rhs = source.split(f"noncomputable def xs{i} : List Point :=")[1]
    literals, signature = rhs.split(f"theorem piece{i} : Checked ")
    part = literal_eval(literals.strip())
    require(
        signature.startswith(f"{route.geometry} {first} {len(part)} xs{i} {part[-1]} :="),
        "wrong piece endpoints",
    )
    return part


def read_back(work, route):
    """Read the emitted coordinate literals back in the order used by the proof."""
    crossing = (work / "Crossing.lean").read_text(encoding="utf-8")
    xs = crossing.split("noncomputable def landings : List Point := ")[1].splitlines()[0]
    require(not re.sub(r"xs\d+|[ +()]", "", xs), "unexpected landing expression")
    points = [route.points[0]]
    for i, index in enumerate(re.findall(r"xs(\d+)", xs)):
        require(index == str(i), "pieces out of order")
        part = read_piece(work, route, i, points[-1])
        points.extend(part)
    require(points == route.points, "coordinates differ from the JSON")
    goal = f"{route.geometry} {points[0]} {len(points) - 1} landings {points[-1]}"
    require(f"theorem route : Checked {goal} :=" in crossing, "wrong walk statement")
    vector = "".join(f"{x},{y}\n" for x, y in points).encode("ascii")
    return sha256(vector).hexdigest()


def calibration_step(work):
    """Check §D.4 against the compiled §6.1 walk, leaving the generated manifest intact."""
    source = Path(__file__).with_name("Calibration.lean")
    (work / source.name).write_bytes(source.read_bytes())
    log = run_lean(work, source.stem)
    check_axioms(log, ("extended", "span787", "arrived790", "exclude788"))


def verify(route, save=None, *, calibration=False):
    require(
        len({a * a + b * b for a, b in route.points}) == len(route.points),
        "repeated squared norm, cannot certify distinct positions this way",
    )
    if save:
        save.mkdir(parents=True, exist_ok=False)
    manifest = []
    with TemporaryDirectory(prefix="tileop-walk-") as tmp:
        work = Path(tmp).resolve()
        prepare(work, calibration=calibration)
        print(f"Preparing prime certificates for {len(route.points):,} sites", flush=True)
        certs = lucas(route.values)
        print(f"{len(route.points):,} sites, {len(certs):,} distinct Lucas proofs", flush=True)

        def write_and_run(module, text):
            filename = module + ".lean"
            raw = text.encode("utf-8")
            (work / filename).write_bytes(raw)
            if save:
                (save / filename).write_bytes(raw)
            manifest.append(f"{sha256(raw).hexdigest()}  {filename}\n")
            print(f"Checking {module}", flush=True)
            return run_lean(work, module)

        for module, text in sources(route, certs):
            write_and_run(module, text)
        print("Coordinate SHA-256", read_back(work, route), flush=True)
        write_and_run("Positions", positions(route))
        log = write_and_run("Count", count(route))
        check_axioms(log, ("ordered", "different"))
        if calibration:
            calibration_step(work)
    hashes = "".join(manifest).encode("ascii")
    if save:
        (save / "SHA256SUMS").write_bytes(hashes)
    print("SHA-256 of generated Lean source manifest", sha256(hashes).hexdigest())


def witness(which):
    filename, digest = HISTORICAL[which]
    return EVIDENCE / "witnesses" / filename, digest


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("which", choices=HISTORICAL)
    parser.add_argument("--save", type=Path, help="keep generated Lean sources in a new directory")
    args = parser.parse_args()
    file, digest = witness(args.which)
    route = read_route(file, digest)
    print("JSON SHA-256", digest, flush=True)
    print("K, inner radius, outer radius", route.geometry, flush=True)
    verify(route, args.save, calibration=args.which == "calibration")


if __name__ == "__main__":
    main()
