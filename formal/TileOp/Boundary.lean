import TileOp.Folding
import TileOp.Grid

/-!
# The two boundary intervals in Appendix E.2

Write n for a candidate squared norm. The comparisons are the same exact
square-root cuts used for radial collars. Only one endpoint of each interval
is closed. We derive the inclusive integer endpoints before specializing to
the two shells. All calculations use unbounded integers.
-/

namespace TileOp.Boundary

open Radial

/-- (√(r²−1) + √K)² < n ≤ (√(r²) + √K)². -/
def InnerBand (K r n : Int) : Prop :=
  0 ≤ n ∧ ¬ SqrtSumLE n (r ^ 2 - 1) K ∧ SqrtSumLE n (r ^ 2) K

/-- (√(R²) − √K)² ≤ n < (√(R²+1) − √K)² when R² ≥ K. -/
def OuterBand (K R n : Int) : Prop :=
  0 ≤ n ∧ SqrtSumLE (R ^ 2) n K ∧ ¬ SqrtSumLE (R ^ 2 + 1) n K

/-- No Gaussian prime, including an axis prime, has a norm in either band. -/
def Clean (K r R : Int) : Prop :=
  ∀ p, GPrime p → ¬ (InnerBand K r (normSq p) ∨ OuterBand K R (normSq p))

/-- q(x) = ⌊√(4Kx)⌋. -/
def q (K x : Int) : Int := Grid.floorRoot (4 * K * x).toNat

variable {K x n d r R : Int}

private theorem q_nonneg (K x : Int) : 0 ≤ q K x := Int.natCast_nonneg _

private theorem q_bounds (hk : 0 ≤ K) (hx : 0 ≤ x) :
    q K x ^ 2 ≤ 4 * K * x ∧ 4 * K * x < (q K x + 1) ^ 2 :=
  Grid.margin_spec (Int.mul_nonneg (by omega) hx)

/-- Two adjacent squares suffice to check even a large endpoint. -/
theorem q_eq_of_squares (hd : 0 ≤ d) (lo : d ^ 2 ≤ 4 * K * x)
    (hi : 4 * K * x < (d + 1) ^ 2) : q K x = d := by
  have h := Grid.margin_spec (Int.le_trans (sq_nonneg _) lo)
  change q K x ^ 2 ≤ 4 * K * x ∧ 4 * K * x < (q K x + 1) ^ 2 at h
  have hq := q_nonneg K x
  apply Int.le_antisymm
  · apply Int.le_of_not_gt
    intro gt
    have := sq_mono (show 0 ≤ d + 1 by omega) (show d + 1 ≤ q K x by omega)
    omega
  · apply Int.le_of_not_gt
    intro gt
    have := sq_mono (show 0 ≤ q K x + 1 by omega) (show q K x + 1 ≤ d by omega)
    omega

private theorem le_q_iff (hk : 0 ≤ K) (hx : 0 ≤ x) :
    d ≤ q K x ↔ d ≤ 0 ∨ d ^ 2 ≤ 4 * K * x := by
  have hq := q_nonneg K x
  have h := q_bounds hk hx
  constructor
  · intro hle
    by_cases hd : d ≤ 0
    · exact .inl hd
    · exact .inr (Int.le_trans (sq_mono (by omega) hle) h.1)
  · intro hd
    apply Int.le_of_not_gt
    intro gt
    have := sq_mono (show 0 ≤ q K x + 1 by omega) (show q K x + 1 ≤ d by omega)
    omega

private theorem upper_cut (hk : 0 ≤ K) (hx : 0 ≤ x) :
    SqrtSumLE n x K ↔ n ≤ x + K + q K x := by
  have h := le_q_iff (d := n - x - K) hk hx
  have eq : 4 * x * K = 4 * K * x := by grind
  unfold SqrtSumLE
  omega

