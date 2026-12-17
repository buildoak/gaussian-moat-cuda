# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check the fixed-endpoint splice of Appendix D.4 with ordinary Lean."""

import argparse
import ast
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
import tempfile

FORMAL = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(FORMAL))
sys.path.insert(0, str(FORMAL / "paths"))
import check as library
import verify as walks

ORIGINAL = "7eb6325923b75da11f741035675e2e62e7665e014e03aba7bd8ef1465bc16389"
DIRECT = "08ecb2b990cc7c7408551443f626460a0b554343b8b79e385c44bd14605b8679"
RING = "36 80000000 80015787"
X, Y = (6707576, 79730841), (6707227, 79731368)
BLOCK = 256
EXTRA = (26201, 311449)
TILE_DIGEST = "f22af14c93b21cb519882dc64c40b259af80dba9316f072102d81d2163f68eb1"
SPLICE_DIGEST = "fe7f4204d64e7e134d611715dd109c9d52321cbcde47e8e3a08e8216a1499184"


def chain():
    """Recover the 157 distinct squares of the archived 190-node chain."""
    source = FORMAL.parent / "paper/evidence/release/measurements/records.json"
    records = json.loads(source.read_bytes(), object_pairs_hook=walks.unique_keys)
    row, = (r for r in records["probe-start"]["rows"] if r["id"] == "cal36-w15787")
    walks.require(row["original_sha256"]["span-cert.json"] == ORIGINAL, "wrong chain")
    trace = row["spanning_trace"]["stitch_path"]

    def node(item, side=""):
        return (walks.integer(item[side + "tile_index"]), walks.integer(item[side + "group_label"]))

    nodes = [node(trace["inner_source"])]
    edges = trace["inner_path_edges"] + [trace["final_bridge"]] + trace["outer_path_edges"][::-1]
    for edge in edges:
        a, b = node(edge, "lhs_"), node(edge, "rhs_")
        walks.require(edge["lhs_ordinal"] == edge["rhs_ordinal"], "port mismatch")
        walks.require(nodes[-1] in (a, b), "disconnected chain")
        nodes.append(b if nodes[-1] == a else a)
    walks.require(nodes[-1] == node(trace["outer_source"]), "wrong outer source")
    walks.require(len(nodes) == len(set(nodes)) == 190, "wrong node count")
    indices = sorted({i for i, _ in nodes})
    walks.require(len(indices) == 157, "wrong tile count")

    # These columns end well before the diagonal. A lower boundary exactly
    # on a multiple of 256 belongs to both adjacent closed squares.
    tiles = []
    base = i = 0
    while len(tiles) < len(indices):
        x = 256 * i
        walks.require(2 * (x + 256) ** 2 < 80000000**2, "column near diagonal")
        lo = isqrt(80000000**2 - (x + 256) ** 2 - 1) // 256
        hi = isqrt(80015787**2 - x**2) // 256
        end = base + hi - lo + 1
        while len(tiles) < len(indices) and indices[len(tiles)] < end:
            tiles.append((i, lo + indices[len(tiles)] - base))
        i, base = i + 1, end
    digest = sha256(json.dumps(tiles, separators=(",", ":")).encode()).hexdigest()
    walks.require(digest == TILE_DIGEST, "wrong tile list")
    return tiles


def inputs():
    files = FORMAL.parent / "paper/evidence/release/measurements"
    old = walks.read_route(files / f"{ORIGINAL}.path.gz", ORIGINAL)
    direct = walks.read_route(FORMAL.parent / "verification/direct-walk/calibration.json", DIRECT)
    for route, first, jumps, i, j in (
        (old, (6703874, 79718621), 10332, 8154, 8907),
        (direct, (6703509, 79718654), 9092, 7490, 7667),
    ):
        points = route.points
        walks.require(route.geometry == RING and len(points) == jumps + 1, "wrong annulus or length")
        walks.require(points[0] == first and points[-1] == (6707370, 79734161), "wrong endpoints")
        walks.require(points[i] == X and points[j] == Y, "wrong cut points")
        walks.require(all(x > 0 for x, _ in points), "expected off-axis sites")
        walks.require(len(set(route.values)) == len(points), "repeated squared norm")
    return old, direct


