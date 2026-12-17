import AdjacentWalks
import IslandWalks

/-!
# Read the four primes in order

The two inputs suffice. A is outside the cut because we can walk
there from 1+i. The walks from the island seed put B and C inside.
-/

namespace TileOp.PaperRoute
open Radial FromOne Adjacent

theorem together {U : Point → Prop} (cut : Island.Cut U) (tip : SeedReach GPrime 36 tip36) :
    TwoComponents ∧
    (SeedReach GPrime 36 A ∧ ¬ SeedReach GPrime 36 B) ∧
    (¬ SeedReach GPrime 36 C ∧ SeedReach GPrime 36 D) := by
  obtain ⟨a,d⟩ := access tip
  obtain ⟨b,c⟩ := barred cut
  have outside : ¬ U A := fun h => inside (p := A) cut h a
  exact ⟨different cut outside,⟨a,b⟩,c,d⟩

#check together
#print axioms together

end TileOp.PaperRoute
