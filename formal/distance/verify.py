# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check the two lower bounds in Appendix D.4. Optionally replay the walks too."""

from argparse import ArgumentParser
from ast import literal_eval
from collections import Counter, deque
from hashlib import sha256
from math import gcd, prod
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory


FORMAL = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(FORMAL))
sys.path.insert(0, str(FORMAL / "splice"))
import verify_splice as splice  # noqa: E402
from check import index, inspect, require  # noqa: E402

LOW = 80_000_000
HIGH = 80_015_787
TRIAL = prod((2, 3, 5, 7, 13, 17, 29, 37, 41, 53, 61, 73))
JUMPS = [(a, b) for a in range(-6, 7) for b in range(-6, 7) if 0 < a*a + b*b <= 36]


def archive():
    """Compare the Lean literal with the actual chain in the run record."""
    tiles = splice.chain()
    source = (FORMAL / "TileOp/Distance.lean").read_text()
    entries = re.findall(r"^def archived : List Tile :=\s*(\[[\s\d(),]*\])$", source, re.M)
    require(len(entries) == 1 and literal_eval(entries[0]) == tiles, "wrong Lean tile list")
    require(splice.EXTRA == (26201, 311449) and splice.EXTRA not in tiles, "wrong extra tile")
    print("157 tiles SHA-256", splice.TILE_DIGEST, flush=True)
    return tiles


def candidates(tiles):
    """An untrusted proposal. No site lies on an axis or near the diagonal."""
    points = set()
    for i, j in tiles:
        left, bottom = 256*i - 6, 256*j - 6
        require(0 < left and left + 268 <= bottom, "unexpected halo")
        for x in range(left, left + 269):
            # An even norm this far out is composite.
            for y in range(bottom + (x + bottom + 1) % 2, bottom + 269, 2):
                n = x*x + y*y
                if LOW**2 <= n <= HIGH**2 and gcd(n, TRIAL) == 1 and pow(2, n-1, n) == 1:
                    points.add((x, y))
    return points


def labels(points, goal):
    """Multi-source BFS. Cap the distance at the goal, even when unreachable."""
    starts = {p for p in points if splice.norm(p) <= (LOW + 6)**2}
    ends = {p for p in points if splice.norm(p) >= (HIGH - 6)**2}
    dist = dict.fromkeys(starts, 0)
    queue = deque(starts)
    while queue:
        x, y = p = queue.popleft()
        d = dist[p] + 1
        if d > goal:
            continue
        for a, b in JUMPS:
            q = x + a, y + b
            if q in points and q not in dist:
                dist[q] = d
                queue.append(q)
    shortest = min((dist[p] for p in ends if p in dist), default=None)
    require(shortest == goal, f"unexpected search distance {shortest}")
    print(f"proposal sites={len(points)} starts={len(starts)} finishes={len(ends)} "
          f"jumps={shortest}", flush=True)
    return {p: 1 + dist.get(p, goal) for p in points}


def propose(tiles, path):
    points = candidates(tiles)
    old = labels(points, 10332)
    points.update(candidates([splice.EXTRA]))
    new = labels(points, 9756)
    with path.open("xb") as stream:
        for x, y in sorted(points):
            stream.write(f"{x} {y} {old.get((x,y),0)} {new[x,y]}\n".encode())
    print("Labels SHA-256", sha256(path.read_bytes()).hexdigest(), flush=True)
    return len(points)


def audit(base, rel, text, names, native, proof=None):
    """Run the same axiom inspection as formal/check.py, including private lemmas."""
    src = base / rel
    src.parent.mkdir(exist_ok=True, parents=True)
    src.write_text(text + "\n" + "".join(f"#print axioms {name}\n" for name, _ in names))
    env = dict(os.environ, LEAN_PATH=str(base))
    if proof is not None:
        env["LEAN_PATH"] += os.pathsep + str(proof)
    cmd = ["lean", f"--root={base}", "--trust=0", "-j1", "-DwarningAsError=true",
           "-o", src.with_suffix(".olean")]
    if native:
        cmd.extend(["-c", src.with_suffix(".c")])
    result = subprocess.run([*cmd, src], cwd=FORMAL, env=env, stdout=subprocess.PIPE, text=True)
    if result.returncode:
        print(result.stdout, flush=True)
        result.check_returncode()
    tally = inspect(result.stdout, names)
    src.with_suffix(".audit").write_text(result.stdout)
    if native:
        subprocess.run(["leanc", "-O2", "-DNDEBUG", "-c", src.with_suffix(".c"),
                        "-o", src.with_suffix(".o")], cwd=FORMAL, env=env, check=True)
    print(f"PASS {rel} ({len(names)} theorems)", flush=True)
    return tally


