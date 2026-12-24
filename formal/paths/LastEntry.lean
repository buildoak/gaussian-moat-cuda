import TileOp.FourCut
import TileOp.Barrier

/-!
# May the walk leave the annulus?

In §7.5 the hypothetical connecting walk is free to leave the annulus.
Stop at its first visit to the outer collar. Keep only the part since its
last entry, which may have started at a different prime of the inner collar.
The proof below works for any set of lattice points, before folding.
-/

namespace TileOp.LastEntry
open Radial

variable {P : Point → Prop} {K r R : Int} {p q : Point}

/-- Suppose there is no crossing. An unrestricted walk from an inner start
    remains below the outer collar. Whenever it comes back from below the
    inner circle we begin keeping the path again, with a new starting point. -/
theorem from_collar (hk : 0 ≤ K) (no : ¬ Crosses P K r R)
    (start : Inner P K r R p) (path : Reach (Edge P K) p q) :
    ¬ SqrtSumLE (R ^ 2) (normSq q) K := by
  have initial : ¬ SqrtSumLE (R ^ 2) (normSq p) K :=
    fun h => no ⟨p, p, start, ⟨start.1, h⟩, .refl⟩
  have keep : (¬ SqrtSumLE (R ^ 2) (normSq q) K) ∧
      (normSq q < r ^ 2 ∨ (Ring P r R q ∧
        ∃ x, Inner P K r R x ∧ Reach (Edge (Ring P r R) K) x q)) := by
    induction path with
    | refl => exact ⟨initial, .inr ⟨start.1, p, start, .refl⟩⟩
    | @step u v _ jump ih =>
      by_cases below : normSq v < r ^ 2
      · have le := Int.le_trans (Int.le_of_lt below) start.1.2.1
        exact ⟨fun h => initial (h.mono (normSq_nonneg _) hk (Int.le_refl _) le
          (Int.le_refl _)), .inl below⟩
      have atV : Ring P r R v :=
        ⟨jump.2.1, by omega, Int.le_of_lt (landing_before_outer ih.1 jump.2.2.2)⟩
      have kept : ∃ x, Inner P K r R x ∧ Reach (Edge (Ring P r R) K) x v := by
        rcases ih.2 with inside | ⟨atU, x, hx, walk⟩
        · have h := jump.2.2.2
          rw [distSq_symm] at h
          exact ⟨v, inner_of_witness atV inside h, .refl⟩
        · exact ⟨x, hx, walk.step ⟨atU, atV, jump.2.2⟩⟩
      refine ⟨?_, .inr ⟨atV, kept⟩⟩
      intro far
      obtain ⟨x, hx, walk⟩ := kept
      exact no ⟨x, v, hx, ⟨atV, far⟩, walk⟩
  exact keep.1

/-- The new question starts at any inner-collar prime and places no
    restriction on the rest of the walk. It need not end in the annulus. -/
def unrestricted (P : Point → Prop) (K r R : Int) : Prop :=
  ∃ x y, Inner P K r R x ∧ Reach (Edge P K) x y ∧ SqrtSumLE (R ^ 2) (normSq y) K

theorem unrestricted_iff (hk : 0 ≤ K) :
    unrestricted P K r R ↔ Crosses P K r R := by
  constructor
  · rintro ⟨x, y, start, path, far⟩
    exact Classical.byContradiction fun no => from_collar hk no start path far
  · rintro ⟨x, y, start, finish, path⟩
    exact ⟨x, y, start, path.mono (fun _ _ e => ⟨e.1.1, e.2.1.1, e.2.2⟩), finish.2⟩

/-- For Gaussian primes the unrestricted question in the full plane
    has precisely the answer given by the annular test in one octant. -/
theorem fold_iff (hk : 0 ≤ K) :
    unrestricted GPrime K r R ↔ Crosses (Oct GPrime) K r R :=
  (unrestricted_iff hk).trans (gaussian_crosses_iff_octant K r R)

/-- Use the very same nine-start exhaustion as in §1.5. -/
theorem nine_starts : ¬ unrestricted GPrime 4 35 48 :=
  fun walk => Annulus.FourCut.no_span ((unrestricted_iff (by decide)).mp walk)

/-- The end of one crossing and the start of the other belong to
    different components even when the connecting path may go anywhere. -/
theorem separate (a : Inner GPrime 4 35 47 p) (b : Outer GPrime 4 46 58 q) :
    ¬ Reach (Edge GPrime 4) p q := by
  have start : Inner GPrime 4 35 48 p :=
    ⟨⟨a.1.1, a.1.2.1, Int.le_trans a.1.2.2 (by decide)⟩, a.2⟩
  have far : SqrtSumLE (48 ^ 2) (normSq q) 4 :=
    b.2.mono (normSq_nonneg _) (by decide) (by decide) (Int.le_refl _) (Int.le_refl _)
  exact fun walk => nine_starts ⟨p, q, start, walk, far⟩

end TileOp.LastEntry
