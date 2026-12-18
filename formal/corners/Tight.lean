import Fence
import Confined

/-!
# How much space do we need?

Use the checked narrow walk and the independent two-line argument.
The comparison holds for every vertical cut in the canonical octant.
-/

namespace TileOp.Thin
open Radial

private theorem wider {x y : Int} (h : x ≤ y)
    (yes : Crosses (Oct (fun p => GPrime p ∧ p.1 ≤ x)) 40 60000000 60032768) :
    Crosses (Oct (fun p => GPrime p ∧ p.1 ≤ y)) 40 60000000 60032768 := by
  have keep {p : Point}
      (ok : Ring (Oct (fun p => GPrime p ∧ p.1 ≤ x)) 60000000 60032768 p) :
      Ring (Oct (fun p => GPrime p ∧ p.1 ≤ y)) 60000000 60032768 p :=
    ⟨⟨⟨ok.1.1.1,Int.le_trans ok.1.1.2 h⟩,ok.1.2⟩,ok.2⟩
  obtain ⟨p,q,start,finish,path⟩ := yes
  exact ⟨p,q,⟨keep start.1,start.2⟩,⟨keep finish.1,finish.2⟩,
    path.mono fun _ _ e => ⟨keep e.1,keep e.2.1,e.2.2⟩⟩

theorem threshold (x : Int) :
    Crosses (Oct (fun p => GPrime p ∧ p.1 ≤ x)) 40 60000000 60032768 ↔ 450 ≤ x := by
  constructor
  · intro yes
    apply Classical.byContradiction
    intro lt
    exact no449 (wider (by omega) yes)
  · exact fun h => wider h PaperRoute.limited

/-- We can locate these three points on this walk just by reading it.
    We can also find out that they have to occur without reading it. -/
theorem three : Through ((269,60000006)::PaperRoute.landings) :=
  forced PaperRoute.route PaperRoute.stays (by decide) (by decide)

end TileOp.Thin
