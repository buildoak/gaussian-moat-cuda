import EdgeChecks

/-!
# Our starting prime cannot be reached from zero

The drawing has done its job. No occurrence of the drawing is needed
in the three conclusions. The third concerns a whole component in the
unrestricted plane.
-/

namespace TileOp.Island.Shore
open Radial Enclosure

set_option Elab.async false

theorem contains_start : Green picture seed := by
  refine ⟨40589,rfl,?_⟩
  have witness : (picture 40589).inside.any (fun s =>
      Nat.ble s.1 66869520 && Nat.ble 66869520 s.2) = true := by decide +kernel
  obtain ⟨i,mem,ab⟩ := List.any_eq_true.mp witness
  simp only [Bool.and_eq_true,Nat.ble_eq] at ab
  exact ⟨i,mem,Int.ofNat_le.mpr ab.1,Int.ofNat_le.mpr ab.2⟩

theorem fence : Cut (Green picture) := island complete contains_start

theorem unreachable :
    ¬ OriginReach GPrime 36 (40589,66869520) ∧ ¬ SeedReach GPrime 36 (40589,66869520) :=
  ⟨fence.no_origin,fence.no_seed⟩

theorem finite :
    ∃ pts : List Point, ∀ p, p ∈ pts ↔ Reach (Edge GPrime 36) (40589,66869520) p :=
  fence.finite 67000000 (bounded complete)

theorem neither {p : Point} (route : Reach (Edge GPrime 36) (40589,66869520) p) :
    ¬ OriginReach GPrime 36 p ∧ ¬ SeedReach GPrime 36 p :=
  fence.separated route

end TileOp.Island.Shore
