import TileOp.Barrier

/-! # Parity of the contacts on a live face -/

namespace TileOp.WalkArithmetic
open TileOp.Radial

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

end TileOp.WalkArithmetic