private theorem lower_cut (hk : 0 ≤ K) (hx : K ≤ x) :
    SqrtSumLE x n K ↔ x + K - q K x ≤ n := by
  have hx' : 0 ≤ x := by omega
  have h := le_q_iff (d := x + K - n) hk hx'
  have eq : (x - n - K) ^ 2 - 4 * n * K =
      (x + K - n) ^ 2 - 4 * K * x := by grind
  have two : 2 * K ≤ q K x := by
    apply (le_q_iff hk hx').mpr
    right
    have e : (2 * K) ^ 2 = 4 * K * K := by grind
    rw [e]
    exact Int.mul_le_mul_of_nonneg_left hx (by omega)
  unfold SqrtSumLE
  omega

/-- The lower endpoint is open. The first integer in the band is one
    more than the floor of the expression using r²−1. -/
theorem inner_band_iff (hk : 0 ≤ K) (hr : 0 < r) :
    InnerBand K r n ↔
      r ^ 2 + K + q K (r ^ 2 - 1) ≤ n ∧ n ≤ r ^ 2 + K + q K (r ^ 2) := by
  have h := sq_mono (show (0 : Int) ≤ 1 by decide) hr
  have hx : 0 ≤ r ^ 2 - 1 := by omega
  unfold InnerBand
  rw [upper_cut hk hx, upper_cut hk (sq_nonneg r)]
  have := q_nonneg K (r ^ 2 - 1)
  omega

/-- The upper endpoint is open. The two resulting bounds are allowed to
    cross, in which case the set of candidate integers is empty. -/
theorem outer_band_iff (hk : 0 ≤ K) (hR : K ≤ R ^ 2) :
    OuterBand K R n ↔
      R ^ 2 + K - q K (R ^ 2) ≤ n ∧ n ≤ R ^ 2 + K - q K (R ^ 2 + 1) := by
  have hq := (q_bounds hk (sq_nonneg R)).1
  have eq : (R ^ 2 + K) ^ 2 - 4 * K * R ^ 2 = (R ^ 2 - K) ^ 2 := by grind
  have hs := sq_nonneg (R ^ 2 - K)
  have := abs_bound_of_sq_le (show 0 ≤ R ^ 2 + K by omega)
    (show q K (R ^ 2) ^ 2 ≤ (R ^ 2 + K) ^ 2 by omega)
  unfold OuterBand
  rw [lower_cut hk hR, lower_cut hk (show K ≤ R ^ 2 + 1 by omega)]
  omega

/-- Square residues, including those of negative coordinates. -/
theorem square_mod_four (a : Int) : a ^ 2 % 4 = 0 ∨ a ^ 2 % 4 = 1 := by
  obtain ⟨t, ht⟩ : ∃ t : Int, a = 2 * t ∨ a = 2 * t + 1 := ⟨a / 2, by omega⟩
  rcases ht with rfl | rfl
  · have : (2 * t) ^ 2 = 4 * t ^ 2 := by grind
    omega
  · have : (2 * t + 1) ^ 2 = 4 * (t ^ 2 + t) + 1 := by grind
    omega

theorem norm_mod_four (p : Point) : normSq p % 4 ≠ 3 := by
  have := square_mod_four p.1
  have := square_mod_four p.2
  unfold normSq
  omega

private theorem axis_mod_four {a : Int} (ha : a.natAbs % 4 = 3) : a ^ 2 % 4 = 1 := by
  obtain ⟨t, rfl⟩ : ∃ t : Int, a = 2 * t + 1 := ⟨a / 2, by omega⟩
  have : (2 * t + 1) ^ 2 = 4 * (t ^ 2 + t) + 1 := by grind
  omega

/-- A norm divisible by four excludes the axis case as well. -/
theorem gprime_norm {p : Point} (hp : GPrime p) :
    normSq p = 2 ∨ normSq p % 4 = 1 := by
  rcases hp with ⟨_, _, htwo, hdiv⟩ | ⟨hz, _, ha⟩ | ⟨hz, _, ha⟩
  · have h := norm_mod_four p
    by_cases he : (normSq p).toNat % 2 = 0
    · have := hdiv 2 (Nat.dvd_of_mod_eq_zero he)
      omega
    · omega
  · right
    simpa [normSq, hz] using axis_mod_four ha
  · right
    simpa [normSq, hz] using axis_mod_four ha

/-- The exact K = 40 bands for the shell with radii 855000001 and 855262145.
    Each floor is certified by comparing consecutive squares. -/
theorem k40_singletons (n : Int) :
    (InnerBand 40 855000001 n ↔ n = 731025012524989651) ∧
    (OuterBand 40 855262145 n ↔ n = 731473325851695567) := by
  have lo : q 40 (855000001 ^ 2 - 1) = 10814989610 :=
    q_eq_of_squares (by decide) (by decide) (by decide)
  have hi : q 40 (855000001 ^ 2) = 10814989610 :=
    q_eq_of_squares (by decide) (by decide) (by decide)
  have lo' : q 40 (855262145 ^ 2) = 10818305498 :=
    q_eq_of_squares (by decide) (by decide) (by decide)
  have hi' : q 40 (855262145 ^ 2 + 1) = 10818305498 :=
    q_eq_of_squares (by decide) (by decide) (by decide)
  rw [inner_band_iff (by decide) (by decide), outer_band_iff (by decide) (by decide),
    lo, hi, lo', hi']
  omega

/-- Both singletons are 3 mod 4. Neither is the norm of any lattice point. -/
theorem k40_no_norm (p : Point) :
    ¬ (InnerBand 40 855000001 (normSq p) ∨ OuterBand 40 855262145 (normSq p)) := by
  obtain ⟨i, o⟩ := k40_singletons (normSq p)
  rw [i, o]
  have := norm_mod_four p
  omega

theorem k40_clean : Clean 40 855000001 855262145 := fun p _ => k40_no_norm p

private theorem q_square {t a : Int} (ht : 0 ≤ t) (ha : 0 ≤ a) :
    q (t ^ 2) (a ^ 2) = 2 * t * a := by
  have hd := Int.mul_nonneg (show 0 ≤ 2 * t by omega) ha
  have eq : (2 * t * a) ^ 2 = 4 * t ^ 2 * a ^ 2 := by grind
  have := sq_strict hd (show 2 * t * a < 2 * t * a + 1 by omega)
  exact q_eq_of_squares hd (by omega) (by omega)

/-- For an integer step, exactly two candidates lie at the inner end and
    one at the outer end. This also bounds the search window required by
    the historical square-step check. -/
theorem square_bands {t : Int} (ht : 0 < t) (hi : t < r) (ho : t ≤ R) (n : Int) :
    (InnerBand (t ^ 2) r n ↔ n = (r + t) ^ 2 - 1 ∨ n = (r + t) ^ 2) ∧
    (OuterBand (t ^ 2) R n ↔ n = (R - t) ^ 2) := by
  have ht' : 0 ≤ t := by omega
  have hr : 0 < r := by omega
  have hR : 0 ≤ R := by omega
  have hk := sq_nonneg t
  have a : q (t ^ 2) (r ^ 2 - 1) = 2 * t * r - 1 := by
    have hd := Int.mul_pos (show 0 < 2 * t by omega) hr
    have gap := Int.mul_pos ht (show 0 < r - t by omega)
    have pos := Int.mul_pos ht ht
    have lo : 4 * t ^ 2 * (r ^ 2 - 1) - (2 * t * r - 1) ^ 2 =
        4 * (t * (r - t)) - 1 := by grind
    have up : (2 * t * r - 1 + 1) ^ 2 - 4 * t ^ 2 * (r ^ 2 - 1) =
        4 * (t * t) := by grind
    exact q_eq_of_squares (by omega) (by omega) (by omega)
  have b : q (t ^ 2) (R ^ 2 + 1) = 2 * t * R := by
    have hd := Int.mul_nonneg (show 0 ≤ 2 * t by omega) hR
    have gap := Int.mul_nonneg ht' (show 0 ≤ R - t by omega)
    have lo : 4 * t ^ 2 * (R ^ 2 + 1) - (2 * t * R) ^ 2 = 4 * t ^ 2 := by grind
    have up : (2 * t * R + 1) ^ 2 - 4 * t ^ 2 * (R ^ 2 + 1) =
        4 * (t * (R - t)) + 1 := by grind
    exact q_eq_of_squares hd (by omega) (by omega)
  rw [inner_band_iff hk hr, outer_band_iff hk (sq_mono ht' ho),
    a, b, q_square ht' (Int.le_of_lt hr), q_square ht' hR]
  have i : (r + t) ^ 2 = r ^ 2 + t ^ 2 + 2 * t * r := by grind
  have o : (R - t) ^ 2 = R ^ 2 + t ^ 2 - 2 * t * R := by grind
  omega

theorem k36_candidates (n : Int) :
    (InnerBand 36 72739560 n ↔ n = 5291044461868355 ∨ n = 5291044461868356) ∧
    (OuterBand 36 72772328 n ↔ n = 5295810849271684) :=
  square_bands (t := 6) (r := 72739560) (R := 72772328)
    (by decide) (by decide) (by decide) n

theorem k36_clean : Clean 36 72739560 72772328 := by
  intro p hp
  obtain ⟨i, o⟩ := k36_candidates (normSq p)
  rw [i, o]
  have := gprime_norm hp
  omega

theorem appendix_e_bands (n : Int) :
    (InnerBand 36 1000 n ↔ n = 1012035 ∨ n = 1012036) ∧
    (OuterBand 36 2000 n ↔ n = 3976036) :=
  square_bands (t := 6) (r := 1000) (R := 2000)
    (by decide) (by decide) (by decide) n

theorem appendix_e_clean : Clean 36 1000 2000 := by
  intro p hp
  obtain ⟨i, o⟩ := appendix_e_bands (normSq p)
  rw [i, o]
  have := gprime_norm hp
  omega

/-- Exhaustive trial division by 2 through m−1 suffices if n < m².
    Otherwise a proper factorization would have both factors at least m. -/
theorem prime_by_trial {n m : Nat} (hn : 2 ≤ n) (bound : n < m * m)
    (test : ∀ d : Fin m, 2 ≤ d.val → ¬ d.val ∣ n) : IsPrime n := by
  have factor (d : Nat) (hd : d ∣ n) : d = 1 ∨ m ≤ d := by
    have h0 : d ≠ 0 := by
      intro eq
      rw [eq, Nat.zero_dvd] at hd
      omega
    by_cases ht : d < m
    · by_cases hs : d = 1
      · exact .inl hs
      · exact False.elim (test ⟨d, ht⟩ (show 2 ≤ d by omega) hd)
    · exact .inr (by omega)
  refine ⟨hn, ?_⟩
  intro d hd
  rcases factor d hd with h | h
  · exact .inl h
  obtain ⟨e, he⟩ := hd
  rcases factor e ⟨d, he.trans (Nat.mul_comm d e)⟩ with h' | h'
  · rw [h', Nat.mul_one] at he
    exact .inr he.symm
  · have := Nat.mul_le_mul h h'
    omega

theorem appendix_e_prime : IsPrime 1011893 :=
  prime_by_trial (m := 1006) (by decide) (by decide) (by decide +kernel)

def examplePoint : Point := (322, 953)

/-- The point lies in the octant, in the annulus and in the radial collar. -/
theorem appendix_e_inner : Inner (Oct GPrime) 36 1000 2000 examplePoint := by
  have hp : GPrime examplePoint :=
    .inl ⟨by decide, by decide, appendix_e_prime⟩
  exact ⟨⟨⟨hp, by decide, by decide⟩, by decide, by decide⟩, by decide⟩

/-- Enumerate displacements in the coordinate box, retaining zero. -/
def moves (c : Nat) (K : Int) : List Point :=
  ((List.range (2 * c + 1)).flatMap fun (i : Nat) =>
    (List.range (2 * c + 1)).map fun (j : Nat) => ((i : Int) - c, (j : Int) - c)).filter
      fun v => decide (normSq v ≤ K)

theorem mem_moves_iff {c : Nat} (hk : K < ((c : Int) + 1) ^ 2) (v : Point) :
    v ∈ moves c K ↔ normSq v ≤ K := by
  unfold moves
  rw [List.mem_filter, decide_eq_true_eq]
  refine ⟨And.right, fun hv => ⟨?_, hv⟩⟩
  have bd := bounds_of_distSq (p := v) (q := (0, 0)) (Int.natCast_nonneg c) hk
    (by simpa [distSq, normSq] using hv)
  dsimp at bd
  apply List.mem_flatMap.mpr
  refine ⟨(v.1 + c).toNat, List.mem_range.mpr (by omega), ?_⟩
  apply List.mem_map.mpr
  refine ⟨(v.2 + c).toNat, List.mem_range.mpr (by omega), ?_⟩
  apply Prod.ext <;> dsimp <;> omega

theorem moves_nodup (c : Nat) (K : Int) : (moves c K).Nodup := by
  unfold moves List.Nodup
  apply List.Pairwise.filter
  rw [List.pairwise_flatMap]
  constructor
  · intro i _
    rw [List.pairwise_map]
    refine List.Pairwise.imp ?_ List.nodup_range
    intro a b hne eq
    have := congrArg Prod.snd eq
    dsimp at this
    omega
  · refine List.Pairwise.imp ?_ List.nodup_range
    intro i j hne x hx y hy eq
    obtain ⟨a, _, rfl⟩ := List.mem_map.mp hx
    obtain ⟨b, _, rfl⟩ := List.mem_map.mp hy
    have := congrArg Prod.fst eq
    dsimp at this
    omega

theorem appendix_e_displacements :
    (moves 6 36).length = 113 ∧ (moves 6 36).Nodup ∧ (0, 0) ∈ moves 6 36 ∧
    ∀ v, v ∈ moves 6 36 ↔ normSq v ≤ 36 := by
  have complete := mem_moves_iff (K := 36) (c := 6) (by decide)
  exact ⟨by decide +kernel, moves_nodup _ _, (complete _).mpr (by decide), complete⟩

def move (p v : Point) : Point := (p.1 + v.1, p.2 + v.2)

/-- A finite kernel calculation checks the lower bound on every displacement.
    The witness (-3, -5) attains the bound. -/
theorem appendix_e_minimum :
    (∀ v, normSq v ≤ 36 → 1000465 ≤ normSq (move examplePoint v)) ∧
    normSq (-3, -5) ≤ 36 ∧ move examplePoint (-3, -5) = (319, 948) ∧
    normSq (319, 948) = 1000465 := by
  have checked : (moves 6 36).all
      (fun v => decide (1000465 ≤ normSq (move examplePoint v))) = true := by
    decide +kernel
  refine ⟨?_, by decide, by decide, by decide⟩
  intro v hv
  exact of_decide_eq_true (List.all_eq_true.mp checked v
    ((appendix_e_displacements.2.2.2 v).mpr hv))

/-- The same clean shell also separates the *outer* collar from its witnesses. -/
def outerExample : Point := (729, 1856)

theorem outer_example_prime : IsPrime 3976177 :=
  prime_by_trial (m := 1995) (by decide) (by decide) (by decide +kernel)

theorem appendix_e_outer : Outer (Oct GPrime) 36 1000 2000 outerExample := by
  have hp : GPrime outerExample :=
    .inl ⟨by decide, by decide, outer_example_prime⟩
  exact ⟨⟨⟨hp, by decide, by decide⟩, by decide, by decide⟩, by decide⟩

theorem appendix_e_maximum :
    (∀ v, normSq v ≤ 36 → normSq (move outerExample v) ≤ 3999145) ∧
    normSq (3, 5) ≤ 36 ∧ move outerExample (3, 5) = (732, 1861) ∧
    normSq (732, 1861) = 3999145 := by
  have checked : (moves 6 36).all
      (fun v => decide (normSq (move outerExample v) ≤ 3999145)) = true := by
    decide +kernel
  refine ⟨?_, by decide, by decide, by decide⟩
  intro v hv
  exact of_decide_eq_true (List.all_eq_true.mp checked v
    ((appendix_e_displacements.2.2.2 v).mpr hv))

private theorem displacement {p z : Point} (h : distSq p z ≤ K) :
    ∃ v, normSq v ≤ K ∧ move p v = z := by
  rw [distSq_symm] at h
  refine ⟨(z.1 - p.1, z.2 - p.2), h, ?_⟩
  apply Prod.ext <;> dsimp [move] <;> omega

/-- Each converse in (4.10) fails even for the same clean shell. The
    candidate destination z ranges over all of ℤ², without any prime,
    octant or annulus condition. -/
theorem appendix_e_counterexample :
    Clean 36 1000 2000 ∧
    (Inner (Oct GPrime) 36 1000 2000 (322, 953) ∧
      ¬ ∃ z : Point, normSq z < 1000 ^ 2 ∧ distSq (322, 953) z ≤ 36) ∧
    (Outer (Oct GPrime) 36 1000 2000 (729, 1856) ∧
      ¬ ∃ z : Point, 2000 ^ 2 < normSq z ∧ distSq (729, 1856) z ≤ 36) := by
  refine ⟨appendix_e_clean, ⟨appendix_e_inner, ?_⟩, ⟨appendix_e_outer, ?_⟩⟩
  · rintro ⟨z, hz, hj⟩
    obtain ⟨v, hv, rfl⟩ := displacement hj
    change normSq (move examplePoint v) < 1000 ^ 2 at hz
    have := appendix_e_minimum.1 v hv
    omega
  · rintro ⟨z, hz, hj⟩
    obtain ⟨v, hv, rfl⟩ := displacement hj
    change 2000 ^ 2 < normSq (move outerExample v) at hz
    have := appendix_e_maximum.1 v hv
    omega

end TileOp.Boundary
