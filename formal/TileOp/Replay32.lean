import TileOp.Theorem
import TileOp.OctantCount

/-!
# A K32 scan from radius 101 to radius 2,823,061

The shell starts at the smallest integer radius allowed by the sieve's
small-prime safeguard. The outer radius is the first integer more than
one jump beyond the endpoint reported by Tsuchimura. The geometric and
arithmetic statements are unconditional. Origin bounds use an explicit
complete-scan premise. Point counts use separate ordinary-prime counts.
-/

namespace TileOp.Replay32

open Radial Boundary OctantCount OctantCount.K32

private theorem margin32 : Grid.floorRoot 32 = 5 :=
  Annulus.margin_eq (by decide) (by decide)

def shell : Annulus :=
  ⟨32, 101, 2823061, 256, by decide, by decide, by decide,
    by change 2 * Grid.floorRoot 32 < 256; rw [margin32]; decide, by decide⟩

theorem arithmetic : shell.ArithmeticDomain := by
  have m : shell.C = 5 := margin32
  exact ⟨by decide, by rw [m]; unfold Sieve.Supported; decide, by decide⟩

theorem columns : shell.columns = 7798 :=
  shell.columns_eq (m := 7797) (by decide) (by decide)

/-! ## Exact collar thresholds -/

/-- Both bad zones have a single candidate integer. -/
theorem bands (n : Int) :
    (InnerBand 32 101 n ↔ n = 11375) ∧
    (OuterBand 32 2823061 n ↔ n = 7969641470464) := by
  have lo : q 32 (101 ^ 2 - 1) = 1142 :=
    q_eq_of_squares (by decide) (by decide) (by decide)
  have hi : q 32 (101 ^ 2) = 1142 :=
    q_eq_of_squares (by decide) (by decide) (by decide)
  have lo' : q 32 (2823061 ^ 2) = 31939289 :=
    q_eq_of_squares (by decide) (by decide) (by decide)
  have hi' : q 32 (2823061 ^ 2 + 1) = 31939289 :=
    q_eq_of_squares (by decide) (by decide) (by decide)
  rw [inner_band_iff (by decide) (by decide), outer_band_iff (by decide) (by decide),
    lo, hi, lo', hi']
  omega

/-- The residues 3 and 0 modulo 4 exclude both candidates, including
    the axis case for the outer one. -/
theorem clean : Clean 32 101 2823061 := by
  intro p hp
  obtain ⟨i, o⟩ := bands (normSq p)
  rw [i, o]
  have := gprime_norm hp
  omega

/-- The first integer norm belonging to the outer collar is one more
    than the last integer norm that can lie below it. -/
theorem outer_iff {n : Int} (hn : 0 ≤ n) :
    SqrtSumLE (2823061 ^ 2) n 32 ↔ 7969641470464 ≤ n := by
  have above : SqrtSumLE (2823061 ^ 2) 7969641470464 32 := by decide
  have below : ¬SqrtSumLE (2823061 ^ 2) 7969641470463 32 := by decide
  constructor
  · intro h
    apply Int.le_of_not_gt
    intro lt
    exact below (h.mono hn (by decide) (Int.le_refl _) (by omega) (Int.le_refl _))
  · intro h
    exact above.mono (by decide) (by decide) (Int.le_refl _) h (Int.le_refl _)

/-! ## The complete negative is a premise -/

/-- A negative after the ordered ingestion of all 7,798 columns with
    exact mathematical reports. No GPU observation is assumed here. -/
def Negative : Prop := shell.Reported 7798 false

theorem no_crossing (result : Negative) : ¬ Crosses (Oct GPrime) 32 101 2823061 := by
  have complete : shell.Reported shell.columns false := columns.symm ▸ result
  exact shell.reported_negative complete

theorem origin_bound (result : Negative) {p : Point} (h : OriginReach GPrime 32 p) :
    normSq p < 7969641470464 := by
  have strict := gaussian_barrier (by decide) (by decide) (by decide) (by decide)
    (no_crossing result) h
  exact Int.lt_of_not_ge (fun he => strict ((outer_iff (normSq_nonneg p)).mpr he))

