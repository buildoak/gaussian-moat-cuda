# /// script
# requires-python = ">=3.9"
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
import gzip
from hashlib import sha256
import json
from math import isqrt
import os
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory

FORMAL = Path(__file__).resolve().parents[1]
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
DIRECT = {
    "direct-calibration": (
        "calibration.json",
        "08ecb2b990cc7c7408551443f626460a0b554343b8b79e385c44bd14605b8679",
        "High",
    ),
    "direct-lower": (
        "lower.json",
        "ce270ffa33c753f00a34ec9b0bddbf60442a92d2f1ee55acb0eb35ec20dcd4e3",
        "Lower",
    ),
    "direct-k40": (
        "k40.json",
        "f2df7b2f58088584ad39a6a0cda95a96715081ebd4cf5a31665e2455e0576a92",
        "Forty",
    ),
    "direct-far40": (
        "far40.json",
        "df4a443c64b645c498b8c1c491141a06d77c636a0c5cb183589cde7b9f9bfe81",
        "FarForty",
    ),
}
FORTY = {"direct-k40", "direct-far40"}
GUEST36 = (
    "guest36.json.gz",
    "49095501626ccd60b4ed44433acffc2725bd0beb94e2ffa8067e0f242f72d6a0",
)
WIDE_EDGE = "85c874da5c9fa858aa7765d1335bc46bb5694134ff5b63be66b8ff390b389779"
JUMPS_PER_PIECE = 256
# The K40 shared module contains over 37,000 short declarations.
# Let Lean use a larger thread stack while checking these lists.
LEAN_FLAGS = ["--trust=0", "-j2", "-DautoImplicit=false", "-DwarningAsError=true", "-s262144"]
AXIOMS = {"propext", "Classical.choice", "Quot.sound"}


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
    if file.suffix == ".gz":
        raw = gzip.decompress(raw)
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
    # The 855-million shell needs a larger table than the two K36 shells.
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


def corollaries(route):
    """Additional results, each explicitly conditional on a smaller-radius bound."""
    if route.k != 36:
        return {}
    premises = {}
    if route.ri >= 72_772_322:
        premises["under_lower36"] = ("Annulus.Lower36Negative", "of_lower36")
    if route.ri >= 66_869_528:
        premises["under_reported36"] = ("Reported36Upper", "of_reported36")
    return premises


def separation(route):
    lines = [
        "import Crossing",
        "import TileOp.WalkSeparation",
        "",
        "namespace TileOp.PaperRoute",
        "open Walk",
        "",
    ]
    for name, (assumption, lemma) in corollaries(route).items():
        lines += [
            f"theorem {name} (h : {assumption}) : Detached 36 {route.points[0]} landings :=",
            f"  route.{lemma} (by decide) h",
            f"#check {name}",
            f"#print axioms {name}",
            "",
        ]
    return "\n".join(lines) + "end TileOp.PaperRoute\n"


def island(route):
    """Attach the independent contour argument to walks from this seed."""
    if (route.k, route.ri, route.points[0]) != (36, 66_869_528, (40_589, 66_869_520)):
        return None
    text = """import Crossing
import TileOp.Island

namespace TileOp.PaperRoute
open Radial Walk

theorem under_cut {columns : Island.Outline.Columns}
    (verified : Island.Outline.Checked columns) : Detached 36 (40589, 66869520) landings :=
  (Island.Outline.cut verified).walk route

theorem all_orientations_under_cut {columns : Island.Outline.Columns}
    (verified : Island.Outline.Checked columns) :
    ∀ z ∈ (40589, 66869520) :: landings, ∀ u, fold u = z →
      ¬ OriginReach GPrime 36 u ∧ ¬ SeedReach GPrime 36 u :=
  (Island.Outline.cut verified).walk_orbit route

#check under_cut
#print axioms under_cut
#check all_orientations_under_cut
#print axioms all_orientations_under_cut
end TileOp.PaperRoute
"""
    return text, ("under_cut", "all_orientations_under_cut")


def check_axioms(log, names=("route", "span")):
    for name in names:
        prefix = re.escape(f"'TileOp.PaperRoute.{name}' ")
        pattern = r"(?:does not depend on any axioms|depends on axioms: \[([^\]\n]+)\])"
        hits = re.findall("^" + prefix + pattern + "$", log, re.MULTILINE)
        require(len(hits) == 1, f"axiom audit failed for {name}")
        if hits[0]:
            require(set(hits[0].split(", ")) <= AXIOMS, f"axiom audit failed for {name}")


