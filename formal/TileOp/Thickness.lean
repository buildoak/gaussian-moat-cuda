import TileOp.Grid
import TileOp.Radial

/-!
# The annulus width check

Section 4 asks for W > S√2 + 2√K. Both command-line programs square
this comparison and round √(2K) upwards in the cross term. The library
also offers a stricter check which rounds √2 and √K separately.

How much does the first rounding cost? At most two integer units
of width for any S and K. For the five cases below it costs at most one.
-/

namespace TileOp.Thickness

open Radial

variable {S K W r R : Nat}

/-- The width condition in (4.1), using squared lengths. -/
def Exact (S K W : Nat) : Prop :=
  ¬ SqrtSumLE ((W : Int)^2) (2 * (S : Int)^2) (4 * (K : Int))

/-- The integer on the right of the two command-line comparisons. -/
def rhs (S K : Nat) := 2 * (S*S) + 4*S * Grid.ceilRoot (2*K) + 4*K

def CLI (S K W : Nat) : Prop := rhs S K < W*W

/-- The separate test available when the library is called in strict mode. -/
def Library (S K W : Nat) : Prop :=
  S * Grid.ceilRoot 2 + 2 * Grid.ceilRoot K < W

/-! ## Floor the entire cross term for an exact test -/

private theorem sum_iff (x a b : Nat) :
    SqrtSumLE x a b ↔ x ≤ a+b + Grid.floorRoot (4*a*b) := by
  by_cases le : x ≤ a+b
  · exact ⟨fun _ => by omega, fun _ => .inl (by omega)⟩
  have diff : (x : Int) - a - b = ((x - (a+b) : Nat) : Int) := by omega
  have sq (n : Nat) : (n : Int)^2 = ((n*n : Nat) : Int) := by simp [Int.pow_succ]
  have prod : 4 * (a : Int) * b = ((4*a*b : Nat) : Int) := by simp
  rw [SqrtSumLE, or_iff_right (show ¬ (x : Int) ≤ a+b by omega), diff, sq, prod,
    Int.ofNat_le, ← Grid.le_floorRoot]
  omega

def exactRhs (S K : Nat) :=
  2 * (S*S) + 4*K + Grid.floorRoot (4 * (2 * (S*S)) * (4*K))

theorem exact_iff : Exact S K W ↔ exactRhs S K < W*W := by
  have w : (W : Int)^2 = ((W*W : Nat) : Int) := by simp [Int.pow_succ]
  have s : 2 * (S : Int)^2 = ((2 * (S*S) : Nat) : Int) := by simp [Int.pow_succ]
  have k : 4 * (K : Int) = ((4*K : Nat) : Int) := by simp
  rw [Exact, w, s, k, sum_iff, Nat.not_le, exactRhs]

/-- The integer printed after "required >" is the largest width that
    fails the command-line check. -/
theorem cli_iff : CLI S K W ↔ Grid.floorRoot (rhs S K) < W := by
  rw [CLI, ← Nat.not_le, ← Nat.not_le (a := W), Grid.le_floorRoot]

/-! ## Rounding upwards cannot admit a narrow annulus -/

theorem bounds (S K : Nat) :
    exactRhs S K ≤ rhs S K ∧ rhs S K ≤ exactRhs S K + 4*S := by
  let a := Grid.ceilRoot (2*K)
  let b := Grid.floorRoot (2*K)
  let n := 4 * (2 * (S*S)) * (4*K)
  have eq : n = (4*S)*(4*S) * (2*K) := by unfold n; grind
  have sq (x : Nat) : (4*S*x)*(4*S*x) = (4*S)*(4*S) * (x*x) := by grind
  have small : 4*S*b ≤ Grid.floorRoot n := by
    rw [Grid.le_floorRoot, sq, eq]
    exact Nat.mul_le_mul_left _ (Grid.floorRoot_spec _).1
  have large : Grid.floorRoot n ≤ 4*S*a := by
    apply Grid.le_of_square_le
    apply Nat.le_trans (Grid.floorRoot_spec n).1
    rw [sq, eq]
    exact Nat.mul_le_mul_left _ (Grid.ceilRoot_le.mp (Nat.le_refl a))
  have step : a ≤ b+1 := Grid.ceilRoot_le.mpr (Nat.le_of_lt (Grid.floorRoot_spec _).2)
  have gap := Nat.mul_le_mul_left (4*S) step
  rw [Nat.mul_succ] at gap
  change 2 * (S*S) + 4*K + Grid.floorRoot n ≤ 2 * (S*S) + 4*S*a + 4*K ∧
    2 * (S*S) + 4*S*a + 4*K ≤ 2 * (S*S) + 4*K + Grid.floorRoot n + 4*S
  omega

