import Disk

/-!
# Why is there an extra square below the diagonal?

Count a square above or on the diagonal by its lower left corner.
Discard it if its upper right corner lies strictly inside the inner
circle. The extra squares each have just one point in the octant.

The argument is on the integer lattice. A ring one unit wide works.
-/

namespace TileOp.Grid.Corners

variable {r R S i j t n : Nat}

private theorem on_diagonal :
    i ≤ last t ↔ i*i + i*i ≤ t := by
  rw [last, le_floorRoot, Nat.le_div_iff_mul_le (by decide : 0 < 2)]
  omega

private theorem on_grid (hs : 0 < S) :
    i*i + j*j ≤ t / (S*S) ↔ i*S*(i*S) + j*S*(j*S) ≤ t := by
  rw [Nat.le_div_iff_mul_le (Nat.mul_pos hs hs), Nat.add_mul,
    Nat.mul_mul_mul_comm i i, Nat.mul_mul_mul_comm j j]

theorem upper_columns (R : Nat) (hs : 0 < S) :
    columnCount R S = last (outside R S) + 1 := by
  have eq (k : Nat) : k ≤ floorRoot (R*R/2) / S ↔ k ≤ last (outside R S) := by
    rw [Nat.le_div_iff_mul_le hs, le_floorRoot, on_diagonal, outside, on_grid hs,
      Nat.le_div_iff_mul_le (by decide : 0 < 2)]
    omega
  exact congrArg Nat.succ (Nat.le_antisymm ((eq _).mp (Nat.le_refl _))
    ((eq _).mpr (Nat.le_refl _)))

/-- A vertical line of the disk consists of tall t i points starting
    on the diagonal, with the convention that it can be empty. -/
theorem in_line (hj : i ≤ j) : j < i + tall t i ↔ i*i + j*j ≤ t := by
  have hit := le_floorRoot (a := j) (n := t - i*i)
  unfold tall
  by_cases h : i*i ≤ t
  · omega
  · have ne : j ≠ 0 := by
      rintro rfl
      rw [Nat.eq_zero_of_le_zero hj] at h
      omega
    have := Nat.mul_pos (Nat.pos_of_ne_zero ne) (Nat.pos_of_ne_zero ne)
    omega

theorem beyond (h : last t < i) : tall t i = 0 := by
  have := in_line (t := t) (Nat.le_refl i)
  have := on_diagonal (t := t) (i := i)
  omega

/-- Follow the left edge up, then the top edge across. The first
    time we reach the inner circle we cannot have passed the outer. -/
theorem two_corners (hr : r < R) (hj : i ≤ j) :
    Active r R S i j ↔
      i*S*(i*S) + j*S*(j*S) ≤ R*R ∧
      r*r ≤ (i+1)*S*((i+1)*S) + (j+1)*S*((j+1)*S) := by
  constructor
  · rintro ⟨a,b,h,ax,ay⟩
    exact ⟨Nat.le_trans (Nat.add_le_add (Nat.mul_self_le_mul_self ax.1)
      (Nat.mul_self_le_mul_self ay.1)) h.2.2,
      Nat.le_trans h.2.1 (Nat.add_le_add (Nat.mul_self_le_mul_self ax.2)
        (Nat.mul_self_le_mul_self ay.2))⟩
  · rintro ⟨lo,hi⟩
    have below := Nat.mul_le_mul_right S hj
    have above := Nat.mul_le_mul_right S (Nat.succ_le_succ hj)
    by_cases left : r*r ≤ i*S*(i*S) + (j+1)*S*((j+1)*S)
    · obtain ⟨b,l,h,x,y⟩ := segment hr (Band.start j S).2 lo left
      exact ⟨_,_,⟨Nat.le_trans below l,x,y⟩,Band.start i S,l,h⟩
    · have := Nat.mul_self_le_mul_self (Nat.le_of_lt hr)
      rw [Nat.add_comm _ _] at hi
      obtain ⟨a,l,h,x,y⟩ := segment hr (Band.start i S).2 (by omega) hi
      exact ⟨a,(j+1)*S,⟨Nat.le_trans h above,by omega,by omega⟩,⟨l,h⟩,Band.stop j S⟩

/-- Just one row below the diagonal can contribute. The only
    possible witness there is the upper left corner. -/
theorem one_corner (hs : 0 < S) (hj : j < i) :
    Active r R S i j ↔ j + 1 = i ∧ r*r ≤ i*S*(i*S) + i*S*(i*S) ∧
      i*S*(i*S) + i*S*(i*S) ≤ R*R := by
  constructor
  · rintro ⟨a,b,h,ax,ay⟩
    have stop : i*S ≤ (j+1)*S := Nat.le_trans ax.1 (Nat.le_trans h.1 ay.2)
    have step : j+1 = i := by
      apply Classical.byContradiction
      intro extra
      exact Nat.not_lt.mpr stop (Nat.mul_lt_mul_of_pos_right (by omega) hs)
    have eq := ay.2
    rw [step] at eq
    have u := ax.1
    have v := h.1
    rw [show a = i*S by omega, show b = i*S by omega] at h
    exact ⟨step,h.2⟩
  · rintro ⟨rfl,lo,hi⟩
    exact ⟨_,_,⟨Nat.le_refl _,lo,hi⟩,Band.start _ _,Band.stop _ _⟩