def run_lean(folder, module):
    src = folder / (module + ".lean")
    args = ["lake", "env", "lean", *LEAN_FLAGS, f"--root={folder}"]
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


def positions(route, extra=()):
    """Use small definitions for subtrees so Lean can elaborate them separately."""
    points = route.points + list(extra)
    rows = sorted((a * a + b * b, f"(.leaf {i})") for i, (a, b) in enumerate(points))
    sections = []
    out = ["import TileOp.WalkDistinct", "", "namespace TileOp.PaperRoute", "open Walk", ""]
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
        f"theorem different : ({p} :: landings).Nodup :=",
        f"  Indexed.nodup (t := routeIndex) (i := 0) (j := {n})",
        f"    (indexed_cons.mpr ⟨rfl, {proof}⟩)",
        "",
        "theorem covering {ys : List Point}",
        f"    (h : ∀ z, Reach (Edge GPrime {route.k}) {p} z → z ∈ ys) : {n} ≤ ys.length :=",
        "  route.lower different h",
        "",
        "theorem cap {B : Nat}",
        f"    (h : Background.ComponentBound GPrime {route.k} B) : {n} ≤ B :=",
        "  route.uniform different h",
        "",
        "#check different",
        "#check covering",
        "#check cap",
        "#print axioms different",
        "#print axioms covering",
        "#print axioms cap",
        "",
        "end TileOp.PaperRoute",
        "",
    ]
    return "\n".join(out)


def step_counts(route, jumps=JUMPS_PER_PIECE):
    """Propose intermediate counters at piece boundaries for a K40 walk."""
    out = [
        "import Crossing",
        "import StepCounts",
        "",
        "namespace TileOp.PaperRoute",
        "set_option maxRecDepth 4096",
        "set_option maxHeartbeats 2000000",
        "",
    ]
    names = []
    full = inward = 0
    p = route.points[0]
    start = state = f"⟨{p}, 0, 0⟩"
    for i, j in enumerate(range(1, len(route.points), jumps)):
        for q in route.points[j : j + jumps]:
            x, y = p
            a, b = q
            full += (a - x) ** 2 + (b - y) ** 2 == 40
            inward += a * a + b * b < x * x + y * y
            p = q
        last = f"⟨{p}, {full}, {inward}⟩"
        name = f"totals{i}"
        out.append(f"theorem {name} : Counts {state} xs{i} {last} := rfl")
        names.append(name)
        state = last
    proof = balanced(names, lambda x, y: f"(Counts.append {x} {y})")
    out += [
        "",
        f"theorem steps : Counts {start} landings {state} :=",
        f"  {proof}",
        "#check steps",
        "#print axioms steps",
        "#print axioms Counts.append",
        "",
        "end TileOp.PaperRoute",
        "",
    ]
    return "\n".join(out)


def can_extend(route):
    geometry = (route.k, route.ri, route.ro)
    return geometry == (36, 80_000_000, 80_015_782) and route.points[-1:] == [
        (6_707_371, 79_734_156)
    ]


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


def read_back(work, route, pieces=None):
    """Read the emitted coordinate literals back in the order used by the proof."""
    crossing = (work / "Crossing.lean").read_text(encoding="utf-8")
    xs = crossing.split("noncomputable def landings : List Point := ")[1].splitlines()[0]
    require(not re.sub(r"xs\d+|[ +()]", "", xs), "unexpected landing expression")
    points = [route.points[0]]
    for i, index in enumerate(re.findall(r"xs(\d+)", xs)):
        require(index == str(i), "pieces out of order")
        part = read_piece(work, route, i, points[-1]) if pieces is None else pieces[i]
        points.extend(part)
    require(points == route.points, "coordinates differ from the JSON")
    goal = f"{route.geometry} {points[0]} {len(points) - 1} landings {points[-1]}"
    require(f"theorem route : Checked {goal} :=" in crossing, "wrong walk statement")
    vector = "".join(f"{x},{y}\n" for x, y in points).encode("ascii")
    return sha256(vector).hexdigest()


