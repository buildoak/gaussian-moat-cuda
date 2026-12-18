import TwinData

/-!
# How much paper do we need for the other dot?

The board has 206 centres. At each one we need the whole disk
of squared radius 40. I put a bit at every possible landing,
including a jump of length zero. The bits come in rows of 128.
That leaves room for the edges of the disks and lets us count
the squares in the union just once.
-/

namespace TileOp.Twin
open Radial

set_option Elab.async false
set_option maxRecDepth 4096
set_option maxHeartbeats 2000000

variable {p q : Point}

/-- The coordinates below are in the original lattice. -/
theorem bounds (h : p ∈ board) :
    280907413 ≤ p.1 ∧ p.1 ≤ 280907510 ∧ 807638300 ≤ p.2 ∧ p.2 ≤ 807638430 := by
  have small : ∀ z ∈ board,
      280907413 ≤ z.1 ∧ z.1 ≤ 280907510 ∧ 807638300 ≤ z.2 ∧ z.2 ≤ 807638430 :=
    by decide +kernel
  exact small p h

/-! ## The picture supplied by the program -/

def offsets : List Nat :=
  (List.range 169).filter fun j =>
    decide ((((j%13 : Nat) : Int) - 6)^2 + (((j/13 : Nat) : Int) - 6)^2 ≤ 40)

def slot (j : Nat) := j%13 + 128*(j/13)

def mark : List Nat → Nat
  | [] => 0
  | j :: js => 2^(slot j) ||| mark js

/-- Place the lower left corner of the thirteen by thirteen square
    around p at this bit. -/
def shift (p : Point) :=
  (p.1 - 280907413).toNat + 128 * (p.2 - 807638300).toNat

private def unique (used : Nat) : List Point → Bool
  | [] => true
  | p :: ps =>
    !used.testBit (shift p) && unique (used ||| 2^(shift p)) ps

