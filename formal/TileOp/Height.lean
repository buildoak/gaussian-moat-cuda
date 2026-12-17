import TileOp.Theorem

/-!
# How high can a tower be?

The vertical spread of lattice points in a column is controlled by the
annular width and the tile side. The bound counts all active jobs, even
when a square meets the annulus only on a shared edge. Primality, report
contents and the outcome of a scan play no role.
-/

namespace TileOp.Grid

variable {r R S i x z m M D : Nat}

/-- The integer part of W√2, computed without real arithmetic. -/
def rise (W : Nat) : Nat := floorRoot (2 * W * W)

/-- A uniform bound on the number of jobs in one column. -/
def heightCap (W S : Nat) : Nat := 3 + rise W / S

private theorem above_diagonal (p : InOctant r R x m) :
    r * r ≤ 2 * (m * m) := by
  have := Nat.mul_self_le_mul_self p.1
  have := p.2.1
  omega

private theorem square_sum (a b : Nat) :
    (a + b) * (a + b) = a * a + 2 * (a * b) + b * b := by grind

/-- A vertical displacement of at least d from height m costs at least
    2md + d² in squared radius. -/
private theorem vertical_cost {d : Nat} (low : InOctant r R x m)
    (high : InOctant r R x M) (step : m + d ≤ M) :
    r * r + 2 * (m * d) + d * d ≤ R * R := by
  have sq := Nat.mul_self_le_mul_self step
  rw [square_sum] at sq
  have := low.2.1
  have := high.2.2
  omega

/-- At fixed x the integer vertical spread is at most ⌊√2 (R-r)⌋.
    If d² > 2W² then md ≥ rW because 2m² ≥ r². The squared cost of
    this displacement would exceed (r+W)² - r². -/
theorem vertical_span (low : InOctant r R x m) (high : InOctant r R x M) :
    M ≤ m + rise (R - r) := by
  by_cases rev : M ≤ m
  · omega
  let d := M - m
  let W := R - r
  have bound : d ≤ rise W := by
    rw [rise, le_floorRoot, Nat.mul_assoc]
    apply Nat.le_of_not_gt
    intro far
    have cross : r * W ≤ m * d := by
      apply le_of_square_le
      calc
        r * W * (r * W) = r * r * (W * W) := by ac_rfl
        _ ≤ 2 * (m * m) * (W * W) := Nat.mul_le_mul_right _ (above_diagonal low)
        _ = m * m * (2 * (W * W)) := by ac_rfl
        _ ≤ m * m * (d * d) := Nat.mul_le_mul_left _ (Nat.le_of_lt far)
        _ = m * d * (m * d) := by ac_rfl
    have cost := vertical_cost (d := d) low high (by unfold d; omega)
    have out := Nat.mul_self_le_mul_self (show R ≤ r + W by unfold W; omega)
    rw [square_sum] at out
    omega
  change M ≤ m + rise W
  unfold d at bound
  omega

private theorem transport_span {B : Nat} (hr : r < R)
    (bound : ∀ {a b c}, InOctant r R a b → InOctant r R a c → c ≤ b + B)
    (low : InOctant r R x m) (high : InOctant r R z M) (close : Near D x z) :
    M ≤ m + D + B := by
  obtain ⟨y, point, hop⟩ := section_transport hr low high.diagonal close
  exact Nat.le_trans (bound point high) (Nat.add_le_add_right hop.2 _)

/-- Move the lower point to the vertical section of the upper point
    using the integer transport of Lemma 4.2. The extra height costs at
    most D, even at the diagonal. -/
theorem slab_span (hr : r < R) (low : InOctant r R x m)
    (high : InOctant r R z M) (close : Near D x z) :
    M ≤ m + D + rise (R - r) :=
  transport_span hr vertical_span low high close

/-- A strip within C of a vertical cut has horizontal diameter at most 2C. -/
theorem cut_span {a C : Nat} (hr : r < R) (low : InOctant r R x m)
    (high : InOctant r R z M) (left : Near C a x) (right : Near C a z) :
    M ≤ m + 2 * C + rise (R - r) :=
  slab_span hr low high (by unfold Near at *; omega)

/-- The height used to number jobs is the inclusive count from (4.4). -/
theorem height_eq_of_projection (hr : r < R) (hS : 0 < S)
    (ext : Bounds (Projected r R S i) m M) :
    height r R S i = M / S + 1 - firstRow S m := by
  have ends := row_bounds hS ext
  have live := (active_slice hr hS).mp ends.low
  have actual : Bounds (Active r R S i) (rowStart r R S i)
      (rowStart r R S i + height r R S i - 1) :=
    ⟨by omega, fun _ => (active_slice hr hS).trans (by omega)⟩
  obtain ⟨bottom, top⟩ := actual.unique ends
  omega

