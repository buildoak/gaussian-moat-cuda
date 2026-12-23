import TileOp.Basic

/-!
# What must be remembered at a cut? (§E.5)

The visible set consists of named contacts and two terminals. The
terminals stand for the inner and outer marks. Only the yes / no
question of joining the terminals is posed. We allow *all* undirected
continuations on this set, including a wire from a terminal to any
chosen contact. Real annuli need not realise all these tests.

Two negative prefixes answer every such continuation alike if and only
if their induced partitions coincide. After a positive the rest of
the partition is immaterial. This is a statement about distinguishable
states. It puts no optimality claim on a particular byte format.
-/

namespace TileOp.Interface

variable {α β : Type}

def BothWays (p : α → α → Prop) : Prop := ∀ a b, p a b → p b a

def answer (p w : α → α → Prop) (i o : α) : Prop :=
  Reach (fun a b => p a b ∨ w a b) i o


/-! ## Turning two sets of marks into two vertices -/

inductive Site (α : Type) where
  | inside
  | outside
  | atPort (x : α)

open Site

def augmented (e : α → α → Prop) (a b : α → Prop) : Site α → Site α → Prop
  | inside, atPort x => a x
  | atPort x, inside => a x
  | outside, atPort x => b x
  | atPort x, outside => b x
  | atPort x, atPort y => e x y
  | _, _ => False

theorem both_augmented {e : α → α → Prop} (s : BothWays e) (a b : α → Prop) :
    BothWays (augmented e a b) := by
  intro x y h
  cases x <;> cases y <;> first | exact h | exact s _ _ h

private def started (e : α → α → Prop) (a : α → Prop) : Site α → Prop
  | inside => True
  | outside => False
  | atPort x => ∃ u, a u ∧ Reach e u x

/-- Even when two distinct components have an inner mark, merging
    them at the inner terminal cannot create a false positive. -/
theorem terminals (e : α → α → Prop) (a b : α → Prop) :
    Reach (augmented e a b) inside outside ↔ Crossing e a b := by
  constructor
  · intro walk
    have inv : ∀ z, Reach (augmented e a b) inside z → Crossing e a b ∨ started e a z := by
      intro z h
      induction h with
      | refl => exact .inr trivial
      | @step x y _ link ih =>
        rcases ih with done | prev
        · exact .inl done
        cases x with
        | outside => exact False.elim prev
        | inside =>
          cases y with
          | atPort t => exact .inr ⟨t, link, .refl⟩
          | _ => exact False.elim link
        | atPort t =>
          obtain ⟨u, start, path⟩ := prev
          cases y with
          | inside => exact .inr trivial
          | outside => exact .inl ⟨u,t,start,link,path⟩
          | atPort _ => exact .inr ⟨u,start,path.step link⟩
    exact (inv _ walk).resolve_right (fun h => h)
  · rintro ⟨x,y,first,last,path⟩
    have beginAt : Reach (augmented e a b) inside (atPort x) := Reach.single first
    have middle : Reach (augmented e a b) (atPort x) (atPort y) :=
      path.map atPort (fun _ _ edge => Reach.single edge)
    exact (beginAt.trans middle).step last

/-! ## Passing from the original graph to the partition

Each visible name has a vertex in the original graph. Repeated names
may denote the same vertex. The continuation attaches only here.
-/

def attach (f : α → β) (w : α → α → Prop) (a b : β) : Prop :=
  ∃ x y, f x = a ∧ f y = b ∧ w x y

def partition (e : β → β → Prop) (f : α → β) (x y : α) : Prop :=
  Reach e (f x) (f y)

theorem equivalence (e : β → β → Prop) (f : α → β) (s : BothWays e) :
    Equivalence (partition e f) :=
  ⟨fun _ => Reach.refl, fun h => Reach.symm h s, fun h k => Reach.trans h k⟩

