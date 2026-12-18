# /// script
# requires-python = ">=3.9"
# dependencies = []
# ///
"""Attach three other endings to the last piece of the K40 path."""

from hashlib import sha256
import json

from verify import FORMAL, JUMPS_PER_PIECE, balanced, literal, require, unique_keys

INPUT = FORMAL.parent / "verification" / "direct-walk" / "last-metre.json"
DIGEST = "454985ce031e34fe230c3a9fc050a434379595e790a16dde157388e9a941c861"
F_INDEX = 162_835
F = (599_595_626, 609_775_445)
T = (599_595_644, 609_775_515)


def endings(route, file=INPUT):
    raw = file.read_bytes()
    require(sha256(raw).hexdigest() == DIGEST, "wrong last-metre SHA-256")
    doc = json.loads(raw, object_pairs_hook=unique_keys)
    require(route.geometry == "40 855000001 855184848", "wrong K40 annulus")
    require(tuple(doc["offsets_from"]) == route.points[-1] == T, "wrong reference point")
    require(len(route.points) == 162_856 and route.points[F_INDEX] == F, "wrong fork on the path")

    def section(key):
        return [(T[0] + x, T[1] + y) for x, y in doc[key]]

    stem = section("F_to_G")
    left, right = section("G_to_U"), section("G_to_V")
    require(stem[0] == F and stem[-1] == left[0] == right[0], "broken join")
    require((len(stem), len(left), len(right)) == (24, 13, 7), "wrong branch lengths")
    # As in last_metre.py, turn one jump before V. The three landing
    # sites are expressed relative to T. Lean checks the resulting list.
    u = stem[1:] + left[1:]
    v = stem[1:] + right[1:]
    d = v[:-1] + [(T[0] + x, T[1] + y) for x, y in [(46, -58), (48, -52), (48, -50)]]
    return u, v, d


def assemble(n):
    """Keep the same bracketing as Crossing.lean while moving one cut to the top."""
    last = n - 1

    def combine(i, j):
        if j - i == 2:
            return (
                f"xs{i}",
                f"indices{i}",
                f"totals{i}",
                f"(rfl : xs{i} ++ xs{last} = xs{i} ++ xs{last})",
            )
        mid = i + (j - i) // 2
        suffix, right_index, right_moves, peel = combine(mid, j)
        left = range(i, mid)
        head = balanced([f"xs{k}" for k in left], lambda a, b: f"({a} ++ {b})")
        first = balanced([f"indices{k}" for k in left], lambda a, b: f"(Indexed.append {a} {b})")
        moves = balanced([f"totals{k}" for k in left], lambda a, b: f"(Counts.append {a} {b})")
        return (
            f"({head} ++ {suffix})",
            f"(Indexed.append {first} {right_index})",
            f"(Counts.append {moves} {right_moves})",
            f"(pull_end {head} {peel})",
        )

    require(n >= 2, "need a previous piece")
    return combine(0, n)


def checked(text, names):
    for name in names:
        text += f"#check {name}\n#print axioms {name}\n"
    return text + "end TileOp.PaperRoute\n", names