/-- Closed bands can add two endpoint rows, including the lower band
    when the minimum height is a positive multiple of S. -/
theorem closed_row_count (hS : 0 < S) (m M : Nat) :
    M / S + 1 - firstRow S m ≤ 2 + (M - m) / S := by
  have low := (firstRow_le hS).mp (Nat.le_refl (firstRow S m))
  have h := Nat.div_le_div_right (c := S)
    (show M ≤ M - m + (firstRow S m + 1) * S by omega)
  rw [Nat.add_mul_div_right _ _ hS] at h
  have := Nat.zero_le ((M - m) / S)
  omega

/-- Each nonempty tower uses an interval of projected heights of
    diameter at most S + D if every single section has diameter at most D. -/
theorem height_le_of_vertical (hr : r < R) (hS : 0 < S)
    (bound : ∀ {a b c}, InOctant r R a b → InOctant r R a c → c ≤ b + D) :
    height r R S i ≤ 3 + D / S := by
  by_cases zero : height r R S i = 0
  · rw [zero]
    exact Nat.zero_le _
  have job : Active r R S i (rowStart r R S i) :=
    (active_slice hr hS).mpr ⟨Nat.le_refl _, by omega⟩
  obtain ⟨lo, hi, ext⟩ := projection_bounds hr job
  obtain ⟨a, p, first⟩ := ext.low
  obtain ⟨b, q, last⟩ := ext.high
  have span := transport_span hr bound p q (first.near last)
  have rows := Nat.div_le_div_right (c := S) (show hi - lo ≤ D + S by omega)
  rw [Nat.add_div_right _ hS] at rows
  rw [height_eq_of_projection hr hS ext]
  have := closed_row_count hS lo hi
  omega

/-- For fixed width W and side S this bound does not depend on the
    radius. It includes the shortened final column and empty columns. -/
theorem height_le (hr : r < R) (hS : 0 < S) :
    height r R S i ≤ heightCap (R - r) S :=
  height_le_of_vertical hr hS vertical_span

/-- The row offset used in each job's column-major identifier fits the cap. -/
theorem Job.offset_lt (t : Job r R S) (hr : r < R) (hS : 0 < S) :
    t.row - rowStart r R S t.col < heightCap (R - r) S := by
  have := (active_slice hr hS).mp t.active
  have := height_le (i := t.col) hr hS
  omega

/-- Summing over the complete schedule bounds the number of jobs.
    At fixed width and side only the column count depends on R here. -/
theorem jobCount_le (hr : r < R) (hS : 0 < S) :
    jobCount r R S ≤ columnCount R S * heightCap (R - r) S := by
  have partial_count (n : Nat) : firstId r R S n ≤ n * heightCap (R - r) S := by
    induction n with
    | zero => simp [firstId]
    | succ n ih =>
      rw [firstId, Nat.succ_mul]
      exact Nat.add_le_add ih (height_le hr hS)
  exact partial_count _

/-! ## Sharper bounds when both radii are known -/

/-- Every octant point lies at height at least y if 2(y-1)² < r².
    A displacement d from that height already costs 2yd+d². -/
theorem vertical_span_lt_of_cost {y d : Nat}
    (diag : 2 * ((y - 1) * (y - 1)) < r * r)
    (cost : R * R < r * r + 2 * (y * d) + d * d)
    (low : InOctant r R x m) (high : InOctant r R x M) :
    M < m + d := by
  have floor : y ≤ m := by
    apply Nat.le_of_not_gt
    intro below
    have := Nat.mul_self_le_mul_self (show m ≤ y - 1 by omega)
    have := above_diagonal low
    omega
  apply Nat.lt_of_not_ge
  intro long
  have := vertical_cost low high long
  have := Nat.mul_le_mul_right d floor
  omega

/-- If the cost of q tile sides exceeds R²-r², no vertical section
    spans qS units. The final count includes both closed endpoints. -/
theorem height_le_of_cost {y q : Nat} (hr : r < R) (hS : 0 < S)
    (diag : 2 * ((y - 1) * (y - 1)) < r * r)
    (cost : R * R < r * r + 2 * (y * (q * S)) + q * S * (q * S)) :
    height r R S i ≤ 2 + q := by
  have short {a b c} (p : InOctant r R a b) (t : InOctant r R a c) :
      c ≤ b + (q * S - 1) := by
    have := vertical_span_lt_of_cost diag cost p t
    omega
  have positive : 0 < q * S := by
    have grow := Nat.mul_self_le_mul_self (Nat.le_of_lt hr)
    by_cases zero : q * S = 0
    · simp only [zero, Nat.mul_zero, Nat.add_zero] at cost
      omega
    · omega
  have strict := (Nat.div_lt_iff_lt_mul hS).mpr (show q * S - 1 < q * S by omega)
  have := height_le_of_vertical (i := i) hr hS short
  omega

