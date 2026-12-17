# /// script
# requires-python = ">=3.9"
# dependencies = []
# ///
"""Check both short branches, separately or with the 62,636-point walk."""

import argparse
from ast import literal_eval
from hashlib import sha256
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from verify import (
    EVIDENCE,
    FORMAL,
    JUMPS_PER_PIECE,
    balanced,
    check_axioms,
    integer,
    literal,
    lucas,
    preamble,
    read_route,
    require,
    run_lean,
    unique_keys,
)

INPUT = FORMAL.parent / "verification" / "island" / "axis-branch.json"
DIGEST = "d011e363a8d8472c53b83b92845209cb0190c470840094fa9ca9720a09c7eba5"
JUNCTION = (310, 66_903_267)
AXIS = (0, 66_903_163)
SHORT = "a3952f22de7cd0d5a42427bb5037976f2b9f9cdc85529c8c1754ffbca2842146"
FORK = (892, 66_902_183)
FORK_INDEX = 42_877


def read_branch(file=INPUT):
    raw = file.read_bytes()
    require(sha256(raw).hexdigest() == DIGEST, "wrong axis branch SHA-256")
    obj = json.loads(raw, object_pairs_hook=unique_keys)
    index = integer(obj["route_index"])
    points = [(integer(a), integer(b)) for a, b in obj["branch"]]
    require(index == 43_532 and len(points) == 92, "wrong junction or length")
    require((points[0], points[-1]) == (JUNCTION, AXIS), "wrong endpoints")
    return index, points


def read_tail(route=None):
    """Keep only the 30 extra jumps from the shorter saved crossing."""
    file = EVIDENCE / "release" / "measurements" / (SHORT + ".path.gz")
    short = read_route(file, SHORT)
    if route is not None:
        n = FORK_INDEX + 1
        require(short.points[:n] == route.points[:n], "different path to the fork")
    tail = short.points[FORK_INDEX:]
    require(len(tail) == 31 and tail[0] == FORK, "wrong fork")
    return tail


def branch_source(points, namespace, landings, name, outer):
    """Each short branch has its own proof, independent of the long-walk imports."""
    values = [x * x + y * y if x else y for x, y in points]
    certs = lucas(values)
    lines = preamble("TileOp.Walk", certs, certs)
    # Scope these declarations separately. Some primes occur on both paths.
    lines.insert(lines.index("set_option maxRecDepth 4096") + 1, "namespace " + namespace)
    ps = [f"⟨{n}, {namespace}.p{n}⟩" for n in values]
    lines += [
        "end " + namespace,
        "",
        f"noncomputable def {landings} : List Point :=",
        f"    {literal(list(map(str, points[1:])), 3)}",
        "",
        f"theorem {name} : Checked 36 66869528 {outer} {points[0]} "
        f"{len(points) - 1} {landings} {points[-1]} :=",
        f"  of_check _ _ _ _ _ {landings}",
        f"    {literal(ps)} rfl",
        "",
        "#check " + name,
        "#print axioms " + name,
        "end TileOp.PaperRoute",
        "",
    ]
    text = "\n".join(lines)
    body = text.split(f"noncomputable def {landings} : List Point :=")[1].split("theorem " + name)[
        0
    ]
    require([points[0]] + literal_eval(body.strip()) == points, "branch coordinates changed")
    return text


def axis_source(points):
    return branch_source(points, "Side", "ys", "branch", 66_935_064)


def tail_source(points):
    return branch_source(points, "Short", "zs", "short_tail", 66_902_296)


def joined(route, index, points, tail):
    require(route.points[index] == points[0], "mismatched branch")
    require(route.points[FORK_INDEX] == tail[0], "mismatched fork")
    extra = points[1:] + tail[1:]
    norms = {a * a + b * b for a, b in route.points + extra}
    require(len(norms) == len(route.points) + len(extra), "branch repeats a squared norm")
    return extra


def inclusion(target, start, end):
    """Follow the same binary tree of list concatenations as Crossing.lean."""
    if end == start + 1:
        require(start == target, "junction outside landing list")
        return "found"
    middle = (start + end) // 2
    if target < middle:
        term = f"Or.inl {inclusion(target, start, middle)}"
    else:
        term = f"Or.inr {inclusion(target, middle, end)}"
    return f"(List.mem_append.mpr ({term}))"


