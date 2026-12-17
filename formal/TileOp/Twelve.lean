import TileOp.NoMiss

/-!
# The composite three levels down

Take the prime after 3,210 jumps on the walk to J. To certify the
norm n we need a factorization of n − 1. We need certificates for
the prime factors as well. In doing this three times we ran into
410041.

The first twelve Fermat tests all accepted it. Here we check the
arithmetic, show why no Lucas certificate could possibly work,
then finish the original proof using the three factors instead.
-/

namespace TileOp.Twelve
open Radial Lucas
set_option maxRecDepth 4096

theorem three_steps :
    normSq (98289106, 849338855) = 731037238970990261 ∧
    731037238970990261 - 1 = (2 : Nat)^2 * 5 * 3631 * 10066610286023 ∧
    10066610286023 - 1 = (2 : Nat) * 43 * 23789 * 4920493 ∧
    4920493 - 1 = (2 : Nat)^2 * 3 * 410041 ∧
    410041 = (41 : Nat) * 73 * 137 := by decide

def bases : List Nat := [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37]

theorem twelve_yes : ∀ a ∈ bases, a ^ 410040 % 410041 = 1 := by
  have table : bases.all (fun a => decide (residue 19 410041 a 410040 = 1)) = true := by
    decide +kernel
  intro a ha
  rw [← residue_eq 19 410041 a 410040 (by decide)]
  exact of_decide_eq_true (List.all_eq_true.mp table a ha)

/-- A nontrivial square root of 1 appears before the final residue. -/
theorem one_no :
    410041 - 1 = (51255 : Nat) * 2^3 ∧
    2^51255 % 410041 = (280613 : Nat) ∧
    280613^2 % 410041 = (202211 : Nat) ∧
    202211^2 % 410041 = (1 : Nat) ∧
    ¬ StrongTest.passes 410041 2 51255 3 := by
  have h : 2^51255 % 410041 = (280613 : Nat) := by
    rw [← residue_eq 16 410041 2 51255 (by decide)]
    decide +kernel
  refine ⟨by decide, h, by decide, by decide, ?_⟩
  simp only [StrongTest.passes, StrongTest.hasMinusOne, h]
  decide

theorem composite : ¬ IsPrime 410041 := by
  intro prime
  have bad := prime.2 41 (by decide)
  exact (by decide : ¬ (41 = 1 ∨ 41 = (410041 : Nat))) bad

theorem no_certificate (a : Nat) (ps : List Prime) : check 410041 a ps ≠ true :=
  fun ok => composite (check_sound _ _ _ ok)

/-! The complete recursive certificate for this one landing. -/

private theorem p2 : IsPrime 2 := check_sound 2 1 [] rfl
private theorem p3 : IsPrime 3 := check_sound 3 2 [⟨2, p2⟩] rfl
private theorem p5 : IsPrime 5 := check_sound 5 2 [⟨2, p2⟩, ⟨2, p2⟩] rfl
private theorem p7 : IsPrime 7 := check_sound 7 3 [⟨2, p2⟩, ⟨3, p3⟩] rfl
private theorem p11 : IsPrime 11 := check_sound 11 2 [⟨2, p2⟩, ⟨5, p5⟩] rfl
private theorem p13 : IsPrime 13 := check_sound 13 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩] rfl
private theorem p17 : IsPrime 17 := check_sound 17 3 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩] rfl
private theorem p19 : IsPrime 19 := check_sound 19 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩] rfl
private theorem p41 : IsPrime 41 := check_sound 41 6 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨5, p5⟩] rfl
private theorem p43 : IsPrime 43 := check_sound 43 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨7, p7⟩] rfl
private theorem p73 : IsPrime 73 := check_sound 73 5 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩] rfl
private theorem p137 : IsPrime 137 := check_sound 137 3 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨17, p17⟩] rfl
private theorem p313 : IsPrime 313 := check_sound 313 10 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩, ⟨13, p13⟩] rfl
private theorem p3631 : IsPrime 3631 := check_sound 3631 15
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨5, p5⟩, ⟨11, p11⟩,
     ⟨11, p11⟩] rfl
private theorem p23789 : IsPrime 23789 := check_sound 23789 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨19, p19⟩, ⟨313, p313⟩] rfl
private theorem p4920493 : IsPrime 4920493 := check_sound 4920493 6
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨41, p41⟩,
     ⟨73, p73⟩, ⟨137, p137⟩] rfl
private theorem p10066610286023 : IsPrime 10066610286023 := check_sound 10066610286023 5
    [⟨2, p2⟩, ⟨43, p43⟩,
     ⟨23789, p23789⟩, ⟨4920493, p4920493⟩] rfl
private theorem p731037238970990261 : IsPrime 731037238970990261 := check_sound 731037238970990261 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨5, p5⟩, ⟨3631, p3631⟩,
     ⟨10066610286023, p10066610286023⟩] rfl

theorem landing : GPrime (98289106, 849338855) :=
  Or.inl ⟨by decide, by decide, p731037238970990261⟩

end TileOp.Twelve
