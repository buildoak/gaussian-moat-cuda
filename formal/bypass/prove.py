# /// script
# requires-python = ">=3.9"
# dependencies = []
# ///
"""Propose pairs of search fronts. Lean checks completeness and path counts."""

import argparse
from dataclasses import dataclass
from functools import lru_cache
import os
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent / "paths"))
from verify import balanced, divisors, factors, lucas, preamble, prime_hint, proven, require

S = (10618164, 18503179)
X = (10618165, 18503182)
A = (10618161, 18503186)
B = (10618162, 18503185)
M = (10618331, 18503220)
T = (10618168, 18503175)
U = (10618072, 18503035)
V = (10618178, 18503403)
J = (10618094, 18503271)
DELTAS = [(x, y) for x in range(-6, 7) for y in range(-6, 7) if 0 < x*x + y*y <= 36]


def norm(p):
    x, y = p
    return x*x + y*y


@lru_cache(None)
def trial():
    # divisors(t) enumerates primes up to sqrt(t/2) for odd predecessors.
    # In at most 72 jumps, neither coordinate can change by more than 432.
    starts = (S, A, B, U, V)
    corner = tuple(max(p[i] for p in starts) + 6 * 72 for i in (0, 1))
    return divisors(2 * norm(corner))


@lru_cache(None)
def witness(p):
    """Zero means keep it in the front. Other answers propose a divisor."""
    n = norm(p)
    if prime_hint(n):
        return 0
    d = next(factors(n + 1, trial()))
    require(1 < d < n and n % d == 0 and d < 2**25, "missing divisor")
    return d


def box(p):
    a, b = p
    return ((a + x, b + y) for x, y in DELTAS)


def neighbours(p, extra):
    return (q for q in box(p) if (extra and q == X) or not witness(q))


def packed(p, extra=False):
    v = 0
    for q in reversed(list(box(p))):
        d = 0 if extra and q == X else witness(q)
        v = (v << 4) + d if d < 15 else (v << 29) + 16*d + 15
    return v


@dataclass
class Plan:
    front: list
    road: list

    @property
    def depth(self):
        return len(self.front) - 1

    @property
    def points(self):
        return set().union(*self.front)

    @property
    def needed(self):
        return set().union(*self.road)


def layers(roots, depth, mid, extra):
    front = [set(roots)]
    seen = set(roots)
    for _ in range(depth):
        fresh = {q for p in front[-1] for q in neighbours(p, extra) if q not in seen}
        seen.update(fresh)
        front.append(fresh)
    require(mid in front[-1], "the proposed junction was not reached at the requested depth")
    # Count backwards. Only points with a continuation need Lucas proofs.
    road = [None] * (depth + 1)
    road[-1] = {mid: 1}
    for i in reversed(range(depth)):
        weights = {}
        for p in front[i]:
            n = sum(road[i + 1].get(q, 0) for q in box(p))
            if n:
                weights[p] = n
        road[i] = weights
    return Plan(front, road)


@dataclass
class Example:
    name: str
    left: Plan
    right: Plan
    mid: tuple
    extra: bool


def search(name, roots, exits, d, e, mid, extra=False):
    left = layers(roots, d, mid, extra)
    right = layers(exits, e, mid, extra)
    require(left.points & right.points == {mid}, "unexpected overlap")
    print(f"{name} has {len(left.points)} and {len(right.points)} front sites", flush=True)
    print(f"Continuations to {mid} from {left.road[0]}, {right.road[0]}", flush=True)
    return Example(name, left, right, mid, extra)


def header(module):
    return [
        f"import {module}", "",
        "namespace TileOp.Bypass",
        "open Radial Lucas",
        "set_option Elab.async false",
        "set_option maxRecDepth 8192",
        "set_option maxHeartbeats 2000000",
        "",
    ]


def lean(lines):
    return "\n".join(lines + ["", "end TileOp.Bypass", ""])


def prime_module(points):
    certs = lucas(sorted({norm(p) for p in points}))
    print(f"{len(points)} distinct sites, {len(certs)} Lucas proofs with dependencies", flush=True)
    body = preamble("Check", certs, certs)
    return lean([line.replace("TileOp.PaperRoute", "TileOp.Bypass") for line in body])


def literal(items):
    return "[" + ", ".join(map(str, items)) + "]"


def cs(points):
    return literal(proven(norm(p)) for p in sorted(points) if p != X)


def tables(example):
    left, right = example.left, example.right
    tag = example.name
    pts = right.points
    x0 = min(p[0] for p in left.points | pts)
    y0 = min(p[1] for p in left.points | pts)
    cols = [0] * (max(p[0] for p in pts) - x0 + 1)
    for x, y in pts:
        cols[x - x0] |= 1 << (y - y0)
    lines = header("Numbers") + [
        f"def {tag}Columns : List Nat := [" + ",\n  ".join(map(str, cols)) + "]",
        f"def {tag}Colour (p : Point) : Bool :=",
        f"  ({tag}Columns.getD (p.1 - {x0}).toNat 0).testBit (p.2 - {y0}).toNat",
        "",
    ]
    for name, plan in ((tag + "Left", left), (tag + "Right", right)):
        lines += [f"def {name}Front : Nat → List Point"]
        lines += [f"  | {i} => {literal(sorted(row))}" for i, row in enumerate(plan.front)]
        lines += ["  | _ => []", "", f"def {name}Ways : Nat → List (Point × Nat)"]
        lines += [f"  | {i} => {literal(sorted(row.items()))}" for i, row in enumerate(plan.road)]
        lines += [
            "  | _ => []",
            "",
            f"def {name} : Plan {str(example.extra).lower()} {example.mid} where",
            f"  front := {name}Front",
            f"  road := fun i => ({name}Ways i).map Prod.fst",
            f"  weight := fun i p => lookupWeight p ({name}Ways i)",
            "",
        ]
    return lean(lines)


