import TileOp.Boundary

/-!
# Integer arithmetic of the independent checkers

We follow radial_gap_within and isqrt_u64 in independent_moat.hpp and
the candidate loops in bz_exact_check.cpp. Natural numbers model unsigned
operations, with explicit bounds at the word sizes used by the code.
The primality test and allocation of the candidate vectors are separate.
-/

namespace TileOp.OracleRange

open Radial Grid Boundary

variable {K r R n x lo hi : Nat}

/-- The three branches of radial_gap_within. -/
def radialGap (lo hi K : Nat) : Prop :=
  if hi < lo then False else if hi - lo ≤ K then True
  else (hi - lo - K) * (hi - lo - K) ≤ 4 * lo * K

theorem radial_exact (lo hi K : Nat) :
    radialGap lo hi K ↔ lo ≤ hi ∧ SqrtSumLE hi lo K := by
  unfold radialGap SqrtSumLE
  split
  · simp only [false_iff]
    omega
  next ge =>
    split
    · simp only [true_iff]
      omega
    next big =>
      have cast : (hi : Int) - lo - K = ↑(hi - lo - K) := by omega
      have eq : ((hi : Int) - lo - K) ^ 2 = ↑((hi - lo - K) * (hi - lo - K)) := by
        rw [cast, Int.natCast_mul]
        grind
      have rhs : 4 * (lo : Int) * K = ↑(4 * lo * K) := by simp
      omega

/-- On the last branch both subtractions are exact. A gap may require
    the full unsigned 128 bits after squaring. -/
theorem radial_safe (l : lo ≤ hi) (h : hi < 2^64) (k : K < 2^32) :
    lo + (hi - lo) = hi ∧ hi - lo < 2^64 ∧ 4 * lo < 2^66 ∧
    4 * lo * K < 2^98 ∧
    (K < hi - lo → K + (hi - lo - K) = hi - lo ∧
      (hi - lo - K) * (hi - lo - K) < 2^128) := by
  have a : 4 * lo < 2^66 := by omega
  have p := Nat.mul_lt_mul_of_lt_of_lt a k
  exact ⟨by omega, by omega, a, p,
    fun _ => ⟨by omega, Nat.mul_self_lt_mul_self (show hi - lo - K < 2^64 by omega)⟩⟩

/-- The search in q and isqrt_u64 uses an exclusive upper endpoint. -/
def search (n lo hi : Nat) : Nat :=
  if 1 < hi - lo then
    let mid := lo + (hi - lo) / 2
    if mid * mid ≤ n then search n mid hi else search n lo mid
  else lo
termination_by hi - lo
decreasing_by all_goals omega

/-- The same invariant covers the 32-bit and 49-bit initial brackets. -/
structure Bracket (n lo hi : Nat) : Prop where
  lower : lo ≤ floorRoot n
  upper : floorRoot n < hi
  bound : hi ≤ 2^49

/-- The difference and the midpoint fit in uint64. Both source loop
    guards agree, and shifting by one gives the same half as division. -/
theorem search_safe (b : Bracket n lo hi) :
    let m := lo + (hi - lo) / 2
    lo + (hi - lo) = hi ∧ hi - lo < 2^64 ∧ lo + 1 < 2^64 ∧
    (lo + 1 < hi ↔ 1 < hi - lo) ∧ (hi - lo) >>> 1 = (hi - lo) / 2 ∧
    m < 2^49 ∧ m * m < 2^98 ∧ (1 < hi - lo → lo < m ∧ m < hi) := by
  have e := b.lower
  have f := b.upper
  have g := b.bound
  have t : lo + (hi - lo) / 2 < 2^49 := by omega
  exact ⟨by omega, by omega, by omega, by omega, Nat.shiftRight_eq_div_pow _ 1,
    t, Nat.mul_self_lt_mul_self t, by omega⟩

theorem search_exact (b : Bracket n lo hi) : search n lo hi = floorRoot n := by
  induction lo, hi using search.induct n with
  | case1 lo hi run mid le ih =>
    rw [search, if_pos run]
    exact (if_pos le).trans (ih ⟨le_floorRoot.mpr le, b.upper, b.bound⟩)
  | case2 lo hi run mid gt ih =>
    rw [search, if_pos run]
    have top : floorRoot n < mid := Nat.lt_of_not_ge (fun e => gt (le_floorRoot.mp e))
    have lt : mid < hi := by unfold mid; omega
    exact (if_neg gt).trans (ih ⟨b.lower, top, Nat.le_trans (Nat.le_of_lt lt) b.bound⟩)
  | case3 lo hi stop =>
    rw [search, if_neg stop]
    have := b.lower
    have := b.upper
    omega

