import Enclosure

/-!
# Where could one jump land?

Work one takeoff column at a time. A displacement of six units to
either side leaves no room for any vertical movement. With only five
to the side, we have three units left vertically. We can test the
whole interval of possible landings by looking at its two ends.
-/

namespace TileOp.Enclosure
open Radial

set_option Elab.async false

/-- Count columns from the left of the disk, so index 6 is the
    takeoff column. Use natural numbers throughout the check. -/
private def profile : List (Nat × Nat) :=
  [(0,0),(1,3),(2,4),(3,5),(4,5),(5,5),(6,6),(7,5),(8,5),(9,5),(10,4),(11,3),(12,0)]

/-- Each allowance is attainable and one more unit is impossible. -/
private theorem complete : ∀ t : Fin 13, ∃ e ∈ profile, e.1 = t.val ∧
    (e.2 : Int)^2 ≤ 36 - ((6 : Int) - t.val)^2 ∧
    36 - ((6 : Int) - t.val)^2 < ((e.2 : Int) + 1)^2 := by
  decide +kernel

private def fits (d : Nat) (a b : Nat × Nat) : Bool :=
  Nat.ble (b.1 + d) a.1 && Nat.ble (a.2 + d) b.2

private theorem fits_sound {d : Nat} {a b : Nat × Nat} (ok : fits d a b = true)
    {y v : Int} (lo : (a.1 : Int) ≤ y) (hi : y ≤ (a.2 : Int))
    (low : y - d ≤ v) (high : v ≤ y + d) :
    (b.1 : Int) ≤ v ∧ v ≤ (b.2 : Int) := by
  simp only [fits, Bool.and_eq_true, Nat.ble_eq] at ok
  omega

/-- Read the landing intervals from bottom to top. Cross a takeoff
    interval off the list only when its expansion fits in the current
    landing interval. A different order may waste a witness. It can
    never make an invalid witness pass. -/
private def covered (d : Nat) (a b : Spans) : Bool :=
  (b.foldl (fun left j => left.dropWhile fun i => fits d i j) a).isEmpty

private theorem covered_sound {a b : Spans} {d : Nat} (ok : covered d a b = true)
    {y v : Int} (takeoff : Mem a y) (low : y - d ≤ v) (high : v ≤ y + d) :
    Mem b v := by
  obtain ⟨i,m,lo,hi⟩ := takeoff
  induction b generalizing a with
  | nil =>
    simp only [covered, List.foldl_nil, List.isEmpty_iff] at ok
    simp [ok] at m
  | cons j b ih =>
    let pass := fun k => fits d k j
    rw [← List.takeWhile_append_dropWhile (p := pass) (l := a)] at m
    rcases List.mem_append.mp m with used | later
    · have fit := List.all_eq_true.mp List.all_takeWhile i used
      exact ⟨j,.head _,fits_sound fit lo hi low high⟩
    · obtain ⟨k,n,bounds⟩ := ih ok later
      exact ⟨k,.tail _ n,bounds⟩

/-- If the walk has already been folded into the octant, a landing
    cannot have a negative first coordinate. Column zero is possible.
    Test the sign before subtracting six in the natural numbers. -/
def folded (x : Nat) (f : Nat → Column) : Bool :=
  let a := (f x).inside
  a.isEmpty || profile.all fun e =>
    let col := x + e.1
    Nat.ble col 5 || covered e.2 a (f (col - 6)).outside

theorem folded_sound {x : Nat} {f : Nat → Column} (h : folded x f = true) :
    ∀ y u v : Int, 0 ≤ u → Mem (f x).inside y → distSq (x,y) (u,v) ≤ 36 →
      Mem (f u.toNat).outside v := by
  intro y u v nonneg takeoff near
  simp only [folded, Bool.or_eq_true, List.isEmpty_iff, List.all_eq_true, Nat.ble_eq] at h
  rcases h with empty | ok
  · simp [Mem,empty] at takeoff
  have col := (bounds_of_distSq (C := 6) (by decide) (by decide) near).1
  dsimp at col
  let t : Fin 13 := ⟨(u + 6 - x).toNat,by omega⟩
  obtain ⟨e,m,index,_,width⟩ := complete t
  dsimp [t] at index width
  have diff : (x : Int) - u = 6 - ((u + 6 - x).toNat : Int) := by omega
  rw [← diff] at width
  have vertical : distSq (0,y) (0,v) ≤ 36 - ((x : Int) - u)^2 := by
    simp only [distSq, Int.sub_self] at near ⊢
    omega
  have bound := (bounds_of_distSq (Int.natCast_nonneg e.2) width vertical).2
  dsimp at bound
  rcases ok e m with skip | good
  · omega
  · rw [show x + e.1 - 6 = u.toNat by omega] at good
    exact covered_sound good takeoff (by omega) (by omega)

/-- For an unrestricted walk we must also rule out all landings to
    the left of column zero. An empty takeoff column is harmless. -/
def fan (x : Nat) (f : Nat → Column) : Bool :=
  (Nat.ble 6 x || (f x).inside.isEmpty) && folded x f

theorem fan_sound {x : Nat} {f : Nat → Column} (h : fan x f = true) :
    Contained x f := by
  intro y u v takeoff near
  simp only [fan, Bool.or_eq_true, Bool.and_eq_true, Nat.ble_eq, List.isEmpty_iff] at h
  obtain ⟨base | empty, ok⟩ := h
  · have col := (bounds_of_distSq (C := 6) (by decide) (by decide) near).1
    dsimp at col
    exact ⟨u.toNat,by omega,folded_sound ok y u v (by omega) takeoff near⟩
  · simp [Mem,empty] at takeoff

end TileOp.Enclosure
