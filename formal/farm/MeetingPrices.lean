import SmallMeeting

/-!
# Price each possible meeting place separately

Keep the two rectangles of §3.4.1 fixed. Work in squared distances.
To check a proposed price for every dot we need two things.

* Show a way to get there. Going down the page, I can jump to a
  later row at the price on my row. The next price is no larger.
* Look at every possible jump. The price upon landing never exceeds
  the larger of the old price and the squared length of the jump.

The first check is an upper bound. The second goes the other way,
and applies to walks of arbitrary length.
-/

namespace TileOp.SmallMeeting.Price
open Radial

abbrev Page := List (Point × Int)

def road (first : Point) : Page → Bool
  | [] => true
  | r::rs => (decide (r.1 = first) || rs.any fun t =>
      decide (t.2 ≤ r.2 ∧ t.1 ≠ r.1 ∧ distSq t.1 r.1 ≤ r.2)) && road first rs

def cap (rs : Page) :=
  ∀ t ∈ rs, ∀ r ∈ rs, r.2 ≤ max t.2 (distSq t.1 r.1)

variable {V : Point → Prop} {first : Point} {rs : Page} {K : Int} {r : Point × Int}

private theorem way (ok : road first rs = true) (inside : ∀ t ∈ rs, V t.1)
    (row : r ∈ rs) (le : r.2 ≤ K) : Reach (Edge V K) first r.1 := by
  induction rs generalizing r with
  | nil => simp at row
  | cons h tail ih =>
    simp only [road, Bool.and_eq_true, Bool.or_eq_true, List.any_eq_true, decide_eq_true_eq] at ok
    have sub : ∀ t ∈ tail, V t.1 := fun t ht => inside t (List.mem_cons.mpr (.inr ht))
    rcases List.mem_cons.mp row with eq | later
    · subst r
      rcases ok.1 with target | ⟨t,ht,smaller,ne,jump⟩
      · rw [target]
        exact .refl
      · exact (ih ok.2 sub ht (Int.le_trans smaller le)).step
          ⟨sub t ht,inside h (by simp),ne,Int.le_trans jump le⟩
    · exact ih ok.2 sub later le

/-- A certificate for the entire minimax distance function from one point. -/
theorem exact_price (ok : road first rs = true) (limit : cap rs)
    (start : ∀ t ∈ rs, t.1 = first → t.2 = 0)
    (sites : ∀ x, x ∈ rs.map Prod.fst ↔ V x) (row : r ∈ rs) (nonneg : 0 ≤ K) :
    Reach (Edge V K) first r.1 ↔ r.2 ≤ K := by
  constructor
  · intro path
    suffices ∀ x, Reach (Edge V K) first x → ∀ y ∈ rs, y.1 = x → y.2 ≤ K from
      this _ path r row rfl
    intro x h
    induction h with
    | refl =>
      intro y hy e
      rw [start _ hy e]
      exact nonneg
    | @step a b _ e ih =>
      intro y hy eq
      obtain ⟨t,ht,et⟩ := List.mem_map.mp ((sites a).mpr e.1)
      have price := limit t ht y hy
      have small := ih t ht et
      rw [et,eq] at price
      have jump := e.2.2.2
      omega
  · exact way ok (fun t ht => (sites _).mp (List.mem_map.mpr ⟨t,ht,rfl⟩)) row

def west : Page :=
  [((8594,8659),26),((8594,8669),26),((8594,8661),26),((8600,8669),26),
   ((8597,8668),26),((8594,8665),26),((8596,8665),26),((8605,8668),26),
   ((8603,8668),26),((8602,8667),26),((8599,8666),26),((8600,8663),26),
   ((8605,8664),26),((8602,8663),26),((8606,8659),10),((8603,8658),10),
   ((8600,8657),2),(u,0)]

def east : Page :=
  [((8600,8657),16),((8610,8657),16),((8603,8658),16),((8608,8657),16),
   ((8610,8663),16),((8606,8659),16),((8600,8663),16),((8607,8662),16),
   ((8602,8663),16),((8605,8664),16),((8600,8669),10),((8603,8668),10),
   ((8602,8667),10),((8605,8668),10),(w,0)]

/-- Write in a row the common prime and the price on either side. -/
def table : List (Point × Int × Int) :=
  [((8600,8657), 2,16), ((8603,8658),10,16), ((8606,8659),10,16),
   ((8600,8663),26,16), ((8602,8663),26,16), ((8605,8664),26,16),
   ((8600,8669),26,10), ((8602,8667),26,10), ((8603,8668),26,10), ((8605,8668),26,10)]

private theorem inventory {s : List Point} (allSites : ∀ x, x ∈ s ↔ V x)
    (bothWays : (∀ x ∈ s, x ∈ rs.map Prod.fst) ∧ (∀ x ∈ rs.map Prod.fst, x ∈ s)) :
    ∀ x, x ∈ rs.map Prod.fst ↔ V x :=
  fun x => Iff.trans ⟨bothWays.2 x,bothWays.1 x⟩ (allSites x)

set_option maxHeartbeats 1200000

theorem left (nonneg : 0 ≤ K) (row : r ∈ west) :
    Reach (Edge A K) u r.1 ↔ r.2 ≤ K :=
  exact_price (by decide +kernel) (by unfold cap; decide +kernel) (by decide +kernel)
    (inventory left_iff (by decide +kernel)) row nonneg

theorem right (nonneg : 0 ≤ K) (row : r ∈ east) :
    Reach (Edge B K) w r.1 ↔ r.2 ≤ K :=
  exact_price (by decide +kernel) (by unfold cap; decide +kernel) (by decide +kernel)
    (inventory right_iff (by decide +kernel)) row nonneg

theorem ten :
    table.map Prod.fst = port1 ++ port2 ++ port3 ∧
    (table.map Prod.fst).Nodup ∧ (∀ x, x ∈ table.map Prod.fst ↔ strip x) := by
  refine ⟨by decide +kernel,by decide +kernel,?_⟩
  have bothWays : (∀ x ∈ shared, x ∈ table.map Prod.fst) ∧
      (∀ x ∈ table.map Prod.fst, x ∈ shared) := by decide +kernel
  exact fun x => Iff.trans ⟨bothWays.2 x,bothWays.1 x⟩ (shared_iff x)

theorem each {v : Point} {a b : Int} (row : (v,a,b) ∈ table) (nonneg : 0 ≤ K) :
    (Reach (Edge A K) u v ↔ a ≤ K) ∧ (Reach (Edge B K) v w ↔ b ≤ K) := by
  have lookups : ∀ t ∈ table, (t.1,t.2.1) ∈ west ∧ (t.1,t.2.2) ∈ east := by decide +kernel
  have h := lookups _ row
  exact ⟨left nonneg h.1, (Iff.intro (Reach.symm · (edge_symm B K))
      (Reach.symm · (edge_symm B K))).trans (right nonneg h.2)⟩

theorem prices : table.map (fun t => max t.2.1 t.2.2) = [16,16,16,26,26,26,26,26,26,26] := by
  decide +kernel

end TileOp.SmallMeeting.Price