private theorem passes_inner (hp : 0 < r) (hs : 0 < S) :
    r*r ≤ i*S*(i*S) + j*S*(j*S) ↔ ¬ i*i + j*j ≤ inside r S := by
  rw [inside, on_grid hs]
  have := Nat.mul_pos hp hp
  omega

/-- The extra row at i - 1 appears precisely past the last point of
    the inner disk. We only need this within the outer disk. -/
def extra (t i : Nat) : Nat := if last t < i then 1 else 0

theorem occupied (hp : 0 < r) (hr : r < R) (hs : 0 < S)
    (hi : i ≤ last (outside R S)) :
    Active r R S i j ↔
      i + tall (inside r S) (i+1) ≤ j + extra (inside r S) i ∧
      j < i + tall (outside R S) i := by
  rcases Nat.lt_or_ge j i with below | above
  · rw [one_corner hs below, passes_inner hp hs, ← on_diagonal,
      ← on_grid hs, ← outside, ← on_diagonal]
    unfold extra
    split
    · rename_i h
      rw [beyond (show last (inside r S) < i+1 by omega)]
      omega
    · omega
  · rw [two_corners hr above, ← on_grid hs, ← outside, ← in_line above,
      passes_inner hp hs, ← in_line (show i+1 ≤ j+1 from Nat.succ_le_succ above)]
    unfold extra
    split
    · rename_i h
      rw [beyond (show last (inside r S) < i+1 by omega)]
      omega
    · omega

/-- Count one column. We charge each square to a point in the outer
    disk, except for the extra square below the diagonal. The squares
    we throw away correspond to a line of the inner disk, one column on. -/
theorem column (hp : 0 < r) (hr : r < R) (hs : 0 < S)
    (hi : i ≤ last (outside R S)) :
    height r R S i + tall (inside r S) (i+1) =
      tall (outside R S) i + extra (inside r S) i := by
  have live : i < columnCount R S := by rw [upper_columns R hs]; omega
  obtain ⟨j,h⟩ := (exact_columns hr hs).mp live
  have a := (active_slice hr hs).mp h
  have b := (occupied hp hr hs hi).mp h
  have fits : extra (inside r S) i ≤ i := by
    unfold extra
    split <;> omega
  have original : Bounds (Active r R S i) (rowStart r R S i)
      (rowStart r R S i + height r R S i - 1) :=
    ⟨by omega, fun _ => (active_slice hr hs).trans (by omega)⟩
  have by_corners : Bounds (Active r R S i)
      (i + tall (inside r S) (i+1) - extra (inside r S) i)
      (i + tall (outside R S) i - 1) :=
    ⟨by omega, fun _ => (occupied hp hr hs hi).trans (by omega)⟩
  obtain ⟨l,u⟩ := original.unique by_corners
  omega

/-- Stopping after n columns removes the first line of the inner
    disk and adds the extra squares seen so far. -/
theorem prefix_count (hp : 0 < r) (hr : r < R) (hs : 0 < S)
    (hn : n ≤ last (outside R S) + 1) :
    firstId r R S n + partialSum (inside r S) (n+1) =
      partialSum (outside R S) n + (floorRoot (inside r S) + 1) +
        (n - (last (inside r S) + 1)) := by
  induction n with
  | zero =>
    simp [firstId, partialSum, tall]
  | succ i ih =>
    have before := ih (by omega)
    have here := column hp hr hs (show i ≤ last (outside R S) by omega)
    unfold extra at here
    rw [firstId, partialSum, partialSum.eq_2 (outside R S)]
    split at here <;> omega

theorem full (h : last t < n) : partialSum t n = disk t := by
  have le : last t + 1 ≤ n := h
  clear h
  induction le with
  | refl => rfl
  | step h ih =>
    rw [partialSum, ih, beyond h, Nat.add_zero]

private theorem nested (hr : r < R) (hs : 0 < S) :
    last (inside r S) ≤ last (outside R S) := by
  have h := on_diagonal.mp (Nat.le_refl (last (inside r S)))
  unfold inside at h ⊢
  rw [on_grid hs] at h
  rw [on_diagonal, outside, on_grid hs]
  have := Nat.mul_self_lt_mul_self hr
  omega

/-- There are two corrections to the difference of disk sizes.
    Put back the axis of the inner disk, including the origin.
    Then add one square for each diagonal point of the ring. -/
theorem count {r R S : Nat} (hp : 0 < r) (hr : r < R) (hs : 0 < S) :
    jobCount r R S + disk (inside r S) + last (inside r S) =
      disk (outside R S) + floorRoot (inside r S) + 1 + last (outside R S) := by
  have cap := nested hr hs
  have all := prefix_count hp hr hs (Nat.le_refl (last (outside R S) + 1))
  rw [full (t := inside r S) (by omega), full (t := outside R S) (by omega)] at all
  rw [jobCount, upper_columns R hs]
  omega

end TileOp.Grid.Corners
