import TileOp.Basic

/-!
# When can I always pass the pencil just once?

The two types stand for the groups in two different halos. A matched
port puts a mark in one cell of the table. A row can have several
marks. Several ports can even make the very same mark.

The question in §3.4.1 is about all pairs consisting of one group
on each side. We do not require that either group meet another side
of its tile or a radial collar.
-/

namespace TileOp.PencilPass

variable {A B I : Type} (mark : A → B → Prop)

def Match : A ⊕ B → A ⊕ B → Prop
  | .inl a, .inr b => mark a b
  | .inr b, .inl a => mark a b
  | _, _ => False

def Once := ∀ a b, Reach (Match mark) (.inl a) (.inr b) → mark a b

def Rectangles :=
  ∀ a b c d, mark a b → mark c b → mark c d → mark a d

/-- On reaching another row all its marks are also in my starting row.
On reaching a column there is a mark there in my starting row. -/
private def Keep (a : A) : A ⊕ B → Prop
  | .inl c => ∀ d, mark c d → mark a d
  | .inr b => mark a b

theorem criterion : Once mark ↔ Rectangles mark := by
  constructor
  · intro h a b c d ab cb cd
    have first : Reach (Match mark) (.inl a) (.inr b) := Reach.single ab
    have back : Reach (Match mark) (.inl a) (.inl c) := first.step cb
    exact h a d (back.step cd)
  · intro fill a b path
    suffices ∀ v, Reach (Match mark) (.inl a) v → Keep mark a v from
      this (.inr b) path
    intro v route
    induction route with
    | refl => exact fun _ h => h
    | @step x y _ e ih =>
      cases x <;> cases y
      · exact False.elim e
      · exact ih _ e
      · exact fun d cd => fill a _ _ d ih e cd
      · exact False.elim e

/-- Read the two lists at the same position. -/
def entry (left : I → A) (right : I → B) (a : A) (b : B) :=
  ∃ i, left i = a ∧ right i = b

/-- Try any three positions. The fourth may be one of the three. -/
theorem three (left : I → A) (right : I → B) :
    Once (entry left right) ↔
      ∀ i j k, right i = right j → left j = left k →
        ∃ l, left l = left i ∧ right l = right k := by
  rw [criterion]
  constructor
  · intro fill i j k ij jk
    exact fill _ (right j) (left j) _ ⟨i,rfl,ij⟩ ⟨j,rfl,rfl⟩ ⟨k,jk.symm,rfl⟩
  · rintro h _ _ _ _ ⟨i,rfl,rfl⟩ ⟨j,rfl,ij⟩ ⟨k,jk,rfl⟩
    exact h i j k ij.symm jk.symm

end TileOp.PencilPass