def build(base):
    pinned = (FORMAL / "lean-toolchain").read_text().strip().split(":v")[-1]
    version = subprocess.check_output(["lean", "--version"], cwd=FORMAL, text=True).strip()
    require(f"version {pinned}," in version, f"expected Lean {pinned}, got {version}")
    print(version, flush=True)
    objects, counts = {}, Counter()

    def visit(rel):
        if rel in objects:
            return
        text = (FORMAL / rel).read_text()
        deps, names = index(text)
        for dep in deps:
            if dep != "Std":
                visit(Path(dep.replace(".", "/") + ".lean"))
        counts.update(audit(base, rel, text, names, True))
        objects[rel] = (base / rel).with_suffix(".o")

    visit(Path("distance/Main.lean"))
    print("Audited", dict(sorted(counts.items())), flush=True)
    exe = base / "distance-check"
    subprocess.run(["leanc", "-O2", "-DNDEBUG", "-o", exe, *objects.values()],
                   cwd=FORMAL, check=True)
    return exe


def test(binary, path, rows):
    run = subprocess.run([binary, "--controls", path], text=True, stdout=subprocess.PIPE)
    print(run.stdout, end="", flush=True)
    run.check_returncode()
    lines = run.stdout.splitlines()
    require(f"label rows={rows}" in lines, "row count mismatch")
    for name in ("nonzero start", "omitted prime X", "steep jump to X",
                 "10333 jumps", "9757 jumps", "old labels with extra tile"):
        require("rejected " + name in lines, f"missing rejection for {name}")
    for x, y, old, new in [(6703874, 79718621, 1, 1), (6707576, 79730841, 8155, 8155),
                           (6707227, 79731368, 8908, 8332), (6707370, 79734161, 10333, 9757)]:
        require(f"codes at ({x},{y}) old={old} new={new}" in lines, "wrong route labels")
    for size, goal in [(157, 10332), (158, 9756)]:
        expected = f"TileOp.Distance.check tiles={size} jumps={goal} result=true"
        require(expected in lines, "missing acceptance")
    (path.parent / "checks.txt").write_text(run.stdout)


def with_walks(base):
    """Generate and verify fresh upper bounds, then apply the two lower bounds."""
    proof = base / "walks"
    proof.mkdir()
    splice.verify(proof)
    # Lean resolves the entire TileOp namespace from the first search directory.
    shutil.copyfile(proof / "TileOp/WalkGrid.olean", base / "TileOp/WalkGrid.olean")
    bridge = Path("distance/Splice.lean")
    source = (FORMAL / bridge).read_text()
    require(source.startswith("import SpliceResult\n"), "missing generated proof")
    deps, names = index(source.removeprefix("import SpliceResult\n"))
    require(deps == ["TileOp.Distance"], "unexpected library imports")
    audit(base, bridge, source, names, False, proof)
    print("PASS conditional minima for the two crossings and the two X-to-Y walks.", flush=True)


def verify(base, complete):
    tiles = archive()
    if complete:
        # Catch missing or altered archives before starting the long replay.
        splice.inputs()
    require(shutil.which("leanc") is not None, "leanc is required. Install the complete Lean toolchain.")
    binary = build(base)
    path = base / "labels.txt"
    rows = propose(tiles, path)
    test(binary, path, rows)
    if complete:
        with_walks(base)


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--with-splice", action="store_true", help="also prove the upper bounds")
    parser.add_argument("--save", type=Path, help="keep the full replay in a new directory")
    args = parser.parse_args()
    if args.save is not None:
        base = args.save.resolve()
        require(not base.is_relative_to(FORMAL.parent), "save outside this checkout")
        base.mkdir(parents=True, exist_ok=False)
        verify(base, args.with_splice)
    else:
        with TemporaryDirectory(prefix="lean-distance-") as tmp:
            verify(Path(tmp).resolve(), args.with_splice)


if __name__ == "__main__":
    main()