def prime_sources(roots):
    """Distribute each distinct Lucas proof once, sharing repeated factors."""
    certs = walks.lucas(roots)
    chunks = [roots[i : i + BLOCK] for i in range(0, len(roots), BLOCK)]
    needs = [walks.dependencies(chunk, certs) for chunk in chunks]
    counts = Counter(n for group in needs for n in group)
    shared = {n for n, frequency in counts.items() if frequency > 1}

    def source(parent, numbers):
        return "\n".join(walks.preamble(parent, numbers, certs)) + "\nend TileOp.PaperRoute\n"

    yield "SpliceShared", source("TileOp.Walk", shared)
    for i, group in enumerate(needs):
        yield f"SplicePrimes{i}", source("SpliceShared", group - shared)


def merge(old, direct):
    """An order extending both walks. Start with the two different starts."""
    common = set(old) & set(direct)
    anchors = [p for p in old if p in common]
    walks.require(len(anchors) == 7638, "wrong number of common points")
    walks.require(anchors == [p for p in direct if p in common], "crossed anchors")
    a, b = ({p: i for i, p in enumerate(points)} for points in (old, direct))
    order = [old[0], direct[0]]
    i = j = 1
    for p in anchors:
        order.extend(old[i:a[p]])
        order.extend(direct[j:b[p]])
        order.append(p)
        i, j = a[p] + 1, b[p] + 1
    walks.require(len(order) == len(set(order)) == 11788, "wrong merged list")
    walks.require([p for p in order if p in a] == old, "lost original point")
    walks.require([p for p in order if p in b] == direct, "lost direct point")
    return order


def norm(p):
    x, y = p
    return x*x + y*y


def header(modules):
    return [f"import {m}" for m in modules] + [
        "", "namespace TileOp.PaperRoute", "open Radial Walk Walk.Splice",
        "set_option maxRecDepth 16384", "set_option maxHeartbeats 2000000", "",
    ]


def module(lines):
    return "\n".join([*lines, "", "end TileOp.PaperRoute", ""])


def coverage(name, points, tiles):
    hints, missing = [], []
    for x, y in points:
        def inside(t):
            i, j = t
            return 256*i - 6 <= x <= 256*(i+1) + 6 and 256*j - 6 <= y <= 256*(j+1) + 6
        if any(map(inside, hints)):
            continue
        found = next(filter(inside, tiles), None)
        if found is None:
            missing.append((x, y))
        else:
            hints.append(found)
    suggested = walks.literal(list(map(str, hints)), 4)
    if not missing:
        lines = [
            f"theorem covered{name} : Covered tiles {name} :=",
            f"  covered_of_check {suggested} rfl rfl",
        ]
        if name.startswith("b"):
            lines.append(f"theorem count{name} : OutsideCount tiles {name} 0 := covered{name}.zero")
        return lines

    walks.require(name.startswith("b"), "old route leaves chain")
    x, y = zip(*missing)
    box = f"⟨{min(x)}, {max(x)}, {min(y)}, {max(y)}⟩"
    return [
        f"theorem count{name} : OutsideCount tiles {name} {len(missing)} :=",
        f"  count_of_box {box} {suggested}",
        "    rfl (by decide +kernel) rfl rfl",
    ]


