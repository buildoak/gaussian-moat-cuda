import Crossing
import NearAxis

/-!
# Just once

Read this file as `Confined.lean` in the build with `--narrow`.
The first point is number zero. On this particular walk we get to
the line x = 450 just once, at number 2,687. The two neighbours of
that point on the walk are eight units apart.
-/

namespace TileOp.PaperRoute
open Radial NearAxis
set_option Elab.async false
set_option maxRecDepth 16384

theorem record : Within 450 ((269,60000006) :: landings) [(450,60010451)] :=
  ⟨by decide +kernel, by decide +kernel⟩

theorem stays : ∀ p ∈ (269,60000006) :: landings, p.1 ≤ 450 := record.bound

theorem window :
    (((269,60000006) :: landings).drop 2686).take 3 =
      [(449,60010446), (450,60010451), (449,60010454)] :=
  by decide +kernel

theorem limited : Crosses (Oct (fun p => GPrime p ∧ p.1 ≤ 450)) 40 60000000 60032768 :=
  NearAxis.crosses route stays (by decide) (by decide)

end TileOp.PaperRoute
