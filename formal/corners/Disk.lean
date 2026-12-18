import TileOp.Grid

/-!
# How many job numbers?

Count a disk on the grid of corners. For a fixed i a corner (i,j)
is in the octant disk if i ≤ j and i² + j² ≤ t. Sum each vertical
line just once. No primality test enters this count.
-/

namespace TileOp.Grid.Corners

def last (t : Nat) := floorRoot (t / 2)

def tall (t i : Nat) := floorRoot (t - i*i) + 1 - i

def partialSum (t : Nat) : Nat → Nat
  | 0 => 0
  | i+1 => partialSum t i + tall t i

def disk (t : Nat) := partialSum t (last t + 1)

def outside (R S : Nat) := R * R / (S*S)
def inside (r S : Nat) := (r * r - 1) / (S*S)

end TileOp.Grid.Corners
