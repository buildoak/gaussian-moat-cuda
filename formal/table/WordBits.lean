import Std

/-!
# Can a table entry be zero?

Take sixteen bits on a page. Fold the second bit onto the first with
a shift and an OR. Do the same for every position at once. After four
such steps, at distances 1, 2, 4 and 8, read the low bit of each word.
It tells us whether there was a one anywhere in that word. Bits from
the next word cannot help.

The page is an ordinary natural number, with the first word at the
least significant end. We get all the tests on one page from four
shifts and four ORs. We need no assumptions about the choice of bases.
-/

namespace TileOp.Landings.Word

def spread (x : Nat) : Nat → Nat
  | 0 => x
  | k + 1 =>
    let y := spread x k
    y ||| (y >>> (2 ^ k))

/-- The position we read cannot have been set by a more distant bit. -/
theorem source {x k i : Nat} (h : (spread x k).testBit i = true) :
    ∃ j < 2 ^ k, x.testBit (i + j) = true := by
  induction k generalizing i with
  | zero => exact ⟨0, by decide, h⟩
  | succ k ih =>
    simp only [spread, Nat.testBit_or, Nat.testBit_shiftRight, Bool.or_eq_true] at h
    rw [Nat.pow_succ]
    rcases h with here | later
    · obtain ⟨j, bound, set⟩ := ih here
      exact ⟨j, by omega, set⟩
    · obtain ⟨j, bound, set⟩ := ih later
      refine ⟨2 ^ k + j, by omega, ?_⟩
      rw [← Nat.add_assoc, Nat.add_comm i]
      exact set

/-- A one at the start of each word of a page of 2^k words. -/
def starts : Nat → Nat
  | 0 => 1
  | k + 1 =>
    let x := starts k
    x ||| (x <<< (16 * 2 ^ k))

theorem marked {i k : Nat} (h : i < 2 ^ k) : (starts k).testBit (16 * i) = true := by
  induction k generalizing i with
  | zero =>
    rw [show i = 0 by simpa using h]
    decide
  | succ k ih =>
    rw [Nat.pow_succ] at h
    simp only [starts, Nat.testBit_or, Nat.testBit_shiftLeft, Bool.or_eq_true,
      Bool.and_eq_true, decide_eq_true_eq]
    by_cases early : i < 2 ^ k
    · exact .inl (ih early)
    · refine .inr ⟨by omega, ?_⟩
      rw [← Nat.mul_sub]
      exact ih (by omega)

def atWord (x i : Nat) : UInt16 := UInt16.ofNat (x >>> (16 * i))

/-- One equality proves positivity at every index on the page. -/
theorem nonzero {x k : Nat} (test : spread x 4 &&& starts k = starts k)
    {i : Nat} (hi : i < 2 ^ k) : 0 < (atWord x i).toNat := by
  have mark := congrArg (fun v : Nat => v.testBit (16 * i)) test
  simp only [Nat.testBit_and, marked hi, Bool.and_true] at mark
  obtain ⟨j, bound, h⟩ := source mark
  have set : ((atWord x i).toNat).testBit j = true := by
    change ((x >>> (16 * i)) % 2 ^ 16).testBit j = true
    rw [Nat.testBit_mod_two_pow, Nat.testBit_shiftRight, h, decide_eq_true bound]
    rfl
  apply Nat.pos_of_ne_zero
  intro zero
  rw [zero] at set
  simp at set

/-- A lookup and a proof on its range. Indices start at zero. -/
structure Pages (n : Nat) where
  read : Nat → UInt16
  valid : ∀ i, i < n → 0 < (read i).toNat

def page (k x : Nat) (test : spread x 4 &&& starts k = starts k) : Pages (2 ^ k) :=
  ⟨atWord x, fun _ hi => nonzero test hi⟩

def join {n : Nat} (l r : Pages n) : Pages (n + n) where
  read i := if i < n then l.read i else r.read (i - n)
  valid i hi := by
    split
    · exact l.valid i (by omega)
    · exact r.valid (i - n) (by omega)

end TileOp.Landings.Word
