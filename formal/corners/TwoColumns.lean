import Columns
import Tight

/-!
# Exactly two columns

Take the shell and the tile side of Appendix C.5. The first column
with its halo gets us to 262. The second gets us to 518. We know a
crossing whose largest x is 450, and why we need to go that far.
This settles the first positive prefix for every exact family of reports.
-/

namespace TileOp.Thin
open Radial

private theorem margin : Grid.floorRoot 40 = 6 :=
  Annulus.margin_eq (by decide) (by decide)

def pilot : Annulus :=
  ⟨40, 60000000, 60032768, 256, by decide, by decide, by decide,
    by change 2 * Grid.floorRoot 40 < 256; rw [margin]; decide, by decide⟩

theorem two_columns (A : pilot.Reports) (n : Nat) :
    (pilot.scan A n).span ↔ 2 ≤ n := by
  have halo : pilot.C = 6 := margin
  rw [Annulus.scan_corridor_iff A n, halo]
  change 0 < n ∧
    Crosses (Oct (fun p => GPrime p ∧ p.1 ≤ (n * 256 + 6 : Nat))) 40 60000000 60032768 ↔ 2 ≤ n
  rw [threshold]
  omega

/-- The same bit survives changes of names and batch sizes. -/
theorem first_bit (n : Nat) (b : Bool) : pilot.Reported n b ↔ (b = true ↔ 2 ≤ n) := by
  rw [pilot.reported_iff pilot.ideal n b, two_columns]

end TileOp.Thin
