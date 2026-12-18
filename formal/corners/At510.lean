import Crossing
import NearAxis

/-!
# Along the last line

Allow both columns and their margins. We may go as far right as
x = 518. Our walk uses 510. It reaches that line on jump 6,444 and
makes the next jump along it.

Read this file as `Confined.lean` in the default build.
-/

namespace TileOp.PaperRoute
open Radial NearAxis
set_option Elab.async false
set_option maxRecDepth 16384

theorem record : Within 510 ((269,60000006) :: landings) [(510,60024979), (510,60024983)] :=
  ⟨by decide +kernel, by decide +kernel⟩

theorem stays : ∀ p ∈ (269,60000006) :: landings, p.1 ≤ 510 := record.bound

theorem window :
    (((269,60000006) :: landings).drop 6443).take 4 =
      [(506,60024975), (510,60024979), (510,60024983), (508,60024987)] :=
  by decide +kernel

theorem limited : Crosses (Oct (fun p => GPrime p ∧ p.1 ≤ 510)) 40 60000000 60032768 :=
  NearAxis.crosses route stays (by decide) (by decide)

end TileOp.PaperRoute
