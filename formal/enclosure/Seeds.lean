import Entry
import Atlas

namespace TileOp.Enclosure

set_option maxRecDepth 8192
set_option maxHeartbeats 12000000
set_option Elab.async false

theorem test_windows : windows.all (covers atlas) = true := by decide +kernel

open Radial FromRim FromRim.Wide
private def on (p : Point) (t : Nat × Nat × Nat) : Bool :=
  decide (p.1 = (t.1 : Int) ∧ (t.2.1 : Int) ≤ p.2 ∧ p.2 ≤ (t.2.2 : Int))

private theorem hit {p : Point} (ok : windows.any (on p) = true) : Here p := by
  obtain ⟨t,mem,e⟩ := List.any_eq_true.mp ok
  exact ⟨t,mem,of_decide_eq_true e⟩

theorem third_start : Here middle := hit (by decide +kernel)
theorem original_start : Here start := hit (by decide +kernel)
theorem second_start : Here Below.second := hit (by decide +kernel)

theorem distances :
    normSq middle = 4394944541672717 ∧ normSq start < normSq middle ∧
    normSq middle < normSq Below.second ∧
    (66294373 : Int)^2 ≤ normSq middle ∧ normSq middle ≤ (66294378 : Int)^2 ∧
    normSq peak = 4395362597806417 ∧
    (66297530 : Int)^2 < normSq peak ∧ normSq peak < (66297531 : Int)^2 := by decide

end TileOp.Enclosure
