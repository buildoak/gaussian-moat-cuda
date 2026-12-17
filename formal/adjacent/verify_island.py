# /// script
# requires-python = ">=3.9"
# dependencies = []
# ///
"""Certify the walks from B to C and to the island seed, independently of the tip."""

import argparse
from collections import Counter
from pathlib import Path
from tempfile import TemporaryDirectory

from verify import AUDIT as TIP_AUDIT
from verify import certificates, check, coordinates, norm, piece, source
from paths.verify import JUMPS_PER_PIECE, balanced, dependencies, lucas, require

GEOMETRY = "36 66868204 66871795"
AUDIT = ("toC", "toSeed", "onIsland", "different", "barred")


def divide():
    """Check the first 194 jumps once. Each later piece starts on the previous landing."""
    c = coordinates("to-c.txt", 6752)
    seed = coordinates("to-seed.txt", 3424)
    require(c[:195] == seed[:195] and c[195] != seed[195], "wrong fork")
    blocks = [c[:195]]
    routes = []
    for points in (c, seed):
        route = [0]
        for i in range(194, len(points) - 1, JUMPS_PER_PIECE):
            route.append(len(blocks))
            blocks.append(points[i : i + JUMPS_PER_PIECE + 1])
        routes.append(route)
    return blocks, routes


def joined(ids, name, n, end):
    xs = balanced([f"xsP{i}" for i in ids], lambda x, y: f"({x} ++ {y})")
    proof = balanced([f"P{i}" for i in ids], lambda x, y: f"(Checked.append {x} {y})")
    return [
        f"noncomputable def xs{name} : List Point := {xs}",
        f"theorem to{name} : Checked {GEOMETRY} B {n} xs{name} {end} :=",
        f"  {proof}",
        "",
    ]


def assembly(count, routes):
    lines = ["import TileOp.Adjacent", *(f"import Piece{i}" for i in range(count))]
    lines += ["", "namespace TileOp.PaperRoute", "open Radial Walk Adjacent", ""]
    lines += joined(routes[0], "C", 6751, "C")
    lines += joined(routes[1], "Seed", 3423, "Island.seed")
    lines += ["""
theorem bc : Reach (Edge GPrime 36) B C :=
  toC.reach.mono fun _ _ e => ⟨e.1.1.1,e.2.1.1.1,e.2.2⟩

theorem onIsland :
    Reach (Edge GPrime 36) Island.seed B ∧ Reach (Edge GPrime 36) Island.seed C := by
  have bs : Reach (Edge GPrime 36) B Island.seed :=
    toSeed.reach.mono fun _ _ e => ⟨e.1.1.1,e.2.1.1.1,e.2.2⟩
  have sb := bs.symm (edge_symm _ _)
  exact ⟨sb,sb.trans bc⟩

theorem different {U : Point → Prop} (cut : Island.Cut U) (a : ¬ U A) : TwoComponents :=
  separated cut a (stays (p := Island.seed) (q := B) cut cut.inside onIsland.1) bc

theorem barred {U : Point → Prop} (cut : Island.Cut U) :
    ¬ SeedReach GPrime 36 B ∧ ¬ SeedReach GPrime 36 C :=
  ⟨(cut.separated onIsland.1).2,(cut.separated onIsland.2).2⟩
"""]
    lines += ["#check " + name for name in AUDIT]
    lines += ["#print axioms " + name for name in AUDIT]
    return "\n".join([*lines, "end TileOp.PaperRoute", ""])


def combine(folder):
    """Use the two walks from the tip as well. No extra membership facts are needed."""
    check(folder, "AdjacentWalks", source(), TIP_AUDIT)
    text = Path(__file__).with_name("Together.lean").read_text(encoding="utf-8")
    check(folder, "Together", text, ("together",))
    print("PASS two components and all four answers from the tip and cut hypotheses")


def verify(folder, with_tip=False):
    blocks, routes = divide()
    roots = [list(map(norm, points)) for points in blocks]
    values = sorted({n for block in roots for n in block})
    print(f"Preparing Lucas certificates for {len(values)} norms", flush=True)
    certs = lucas(values)
    needed = [dependencies(block, certs) for block in roots]
    counts = Counter(n for group in needed for n in group)
    shared = {n for n, count in counts.items() if count > 1}
    print(f"{len(certs)} certificates, checking {len(shared)} shared proofs", flush=True)
    end = ["end TileOp.PaperRoute", ""]
    common = certificates("TileOp.Walk", shared, certs)
    check(folder, "Shared", "\n".join(common + end))
    for i, points in enumerate(blocks):
        print(f"Checking piece {i + 1} of {len(blocks)}", flush=True)
        lines = certificates("Shared", needed[i] - shared, certs)
        lines += piece(f"P{i}", points, GEOMETRY)
        check(folder, f"Piece{i}", "\n".join(lines + end))
    check(folder, "IslandWalks", assembly(len(blocks), routes), AUDIT)
    print("PASS 6751 jumps to C, 3423 to Island.seed, 194 shared jumps")
    if with_tip:
        combine(folder)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--save", type=Path, help="keep the sources and .olean files in a new directory")
    parser.add_argument("--with-tip", action="store_true", help="also check both walks from the tip")
    args = parser.parse_args()
    if args.save is not None:
        args.save.mkdir()
        verify(args.save.resolve(), args.with_tip)
    else:
        with TemporaryDirectory(prefix="adjacent-island-") as work:
            verify(Path(work).resolve(), args.with_tip)