theorem conservative (pass : CLI S K W) : Exact S K W :=
  exact_iff.mpr (Nat.lt_of_le_of_lt (bounds S K).1 pass)

/-- In the notation of the annulus constructor, the guard on the
    unsigned difference supplies the required signed comparison. -/
theorem annulus_width {k : Int} (hk : 0 ≤ k) (order : r < R)
    (pass : CLI S k.toNat (R-r)) :
    ¬ SqrtSumLE (((R : Int) - r)^2) (2 * (S : Int)^2) (4*k) := by
  have ok := conservative pass
  rw [Exact, Int.ofNat_sub (Nat.le_of_lt order), Int.toNat_of_nonneg hk] at ok
  exact ok

theorem two_more (valid : Exact S K W) : CLI S K (W+2) := by
  have strict := exact_iff.mp valid
  have le : S ≤ W := by
    apply Grid.le_of_square_le
    unfold exactRhs at strict
    omega
  have := (bounds S K).2
  rw [CLI, show (W+2)*(W+2) = W*W + 4*W + 4 by grind]
  omega

/-! ## Integer guards -/

private theorem floor_eq {n x : Nat} (lo : x*x ≤ n) (hi : n < (x+1)*(x+1)) :
    Grid.floorRoot n = x := by
  have := Grid.le_floorRoot.mpr lo
  have := mt Grid.le_floorRoot.mp (Nat.not_le.mpr hi)
  omega

private theorem ceil_eq {n x : Nat} (lo : (x-1)*(x-1) < n) (hi : n ≤ x*x) :
    Grid.ceilRoot n = x := by
  have := Grid.ceilRoot_le.mpr hi
  have := mt Grid.ceilRoot_le.mp (Nat.not_le.mpr lo)
  omega

/-- The square check in ceil_isqrt. The integer floor root is
    incremented exactly when its square misses the input. -/
theorem ceil_from_floor (n : Nat) :
    (if Grid.floorRoot n * Grid.floorRoot n = n then Grid.floorRoot n
      else Grid.floorRoot n + 1) = Grid.ceilRoot n := by
  obtain ⟨lo, hi⟩ := Grid.floorRoot_spec n
  split
  next sq =>
    exact Nat.le_antisymm
      (Grid.le_of_square_le (Nat.le_trans lo (Grid.ceilRoot_le.mp (Nat.le_refl _))))
      (Grid.ceilRoot_le.mpr (Nat.le_of_eq sq.symm))
  next miss =>
    exact (ceil_eq (by rw [Nat.add_sub_cancel]; omega) (Nat.le_of_lt hi)).symm

/-- The compiled tile side is 256 and the constants header requires
    0 < K < 10⁶. Even the error message can read the right side as
    signed 64-bit. The subtraction uses the ordered input radii. -/
theorem ranges (cap : K < 1000000) (order : r < R) (fits : R < 2^64) :
    2*K < 2^32 ∧ Grid.ceilRoot (2*K) ≤ 1415 ∧ rhs 256 K ≤ 5580028 ∧
    rhs 256 K < 2^63 ∧ (R-r)*(R-r) < 2^128 := by
  have bound : Grid.ceilRoot (2*K) ≤ 1415 := Grid.ceilRoot_le.mpr (by omega)
  have small : R-r < 2^64 := by omega
  have sq := Nat.mul_lt_mul_of_lt_of_lt small small
  unfold rhs
  omega

private theorem two : Grid.ceilRoot 2 = 2 := ceil_eq (by decide) (by decide)

