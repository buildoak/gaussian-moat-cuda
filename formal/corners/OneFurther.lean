import LastColumn
import TwoColumns
import Erased
import Step49Screen

/-!
# If we erase Z, how much room do we need?

The belt in Erased.lean forces us to x = 497. For the other direction
keep the original crossing, replacing the part through Z by a shortest
detour between P and Q. The two occurrences of 47 in the paper compare
different quantities. No claim is made here about fewest jumps for a
whole crossing of the ring.
-/

namespace TileOp
open Radial

theorem thresholdWithoutZ (x : Int) :
    Crosses (Oct (fun p => GPrime p ∧ p ≠ Thin.Z ∧ p.1 ≤ x)) 40 60000000 60032768 ↔
      497 ≤ x :=
  Erased.threshold x PaperRoute.limited Step49.detour

end TileOp
