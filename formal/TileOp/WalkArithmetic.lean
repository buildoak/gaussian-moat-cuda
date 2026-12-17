import TileOp.Barrier
import TileOp.Local

/-!
# How can the search and the path checker agree?

The search in `verification/direct-walk/` uses a packed bitmap, tests
integer jumps and squares a positive difference. Its separate checker
uses integer square roots. We relate both ways of computing the last
outer radius to the closed collars in §4.

These are statements about the mathematics of the tests. The coordinates
of a path and the execution of the search require separate checks.
-/

namespace TileOp.WalkArithmetic
open TileOp.Radial TileOp.Local

private theorem sq_mod_two (x : Int) : x ^ 2 % 2 = x % 2 := by
  rw [show x ^ 2 = x * x by grind, Int.mul_emod]
  rcases (show x % 2 = 0 ∨ x % 2 = 1 by omega) with h | h <;> rw [h] <;> decide

/-- Every prime outside the exceptional norm 2 has odd coordinate sum. -/
theorem odd_sum {p : Point} (pr : GPrime p) (away : 2 < normSq p) :
    (p.1 + p.2) % 2 = 1 := by
  rcases pr with ⟨_, _, prime⟩ | ⟨_, _, _⟩ | ⟨_, _, _⟩
  · have h : (normSq p).toNat % 2 ≠ 0 := by
      intro even
      have := prime.2 2 (Nat.dvd_of_mod_eq_zero even)
      omega
    have hx := sq_mod_two p.1
    have hy := sq_mod_two p.2
    unfold normSq at h away
    omega
  · omega
  · omega

def directions (K : Int) := (box 6).filter fun d =>
  decide (0 < norm d ∧ norm d ≤ K ∧ norm d % 2 = 0)

theorem direction_counts :
    (directions 36).length = 60 ∧ (directions 40).length = 68 := by decide +kernel

/-- Enumeration of even squared lengths in the 13 by 13 box misses no
    genuine jump away from the exceptional norm. -/
theorem direction_iff {K : Int} {p q : Point}
    (hk : K ≤ 40) (hp : GPrime p) (hq : GPrime q)
    (ap : 2 < normSq p) (aq : 2 < normSq q) :
    offset p q ∈ directions K ↔ p ≠ q ∧ distSq p q ≤ K := by
  unfold directions
  rw [List.mem_filter, decide_eq_true_eq, offset_norm]
  constructor
  · rintro ⟨_, pos, le, _⟩
    refine ⟨?_, le⟩
    intro eq
    subst q
    simp [distSq] at pos
  · rintro ⟨ne, le⟩
    have hb := bounds_of_distSq (C := 6) (by decide) (by omega) le
    have dx := (axis_mem 6 (q.1 - p.1)).mpr (by omega)
    have dy := (axis_mem 6 (q.2 - p.2)).mpr (by omega)
    refine ⟨List.mem_flatMap.mpr ⟨_, dx, List.mem_map.mpr ⟨_, dy, rfl⟩⟩, ?_, le, ?_⟩
    · apply Int.lt_of_not_ge
      intro zero
      have := bounds_of_distSq (C := 0) (by decide) (by decide) zero
      exact ne (Prod.ext (by omega) (by omega))
    · have op := odd_sum hp ap
      have oq := odd_sum hq aq
      have dx₂ := sq_mod_two (p.1 - q.1)
      have dy₂ := sq_mod_two (p.2 - q.2)
      unfold distSq
      omega

/-- The search checks the bitmap *before* testing primality. All probes,
    including composite sites, must therefore have the correct parity. -/
theorem probe_odd {K : Int} {p q : Point} (hp : GPrime p) (ap : 2 < normSq p)
    (step : offset p q ∈ directions K) : (q.1 + q.2) % 2 = 1 := by
  rw [directions, List.mem_filter, decide_eq_true_eq, offset_norm] at step
  have even := step.2.2.2
  have op := odd_sum hp ap
  have dx := sq_mod_two (p.1 - q.1)
  have dy := sq_mod_two (p.2 - q.2)
  unfold distSq at even
  omega

/-- Within a 128 by 128 block, each x coordinate selects one word of
    64 bits. Parity distinguishes the two y coordinates in a bit position. -/
theorem bit_injective {x y u v : Nat}
    (hxy : (x+y)%2 = 1) (huv : (u+v)%2 = 1)
    (blockX : x/128 = u/128) (blockY : y/128 = v/128)
    (word : x%128 = u%128) (bit : (y%128)/2 = (v%128)/2) : x = u ∧ y = v := by
  omega

def cutoff (n t K : Int) :=
  if SqrtSumLE ((t+7)^2) n K then t+7 else t+6

/-- Assume t is the integer square root of the tip norm n. Only the
    integer t + 7 is in doubt when 36 ≤ K < 49. -/