/-- The optional library test implies the command-line test. -/
theorem library_implies_cli (pass : Library S K W) : CLI S K W := by
  rw [Library, two] at pass
  let b := Grid.ceilRoot K
  have k : K ≤ b*b := Grid.ceilRoot_le.mp (Nat.le_refl _)
  have a : Grid.ceilRoot (2*K) ≤ 2*b := by
    rw [Grid.ceilRoot_le, show (2*b)*(2*b) = 4*(b*b) by grind]
    omega
  have cross := Nat.mul_le_mul_left (4*S) a
  have high := Nat.mul_lt_mul_of_lt_of_lt pass pass
  have expand : (S*2 + 2*b)*(S*2 + 2*b) = 4*(S*S) + 4*S*(2*b) + 4*(b*b) := by grind
  rw [expand] at high
  unfold CLI rhs
  omega

/-! ## The first admissible integer width at S = 256 -/

def Widths (K E A L : Nat) : Prop :=
  ∀ W, (Exact 256 K W ↔ E ≤ W) ∧ (CLI 256 K W ↔ A ≤ W) ∧ (Library 256 K W ↔ L ≤ W)

private theorem first {x w : Nat} (lo : (w-1)*(w-1) ≤ x) (hi : x < w*w) (n : Nat) :
    x < n*n ↔ w ≤ n := by
  have low := Grid.le_floorRoot.mpr lo
  have high := mt Grid.le_floorRoot.mp (Nat.not_le.mpr hi)
  have test := Grid.le_floorRoot (a := n) (n := x)
  omega

/-- The three witnesses are ⌊√(32 S² K)⌋, ⌈√(2K)⌉ and ⌈√K⌉.
    Check adjacent squares for each and bracket both squared tests. -/
private theorem check {K E A L : Nat} (f a b : Nat)
    (facts :
      let n := 4 * (2 * (256*256)) * (4*K)
      let x := 2 * (256*256) + 4*K + f
      let y := 2 * (256*256) + 4*256*a + 4*K
      f*f ≤ n ∧ n < (f+1)*(f+1) ∧
      (a-1)*(a-1) < 2*K ∧ 2*K ≤ a*a ∧ (b-1)*(b-1) < K ∧ K ≤ b*b ∧
      (E-1)*(E-1) ≤ x ∧ x < E*E ∧ (A-1)*(A-1) ≤ y ∧ y < A*A ∧
      L = 256*2 + 2*b + 1) :
    Widths K E A L := by
  obtain ⟨f₁, f₂, a₁, a₂, b₁, b₂, e₁, e₂, c₁, c₂, rfl⟩ := facts
  intro W
  rw [exact_iff, exactRhs, floor_eq f₁ f₂, CLI, rhs, ceil_eq a₁ a₂, Library, two, ceil_eq b₁ b₂]
  exact ⟨first e₁ e₂ W, first c₁ c₂ W, Iff.rfl⟩

theorem k26 : Widths 26 373 374 525 := check 7384 8 6 (by decide)
theorem k32 : Widths 32 374 374 525 := check 8192 8 6 (by decide)
theorem k34 : Widths 34 374 375 525 := check 8444 9 6 (by decide)
theorem k36 : Widths 36 375 375 525 := check 8688 9 6 (by decide)
theorem k40 : Widths 40 375 375 527 := check 9158 9 7 (by decide)

/-- A mathematical example attaining the two-unit loss. This makes
    no assumption about the availability of a build for K = 41. -/
theorem sharp : Widths 41 375 377 527 := check 9272 10 7 (by decide)

/-- Two exact widths lost by rounding up the cross term. -/
theorem rejected :
    (Exact 256 26 373 ∧ ¬ CLI 256 26 373) ∧ (Exact 256 34 374 ∧ ¬ CLI 256 34 374) := by
  rw [(k26 _).1, (k26 _).2.1, (k34 _).1, (k34 _).2.1]
  decide

/-- Rounding down √(2K) or substituting ⌈√K⌉ can admit a bad width.
    Both would accept 374 at K = 36. -/
theorem weak_rounding :
    2*(256*256) + 4*256*Grid.floorRoot (2*36) + 4*36 < 374*374 ∧
    2*(256*256) + 4*256*Grid.ceilRoot 36 + 4*36 < 374*374 ∧
    ¬ Exact 256 36 374 := by
  have f : Grid.floorRoot (2*36) = 8 := floor_eq (by decide) (by decide)
  have c : Grid.ceilRoot 36 = 6 := ceil_eq (by decide) (by decide)
  rw [f, c, (k36 _).1]
  decide

end TileOp.Thickness