theorem seed_bound (result : Negative) {p : Point} (h : SeedReach GPrime 32 p) :
    normSq p < 7969641470464 :=
  origin_bound result (origin_of_seed (by decide) h)

/-! ## Consistency with the reported endpoint -/

/-- The first integer outer radius strictly beyond √N + √32.
    N is the squared norm of Tsuchimura's reported endpoint. -/
theorem first_radius (R : Nat) :
    ¬ SqrtSumLE ((R : Int) ^ 2) (normSq endpoint) 32 ↔ 2823061 ≤ R := by
  rw [cutoff_iff]
  constructor
  · intro h
    apply Nat.le_of_not_gt
    intro lt
    have b := sq_mono (Int.natCast_nonneg R) (show (R : Int) ≤ 2823060 by omega)
    omega
  · intro ge
    have b := sq_mono (show (0 : Int) ≤ 2823061 by decide) (show 2823061 ≤ (R : Int) by omega)
    omega

/-- The reported prime lies in the shell, strictly below the outer collar.
    This makes no assertion about its reachability. -/
theorem endpoint_inside :
    Ring (Oct GPrime) 101 2823061 (fold endpoint) ∧
    ¬ Outer (Oct GPrime) 32 101 2823061 (fold endpoint) := by
  refine ⟨⟨⟨(gprime_fold _).mpr endpoint_prime, fold_octant _⟩, ?_⟩, ?_⟩
  · rw [normSq_fold, endpoint_norm]
    decide
  · intro hit
    have h := (outer_iff (normSq_nonneg _)).mp hit.2
    rw [normSq_fold, endpoint_norm] at h
    omega

/-- After scaling lengths by 10⁶ the two comparisons show
    0.801627 < R − √32 − √N ≤ 0.801628. -/
theorem endpoint_gap :
    ¬ SqrtSumLE ((2823061 * 1000000 - 801627) ^ 2)
      (normSq endpoint * 1000000 ^ 2) (32 * 1000000 ^ 2) ∧
    SqrtSumLE ((2823061 * 1000000 - 801628) ^ 2)
      (normSq endpoint * 1000000 ^ 2) (32 * 1000000 ^ 2) := by decide

/-- Even after adding one to a reachable squared norm, its square root
    is at most one radial unit beyond the reported radius. -/
theorem within_one (result : Negative) {p : Point} (h : OriginReach GPrime 32 p) :
    SqrtSumLE (normSq p + 1) (normSq endpoint) 1 := by
  have bound : SqrtSumLE 7969641470464 (normSq endpoint) 1 := by decide
  exact bound.mono (normSq_nonneg _) (by decide) (origin_bound result h)
    (Int.le_refl _) (Int.le_refl _)

/-- The first prime past the historical stopping cut is in the shell's
    outer collar. The count of generated primes includes this point. -/
theorem next_in_outer : Outer (Oct GPrime) 32 101 2823061 nextPoint :=
  ⟨⟨next_prime, by decide, by decide⟩, by decide⟩

theorem next_unreachable (result : Negative) : ¬ OriginReach GPrime 32 nextPoint := by
  intro h
  exact absurd (origin_bound result h) (by decide)

/-! ## The 634 omitted points

Below 101² the ordinary primality test can use a single gcd with 100!
once n is greater than 100. The smaller candidates use the defining test.
This lets the kernel evaluate the small count directly.
-/

private def factorial : Nat → Nat
  | 0 => 1
  | n + 1 => (n + 1) * factorial n

private theorem divides_factorial {d m : Nat} (hd : 0 < d) (h : d ≤ m) :
    d ∣ factorial m := by
  induction m with
  | zero => omega
  | succ m ih =>
    rw [factorial]
    by_cases he : d = m + 1
    · rw [he]
      exact Nat.dvd_mul_right _ _
    · exact Nat.dvd_trans (ih (by omega)) (Nat.dvd_mul_left _ _)

