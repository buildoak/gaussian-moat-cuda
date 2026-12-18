import FarmPorts

/-!
# One jump in two strips of tile T

The south-west corner is easy to miss. Site 34 is two units left
and three below the proper square. On the left it is first. On the bottom
the first site is 58, a single jump away.
-/

namespace TileOp.Farm
open Radial
set_option Elab.async false
set_option maxRecDepth 8192

private def southWest (i : Nat) := decide (x i < 19999744 ∧ y i < 70206976)

set_option maxHeartbeats 10000000 in
private theorem southWest_ids : (List.range 2506).filter southWest = [34] := by
  decide +kernel

theorem south_west (h : Sites) (p : Point) :
    inside p ∧ p.1 < 19999744 ∧ p.2 < 70206976 ↔ p = point 34 := by
  constructor
  · rintro ⟨hp,hx,hy⟩
    obtain ⟨i,hi,rfl⟩ := (h p).mp hp
    have hit : southWest i = true := by
      simp only [point] at hx hy
      rw [southWest,decide_eq_true_eq]
      omega
    have mem := List.mem_filter.mpr ⟨List.mem_range.mpr hi,hit⟩
    rw [southWest_ids,List.mem_singleton] at mem
    exact congrArg point mem
  · rintro rfl
    exact ⟨(h _).mpr ⟨34,by decide,rfl⟩,by decide +kernel⟩

/-- The same jump belongs to both strips. Both first slots carry label 12
    at byte offsets 4 and 47 in the captured letter. -/
theorem exterior_corner (h : Sites) :
    point 34 = (19999742,70206973) ∧ point 58 = (19999739,70206976) ∧
    ¬ shell.graph.proper tile (point 34) ∧
    port .bottom 34 = 1 ∧ port .left 34 = 1 ∧
    rep .bottom 1 = 58 ∧ rep .left 1 = 34 ∧
    distSq (point 34) (point 58) = 18 ∧
    Edge (strip .bottom) 36 (point 34) (point 58) ∧
    Edge (strip .left) 36 (point 34) (point 58) ∧
    label 34 = 12 ∧ label 58 = 12 ∧ wire[4]? = some 12 ∧ wire[47]? = some 12 := by
  have edge (f : Grid.Face) (a : port f 34 ≠ 0) (b : port f 58 ≠ 0) :
      Edge (strip f) 36 (point 34) (point 58) :=
    ⟨(members h f 34 (by decide)).1.mpr a,(members h f 58 (by decide)).1.mpr b,
      by decide +kernel⟩
  have out : ¬ shell.graph.proper tile (point 34) := by
    change ¬ Grid.Proper shell.S tile.col tile.row (x 34) (y 34)
    unfold Grid.Proper Grid.Band
    decide +kernel
  refine ⟨?_,?_,out,?_,?_,?_,?_,?_,edge _ ?_ ?_,edge _ ?_ ?_,?_⟩ <;> decide +kernel

end TileOp.Farm