private theorem unique_of_test {xs : List Point} {used : Nat} (ok : unique used xs = true) :
    xs.Nodup ∧ ∀ z ∈ xs, used.testBit (shift z) = false := by
  induction xs generalizing used with
  | nil => simp
  | cons z zs ih =>
    rw [unique,Bool.and_eq_true,Bool.not_eq_true'] at ok
    have more := ih ok.2
    have clear (u : Point) (h : u ∈ zs) :
        used.testBit (shift u) = false ∧ shift z ≠ shift u := by
      have other := more.2 u h
      rw [Nat.testBit_or,Nat.testBit_two_pow,Bool.or_eq_false_iff,decide_eq_false_iff_not] at other
      exact other
    refine ⟨List.nodup_cons.mpr ⟨fun h => (clear z h).2 rfl,more.1⟩,?_⟩
    intro u hu
    rcases List.mem_cons.mp hu with rfl | later
    · exact ok.1
    · exact (clear _ later).1

theorem count : board.Nodup ∧ board.length = 206 ∧ crew.length = 204 :=
  ⟨(unique_of_test (used := 0) (xs := board) (by decide +kernel)).1,by decide +kernel⟩

def paint : List Point → Nat
  | [] => 0
  | p :: ps => (mark offsets <<< shift p) ||| paint ps

private theorem one_more {α : Type} {x : α} {xs : List α} {P : α → Prop} :
    (∃ z ∈ x :: xs, P z) ↔ P x ∨ ∃ z ∈ xs, P z := by
  constructor
  · rintro ⟨z,m,h⟩
    rcases List.mem_cons.mp m with rfl | tail
    · exact .inl h
    · exact .inr ⟨z,tail,h⟩
  · rintro (h | ⟨z,m,h⟩)
    · exact ⟨x,List.mem_cons_self,h⟩
    · exact ⟨z,List.mem_cons_of_mem _ m,h⟩

private theorem marks (js : List Nat) (i : Nat) :
    (mark js).testBit i = true ↔ ∃ j ∈ js, i = slot j := by
  induction js with
  | nil => simp [mark]
  | cons j js ih =>
    rw [mark,Nat.testBit_or,Nat.testBit_two_pow,Bool.or_eq_true,decide_eq_true_eq,ih]
    rw [one_more,eq_comm (a := slot j)]

theorem painted (xs : List Point) (i : Nat) :
    (paint xs).testBit i = true ↔ ∃ z ∈ xs, ∃ j ∈ offsets, i = shift z + slot j := by
  induction xs with
  | nil => simp [paint]
  | cons z zs ih =>
    rw [paint,Nat.testBit_or,Nat.testBit_shiftLeft,Bool.or_eq_true,Bool.and_eq_true,
      decide_eq_true_eq,marks,ih]
    rw [one_more]
    constructor
    · rintro (⟨h,j,m,e⟩ | tail)
      · exact .inl ⟨j,m,by omega⟩
      · exact .inr tail
    · rintro (⟨j,m,e⟩ | tail)
      · exact .inl ⟨by omega,j,m,by omega⟩
      · exact .inr tail

theorem drawing : picture = paint board := by decide +kernel

def site (i : Nat) : Point :=
  (280907407 + ((i%128 : Nat) : Int),807638294 + ((i/128 : Nat) : Int))

def slice (lo n : Nat) : List Point :=
  ((List.range' lo n).filter picture.testBit).map site

def sites : List Point := slice 0 18304

theorem from_slot {j : Nat} (h : p ∈ board) (m : j ∈ offsets) :
    shift p + slot j < 18304 ∧ distSq p (site (shift p + slot j)) ≤ 40 := by
  obtain ⟨u,v⟩ := List.mem_filter.mp m
  rw [List.mem_range] at u
  have := bounds h
  let i := shift p + slot j
  have hx : p.1 - (site i).1 = -(((j%13 : Nat) : Int) - 6) := by
    dsimp [site,i,shift,slot]; omega
  have hy : p.2 - (site i).2 = -(((j/13 : Nat) : Int) - 6) := by
    dsimp [site,i,shift,slot]; omega
  change i < 18304 ∧ distSq p (site i) ≤ 40
  constructor
  · unfold i shift slot; omega
  · have e : ∀ t : Int, (-t)^2 = t^2 := by intro t; grind
    rw [distSq,hx,hy,e,e]
    exact of_decide_eq_true v

private theorem to_slot (h : p ∈ board) (d : distSq p q ≤ 40) :
    ∃ j ∈ offsets, site (shift p + slot j) = q := by
  have := bounds h
  have near := bounds_of_distSq (C := 6) (by decide) (by decide) d
  let j := (q.1 - p.1 + 6).toNat + 13 * (q.2 - p.2 + 6).toNat
  have hx : ((j%13 : Nat) : Int) - 6 = -(p.1 - q.1) := by unfold j; omega
  have hy : ((j/13 : Nat) : Int) - 6 = -(p.2 - q.2) := by unfold j; omega
  refine ⟨j,List.mem_filter.mpr ⟨List.mem_range.mpr (by unfold j; omega),?_⟩,?_⟩
  · have e : ∀ t : Int, (-t)^2 = t^2 := by intro t; grind
    apply decide_eq_true
    rw [hx,hy,e,e]
    exact d
  · apply Prod.ext <;> dsimp [site,shift,slot] <;> omega

/-- This accounts for every lattice site, even a landing on a composite. -/
theorem mem_sites : q ∈ sites ↔ ∃ z ∈ board, distSq z q ≤ 40 := by
  rw [sites,slice,List.mem_map]
  constructor
  · rintro ⟨i,m,rfl⟩
    have bit := (List.mem_filter.mp m).2
    rw [drawing,painted] at bit
    obtain ⟨z,h,j,entry,rfl⟩ := bit
    exact ⟨z,h,(from_slot h entry).2⟩
  · rintro ⟨z,h,d⟩
    obtain ⟨j,m,e⟩ := to_slot h d
    refine ⟨_,List.mem_filter.mpr ⟨List.mem_range'_1.mpr ⟨Nat.zero_le _,(from_slot h m).1⟩,?_⟩,e⟩
    rw [drawing,painted]
    exact ⟨z,h,j,m,rfl⟩

theorem distinct : sites.Nodup := by
  unfold sites slice List.Nodup
  apply List.pairwise_map.mpr
  apply List.Pairwise.imp _ (List.Pairwise.filter _ (List.nodup_range' (step := 1)))
  intro i j ne eq
  have hx := congrArg Prod.fst eq
  have hy := congrArg Prod.snd eq
  simp only [site] at hx hy
  omega

/-! ## Give the 205 prime dots their own certificates -/

def matchesDots : List Point → List Lucas.Prime → Bool
  | [], [] => true
  | (x,y) :: ps, t :: ts =>
    decide (x ≠ 0 ∧ y ≠ 0 ∧ (normSq (x,y)).toNat = t.value) && matchesDots ps ts
  | _, _ => false

theorem match_dots (ps : List Point) (ts : List Lucas.Prime) (yes : matchesDots ps ts = true)
    (mem : p ∈ ps) : GPrime p := by
  induction ps generalizing ts with
  | nil => contradiction
  | cons z zs ih =>
    obtain ⟨x,y⟩ := z
    cases ts with
    | nil => contradiction
    | cons t ts =>
      rw [matchesDots,Bool.and_eq_true,decide_eq_true_eq] at yes
      obtain ⟨⟨nx,ny,eq⟩,ok⟩ := yes
      rcases List.mem_cons.mp mem with rfl | h
      · exact .inl ⟨nx,ny,eq.symm ▸ t.certified⟩
      · exact ih _ ok h

/-! ## One line at a time -/

/-- Count all sites in this piece of the picture and rule out every
    base-two Fermat survivor that was left off the board. -/
def Done (lo n k : Nat) : Prop :=
  (slice lo n).length = k ∧ ∀ z ∈ slice lo n, FalseBridge.fermatTest z = true → z ∈ board

theorem Done.join {lo a b m n : Nat} (first : Done lo a m) (second : Done (lo+a) b n) :
    Done lo (a+b) (m+n) := by
  have e : slice lo (a+b) = slice lo a ++ slice (lo+a) b := by
    rw [slice,← List.range'_append_1,List.filter_append,List.map_append]
    rfl
  rw [Done,e,List.length_append,List.forall_mem_append,first.1,second.1]
  exact ⟨rfl,first.2,second.2⟩

end TileOp.Twin