def data(order, old, direct, tiles):
    """A proposed table for checking distinctness and common coordinates."""
    def code(point):
        return 2 if point in old and point in direct else int(point in direct)

    rows = sorted((norm(p), f"(.leaf {3*i + code(p)})") for i, p in enumerate(order))
    out = header(["TileOp.WalkGrid", "TileOp.WalkSplice"])
    sections = []
    for i in range(0, len(rows), 64):
        name = f"tree{i // 64}"
        sections.append((rows[i][0], name))
        out += [f"noncomputable def {name} : Decoder :=", "  " + walks.index_tree(rows[i:i+64]), ""]
    out += [
        "noncomputable def ordering : Decoder :=", "  " + walks.index_tree(sections),
        "", "def tiles : List Tile :=", "  " + walks.literal(list(map(str, tiles)), 4),
        f"def extraTile : Tile := {EXTRA}", "",
        "theorem tile_count : tiles.length = 157 := rfl",
        "theorem tile_nodup : tiles.Nodup := by decide +kernel",
        "theorem missing : extraTile ∉ tiles := by decide +kernel",
        "theorem active : ∀ t ∈ extraTile :: tiles, Grid.Active 80000000 80015787 256 t.1 t.2 := by",
        "  have hit : (extraTile :: tiles).all",
        "      (fun t => GridAudit.hit 80000000 80015787 256 t.1 t.2) = true := by decide +kernel",
        "  exact fun t ht => (GridAudit.hit_iff (by decide)).mp (List.all_eq_true.mp hit t ht)",
        "", f"def a0 : List Point := [{order[0]}]", f"def b0 : List Point := [{order[1]}]",
        "theorem ranka0 : Ranked ordering 0 6 a0 := rfl",
        "theorem rankb0 : Ranked ordering 0 6 b0 := rfl",
        "theorem aligned0 : Aligned ordering a0 b0 0 := ⟨rfl, rfl, rfl, rfl⟩",
        *coverage("a0", [order[0]], tiles),
        *coverage("b0", [order[1]], tiles),
    ]
    return module(out)


@dataclass
class Part:
    """One rank interval. The old (a) and direct (b) lists include their predecessors."""

    index: int
    lo: int
    hi: int
    a: list
    b: list


def partition(order, old, direct):
    """Cut at X and Y, then isolate the contiguous 43 new direct landings."""
    cuts = [2] + [order.index(p) + 1 for p in (X, direct[7517], direct[7560], Y, old[-1])]
    in_old, in_direct = set(old), set(direct)
    groups = []
    prev_a, prev_b = old[0], direct[0]
    index = 1
    for first, end in zip(cuts, cuts[1:]):
        group = []
        for lo in range(first, end, BLOCK):
            hi = min(lo + BLOCK, end)
            a = [prev_a] + [p for p in order[lo:hi] if p in in_old]
            b = [prev_b] + [p for p in order[lo:hi] if p in in_direct]
            group.append(Part(index, 3*lo, 3*hi, a, b))
            prev_a, prev_b = a[-1], b[-1]
            index += 1
        groups.append(group)
    walks.require(len(groups[2]) == 1 and groups[2][0].b[1:] == direct[7518:7561], "wrong core")
    return groups


def piece(part, group, owners, tiles):
    imports = sorted({owners[norm(p)] for p in part.a + part.b})
    out = header(["SpliceData"] + [f"SplicePrimes{i}" for i in imports])
    for side, points in (("a", part.a), ("b", part.b)):
        name = f"{side}{part.index}"
        landings = points[1:]
        out += [
            f"noncomputable def {name} : List Point :=",
            f"  {walks.literal(list(map(str, landings)), 3)}",
            f"theorem walk{name} : Checked {RING} {points[0]} {len(landings)} {name} {points[-1]} :=",
            f"  of_check _ _ _ _ _ {name}",
            f"    {walks.literal([walks.proven(norm(p)) for p in points])} rfl",
            f"theorem rank{name} : Ranked ordering {part.lo} {part.hi} {name} := rfl",
        ]
        out += coverage(name, landings, tiles)
        if side == "b" and group == 2:
            out += [f"theorem core : {name}.all (interior extraTile) = true := rfl"]
        out.append("")
    shared = len(set(part.a[1:]) & set(part.b[1:]))
    i = part.index
    out += [f"theorem aligned{i} : Aligned ordering a{i} b{i} {shared} := ⟨rfl, rfl, rfl, rfl⟩"]
    return module(out)


def join(parts, prefix, constructor=None):
    """Parenthesise a list and its proof identically."""
    def combine(a, b):
        if constructor:
            return f"({constructor}.append {a} {b})"
        return f"({a} ++ {b})"

    return walks.balanced([f"{prefix}{p.index}" for p in parts], combine)


