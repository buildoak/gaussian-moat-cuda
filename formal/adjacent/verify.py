# /// script
# requires-python = ">=3.9"
# dependencies = []
# ///
"""Prove the two walks from the tip. Only Lean checks the final claims."""

import argparse
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory

FORMAL = Path(__file__).resolve().parents[1]
INPUT = FORMAL.parent / "verification" / "island"
sys.path.insert(0, str(FORMAL))
from paths.verify import check_axioms, literal, lucas, preamble, proven, require

GEOMETRY = "36 66868920 66869528"
AUDIT = ("names", "toA", "toD", "access", "opposite")


def coordinates(name, count):
    rows = (INPUT / name).read_text(encoding="ascii").splitlines()
    points = [tuple(map(int, row.split())) for row in rows]
    require(len(points) == count and all(len(p) == 2 for p in points), f"bad shape in {name}")
    return points


def norm(point):
    x, y = point
    return x * x + y * y


def certificates(module, needed, certs):
    """Reduce Lucas checks in the kernel, including all recursive factors."""
    lines = preamble(module, needed, certs)
    lines.insert(1, "set_option Elab.async false")
    return [
        line.removesuffix(" rfl") + " (by decide +kernel)" if line.endswith(" rfl") else line
        for line in lines
    ]


def piece(name, points, geometry=GEOMETRY):
    """Keep the starting point separate, as in Walk.Checked."""
    return [
        f"noncomputable def xs{name} : List Point :=",
        f"    {literal(list(map(str, points[1:])), 3)}",
        f"theorem {name} : Checked {geometry} {points[0]} {len(points) - 1} xs{name} {points[-1]} :=",
        f"  of_check _ _ _ _ _ xs{name}",
        f"    {literal([proven(norm(p)) for p in points])} (by decide +kernel)",
        "",
    ]


def source():
    points = coordinates("from-tip.txt", 422)
    names = coordinates("neighbours.txt", 4)
    require((points[416], points[-1]) == (names[0], names[3]), "wrong destinations")
    certs = lucas(list(map(norm, points)))
    print(f"{len(points)} sites, {len(certs)} distinct Lucas certificates", flush=True)
    lines = certificates("TileOp.Adjacent", certs, certs)
    lines.extend([
        "",
        "open Adjacent FromOne",
        "theorem names : " + " ∧ ".join(f"{k} = {p}" for k, p in zip("ABCD", names))
        + " := by decide",
        "",
    ])
    # Line 416 is the fork. Line 417 is A. Lines 418 to 422 lead to D.
    lines += piece("Shared", points[:416])
    lines += piece("Left", points[415:417])
    lines += piece("Right", [points[415], *points[417:]])
    lines += [
        f"theorem toA : Checked {GEOMETRY} tip36 416 (xsShared ++ xsLeft) A :=",
        "  Shared.append Left",
        f"theorem toD : Checked {GEOMETRY} tip36 420 (xsShared ++ xsRight) D :=",
        "  Shared.append Right",
        "",
        "theorem access (tip : SeedReach GPrime 36 tip36) :",
        "    SeedReach GPrime 36 A ∧ SeedReach GPrime 36 D :=",
        "  reached toA toD tip",
        "",
        "theorem opposite {U : Point → Prop} (tip : SeedReach GPrime 36 tip36)",
        "    (cut : Island.Cut U) (b : U B) (c : U C) :",
        "    (SeedReach GPrime 36 A ∧ ¬ SeedReach GPrime 36 B) ∧",
        "    (¬ SeedReach GPrime 36 C ∧ SeedReach GPrime 36 D) := by",
        "  obtain ⟨yesA,yesD⟩ := access tip",
        "  obtain ⟨noB,noC⟩ := excluded cut b c",
        "  exact ⟨⟨yesA,noB⟩,noC,yesD⟩",
        "",
        *("#check " + name for name in AUDIT),
        *("#print axioms " + name for name in AUDIT),
        "end TileOp.PaperRoute",
        "",
    ]
    return "\n".join(lines)


def check(folder, module, text, audit=()):
    file = folder / (module + ".lean")
    file.write_text(text, encoding="utf-8")
    cmd = [
        "lake", "env", "lean", "--trust=0", "-j1", "-s262144", "-DautoImplicit=false",
        "-DwarningAsError=true", "-DElab.async=false", f"--root={folder}",
        "-o", str(file.with_suffix(".olean")), str(file),
    ]
    env = dict(os.environ, LEAN_PATH=str(folder), LEAN_NUM_THREADS="1")
    result = subprocess.run(cmd, cwd=FORMAL, env=env, stdout=subprocess.PIPE, text=True)
    print(result.stdout, end="", flush=True)
    result.check_returncode()
    check_axioms(result.stdout, audit)


def verify(save):
    text = source()
    with TemporaryDirectory(prefix="adjacent-") as work:
        check(Path(work).resolve(), "AdjacentWalks", text, AUDIT)
    if save is not None:
        with save.open("x", encoding="utf-8") as out:
            out.write(text)
    print("PASS 415 shared jumps, 416 jumps to A and 420 to D")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--save", type=Path, help="keep the checked source in a new file")
    verify(parser.parse_args().save)
