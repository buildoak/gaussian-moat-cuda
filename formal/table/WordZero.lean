import TileOp.CudaMontgomery

/-!
# Why ask for a positive base at all?

The device first compares the base to the modulus. If it is at least
the modulus, it reduces it and accepts a zero remainder. Thus 206
will pass at 103. The word zero itself fails the initial comparison.
-/

namespace TileOp.Landings.Word
open Radial CudaMontgomery

variable {p d s : Nat}

/-- Squaring zero will not produce minus one. -/
private theorem stuck (big : 1 < p) (k : Nat) : ¬ StrongTest.hasMinusOne p 0 k := by
  induction k with
  | zero => simp [StrongTest.hasMinusOne]
  | succ k ih =>
    simp only [StrongTest.hasMinusOne, Nat.zero_mul, Nat.zero_mod]
    exact fun h => ih (h.resolve_left (by omega))

private theorem fails (big : 1 < p) (pos : 0 < d) : ¬ StrongTest.passes p 0 d s := by
  simp only [StrongTest.passes, Nat.zero_pow pos, Nat.zero_mod]
  exact fun h => stuck big s ((h.resolve_left (by omega)).resolve_left (by omega))

/-- This holds even for a composite in the test domain. -/
theorem zero_fails (dom : Sieve.TestDomain p) :
    ¬ CudaMontgomery.round (UInt64.ofNat p) 0
      (exponent (UInt64.ofNat p)) (count (UInt64.ofNat p)) := by
  have big := dom.1
  obtain ⟨a, k, split, odd⟩ := StrongTest.parts (n := p-1) (by omega)
  obtain ⟨norm, valid⟩ := device_domain dom
  obtain ⟨_, ct, exp⟩ := split_eq dom split odd
  rw [round_eq valid, norm, ct, exp, StrongTest.round_iff (StrongTest.split_shape dom split odd).1]
  exact fails (by omega) (by omega)

/-- A precise test for keeping a prime. Only its own slot matters. -/
theorem keep_iff (t : Table) (dom : Sieve.TestDomain p) (prime : IsPrime p) :
    pair t p ↔ 0 < selected t p := by
  have big := dom.1
  obtain ⟨a, k, split, odd⟩ := StrongTest.parts (n := p-1) (by omega)
  rw [pair_eq t dom, StrongTest.pair_iff split odd]
  constructor
  · intro tested
    by_cases zero : selected t p = 0
    · rw [zero] at tested
      exact False.elim (fails (by omega) (by omega) tested.2)
    · omega
  · exact fun ok => ⟨StrongTest.prime_passes prime (by decide) split,
      StrongTest.prime_passes prime ok split⟩

end TileOp.Landings.Word