def row_checks(example, side, start, end, previous):
    plan = example.left if side == "Left" else example.right
    name = example.name + side
    params = f"{name} {example.name}Colour {str(side == 'Right').lower()}"
    lines = header(previous)
    if start == 0:
        lines += [f"theorem {name}0 : Partial {params} 0 := begin_check {params}"]
    for i in range(start, end):
        row = sorted(plan.front[i])
        groups = []
        # Bound the memory needed by each kernel reduction.
        for j in range(0, len(row), 10):
            group = f"{name}{i}part{j}"
            groups.append(group)
            points = row[j:j + 10]
            values = ",\n    ".join(str(packed(p, example.extra)) for p in points)
            lines += [
                f"private theorem {group} : Covered {name} {i} {literal(points)} :=",
                f"  cover [{values}] (by decide +kernel)",
            ]
        proof = balanced(groups, lambda a, b: f"(combine {a} {b})")
        lines += [
            f"theorem {name}{i + 1} : Partial {params} {i + 1} :=",
            f"  extend {name}{i} {cs(plan.road[i])} {proof} (by decide +kernel)",
        ]
    if end == plan.depth:
        lines += [
            f"theorem {name}Complete : Complete {params} {end} :=",
            f"  finish {name}{end} {cs(plan.road[end])}",
            "    (by decide +kernel) (by decide +kernel) (by decide +kernel)",
        ]
    return lean(lines)


def observed():
    lines = header("Numbers")
    for name, site, ps, expression in (("X", X, [A, B, S], "[A, B, S]"), ("S", S, [T], "[T]")):
        lines += [
            f"theorem around{name} : ∀ p, Neighbour {name} p ↔ p ∈ {expression} :=",
            f"  neighbours {name} {expression} {cs(ps)} {packed(site)}",
            "    (by decide +kernel) (by decide +kernel) (by decide +kernel)",
            "",
        ]
    return lean(lines)


def sources():
    for module in ("Routes", "Layers", "Check"):
        yield module, (HERE / f"{module}.lean").read_text()
    examples = [
        search("shortcut", [S], [A, B], 56, 67, M),
        search("actual", [U], [V], 72, 42, J),
        search("added", [U], [V], 53, 60, X, extra=True),
    ]
    points = {S, A, B, T, U, V}
    for case in examples:
        points.update(case.left.needed | case.right.needed)
    yield "Numbers", prime_module(points - {X})
    yield "Observed", observed()
    for case in examples:
        table = case.name.title() + "Tables"
        yield table, tables(case)
        for side, plan in (("Left", case.left), ("Right", case.right)):
            previous = table
            for i in range(0, plan.depth, 8):
                end = min(i + 8, plan.depth)
                module = case.name.title() + side + (str(end) if end != plan.depth else "Done")
                yield module, row_checks(case, side, i, end, previous)
                previous = module
    yield "Conclusion", (HERE / "Conclusion.lean").read_text()


AUDIT = ("local_scene", "halves", "junction", "bypass", "actual", "added")


def audit(log):
    for name in AUDIT:
        prefix = re.escape(f"'TileOp.Bypass.{name}' ")
        pattern = r"(?:does not depend on any axioms|depends on axioms: \[([^\]\n]+)\])"
        hits = re.findall("^" + prefix + pattern + "$", log, re.MULTILINE)
        require(len(hits) == 1, f"missing or ambiguous axiom report for {name}")
        if hits[0]:
            require(set(hits[0].split(", ")) <= {"propext", "Classical.choice", "Quot.sound"},
                    f"unexpected axiom in {name}")


def run_lean(folder, module):
    src = folder / f"{module}.lean"
    path = os.pathsep.join([str(folder), os.environ.get("LEAN_PATH", "")])
    cmd = [
        "lean", "-j1", "--trust=0", "-s262144", "-DwarningAsError=true", "-DautoImplicit=false",
        f"--root={folder}", "-o", str(src.with_suffix(".olean")), str(src),
    ]
    proc = subprocess.run(cmd, env=dict(os.environ, LEAN_PATH=path, LEAN_NUM_THREADS="1"),
                          text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if proc.stdout:
        print(proc.stdout, end="", flush=True)
    proc.check_returncode()
    if module == "Conclusion":
        audit(proc.stdout)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--emit", type=Path, help="keep the Lean sources in a new directory")
    parser.add_argument("--generate-only", action="store_true", help="skip verification, requires --emit")
    args = parser.parse_args()
    if args.generate_only and not args.emit:
        parser.error("--generate-only needs --emit")
    if args.emit:
        args.emit.mkdir(parents=True)
    with TemporaryDirectory(prefix="bypass-") as tmp:
        folder = Path(tmp)
        for name, text in sources():
            if args.emit:
                (args.emit / f"{name}.lean").write_text(text)
            if not args.generate_only:
                print(f"Checking {name}", flush=True)
                (folder / f"{name}.lean").write_text(text)
                run_lean(folder, name)
    if args.generate_only:
        print("Generated only. No Lean checks ran.")
    else:
        print("Kernel checked. S to A or B takes 123 jumps. U to V takes 114, or 113 if X is allowed.")


if __name__ == "__main__":
    main()
