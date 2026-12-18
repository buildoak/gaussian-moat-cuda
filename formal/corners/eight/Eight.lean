import Fork
import Splice
import Fares

/-!
# Erase one point

Take the annulus from 60,000,000 to 60,032,768. In the first octant
keep the points with x at most 518 and allow jumps of squared length
at most 40. Count the departure as point zero. The two drawings differ
only at Z = (450, 60010451).

Splice gives one walk in each drawing. Fares makes both lengths exact.
In the following counts both endpoints are free to vary within their
collars. Two walks are different if their lists of points differ.
-/

namespace TileOp.Corridor.Exchange
open Radial

set_option Elab.async false

theorem crossing : ∃ ps, Crossing true 8423 ps := by
  obtain ⟨xs,path,keep⟩ := TileOp.Splice.without_Z
  exact ⟨_,_,_,_,rfl,⟨path,fun p m => ⟨(keep p m).1,fun _ => (keep p m).2⟩⟩,TileOp.Splice.collars⟩

variable {xs : List Point}

/-- Keep either pair of ends. Every valid replacement still gives
    a shortest crossing in the corresponding drawing. -/
theorem same_ends :
    (∀ ps, Crossing false 8415 ps ↔
      ∃ u v, Outside true u ∧ Middle false 34 v ∧ put u v = ps) ∧
    (∀ ps, Crossing true 8423 ps ↔
      ∃ u v, Outside true u ∧ Middle true 42 v ∧ put u v = ps) :=
  (decompose signed crossing).2

theorem multiplicity :
    ∃ k, 0 < k ∧ Inventory (Outside true) k ∧
      Inventory (Crossing false 8415) (k*77568) ∧ Inventory (Crossing true 8423) (k*3200) :=
  factor signed crossing short longer

/-- Removing Z leaves exactly 25/606 of the former count. -/
theorem counts :
    ∃ a b, 0 < b ∧ Inventory (Crossing false 8415) a ∧ Inventory (Crossing true 8423) b ∧
      25*a = 606*b :=
  ratio signed crossing short longer

/-- One in 101 of the old shortest crossings visited D. -/
theorem odds :
    ∃ n, 0 < n ∧ Inventory (fun ps => Crossing false 8415 ps ∧ D ∈ ps) n ∧
      Inventory (Crossing false 8415) (101*n) :=
  one_in_101 signed crossing short through_D

theorem step_before (road : Crossing false 8415 xs) :
    xs[2681]? = some Z ∧ xs[2682]? = some (449,60010454) ∧
    (D ∈ xs → xs[2688]? = some D) :=
  before signed crossing road

/-- Now every shortest crossing visits D. -/
theorem step_after (road : Crossing true 8423 xs) :
    xs[2682]? = some (497,60010428) ∧ xs[2683]? = some (497,60010432) ∧
    xs[2696]? = some D :=
  after signed road

/-- Both minima, including attainment and the comparison with
    every rival, in one statement about lists of points. -/
theorem exact_lengths :
    (∃ ps, Crossing false 8415 ps) ∧ (∀ n ps, Crossing false n ps → 8415 ≤ n) ∧
    (∃ ps, Crossing true 8423 ps) ∧ (∀ n ps, Crossing true n ps → 8423 ≤ n) := by
  obtain ⟨xs,path,keep⟩ := TileOp.Splice.ordinary
  refine ⟨⟨_,_,_,_,rfl,⟨path,fun p m => ⟨keep p m,by simp⟩⟩,TileOp.Splice.collars⟩,
    ?_,crossing,?_⟩
  · rintro n ps ⟨_,_,_,_,walk,a,b⟩
    exact (lower signed).2.1 walk.1 walk.2 a b
  · rintro n ps ⟨_,_,_,_,walk,a,b⟩
    exact (lower signed).2.2 walk.1 walk.2 a b

/-- Even if I let you stop at either neighbour, in either drawing,
    you must spend 2,667 jumps to get there from the inner collar. -/
theorem four_arrivals (erase : Bool) :
    Earliest erase (438,60010405) 2667 ∧ Earliest erase (443,60010408) 2667 := by
  obtain ⟨_,old⟩ := exact_lengths.1
  obtain ⟨_,new⟩ := crossing
  exact both_neighbours signed old new erase

/-- All fastest walks take different first jumps after A in the two drawings. -/
theorem parting {ys : List Point} (old : Crossing false 8415 xs) (new : Crossing true 8423 ys) :
    xs[2667]? = some (438,60010405) ∧ ys[2667]? = some (443,60010408) :=
  departure signed old new

/-- The first possible reunion occurs at one of four points in time.
    That early repair can preserve the original approach to A as well. -/
theorem first_chance (road : Crossing false 8415 xs) :
    ∃ j, (j = 22 ∨ j = 23 ∨ j = 33 ∨ j = 34) ∧ First j xs ∧
      ∃ qs, Crossing true 8423 qs ∧ xs.drop (2666+j) = qs.drop (2674+j) ∧
        xs.take 2667 = qs.take 2667 :=
  repair signed crossing road

/-- There are four possible first meeting points, one at each time. -/
theorem places {j : Nat} (first : First j xs) :
    (j = 22 ∧ xs[2688]? = some D) ∨ (j = 23 ∧ xs[2689]? = some (452,60010483)) ∨
    (j = 33 ∧ xs[2699]? = some (444,60010529)) ∨ (j = 34 ∧ xs[2700]? = some B) :=
  first_site signed crossing first

theorem at_D (road : Crossing false 8415 xs) : First 22 xs ↔ D ∈ xs :=
  earliest_D signed crossing road

theorem reunions :
    ∃ n, 0 < n ∧ Inventory (Crossing false 8415) (101*n) ∧
      Inventory (First 22) n ∧ Inventory (First 23) (4*n) ∧
      Inventory (First 33) (48*n) ∧ Inventory (First 34) (48*n) :=
  distribution signed crossing

/-- One pair of ends. Each of the 77,568 old middles gets one vote. -/
theorem by_middle {r : List Point × List Point} (sides : Outside true r) :
    Inventory (fun v => Middle false 34 v ∧ First 22 (put r v)) 768 ∧
    Inventory (fun v => Middle false 34 v ∧ First 23 (put r v)) 3072 ∧
    Inventory (fun v => Middle false 34 v ∧ First 33 (put r v)) 36864 ∧
    Inventory (fun v => Middle false 34 v ∧ First 34 (put r v)) 36864 :=
  given_ends signed crossing sides

end TileOp.Corridor.Exchange
