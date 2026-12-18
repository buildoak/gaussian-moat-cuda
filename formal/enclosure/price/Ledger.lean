import Atlas
import Gradient

/-!
# How much does one jump buy?

Write a number on each prime in the green part of the drawing.
I may write numbers on some of the composites as well. The only
squares I must rule out by division are those I leave blank.

This file takes care of the blanks and the finish line. The test on
two columns at a time is in Gradient.
-/
namespace TileOp.Enclosure.Price
open Radial

set_option Elab.async false

abbrev Page := List (Nat × Nat)
abbrev Book := Rates

/-- A pair on this page is a height and the number written there. -/
def read : Nat → Nat → Page
  | 0, _ => []
  | n+1, w =>
    (w % 67108864, (w / 67108864) % 2048) :: read n (w / 137438953472)

def Ink (f : Book) (p : Point) (a : Nat) :=
  ∃ x y : Nat, p = ((x : Int),(y : Int)) ∧ (y,a) ∈ f x

private def marks (s : Page) : Spans := s.map fun e => (e.1,e.1)

def early : Point := (39411812,53311083)
def third : Point := (39411817,53311080)

def EndPrice (p : Point) (a : Nat) : Prop :=
  (p = peak ∨ p = third) ∧ a = 0 ∨ p = early ∧ a = 1

structure Filled (f : Book) (x : Nat) : Prop where
  covered : ∀ y : Int, Mem (atlas x).inside y → GPrime (x,y) →
    ∃ t a : Nat, y = (t : Int) ∧ (t,a) ∈ f x
  finish : ∀ y a : Nat, (y,a) ∈ f x → (66297530 : Int)^2 ≤ normSq (x,y) →
    EndPrice (x,y) a
  pair : agrees f x = true

def check (f : Book) (x n w : Nat) : Bool :=
  defend x ⟨marks (f x),(atlas x).inside⟩ (unpack 67108864 n w) &&
    ((f x).all fun e => Nat.blt (x*x + e.1*e.1) (66297530^2) ||
      decide ((((x : Int), (e.1 : Int)) = peak ∨ ((x : Int), (e.1 : Int)) = third) ∧ e.2 = 0 ∨
              ((x : Int), (e.1 : Int)) = early ∧ e.2 = 1)) &&
    agrees f x

theorem fill {f : Book} {x : Nat} (n w : Nat) (h : check f x n w = true) : Filled f x := by
  rw [check, Bool.and_eq_true, Bool.and_eq_true] at h
  obtain ⟨h,pair⟩ := h
  constructor
  · intro y hy hp
    obtain ⟨i,mi,lo,hi⟩ := defend_sound h.1 y hy hp
    obtain ⟨⟨t,a⟩,mem,rfl⟩ := List.mem_map.mp mi
    dsimp only at lo hi
    exact ⟨t,a,by omega,mem⟩
  · intro y a m far
    have t := List.all_eq_true.mp h.2 (y,a) m
    simp only [Bool.or_eq_true, Nat.blt_eq, decide_eq_true_eq] at t
    rcases t with lt|eq
    · have lt' := Int.ofNat_lt.mpr lt
      simp only [Int.natCast_add, Int.natCast_mul, Int.natCast_pow] at lt'
      apply False.elim
      refine Int.not_lt.mpr far ?_
      simpa only [normSq,Int.pow_succ,Int.pow_zero,Int.one_mul] using lt'
    · exact eq
  · exact pair

theorem empty {f : Book} {x : Nat} (a : atlas x = blank) (b : f x = []) : Filled f x := by
  constructor
  · intro y mem
    simp [a,blank,Mem] at mem
  · intro y c m
    simp [b] at m
  · simp [agrees,b]

def Block (f : Book) (lo hi : Nat) :=
  ∀ x, lo ≤ x → x < hi → Filled f x

theorem unit {f : Book} {x : Nat} (ok : Filled f x) : Block f x (x+1) := by
  intro y lo hi
  exact (show x = y by omega) ▸ ok

theorem merge {f : Book} {a b c : Nat} (l : Block f a b) (r : Block f b c) : Block f a c := by
  intro x lo hi
  by_cases test : x < b
  · exact l x lo test
  · exact r x (by omega) hi

variable {f : Book} {p : Point}

theorem on_page (ok : ∀ x, Filled f x) (green : Green atlas p) (gp : GPrime p) :
    ∃ a, Ink f p a := by
  obtain ⟨x,ex,m⟩ := green
  obtain ⟨t,a,et,v⟩ := (ok x).covered p.2 m (by rw [← ex]; exact gp)
  exact ⟨a,x,t,Prod.ext ex et,v⟩

theorem at_end (ok : ∀ x, Filled f x) {a : Nat} (label : Ink f p a)
    (far : (66297530 : Int)^2 ≤ normSq p) : EndPrice p a := by
  obtain ⟨x,y,rfl,m⟩ := label
  exact (ok x).finish y a m far

end TileOp.Enclosure.Price