def extension(route, count_sites):
    """Append one explicitly certified step while preserving the original theorem."""
    first, n = route.points[0], len(route.points)
    names = ["same_vector", "longer", "wider", "through"]
    module = "Count" if count_sites else "Crossing"
    text = f"""import {module}
import TileOp.WalkExtension

namespace TileOp.PaperRoute
open Walk Radial

theorem same_vector {{w : Nat}} (lo : 15782 ≤ w) :
    Checked 36 80000000 (80000000 + (w : Int)) {first} {n}
      (landings ++ [(6707370, 79734161)]) (6707370, 79734161) :=
  Extension.same_list route lo

theorem longer : Checked 36 80000000 80015787 {first} {n}
    (landings ++ [(6707370, 79734161)]) (6707370, 79734161) :=
  same_vector (w := 15787) (by decide)

theorem wider : Crosses GPrime 36 80000000 80015787 :=
  Extension.positive (w := 15787) route (by decide) (by decide) (by decide)

theorem through {{v : Nat}} (gap : 12 < v) (le : v ≤ 15787) : Calibration v :=
  narrower (W := 15787) wider gap le

"""
    if count_sites:
        names += ["still_simple", "larger_cap"]
        text += f"""theorem still_simple : ({first} :: (landings ++ [(6707370, 79734161)])).Nodup :=
  Extension.simple route different (by decide)

theorem larger_cap {{B : Nat}} (h : Background.ComponentBound GPrime 36 B) : {n + 1} ≤ B :=
  longer.uniform still_simple h

"""
    for name in names:
        text += f"#check {name}\n#print axioms {name}\n"
    return text + "end TileOp.PaperRoute\n", names


def threshold(route):
    """Compose a verified positive with an explicit *hypothesis* at W+1."""
    if can_extend(route):
        width, module, proof = 15_787, "Longer", "wider"
    else:
        width, module, proof = route.ro - route.ri, "Crossing", "span"
    require(
        (route.k, route.ri) == (36, 80_000_000) and 15_787 <= width <= 15_789,
        "--cut expects a calibration path reaching a width of 15,787 through 15,789",
    )
    return f"""import {module}
import TileOp.WalkThreshold

namespace TileOp.PaperRoute
open Walk

theorem cut {{v : Nat}} (gap : 12 < v)
    (negative : CompleteNegative {width + 1} (by decide)) :
    Calibration v ↔ v ≤ {width} :=
  integer_cut (W := {width}) (by decide) (by decide) {proof} negative gap

#check cut
#print axioms cut
end TileOp.PaperRoute
"""


def forty_endpoint(route, *, include_bound=False):
    """The final point gives an exact radius even when the jump is irrational."""
    require((route.k, route.ri) == (40, 855_000_001), "wrong K40 shell")
    x, y = route.points[-1]
    m = x * x + y * y
    width = route.ro - route.ri
    # Two integer square roots place their scaled sum within two units.
    # Lean proves the strict rational enclosure around the proposed digits.
    scale = 10**12
    digits = isqrt(m * scale**2) + isqrt(40 * scale**2)
    d = (digits + 1) ** 2 - (m + 40) * scale**2
    if d <= 0 or d**2 <= 160 * m * scale**4:
        digits += 1
    names = [
        "reached",
        "at_limit",
        "through_limit",
        "through_integer",
        "decimal",
    ]
    if include_bound:
        names.extend(("exact_real", "exact_integer"))
    names.extend(("beyond_reported40", "under_reported40"))
    text = f"""import Crossing
import TileOp.Sharp40
import TileOp.WalkSeparation

namespace TileOp.PaperRoute
open Radial Overgraph

theorem reached : Radius.Forty.Reached {m} := by
  have path := Radius.Forty.reached_of_walk route (by decide)
  rw [show normSq ({x}, {y}) = {m} by decide] at path
  exact path

theorem at_limit : Radius.Across 40 855000001 (Radius.Forty.endpoint {m}) :=
  Radius.Forty.spans reached (by decide)

theorem through_limit {{T : Radius.Bound}} (valid : Radius.Gap 40 855000001 T)
    (le : Radius.Le T (Radius.Forty.endpoint {m})) : Radius.Across 40 855000001 T :=
  Radius.from_norm (by decide) valid reached le

theorem through_integer {{w : Nat}} (gap : 12 < w) (le : w ≤ {width}) :
    Crosses GPrime 40 855000001 (855000001 + (w : Int)) := by
  refine crossing_narrow (by decide) (by decide) (by omega) ?_ (by omega) span
  exact Int.lt_of_lt_of_le (by decide : (40 : Int) < 13 ^ 2)
    (sq_mono (by decide) (by omega))

theorem decimal :
    let b : Int := 10^12
    let a : Int := {digits}
    let limit := Radius.Forty.endpoint {m}
    ¬ Radius.Le limit (Radius.ratio a b) ∧ ¬ Radius.Le (Radius.ratio (a+1) b) limit := by
  dsimp only [Radius.Forty.endpoint]
  constructor
  · intro le
    have test := le {digits} (10^12) (by decide) (by unfold Radius.ratio; decide)
    rw [Radius.sum_iff (by decide) (by decide) (by decide)] at test
    exact absurd test (by decide)
  · rw [Radius.ratio_sum (by decide) (by decide) (by decide) (by decide)]
    decide

"""
    if include_bound:
        text += f"""theorem exact_real (upper : Radius.Forty.Wide {m}) {{T : Radius.Bound}}
    (valid : Radius.Gap 40 855000001 T) :
    Radius.Across 40 855000001 T ↔ Radius.Le T (Radius.Forty.endpoint {m}) :=
  Radius.Forty.sharp reached upper (by decide) valid

theorem exact_integer (upper : Radius.Forty.Wide {m}) {{w : Nat}} (gap : 12 < w) :
    Crosses GPrime 40 855000001 (855000001 + (w : Int)) ↔ w ≤ {width} :=
  Radius.Forty.sharp_width (k := {width}) reached upper
    (by decide) (by decide) (by decide) (by decide) gap

"""
    text += f"""theorem beyond_reported40 :
    ∀ z ∈ {route.points[0]} :: landings, normSq (825296609, 125815370) < normSq z := by
  intro z hz
  exact Int.lt_of_lt_of_le
    (by decide : normSq (825296609, 125815370) < 855000001 ^ 2) (route.member hz).2.1

theorem under_reported40
    (upper : ∀ z, SeedReach GPrime 40 z → normSq z ≤ normSq (825296609, 125815370)) :
    Walk.Detached 40 {route.points[0]} landings :=
  route.detached (by decide) fun z h =>
    Int.lt_of_le_of_lt (upper z h) (by decide)

"""
    for name in names:
        text += f"#check {name}\n#print axioms {name}\n"
    return text + "end TileOp.PaperRoute\n", names