def result(groups):
    all_parts = [p for group in groups for p in group]
    out = header([f"SplicePart{p.index}" for p in all_parts])
    first, left, core, right, last = groups
    segments = [("Start", first), ("Left", left), ("Core", core), ("Right", right), ("End", last)]
    for label, parts in segments:
        for s in ("a", "b"):
            name = s + label
            points = [getattr(p, s) for p in parts]
            count = sum(len(ps) - 1 for ps in points)
            out += [
                f"noncomputable def {name} : List Point := {join(parts, s)}",
                f"theorem walk{name} : Checked {RING} {points[0][0]} {count} {name} {points[-1][-1]} :=",
                f"  {join(parts, 'walk' + s, 'Checked')}",
                f"theorem rank{name} : Ranked ordering {parts[0].lo} {parts[-1].hi} {name} :=",
                f"  {join(parts, 'rank' + s, 'Ranked')}",
            ]
            if s == "a" or label in ("Left", "Right"):
                out += [
                    f"theorem covered{name} : Covered tiles {name} :=",
                    f"  {join(parts, 'covered' + s, 'Covered')}",
                ]
        shared = sum(len(set(p.a[1:]) & set(p.b[1:])) for p in parts)
        out += [
            f"theorem aligned{label} : Aligned ordering a{label} b{label} {shared} :=",
            f"  {join(parts, 'aligned', 'Aligned')}", "",
        ]

    p = first[0].a[0]
    d = first[0].b[0]
    q = last[-1].a[-1]
    start_count, left_count, core_count, right_count, end_count = (
        join(g, "countb", "OutsideCount") for g in groups
    )
    out += f"""
noncomputable def detour : List Point := aLeft ++ aCore ++ aRight
noncomputable def shortcut : List Point := bLeft ++ bCore ++ bRight

theorem detour_walk : Checked {RING} {X} 753 detour {Y} :=
  (walkaLeft.append walkaCore).append walkaRight

theorem shortcut_walk : Checked {RING} {X} 177 shortcut {Y} :=
  (walkbLeft.append walkbCore).append walkbRight

noncomputable def original : List Point := aStart ++ detour ++ aEnd
noncomputable def direct : List Point := bStart ++ shortcut ++ bEnd
noncomputable def changed : List Point := aStart ++ shortcut ++ aEnd

theorem exchange : Replacement {RING} {p} {X} {Y} {q}
    8154 753 177 1425 original changed :=
  Checked.splice walkaStart detour_walk shortcut_walk walkaEnd

theorem old_walk : Checked {RING} {p} 10332 original {q} := exchange.old
theorem direct_walk : Checked {RING} {d} 9092 direct {q} :=
  (walkbStart.append shortcut_walk).append walkbEnd
theorem route : Checked {RING} {p} 9756 changed {q} := exchange.new
theorem saved : original.length - changed.length = 576 := exchange.saved

theorem span : Crosses GPrime {RING} :=
  route.crossing (by decide) (by decide)

theorem direct_span : Crosses GPrime {RING} :=
  direct_walk.crossing (by decide) (by decide)

theorem middle_common : SameOrder detour shortcut 1 :=
  ((alignedLeft.append alignedCore).append alignedRight).order
    ((rankaLeft.append rankaCore).append rankaRight).nodup

theorem shortcut_extra : OneMore tiles extraTile ({X} :: shortcut) 43 := by
  have start : Covered tiles [{X}] :=
    covered_of_check [(26201, 311448)] rfl rfl
  exact one_more missing (start.append coveredbLeft) coveredbRight core rfl

theorem simple_old : ({p} :: original).Nodup :=
  (ranka0.append ((rankaStart.append
    ((rankaLeft.append rankaCore).append rankaRight)).append rankaEnd)).nodup
theorem simple_direct : ({d} :: direct).Nodup :=
  (rankb0.append ((rankbStart.append
    ((rankbLeft.append rankbCore).append rankbRight)).append rankbEnd)).nodup
theorem simple : ({p} :: changed).Nodup :=
  (ranka0.append ((rankaStart.append
    ((rankbLeft.append rankbCore).append rankbRight)).append rankaEnd)).nodup

theorem comparison : SameOrder ({p} :: original) ({d} :: direct) 7638 :=
  (aligned0.append ((alignedStart.append
    ((alignedLeft.append alignedCore).append alignedRight)).append alignedEnd)).order simple_old

theorem old_covered : Covered tiles ({p} :: original) :=
  covereda0.append ((coveredaStart.append
    ((coveredaLeft.append coveredaCore).append coveredaRight)).append coveredaEnd)

theorem direct_outside : (outside tiles ({d} :: direct)).length = 618 :=
  countb0.append (({start_count}.append
    (({left_count}.append {core_count}).append {right_count})).append {end_count})

theorem direct_gap :
    (∀ t ∈ tiles, ∀ x y, Grid.Halo 256 6 t.1 t.2 x y →
      ¬ (Grid.Near 100 6703509 x ∧ Grid.Near 100 79718654 y)) ∧
    (Grid.InOctant 80000000 80015787 (6703509 + 101) 79718654 ∧
      ∃ t ∈ tiles, Grid.Halo 256 6 t.1 t.2 (6703509 + 101) 79718654) := by
  let box : Box := ⟨6703509 - 100, 6703509 + 100, 79718654 - 100, 79718654 + 100⟩
  have noHit : tiles.all box.clear = true := by dsimp [box]; decide +kernel
  refine ⟨?_, by unfold Grid.InOctant; decide, (26186, 311400), by decide, ?_⟩
  · intro t ht x y halo near
    apply Box.disjoint (List.all_eq_true.mp noHit t ht) halo
    dsimp [box]
    unfold Grid.Near at near
    omega
  · unfold Grid.Halo Grid.WideBand
    decide

theorem extra : OneMore tiles extraTile ({p} :: changed) 43 :=
  one_more_between missing (covereda0.append coveredaStart)
    coveredbLeft coveredbRight coveredaEnd core rfl

theorem extra_distinct : (outside tiles ({p} :: changed)).Nodup :=
  List.Pairwise.filter _ simple
""".strip().splitlines()
    out += [""] + [f"#print axioms {name}" for name in CLAIMS]
    return module(out)


