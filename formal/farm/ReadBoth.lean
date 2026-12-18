import Drawing
import FirstMeeting
import Rectangle
import MeetingPrices

/-!
# Why one handover can lose a walk (§3.4.1)

Read the numbers directly, in port order. On the right of T we
skip the four counts and the bottom, top and left lists. On the left
of U we skip the counts and two lists. A label on one side has no
meaning on the other.
-/

namespace TileOp.Farm.PencilPass
open TileOp.PencilPass

set_option Elab.async false
set_option maxHeartbeats 1800000

def letters := ((wire.drop 63).take 16).zip ((East.wire.drop 44).take 16)

theorem read :
    letters = [(5,14),(19,1),(20,21),(21,23),(5,22),(5,19),(23,19),(26,19),
               (28,19),(25,25),(31,26),(25,19),(34,28),(41,19),(46,34),(48,36)] := by
  decide +kernel

theorem positions :
    letters = (List.range 16).map fun k =>
      (label (rep .right (k+1)), East.label (East.rep .left (k+1))) := by
  decide +kernel

/-- Translate the names in the letters back to connected components. -/
theorem groups :
    (∀ i, i < 2506 → (label i = 25 ↔ root i = 877)) ∧
    (∀ j, j < 2540 → (East.label j = 22 ↔ East.root j = 301)) := by
  have a : (List.range 2506).all
      (fun i => decide (label i = 25 ↔ root i = 877)) = true := by decide +kernel
  have b : (List.range 2540).all
      (fun i => decide (East.label i = 22 ↔ East.root i = 301)) = true := by decide +kernel
  exact ⟨fun i hi => of_decide_eq_true (List.all_eq_true.mp a i (List.mem_range.mpr hi)),
         fun j hj => of_decide_eq_true (List.all_eq_true.mp b j (List.mem_range.mpr hj))⟩

def contact (a b : Nat) := (a,b) ∈ letters

/-- Three particular entries in the letters, and a search of all entries. -/
theorem three_ports :
    letters[11]? = some (25,19) ∧ letters[5]? = some (5,19) ∧
    letters[4]? = some (5,22) ∧ ¬contact 25 22 := by
  unfold contact
  rw [read]
  decide

/-- Test the general criterion on the actual reports. -/
theorem missing_corner : ¬ Once contact := by
  intro one
  apply three_ports.2.2.2
  apply (criterion contact).mp one 25 19 5 22
  all_goals unfold contact; rw [read]; decide

end TileOp.Farm.PencilPass
