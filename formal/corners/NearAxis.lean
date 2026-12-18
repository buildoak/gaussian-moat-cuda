import TileOp.Walk

/-!
# How wide a road did this crossing need?

The coordinate list in `Walk.Checked` gives every landing but leaves out
the point of departure. Put that point back before asking for a bound.
We also keep, in order, just the points attaining the bound.
-/

namespace TileOp.NearAxis
open Radial Walk

variable {K ri ro w : Int} {p q : Point} {n : Nat} {xs a : List Point}

def Within (w : Int) (xs a : List Point) : Prop :=
  xs.all (fun z => decide (z.1 ≤ w)) = true ∧
  xs.filter (fun z => decide (z.1 = w)) = a

theorem Within.bound (h : Within w xs a) : ∀ z ∈ xs, z.1 ≤ w :=
  fun z hz => of_decide_eq_true (List.all_eq_true.mp h.1 z hz)

private theorem keeps (z : Point) (v : Ring (Oct GPrime) ri ro z) (l : z.1 ≤ w) :
    Ring (Oct (fun u => GPrime u ∧ u.1 ≤ w)) ri ro z :=
  ⟨⟨⟨v.1.1, l⟩, v.1.2⟩, v.2⟩

/-- Keep both endpoints and every intermediate jump inside the corridor. -/
theorem inside (h : Checked K ri ro p n xs q) (l : ∀ z ∈ p :: xs, z.1 ≤ w) :
    q.1 ≤ w ∧ Reach (Edge (Ring (Oct (fun u => GPrime u ∧ u.1 ≤ w)) ri ro) K) p q := by
  induction h with
  | stop => exact ⟨l _ List.mem_cons_self, .refl⟩
  | jump e _ ih =>
    obtain ⟨last, rest⟩ := ih (fun z hz => l z (List.mem_cons_of_mem _ hz))
    refine ⟨last, Reach.trans (Reach.single ?_) rest⟩
    exact ⟨keeps _ e.1 (l _ List.mem_cons_self),
      keeps _ e.2.1 (l _ (List.mem_cons_of_mem _ List.mem_cons_self)), e.2.2⟩

theorem crosses (h : Checked K ri ro p n xs q) (l : ∀ z ∈ p :: xs, z.1 ≤ w)
    (lo : SqrtSumLE (normSq p) (ri ^ 2) K)
    (hi : SqrtSumLE (ro ^ 2) (normSq q) K) :
    Crosses (Oct (fun u => GPrime u ∧ u.1 ≤ w)) K ri ro :=
  ⟨p, q, ⟨keeps _ h.first (l _ List.mem_cons_self), lo⟩,
    ⟨keeps _ h.last (inside h l).1, hi⟩, (inside h l).2⟩

end TileOp.NearAxis