def exits(route, tails):
    """Read off a literal prefix of the original route before joining new jumps."""
    block, rem = divmod(F_INDEX, JUMPS_PER_PIECE)
    require(
        rem > 0 and block == (len(route.points) - 2) // JUMPS_PER_PIECE, "fork outside final piece"
    )
    stem, _, _, peel = assemble(block + 1)
    first = route.points[0]
    u, v, d = (literal(list(map(str, tail)), 3) for tail in tails)
    text = f"""import Crossing
import FinalPiece
import TileOp.LastThree

namespace TileOp.PaperRoute
open Radial Walk LastFour LastMetre LastThree Overgraph.Radius
set_option maxRecDepth 4096
set_option maxHeartbeats 2000000

noncomputable def beforeLast : List Point := {stem}

theorem split_last : landings = beforeLast ++ xs{block} :=
  {peel}

noncomputable def throughF : List Point := beforeLast ++ (xs{block}.take {rem - 1} ++ [F])

theorem to_F : Checked {route.geometry} {first} {F_INDEX} throughF F :=
  stop_in_tail route split_last (xs{block}.take {rem - 1}) F (xs{block}.drop {rem}) rfl rfl

theorem prefix_F : landings = throughF ++ xs{block}.drop {rem} := by
  calc
    _ = beforeLast ++ xs{block} := split_last
    _ = beforeLast ++ ((xs{block}.take {rem - 1} ++ [F]) ++ xs{block}.drop {rem}) :=
      congrArg (beforeLast ++ ·) (by rfl)
    _ = _ := (List.append_assoc _ _ _).symm

theorem literal_U : viaU = {u} := rfl

theorem literal_V : viaV = {v} := rfl

theorem literal_D : viaD = {d} := rfl

theorem reached_T : OneJump.Reached T :=
  OneJump.reached_of_walk route (by decide) (by decide)

theorem outside_P : OneJump.ReachedOutside P := OneJump.reach_P reached_T

theorem witness_P : OneJump.Witness (normSq P) := OneJump.witness_P reached_T

theorem at_P : OneJump.Without (sum (normSq P) 40) := OneJump.at_P reached_T

theorem outside_F : OneJump.ReachedOutside F := by
  have projected := OneJump.erase_excursions
    (OneJump.reached_of_walk to_F (by decide) (by decide))
  rw [show OneJump.project F = F by unfold OneJump.project; rw [if_neg (by decide)]] at projected
  exact projected

theorem outside_U : OneJump.ReachedOutside U := LastMetre.reach_U_from_F outside_F

theorem outside_V : OneJump.ReachedOutside V := LastMetre.reach_V_from_F outside_F

theorem outside_D : OneJump.ReachedOutside D := LastThree.reach_D_from_F outside_F

theorem above_P : ¬ OneJump.CutUpper (normSq P) := LastMetre.above_P reached_T

theorem at_U : OneJump.Without (sum (normSq U) 40) := LastMetre.at_U reached_T

theorem at_V : OneJump.Without (sum (normSq V) 40) := LastMetre.at_V reached_T

theorem at_D : OneJump.Without (sum (normSq D) 40) := LastThree.at_D reached_T

theorem path_U : Checked {route.geometry} {first} 162870 (throughF ++ viaU) U :=
  to_F.append LastMetre.to_U

theorem path_V : Checked {route.geometry} {first} 162864 (throughF ++ viaV) V :=
  to_F.append LastMetre.to_V

theorem three :
    OneJump.Ends (ratio 855184848 1) T ∧
    OneJump.Ends (ratio 855184848 1) U ∧
    OneJump.Ends (ratio 855184848 1) V :=
  LastMetre.three_finishes to_F route (by unfold OneJump.Start; decide)

"""
    return checked(
        text,
        (
            "split_last",
            "to_F",
            "prefix_F",
            "literal_U",
            "literal_V",
            "literal_D",
            "reached_T",
            "outside_P",
            "witness_P",
            "at_P",
            "outside_F",
            "outside_U",
            "outside_V",
            "outside_D",
            "above_P",
            "at_U",
            "at_V",
            "at_D",
            "path_U",
            "path_V",
            "three",
        ),
    )


