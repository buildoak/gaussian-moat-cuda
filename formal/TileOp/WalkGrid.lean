import TileOp.Grid

/-!
# Verifying a count of active tiles

A column is an interval of rows. It is enough to check that both proposed
end rows are active and that neither of their exterior neighbours is.
For a square clipped to the octant, the two extremal points give an
exact test. Traversing first vertically and then horizontally between
them cannot skip an annulus with distinct integer radii.

The optional count in paths/ supplies three bits per column. These are
only hints for the next pair of row numbers. The checker verifies the
endpoints again at every column, even if the hints are all wrong.
-/

namespace TileOp.Walk.GridAudit
open Grid

variable {r R S i j l h n b c : Nat}

/-- Only the part of a square on or above the diagonal counts. -/
def hit (r R S i j : Nat) : Bool :=
  let x := i * S
  let y := max (j * S) x
  let Y := (j + 1) * S
  let X := min ((i + 1) * S) Y
  decide (x ≤ Y) && decide (r * r ≤ X * X + Y * Y) && decide (x * x + y * y ≤ R * R)

theorem hit_iff (hr : r < R) : hit r R S i j = true ↔ Active r R S i j := by
  simp only [hit, Bool.and_eq_true, decide_eq_true_eq]
  constructor
  · rintro ⟨⟨xy, hi⟩, lo⟩
    have hx : i * S ≤ (i + 1) * S := by rw [Nat.succ_mul]; omega
    have hy : j * S ≤ (j + 1) * S := by rw [Nat.succ_mul]; omega
    by_cases reaches : r * r ≤ i * S * (i * S) + (j + 1) * S * ((j + 1) * S)
    · obtain ⟨z, a, b, within⟩ := segment hr (by omega) lo reaches
      exact ⟨i * S, z, ⟨by omega, within⟩, Band.start _ _, by omega, b⟩
    · have outside : (j + 1) * S * ((j + 1) * S) + i * S * (i * S) ≤ R * R := by
        have := Nat.mul_self_le_mul_self (Nat.le_of_lt hr)
        omega
      rw [Nat.add_comm] at hi
      obtain ⟨z, a, b, low, high⟩ := segment hr (by omega) outside hi
      exact ⟨z, (j + 1) * S, ⟨by omega, by omega, by omega⟩, ⟨a, by omega⟩, Band.stop _ _⟩
  · rintro ⟨u, v, ⟨uv, low, high⟩, ⟨left, right⟩, ⟨bottom, top⟩⟩
    have x := Nat.mul_self_le_mul_self (Nat.le_min.mpr ⟨right, Nat.le_trans uv top⟩)
    have y := Nat.mul_self_le_mul_self (Nat.max_le.mpr ⟨bottom, Nat.le_trans left uv⟩)
    exact ⟨⟨by omega, Nat.le_trans low (Nat.add_le_add x (Nat.mul_self_le_mul_self top))⟩,
      Nat.le_trans (Nat.add_le_add (Nat.mul_self_le_mul_self left) y) high⟩

/-- The lower neighbour may be absent at the axis. -/
def ends (r R S i l h : Nat) : Bool :=
  hit r R S i l && hit r R S i h &&
    (decide (l = 0) || !hit r R S i (l - 1)) && !hit r R S i (h + 1)

theorem height_of_ends (hr : r < R) (hs : 0 < S)
    (ok : ends r R S i l h = true) : height r R S i = h + 1 - l := by
  simp only [ends, Bool.and_eq_true, Bool.or_eq_true, Bool.not_eq_true',
    decide_eq_true_eq, hit_iff hr, active_slice hr hs] at ok
  have miss (j) (h : hit r R S i j = false) :
      ¬ (rowStart r R S i ≤ j ∧ j < rowStart r R S i + height r R S i) :=
    fun ok => Bool.false_ne_true (h.symm.trans ((hit_iff hr).mpr ((active_slice hr hs).mpr ok)))
  have before := ok.1.2.imp_right (miss _)
  have after := miss _ ok.2
  omega

/-- An entry encodes how the lower row moved (low two bits) and whether
    the upper row dropped by one (third bit). Start each block with the
    first proposed endpoints and set the cumulative count to zero. -/
def check (r R S : Nat) : Nat → Nat → Nat → Nat → Nat → Nat → Nat → Bool
  | 0, _, _, _, bits, soFar, goal => decide (bits = 0) && decide (soFar = goal)
  | n + 1, i, x, y, bits, soFar, goal =>
    let l := x + bits % 4 - 1
    let h := y - bits / 4 % 2
    ends r R S i l h && check r R S n (i + 1) l h (bits / 8) (soFar + (h + 1 - l)) goal

private theorem check_sound (hr : r < R) (hs : 0 < S) {x y bits soFar goal : Nat}
    (ok : check r R S n i x y bits soFar goal = true) :
    firstId r R S (i + n) + soFar = firstId r R S i + goal := by
  induction n generalizing i x y bits soFar with
  | zero =>
    simp only [check, Bool.and_eq_true, decide_eq_true_eq] at ok
    rw [Nat.add_zero, ok.2]
  | succ n ih =>
    rw [check, Bool.and_eq_true] at ok
    have disc := height_of_ends hr hs ok.1
    have rest := ih ok.2
    rw [show i + 1 + n = i + (n + 1) by omega, firstId, disc] at rest
    omega

/-- A statement about the exact number of active jobs in n consecutive
    columns, independent of the data supplied to the checker. -/
structure Tally (r R S i n total : Nat) : Prop where
  correct : firstId r R S (i + n) = firstId r R S i + total

theorem tally (hr : r < R) (hs : 0 < S) (x y bits : Nat)
    (ok : check r R S n i x y bits 0 b = true) : Tally r R S i n b :=
  ⟨check_sound hr hs ok⟩

theorem Tally.append {m : Nat} (a : Tally r R S i n b) (z : Tally r R S (i + n) m c) :
    Tally r R S i (n + m) (b + c) := by
  constructor
  rw [← Nat.add_assoc, z.correct, a.correct, Nat.add_assoc]

theorem Tally.jobs (all : Tally r R S 0 n b) (cols : columnCount R S = n) :
    jobCount r R S = b := by
  have h := all.correct
  rw [Nat.zero_add, show firstId r R S 0 = 0 from rfl, Nat.zero_add] at h
  unfold jobCount
  rw [cols]
  exact h

end TileOp.Walk.GridAudit
