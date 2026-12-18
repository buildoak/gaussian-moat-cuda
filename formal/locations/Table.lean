import WordData
import WordZero

/-!
# The table in the two headers

The generated pages are packed from the common list of words. No
hypothesis on the contents of a slot is needed here. The connection
to a particular run still requires faithful upload and execution.
-/

namespace TileOp.Landings
open Radial CudaMontgomery

def witnesses : CudaMontgomery.Table := fun i => Word.pages.read i.val

theorem positive : ∀ i, 0 < (witnesses i).toNat :=
  fun i => Word.pages.valid _ i.isLt

/-- A concrete choice of both tables for Input.masks and Input.barrier.
    The roots use the mathematical search in Sieve.lean. -/
def referenceInput : CudaMontgomery.Input :=
  ⟨Sieve.findRoot, witnesses, Sieve.valid_findRoot, positive⟩

theorem keeps_primes {p : Nat} (dom : Sieve.TestDomain p) (hp : IsPrime p) :
    CudaMontgomery.pair witnesses p :=
  CudaMontgomery.prime_passes witnesses positive dom hp

/-- Z in Figure 53. Indices start at zero. -/
theorem slot : witnesses 70807 = 491 := by decide +kernel

theorem at_Z : CudaMontgomery.selected witnesses 731188657998898037 = 491 := by
  decide +kernel

theorem other_slots :
    witnesses 45376 = 155 ∧ witnesses 210529 = 197 ∧ witnesses 101784 = 207 ∧
    witnesses 110066 = 77 ∧ witnesses 36822 = 75 := by decide +kernel

/-- Change only the word used by 103, a prime on the imaginary axis. -/
def change (b : UInt16) : CudaMontgomery.Table :=
  fun i => if i = 233033 then b else witnesses i

theorem one_word :
    GPrime (0, 103) ∧ index 103 = 233033 ∧ witnesses 233033 = 111 ∧
    pair witnesses 103 ∧ pair (change 206) 103 ∧ ¬ pair (change 0) 103 := by
  have hp : IsPrime 103 := prime_by_divisors (by decide) (by decide +kernel)
  have dom : Sieve.TestDomain 103 := by
    unfold Sieve.TestDomain Sieve.TrialClear
    decide +kernel
  refine ⟨.inr (.inl ⟨rfl, hp, by decide⟩), by decide +kernel, by decide +kernel,
    keeps_primes dom hp, (Word.keep_iff _ dom hp).mpr ?_, ?_⟩
  · decide +kernel
  · rw [Word.keep_iff _ dom hp]
    decide +kernel

end TileOp.Landings
