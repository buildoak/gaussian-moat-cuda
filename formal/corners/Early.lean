import Corners

/-!
# Why 259?

The first column starts at x = 0, the second at x = 256.
Both touch the row just below the inner circle. Only the first one
gets an extra square at the top. It contains a single point of
the annulus and that point is on the outer circle.
-/

namespace TileOp.Grid.Corners

private theorem check_root {m y : Nat} (lo : y*y ≤ m) (hi : m < (y+1)*(y+1)) :
    floorRoot m = y := by
  have := le_floorRoot.mpr lo
  have := le_floorRoot (a := y+1) (n := m)
  omega

private theorem lower : 1 ≤ last (inside 60000000 256) := by
  rw [last, le_floorRoot]
  decide

private theorem higher : 1 ≤ last (outside 60032768 256) := by
  rw [last, le_floorRoot]
  decide

private theorem tops :
    tall (inside 60000000 256) 1 = 234374 ∧
    tall (inside 60000000 256) 2 = 234373 ∧
    tall (outside 60032768 256) 0 = 234504 ∧
    tall (outside 60032768 256) 1 = 234502 := by
  unfold tall
  rw [check_root (m := inside 60000000 256 - 1*1) (y := 234374) (by decide) (by decide),
    check_root (m := inside 60000000 256 - 2*2) (y := 234374) (by decide) (by decide),
    check_root (m := outside 60032768 256 - 0*0) (y := 234503) (by decide) (by decide),
    check_root (m := outside 60032768 256 - 1*1) (y := 234502) (by decide) (by decide)]
  decide

theorem early :
    height 60000000 60032768 256 0 = 130 ∧
    height 60000000 60032768 256 1 = 129 ∧
    firstId 60000000 60032768 256 2 = 259 := by
  have col (i : Nat) (hi : i ≤ 1) :=
    column (r := 60000000) (by decide) (by decide) (by decide) (Nat.le_trans hi higher)
  have a := col 0 (by decide)
  have b := col 1 (by decide)
  have h := lower
  rw [show 0+1 = 1 from rfl, tops.1, tops.2.2.1, extra, if_neg (by omega)] at a
  rw [show 1+1 = 2 from rfl, tops.2.1, tops.2.2.2, extra, if_neg (by omega)] at b
  simp only [firstId]
  omega

/-- Row numbers start at zero. -/
theorem early_rows (j : Nat) :
    (Active 60000000 60032768 256 0 j ↔ 234374 ≤ j ∧ j ≤ 234503) ∧
    (Active 60000000 60032768 256 1 j ↔ 234374 ≤ j ∧ j ≤ 234502) := by
  have rows (i : Nat) (hi : i ≤ 1) :=
    occupied (r := 60000000) (j := j) (by decide) (by decide) (by decide)
      (Nat.le_trans hi higher)
  have h := lower
  rw [rows 0 (by decide), rows 1 (by decide), show 0+1 = 1 from rfl, show 1+1 = 2 from rfl,
    tops.1, tops.2.1, tops.2.2.1, tops.2.2.2]
  unfold extra
  split <;> split <;> omega

/-- The top square in column zero touches the ring at its lower
    left corner only. -/
theorem axis_only {a b : Nat} :
    InOctant 60000000 60032768 a b ∧ Band 256 0 a ∧ Band 256 234503 b ↔
      a = 0 ∧ b = 60032768 := by
  constructor
  · rintro ⟨hit,_,row⟩
    have low : 60032768 ≤ b := row.1
    have high := hit.bound
    have eq : b = 60032768 := by omega
    rw [eq] at hit
    have lim := hit.2.2
    have : a*a ≤ 0*0 := by omega
    have := le_of_square_le this
    omega
  · rintro ⟨rfl,rfl⟩
    unfold InOctant Band
    decide

end TileOp.Grid.Corners
