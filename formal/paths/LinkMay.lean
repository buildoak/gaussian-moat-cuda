import Crossing
import Translate

namespace TileOp.PaperRoute
open Radial Overgraph

theorem mayPositive :
    ∀ r, 72739432 ≤ r → r ≤ 72739544 → Crosses GPrime 36 r (r + 32768) :=
  Translate.positive span

theorem mayExact (bound : Upper (Kept 72739560) 36 72739560 72772328 5295808621046761) :
    ∀ r, 72739432 ≤ r → r ≤ 72739560 →
      (Crosses GPrime 36 r (r + 32768) ↔ r ≤ 72739544) :=
  Translate.classification span bound

#check mayPositive
#check mayExact
#print axioms mayPositive
#print axioms mayExact
end TileOp.PaperRoute
