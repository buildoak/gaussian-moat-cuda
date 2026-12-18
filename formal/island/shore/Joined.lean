import Pairs
import Together

/-!
# The two yeses in §6.18

Now add the checked walks in formal/adjacent. To determine the four
answers only the long walk from 1+i to the tip is still needed.
-/

namespace TileOp.PaperRoute
open Radial Adjacent Island.Shore FromOne

theorem two_components : TwoComponents := different fence awayA

theorem order (tip : SeedReach GPrime 36 tip36) :
    (SeedReach GPrime 36 A ∧ ¬ SeedReach GPrime 36 B) ∧
    (¬ SeedReach GPrime 36 C ∧ SeedReach GPrime 36 D) :=
  (together fence tip).2

end TileOp.PaperRoute
