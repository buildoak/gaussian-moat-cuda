import Rows
import Table

/-!
# One number, two very different places

The smaller factor in Figure 53 can be written as 2258² + 1987².
We need only put a minus sign in front of **one** of the other two
coordinates to get both answers in our octant.
-/

namespace TileOp.Landings
open Radial

def left : Point := (2258,1987)
def right : Point := (247500,139883)
def other : Point := (280907479,807638314)

theorem two_places (z : Point) :
    Site FalseBridge.n z ↔ z = other ∨ z = FalseBridge.Z := by
  have hp : ∀ a ∈ [left,right], IsPrime (normSq a).toNat := by
    simp only [List.mem_cons, List.not_mem_nil, or_false]
    rintro a (rfl | rfl)
    · exact FalseBridge.factorization.2.1
    · exact FalseBridge.factorization.2.2
  have e := enumerate (w := z) hp
  rw [show places left [right] = [other,FalseBridge.Z] by decide,
      show value [left,right] = FalseBridge.n by decide] at e
  simpa only [Site, List.mem_cons, List.not_mem_nil, or_false] using e.symm

theorem apart :
    108956495^2 < distSq FalseBridge.Z other ∧ distSq FalseBridge.Z other < 108956496^2 :=
  by decide

theorem one_number :
    Batch witnesses (855000001^2) (855262145^2+1) [(FalseBridge.n,2)] 0 1 0 :=
  present (b:=1) (c:=0) (tested (n:=FalseBridge.n) (d:=FalseBridge.d) (s:=2) (a:=491)
    [⟨9046733,FalseBridge.factorization.2.1⟩,⟨80823503689,FalseBridge.factorization.2.2⟩]
    (by decide +kernel) rfl 9046733 (by decide) (by decide +kernel))
    (by decide) left [right] (by
      simp only [List.mem_cons, List.not_mem_nil, or_false]
      rintro z (rfl | rfl)
      · exact FalseBridge.factorization.2.1
      · exact FalseBridge.factorization.2.2) rfl (by decide +kernel) (by decide)

theorem what_if {f : Nat → Int} (valid : Sieve.ValidRoots f) {z : Point}
    (h : Site FalseBridge.n z) :
    ¬ GPrime z ∧ FalseBridge.OneRound f z ∧ ¬ FalseBridge.Both f witnesses z ∧
    FalseBridge.Both f (plus witnesses) z := by
  obtain ⟨a,b,c,d⟩ := one_number.effect (z := z) valid
    ⟨_, List.mem_cons_self, h⟩
  exact ⟨a,b,c,d.mpr h.1⟩

end TileOp.Landings
