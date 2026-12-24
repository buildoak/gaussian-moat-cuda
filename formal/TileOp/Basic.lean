import Std

/-! Finite walks. A vertex need not carry a loop to admit a walk of length zero.
    Restricting a graph requires restricting both end predicates as well. -/
namespace TileOp

inductive Reach {α : Type} (e : α → α → Prop) (a : α) : α → Prop
  | refl : Reach e a a
  | step {b c : α} : Reach e a b → e b c → Reach e a c

def Crossing {α : Type} (e : α → α → Prop) (i o : α → Prop) : Prop :=
  ∃ x y, i x ∧ o y ∧ Reach e x y

variable {α β : Type} {e : α → α → Prop} {x y z : α}

theorem Reach.single (h : e x y) : Reach e x y := .step .refl h

theorem Reach.trans (h : Reach e x y) (g : Reach e y z) : Reach e x z := by
  induction g with
  | refl => exact h
  | step _ edge ih => exact ih.step edge

theorem Reach.symm (h : Reach e x y) (s : ∀ a b, e a b → e b a) : Reach e y x := by
  induction h with
  | refl => exact .refl
  | step _ edge ih => exact (Reach.single (s _ _ edge)).trans ih

theorem Reach.map {d : β → β → Prop} (h : Reach e x y) (f : α → β)
    (g : ∀ a b, e a b → Reach d (f a) (f b)) : Reach d (f x) (f y) := by
  induction h with
  | refl => exact .refl
  | step _ edge ih => exact ih.trans (g _ _ edge)

theorem Reach.mono {d : α → α → Prop} (h : Reach e x y)
    (sub : ∀ a b, e a b → d a b) : Reach d x y := by
  induction h with
  | refl => exact .refl
  | step _ edge ih => exact ih.step (sub _ _ edge)

end TileOp
