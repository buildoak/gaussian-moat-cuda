import TileOp.Overgraph

/-!
# Outer radii at a fixed inner circle in §D.4

Test each reported point against two consecutive collars. For the smaller
radius we need a walk on Gaussian primes to that point. For the larger one
we need only an upper bound on reachable norms in the wider overgraph.
The two premises are independent.
-/

namespace TileOp.Thresholds
open Radial Overgraph

/-- A crossing of the wider annulus reaches the nearer collar first. -/
theorem narrower {P : Point → Prop} {K r T R : Int}
    (hk : 0 ≤ K ∧ K ≤ 40) (hr : 0 < r) (gap : r + 12 < T) (le : T ≤ R)
    (walk : Crosses P K r R) : Crosses P K r T := by
  obtain ⟨z, path, high⟩ := (nested hk hr (by omega) (Int.le_refl R)).mp walk
  exact (nested hk hr gap le).mpr
    ⟨z, path, Int.le_trans (outer_monotone hk (by omega) le) high⟩

theorem exclude_larger {P : Point → Prop} {K r F : Int}
    (hk : 0 ≤ K ∧ K ≤ 40) (hr : 0 < r) (gap : r + 12 < F)
    (no : ¬ Crosses P K r F) : ∀ R, F ≤ R → ¬ Crosses P K r R :=
  fun _ le walk => no (narrower hk hr gap le walk)

/-- For K = 36 or 40 the integer widths with disjoint radial collar intervals are exactly those above 12. -/
theorem threshold {P : Point → Prop} {K r T : Int}
    (hk : 0 ≤ K ∧ K ≤ 40) (hr : 0 < r) (yes : Crosses P K r T)
    (no : ∀ R, T + 1 ≤ R → ¬ Crosses P K r R) :
    ∀ R, r + 12 < R → (Crosses P K r R ↔ R ≤ T) :=
  fun R gap => ⟨fun walk => Int.le_of_not_gt fun gt => no R (by omega) walk,
    fun le => narrower hk hr gap le yes⟩

theorem point36 :
    normSq (2533144, 72728205) = 5295808621046761 ∧
    Outer (Oct (fun _ => True)) 36 72739560 72772312 (2533144, 72728205) ∧
    ¬ SqrtSumLE (72772313 ^ 2) (normSq (2533144, 72728205)) 36 := by
  unfold Outer Ring Oct
  decide

theorem point40 :
    normSq (98423873, 849525442) = 731380735381615493 ∧
    Outer (Oct (fun _ => True)) 40 855000001 855208013 (98423873, 849525442) ∧
    ¬ SqrtSumLE (855208014 ^ 2) (normSq (98423873, 849525442)) 40 := by
  unfold Outer Ring Oct
  decide

theorem span36 (walk : Arrived (Oct GPrime) 36 72739560 72772328 (2533144, 72728205)) :
    Crosses GPrime 36 72739560 72772312 :=
  (gaussian_crosses_iff_octant _ _ _).mpr
    ((nested (R := 72772328) (by decide) (by decide) (by decide) (by decide)).mpr
      ⟨_, walk, (outer_limit (by decide) (by decide)).mp point36.2.1.2⟩)

theorem span40 (walk : Arrived (Oct GPrime) 40 855000001 855262145 (98423873, 849525442)) :
    Crosses GPrime 40 855000001 855208013 :=
  (gaussian_crosses_iff_octant _ _ _).mpr
    ((nested (R := 855262145) (by decide) (by decide) (by decide) (by decide)).mpr
      ⟨_, walk, (outer_limit (by decide) (by decide)).mp point40.2.1.2⟩)

theorem exclude36 (bound : Upper (Kept 72739560) 36 72739560 72772328 5295808621046761) :
    ¬ Crosses GPrime 36 72739560 72772313 ∧
    ∀ z, OriginReach GPrime 36 z → normSq z < 72772307 ^ 2 := by
  have no : ¬ Crosses GPrime 36 72739560 72772313 :=
    exclude (R := 72772328) (by decide) (by decide) (by decide) (by decide)
      (coverage (by decide)) bound (by rw [outerLimit36 (by decide)]; decide)
  exact ⟨no, fun _ h => below_square (ro := 72772313) (j := 6)
    (strict_barrier (by decide) (by decide) (by decide) (by decide) no h)⟩

theorem exclude40 (bound : Upper (Kept 855000001) 40 855000001 855262145 731380735381615493) :
    ¬ Crosses GPrime 40 855000001 855208014 ∧
    ∀ z, OriginReach GPrime 40 z → normSq z < 731380736392203447 := by
  have q : term 40 855208014 = 10817620789 :=
    Boundary.q_eq_of_squares (by decide) (by decide) (by decide)
  have limit : outerLimit 40 855208014 = 731380736392203447 := by
    rw [outerLimit, q]
    decide
  have no : ¬ Crosses GPrime 40 855000001 855208014 :=
    exclude (R := 855262145) (by decide) (by decide) (by decide) (by decide)
      (coverage (by decide)) bound (by rw [limit]; decide)
  refine ⟨no, fun z h => Int.lt_of_not_ge fun far => ?_⟩
  apply strict_barrier (by decide) (by decide) (by decide) (by decide) no h
  exact (outer_limit (by decide) (by decide)).mpr (by rw [limit]; exact far)

