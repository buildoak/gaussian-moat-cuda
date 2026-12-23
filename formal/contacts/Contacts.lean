import TileOp.Basic

/-! # Local connectivity in other graphs (§7.6)

Jobs may share vertices and edges. The same vertex has the same name in
every report. Only finite walks are involved, so the proof needs no bound
on the number or size of the pieces.
-/

namespace TileOp.Contacts

variable {V J C : Type}

/-- A job reports its relation on contacts, the two marks on each group,
    and whether a component without contacts meets both sets. -/
structure Report (C : Type) where
  link : C → C → Prop
  left : C → Prop
  right : C → Prop
  success : Prop

def links (f : J → Report C) (a b : C) : Prop := ∃ j, (f j).link a b

def viaContacts (f : J → Report C) : Prop :=
  Crossing (links f) (fun a => ∃ j, (f j).left a) (fun b => ∃ j, (f j).right b)

def answer (f : J → Report C) : Prop := (∃ j, (f j).success) ∨ viaContacts f

/-- The union of the undirected pieces is exactly the given graph.
    Vertex coverage includes isolated vertices. -/
structure Cover (e : V → V → Prop) (J : Type) where
  has : J → V → Prop
  edge : J → V → V → Prop
  ends : ∀ j x y, edge j x y → has j x ∧ has j y
  symm : ∀ j x y, edge j x y → edge j y x
  vertices : ∀ x, ∃ j, has j x
  edges : ∀ x y, e x y ↔ ∃ j, edge j x y

namespace Cover

variable {e : V → V → Prop} (D : Cover e J) (A B : V → Prop)
  {i : J} {x y : V}

abbrev Contact := {v : V // ∃ j k, j ≠ k ∧ D.has j v ∧ D.has k v}

/-- Require membership even for a walk of length zero. -/
def Same (j : J) (u v : V) : Prop :=
  D.has j u ∧ D.has j v ∧ Reach (D.edge j) u v

def report (j : J) : Report D.Contact where
  link a b := D.Same j a.val b.val
  left a := ∃ u, A u ∧ D.Same j u a.val
  right b := ∃ v, B v ∧ D.Same j v b.val
  success := ∃ u v, A u ∧ B v ∧ D.Same j u v ∧ ¬ ∃ c : D.Contact, D.Same j u c.val

private theorem reverse (h : D.Same i x y) : D.Same i y x :=
  ⟨h.2.1, h.1, h.2.2.symm (D.symm i)⟩

private theorem expand (h : D.Same i x y) : Reach e x y :=
  h.2.2.mono fun u v edge => (D.edges u v).mpr ⟨i, edge⟩

/-- Keep the final stretch in one piece. A change of piece at u supplies
    the contact at which to finish the previous stretch. -/
private theorem split (start : A x) (path : Reach e x y) :
    ∃ j, D.Same j x y ∨ ∃ a b : D.Contact, (∃ k, (D.report A B k).left a) ∧
      Reach (links (D.report A B)) a b ∧ D.Same j b.val y := by
  induction path with
  | refl =>
    obtain ⟨j, h⟩ := D.vertices x
    exact ⟨j, .inl ⟨h, h, .refl⟩⟩
  | @step u v _ edge ih =>
    obtain ⟨j, step⟩ := (D.edges u v).mp edge
    obtain ⟨hu, hv⟩ := D.ends j u v step
    obtain ⟨k, prior⟩ := ih
    by_cases eq : k = j
    · subst k
      have extend {z} (h : D.Same j z u) : D.Same j z v := ⟨h.1, hv, h.2.2.step step⟩
      rcases prior with p | ⟨a, b, mark, walk, p⟩
      · exact ⟨j, .inl (extend p)⟩
      · exact ⟨j, .inr ⟨a, b, mark, walk, extend p⟩⟩
    have here : D.has k u := by
      rcases prior with p | ⟨_, _, _, _, p⟩ <;> exact p.2.1
    let c : D.Contact := ⟨u, k, j, eq, here, hu⟩
    have last : D.Same j c.val v := ⟨hu, hv, .single step⟩
    rcases prior with p | ⟨a, b, mark, walk, p⟩
    · exact ⟨j, .inr ⟨c, c, ⟨k, x, start, p⟩, .refl, last⟩⟩
    · exact ⟨j, .inr ⟨a, c, mark, walk.step ⟨k, p⟩, last⟩⟩

theorem correct : Crossing e A B ↔ answer (D.report A B) := by
  constructor
  · rintro ⟨u, v, start, finish, path⟩
    obtain ⟨j, single | ⟨a, b, mark, walk, tail⟩⟩ := D.split A B start path
    · by_cases touch : ∃ c : D.Contact, D.Same j u c.val
      · obtain ⟨c, p⟩ := touch
        have q : D.Same j v c.val := ⟨single.2.1, p.2.1, (D.reverse single).2.2.trans p.2.2⟩
        exact .inr ⟨c, c, ⟨j, u, start, p⟩, ⟨j, v, finish, q⟩, .refl⟩
      · exact .inl ⟨j, u, v, start, finish, single, touch⟩
    · exact .inr ⟨a, b, mark, ⟨j, v, finish, D.reverse tail⟩, walk⟩
  · rintro (⟨_, u, v, start, finish, p, _⟩ |
      ⟨a, b, ⟨_, u, start, p⟩, ⟨_, v, finish, q⟩, walk⟩)
    · exact ⟨u, v, start, finish, D.expand p⟩
    · have middle : Reach e a.val b.val := by
        apply walk.map Subtype.val
        rintro _ _ ⟨_, h⟩
        exact D.expand h
      exact ⟨u, v, start, finish, ((D.expand p).trans middle).trans (D.expand (D.reverse q))⟩

end Cover

/- One job contains two vertices. Inserting their edge changes just the
   success bit, since in both cases the contact set is empty. -/
private def pair (on : Bool) : Cover (fun x y : Bool => on = true ∧ x ≠ y) Unit where
  has _ _ := True
  edge _ x y := on = true ∧ x ≠ y
  ends _ _ _ _ := ⟨trivial, trivial⟩
  symm _ _ _ h := ⟨h.1, Ne.symm h.2⟩
  vertices _ := ⟨(), trivial⟩
  edges _ _ := ⟨fun h => ⟨(), h⟩, fun ⟨_, h⟩ => h⟩

theorem one_piece (on : Bool) :
    let f := (pair on).report (· = false) (· = true)
    ¬ viaContacts f ∧ (answer f ↔ on = true) := by
  constructor
  · rintro ⟨⟨_, i, j, ne, _⟩, _⟩
    exact ne (Subsingleton.elim i j)
  · rw [← (pair on).correct]
    constructor
    · rintro ⟨_, _, rfl, rfl, path⟩
      cases path with
      | step _ edge => exact edge.1
    · exact fun h => ⟨false, true, rfl, rfl, .single ⟨h, by decide⟩⟩

end TileOp.Contacts