private theorem root_upper {m : Nat} (h : n < m * m) : floorRoot n < m :=
  Nat.lt_of_not_ge fun ge => Nat.not_le.mpr h (le_floorRoot.mp ge)

/-- The helper isqrt_u64 and the final uint64 multiplication in the
    perfect-square test. -/
theorem isqrt_exact (h : n < 2^64) :
    search n 0 (2^32) = floorRoot n ∧
    floorRoot n < 2^32 ∧ floorRoot n * floorRoot n < 2^64 := by
  have t : floorRoot n < 2^32 := root_upper h
  exact ⟨search_exact ⟨Nat.zero_le _, t, by decide⟩, t, Nat.mul_self_lt_mul_self t⟩

def qWord (K x : Nat) : Nat := search (4 * K * x) 0 (2^49)

theorem q_safe (k : K < 2^32) (a : x < 2^64) :
    4 * K < 2^34 ∧ 4 * K * x < 2^98 ∧ qWord K x < 2^49 ∧
    qWord K x = floorRoot (4 * K * x) := by
  have f : 4 * K < 2^34 := by omega
  have g : 4 * K * x < 2^98 := by
    have := Nat.mul_lt_mul_of_lt_of_lt f a
    exact this
  have t : floorRoot (4 * K * x) < 2^49 := root_upper g
  unfold qWord
  rw [search_exact ⟨Nat.zero_le _, t, Nat.le_refl _⟩]
  exact ⟨f, g, t, rfl⟩

/-- The domain after the command-line, radius and inner-square checks. -/
structure Valid (K r R : Nat) : Prop where
  pos : 0 < K
  k32 : K < 2^32
  inner : K ≤ r * r
  radii : r < R
  r32 : R < 2^32

private theorem cast_sq (x : Nat) : (x : Int) ^ 2 = ↑(x * x) := by
  rw [Int.natCast_mul]
  grind

/-- In the annulus the two guard calls implement the paper's collars. -/
theorem geo_exact {P : Point → Prop} {p : Point} (h : Ring P r R p) (K : Nat) :
    (radialGap (r * r) (normSq p).toNat K ↔ Inner P K r R p) ∧
    (radialGap (normSq p).toNat (R * R) K ↔ Outer P K r R p) := by
  have a := h.2.1
  have b := h.2.2
  have nn := normSq_nonneg p
  rw [cast_sq] at a b
  rw [radial_exact, radial_exact, Inner, Outer, cast_sq, cast_sq, Int.toNat_of_nonneg nn]
  exact ⟨and_congr_left' ⟨fun _ => h, fun _ => by omega⟩,
         and_congr_left' ⟨fun _ => h, fun _ => by omega⟩⟩

/-- A−1 and B+1 are evaluated before widening. A+K and B+K
    already fit in uint64, even at the last admissible radius. -/
theorem inputs_safe (v : Valid K r R) :
    0 < r ∧ 1 ≤ r * r ∧ r * r < R * R ∧
    R * R + 1 < 2^64 ∧ R * R + K < 2^64 := by
  have a := v.pos
  have b := v.k32
  have c := v.inner
  have d := Nat.mul_self_lt_mul_self v.radii
  have e := Nat.mul_self_le_mul_self (show R ≤ 2^32 - 1 by have := v.r32; omega)
  have pos : 0 < r := by
    by_cases z : r = 0
    · rw [z] at c
      omega
    · omega
  omega

/-- Both outer subtractions are safe, including at B+1. Indeed
    B−K ≥ 2r+1, hence (B−K)² ≥ 4K. -/
theorem outer_sub_safe (v : Valid K r R) (e : x ≤ R * R + 1) :
    qWord K x ≤ R * R + K := by
  have rr := v.inner
  have step := Nat.mul_self_le_mul_self (show r + 1 ≤ R from v.radii)
  have sq : (r + 1) * (r + 1) = r * r + 2 * r + 1 := by grind
  have sep : K + 2 * r ≤ R * R := by omega
  have bound : 4 * K * (R * R + 1) ≤ (R * R + K) * (R * R + K) := by
    obtain ⟨d, hd⟩ := Nat.exists_eq_add_of_le sep
    rw [hd]
    have id : 4 * K * (K + 2 * r + d + 1) + 4 * (r * r) + 4 * r * d + d * d =
        (K + 2 * r + d + K) * (K + 2 * r + d + K) + 4 * K := by grind
    omega
  have size := (inputs_safe v).2.2.2.1
  rw [(q_safe v.k32 (Nat.lt_of_le_of_lt e size)).2.2.2]
  exact le_of_square_le (Nat.le_trans (floorRoot_spec _).1
    (Nat.le_trans (Nat.mul_le_mul_left (4 * K) e) bound))

