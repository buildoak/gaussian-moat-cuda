import TileOp.Folding

/-! A set of possible takeoffs and an allowance for all their landings.
    Each list consists of closed intervals of the second coordinate. -/
namespace TileOp.Enclosure
open Radial

abbrev Spans := List (Nat × Nat)

def Mem (s : Spans) (y : Int) : Prop := ∃ i ∈ s, (i.1 : Int) ≤ y ∧ y ≤ (i.2 : Int)

structure Column where
  inside : Spans
  outside : Spans

def Defended (x : Nat) (r : Column) : Prop :=
  ∀ y : Int, Mem r.outside y → GPrime (x,y) → Mem r.inside y

def Contained (x : Nat) (f : Nat → Column) : Prop :=
  ∀ y u v : Int, Mem (f x).inside y → distSq (x,y) (u,v) ≤ 36 →
    ∃ j : Nat, u = (j : Int) ∧ Mem (f j).outside v

end TileOp.Enclosure