theorem cutoff_exact {n K t r : Int}
    (ht : 0 ≤ t) (tl : t^2 ≤ n) (tu : n < (t+1)^2)
    (kl : 36 ≤ K) (ku : K < 49) (hr : 0 ≤ r) :
    SqrtSumLE (r^2) n K ↔ r ≤ cutoff n t K := by
  have hn := Int.le_trans (sq_nonneg _) tl
  have hk : 0 ≤ K := by omega
  have low : SqrtSumLE ((t+6)^2) n K :=
    (sqrtSumLE_add t 6).mono (sq_nonneg _) (sq_nonneg _) (Int.le_refl _) tl kl
  have high : ¬ SqrtSumLE ((t+8)^2) n K := by
    intro h
    have bad := (sqrtSumLE_radii (ri := t+1) (ro := t+8) hk (by omega) (by omega)).mp
      (h.mono hn hk (Int.le_refl _) (Int.le_of_lt tu) (Int.le_refl _))
    rw [show t + 8 - (t + 1) = 7 by omega] at bad
    omega
  constructor
  · intro h
    have le : r < t+8 := by
      apply Int.lt_of_not_ge
      intro big
      exact high (h.mono hn hk (sq_mono (by omega) big) (Int.le_refl _) (Int.le_refl _))
    unfold cutoff
    split
    · omega
    · rename_i no
      have : r ≠ t+7 := fun e => no (e ▸ h)
      omega
  · intro h
    unfold cutoff at h
    split at h
    · rename_i yes
      exact yes.mono hn hk (sq_mono hr h) (Int.le_refl _) (Int.le_refl _)
    · exact low.mono hn hk (sq_mono hr h) (Int.le_refl _) (Int.le_refl _)

/-- Characterization of the integer square root, shared by all three
    Python tests below. -/
def IsRoot (x t : Int) : Prop := 0 ≤ t ∧ t^2 ≤ x ∧ x < (t+1)^2

private theorem root_le {x t d : Int} (h : IsRoot x t) (hd : 0 ≤ d) :
    d^2 ≤ x ↔ d ≤ t := by
  rcases h with ⟨lo, le, hi⟩
  constructor
  · intro yes
    apply Int.le_of_not_gt
    intro bad
    have := sq_mono (show 0 ≤ t+1 by omega) (show t+1 ≤ d by omega)
    omega
  · exact fun yes => Int.le_trans (sq_mono hd yes) le

/-- For the inner collar take y = r², x = vertex norm.
    The same identity applies to x = outer radius squared, y = tip norm. -/
theorem inner_floor {x y K t : Int} (h : IsRoot (4*y*K) t) :
    SqrtSumLE x y K ↔ x ≤ y + K + t := by
  have ht := h.1
  by_cases easy : x ≤ y + K
  · exact ⟨fun _ => by omega, fun _ => Or.inl easy⟩
  unfold SqrtSumLE
  rw [or_iff_right easy, root_le h (by omega)]
  omega

/-- The outer collar uses a lower bound on the squared norm.
    This is the integer-root formulation of the outer test of §4. -/
theorem outer_floor {x n K t : Int} (hk : 0 ≤ K) (kn : K ≤ n)
    (nx : n ≤ x) (h : IsRoot (4*x*K) t) :
    SqrtSumLE x n K ↔ x + K - t ≤ n := by
  have eq : (x - n - K)^2 - 4*n*K = (x - n + K)^2 - 4*x*K := by grind
  have step := root_le h (show 0 ≤ x - n + K by omega)
  rw [sqrtSumLE_iff_squared hk kn nx]
  omega

/-- In the verifier the second integer square root is taken *after*
    adding the cross term. This yields the same cutoff as the search. -/
theorem checker_cutoff {n t K u v : Int}
    (tn : IsRoot n t) (kl : 36 ≤ K) (ku : K < 49)
    (hu : IsRoot (4*n*K) u) (hv : IsRoot (n+K+u) v) :
    cutoff n t K = v := by
  have agree (r : Int) (hr : 0 ≤ r) : r ≤ cutoff n t K ↔ r ≤ v := by
    rw [← cutoff_exact tn.1 tn.2.1 tn.2.2 kl ku hr, inner_floor hu, root_le hv hr]
  have pos : 0 ≤ cutoff n t K := by
    have := tn.1
    unfold cutoff
    split <;> omega
  exact Int.le_antisymm ((agree _ pos).mp (Int.le_refl _))
    ((agree v hv.1).mpr (Int.le_refl _))

/-- At radius at most 10^9 the extra cutoff probe reaches at most 10^9+7. -/
theorem radial_bounds {x y k : Nat} (hx : x ≤ 1000000007^2)
    (hy : y ≤ 1000000007^2) (hk : k ≤ 40) :
    y+k < 2^64 ∧ (x-y-k)^2 < 2^128 ∧ 4*y*k < 2^128 := by
  have le := Nat.mul_le_mul (show x-y-k ≤ 1000000007^2 by omega)
    (show x-y-k ≤ 1000000007^2 by omega)
  have rhs := Nat.mul_le_mul (show 4*y ≤ 4*(1000000007^2) by omega) hk
  rw [Nat.pow_two (x-y-k)]
  omega

/-- Both multiplication inputs are reduced residues, q is a low word. -/
theorem correction_bounds {a b n q : Nat} (hn : n ≤ 10^18)
    (ha : a < n) (hb : b < n) (hq : q < 2^64) :
    a*b + q*n < 2^128 ∧ a*b + q*n < (2*n)*2^64 := by
  have ab := Nat.mul_le_mul (show a ≤ 10^18 by omega) (show b ≤ 10^18 by omega)
  have qn := Nat.mul_le_mul (show q ≤ 2^64 by omega) hn
  have an := Nat.mul_le_mul (show a ≤ n by omega) (show b ≤ 10^18 by omega)
  have ub := Nat.mul_le_mul (show q ≤ 2^64 by omega) (Nat.le_refl n)
  omega

/-- Two small K = 40 searches take different branches of the cutoff.
    The last two values are the published K = 36 endpoints. -/
theorem control :
    cutoff 731025183315788897 855000107 40 = 855000113 ∧
    cutoff 731025678480888233 855000396 40 = 855000403 ∧
    cutoff 5295808621046761 72772306 36 = 72772312 ∧
    cutoff 6402525242690821 80015781 36 = 80015787 := by
  unfold cutoff
  decide

end TileOp.WalkArithmetic