def final_counts(route, tails):
    """Use the old index for the long prefix. Compare the small endings directly."""
    block = F_INDEX // JUMPS_PER_PIECE
    n = block * JUMPS_PER_PIECE + 1
    first = route.points[0]
    _, positions, moves, _ = assemble(block + 1)

    def state(points):
        full = inward = 0
        for (x, y), (a, b) in zip(points, points[1:]):
            full += (a - x) ** 2 + (b - y) ** 2 == 40
            inward += a * a + b * b < x * x + y * y
        return f"⟨{points[-1]}, {full}, {inward}⟩"

    start = f"⟨{first}, 0, 0⟩"
    middle = state(route.points[:n])
    text = f"""import Exit
import Count
import Steps
import TileOp.WalkSeparation

namespace TileOp.PaperRoute
open Radial Walk LastFour LastMetre LastThree Overgraph.Radius
set_option maxRecDepth 4096
set_option maxHeartbeats 2000000

private theorem earlier : Indexed routeIndex 0 {n} ({first} :: beforeLast) :=
  indexed_cons.mpr ⟨rfl, {positions}⟩

private theorem moves : Counts {start} beforeLast {middle} :=
  {moves}

-- Every possible answer for a norm at least N(F) lies in the last piece.
theorem below_F : ∀ z ∈ {first} :: beforeLast, normSq z < normSq F :=
  fun _ mem => before_limit earlier rfl mem

private theorem fit_end {{tail : List Point}}
    (small : ∀ z ∈ tail, normSq z ≤ 855184846 ^ 2) :
    ∀ z ∈ {first} :: (beforeLast ++ tail), normSq z ≤ 855184846 ^ 2 := by
  rw [← List.cons_append]
  intro z hz
  rcases List.mem_append.mp hz with old | last
  · exact Int.le_trans (Int.le_of_lt (below_F z old)) (by decide)
  · exact small z last

theorem small_F : Checked 40 855000001 855184846 {first} 162835 throughF F := by
  refine LastThree.narrow to_F ?_
  unfold throughF
  exact fit_end (by decide +kernel)

theorem small_T : Checked 40 855000001 855184846 {first} 162855 landings T := by
  refine LastThree.narrow route ?_
  rw [split_last]
  exact fit_end (by decide +kernel)

theorem path_D : Checked 40 855000001 855184846 {first} 162866 (throughF ++ viaD) D :=
  small_F.append LastThree.to_D_small

theorem span_D : Crosses GPrime 40 855000001 855184846 :=
  path_D.crossing (by decide) (by decide)

theorem four :
    OneJump.Ends (ratio 855184846 1) T ∧ OneJump.Ends (ratio 855184846 1) U ∧
    OneJump.Ends (ratio 855184846 1) V ∧ OneJump.Ends (ratio 855184846 1) D :=
  LastThree.four_at_integer small_F small_T (by unfold OneJump.Start; decide)

theorem four_at_D :
    OneJump.Ends (sum (normSq D) 40) T ∧ OneJump.Ends (sum (normSq D) 40) U ∧
    OneJump.Ends (sum (normSq D) 40) V ∧ OneJump.Ends (sum (normSq D) 40) D :=
  LastThree.four_at_D_walks small_F small_T (by unfold OneJump.Start; decide)

"""
    for name, tail in zip("UVD", tails):
        finish = state(route.points[: F_INDEX + 1] + tail)
        text += f"""theorem simple_{name} : ({first} :: (throughF ++ via{name})).Nodup := by
  unfold throughF
  rw [List.append_assoc, ← List.cons_append]
  exact fresh_end earlier rfl (by decide +kernel)

theorem avoids_{name} :
    ∀ z ∈ {first} :: (throughF ++ via{name}), z ∉ [P,A,B,C,T] := by
  unfold throughF
  rw [List.append_assoc, ← List.cons_append]
  exact skip_end earlier rfl (by decide +kernel)

theorem steps_{name} : Counts {start} (throughF ++ via{name}) {finish} := by
  unfold throughF
  rw [List.append_assoc]
  exact moves.append rfl

"""
    text += f"""-- Keep the 23 common steps just once. C is the other neighbour of T.
noncomputable def more : List Point := viaU ++ viaV.drop 23 ++ [C]

theorem together : (({first} :: landings) ++ (more ++ viaD.drop 28)).Nodup := by
  rw [split_last, ← List.cons_append, List.append_assoc]
  exact fresh_end earlier rfl (by decide +kernel)

private theorem common_members :
    ∀ z ∈ ({first} :: landings) ++ more, GPrime z ∧ Reach (Edge GPrime 40) {first} z := by
  intro z mem
  rcases List.mem_append.mp mem with old | new
  · exact ⟨(route.member old).1.1,route.connected old⟩
  rcases List.mem_append.mp new with branch | last
  · rcases List.mem_append.mp branch with left | right
    · have hit : z ∈ {first} :: (throughF ++ viaU) :=
        List.mem_cons_of_mem _ (List.mem_append.mpr (Or.inr left))
      exact ⟨(path_U.member hit).1.1,path_U.connected hit⟩
    · have hit : z ∈ {first} :: (throughF ++ viaV) :=
        List.mem_cons_of_mem _ (List.mem_append.mpr (Or.inr (List.mem_of_mem_drop right)))
      exact ⟨(path_V.member hit).1.1,path_V.connected hit⟩
  · have hit : Reach (Edge GPrime 40) {first} T :=
      route.reach.mono fun u v e => ⟨e.1.1.1,e.2.1.1.1,e.2.2⟩
    obtain rfl := List.mem_singleton.mp last
    exact ⟨prime_C,hit.trans (LastFour.connected (by decide) (by decide))⟩


theorem component_three :
    ∃ sites : List Point, sites.length = 162898 ∧ sites.Nodup ∧
      ∀ z ∈ sites, GPrime z ∧ Reach (Edge GPrime 40) {first} z := by
  refine ⟨_, ?_, ?_, common_members⟩
  · rw [List.length_append, List.length_cons, route.count, show more.length = 42 by rfl]
  · have all := together
    rw [← List.append_assoc] at all
    exact (List.nodup_append.mp all).1

theorem component :
    ∃ sites : List Point, sites.length = 162901 ∧ sites.Nodup ∧
      ∀ z ∈ sites, GPrime z ∧ Reach (Edge GPrime 40) {first} z := by
  refine ⟨_, ?_, together, ?_⟩
  · rw [List.length_append, List.length_cons, route.count,
      show (more ++ viaD.drop 28).length = 45 by rfl]
  · intro z mem
    rw [← List.append_assoc] at mem
    rcases List.mem_append.mp mem with first | last
    · exact common_members z first
    · have hit : z ∈ {first} :: (throughF ++ viaD) :=
        List.mem_cons_of_mem _ (List.mem_append.mpr (Or.inr (List.mem_of_mem_drop last)))
      exact ⟨(path_D.member hit).1.1,path_D.connected hit⟩

theorem larger_cap {{bound : Nat}} (h : Background.ComponentBound GPrime 40 bound) :
    162901 ≤ bound := by
  obtain ⟨sites, size, distinct, connected⟩ := component
  obtain ⟨all, small, covers⟩ := h {first} route.first.1.1
  rw [← size]
  exact Nat.le_trans (size_le_of_cover distinct fun z hz => covers z (connected z hz).2) small

"""
    return checked(
        text,
        (
            "below_F",
            "small_F",
            "small_T",
            "path_D",
            "span_D",
            "four",
            "four_at_D",
            "simple_U",
            "avoids_U",
            "steps_U",
            "simple_V",
            "avoids_V",
            "steps_V",
            "simple_D",
            "avoids_D",
            "steps_D",
            "together",
            "component_three",
            "component",
            "larger_cap",
        ),
    )