theorem project (e : β → β → Prop) (f : α → β) (w : α → α → Prop) (i o : α) :
    answer e (attach f w) (f i) (f o) ↔ answer (partition e f) w i o := by
  constructor
  · intro path
    have split : ∀ b, Reach (fun a b => e a b ∨ attach f w a b) (f i) b →
        ∃ z, answer (partition e f) w i z ∧ Reach e (f z) b := by
      intro b h
      induction h with
      | refl => exact ⟨i, Reach.refl, Reach.refl⟩
      | step _ edge ih =>
        obtain ⟨z, before, tail⟩ := ih
        rcases edge with old | ⟨x, y, hx, hy, add⟩
        · exact ⟨z, before, tail.step old⟩
        · subst_vars
          exact ⟨y, (Reach.step before (.inl tail)).step (.inr add), .refl⟩
    obtain ⟨z, before, tail⟩ := split _ path
    exact Reach.step before (.inl tail)
  · intro path
    apply Reach.map path f
    intro x y edge
    rcases edge with old | add
    · exact Reach.mono old (fun _ _ h => .inl h)
    · exact Reach.single (.inr ⟨x,y,rfl,rfl,add⟩)

/-! ## Two added wires

Join i to x and y to o. Before there can be an i to o walk,
some old class must meet both {i,x} and {y,o}.
-/

def wire (x y a b : α) : Prop :=
  (a = x ∧ b = y) ∨ (a = y ∧ b = x)

def test (i o x y a b : α) : Prop :=
  wire i x a b ∨ wire y o a b

theorem undirected (i o x y : α) : BothWays (test i o x y) := by
  intro a b h
  rcases h with (h|h)|(h|h)
  · exact .inl (.inr h.symm)
  · exact .inl (.inl h.symm)
  · exact .inr (.inr h.symm)
  · exact .inr (.inl h.symm)

variable {p q : α → α → Prop} {i o x y : α}

theorem read_test (hp : Equivalence p) (i o x y : α) :
    answer p (test i o x y) i o ↔ p i o ∨ p i y ∨ p x o ∨ p x y := by
  constructor
  · intro walk
    by_cases cut : p i y ∨ p x y
    · exact cut.elim (fun h => .inr (.inl h)) (fun h => .inr (.inr (.inr h)))
    by_cases direct : p i o ∨ p x o
    · exact direct.elim Or.inl (fun h => .inr (.inr (.inl h)))
    have left : ∀ b, Reach (fun a b => p a b ∨ test i o x y a b) i b → p i b ∨ p x b := by
      intro b path
      induction path with
      | refl => exact .inl (hp.refl _)
      | step _ edge ih =>
        rcases edge with old | ((h|h)|(h|h))
        · exact ih.imp (fun h => hp.trans h old) (fun h => hp.trans h old)
        · exact .inr (h.2.symm ▸ hp.refl x)
        · exact .inl (h.2.symm ▸ hp.refl i)
        · exact False.elim (cut (h.1 ▸ ih))
        · exact False.elim (direct (h.1 ▸ ih))
    exact False.elim (direct (left _ walk))
  · have a : answer p (test i o x y) i x :=
      Reach.single (.inr (.inl (.inl ⟨rfl,rfl⟩)))
    have b : answer p (test i o x y) y o :=
      Reach.single (.inr (.inr (.inl ⟨rfl,rfl⟩)))
    rintro (h|h|h|h)
    · exact Reach.single (.inl h)
    · exact Reach.trans (Reach.single (.inl h)) b
    · exact Reach.step a (.inl h)
    · exact Reach.trans (Reach.step a (.inl h)) b

