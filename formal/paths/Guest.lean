import Crossing
import TileOp.WalkExtension
import TileOp.WalkSeparation

/-!
# How far can the same guest finish?

Keep every dot. Where can we put the outer circle and still reach
its collar? The calculation below concerns one fixed last point.
Another route may reach farther.
-/

namespace TileOp.PaperRoute
open Radial Walk

theorem guest_gap :
    normSq (12460245,65698378) = 4471534577290909 ∧
    66869534^2 - normSq (12460245,65698378) = 86247 ∧
    normSq (12460245,65698378) - normSq (58086090,33129139) = 874921488 ∧
    66869528^2 - normSq (58086090,33129139) = 72573363 := by decide

/-- This is a collar test for the last dot, with no assumption on other walks. -/
theorem guest_last {w : Nat} :
    SqrtSumLE ((66607390+(w:Int))^2) (normSq (12460245,65698378)) 36 ↔ w ≤ 262149 := by
  constructor
  · intro fit
    apply Nat.le_of_not_gt
    intro gt
    exact (by decide : ¬ SqrtSumLE (66869540^2) (normSq (12460245,65698378)) 36)
      (fit.mono (normSq_nonneg _) (by decide)
        (sq_mono (by decide) (by omega)) (Int.le_refl _) (Int.le_refl _))
  · intro le
    exact (by decide : SqrtSumLE (66869539^2) (normSq (12460245,65698378)) 36).mono
      (normSq_nonneg _) (by decide)
      (sq_mono (by omega) (by omega)) (Int.le_refl _) (Int.le_refl _)

theorem guest_same {w : Nat} (base : 262144 ≤ w) :
    Checked 36 66607390 (66607390+(w:Int)) (12421548,65438905) 280809 landings
      (12460245,65698378) :=
  route.widen (sq_mono (by decide) (by omega))

theorem guest_five : Crosses GPrime 36 66607390 66869539 :=
  (guest_same (w := 262149) (by decide)).crossing (by decide) (by decide)

theorem guest_through {w : Nat} (gap : 12 < w) (le : w ≤ 262149) :
    Crosses GPrime 36 66607390 (66607390+(w:Int)) := by
  refine crossing_narrow (by decide) (by decide) (by omega) ?_ (by omega) guest_five
  exact Int.lt_of_lt_of_le (by decide : (36 : Int) < 13^2)
    (sq_mono (by decide) (by omega))

/-- A starting point from which we could reach any dot could also reach
    the final one. The upper bound on reach from the seed is a hypothesis. -/
theorem guest_under_reported (upper : Reported36Upper) :
    Detached 36 (12421548,65438905) landings := by
  apply route.of_one_unreachable (by decide) List.mem_cons_self
  intro start
  have last := (route.seed_iff_end List.mem_cons_self).mp start
  exact (by decide : ¬ normSq (12460245,65698378) ≤ normSq (58086090,33129139)) (upper _ last)

#check guest_gap
#print axioms guest_gap
#check guest_last
#print axioms guest_last
#check guest_same
#print axioms guest_same
#check guest_five
#print axioms guest_five
#check guest_through
#print axioms guest_through
#check guest_under_reported
#print axioms guest_under_reported
end TileOp.PaperRoute
