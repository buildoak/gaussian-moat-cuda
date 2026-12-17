import SpliceResult
import TileOp.Distance

/-!
The optional end-to-end replay. The imported SpliceResult is generated
from the two archived walks. Only the two Boolean checks remain as
hypotheses. In particular the upper bounds are supplied by the actual
coordinate lists and the two tile lists are definitionally equal.
-/

namespace TileOp.PaperRoute
open Radial

theorem same_tiles : tiles = Distance.archived ∧ extraTile = Distance.extra :=
  ⟨rfl, rfl⟩

theorem crossing_lengths {old new : Point → Nat}
    (one : Distance.check Distance.archived 10332 old = true)
    (two : Distance.check (Distance.extra :: Distance.archived) 9756 new = true) :
    Distance.Minimum tiles 10332 ∧ Distance.Minimum (extraTile :: tiles) 9756 :=
  Distance.both old_walk route old_covered extra one two

theorem from_X_to_Y {old new : Point → Nat}
    (one : Distance.check Distance.archived 10332 old = true)
    (two : Distance.check (Distance.extra :: Distance.archived) 9756 new = true) :
    Distance.Shortest tiles (6707576,79730841) (6707227,79731368) 753 ∧
    Distance.Shortest (extraTile :: tiles) (6707576,79730841) (6707227,79731368) 177 :=
  Distance.meetings exchange old_covered extra one two

/-- In particular, no successful label table can change the starting
    number or omit X. Codes are one more than the numbers on the map. -/
theorem old_codes {f : Point → Nat} (ok : Distance.check Distance.archived 10332 f = true) :
    f Distance.start = 1 ∧ f (6707576,79730841) = 8155 ∧ f (6707227,79731368) = 8908 ∧
    f Distance.finish = 10333 := by
  obtain ⟨a,b,bound⟩ := Distance.along ok old_walk old_covered
  have first := a.start (by decide)
  have last := b.finish (by decide)
  refine ⟨first, ?_, ?_, ?_⟩
  · exact Distance.code_at ok old_walk old_covered (by decide) (by decide) exchange.oldX
  · exact Distance.code_at ok old_walk old_covered (by decide) (by decide) exchange.oldY
  · change f (6707370,79734161) = _
    omega

theorem new_codes {f : Point → Nat}
    (ok : Distance.check (Distance.extra :: Distance.archived) 9756 f = true) :
    f Distance.start = 1 ∧ f (6707576,79730841) = 8155 ∧ f (6707227,79731368) = 8332 ∧
    f Distance.finish = 9757 := by
  obtain ⟨a,b,bound⟩ := Distance.along ok route extra.all
  have first := a.start (by decide)
  have last := b.finish (by decide)
  refine ⟨first, ?_, ?_, ?_⟩
  · exact Distance.code_at ok route extra.all (by decide) (by decide) exchange.newX
  · exact Distance.code_at ok route extra.all (by decide) (by decide) exchange.newY
  · change f (6707370,79734161) = _
    omega

/-- The upper bounds alone force rejection in the last three controls.
    No successful evaluation of the program is needed for this result. -/
theorem impossible (f : Point → Nat) :
    Distance.check Distance.archived 10333 f = false ∧
    Distance.check (Distance.extra :: Distance.archived) 9757 f = false ∧
    Distance.check (Distance.extra :: Distance.archived) 10332 f = false := by
  have old : Distance.CrossingIn Distance.archived 10332 :=
    ⟨_, _, _, old_walk, old_covered, by decide, by decide⟩
  have added : Distance.CrossingIn (Distance.extra :: Distance.archived) 9756 :=
    ⟨_, _, _, route, extra.all, by decide, by decide⟩
  exact ⟨Distance.too_far old (by decide) f, Distance.too_far added (by decide) f,
    Distance.too_far added (by decide) f⟩

end TileOp.PaperRoute