private theorem prime_avoids_factorial {p m : Nat} (hp : IsPrime p) (h : m < p) :
    ¬ p ∣ factorial m := by
  induction m with
  | zero =>
    rw [factorial]
    intro hd
    have := Nat.eq_one_of_dvd_one hd
    have := hp.1
    omega
  | succ m ih =>
    rw [factorial, ← Int.ofNat_dvd, Int.natCast_mul, Sieve.prime_dvd_mul hp,
      Int.ofNat_dvd, Int.ofNat_dvd]
    rintro (hd | hd)
    · have := Nat.le_of_dvd (Nat.succ_pos m) hd
      omega
    · exact ih (by omega) hd

private def test (n : Nat) : Bool :=
  if n ≤ 100 then ordinary n else Nat.gcd n (factorial 100) == 1

private theorem test_eq {n : Nat} (hn : n ≤ 10200) : test n = ordinary n := by
  unfold test
  split
  · rfl
  apply Bool.eq_iff_iff.mpr
  rw [beq_iff_eq, ordinary_spec]
  constructor
  · intro hg
    apply prime_by_trial (m := 101) (by omega) (by omega)
    intro d hd hit
    have h := Nat.dvd_gcd hit (divides_factorial (by omega) (show d.val ≤ 100 by omega))
    rw [hg] at h
    have := Nat.eq_one_of_dvd_one h
    omega
  · intro hp
    rcases hp.2 _ (Nat.gcd_dvd_left n (factorial 100)) with h | h
    · exact h
    · have d := Nat.gcd_dvd_right n (factorial 100)
      rw [h] at d
      exact False.elim (prime_avoids_factorial hp (by omega) d)

private theorem pi_step (j n : Nat) :
    pi j (n + 1) = pi j n +
      (if (n + 1) % 4 = j then (if ordinary (n + 1) then 1 else 0) else 0) := by
  unfold pi progression
  rw [List.range_succ, List.filter_append, List.length_append]
  by_cases h : (n + 1) % 4 = j <;> cases ho : ordinary (n + 1) <;> simp [h, ho]

private def strided (x : Nat) : Nat :=
  ((List.range x).filter fun k => test (4 * k + 1)).length

private theorem strided_eq {x : Nat} (hx : x ≤ 2550) : strided x = pi 1 (4 * x) := by
  induction x with
  | zero => decide
  | succ x ih =>
    have step : strided (x + 1) = strided x + (if ordinary (4 * x + 1) then 1 else 0) := by
      unfold strided
      rw [List.range_succ, List.filter_append, List.length_append]
      simp only [List.filter_cons, test_eq (n := 4 * x + 1) (by omega)]
      split <;> simp
    rw [step, ih (by omega), show 4 * (x + 1) = 4 * x + 1 + 1 + 1 + 1 by omega]
    rw [pi_step, pi_step, pi_step, pi_step]
    have h1 : (4 * x + 1) % 4 = 1 := by omega
    have h2 : (4 * x + 2) % 4 ≠ 1 := by omega
    have h3 : (4 * x + 3) % 4 ≠ 1 := by omega
    have h4 : (4 * x + 4) % 4 ≠ 1 := by omega
    simp [h1, h2, h3, h4]

set_option maxRecDepth 5000 in
theorem small_split : pi 1 10200 = 620 := by
  rw [← strided_eq (x := 2550) (by decide)]
  decide +kernel

theorem small_axis : pi 3 100 = 13 := by decide +kernel

theorem omitted : G 10200 = 634 := by
  have root : Grid.floorRoot 10200 = 100 := Annulus.margin_eq (by decide) (by decide)
  rw [G, root, small_split, small_axis]
  decide

/-! ## Applying the two numerical tables

These are deductions from the specified residue counts. Computing the
large π values belongs to the two independent C++ counters. The count
of additional points actually needs only the two large π₁ values.
-/

theorem omitted_disk : Counts (Disk 10200) 634 := by
  rw [← omitted]
  exact disk_count _

private theorem replay_root : Grid.floorRoot 7969673409721 = 2823061 :=
  Annulus.margin_eq (by decide) (by decide)

