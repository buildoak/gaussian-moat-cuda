import TileOp.Height

/-!
# Sharpness of the uniform tower bound

Fix a positive width W and tile side S. Write q = ⌊√2 W/S⌋. We want
q + 3 consecutive jobs in a column, at arbitrarily large inner radii.

Choose m² + 1 = 2n² and put r = mS. The diagonal corner (nS,nS)
then clears the inner circle by just S² in squared distance. Move one
tile left and q + 1 tiles up. The two corners still belong to the same
closed column. The second corner's squared distance from the origin is

    r² + 2nqS² + S²(q² + 2q + 3).

The outer circle has squared radius r² + 2mSW + W². So it suffices
to make mW − n(qS) large enough to absorb a constant. This is where
the strict inequality (qS)² < 2W² matters.

The first corner is on the top of its row and the second is on the
bottom of its row. Including both rows gives the extra two jobs.
The count is geometric and independent of which sites are prime.
-/

namespace TileOp.Grid

/-- The diagonal length of a positive integral square is never integral. -/
private theorem diagonal_gap {W a : Nat} (hW : 0 < W) : a * a ≠ 2 * W * W := by
  induction W using Nat.strongRecOn generalizing a with
  | ind W ih =>
    intro eq
    have even : a % 2 = 0 := by
      have h : a * a % 2 = 0 := by rw [eq, Nat.mul_assoc, Nat.mul_mod_right]
      rw [Nat.mul_mod] at h
      by_cases odd : a % 2 = 1
      · rw [odd] at h
        contradiction
      · omega
    let b := a / 2
    have dbl : a = 2 * b := by unfold b; omega
    have sq : W * W = 2 * b * b := by
      rw [dbl] at eq
      grind
    have pos := Nat.mul_pos hW hW
    have hb : 0 < b := by
      apply Nat.pos_of_ne_zero
      intro hz
      rw [hz] at sq
      omega
    have lt : b < W := by
      apply Nat.lt_of_not_ge
      intro ge
      have := Nat.mul_self_le_mul_self ge
      rw [Nat.mul_assoc] at sq
      omega
    exact ih b lt hb sq

/-- Successive solutions of m² + 1 = 2n² grow in both coordinates. -/
private theorem large_pell (N : Nat) :
    ∃ m n : Nat, N < m ∧ N < n ∧ m * m + 1 = 2 * n * n := by
  induction N with
  | zero => exact ⟨1, 1, by decide, by decide, by decide⟩
  | succ N ih =>
    obtain ⟨m, n, hm, hn, eq⟩ := ih
    refine ⟨3 * m + 4 * n, 2 * m + 3 * n, by omega, by omega, ?_⟩
    grind

/-- For n sufficiently large, mW exceeds n a by any prescribed amount c.
    We compare squares. The integral gap 2W² − a² ≥ 1 gives n² units of
    slack, enough for 2nac + c² + W². -/
private theorem pell_margin {a W m n c : Nat}
    (eq : m * m + 1 = 2 * n * n) (gap : a * a < 2 * W * W)
    (hn : 2 * a * c + c * c + W * W < n) :
    n * a + c ≤ m * W := by
  have slack : 2 * n * a * c + c * c + W * W ≤ n * n := by
    have hn' := Nat.mul_le_mul_left n (Nat.le_of_lt hn)
    have hl := Nat.le_mul_of_pos_left (c * c + W * W) (show 0 < n by omega)
    rw [Nat.add_assoc, Nat.mul_add] at hn'
    have e : n * (2 * a * c) = 2 * n * a * c := by ac_rfl
    rw [e] at hn'
    omega
  apply le_of_square_le
  have g := Nat.mul_le_mul_left (n * n) (Nat.succ_le_of_lt gap)
  have x : (n * a + c) * (n * a + c) = n * n * (a * a) + 2 * n * a * c + c * c := by grind
  have y : m * W * (m * W) + W * W = n * n * (2 * W * W) := by
    calc
      _ = (m * m + 1) * (W * W) := by grind
      _ = _ := by rw [eq]; ac_rfl
  rw [Nat.mul_succ] at g
  rw [x]
  omega

/-- The bottom row contains the diagonal point P = (nS,nS),
    and the top row contains Q = ((n−1)S,(n+q+1)S), where n=i+1.
    P uses a right and a top boundary, Q a left and a bottom boundary. -/
