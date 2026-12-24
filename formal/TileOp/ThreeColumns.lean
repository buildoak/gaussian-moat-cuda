import TileOp.Height
import TileOp.WalkThreshold

/-!
# The three tallest columns in the width 15,782 calibration

The highest possible row count is 90. In any column of that height,
look at the top right corner of the first tile and the bottom left
corner of the last. Their distances from the origin constrain the
column and row indices sharply enough to list every extremizer.
-/

namespace TileOp.Grid
open Radial

/-- In units of one tile, let (u,t) be the first corner. The other
    is (u−1,t+88). Their squared radii pin down u+t exactly. -/
private theorem squeeze {u t : Int} (pos : 1 ≤ u) (cap : u ≤ 221015)
    (diag : u - 1 ≤ t) (lo : 97656250000 ≤ u ^ 2 + t ^ 2)
    (hi : (u - 1) ^ 2 + (t + 88) ^ 2 ≤ 97694784073) :
    u + t = 441941 ∧ 808 ≤ t - u ∧ t - u ≤ 813 := by
  have diff : (u - 1) ^ 2 + (t + 88) ^ 2 = u ^ 2 + t ^ 2 + 176 * t - 2 * u + 7745 :=
    by grind
  have tmax : t ≤ 221411 := by omega
  have umin : 220530 ≤ u := by
    apply Int.le_of_not_gt
    intro low
    have := sq_mono (by omega : 0 ≤ u) (by omega : u ≤ 220529)
    have := sq_mono (by omega : 0 ≤ t) tmax
    omega
  have lower : 2 * 97656250000 ≤ (u + t) ^ 2 + (t - u) ^ 2 := by
    rw [show (u + t) ^ 2 + (t - u) ^ 2 = 2 * (u ^ 2 + t ^ 2) by grind]
    omega
  have upper : (u + t + 87) ^ 2 + (t - u + 89) ^ 2 ≤ 2 * 97694784073 := by
    rw [show (u + t + 87) ^ 2 + (t - u + 89) ^ 2 =
      2 * ((u - 1) ^ 2 + (t + 88) ^ 2) by grind]
    omega
  have sum : u + t = 441941 := by
    have near := sq_le_of_abs_bound (u := t - u) (v := 881) (by omega)
    have := sq_nonneg (t - u + 89)
    rcases Int.lt_trichotomy (u + t) 441941 with small | same | big
    · have := sq_mono (by omega : 0 ≤ u + t) (by omega : u + t ≤ 441940)
      omega
    · exact same
    · have := sq_mono (by decide : (0 : Int) ≤ 441942 + 87)
        (by omega : 441942 + 87 ≤ u + t + 87)
      omega
  rw [sum] at lower upper
  refine ⟨sum, ?_, ?_⟩
  · apply Int.le_of_not_gt
    intro small
    have := sq_le_of_abs_bound (u := t - u) (v := 807) (by omega)
    omega
  · apply Int.le_of_not_gt
    intro big
    have := sq_mono (by decide : (0 : Int) ≤ 903) (by omega : 903 ≤ t - u + 89)
    omega

variable {i j : Nat}

/-- The two tiles need only be active. We bound the squared norms
    at their corners without assuming that the corners are in the annulus. -/
private theorem corners (low : Active 80000000 80015782 256 i j)
    (high : Active 80000000 80015782 256 i (j + 89)) :
    (i = 220563 ∧ j = 221376) ∨ (i = 220564 ∧ j = 221375) ∨
      (i = 220565 ∧ j = 221374) := by
  have cap := (exact_columns (by decide : 80000000 < 80015782)
    (by decide : 0 < 256)).mpr ⟨j, low⟩
  rw [show columnCount 80015782 256 = 221015 from
    Walk.shell_columns (w := 15782) (by decide) (by decide)] at cap
  obtain ⟨x,y,p,hx,hy⟩ := low
  obtain ⟨a,b,q,ha,hb⟩ := high
  have diag : i ≤ j + 1 := by
    have := hx.1
    have := p.1
    have := hy.2
    omega
  have scale (x : Nat) : x * 256 * (x * 256) = 65536 * x ^ 2 := by grind
  have lo := Nat.le_trans p.2.1
    (Nat.add_le_add (Nat.mul_self_le_mul_self hx.2) (Nat.mul_self_le_mul_self hy.2))
  have hi := Nat.le_trans
    (Nat.add_le_add (Nat.mul_self_le_mul_self ha.1) (Nat.mul_self_le_mul_self hb.1)) q.2.2
  rw [scale, scale] at lo hi
  have lower : (97656250000 : Int) ≤ ((i : Int) + 1) ^ 2 + ((j : Int) + 1) ^ 2 := by
    simpa only [Int.natCast_add, Int.natCast_pow, Int.natCast_one] using
      Int.ofNat_le.mpr (show 97656250000 ≤ (i + 1) ^ 2 + (j + 1) ^ 2 by omega)
  have upper : ((i : Int) + 1 - 1) ^ 2 + ((j : Int) + 1 + 88) ^ 2 ≤ 97694784073 := by
    rw [show (i : Int) + 1 - 1 = i by omega, show (j : Int) + 1 + 88 = j + 89 by omega]
    simpa only [Int.natCast_add, Int.natCast_pow] using
      Int.ofNat_le.mpr (show i ^ 2 + (j + 89) ^ 2 ≤ 97694784073 by omega)
  have := squeeze (by omega) (by omega) (by omega) lower upper
  omega

/-- Column and first row, both zero-based. The last row is j + 89. -/
theorem calibration_peaks :
    TowerPeak 80000000 80015782 256 i j 90 ↔
      (i = 220563 ∧ j = 221376) ∨ (i = 220564 ∧ j = 221375) ∨
        (i = 220565 ∧ j = 221374) := by
  have peak : TowerPeak 80000000 80015782 256 220563 221376 90 :=
    calibration_peak (W := 15782) (by decide) (by decide)
  constructor
  · rintro ⟨_,first,last⟩
    apply corners <;> rw [active_slice (by decide) (by decide),first,last] <;> omega
  · rintro (⟨rfl,rfl⟩ | ⟨rfl,rfl⟩ | ⟨rfl,rfl⟩)
    · exact peak
    · apply TowerPeak.of_corners (k := 221464) (by decide) (by decide) peak.1 <;>
        unfold InOctant <;> decide
    · apply TowerPeak.of_corners (k := 221463) (by decide) (by decide) peak.1 <;>
        unfold InOctant <;> decide

/-- Exactly three of the 221,015 columns attain the bound of 90. -/
theorem calibration_height_iff :
    height 80000000 80015782 256 i = 90 ↔
      i = 220563 ∨ i = 220564 ∨ i = 220565 := by
  constructor
  · intro h
    have cap := (calibration_peak (W := 15782) (by decide) (by decide)).1
    have := calibration_peaks.mp ⟨cap,rfl,h⟩
    omega
  · rintro (rfl | rfl | rfl)
    · exact (calibration_peaks.mpr (.inl ⟨rfl,rfl⟩)).2.2
    · exact (calibration_peaks.mpr (.inr (.inl ⟨rfl,rfl⟩))).2.2
    · exact (calibration_peaks.mpr (.inr (.inr ⟨rfl,rfl⟩))).2.2

end TileOp.Grid
