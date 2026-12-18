import Best
import Prices

/-!
# Can I get away with one extra unit?

Write 1,426 instead of 1,425 at the start. Try again, this time
adding one to every entry. Which test catches me each time?
-/

namespace TileOp.Enclosure.Price.Trap
open Radial

set_option Elab.async false

def add (fee : Point → Nat) (f : Book) : Book :=
  fun x => (f x).map fun (y,a) => (y,a + fee (x,y))

def bumpStart : Book := add (fun p => if p = runner then 1 else 0) prices

/-- The first jump is one to the left and five up. Both ends are prime. -/
theorem first : Edge GPrime 36 runner (39409465,53308594) := by
  have h := lead
  cases h with
  | jump e _ => exact ⟨e.1.1.1,e.2.1.1.1,e.2.2⟩

/-- The very first jump would now take us from 1,426 to 1,424. -/
theorem at_start : Ink prices runner 1425 ∧ Ink bumpStart runner 1426 ∧
    Ink bumpStart (39409465,53308594) 1424 ∧ agrees bumpStart 39409465 = false := by
  have a : (53308589,1426) ∈ bumpStart 39409466 := by decide +kernel
  have b : (53308594,1424) ∈ bumpStart 39409465 := by decide +kernel
  refine ⟨⟨39409466,53308589,rfl,by decide +kernel⟩,
    ⟨39409466,53308589,rfl,a⟩,⟨39409465,53308594,rfl,b⟩,?_⟩
  apply Bool.eq_false_iff.mpr
  intro ok
  have drop := adjacent (x := 39409466) (u := 39409465) ok a b first.2.2.2
  exact (by decide : ¬1426 ≤ (1424 : Nat)+1) drop

/-- A uniform surcharge, however large, preserves every jump inequality. -/
theorem everywhere {f : Book} (k : Nat) {x u y v a b : Nat}
    (ok : agrees f (min x u) = true)
    (p : (y,a) ∈ add (fun _ => k) f x) (q : (v,b) ∈ add (fun _ => k) f u)
    (d : distSq ((x : Int),y) ((u : Int),v) ≤ 36) : a ≤ b+1 := by
  obtain ⟨⟨_,c⟩,m,e⟩ := List.mem_map.mp p
  obtain ⟨⟨_,t⟩,n,g⟩ := List.mem_map.mp q
  cases e
  cases g
  change c+k ≤ t+k+1
  rw [Nat.add_right_comm t k 1]
  exact Nat.add_le_add_right (adjacent ok m n d) k

def bumpAll : Book := add (fun _ => 1) prices

/-- Now H carries a one. The finish test rejects the column. -/
theorem at_finish : Ink prices peak 0 ∧ Ink bumpAll peak 1 ∧ ¬Filled bumpAll 39411816 := by
  have mark : (53311081,1) ∈ bumpAll 39411816 := by decide +kernel
  refine ⟨⟨39411816,53311081,rfl,by decide +kernel⟩,⟨39411816,53311081,rfl,mark⟩,?_⟩
  intro ok
  have h : EndPrice peak 1 := ok.finish _ _ mark (by decide)
  simp [EndPrice,peak,early] at h

end TileOp.Enclosure.Price.Trap