def in_slice(route):
    """Check every landing against the left boundary of the final slice."""
    blocks = (len(route.points) - 2) // JUMPS_PER_PIECE + 1
    ids = range(blocks)
    pieces = "\n".join(
        f"private theorem right{i} : Slice63.Stays xs{i} := accepted rfl" for i in ids
    )
    joined = balanced(
        [f"right{i}" for i in ids], lambda a, b: f"(Slice63.stays_append.mpr ⟨{a}, {b}⟩)"
    )
    text = f"""import FinalCount
import TileOp.Slice63

namespace TileOp.PaperRoute
open Radial LastFour LastMetre LastThree Overgraph.Radius
set_option maxRecDepth 4096
set_option maxHeartbeats 2000000

private def onRight (z : Point) : Bool := decide (Slice63.left ≤ z.1)

private theorem accepted {{xs : List Point}} (yes : xs.all onRight = true) :
    Slice63.Stays xs :=
  fun z mem => of_decide_eq_true (List.all_eq_true.mp yes z mem)

{pieces}

theorem stays : Slice63.Stays landings :=
  {joined}

theorem stays_F : Slice63.Stays throughF := by
  have yes := stays
  rw [prefix_F] at yes
  exact (Slice63.stays_append.mp yes).1

theorem stays_U : Slice63.Stays (throughF ++ viaU) :=
  Slice63.stays_append.mpr ⟨stays_F, Slice63.U_stays⟩

theorem stays_V : Slice63.Stays (throughF ++ viaV) :=
  Slice63.stays_append.mpr ⟨stays_F, Slice63.V_stays⟩

theorem stays_D : Slice63.Stays (throughF ++ viaD) :=
  Slice63.stays_append.mpr ⟨stays_F, Slice63.D_stays⟩

"""
    names = ["stays", "stays_F", "stays_U", "stays_V", "stays_D"]
    for z in "TUVD":
        path = "route" if z == "T" else f"path_{z}"
        proof = "stays" if z == "T" else f"stays_{z}"
        names.append(f"slice_{z}")
        text += f"""theorem slice_{z} : Slice63.Reached {z} :=
  Slice63.reached_of_walk {path} (Slice63.stays_cons.mpr ⟨by decide, {proof}⟩)
    (by decide) (by decide)

"""
    text += """theorem slice_real (bound : Slice63.Wide (normSq T))
    {R : Bound} (gap : Gap 40 855000001 R) :
    (∃ z, Slice63.Ends R z) ↔ Le R (sum (normSq T) 40) :=
  Slice63.sharp bound slice_T gap

theorem slice_integer (bound : Slice63.Wide (normSq T))
    {w : Nat} (gap : 12 < w) :
    (Crosses Slice63.Prime 40 855000001 (855000001 + (w:Int)) ↔ w ≤ 184847) ∧
    (Slice63.Without (855000001 + (w:Int)) ↔ w ≤ 184847) ∧
    (Crosses Slice63.Outside 40 855000001 (855000001 + (w:Int)) ↔ w ≤ 184847) :=
  Slice63.widths bound slice_T gap

theorem slice_bypass (bound : Slice63.Residual (normSq D))
    {R : Bound} (gap : Gap 40 855000001 R) :
    Slice63.Bypass R ↔ Le R (sum (normSq U) 40) :=
  Slice63.sharp_bypass bound slice_T gap

theorem slice_finishes (bound : Slice63.Residual (normSq D))
    {w : Nat} (high : 184845 < w) {q : Point} :
    Slice63.Ends (ratio (855000001+(w:Int)) 1) q ↔ Listed q ∧ w ≤ 184847 :=
  Slice63.integer bound slice_T high

"""
    return checked(text, [*names, "slice_real", "slice_integer", "slice_bypass", "slice_finishes"])
