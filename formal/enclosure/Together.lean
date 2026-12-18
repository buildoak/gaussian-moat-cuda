import Inlet
import Result

/-!
# When both walks are in hand

The first result concerns the 386 intervals alone. The remaining
implications for the entire plane require two properties of the
larger computation on the deposited curve.
-/

namespace TileOp.Enclosure
open Radial FromRim FromRim.Wide Overgraph

set_option Elab.async false
set_option maxRecDepth 4096
set_option maxHeartbeats 8000000

theorem in_the_list :
    (∀ p, Here p → ¬ Below.Begins 66294371 p) ∧
    (∀ p, Here p → (Below.Begins 66294372 p ↔ p = start)) ∧
    (∀ p, Here p → (Below.Begins 66294373 p ↔ p = start ∨ p = Below.second)) :=
  given_walk PaperRoute.first_two

variable {I keep : Point → Prop} {gaps : Curve.Intervals} {d : Int → Int}

theorem beyond_the_list (region : Below.Region I gaps d keep) (inc : Includes I) :
    (∀ z, ¬ Below.Choice 66294371 z) ∧
    (∀ z, Below.Choice 66294372 z ↔ z = start) ∧
    (∀ z, Below.Choice 66294373 z ↔ z = start ∨ z = Below.second) ∧
    start ≠ Below.second :=
  PaperRoute.choices region (given_intervals inc)

theorem all_widths {T : Radius.Bound} (up : Radius.Upward T)
    (region : Below.Region I gaps d keep) (inc : Includes I) :
    RingCrossing T 66869534 ↔ Radius.Le (cutoff 4394944488044573) T ∧
      Radius.Le T (Radius.root 4471534577377121) :=
  PaperRoute.given_line up region (given_intervals inc)

#print axioms in_the_list
#print axioms beyond_the_list
#print axioms all_widths
end TileOp.Enclosure
