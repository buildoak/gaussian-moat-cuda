import Product
import Counter

/-!
# Where is every impala on jump 2,682?

With Z on the map, everyone has just left it. They are now at Q.
Erase Z. We shall need eight more jumps. At the same instant
everyone is 48 units farther right, about to jump from U to V.
At D we get a different question. Was this particular impala
going to visit D in the first place?
-/

namespace TileOp.Corridor.Exchange
open Radial

set_option Elab.async false

theorem short : Inventory (Middle false 34) 77568 := by
  obtain ⟨rs,nd,len,mem⟩ := Counter.all34
  refine ⟨rs,nd,len,fun xs => (mem xs).trans ?_⟩
  simp [Middle,Part,A,B]

theorem longer : Inventory (Middle true 42) 3200 := by
  obtain ⟨rs,nd,len,mem⟩ := Counter.all42
  refine ⟨rs,nd,len,fun xs => (mem xs).trans ?_⟩
  simp [Middle,Part,A,B,Z]

theorem through_D : Inventory (fun v => Middle false 34 v ∧ D ∈ v) 768 := by
  obtain ⟨rs,nd,len,mem⟩ := Counter.all34D
  refine ⟨rs,nd,len,fun xs => (mem xs).trans ?_⟩
  have ne : (455,60010478) ≠ ((444,60010405) : Point) := by decide
  simp [Middle,Part,A,B,D,ne,and_assoc]

variable {f g h : Rates} {xs : List Point}

private theorem old_path {v : List Point} (mid : Middle false 34 v) :
    Counter.ToB false Counter.A v ∧ v.length = 34 :=
  Counter.same34.mpr ⟨mid.1,fun _ m => (mid.2 _ m).1⟩

private theorem new_path {v : List Point} (mid : Middle true 42 v) :
    Counter.ToB true Counter.A v ∧ v.length = 42 :=
  Counter.same42.mpr ⟨mid.1,fun _ m => ⟨(mid.2 _ m).1,(mid.2 _ m).2 rfl⟩⟩

theorem before (ok : Block f g h 0 32769)
    (trip : ∃ ps, Crossing true 8423 ps) (road : Crossing false 8415 xs) :
    xs[2681]? = some Z ∧ xs[2682]? = some (449,60010454) ∧
    (D ∈ xs → xs[2688]? = some D) := by
  obtain ⟨u,v,ends,mid,rfl⟩ := ((decompose ok trip).2.1 xs).mp road
  obtain ⟨path,len⟩ := old_path mid
  obtain ⟨one,two⟩ := Counter.at15 path (Nat.le_of_eq len)
  refine ⟨shift (i:=14) ends one,shift (i:=15) ends two,?_⟩
  intro visit
  have m := in_middle ok through_D ends visit
  exact shift (i:=21) ends (Counter.at22 path len (List.mem_cons_of_mem _ m))

theorem after (ok : Block f g h 0 32769) (road : Crossing true 8423 xs) :
    xs[2682]? = some (497,60010428) ∧ xs[2683]? = some (497,60010432) ∧
    xs[2696]? = some D := by
  obtain ⟨u,v,ends,mid,rfl⟩ := ((decompose ok ⟨xs,road⟩).2.2 xs).mp road
  obtain ⟨path,len⟩ := new_path mid
  obtain ⟨one,two⟩ := Counter.at17 path (Nat.le_of_eq len)
  exact ⟨shift (i:=15) ends one,shift (i:=16) ends two,
    shift (i:=29) ends (Counter.at30 path (Nat.le_of_eq len))⟩

end TileOp.Corridor.Exchange
