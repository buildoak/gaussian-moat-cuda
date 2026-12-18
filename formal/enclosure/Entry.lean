import Check

/-!
# Hand me the 386 intervals

I cannot ask the arithmetic on the margin to tell me which sites lie on
the outside of a file with millions of turns. Instead I write down exactly
the part of the outside that I need. If you take my word for the intervals,
the rest of this check does not need the line.
-/

namespace TileOp.Enclosure
open Radial FromRim FromRim.Wide

set_option Elab.async false

/-- A backwards interval is empty. -/
private def fitsIn (s : Spans) (a b : Nat) : Bool :=
  Nat.blt b a || s.any fun i => Nat.ble i.1 a && Nat.ble b i.2

private theorem fitsIn_sound {s : Spans} {a b : Nat} {y : Int}
    (ok : fitsIn s a b = true) (lo : (a : Int) ≤ y) (hi : y ≤ (b : Int)) : Mem s y := by
  simp only [fitsIn, Bool.or_eq_true, Nat.blt_eq, List.any_eq_true,
    Bool.and_eq_true,Nat.ble_eq] at ok
  rcases ok with h | ⟨i,m,l,u⟩
  · omega
  · exact ⟨i,m,by omega,by omega⟩

private def exceptOne (s : Spans) (a b skip : Nat) : Bool :=
  fitsIn s a (min (skip-1) b) && fitsIn s (max a (skip+1)) b

private theorem exceptOne_sound {s : Spans} {a b skip : Nat} {y : Int}
    (ok : exceptOne s a b skip = true) (lo : (a : Int) ≤ y)
    (hi : y ≤ (b : Int)) (diff : y ≠ (skip : Int)) : Mem s y := by
  rw [exceptOne, Bool.and_eq_true] at ok
  rcases ok with ⟨left,right⟩
  by_cases under : y < (skip : Int)
  · exact fitsIn_sound left lo (by omega)
  · exact fitsIn_sound right (by omega) hi

def covers (f : Nat → Column) (t : Nat × Nat × Nat) : Bool :=
  let s := (f t.1).outside
  if t.1 = 39436262 then exceptOne s t.2.1 t.2.2 53289077 else
  if t.1 = 39436265 then exceptOne s t.2.1 t.2.2 53289076 else
    fitsIn s t.2.1 t.2.2

variable {p q : Point} {f : Nat → Column}

structure Verified (f : Nat → Column) : Prop where
  good : ∀ x, Good f x
  includeAll : windows.all (covers f) = true

theorem enter (ok : Verified f) (m : Here p) (prime : GPrime p)
    (one : p ≠ start) (two : p ≠ Below.second) : Green f p := by
  obtain ⟨t,l,e,lo,hi⟩ := m
  have test := List.all_eq_true.mp ok.includeAll t l
  refine ⟨t.1,e,(ok.good t.1).back _ ?_ ?_⟩
  · simp only [covers] at test
    split at test
    next eq =>
      apply exceptOne_sound test lo hi
      intro y
      exact one (Prod.ext (e.trans (by rw [eq]; rfl)) y)
    next =>
      split at test
      next eq =>
        apply exceptOne_sound test lo hi
        intro y
        exact two (Prod.ext (e.trans (by rw [eq]; rfl)) y)
      next => exact fitsIn_sound test lo hi
  · rw [← e]
    exact prime

/-- The full plane is allowed from the very first jump. -/
theorem limited (ok : Verified f) (m : Here p) (prime : GPrime p)
    (one : p ≠ start) (two : p ≠ Below.second)
    (walk : Reach (Edge GPrime 36) p q) : Under q :=
  cap ok.good (enter ok m prime one two) walk

theorem reserved (ok : Verified f) (m : Here p) (run : Reaches 36 66869534 p) :
    p = start ∨ p = Below.second := by
  by_cases a : p = start
  · exact .inl a
  by_cases b : p = Below.second
  · exact .inr b
  obtain ⟨prime,q,last,walk⟩ := run
  have short := before_collar (limited ok m prime a b walk)
  exact False.elim (Int.not_le.mpr short ((Overgraph.outer36 (by decide)).mp last))

/-- This inclusion is the remaining link to the deposited line.
    We do not need equality or a count. -/
def Includes (I : Point → Prop) : Prop :=
  ∀ z, Oct GPrime z → ¬I z → normSq z ≤ 66294379^2 → Here z

theorem supply {I : Point → Prop} (ok : Verified f) (inc : Includes I) :
    Below.Extra I (Green f) where
  cover z p outer close a b := enter ok (inc z p outer close) p.1 a b
  closed _ _ inside e := stays ok.good inside e.2.1.1 e.2.2.2
  short _ hit := before_collar (bound ok.good hit)

end TileOp.Enclosure
