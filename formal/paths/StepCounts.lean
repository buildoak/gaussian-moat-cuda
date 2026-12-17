import TileOp.Walk

/-!
# Two questions about the jumps in a saved walk

Follow the list once, keeping the current point and two counters.
The first answers how often the impala takes a jump of squared
length exactly 40. The second counts the jumps which take it
strictly closer to zero. These two groups can overlap.
-/

namespace TileOp.PaperRoute
open Radial

structure Totals where
  here : Point
  full : Nat
  inward : Nat

def step (s : Totals) (q : Point) : Totals :=
  ⟨q, if distSq s.here q = 40 then s.full + 1 else s.full,
    if normSq q < normSq s.here then s.inward + 1 else s.inward⟩

def Counts (first : Totals) (xs : List Point) (last : Totals) : Prop :=
  xs.foldl step first = last

theorem Counts.append {a b c : Totals} {xs ys : List Point}
    (left : Counts a xs b) (right : Counts b ys c) : Counts a (xs ++ ys) c := by
  unfold Counts at *
  rw [List.foldl_append, left, right]

end TileOp.PaperRoute