def reflection_source(route, index, fork_index=FORK_INDEX, jumps=JUMPS_PER_PIECE):
    """Re-use Count.lean, then append the 91 and 30 new positions."""
    n = len(route.points)
    ids = range((n - 2) // jumps + 1)
    piece = (index - 1) // jumps
    split = (fork_index - 1) // jumps
    one = route.points[0]
    names = [
        "junction_mem",
        "fork_mem",
        "unique",
        "axis_only",
        "reflected",
        "reflected_cap",
        "finite_island",
    ]
    indices = balanced([f"indices{i}" for i in ids], lambda a, b: f"(Indexed.append {a} {b})")
    passed = balanced([f"safe{i}" for i in ids], lambda a, b: f"(both {a} {b})")
    tests = "\n".join(f"private theorem safe{i} : xs{i}.all safe = true := rfl" for i in ids)
    text = f"""import Count
import ToAxis
import ToFork
import TileOp.WalkFork

namespace TileOp.PaperRoute
open Radial Walk
set_option maxRecDepth 4096
set_option maxHeartbeats 2000000

theorem junction_mem : {JUNCTION} ∈ {one} :: landings := by
  have found : {JUNCTION} ∈ xs{piece} := by decide
  exact List.mem_cons_of_mem _ {inclusion(piece, 0, len(ids))}

theorem fork_mem : {FORK} ∈ {one} :: landings := by
  have found : {FORK} ∈ xs{split} := by decide
  exact List.mem_cons_of_mem _ {inclusion(split, 0, len(ids))}

theorem unique : ((({one} :: landings) ++ ys) ++ zs).Nodup := by
  have main : Indexed routeIndex 0 {n} ({one} :: landings) :=
    indexed_cons.mpr ⟨rfl, {indices}⟩
  have side : Indexed routeIndex {n} {n + 91} ys := rfl
  have tail : Indexed routeIndex {n + 91} {n + 121} zs := rfl
  exact ((main.append side).append tail).nodup

private def safe (z : Point) : Bool := decide (z.1 ≠ 0 ∨ z = {AXIS})

private theorem both {{xs zs : List Point}} (a : xs.all safe = true)
    (b : zs.all safe = true) : (xs ++ zs).all safe = true := by
  rw [List.all_append, a, b]
  rfl

{tests}

theorem axis_only : ∀ z ∈ ((({one} :: landings) ++ ys) ++ zs), z.1 = 0 → z = {AXIS} := by
  have main : ({one} :: landings).all safe = true := by
    rw [List.all_cons, Bool.and_eq_true]
    exact ⟨rfl, {passed}⟩
  have side : ys.all safe = true := rfl
  have tail : zs.all safe = true := rfl
  intro z hz zero
  have h : z.1 ≠ 0 ∨ z = {AXIS} :=
    of_decide_eq_true (List.all_eq_true.mp (both (both main side) tail) z hz)
  exact h.resolve_left (fun ne => ne zero)

theorem reflected : ∃ sites : List Point, sites.length = 125513 ∧ sites.Nodup ∧
    ∀ z ∈ sites, GPrime z ∧ Reach (Edge GPrime 36) Island.seed z :=
  with_two_branches route branch short_tail junction_mem fork_mem (by decide) unique axis_only

theorem reflected_cap {{B : Nat}} (bound : Background.ComponentBound GPrime 36 B) : 125513 ≤ B := by
  obtain ⟨sites, length_eq, distinct, in_component⟩ := reflected
  obtain ⟨pool, small, covers⟩ := bound Island.seed route.first.1.1
  have sub : sites ⊆ pool := fun z hz => covers z (in_component z hz).2
  rw [← length_eq]
  exact Nat.le_trans (size_le_of_cover distinct sub) small

theorem finite_island {{columns : Island.Outline.Columns}}
    (verified : Island.Outline.Checked columns) :
    ∃ points : List Point, (∀ z, z ∈ points ↔ Reach (Edge GPrime 36) Island.seed z) ∧
      (∀ z ∈ points, ¬ OriginReach GPrime 36 z ∧ ¬ SeedReach GPrime 36 z) ∧
      ∃ sites : List Point, sites.length = 125513 ∧ sites.Nodup ∧ sites ⊆ points := by
  obtain ⟨points, exact_members⟩ := Island.Outline.finite_component verified
  obtain ⟨sites, length_eq, distinct, in_component⟩ := reflected
  refine ⟨points, exact_members, ?_, sites, length_eq, distinct, ?_⟩
  · intro z hz
    exact (Island.Outline.cut verified).separated ((exact_members z).mp hz)
  · intro z hz
    exact (exact_members z).mpr (in_component z hz).2

"""
    for name in names:
        text += f"#check {name}\n#print axioms {name}\n"
    return text + "end TileOp.PaperRoute\n", names


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--save", type=Path, help="keep the generated source in a new directory")
    args = parser.parse_args()
    _, points = read_branch()
    tail = read_tail()
    subprocess.run(["lake", "build", "TileOp.Walk"], cwd=FORMAL, check=True)
    if args.save:
        args.save.mkdir(parents=True)
    print("Axis JSON SHA-256", DIGEST)
    print("Short crossing JSON SHA-256", SHORT)
    with TemporaryDirectory(prefix="moat-axis-") as folder:
        work = Path(folder).resolve()
        for module, name, source in (
            ("ToAxis", "branch", axis_source(points)),
            ("ToFork", "short_tail", tail_source(tail)),
        ):
            raw = source.encode("utf-8")
            filename = module + ".lean"
            (work / filename).write_bytes(raw)
            check_axioms(run_lean(work, module), (name,))
            if args.save:
                (args.save / filename).write_bytes(raw)
            print(filename, "SHA-256", sha256(raw).hexdigest())


if __name__ == "__main__":
    main()