private theorem historical_root : Grid.floorRoot 7969668883637 = 2823060 :=
  Annulus.margin_eq (by decide) (by decide)

/-- The extra radius changes no axis contribution. 2,823,061 ≡ 1 mod 4. -/
theorem same_axis : pi 3 2823061 = pi 3 2823060 := by
  have h := pi_step 3 2823060
  rw [if_neg (show (2823060 + 1) % 4 ≠ 3 by decide),
    show 2823060 + (1 : Nat) = 2823061 by decide] at h
  exact h.trans (Nat.add_zero _)

theorem upper_count (top : pi 1 7969673409721 = 138994558173)
    (axis : pi 3 2823061 = 102566) : G 7969673409721 = 138994660740 := by
  rw [G, replay_root, top, axis]
  decide

/-- Distinct points covered in the closed octant by this exact geometry. -/
theorem replay_count (top : pi 1 7969673409721 = 138994558173)
    (axis : pi 3 2823061 = 102566) :
    Counts (Ring (Oct GPrime) 101 2823061) 138994660106 := by
  have h := annulus_count 101 2823061 (by decide)
  rw [show (2823061 : Nat) ^ 2 = 7969673409721 by decide,
    show (101 : Nat) ^ 2 - 1 = 10200 by decide, upper_count top axis, omitted] at h
  exact h

/-- The historical count includes the first point past the stopping cut. -/
theorem generated_count (cut : pi 1 7969668883637 = 138994481782)
    (axis : pi 3 2823061 = 102566) : G 7969668883661 = 138994584350 := by
  rw [increment, G, historical_root, cut, ← same_axis, axis]
  decide

/-- The overlap consists of points from radius 101 through that next
    prime, including both ends. These are point counts, independent of
    whether the points belong to the origin component. -/
theorem overlap_count (cut : pi 1 7969668883637 = 138994481782)
    (axis : pi 3 2823061 = 102566) :
    Counts (fun z => Oct GPrime z ∧ 101 ^ 2 ≤ normSq z ∧ normSq z ≤ normSq nextPoint)
      138994583716 := by
  rw [next_norm]
  have h := interval_count (101 ^ 2) 7969668883661 (by decide)
  rw [show (101 : Nat) ^ 2 - 1 = 10200 by decide, omitted, generated_count cut axis] at h
  exact h

/-- The axis count cancels before its large numerical value is needed. -/
theorem surplus (top : pi 1 7969673409721 = 138994558173)
    (cut : pi 1 7969668883637 = 138994481782) :
    G 7969673409721 - G 7969668883661 = 76390 := by
  have diff (n : Nat) :
      (1 + 138994558173 + n) - (1 + 138994481782 + n + 1) = 76390 := by omega
  rw [increment, G, G, replay_root, historical_root, same_axis, top, cut,
    if_pos (show 2 ≤ (7969673409721 : Nat) by decide),
    if_pos (show 2 ≤ (7969668883637 : Nat) by decide)]
  exact diff _

/-- The surplus is precisely the number of octant primes strictly after
    the historical stopping point through the replay's closed outer edge. -/
theorem surplus_count (top : pi 1 7969673409721 = 138994558173)
    (cut : pi 1 7969668883637 = 138994481782) :
    Counts (fun z => Oct GPrime z ∧ normSq nextPoint < normSq z ∧ normSq z ≤ 2823061 ^ 2)
      76390 := by
  have h := interval_count 7969668883662 7969673409721 (by decide)
  rw [show 7969668883662 - (1 : Nat) = 7969668883661 by decide, surplus top cut] at h
  obtain ⟨zs, hz, he, hl⟩ := h
  refine ⟨zs, hz, ?_, hl⟩
  intro z
  rw [he, next_norm]
  dsimp only
  constructor
  · rintro ⟨ho, lo, hi⟩
    exact ⟨ho, by omega, by omega⟩
  · rintro ⟨ho, lo, hi⟩
    exact ⟨ho, by omega, by omega⟩

end TileOp.Replay32