private theorem pell_corners {i q m S W : Nat} (hS : 0 < S)
    (eq : m * m + 1 = 2 * (i + 1) * (i + 1))
    (room : (i + 1) * (q * S) + S * S * (q * q + 2 * q + 3) ≤ m * W) :
    InOctant (m * S) (m * S + W) ((i + 1) * S) ((i + 1) * S) ∧
    InOctant (m * S) (m * S + W) (i * S) ((i + q + 2) * S) := by
  let r := m * S
  let c := S * S * (q * q + 2 * q + 3)
  let d := 2 * S * ((i + 1) * (q * S))
  have p : (i + 1) * S * ((i + 1) * S) + (i + 1) * S * ((i + 1) * S) =
      r * r + S * S := by
    calc
      _ = (2 * (i + 1) * (i + 1)) * (S * S) := by grind
      _ = _ := by rw [← eq]; unfold r; grind
  have qcost : i * S * (i * S) + (i + q + 2) * S * ((i + q + 2) * S) =
      r * r + d + c := by
    have e : r * r + d + c = r * r + S * S + d + S * S * (q * q + 2 * q + 2) := by
      unfold c
      grind
    rw [e, ← p]
    unfold d
    grind
  have reach : r * r + d + c ≤ (r + W) * (r + W) := by
    have lower : d + 2 * S * c ≤ 2 * S * (m * W) := by
      have bound := Nat.mul_le_mul_left (2 * S) room
      rw [Nat.mul_add] at bound
      exact bound
    have cover := Nat.le_mul_of_pos_left c (show 0 < 2 * S by omega)
    have e : (r + W) * (r + W) = r * r + 2 * S * (m * W) + W * W := by unfold r; grind
    rw [e]
    omega
  have small : S * S ≤ c := Nat.le_mul_of_pos_right _ (by omega)
  constructor
  · refine ⟨Nat.le_refl _, ?_, ?_⟩
    · rw [p]
      exact Nat.le_add_right _ _
    · rw [p]
      exact Nat.le_trans (by omega : r * r + S * S ≤ r * r + d + c) reach
  · refine ⟨Nat.mul_le_mul_right S (by omega), ?_, ?_⟩
    · rw [qcost]
      exact Nat.le_trans (Nat.le_add_right _ _) (Nat.le_add_right _ _)
    · rw [qcost]
      exact reach

/-- The first row of the maximizing column can be chosen on the diagonal. -/
theorem tower_peak_sharp {W S : Nat} (hW : 0 < W) (hS : 0 < S) (N : Nat) :
    ∃ r i, N < r ∧ i < columnCount (r + W) S ∧
      TowerPeak r (r + W) S i i (heightCap W S) := by
  let q := rise W / S
  let a := q * S
  let c := S * S * (q * q + 2 * q + 3)
  have gap : a * a < 2 * W * W := by
    have bound : a ≤ floorRoot (2 * W * W) := Nat.div_mul_le_self (rise W) S
    have weak := le_floorRoot.mp bound
    exact Nat.lt_of_le_of_ne weak (diagonal_gap hW)
  obtain ⟨m, n, hm, hn, eq⟩ := large_pell (N + (2 * a * c + c * c + W * W))
  cases n with
  | zero => omega
  | succ i =>
    have room := pell_margin (c := c) eq gap (by omega)
    obtain ⟨lo, hi⟩ := pell_corners (q := q) hS eq room
    have hr : m * S < m * S + W := by omega
    have big : N < m * S :=
      Nat.lt_of_lt_of_le (by omega : N < m) (Nat.le_mul_of_pos_right m hS)
    have rows : heightCap W S = i + q + 2 + 1 - i := by
      have count (j t : Nat) : 3 + t = j + t + 2 + 1 - j := by omega
      exact count i q
    refine ⟨m * S, i, big, ?_, ?_⟩
    · exact Job.col_lt hr hS ⟨i, i, _, _, lo, Band.stop _ _, Band.stop _ _⟩
    · rw [rows]
      refine TowerPeak.of_corners hr hS ?_ lo hi
      intro k
      have bound := height_le (S := S) (i := k) hr hS
      rw [Nat.add_sub_cancel_left, rows] at bound
      exact bound

/-- At arbitrarily large radii the bound is attained in an actual column. -/
theorem height_sharp {W S : Nat} (hW : 0 < W) (hS : 0 < S) (N : Nat) :
    ∃ r i, N < r ∧ i < columnCount (r + W) S ∧
      height r (r + W) S i = heightCap W S := by
  obtain ⟨r, i, big, col, peak⟩ := tower_peak_sharp hW hS N
  exact ⟨r, i, big, col, peak.2.2⟩

end TileOp.Grid
