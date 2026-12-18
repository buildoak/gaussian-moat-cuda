import Best
import Boundary

/-!
# A finite question about the 386 intervals

The two final theorems show where the long walk and the calculation
on Tinsman's region enter. Neither is needed for exact_peak or move_outer.
-/

namespace TileOp.Enclosure
open Radial FromRim FromRim.Wide
set_option Elab.async false

theorem verified : Verified atlas := ⟨checked,test_windows⟩

/-- Sharp even if the impala leaves the original octant or either circle. -/
theorem exact_peak :
    (Other runner ∧ Reach (Edge GPrime 36) runner peak) ∧
    (∀ p q, Other p → Reach (Edge GPrime 36) p q →
      normSq q < 4395362597806417 ∨ q = (39411816,53311081)) ∧
    normSq peak = 4395362597806417 := by
  have high : normSq peak = 4395362597806417 := by decide
  refine ⟨⟨runner_up.1,from_runner⟩,?_,high⟩
  rintro p q ⟨here,gp,a,b⟩ walk
  rw [← high]
  exact limited verified here gp a b walk

/-- In any of the three collars, all starts in the list except P and Q
    fail even when the animal can roam the full plane. -/
theorem two_only {p : Point} (m : Here p) (hit : Reaches 36 66869534 p) :
    p = start ∨ p = Below.second := reserved verified m hit

/-- Keep the three inner circles in the paper. Move the outer circle.
    With only the 1,028 other primes to start on, the largest integer
    outer radius admitting a crossing is the same in all three cases. -/
theorem move_outer {r R : Int} (lo : 66294371 ≤ r) (hi : r ≤ 66294373)
    (past : 66297531 ≤ R) : Try r R ↔ R ≤ 66297536 := by
  refine ⟨?_, in_reach lo hi past⟩
  rintro ⟨p,q,eligible,_,touched,walk⟩
  have path : Reach (Edge GPrime 36) p q :=
    walk.mono fun _ _ h => ⟨h.1.1,h.2.1.1,h.2.2⟩
  have endpos := exact_peak.2.1 _ _ eligible path
  have limit : normSq q < (66297531 : Int)^2 := by
    rcases endpos with lt | eq
    · exact Int.lt_trans lt (by decide)
    · rw [eq]
      decide
  have last := (Overgraph.outer36 (by omega : 6 ≤ R)).mp touched.2
  apply Int.le_of_not_gt
  intro beyond
  exact Int.not_le.mpr limit (Int.le_trans
    (sq_mono (by decide) (by omega : (66297531 : Int) ≤ R-6)) last)

private theorem towards {p : Point} {r : Int} (m : Here p)
    (run : Below.Begins r p) : p = start ∨ p = Below.second := by
  obtain ⟨first,q,last,route⟩ := run
  exact two_only m ⟨first.1.1,q,last.2,route.mono
    (fun _ _ e => ⟨e.1.1,e.2.1.1,e.2.2⟩)⟩

/-- Among the primes in the intervals. Getting from P and Q to
    the outer collar takes a much longer walk. -/
theorem given_walk
    (yes : Below.Begins 66294372 start ∧ ¬ Below.Begins 66294372 Below.second ∧
      Below.Begins 66294373 start ∧ Below.Begins 66294373 Below.second) :
    (∀ p, Here p → ¬ Below.Begins 66294371 p) ∧
    (∀ p, Here p → (Below.Begins 66294372 p ↔ p = start)) ∧
    (∀ p, Here p → (Below.Begins 66294373 p ↔ p = start ∨ p = Below.second)) := by
  obtain ⟨a,no,c,d⟩ := yes
  refine ⟨?_,?_,?_⟩
  · intro p h hit
    have hi := (Overgraph.inner36 (by decide)).mp hit.1.2
    rcases towards h hit with rfl | rfl
    · exact (by decide : ¬ normSq start ≤ (66294371 + (6 : Int))^2) hi
    · exact (by decide : ¬ normSq Below.second ≤ (66294371 + (6 : Int))^2) hi
  · intro p h
    exact ⟨fun hit => (towards h hit).resolve_right (fun eq => no (eq ▸ hit)),
      fun eq => eq.symm ▸ a⟩
  · intro p h
    refine ⟨towards h,?_⟩
    rintro (rfl | rfl)
    · exact c
    · exact d

/-- To pass to the question about the entire annulus, we must still
    check the separation by the deposited line and the inclusion of
    every relevant site on its outside. -/
theorem given_intervals {I : Point → Prop} (inc : Includes I) :
    Below.Extra I (Green atlas) :=
  supply verified inc

end TileOp.Enclosure
