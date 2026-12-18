import TileOp.Distance
import Enclosure

/-!
# Did we keep the whole halo?

On each of 269 vertical lines through the square and its margin,
look for one interval that covers the bottom and top of the line.
The same interval then takes care of every point in between. We do
this before asking which points belong to the ring or are prime.
-/

namespace TileOp.Distance.Paper
open Radial Walk Walk.Splice Enclosure

set_option Elab.async false

def containsY (s : Spans) (y : Nat) : Bool :=
  s.any fun i => Nat.ble i.1 y && Nat.ble y i.2

theorem containsY_of_mem {s : Spans} {y : Nat} (h : Mem s (y : Int)) :
    containsY s y = true := by
  obtain ⟨i,m,lo,hi⟩ := h
  refine List.any_eq_true.mpr ⟨i,m,?_⟩
  simp only [Bool.and_eq_true,Nat.ble_eq]
  exact ⟨Int.ofNat_le.mp lo,Int.ofNat_le.mp hi⟩

/-- Both ends of a segment are included. Overlaps between halos can
    give us a longer interval than we need for this particular tile. -/
def fits (f : Nat → Spans) (t : Tile) : Bool :=
  let lo := t.2 * 256 - 6
  let hi := t.2 * 256 + 262
  (List.range 269).all fun i =>
    (f (t.1 * 256 + i - 6)).any fun j => Nat.ble j.1 lo && Nat.ble hi j.2

theorem fits_sound {f : Nat → Spans} {t : Tile} (ok : fits f t = true)
    {x y : Nat} (inside : Grid.Halo 256 6 t.1 t.2 x y) :
    Mem (f x) (y : Int) := by
  unfold Grid.Halo Grid.WideBand at inside
  let i := x + 6 - t.1 * 256
  have ix : i ∈ List.range 269 := List.mem_range.mpr (by unfold i; omega)
  have place : t.1 * 256 + i - 6 = x := by unfold i; omega
  have test := List.all_eq_true.mp ok i ix
  rw [place] at test
  obtain ⟨j,m,ends⟩ := List.any_eq_true.mp test
  simp only [Bool.and_eq_true,Nat.ble_eq] at ends
  exact ⟨j,m,by omega,by omega⟩

/-- The original 157 halos must fit the first drawing. Check all of
    them again in the second drawing, along with the one we added. -/
def admits (f g : Nat → Spans) : Bool :=
  archived.all (fits f) && (extra :: archived).all (fits g)

/-- The square lists are joined before we read off the conclusion.
    Keep the computations for the different batches independent. -/
structure Batch (f : Nat → Spans) (ts : List Tile) : Prop where
  ok : ts.all (fits f) = true

theorem together {f : Nat → Spans} {a b : List Tile}
    (left : Batch f a) (right : Batch f b) : Batch f (a ++ b) :=
  ⟨by simp only [List.all_append,left.ok,right.ok,Bool.and_self]⟩

theorem enough {f g : Nat → Spans} (old : Batch f archived)
    (new : Batch g (extra :: archived)) : admits f g = true := by
  rw [admits,Bool.and_eq_true]
  exact ⟨old.ok,new.ok⟩

theorem covers {f g : Nat → Spans} (ok : admits f g = true) :
    (∀ t ∈ archived, fits f t = true) ∧ ∀ t ∈ extra :: archived, fits g t = true := by
  simpa only [admits,Bool.and_eq_true,List.all_eq_true] using ok

end TileOp.Distance.Paper