theorem largerHigh (bound : Wide 6402525242690821) :
    ∀ R, 80015788 ≤ R → ¬ Crosses GPrime 36 80000000 R :=
  exclude_larger (by decide) (by decide) (by decide)
    (exclude (R := 80015790) (by decide) (by decide) (by decide) (by decide)
      (coverage (by decide)) bound (by rw [outerLimit36 (by decide)]; decide))

theorem larger36 (bound : Upper (Kept 72739560) 36 72739560 72772328 5295808621046761) :
    ∀ R, 72772313 ≤ R → ¬ Crosses GPrime 36 72739560 R :=
  exclude_larger (by decide) (by decide) (by decide) (exclude36 bound).1

theorem larger40 (bound : Upper (Kept 855000001) 40 855000001 855262145 731380735381615493) :
    ∀ R, 855208014 ≤ R → ¬ Crosses GPrime 40 855000001 R :=
  exclude_larger (by decide) (by decide) (by decide) (exclude40 bound).1

/-- After each return below the inner circle, the next entry into the annulus
    starts in its inner collar. A point of norm at most M cannot jump past
    the outer circle if M falls short of its collar. -/
theorem origin_le {K r R M : Int} (hk : 2 ≤ K) (hr : 1 ≤ r) (seed : 2 < r ^ 2)
    (lo : r ^ 2 ≤ M) (gap : ¬ SqrtSumLE (R ^ 2) M K)
    (bound : Upper (Kept r) K r R M) {z : Point} (path : OriginReach GPrime K z) :
    normSq z ≤ M := by
  rcases seed_of_origin hk path with rfl | h
  · rw [show normSq (0, 0) = 0 by decide]
    omega
  have below {p : Point} (state : normSq p < r ^ 2 ∨ Arrived (Kept r) K r R p) :
      normSq p ≤ M :=
    state.elim (fun small => Int.le_trans (Int.le_of_lt small) lo) (bound p)
  have track {p : Point} (walk : SeedReach (Oct GPrime) K p) :
      normSq p < r ^ 2 ∨ Arrived (Kept r) K r R p := by
    induction walk with
    | refl => exact Or.inl seed
    | @step u v _ edge ih =>
      by_cases small : normSq v < r ^ 2
      · exact Or.inl small
      have stop : ¬ SqrtSumLE (R ^ 2) (normSq u) K := fun hit =>
        gap (hit.mono (normSq_nonneg _) (by omega) (Int.le_refl _) (below ih) (Int.le_refl _))
      have site : Ring (Kept r) r R v := coverage hr _
        ⟨edge.2.1, Int.le_of_not_gt small, Int.le_of_lt (landing_before_outer stop edge.2.2.2)⟩
      refine Or.inr ⟨site, ?_⟩
      rcases ih with inside | ⟨prev, x, start, route⟩
      · exact ⟨v, inner_of_witness site inside (by rw [distSq_symm]; exact edge.2.2.2), .refl⟩
      · exact ⟨x, start, route.step ⟨prev, site, edge.2.2⟩⟩
  rw [← normSq_fold]
  exact below (track (seed_fold h))

theorem originHigh (bound : Wide 6402525242690821) :
    ∀ z, OriginReach GPrime 36 z → normSq z ≤ 6402525242690821 :=
  fun _ h => origin_le (by decide) (by decide) (by decide) (by decide) (by decide) bound h

theorem origin36 (bound : Upper (Kept 72739560) 36 72739560 72772328 5295808621046761) :
    ∀ z, OriginReach GPrime 36 z → normSq z ≤ 5295808621046761 :=
  fun _ h => origin_le (by decide) (by decide) (by decide) (by decide) (by decide) bound h

theorem origin40 (bound : Upper (Kept 855000001) 40 855000001 855262145 731380735381615493) :
    ∀ z, OriginReach GPrime 40 z → normSq z ≤ 731380735381615493 :=
  fun _ h => origin_le (by decide) (by decide) (by decide) (by decide) (by decide) bound h

/- Each application displays the two inputs separately. The coordinate proofs
   provide yes. The three upper bounds come from the wider scans. -/
theorem cutoffHigh (bound : Wide 6402525242690821)
    (yes : Crosses GPrime 36 80000000 80015787) :
    ∀ R, 80000012 < R → (Crosses GPrime 36 80000000 R ↔ R ≤ 80015787) :=
  threshold (by decide) (by decide) yes (largerHigh bound)

theorem cutoff36 (bound : Upper (Kept 72739560) 36 72739560 72772328 5295808621046761)
    (yes : Crosses GPrime 36 72739560 72772312) :
    ∀ R, 72739572 < R → (Crosses GPrime 36 72739560 R ↔ R ≤ 72772312) :=
  threshold (by decide) (by decide) yes (larger36 bound)

theorem cutoff40 (bound : Upper (Kept 855000001) 40 855000001 855262145 731380735381615493)
    (yes : Crosses GPrime 40 855000001 855208013) :
    ∀ R, 855000013 < R → (Crosses GPrime 40 855000001 R ↔ R ≤ 855208013) :=
  threshold (by decide) (by decide) yes (larger40 bound)

end TileOp.Thresholds