CLAIMS = (
    "tile_count", "tile_nodup", "active", "missing", "detour_walk", "shortcut_walk",
    "walkaStart", "walkaEnd", "walkbStart", "walkbEnd", "exchange", "old_walk", "direct_walk",
    "route", "saved", "span", "simple_old", "simple_direct", "simple", "comparison",
    "old_covered", "extra", "extra_distinct", "middle_common", "direct_span", "direct_outside",
    "direct_gap", "shortcut_extra",
)


def fixed_sources():
    """Fresh build of the library modules the replay actually uses."""
    seen = {"Std"}

    def visit(name):
        if name in seen:
            return
        seen.add(name)
        src = (FORMAL / (name.replace(".", "/") + ".lean")).read_text()
        deps, _ = library.index(src)
        for dep in deps:
            yield from visit(dep)
        yield name, src

    yield from visit("TileOp.WalkSplice")
    yield from visit("TileOp.WalkGrid")


def sources(old, direct, tiles):
    yield from fixed_sources()
    roots = list(dict.fromkeys(old.values + direct.values))
    walks.require(len(roots) == 11788, "wrong number of distinct norms")
    owners = {n: i // BLOCK for i, n in enumerate(roots)}
    order = merge(old.points, direct.points)
    groups = partition(order, old.points, direct.points)
    yield from prime_sources(roots)
    yield "SpliceData", data(order, set(old.points), set(direct.points), tiles)
    for group, parts in enumerate(groups):
        for part in parts:
            yield f"SplicePart{part.index}", piece(part, group, owners, tiles)
    yield "SpliceResult", result(groups)


def read_back(work, old, direct, tiles):
    """Compare the actual Lean literals and their concatenations with both archives."""
    lists = {}
    literal = re.compile(
        r"^(?:noncomputable )?def ([ab]\d+|tiles) : List (?:Point|Tile) :=\s*(\[[\s\d(),]*\])$",
        re.MULTILINE,
    )
    for path in [work / "SpliceData.lean", *work.glob("SplicePart*.lean")]:
        for name, coords in literal.findall(path.read_text()):
            walks.require(name not in lists, f"duplicate list {name}")
            lists[name] = ast.literal_eval(coords)
    walks.require(lists.pop("tiles") == tiles, "wrong literal tiles")

    def expand(node):
        if isinstance(node, ast.Name):
            return lists[node.id]
        walks.require(isinstance(node, ast.BinOp) and isinstance(node.op, ast.Add), "bad append")
        return expand(node.left) + expand(node.right)

    result_text = (work / "SpliceResult.lean").read_text()
    for name, expr in re.findall(r"^noncomputable def (\w+) : List Point := (.+)$", result_text, re.M):
        walks.require(name not in lists, f"duplicate list {name}")
        lists[name] = expand(ast.parse(expr.replace("++", "+"), mode="eval").body)
    walks.require(lists["a0"] + lists["original"] == old.points, "wrong original walk")
    walks.require(lists["b0"] + lists["direct"] == direct.points, "wrong direct walk")
    walks.require(lists["detour"] == old.points[8155:8908], "wrong detour")
    walks.require(lists["shortcut"] == direct.points[7491:7668], "wrong shortcut")
    joined = lists["a0"] + lists["changed"]
    expected = old.points[:8155] + direct.points[7491:7668] + old.points[8908:]
    walks.require(joined == expected, "wrong splice")
    raw = "".join(f"{x},{y}\n" for x, y in joined).encode()
    walks.require(sha256(raw).hexdigest() == SPLICE_DIGEST, "wrong splice digest")
    return raw


def compile_module(work, path):
    """One Lean thread. The only extra import directory is this fresh temporary tree."""
    flags = ["--trust=0", "-j1", "-DwarningAsError=true", f"--root={work}"]
    checked = subprocess.run(
        ["lean", *flags, "-o", str(path.with_suffix(".olean")), str(path)],
        cwd=FORMAL,
        env=dict(os.environ, LEAN_PATH=str(work)),
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
    )
    if checked.stdout:
        print(checked.stdout, end="", flush=True)
    checked.check_returncode()
    return checked.stdout


def verify(work):
    want = (FORMAL / "lean-toolchain").read_text().strip().split(":v")[-1]
    version = subprocess.check_output(["lean", "--version"], cwd=FORMAL, text=True).strip()
    walks.require(f"version {want}," in version, f"expected Lean {want}, got {version}")
    print(version, flush=True)
    old, direct = inputs()
    tiles = chain()
    fingerprint = sha256()
    for name, text in sources(old, direct, tiles):
        path = work / (name.replace(".", "/") + ".lean")
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
        fingerprint.update((name + "\0" + text + "\0").encode())
        log = compile_module(work, path)
        if name == "SpliceResult":
            walks.check_axioms(re.sub(r"\n +", " ", log), CLAIMS)
        print("PASS", name, flush=True)

    raw = read_back(work, old, direct, tiles)
    (work / "splice.csv").write_bytes(raw)
    print("Lean sources SHA-256", fingerprint.hexdigest())
    print("Spliced coordinates SHA-256", SPLICE_DIGEST)
    print("PASS 10,332 - 753 + 177 = 9,756 jumps, 9,757 distinct primes, same endpoints.")
    print("PASS 7,638 common primes in order. Outside 157 halos, 618 direct and 43 spliced.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--save", type=Path, help="keep the proof and coordinates in a new directory")
    args = parser.parse_args()
    if args.save is not None:
        work = args.save.resolve()
        walks.require(not work.is_relative_to(FORMAL.parent), "save outside this checkout")
        work.mkdir(parents=True, exist_ok=False)
        verify(work)
    else:
        with tempfile.TemporaryDirectory(prefix="tileop-splice-") as folder:
            verify(Path(folder).resolve())


if __name__ == "__main__":
    main()