/-- The loop first checks hi. Its counter stays wide through ++n,
    so even hi = UINT64_MAX is admissible. -/
def interval (lo hi : Nat) : Option (List Nat) :=
  if hi < 2^64 then some (List.range' lo (hi + 1 - lo)) else none

theorem interval_exact {xs : List Nat} (h : interval lo hi = some xs) :
    (n ∈ xs ↔ lo ≤ n ∧ n ≤ hi) ∧
    (n ∈ xs → n < 2^64 ∧ n + 1 < 2^128) := by
  unfold interval at h
  split at h
  · obtain rfl := Option.some.inj h
    rw [List.mem_range']
    simp only [Nat.one_mul]
    have mem : (∃ i, i < hi + 1 - lo ∧ n = lo + i) ↔ lo ≤ n ∧ n ≤ hi := by
      constructor
      · rintro ⟨i, hi', e⟩
        omega
      · intro bounds
        exact ⟨n - lo, by omega, by omega⟩
    rw [mem]
    omega
  · contradiction

def candI (K r : Nat) : Option (List Nat) :=
  let A := r * r
  interval (A + K + qWord K (A - 1)) (A + K + qWord K A)

def candO (K R : Nat) : Option (List Nat) :=
  let B := R * R
  interval (B + K - qWord K B) (B + K - qWord K (B + 1))

/-- Wide inner sums may exceed uint64. The checker rejects an
    unrepresentable upper endpoint before converting any candidate. -/
theorem inner_safe (v : Valid K r R) :
    let A := r * r
    A + K + qWord K (A - 1) < 2^128 ∧ A + K + qWord K A < 2^128 ∧
    (candI K r = none ↔ 2^64 ≤ A + K + qWord K A) := by
  obtain ⟨_, _, lt, _, s⟩ := inputs_safe v
  have a := (q_safe v.k32 (show r * r - 1 < 2^64 by omega)).2.2.1
  have b := (q_safe v.k32 (show r * r < 2^64 by omega)).2.2.1
  dsimp only [candI, interval]
  split <;> simp <;> omega

/-- The outer loop may have crossed endpoints, but can never overflow. -/
theorem outer_safe (v : Valid K r R) : ∃ xs, candO K R = some xs := by
  have h := (inputs_safe v).2.2.2.2
  dsimp only [candO, interval]
  rw [if_pos (by omega)]
  exact ⟨_, rfl⟩

private theorem q_agrees (k : K < 2^32) (e : x < 2^64) :
    (qWord K x : Int) = q K x := by
  rw [(q_safe k e).2.2.2]
  unfold q
  have eq : 4 * (K : Int) * x = ↑(4 * K * x) := by simp
  rw [eq, Int.toNat_natCast]

/-- Successful inner enumeration contains exactly the integer squared
    norms of the half-open band in Appendix E.2. -/
theorem inner_exact (v : Valid K r R) {xs : List Nat} (h : candI K r = some xs) :
    n ∈ xs ↔ InnerBand K r n := by
  obtain ⟨pos, one, lt, size, _⟩ := inputs_safe v
  have a := q_agrees v.k32 (show r * r - 1 < 2^64 by omega)
  have b := q_agrees v.k32 (show r * r < 2^64 by omega)
  rw [Int.natCast_sub one, Int.natCast_one] at a
  unfold candI at h
  rw [(interval_exact h).1, inner_band_iff (by omega) (by omega), cast_sq, ← a, ← b]
  omega

/-- This equivalence also covers an empty outer list. The two guards
    against underflow are needed before passing to integer subtraction. -/
theorem outer_exact (v : Valid K r R) {xs : List Nat} (h : candO K R = some xs) :
    n ∈ xs ↔ OuterBand K R n := by
  obtain ⟨_, _, lt, size, _⟩ := inputs_safe v
  have a := q_agrees v.k32 (show R * R < 2^64 by omega)
  have b := q_agrees v.k32 size
  rw [Int.natCast_add, Int.natCast_one] at b
  have l := outer_sub_safe v (show R * R ≤ R * R + 1 by omega)
  have u := outer_sub_safe v (Nat.le_refl _)
  have bound : (K : Int) ≤ (R : Int) ^ 2 := by
    rw [cast_sq]
    have := v.inner
    omega
  unfold candO at h
  rw [(interval_exact h).1, outer_band_iff (by omega) bound, cast_sq, ← a, ← b]
  omega

/-- The interval loops together push at most four words. -/
theorem candidate_counts (v : Valid K r R) {xs ys : List Nat}
    (i : candI K r = some xs) (o : candO K R = some ys) :
    xs.length ≤ 3 ∧ ys.length ≤ 1 := by
  obtain ⟨_, one, lt, size, _⟩ := inputs_safe v
  have k := v.inner
  have l : K - 1 ≤ qWord K (r * r - 1) := by
    rw [(q_safe v.k32 (show r * r - 1 < 2^64 by omega)).2.2.2, le_floorRoot]
    exact Nat.mul_le_mul (by omega) (by omega)
  have b : qWord K (r * r) ≤ qWord K (r * r - 1) + 2 := by
    let t := qWord K (r * r - 1)
    have h : 4 * K * (r * r - 1) < (t + 1) * (t + 1) := by
      unfold t
      rw [(q_safe v.k32 (show r * r - 1 < 2^64 by omega)).2.2.2]
      exact (floorRoot_spec _).2
    have eq : (t + 3) * (t + 3) = (t + 1) * (t + 1) + 4 * (t + 1) + 4 := by grind
    have diff : 4 * K * (r * r - 1) + 4 * K = 4 * K * (r * r) := by
      rw [← Nat.mul_succ, Nat.succ_eq_add_one, Nat.sub_add_cancel one]
    rw [(q_safe v.k32 (show r * r < 2^64 by omega)).2.2.2]
    exact Nat.le_of_lt_succ (root_upper (m := t + 3) (by omega))
  have m : qWord K (R * R) ≤ qWord K (R * R + 1) := by
    rw [(q_safe v.k32 (show R * R < 2^64 by omega)).2.2.2, (q_safe v.k32 size).2.2.2,
      le_floorRoot]
    exact Nat.le_trans (floorRoot_spec _).1 (Nat.mul_le_mul_left _ (Nat.le_succ _))
  have len {a b : Nat} {l : List Nat} (h : interval a b = some l) :
      l.length = b + 1 - a := by
    unfold interval at h
    split at h
    · obtain rfl := Option.some.inj h
      exact List.length_range'
    · contradiction
  unfold candI at i
  unfold candO at o
  rw [len i, len o]
  omega

/-- The remaining mathematical test on the two lists is exactly
    absence of a Gaussian-prime norm. -/
theorem clean_iff (v : Valid K r R) {xs ys : List Nat}
    (i : candI K r = some xs) (o : candO K R = some ys) :
    Clean K r R ↔ ∀ n : Nat, (n ∈ xs ∨ n ∈ ys) → ¬ ∃ p, GPrime p ∧ normSq p = n := by
  constructor
  · rintro h n mem ⟨p, hp, eq⟩
    apply h p hp
    rw [eq, ← inner_exact v i, ← outer_exact v o]
    exact mem
  · intro h p hp band
    have eq := Int.toNat_of_nonneg (normSq_nonneg p)
    apply h (normSq p).toNat _ ⟨p, hp, eq.symm⟩
    rw [inner_exact v i, outer_exact v o, eq]
    exact band

/-! ## Three checks at the boundaries of the contract -/

private theorem q_squares {d : Nat} (k : K < 2^32) (e : x < 2^64)
    (l : d * d ≤ 4 * K * x) (u : 4 * K * x < (d + 1) * (d + 1)) :
    qWord K x = d := by
  rw [(q_safe k e).2.2.2]
  exact Nat.le_antisymm (Nat.le_of_lt_succ (root_upper u)) (le_floorRoot.mpr l)

/-- For a step of two, r+2 = 2^32 puts the last inner candidate
    exactly one past the largest uint64. -/
theorem rejected_inner :
    Valid 4 (2^32 - 2) (2^32 - 1) ∧ candI 4 (2^32 - 2) = none := by
  have v : Valid 4 (2^32 - 2) (2^32 - 1) :=
    ⟨by decide, by decide, by decide, by decide, by decide⟩
  refine ⟨v, (inner_safe v).2.2.mpr ?_⟩
  rw [q_squares (d := 4 * (2^32 - 2)) (by decide) (by decide) (by decide) (by decide)]
  decide

/-- When K = 2 and R = 7 the inclusive endpoints are 32 and 31. -/
theorem empty_outer : Valid 2 2 7 ∧ candO 2 7 = some [] := by
  refine ⟨⟨by decide, by decide, by decide, by decide, by decide⟩, ?_⟩
  dsimp only [candO]
  rw [q_squares (d := 19) (by decide) (by decide) (by decide) (by decide),
      q_squares (d := 20) (by decide) (by decide) (by decide) (by decide)]
  decide

/-- At r² = K the lower radicand vanishes. The inner list has three
    entries, outside the strict r > √K hypothesis of square_bands. -/
theorem unit_candidates :
    Valid 1 1 3 ∧ candI 1 1 = some [2, 3, 4] ∧ candO 1 3 = some [4] := by
  refine ⟨⟨by decide, by decide, by decide, by decide, by decide⟩, ?_⟩
  dsimp only [candI, candO]
  rw [q_squares (d := 0) (by decide) (by decide) (by decide) (by decide),
      q_squares (d := 2) (by decide) (by decide) (by decide) (by decide),
      q_squares (d := 6) (by decide) (by decide) (by decide) (by decide),
      q_squares (d := 6) (by decide) (by decide) (by decide) (by decide)]
  decide

private theorem small_sq {a : Int} (l : 0 ≤ a) (u : a ≤ 3) :
    (a = 0 ∧ a ^ 2 = 0) ∨ (a = 1 ∧ a ^ 2 = 1) ∨
    (a = 2 ∧ a ^ 2 = 4) ∨ (a = 3 ∧ a ^ 2 = 9) := by
  have cases : a = 0 ∨ a = 1 ∨ a = 2 ∨ a = 3 := by omega
  rcases cases with rfl | rfl | rfl | rfl <;> decide

/-- All three Gaussian primes in the closed octant annulus. -/
theorem unit_primes (p : Point) :
    Ring (Oct GPrime) 1 3 p ↔ p = (0, 3) ∨ p = (1, 1) ∨ p = (1, 2) := by
  constructor
  · obtain ⟨a, b⟩ := p
    rintro ⟨⟨prime, lo, ord⟩, _, high⟩
    have lower := prime_norm_lower prime
    have residue := gprime_norm prime
    simp only [normSq] at high lower residue
    change 0 ≤ a at lo
    change a ≤ b at ord
    have upper : b ≤ 3 := by
      have := sq_nonneg a
      apply Int.le_of_not_gt
      intro big
      have := sq_strict (x := 3) (by decide) big
      omega
    have sa := small_sq lo (by omega)
    have sb := small_sq (by omega : 0 ≤ b) upper
    simp only [Prod.mk.injEq]
    omega
  · rintro (rfl | rfl | rfl)
    · exact ⟨⟨prime_three_i, by decide, by decide⟩, by decide, by decide⟩
    · exact ⟨⟨prime_one_add_i, by decide, by decide⟩, by decide, by decide⟩
    · exact ⟨⟨prime_one_add_two_i, by decide, by decide⟩, by decide, by decide⟩

/-- Only the candidate 2 is a Gaussian-prime norm, witnessed by 1+i. -/
theorem unit_bad_norm (n : Nat) :
    ((n ∈ [2, 3, 4] ∨ n ∈ [4]) ∧ ∃ p, GPrime p ∧ normSq p = n) ↔ n = 2 := by
  constructor
  · rintro ⟨mem, p, hp, eq⟩
    have := gprime_norm hp
    simp at mem
    omega
  · rintro rfl
    exact ⟨.inl (by decide), (1, 1), prime_one_add_i, by decide⟩

/-- The one-edge positive control (1,1) to (1,2). -/
theorem unit_crossing : Crosses (Oct GPrime) 1 1 3 := by
  have a := (unit_primes (1, 1)).mpr (by decide)
  have b := (unit_primes (1, 2)).mpr (by decide)
  exact ⟨(1, 1), (1, 2), ⟨a, by decide⟩, ⟨b, by decide⟩,
    Reach.single ⟨a, b, by decide, by decide⟩⟩

/-- The same row deliberately fails the boundary test. -/
theorem unit_not_clean : ¬ Clean 1 1 3 := by
  obtain ⟨v, i, o⟩ := unit_candidates
  exact fun h => (clean_iff v i o).mp h 2 (.inl (by decide))
    ⟨(1, 1), prime_one_add_i, by decide⟩

end TileOp.OracleRange