def endpoint(route, direct):
    """A prime walk attains this real radius. Maximality needs the upper bound."""
    if direct in FORTY:
        return forty_endpoint(route, include_bound=direct == "direct-far40")
    namespace = "Radius." + DIRECT[direct][2]
    r = route.ri
    width = route.ro - r
    names = ["reached", "at_limit", "through_limit", "exact_real", "exact_integer"]
    text = f"""import Crossing
import TileOp.Sharp

namespace TileOp.PaperRoute
open Radial Overgraph

theorem reached : {namespace}.Reached :=
  {namespace}.reached_of_walk route (by decide)

theorem at_limit : Radius.Spans {r} {namespace}.endpoint :=
  {namespace}.spans reached

theorem through_limit {{T : Radius.Bound}} (valid : Radius.Valid {r} T)
    (le : Radius.Le T {namespace}.endpoint) : Radius.Spans {r} T := by
  apply Radius.from_tip (by decide) valid reached
  rw [show normSq {namespace}.tip = {namespace}.tipNorm by decide]
  exact le

theorem exact_real (upper : {namespace}.Wide) {{T : Radius.Bound}} (valid : Radius.Valid {r} T) :
    Radius.Spans {r} T ↔ Radius.Le T {namespace}.endpoint :=
  {namespace}.sharp reached upper valid

theorem exact_integer (upper : {namespace}.Wide) {{w : Nat}} (gap : 12 < w) :
    Crosses GPrime 36 {r} ({r} + (w : Int)) ↔ w ≤ {width} :=
  {namespace}.sharp_integer reached upper gap

"""
    for name in names:
        text += f"#check {name}\n#print axioms {name}\n"
    return text + "end TileOp.PaperRoute\n", names


