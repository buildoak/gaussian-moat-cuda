import Pair
import Turn
import Outward
import Lower
import Upper

/-!
# Three ways in. What can I do with one long jump?

Landings are unrestricted in the plane. A ticket lets the impala
make one jump of squared length up to 40. Other jumps cost no ticket
and have squared length at most 36. We may spend less than our allowance.
-/

namespace TileOp.Island.Ticket
open Radial PaperRoute

abbrev Free := Reach (Edge GPrime 36)

/-- Spend one ticket on p to q on the way from a to b. -/
def One (a p q b : Point) : Prop :=
  Free a p ∧ Edge GPrime 40 p q ∧ Free q b

/-- Can the jump p to q bring us into the pair if we have two tickets?
    We may spend the first ticket at any earlier point, or keep it. -/
def Two (a p q : Point) : Prop :=
  (Free a p ∨ ∃ u v, One a u v p) ∧ p ∉ sites ∧ q ∈ sites ∧ Edge GPrime 40 p q

abbrev U : Point := (78930,66888871)
abbrev V : Point := (78932,66888877)

theorem around : One P U V R ∧ One P U V S := by
  have jump : Edge GPrime 40 U V :=
    ⟨go.last.1.1,lower.first.1.1,by decide,by decide⟩
  exact ⟨⟨go.in_plane,jump,lower.in_plane⟩,⟨go.in_plane,jump,upper.in_plane⟩⟩

variable {a p q : Point}

/-- With two tickets all three entries work, even if we start at P. -/
theorem three (here : Free a P) :
    Two a p q ↔ (p = P ∧ q = Q) ∨ (p = R ∧ q = Q') ∨ (p = S ∧ q = Q') := by
  refine ⟨fun h => incoming.mp h.2, fun h => ⟨?_,incoming.mpr h⟩⟩
  rcases h with ⟨rfl,_⟩ | ⟨rfl,_⟩ | ⟨rfl,_⟩
  · exact Or.inl here
  · exact Or.inr ⟨U,V,here.trans around.1.1,around.1.2⟩
  · exact Or.inr ⟨U,V,here.trans around.2.1,around.2.2⟩

/-- The two extra entries stand or fall together because R and S
    are four units apart. It suffices to rule out reaching R for free. -/
theorem unique (here : Free a P) (away : ¬ Free a R) :
    One a p q Q ↔ p = P ∧ q = Q := by
  constructor
  · rintro ⟨before,long,after⟩
    have outside : p ∉ sites := by
      intro mem
      exact barrier (by decide : (36 : Int) < 40) (by decide : P ∉ sites) mem
        ((here.symm (edge_symm _ _)).trans before)
    have inside := (exactly q).mp (after.symm (edge_symm _ _))
    rcases enter outside inside long with h | ⟨rfl,_⟩ | ⟨rfl,_⟩
    · exact h
    · exact False.elim (away before)
    · have back : Edge GPrime 36 S R :=
        ⟨second.1,first.1,by decide,by decide⟩
      exact False.elim (away (before.trans (Reach.single back)))
  · rintro ⟨rfl,rfl⟩
    exact ⟨here,direct,.refl⟩

end TileOp.Island.Ticket
