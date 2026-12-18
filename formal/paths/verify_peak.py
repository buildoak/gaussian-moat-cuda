# /// script
# requires-python = ">=3.9"
# dependencies = []
# ///
"""Stop three jumps before J and check the other two endings."""

from verify import JUMPS_PER_PIECE, literal, require
from verify_finishes import assemble, checked

F_INDEX = 184_309
F = (98_423_875, 849_525_428)
J = (98_423_873, 849_525_442)
VIA_J = [(98_423_873, 849_525_432), (98_423_870, 849_525_437), J]
VIA_L = [(98_423_880, 849_525_431), (98_423_884, 849_525_435), (98_423_887, 849_525_440)]
VIA_H = VIA_L[:2] + [(98_423_890, 849_525_433), (98_423_893, 849_525_438)]


def peak(route):
    """Use the checked prefix once for all three endings."""
    require(route.geometry == "40 855000001 855208013", "wrong annulus for J")
    require(route.points[F_INDEX:] == [F] + VIA_J, "wrong last three jumps to J")
    block, rem = divmod(F_INDEX, JUMPS_PER_PIECE)
    require(
        rem > 0 and block == (len(route.points) - 2) // JUMPS_PER_PIECE, "fork outside final piece"
    )
    stem, positions, moves, peel = assemble(block + 1)
    first = route.points[0]
    n = block * JUMPS_PER_PIECE + 1
    j, left, h = (literal(list(map(str, tail)), 3) for tail in (VIA_J, VIA_L, VIA_H))

    def state(points):
        full = inward = 0
        for (x, y), (a, b) in zip(points, points[1:]):
            full += (a - x) ** 2 + (b - y) ** 2 == 40
            inward += a * a + b * b < x * x + y * y
        return f"⟨{points[-1]}, {full}, {inward}⟩"

    start = f"⟨{first}, 0, 0⟩"
    middle = state(route.points[:n])
    prior = state(route.points[:F_INDEX])
    text = f"""import Count
import Steps
import FinalPiece
import TileOp.PeakPair
import TileOp.WalkSeparation

namespace TileOp.PaperRoute
open Radial Walk PeakCollar PeakPair Overgraph.Radius
set_option maxRecDepth 4096
set_option maxHeartbeats 2000000

theorem step3210 : landings[3209]? = some (98289106,849338855) := by decide +kernel

noncomputable def beforeLast : List Point := {stem}

theorem split_last : landings = beforeLast ++ xs{block} :=
  {peel}

noncomputable def priorF : List Point := beforeLast ++ xs{block}.take {rem - 1}

noncomputable def throughF : List Point := priorF ++ [F]

theorem to_F : Checked {route.geometry} {first} {F_INDEX} throughF F := by
  unfold throughF priorF
  rw [List.append_assoc]
  exact stop_in_tail route split_last (xs{block}.take {rem - 1}) F (xs{block}.drop {rem}) rfl rfl

theorem ending : landings = throughF ++ viaJ := by
  rw [split_last]
  unfold throughF priorF
  rw [List.append_assoc, List.append_assoc]
  exact congrArg (beforeLast ++ ·) (by rfl)

theorem literal_J : viaJ = {j} := rfl

theorem literal_L : viaL = {left} := rfl

theorem literal_H : viaH = {h} := rfl

theorem hit : OneJump.Reached J :=
  OneJump.reached_of_walk route (by decide) (by decide)

theorem fork : OneJump.Reached F :=
  OneJump.reached_of_walk to_F (by decide) (by decide)

theorem above_T : ¬ Forty.Wide (normSq LastFour.T) :=
  fun h => (by decide : ¬ normSq J ≤ normSq LastFour.T) (h J (PeakPair.retained hit))

theorem path_L : Checked {route.geometry} {first} 184312 (throughF ++ viaL) L :=
  to_F.append PeakPair.to_L

theorem span_L : Crosses GPrime 40 855000001 855208013 :=
  path_L.crossing (by decide) (by decide)

private theorem earlier : Indexed routeIndex 0 {n} ({first} :: beforeLast) :=
  indexed_cons.mpr ⟨rfl, {positions}⟩

private theorem moves : Counts {start} beforeLast {middle} :=
  {moves}

private theorem almost : Indexed routeIndex 0 {F_INDEX} ({first} :: priorF) := by
  unfold priorF
  rw [← List.cons_append]
  exact earlier.append rfl

private theorem prefix_moves : Counts {start} priorF {prior} :=
  moves.append rfl

theorem below_F : ∀ z ∈ {first} :: priorF, normSq z < normSq F :=
  fun _ mem => before_limit almost rfl mem

private theorem fit_end {{tail : List Point}}
    (small : ∀ z ∈ tail, normSq z ≤ 855208011 ^ 2) :
    ∀ z ∈ {first} :: (priorF ++ tail), normSq z ≤ 855208011 ^ 2 := by
  rw [← List.cons_append]
  intro z hz
  rcases List.mem_append.mp hz with old | last
  · exact Int.le_trans (Int.le_of_lt (below_F z old)) (by decide)
  · exact small z last

theorem small_F : Checked 40 855000001 855208011 {first} 184309 throughF F := by
  refine LastThree.narrow to_F ?_
  unfold throughF
  exact fit_end (by decide +kernel)

theorem small_J : Checked 40 855000001 855208011 {first} 184312 landings J := by
  refine LastThree.narrow route ?_
  rw [ending]
  unfold throughF
  rw [List.append_assoc]
  exact fit_end (by decide +kernel)

theorem path_H : Checked 40 855000001 855208011 {first} 184313 (throughF ++ viaH) H :=
  small_F.append PeakPair.to_H_small

theorem span_H : Crosses GPrime 40 855000001 855208011 :=
  path_H.crossing (by decide) (by decide)

theorem three :
    OneJump.Ends (ratio 855208011 1) J ∧ OneJump.Ends (ratio 855208011 1) L ∧
    OneJump.Ends (ratio 855208011 1) H :=
  PeakPair.three_at_integer small_F small_J (by unfold OneJump.Start; decide)

theorem three_at_H :
    OneJump.Ends (sum (normSq H) 40) J ∧ OneJump.Ends (sum (normSq H) 40) L ∧
    OneJump.Ends (sum (normSq H) 40) H :=
  PeakPair.three_at_H_walks small_F small_J (by unfold OneJump.Start; decide)

"""
    for name, tail in zip("LH", (VIA_L, VIA_H)):
        finish = state(route.points[: F_INDEX + 1] + tail)
        text += f"""theorem simple_{name} : ({first} :: (throughF ++ via{name})).Nodup := by
  unfold throughF
  rw [List.append_assoc, ← List.cons_append]
  exact fresh_end almost rfl (by decide +kernel)

theorem steps_{name} : Counts {start} (throughF ++ via{name}) {finish} := by
  unfold throughF
  rw [List.append_assoc]
  exact prefix_moves.append rfl

"""
    text += f"""-- L and H share their first two landings after F. Count those only once.
theorem together : (({first} :: landings) ++ (viaL ++ viaH.drop 2)).Nodup := by
  rw [ending]
  unfold throughF
  rw [List.append_assoc, ← List.cons_append, List.append_assoc]
  exact fresh_end almost rfl (by decide +kernel)

theorem component :
    ∃ sites : List Point, sites.length = 184318 ∧ sites.Nodup ∧
      ∀ z ∈ sites, GPrime z ∧ Reach (Edge GPrime 40) {first} z := by
  refine ⟨_, ?_, together, ?_⟩
  · rw [List.length_append, List.length_cons, route.count, show (viaL ++ viaH.drop 2).length = 5 by rfl]
  · intro z mem
    rcases List.mem_append.mp mem with old | new
    · exact ⟨(route.member old).1.1,route.connected old⟩
    rcases List.mem_append.mp new with left | right
    · have memL : z ∈ {first} :: (throughF ++ viaL) :=
        List.mem_cons_of_mem _ (List.mem_append.mpr (Or.inr left))
      exact ⟨(path_L.member memL).1.1,path_L.connected memL⟩
    · have memH : z ∈ {first} :: (throughF ++ viaH) :=
        List.mem_cons_of_mem _ (List.mem_append.mpr (Or.inr (List.mem_of_mem_drop right)))
      exact ⟨(path_H.member memH).1.1,path_H.connected memH⟩

theorem larger_cap {{bound : Nat}} (h : Background.ComponentBound GPrime 40 bound) :
    184318 ≤ bound := by
  obtain ⟨sites, size, distinct, connected⟩ := component
  obtain ⟨all, small, covers⟩ := h {first} route.first.1.1
  rw [← size]
  exact Nat.le_trans (size_le_of_cover distinct fun z hz => covers z (connected z hz).2) small

theorem integer_finishes (bound : PeakPair.Residual (normSq H))
    {{w : Nat}} (high : 208010 < w) {{q : Point}} :
    OneJump.Ends (ratio (855000001+(w:Int)) 1) q ↔ (q = J ∨ q = L) ∧ w ≤ 208012 :=
  PeakPair.integer bound hit fork high

theorem real_finishes (bound : PeakPair.Residual (normSq H)) (z : Point) :
    (OneJump.Ends (sum (normSq L) 40) z ↔ z = J ∨ z = L) ∧
    (OneJump.Ends (sum (normSq J) 40) z ↔ z = J) :=
  PeakPair.closed_endpoints bound hit z

theorem classes (bound : PeakPair.Residual (normSq H))
    {{w : Nat}} (high : 208010 < w) {{q : Point}} :
    (∃ z, LastThree.FullEnd (ratio (855000001+(w:Int)) 1) z ∧ fold z = q) ↔
      (q = J ∨ q = L) ∧ w ≤ 208012 :=
  PeakPair.classes bound hit high

theorem shifted {{K : Int}} (hk : MovingCollar.Range K) :
    Crosses GPrime K base (limit K) :=
  PeakCollar.span route (by decide) hk

theorem shifted_maximum (bound : Forty.Wide (normSq J)) {{K : Int}} (hk : MovingCollar.Range K) :
    Crosses GPrime K base (limit K) ∧ ∀ R, Crosses GPrime K base R → R ≤ limit K :=
  PeakCollar.maximum bound route (by decide) hk

theorem shifted_far (bound : Forty.Wide (normSq J)) {{K : Int}} (hk : MovingCollar.Range K) :
    Crosses GPrime K base far ↔ 48 ≤ K :=
  PeakCollar.far_iff bound route (by decide) hk

theorem shifted_flip (bound : Forty.Wide (normSq J)) :
    Edge (Ring GPrime base far) 47 = Edge (Ring GPrime base far) 48 ∧
      ¬ Crosses GPrime 47 base far ∧ Crosses GPrime 48 base far ∧
      Checked 48 base far {first} 184312 landings J :=
  PeakCollar.flip bound route (by decide)

theorem shifted_finishes (bound : PeakPair.Residual (normSq H))
    {{K : Int}} (hk : MovingCollar.Range K) {{q : Point}} :
    MovingCollar.End K base far q ↔ q = J ∧ 48 ≤ K :=
  PeakPair.shifted bound route (by decide) hk

theorem shifted_classes (bound : PeakPair.Residual (normSq H))
    {{K : Int}} (hk : MovingCollar.Range K) {{q : Point}} :
    (∃ z, Overgraph.Arrived GPrime K base far z ∧ SqrtSumLE (far^2) (normSq z) K ∧ fold z = q) ↔
      q = J ∧ 48 ≤ K :=
  PeakPair.shifted_classes bound route (by decide) hk

"""
    return checked(
        text,
        (
            "step3210",
            "split_last",
            "to_F",
            "ending",
            "literal_J",
            "literal_L",
            "literal_H",
            "hit",
            "fork",
            "above_T",
            "path_L",
            "span_L",
            "below_F",
            "small_F",
            "small_J",
            "path_H",
            "span_H",
            "three",
            "three_at_H",
            "simple_L",
            "steps_L",
            "simple_H",
            "steps_H",
            "together",
            "component",
            "larger_cap",
            "integer_finishes",
            "real_finishes",
            "classes",
            "shifted",
            "shifted_maximum",
            "shifted_far",
            "shifted_flip",
            "shifted_finishes",
            "shifted_classes",
        ),
    )