def verify(route, save, cut=False, count_sites=False, direct=None, reflect=False, *, guest=False):
    if count_sites:
        require(
            len({a * a + b * b for a, b in route.points}) == len(route.points),
            "repeated squared norm, omit --count to check a walk with revisits",
        )
    extra = []
    if reflect:
        from verify_axis import (
            DIGEST,
            SHORT,
            axis_source,
            joined,
            read_branch,
            read_tail,
            reflection_source,
            tail_source,
        )

        require(count_sites, "reflection needs a count")
        index, axis = read_branch()
        tail = read_tail(route)
        extra = joined(route, index, axis, tail)
        print("Short crossing JSON SHA-256", SHORT, flush=True)
        print("Axis JSON SHA-256", DIGEST, flush=True)
    if direct == "direct-k40":
        from verify_finishes import DIGEST, endings, exits, final_counts, in_slice

        # Check both input files before the long primality calculation.
        tails = endings(route)
        print("Final branches JSON SHA-256", DIGEST, flush=True)
    conditional = threshold(route) if cut else None
    subprocess.run(["lake", "build", "TileOp.Walk"], cwd=FORMAL, check=True)
    subprocess.run(["lake", "env", "lean", "--version"], cwd=FORMAL, check=True)
    if save:
        save.mkdir(parents=True)
    print(f"Preparing prime certificates for {len(route.points):,} sites", flush=True)
    certs = lucas(route.values)
    print(f"{len(route.points):,} sites, {len(certs):,} distinct Lucas proofs", flush=True)
    manifest = []
    with TemporaryDirectory(prefix="moat-proof-") as tmp:
        work = Path(tmp).resolve()
        pieces = []

        def write_and_run(module, text):
            filename = module + ".lean"
            raw = text.encode("utf-8")
            (work / filename).write_bytes(raw)
            if save:
                (save / filename).write_bytes(raw)
            manifest.append(f"{sha256(raw).hexdigest()}  {filename}\n")
            print(f"Checking {module}", flush=True)
            log = run_lean(work, module)
            # Lean imports the checked .olean. Keep just the coordinates
            # from each temporary source and the optional copy in --save.
            if module.startswith("Piece"):
                first = pieces[-1][-1] if pieces else route.points[0]
                pieces.append(read_piece(work, route, len(pieces), first))
            if module != "Crossing":
                (work / filename).unlink()
            return log

        for module, text in sources(route, certs):
            write_and_run(module, text)
        print("Coordinate SHA-256", read_back(work, route, pieces), flush=True)
        if corollaries(route):
            subprocess.run(["lake", "build", "TileOp.WalkSeparation"], cwd=FORMAL, check=True)
            log = write_and_run("Separation", separation(route))
            check_axioms(log, corollaries(route))
        if reflect:
            check_axioms(write_and_run("ToAxis", axis_source(axis)), ("branch",))
            check_axioms(write_and_run("ToFork", tail_source(tail)), ("short_tail",))
        if count_sites:
            subprocess.run(["lake", "build", "TileOp.WalkDistinct"], cwd=FORMAL, check=True)
            write_and_run("Positions", positions(route, extra))
            log = write_and_run("Count", count(route))
            check_axioms(log, ("different", "covering", "cap"))
        component = island(route)
        if component:
            subprocess.run(["lake", "build", "TileOp.Island"], cwd=FORMAL, check=True)
            text, names = component
            print("Isolation assumes the mathematical checks on the contour.", flush=True)
            log = write_and_run("Isolation", text)
            check_axioms(log, names)
        if reflect:
            subprocess.run(["lake", "build", "TileOp.WalkFork"], cwd=FORMAL, check=True)
            text, names = reflection_source(route, index)
            check_axioms(write_and_run("Reflection", text), names)
        if can_extend(route):
            subprocess.run(["lake", "build", "TileOp.WalkExtension"], cwd=FORMAL, check=True)
            text, names = extension(route, count_sites)
            log = write_and_run("Longer", text)
            check_axioms(log, names)
        if guest:
            from verify_guest import last_two

            subprocess.run(
                ["lake", "build", "TileOp.WalkExtension", "TileOp.WalkSeparation"],
                cwd=FORMAL,
                check=True,
            )
            text = Path(__file__).with_name("Guest.lean").read_text(encoding="utf-8")
            names = (
                "guest_gap",
                "guest_last",
                "guest_same",
                "guest_five",
                "guest_through",
                "guest_under_reported",
            )
            print("Only the separation conclusion assumes the reported upper bound.", flush=True)
            check_axioms(write_and_run("Guest", text), names)
            check_axioms(write_and_run("LastTwo", last_two(route)), ("guest_last_two",))
        if direct:
            if direct in FORTY:
                subprocess.run(["lake", "build", "TileOp.WalkSeparation"], cwd=FORMAL, check=True)
            endpoint_module = "TileOp.Sharp40" if direct in FORTY else "TileOp.Sharp"
            subprocess.run(["lake", "build", endpoint_module], cwd=FORMAL, check=True)
            if direct == "direct-k40":
                print("The walk to T proves a lower bound for the full shell.", flush=True)
            else:
                print(
                    "Attainment follows from the walk. Maximality assumes the overgraph bound.",
                    flush=True,
                )
            text, names = endpoint(route, direct)
            log = write_and_run("Endpoint", text)
            check_axioms(log, names)
        if direct in FORTY and count_sites:
            generic = Path(__file__).with_name("StepCounts.lean").read_text(encoding="utf-8")
            write_and_run("StepCounts", generic)
            log = write_and_run("Steps", step_counts(route))
            check_axioms(log, ("steps", "Counts.append"))
        if direct == "direct-k40":
            subprocess.run(
                ["lake", "build", "TileOp.WalkDistinct", "TileOp.LastThree"], cwd=FORMAL, check=True
            )
            generic = Path(__file__).with_name("FinalPiece.lean").read_text(encoding="utf-8")
            write_and_run("FinalPiece", generic)
            text, names = exits(route, tails)
            check_axioms(write_and_run("Exit", text), names)
            if count_sites:
                text, names = final_counts(route, tails)
                check_axioms(write_and_run("FinalCount", text), names)
                print(
                    "Bounds for T restrict the walk or its finish to slice 063.",
                    flush=True,
                )
                subprocess.run(["lake", "build", "TileOp.SliceReturn"], cwd=FORMAL, check=True)
                text, names = in_slice(route)
                check_axioms(write_and_run("InSlice", text), names)
                generic = Path(__file__).with_name("Moving.lean").read_text(encoding="utf-8")
                names = (
                    "shifted",
                    "shifted_T",
                    "shifted_U",
                    "shifted_maximum",
                    "shifted_far",
                    "shifted_finishes",
                    "shifted_bypass",
                    "returned_real",
                    "returned_integer",
                    "returned_shifted",
                    "returned_bypass",
                )
                check_axioms(write_and_run("Moving", generic), names)
        if direct == "direct-far40" and count_sites:
            from verify_peak import peak

            subprocess.run(
                ["lake", "build", "TileOp.PeakCollar", "TileOp.PeakPair"], cwd=FORMAL, check=True
            )
            generic = Path(__file__).with_name("FinalPiece.lean").read_text(encoding="utf-8")
            write_and_run("FinalPiece", generic)
            text, names = peak(route)
            print("Exhaustive lists of finishes assume the masked overgraph bound.", flush=True)
            check_axioms(write_and_run("Peak", text), names)
        if conditional:
            subprocess.run(["lake", "build", "TileOp.WalkThreshold"], cwd=FORMAL, check=True)
            print("The next negative is a hypothesis. This command does not prove it.", flush=True)
            log = write_and_run("Cut", conditional)
            check_axioms(log, ("cut",))
    hashes = "".join(manifest).encode("ascii")
    if save:
        (save / "SHA256SUMS").write_bytes(hashes)
    print("SHA-256 of generated Lean source manifest", sha256(hashes).hexdigest())


