import TileOp.Twelve

/-!
# What did the twelve bases say one squaring earlier?

All twelve Fermat tests gave 1. Look for the first 1 and take one
step back. In ten rows this gives a nontrivial square root of 1.
The bases 2, 5 and 7 already give all three factors of 410041.
-/

namespace TileOp.Twelve
open Lucas
set_option maxRecDepth 4096
set_option maxHeartbeats 800000

def first (a : Nat) := residue 16 410041 a 51255

def sq (x : Nat) := x * x % 410041

def line (a : Nat) : List Nat :=
  let x := first a
  let y := sq x
  let z := sq y
  [x, y, z, sq z]

private theorem next (a e f : Nat) (h : f = e+e) :
    sq (a^e % 410041) = a^f % 410041 := by
  rw [h, Nat.pow_add, Nat.mul_mod]
  rfl

theorem exponents (a : Nat) :
    line a = [a^51255 % 410041, a^102510 % 410041,
              a^205020 % 410041, a^410040 % 410041] := by
  have h : first a = a ^ 51255 % 410041 :=
    residue_eq 16 410041 a 51255 (by decide)
  unfold line
  dsimp only
  rw [h, next a 51255 102510 rfl, next a 102510 205020 rfl,
      next a 205020 410040 rfl]

theorem rows : bases.map line =
    [[280613, 202211, 1, 1],
     [314730, 138407, 202211, 1],
     [183179, 70929, 130012, 1],
     [63605, 131519, 77817, 1],
     [310479, 260710, 77817, 1],
     [264177, 99088, 410040, 1],
     [16403, 71513, 77817, 1],
     [50105, 240023, 280029, 1],
     [44484, 378431, 332224, 1],
     [288121, 90109, 410040, 1],
     [314182, 339112, 130012, 1],
     [161623, 332224, 1, 1]] := by decide +kernel

def accepts (a : Nat) : Bool :=
  let x := first a
  decide (x = 1 ∨ x = 410040 ∨ sq x = 410040 ∨ sq (sq x) = 410040)

theorem agrees {a : Nat} (ha : a ∈ bases) :
    accepts a = true ↔ StrongTest.passes 410041 a 51255 3 := by
  have small : a < 410041 := by
    have ok : bases.all (fun b => decide (b < 410041)) = true := by decide
    exact of_decide_eq_true (List.all_eq_true.mp ok a ha)
  simp [accepts, first, residue_eq 16 410041 a 51255 (by decide), sq,
        StrongTest.passes, StrongTest.hasMinusOne, Nat.not_le.mpr small]

theorem two_of_twelve {a : Nat} (ha : a ∈ bases) :
    StrongTest.passes 410041 a 51255 3 ↔ a = 13 ∨ a = 29 := by
  have ok : bases.filter accepts = [13, 29] := by decide +kernel
  rw [← agrees ha]
  have test : a ∈ bases.filter accepts ↔ a ∈ bases ∧ accepts a = true := List.mem_filter
  rw [ok] at test
  simpa [ha] using test.symm

/-- Immediately before the first 1. These twelve rows never begin at 1
    and always end there. -/
def previous (a : Nat) : Nat :=
  let x := first a
  let y := sq x
  if y = 1 then x else if sq y = 1 then y else sq y

theorem one_step {a : Nat} (ha : a ∈ bases) :
    first a ≠ 1 ∧ 1 < previous a ∧ previous a < 410041 ∧
    sq (previous a) = 1 ∧ (previous a = 410040 ↔ a = 13 ∨ a = 29) := by
  have ok : bases.all (fun b => decide
      (first b ≠ 1 ∧ 1 < previous b ∧ previous b < 410041 ∧ sq (previous b) = 1 ∧
       (previous b = 410040 ↔ b = 13 ∨ b = 29))) = true := by decide +kernel
  exact of_decide_eq_true (List.all_eq_true.mp ok a ha)

theorem recovered :
    previous 2 = 202211 ∧ Nat.gcd (previous 2 - 1) 410041 = 73 ∧
    previous 5 = 130012 ∧ Nat.gcd (previous 5 - 1) 410041 = 41 ∧
    previous 7 = 77817 ∧ Nat.gcd (previous 7 - 1) 410041 = 137 ∧
    73 * 41 * 137 = (410041 : Nat) := by decide +kernel

end TileOp.Twelve
