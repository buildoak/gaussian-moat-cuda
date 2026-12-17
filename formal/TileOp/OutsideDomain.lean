import TileOp.CudaMontgomery

/-! A counterexample to extending the multiplication contract to all odd
moduli that fit in an unsigned word. This modulus is deliberately outside
the range of accepted campaigns. The product theorem concerns all odd
moduli in its domain, including composite ones. -/

namespace TileOp.CudaMontgomery

theorem too_wide :
    let m : UInt64 := 18446744073709551615
    let x := m - 1
    x < m ∧ m.toNat % 2 = 1 ∧
    product m x x = 0 ∧ ((x.toNat*x.toNat) % m.toNat = 1) ∧
    ((product m x x).toNat * 2^64) % m.toNat ≠ (x.toNat*x.toNat) % m.toNat := by
  decide +kernel

end TileOp.CudaMontgomery

namespace TileOp.CudaMontgomery
open Radial

private def small (n : Nat) (h : 2 ≤ n := by decide) (less : n < min 125 n * min 125 n := by decide)
    (clear : ∀ d : Fin (min 125 n), 2 ≤ d.val → ¬ d.val ∣ n := by decide +kernel) : Lucas.Prime :=
  ⟨n,Boundary.prime_by_trial h less clear⟩

private def cofactor : Lucas.Prime :=
  ⟨5594472617641,Lucas.check_sound _ 13
    [small 2,small 2,small 2,small 3,small 5,small 1427,small 2131,small 15331]
    (by decide +kernel)⟩

abbrev largePrime : Nat := 18446744073709551557

theorem large_prime : IsPrime largePrime :=
  Lucas.check_sound _ 2 [small 2,small 2,small 11,small 137,small 547,cofactor]
    (by decide +kernel)

theorem norm_large_prime :
    normSq (1576450879,3995190446) = largePrime ∧ GPrime (1576450879,3995190446) :=
  ⟨by decide,.inl ⟨by decide,by decide,large_prime⟩⟩

/-- The high-word sum before conditional subtraction need not fit, even
    for a prime modulus just below 2^64. -/
theorem wrong_square :
    let p := UInt64.ofNat largePrime
    let x := p-1
    product p x x = 14694863923124557961 ∧
    (14694863923124558020 * 2^64 : Nat) % largePrime = 1 ∧
    (x.toNat*x.toNat) % largePrime = 1 ∧
    ((product p x x).toNat * 2^64) % largePrime ≠ 1 := by
  decide +kernel

private def steps (m : UInt64) : Nat → UInt64 → UInt64 → Nat → UInt64
  | 0, _, y, _ => y
  | k+1, x, y, e =>
    if e = 0 then y else
      let z := if e % 2 = 1 then product m y x else y
      if e / 2 = 0 then z else steps m k (product m x x) z (e / 2)

private theorem steps_eq (m x y : UInt64) (k e : Nat) (he : e < 2^k) :
    loop m x y e = steps m k x y e := by
  induction k generalizing x y e with
  | zero =>
    have ee : e = 0 := by rw [Nat.pow_zero] at he; omega
    rw [ee,loop,if_pos rfl,steps]
  | succ k ih =>
    rw [Nat.pow_succ] at he
    have le : e/2 < 2^k := by omega
    rw [loop,steps]
    split
    · rfl
    · dsimp only
      rw [ih _ _ _ le]

theorem wrong_power :
    power (UInt64.ofNat largePrime) 2 4611686018427387889 = 307533879285187784 := by
  rw [power,steps_eq _ _ _ 64 _ (by decide)]
  decide +kernel

end TileOp.CudaMontgomery

namespace TileOp.CudaMontgomery
open Radial

theorem rejects_base_two :
    ¬ round (UInt64.ofNat largePrime) 2 4611686018427387889 2 := by
  have guard : ¬ (UInt64.ofNat largePrime ≤ 2 ∧ (2 : UInt64) % UInt64.ofNat largePrime = 0) :=
    by decide
  rw [round,if_neg guard,wrong_power]
  simp only [search]
  decide +kernel

/-- This is outside the signed-coordinate and signed-norm preconditions.
    The failure occurs before the second base is even consulted. -/
theorem outside_false_negative (t : Table) :
    GPrime (1576450879,3995190446) ∧ ¬ pair t (normSq (1576450879,3995190446)).toNat := by
  refine ⟨norm_large_prime.2,?_⟩
  rw [norm_large_prime.1, Int.toNat_natCast]
  have ct : count (UInt64.ofNat largePrime) = 2 := by
    rw [count,show (UInt64.ofNat largePrime - 1).toNat = 4611686018427387889 * 2^2 by decide,
      trailing_eq (by decide)]
  have ex : exponent (UInt64.ofNat largePrime) = 4611686018427387889 := by
    rw [exponent,ct]
    decide
  simp only [pair,ex,ct]
  exact fun result => rejects_base_two result.1

end TileOp.CudaMontgomery
