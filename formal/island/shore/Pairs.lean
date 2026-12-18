import Land
import TileOp.Adjacent

/-!
# The two noes in §6.18

Here we do not need any of the four walks to A, B, C and D.
Read two columns, then look at where the entire drawing ends.
-/

namespace TileOp.Island.Shore
open Radial Adjacent

set_option Elab.async false

theorem greenB : Green picture B :=
  ⟨34036,rfl,(66858171,66907667),by decide +kernel,by decide,by decide⟩

theorem greenC : Green picture C :=
  ⟨25266,rfl,(66868339,66877050),by decide +kernel,by decide,by decide⟩

theorem awayA : ¬ Green picture A := by
  rintro ⟨x,_,h⟩
  have := ((complete x).high _ h).1
  exact (by decide : ¬ (66000000 : Int) ≤ 58085963) this

theorem two_noes :
    ¬ SeedReach GPrime 36 B ∧ ¬ SeedReach GPrime 36 C :=
  excluded fence greenB greenC

theorem apart : ¬ Reach (Edge GPrime 36) A B ∧ ¬ Reach (Edge GPrime 36) D C := by
  have left : ¬ Reach (Edge GPrime 36) A B := fun path =>
    awayA (stays (p:=B) (q:=A) fence greenB (path.symm (edge_symm _ _)))
  exact ⟨left,fun path =>
    awayA (stays (p:=C) (q:=A) fence greenC ((linked.trans path).symm (edge_symm _ _)))⟩

end TileOp.Island.Shore
