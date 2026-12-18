import Across
import Bridge
import Pairs

/-!
# The two sides of the jump

Take the original prime from §6.8. We have proved one statement
about the whole component, another about the walk to the boundary,
and a third about the particular jump made there. They refer to the
same starting prime. None needs a bound on how far a walk can get
from the origin.
-/

namespace TileOp.PaperRoute
open Radial Walk Island Island.Shore

set_option Elab.async false

theorem one_row :
    (picture 1473).outside =
      [(66898634,66898674),(66898766,66899224),(66900093,66950738)] := by
  decide +kernel

theorem takeoff_green : Green picture (1479,66900094) :=
  ⟨1479,rfl,(66900094,66900111),by decide +kernel,by decide,by decide⟩

/-- One row below all the possible landings in this part of the page. -/
theorem off_the_page : ¬ Enclosure.Mem (picture 1473).outside 66900092 := by
  rw [one_row]
  simp [Enclosure.Mem]

theorem bigger (K : Int) :
    ¬ OriginReach GPrime 36 (40589,66869520) ∧
    Reach (Edge GPrime 36) (40589,66869520) (1479,66900094) ∧
    ¬ OriginReach GPrime 36 (1479,66900094) ∧
    (Reach (Edge GPrime K) (40589,66869520) (1473,66900092) ↔ 40 ≤ K) :=
  ⟨unreachable.1,on_the_way.in_plane,(neither on_the_way.in_plane).1,first_connection K⟩

theorem outside_both :
    ¬ OriginReach GPrime 36 (1473,66900092) ∧
    ¬ Reach (Edge GPrime 36) (40589,66869520) (1473,66900092) := by
  have from_one : ¬ SeedReach GPrime 36 (1473,66900092) :=
    Pebble.barrier (by decide) (by decide) (by decide)
  exact ⟨fun walk => from_one ((origin_iff_seed (by decide) (by decide)).mp walk),
    Pebble.separate (by decide)⟩

end TileOp.PaperRoute
