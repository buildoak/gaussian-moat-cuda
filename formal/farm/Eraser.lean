import Choices
import Enclosures
import Appointment

/-!
# Play with the eraser

The three buttons we need for §A.6. The formula in 'number' is proved
for all selections. Use it here to calculate without searching.
-/

namespace TileOp.Thirty
open Radial
set_option Elab.async false
set_option maxHeartbeats 1100000
set_option maxRecDepth 4096

def keep (ks : List Point) (p : Point) := decide (p ∉ six ∨ p ∈ ks)
def dropDots (ds : List Point) (p : Point) := decide (p ∉ ds)

theorem keep_rules (ks : List Point) : Rules (fun p => keep ks p = true) :=
  fun _ hp => decide_eq_true (.inl hp)

theorem erase_rules {ds : List Point} (h : ∀ p ∈ ds, p ∈ six) :
    Rules (fun p => dropDots ds p = true) :=
  fun p hp => decide_eq_true (show p ∉ ds from fun inside => hp (h p inside))

theorem eraser :
    (walks (keep [A,D])).length = 24 ∧
    (walks (keep [A,D,I])).length = 32 ∧
    (walks (dropDots [I])).length = 104 ∧
    (walks (dropDots [A,B])).length = 0 ∧
    ¬ Via (fun p => dropDots [A,B] p = true) := by
  have ok := erase_rules (ds := [A,B]) (by decide +kernel)
  rw [number,number,number,number,answer ok]
  refine ⟨by decide +kernel,by decide +kernel,by decide +kernel,by decide +kernel,?_⟩
  unfold Works
  decide +kernel

/-- No one letter can by itself stop the trip. -/
theorem any_one (p : Point) (h : p ∈ six) : Via (fun q => q ≠ p) := by
  have ok : Rules (fun q => q ≠ p) := by
    intro q hp e
    exact hp (e.symm ▸ h)
  rw [answer ok]
  have all : ∀ q ∈ six, (A ≠ q ∧ (D ≠ q ∨ E ≠ q)) ∨
      (B ≠ q ∧ C ≠ q ∧ (F ≠ q ∨ G ≠ q ∨ H ≠ q)) := by decide +kernel
  exact all _ h

def options := [[A,D],[A,E],[B,C,F],[B,C,G],[B,C,H]]

theorem five {use : Point → Prop} (h : Rules use) :
    Via use ↔ ∃ s ∈ options, ∀ p ∈ s, use p := by
  rw [answer h]
  simp [Works,options]
  grind

private def succeeds (s : List Point) :=
  (keep s A && (keep s D || keep s E)) ||
  (keep s B && keep s C && (keep s F || keep s G || keep s H))

private theorem succeeds_iff (s : List Point) :
    succeeds s = true ↔ Via (fun p => keep s p = true) := by
  rw [answer (keep_rules s)]
  simp only [succeeds,Works,Bool.or_eq_true,Bool.and_eq_true]
  grind

/-- Each of the five options is minimal. Remove any one of its dots
    when the remaining 27 or 28 are already gone and the route is lost. -/
theorem minimal (s : List Point) (mem : s ∈ options) :
    Via (fun p => keep s p = true) ∧
      ∀ a ∈ s, ¬ Via (fun p => keep (s.erase a) p = true) := by
  have checks : ∀ w ∈ options,
      succeeds w = true ∧ ∀ a ∈ w, succeeds (w.erase a) = false := by
    decide +kernel
  obtain ⟨v,z⟩ := checks _ mem
  refine ⟨(succeeds_iff s).mp v,?_⟩
  intro a ha via
  have t := (succeeds_iff _).mpr via
  rw [z _ ha] at t
  contradiction

end TileOp.Thirty