/-- Certify the value of the radius-independent cap using consecutive
    multiples of S, without evaluating a square root. -/
theorem heightCap_eq {W q : Nat} (hS : 0 < S)
    (lo : q * S * (q * S) ≤ 2 * W * W)
    (hi : 2 * W * W < (q + 1) * S * ((q + 1) * S)) :
    heightCap W S = 3 + q := by
  have lower : q ≤ rise W / S := (Nat.le_div_iff_mul_le hS).mpr (le_floorRoot.mpr lo)
  have upper : ¬ q + 1 ≤ rise W / S := by
    rw [Nat.le_div_iff_mul_le hS, rise, le_floorRoot]
    exact Nat.not_le.mpr hi
  unfold heightCap
  omega

/-- A column attaining the global maximum, with its first row.
    The maximizer need not be unique. -/
def TowerPeak (r R S i j h : Nat) : Prop :=
  (∀ k, height r R S k ≤ h) ∧ rowStart r R S i = j ∧ height r R S i = h

/-- Two corners witness the first and last jobs. If their inclusive
    count reaches a valid upper bound, this column attains the maximum. -/
theorem TowerPeak.of_corners {j k : Nat} (hr : r < R) (hS : 0 < S)
    (cap : ∀ c, height r R S c ≤ k + 1 - j)
    (low : InOctant r R ((i + 1) * S) ((j + 1) * S))
    (high : InOctant r R (i * S) (k * S)) :
    TowerPeak r R S i j (k + 1 - j) := by
  have bottom : Active r R S i j := ⟨_, _, low, Band.stop _ _, Band.stop _ _⟩
  have top : Active r R S i k := ⟨_, _, high, Band.start _ _, Band.start _ _⟩
  have := (active_slice hr hS).mp bottom
  have := (active_slice hr hS).mp top
  have := cap i
  exact ⟨cap, by omega, by omega⟩

/-! ## The two campaign grids and the calibration family -/

open TileOp.Annulus

theorem lower36_cap : heightCap (lower36.R - lower36.r) lower36.S = 184 :=
  heightCap_eq (q := 181) (by decide) (by decide) (by decide)

theorem selected40_cap : heightCap (selected40.R - selected40.r) selected40.S = 1451 :=
  heightCap_eq (q := 1448) (by decide) (by decide) (by decide)

theorem calibration_cap {W : Nat} (lo : 15782 ≤ W) (hi : W ≤ 15790) :
    heightCap W 256 = 90 := by
  have := Nat.mul_self_le_mul_self lo
  have := Nat.mul_self_le_mul_self hi
  apply heightCap_eq (q := 87) (by decide) <;> rw [Nat.mul_assoc 2] <;> omega

/-- The radius-dependent cost test saves exactly one row in both
    campaign grids. All column and row indices are zero-based. -/
theorem lower36_peak : TowerPeak lower36.r lower36.R lower36.S 199896 201930 183 := by
  apply TowerPeak.of_corners (k := 202112) lower36.radii lower36.side
  · intro c
    exact height_le_of_cost (y := 51434637) (q := 181) lower36.radii lower36.side
      (by decide) (by decide)
  · unfold InOctant; decide
  · unfold InOctant; decide

theorem selected40_peak : TowerPeak selected40.r selected40.R selected40.S
    2360475 2362775 1450 := by
  apply TowerPeak.of_corners (k := 2364224) selected40.radii selected40.side
  · intro c
    exact height_le_of_cost (y := 604576299) (q := 1448) selected40.radii selected40.side
      (by decide) (by decide)
  · unfold InOctant; decide
  · unfold InOctant; decide

/-- The same pair of corners works for all nine integer calibration widths.
    Here the radius-independent cap is attained. -/
theorem calibration_peak {W : Nat} (lo : 15782 ≤ W) (hi : W ≤ 15790) :
    TowerPeak 80000000 (80000000 + W) 256 220563 221376 90 := by
  have hr : 80000000 < 80000000 + W := by omega
  have larger := Nat.mul_self_le_mul_self (show 80015782 ≤ 80000000 + W by omega)
  apply TowerPeak.of_corners (k := 221465) hr (by decide)
  · intro c
    have cap := height_le (i := c) (S := 256) hr (by decide)
    rw [Nat.add_sub_cancel_left, calibration_cap lo hi] at cap
    exact cap
  · unfold InOctant; omega
  · unfold InOctant; omega

end TileOp.Grid
