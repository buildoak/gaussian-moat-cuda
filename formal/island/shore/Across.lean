import Land
import Reflected

/-!
# Across the annulus, nowhere near the origin component

We know all 62,636 coordinates, how to get from one to the next,
and why we cannot get to a single one of them from the origin.
-/

namespace TileOp.PaperRoute
open Walk Radial Island.Shore

set_option Elab.async false

theorem no_way_in :
    Detached 36 (40589,66869520) landings :=
  fence.walk route

theorem all_copies :
    ∀ z ∈ (40589,66869520) :: landings, ∀ u, fold u = z →
      ¬ OriginReach GPrime 36 u ∧ ¬ SeedReach GPrime 36 u :=
  fence.walk_orbit route

theorem crossing_on_an_island :
    ∃ xs : List Point,
      Checked 36 66869528 66935064 (40589,66869520) 62635 xs (4747,66935058) ∧
      SqrtSumLE (normSq (40589,66869520)) (66869528^2) 36 ∧
      SqrtSumLE (66935064^2) (normSq (4747,66935058)) 36 ∧
      ((40589,66869520) :: xs).length = 62636 ∧
      ((40589,66869520) :: xs).Nodup ∧ Detached 36 (40589,66869520) xs :=
  ⟨landings,route,by decide,by decide,by rw [List.length_cons,route.count],different,no_way_in⟩

/-- Include the two short branches and the reflection, counting the
    point on the axis only once. The boundary rules out every walk
    from the origin. The sweep is not needed for this lower bound. -/
theorem at_least :
    ∃ points : List Point, (∀ z, z ∈ points ↔ Reach (Edge GPrime 36) (40589,66869520) z) ∧
      (∀ z ∈ points, ¬ OriginReach GPrime 36 z ∧ ¬ SeedReach GPrime 36 z) ∧
      ∃ sites : List Point, sites.length = 125513 ∧ sites.Nodup ∧ sites ⊆ points := by
  obtain ⟨points,exact_members⟩ := Island.Shore.finite
  obtain ⟨sites,length_eq,distinct,in_component⟩ := reflected
  refine ⟨points,exact_members,?_,sites,length_eq,distinct,?_⟩
  · intro z hz
    exact fence.separated ((exact_members z).mp hz)
  · intro z hz
    exact (exact_members z).mpr (in_component z hz).2

end TileOp.PaperRoute
