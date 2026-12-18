import Last
import Meeting
import TileOp.Threshold

/-!
# Who said we had to go to the mirror?

A way of finding the last jump and a way of getting there.
They share the last 387 ordinary jumps. The first one makes
a round trip of 2,805 jumps back to a prime on our original walk.
-/

namespace TileOp.PaperRoute
open Walk Radial Island.Pebble

set_option Elab.async false

theorem mirror :
    Checked 36 66869528 66935064 (40589,66869520) 43623
      (toForkList ++ ys) (0,66903163) :=
  toFork.append branch

theorem all_the_way :
    Checked 36 66869528 66935064 (40589,66869520) 45227
      ((toForkList ++ ys) ++ (meetList ++ leaveList)) (1479,66900094) :=
  mirror.append from_mirror

theorem on_the_way :
    Checked 36 66869528 66935064 (40589,66869520) 42422
      (getOffList ++ leaveList) (1479,66900094) :=
  getOff.append leaveRoad

theorem saving :
    ((toForkList ++ ys) ++ (meetList ++ leaveList)).length =
      (getOffList ++ leaveList).length + 2805 := by
  rw [all_the_way.count,on_the_way.count]

/-- No bound on the number of jumps or on where the impala may go. -/
theorem first_connection (K : Int) :
    Reach (Edge GPrime K) (40589,66869520) (1473,66900092) ↔ 40 ≤ K :=
  price on_the_way.in_plane (by decide)

/-- The same statement at all the other primes in the two components. -/
theorem two_islands {p q : Point} (K : Int)
    (here : Reach (Edge GPrime 36) (40589,66869520) p)
    (there : Reach (Edge GPrime 36) (1473,66900092) q) :
    Reach (Edge GPrime K) p q ↔ 40 ≤ K :=
  price ((here.symm (edge_symm _ _)).trans on_the_way.in_plane) ((exactly q).mp there)

/-- The first increase of the large component, even if we do not
    specify which prime the impala is trying to reach. -/
theorem new_ground (K : Int) :
    (∃ z, Reach (Edge GPrime K) (40589,66869520) z ∧
          ¬ Reach (Edge GPrime 36) (40589,66869520) z) ↔ 40 ≤ K := by
  constructor
  · rintro ⟨z,found,old⟩
    apply Int.not_lt.mp
    intro small
    have at39 : Reach (Edge GPrime 39) (40589,66869520) z :=
      found.mono fun _ _ e => ⟨e.1,e.2.1,e.2.2.1,Int.le_trans e.2.2.2 (by omega)⟩
    exact old ((Threshold.k36 (by decide) (by decide) _ _).mp at39)
  · exact fun budget => ⟨_,(first_connection K).mpr budget,separate (by decide)⟩

end TileOp.PaperRoute
