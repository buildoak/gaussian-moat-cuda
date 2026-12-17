import TileOp.Tips

/-!
# Can the radius tell the two impalas apart?

On *each* sufficiently far out circle in an interval, there is a
prime of either kind within three units. We ask only for a path to a
given prime, an upper bound on all possible destinations, and a second
walk ending beyond that bound. The second walk can start anywhere.
-/

namespace TileOp.Radii

open Radial Overgraph FromOne

set_option Elab.async false

variable {r : Int} {a b u v : Point} {n : Nat} {xs : List Point}

def Near (r : Int) (p : Point) : Prop :=
  GPrime p ∧ r ^ 2 ≤ normSq p ∧ normSq p ≤ (r+6)^2

/-- A walk which starts no farther out than r+6 and ends at least
    r from zero has a landing in the closed band. The two pieces
    before and after the landing may be empty. -/
theorem touch (hr : 0 ≤ r) (p : GPrime a) (path : Reach (Edge GPrime 36) a b)
    (start : normSq a ≤ (r+6)^2) (finish : r^2 ≤ normSq b) :
    ∃ z, Near r z ∧ Reach (Edge GPrime 36) a z ∧ Reach (Edge GPrime 36) z b := by
  induction path with
  | refl => exact ⟨a, ⟨p, finish, start⟩, .refl, .refl⟩
  | @step x y pre jump ih =>
    by_cases h : r^2 ≤ normSq x
    · obtain ⟨z, ring, left, right⟩ := ih h
      exact ⟨z, ring, left, right.step jump⟩
    · have upper := (inner36 hr).mp <|
        (triangle x y).mono (normSq_nonneg x) (distSq_nonneg x y)
          (Int.le_refl _) (by omega) jump.2.2.2
      exact ⟨y, ⟨jump.2.1, finish, upper⟩, pre.step jump, .refl⟩

def Both (r : Int) : Prop :=
  ∃ x y, Near r x ∧ Near r y ∧ SeedReach GPrime 36 x ∧ ¬SeedReach GPrime 36 y ∧
    ¬ Reach (Edge GPrime 36) x y

theorem both (hr : 1 ≤ r) (arrive : SeedReach GPrime 36 a) (far : r^2 ≤ normSq a)
    (p : GPrime u) (walk : Reach (Edge GPrime 36) u v)
    (close : normSq u ≤ (r+6)^2) (out : r^2 ≤ normSq v)
    (cannot : ¬ SeedReach GPrime 36 v) : Both r := by
  have small : normSq (1,1) ≤ (r+6)^2 :=
    Int.le_trans (by decide : normSq (1,1) ≤ (7 : Int)^2) (sq_mono (by decide) (by omega))
  obtain ⟨x, here, before, _⟩ := touch (by omega) prime_one_add_i arrive small far
  obtain ⟨y, there, _, after⟩ := touch (by omega) p walk close out
  have trapped : ¬SeedReach GPrime 36 y := fun h => cannot (h.trans after)
  exact ⟨x, y, here, there, before, trapped, fun h => trapped (before.trans h)⟩

/-- A width-W crossing ending past the record from 1+i gives W-6
    consecutive bands in the example. No primality test, search
    program or assertion of maximal width is needed here. -/
theorem interval {t R : Int}
    (arrive : SeedReach GPrime 36 tip36)
    (cap : Tips.Ceiling 36 (normSq tip36))
    (route : Walk.Checked 36 t R u n xs v)
    (beginning : normSq u ≤ (t+6)^2) (past : normSq tip36 < normSq v)
    (positive : 1 ≤ t) (low : t ≤ r) (high : r ≤ 66869527) :
    Both r := by
  have le : r^2 ≤ normSq tip36 :=
    Int.le_trans (sq_mono (by omega) high) (by decide)
  apply both (by omega) arrive le route.first.1.1
    (route.reach.mono (fun _ _ e => ⟨e.1.1.1, e.2.1.1.1, e.2.2⟩))
    (Int.le_trans beginning (sq_mono (by omega) (by omega))) (by omega)
  exact fun h => Int.not_le.mpr past (cap.seed _ h)

theorem guest (arrive : SeedReach GPrime 36 tip36)
    (cap : Tips.Ceiling 36 (normSq tip36))
    (route : Walk.Checked 36 66607390 66869534
      (12421548,65438905) n xs (12460245,65698378)) :
    66869527 - 66607390 + (1:Int) = 262138 ∧
    ∀ t : Int, 66607390 ≤ t → t ≤ 66869527 → Both t :=
  ⟨by decide, fun _ lo hi => interval arrive cap route (by decide) (by decide)
    (by decide) lo hi⟩

end TileOp.Radii