def witness(which):
    """Select the input file and the SHA-256 of its uncompressed JSON."""
    if which in HISTORICAL:
        filename, digest = HISTORICAL[which]
        return EVIDENCE / "witnesses" / filename, digest
    if which in DIRECT or which == "guest36":
        filename, digest = GUEST36 if which == "guest36" else DIRECT[which][:2]
        return FORMAL.parent / "verification" / "direct-walk" / filename, digest
    require(re.fullmatch(r"[0-9a-f]{64}", which), "expected a known name or path SHA-256")
    return EVIDENCE / "release" / "measurements" / (which + ".path.gz"), which


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "which",
        nargs="?",
        default="calibration",
        help="a historical walk, a direct walk, guest36, or a release path's SHA-256",
    )
    parser.add_argument("--save", type=Path, help="keep generated Lean source in a new directory")
    parser.add_argument(
        "--count",
        action="store_true",
        help="also prove distinctness and a lower bound on the component size",
    )
    parser.add_argument(
        "--cut",
        action="store_true",
        help="for calibration, add a theorem conditional on a faithful negative one unit wider",
    )
    args = parser.parse_args()
    file, digest = witness(args.which)
    route = read_route(file, digest)
    print("JSON SHA-256", digest, flush=True)
    print("K, inner radius, outer radius", route.geometry, flush=True)
    direct = args.which if args.which in DIRECT else None
    verify(
        route,
        args.save,
        args.cut,
        args.count,
        direct,
        args.count and digest == WIDE_EDGE,
        guest=args.which == "guest36",
    )


if __name__ == "__main__":
    main()
