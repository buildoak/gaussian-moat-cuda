import Road
import Turn
import Pebble

/-!
# We are on the imaginary axis. What can we reach?

The first 1,604 jumps need no extra allowance. We have to pay for
the very last one. To rule out any cheaper solution we only have
to look at the small island.
-/

namespace TileOp.PaperRoute
open Walk Radial Island.Pebble

set_option Elab.async false

theorem from_mirror :
    Checked 36 66869528 66935064 (0,66903163) 1604
      (meetList ++ leaveList) (1479,66900094) :=
  meetRoad.append leaveRoad

theorem last_jump :
    distSq (1479,66900094) (1473,66900092) = 40 ∧
    Edge GPrime 40 (1479,66900094) (1473,66900092) :=
  ⟨by decide,entry⟩

/-- Try landing on the square four places to the left first. -/
theorem almost :
    distSq (1479,66900094) (1475,66900094) = 16 ∧
    distSq (1475,66900094) (1473,66900092) = 8 ∧
    normSq (1475,66900094) = 66288109 * 67517729 ∧
    ¬ GPrime (1475,66900094) := by
  refine ⟨by decide,by decide,by decide,?_⟩
  have m : (1475,66900094) ∈ disks :=
    mem_disks.mpr ⟨(1473,66900092),by decide,by decide⟩
  rw [landings m]
  decide

variable {p q z : Point} {K L : Int}

private theorem allow (a : Reach (Edge GPrime L) p q) (h : L ≤ K) :
    Reach (Edge GPrime K) p q :=
  a.mono fun _ _ e => ⟨e.1,e.2.1,e.2.2.1,Int.le_trans e.2.2.2 h⟩

/-- One threshold for every pair of points on the two islands. -/
theorem price (here : Reach (Edge GPrime 36) p (1479,66900094)) (there : z ∈ sites) :
    Reach (Edge GPrime K) p z ↔ 40 ≤ K := by
  constructor
  · have outside : p ∉ sites := fun mem =>
      barrier (K:=36) (by decide) (by decide) mem (here.symm (edge_symm _ _))
    intro possible
    exact Int.not_lt.mp fun small => barrier small outside there possible
  · intro enough
    have route := (allow here (by decide : (36 : Int) ≤ 40)).step entry
    have rest := (exactly z).mpr there
    exact allow (route.trans (allow rest (by decide))) enough

theorem mirror_price (K : Int) :
    Reach (Edge GPrime K) (0,66903163) (1473,66900092) ↔ 40 ≤ K :=
  price from_mirror.in_plane (by decide)

end TileOp.PaperRoute