private theorem recover (hp : Equivalence p) (hq : Equivalence q)
    (no : ¬p i o) (no' : ¬q i o)
    (eq : ∀ x y, answer p (test i o x y) i o ↔ answer q (test i o x y) i o)
    (old : p x y) : q x y := by
  have inner (z : α) : p i z ↔ q i z := by
    simpa only [read_test hp, read_test hq, no, no', false_or, or_self] using eq i z
  have outer (z : α) : p z o ↔ q z o := by
    simpa only [read_test hp, read_test hq, no, no', false_or, or_self] using eq z o
  have h := (read_test hq i o x y).mp ((eq x y).mp
    ((read_test hp i o x y).mpr (.inr (.inr (.inr old)))))
  rcases h with h|h|h|h
  · exact False.elim (no' h)
  · have ix := hp.trans ((inner y).mpr h) (hp.symm old)
    exact hq.trans (hq.symm ((inner x).mp ix)) h
  · have yo := hp.trans (hp.symm old) ((outer x).mpr h)
    exact hq.trans h (hq.symm ((outer y).mp yo))
  · exact h

/-- All undirected continuations are distinguished by the two-wire tests.
    With both wires loops, the test reads the existing answer. -/
theorem same_answers (hp : Equivalence p) (hq : Equivalence q) (i o : α) :
    (∀ w, BothWays w → (answer p w i o ↔ answer q w i o)) ↔
    (p i o ∧ q i o) ∨ (∀ x y, p x y ↔ q x y) := by
  constructor
  · intro h
    have eq := fun x y => h _ (undirected i o x y)
    have now : p i o ↔ q i o := by
      simpa only [read_test hp, read_test hq, or_self] using eq i o
    by_cases no : p i o
    · exact .inl ⟨no,now.mp no⟩
    have no' : ¬q i o := fun a => no (now.mpr a)
    exact .inr fun _ _ => ⟨recover hp hq no no' eq,
      recover hq hp no' no (fun u v => (eq u v).symm)⟩
  · rintro (both|eq) w _
    · exact ⟨fun _ => Reach.single (.inl both.2),fun _ => Reach.single (.inl both.1)⟩
    · exact ⟨fun h => Reach.mono h (fun a b v => v.imp (eq a b).mp id),
        fun h => Reach.mono h (fun a b v => v.imp (eq a b).mpr id)⟩


/-- The two graphs may have different interior vertex types. The names
    of the exposed contacts and of the two terminals agree. -/
theorem observations {γ : Type} (f : α → β) (g : α → γ) (i o : α)
    {e : β → β → Prop} {d : γ → γ → Prop} (se : BothWays e) (sd : BothWays d) :
    (∀ w, BothWays w →
       (answer e (attach f w) (f i) (f o) ↔ answer d (attach g w) (g i) (g o))) ↔
    (Reach e (f i) (f o) ∧ Reach d (g i) (g o)) ∨
       (∀ x y, Reach e (f x) (f y) ↔ Reach d (g x) (g y)) := by
  simp only [project]
  exact same_answers (equivalence e f se) (equivalence d g sd) i o

end TileOp.Interface

/-! ## When does one match between tiles suffice? (§3.4.1)

The bipartite graph joins a group of the left tile to a group of the
right tile when some entry of the facing lists names both.
-/

namespace TileOp.Handover

variable {α β : Type}

def edge (r : α → β → Prop) : Sum α β → Sum α β → Prop
  | .inl x, .inr y => r x y
  | .inr y, .inl x => r x y
  | _, _ => False

def corners (r : α → β → Prop) : Prop :=
  ∀ x y u v, r x y → r u y → r u v → r x v

private def seen (r : α → β → Prop) (x : α) : Sum α β → Prop
  | .inl u => x = u ∨ ∃ y, r x y ∧ r u y
  | .inr v => r x v

/-- Every walk from left to right admits a single handover if and only
    if three occupied corners of every rectangle imply the fourth. -/
theorem once (r : α → β → Prop) :
    (∀ x v, Reach (edge r) (.inl x) (.inr v) → r x v) ↔ corners r := by
  constructor
  · intro compress x y u v a b c
    have start : Reach (edge r) (.inl x) (.inr y) := Reach.single a
    have turn : Reach (edge r) (.inl x) (.inl u) := start.step b
    exact compress x v (turn.step c)
  · intro close x v walk
    have inv : ∀ z, Reach (edge r) (.inl x) z → seen r x z := by
      intro z h
      induction h with
      | refl => exact .inl rfl
      | @step a b _ link ih =>
        cases a with
        | inl u =>
          cases b with
          | inl _ => exact False.elim link
          | inr w =>
            rcases ih with eq | ⟨y,f,g⟩
            · subst u
              exact link
            · exact close x y u w f g link
        | inr y =>
          cases b with
          | inl _ => exact .inr ⟨y,ih,link⟩
          | inr _ => exact False.elim link
    exact inv _ walk

end TileOp.Handover
