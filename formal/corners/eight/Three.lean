import NarrowConfined
import Eight
import Half

/-!
# Three fastest crossings

Prices alone could all be too low. A single walk gives no lower bound.
Put the two together. The two endpoints in the first part of Minimum
are fixed only for the witnesses. The lower bound is for all choices
of endpoints in the two collars.
-/
namespace TileOp.Corridor
open Radial Walk
set_option Elab.async false

def Minimum (cap : Int) (erase : Bool) (cost : Nat) : Prop :=
  (∃ xs, Checked 40 60000000 60032768 (269,60000006) cost xs (175,60032762) ∧
    ∀ p ∈ (269,60000006) :: xs, p.1 ≤ cap ∧
      (erase = true → p ≠ (450,60010451))) ∧
  SqrtSumLE (normSq (269,60000006)) (60000000 ^ 2) 40 ∧
  SqrtSumLE (60032768 ^ 2) (normSq (175,60032762)) 40 ∧
  Lower cap erase cost

theorem all_three :
    Minimum 450 false 8426 ∧ Minimum 518 false 8415 ∧ Minimum 518 true 8423 := by
  obtain ⟨xs,x,keep⟩ := Splice.ordinary
  obtain ⟨ys,y,skip⟩ := Splice.without_Z
  obtain ⟨left,right⟩ := Splice.collars
  exact ⟨⟨⟨NarrowRoute.landings, NarrowRoute.route,
             fun p h => ⟨NarrowRoute.stays p h, by simp⟩⟩, left, right, lengths.1⟩,
         ⟨⟨xs, x, fun p h => ⟨keep p h, by simp⟩⟩, left, right, lengths.2.1⟩,
         ⟨⟨ys, y, fun p h => ⟨(skip p h).1, fun _ => (skip p h).2⟩⟩,
           left, right, lengths.2.2⟩⟩

end TileOp.Corridor
