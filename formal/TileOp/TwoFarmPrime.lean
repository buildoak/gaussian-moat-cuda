import TileOp.PrimeCertificate

/-!
# Lucas witnesses in blocks of seven bits

`Lucas.residue` works one bit at a time. We can speed up the
kernel check on long lists by taking seven bits together. The
criterion is unchanged. The checked bound of 128^8 covers every
exponent in these certificates.
-/

namespace TileOp.TwoFarm
open Radial Lucas
set_option Elab.async false

private def power : Nat → Nat → Nat → Nat → Nat
  | 0,n,_,_ => 1 % n
  | k+1,n,a,e => (power k n a (e / 128) ^ 128 * a ^ (e % 128)) % n

private theorem power_spec (k n a e : Nat) (he : e < 128 ^ k) :
    power k n a e = a ^ e % n := by
  induction k generalizing e with
  | zero =>
    rw [Nat.pow_zero] at he
    simp [show e = 0 by omega,power]
  | succ k ih =>
    rw [Nat.pow_succ] at he
    have lt := (Nat.div_lt_iff_lt_mul (by decide : 0 < 128)).mpr he
    rw [power,ih _ lt,Nat.mul_mod,← Nat.pow_mod,← Nat.mul_mod,← Nat.pow_mul,← Nat.pow_add]
    congr 2
    omega

def certifyBlock (n a : Nat) (ps : List Prime)
    (h : (decide (1 < n) && decide (n - 1 < 128 ^ 8) && decide (product ps = n - 1) &&
      decide (power 8 n a (n - 1) = 1) &&
      ps.all fun q => decide (power 8 n a ((n - 1) / q.value) ≠ 1)) = true) : Prime :=
  ⟨n,by
    simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true] at h
    obtain ⟨⟨⟨⟨hn,hb⟩,hprod⟩,hpow⟩,hs⟩ := h
    rw [power_spec _ _ _ _ hb] at hpow
    apply lucas hn ps hprod hpow
    intro q hq
    have hb' := Nat.lt_of_le_of_lt (Nat.div_le_self (n - 1) q.value) hb
    rw [← power_spec _ _ _ _ hb']
    exact hs q hq⟩

end TileOp.TwoFarm
