import Reunion

/-!
# Getting to either neighbour of A

There are two different questions. Can I get to this prime in 2,667
jumps? Will I then have time to finish? Here I ask only the first.
We need no extra price lists. We can read the distance to Z from any
fastest old crossing. Before then even a walk going in entirely the
wrong direction cannot have noticed the erasure.
-/

namespace TileOp.Corridor.Exchange
open Radial
set_option Elab.async false

/-- The start is free in the inner collar. There is no exit condition. -/
def Arrives (erase : Bool) (q : Point) (n : Nat) : Prop :=
  ∃ p xs, Part erase p n xs q ∧ SqrtSumLE (normSq p) (60000000^2) 40

def Earliest (erase : Bool) (q : Point) (n : Nat) : Prop :=
  Arrives erase q n ∧ ∀ m, Arrives erase q m → n ≤ m

variable {e : Bool} {z : Point} {i n : Nat} {ps : List Point}

/-- If a fastest crossing calls at z on jump i, even a walk allowed
    to stop at z cannot get there sooner. Keep the rest of the crossing. -/
private theorem first_arrival (bound : Lower 518 e n) (trip : Crossing e n ps)
    (visit : ps[i]? = some z) : Earliest e z i := by
  obtain ⟨p,xs,q,rfl,path,start,finish⟩ := trip
  obtain ⟨left,right⟩ := cut path visit
  refine ⟨⟨p,_,left,start⟩,?_⟩
  rintro m ⟨u,ys,earlier,a⟩
  have rival := append earlier right
  have total := bound rival.1 rival.2 a finish
  have inside := (List.getElem?_eq_some_iff.mp visit).choose
  rw [List.length_cons,path.1.count] at inside
  omega

/-- Erasing Z changes no walk of fewer than 2,681 jumps from the collar. -/
private theorem unaffected {e' : Bool} (late : Earliest false Z 2681)
    (early : i < 2681) (arrival : Arrives e z i) : Arrives e' z i := by
  obtain ⟨p,xs,path,start⟩ := arrival
  refine ⟨p,xs,⟨path.1,?_⟩,start⟩
  intro w m
  refine ⟨(path.2 w m).1,?_⟩
  rintro _ rfl
  obtain ⟨j,hit⟩ := List.mem_iff_getElem?.mp m
  have left := (cut path hit).1
  have when := late.2 j ⟨p,_,⟨left.1,fun u h => ⟨(left.2 u h).1,by simp⟩⟩,start⟩
  have inside := (List.getElem?_eq_some_iff.mp hit).choose
  rw [List.length_cons,path.1.count] at inside
  omega

private theorem unchanged {e' : Bool} (late : Earliest false Z 2681)
    (time : Earliest e z 2667) : Earliest e' z 2667 := by
  refine ⟨unaffected late (by decide) time.1,?_⟩
  intro m arrival
  by_cases early : m < 2681
  · exact time.2 m (unaffected late early arrival)
  · omega

theorem both_neighbours {f g h : Rates} {qs : List Point}
    (ok : Block f g h 0 32769) (old : Crossing false 8415 ps) (new : Crossing true 8423 qs)
    (erase : Bool) :
    Earliest erase (438,60010405) 2667 ∧ Earliest erase (443,60010408) 2667 := by
  obtain ⟨a,b⟩ := departure ok old new
  obtain ⟨first,second⟩ := (lower ok).2
  have late := first_arrival first old (before ok ⟨qs,new⟩ old).1
  exact ⟨unchanged late (first_arrival first old a), unchanged late (first_arrival second new b)⟩

end TileOp.Corridor.Exchange
