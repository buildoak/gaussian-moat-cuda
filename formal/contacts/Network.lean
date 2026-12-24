import TileOp.Basic

/-!
# A finite network at unit potential difference (§7.6)

Finite rational data admit common positive denominators C for edge
conductances and D for vertex potentials.
An edge of weight w has conductance w/C and a vertex labelled u has
potential u/D. Each undirected edge occurs once, in either orientation.
The product of the two differences is independent of that choice.
-/

namespace TileOp.Network

structure Edge (n : Nat) where
  a : Fin n
  b : Fin n
  w : Int
  pos : 0 < w

structure Graph (n : Nat) where
  edges : List (Edge n)
  high : Fin n → Prop
  low : Fin n → Prop
  C : Int
  D : Int
  cpos : 0 < C
  dpos : 0 < D

variable {n : Nat} {g : Graph n} {u v : Fin n → Int}

def Graph.adj (g : Graph n) (x y : Fin n) : Prop :=
  ∃ e ∈ g.edges, (e.a = x ∧ e.b = y) ∨ (e.a = y ∧ e.b = x)

def form (u h : Fin n → Int) : List (Edge n) → Int
  | [] => 0
  | e :: es => e.w * ((u e.a - u e.b) * (h e.a - h e.b)) + form u h es

/-- Unit boundary data and Kirchhoff's law in weak form. Testing with the
    indicator of one interior vertex gives conservation there. -/
structure Solution (g : Graph n) (u : Fin n → Int) : Prop where
  high : ∀ x, g.high x → u x = g.D
  low : ∀ x, g.low x → u x = 0
  law : ∀ h, (∀ x, g.high x ∨ g.low x → h x = 0) → form u h g.edges = 0

noncomputable def mark (s : Fin n → Prop) : Fin n → Int := by
  classical
  exact fun x => if s x then 1 else 0

/-- Total outward current at the high terminal, as numerator and positive
    denominator. At unit potential difference this is the effective conductance. -/
noncomputable def current (g : Graph n) (u : Fin n → Int) : Int × Int :=
  (form u (mark g.high) g.edges, g.C * g.D)

theorem denominator (g : Graph n) (u : Fin n → Int) :
    0 < (current g u).2 := Int.mul_pos g.cpos g.dpos

private theorem subtract (es : List (Edge n)) (u v h : Fin n → Int) (d : Int) :
    form u (fun x => v x - d * h x) es = form u v es - d * form u h es := by
  induction es with
  | nil => simp [form]
  | cons e es ih => simp only [form, ih]; grind

/-- Any extension of the boundary values gives D times the current numerator. -/
private theorem test (s : Solution g u) (hi : ∀ x, g.high x → v x = g.D)
    (lo : ∀ x, g.low x → v x = 0) :
    form u v g.edges = g.D * (current g u).1 := by
  have h := s.law (fun x => v x - g.D * mark g.high x) (by
    rintro x (a | b)
    · simp [mark, a, hi x a]
    · have off : ¬ g.high x := fun a =>
        Int.ne_of_gt g.dpos ((hi x a).symm.trans (lo x b))
      simp [mark, off, lo x b])
  rw [subtract] at h
  exact Int.sub_eq_zero.mp h

/-- Different solutions at the same scales give the same terminal current. -/
theorem unique_current (s : Solution g u) (t : Solution g v) : current g u = current g v := by
  have symm (es : List (Edge n)) : form u v es = form v u es := by
    induction es with
    | nil => rfl
    | cons e es ih => simp only [form, ih]; grind
  refine Prod.ext (Int.eq_of_mul_eq_mul_left (Int.ne_of_gt g.dpos) ?_) rfl
  rw [← test s t.high t.low, ← test t s.high s.low, symm]

private theorem energy (es : List (Edge n)) (u : Fin n → Int) :
    0 ≤ form u u es ∧ (form u u es = 0 → ∀ e ∈ es, u e.a = u e.b) := by
  induction es with
  | nil => simp [form]
  | cons e es ih =>
    let d := u e.a - u e.b
    have sq : 0 ≤ d * d := by
      rw [← Int.natAbs_mul_self]
      exact Int.natCast_nonneg _
    have nn := Int.mul_nonneg (Int.le_of_lt e.pos) sq
    change 0 ≤ e.w * (d*d) + form u u es ∧
      (e.w * (d*d) + form u u es = 0 → _)
    refine ⟨Int.add_nonneg nn ih.1, fun h f mem => ?_⟩
    rcases List.mem_cons.mp mem with rfl | later
    · have zero : f.w * (d*d) = 0 := by omega
      have hd := (Int.mul_eq_zero.mp zero).resolve_left (Int.ne_of_gt f.pos)
      exact Int.sub_eq_zero.mp ((Int.mul_eq_zero.mp hd).elim id id)
    · exact ih.2 (by omega) f later

private theorem flat (es : List (Edge n)) (u h : Fin n → Int)
    (eq : ∀ e ∈ es, h e.a = h e.b) : form u h es = 0 := by
  induction es with
  | nil => rfl
  | cons e es ih =>
    rw [form, eq e (by simp), ih (fun f m => eq f (List.mem_cons_of_mem e m))]
    simp

/-- The numerator decides the sign since the denominator is positive. -/
theorem positive_iff (s : Solution g u) :
    0 < (current g u).1 ↔ Crossing g.adj g.high g.low := by
  constructor
  · intro pos
    apply Classical.byContradiction
    intro no
    -- Without a connecting path, the reachable side has no boundary edges.
    let side := fun y => ∃ x, g.high x ∧ Reach g.adj x y
    let cut := fun x => g.D * mark side x
    have hi (x) (a : g.high x) : cut x = g.D := by
      have hx : side x := ⟨x, a, .refl⟩
      simp [cut, mark, hx]
    have lo (y) (b : g.low y) : cut y = 0 := by
      have hy : ¬ side y := fun ⟨x, a, path⟩ => no ⟨x, y, a, b, path⟩
      simp [cut, mark, hy]
    have eq (e) (m : e ∈ g.edges) : cut e.a = cut e.b := by
      have same : side e.a ↔ side e.b :=
        ⟨fun ⟨x, a, p⟩ => ⟨x, a, p.step ⟨e, m, .inl ⟨rfl, rfl⟩⟩⟩,
         fun ⟨x, a, p⟩ => ⟨x, a, p.step ⟨e, m, .inr ⟨rfl, rfl⟩⟩⟩⟩
      by_cases h : side e.a
      · simp [cut, mark, h, same.mp h]
      · simp [cut, mark, h, mt same.mpr h]
    exact Int.ne_of_gt (Int.mul_pos g.dpos pos) ((test s hi lo).symm.trans (flat _ _ _ eq))
  · rintro ⟨x, y, a, b, path⟩
    -- Zero energy would make the potential constant along the joining path.
    obtain ⟨nn, zero⟩ := energy g.edges u
    apply Int.pos_of_mul_pos_right _ g.dpos
    rw [← test s s.high s.low]
    rcases Int.lt_or_eq_of_le nn with good | eq
    · exact good
    exfalso
    have same : u x = u y := by
      clear b
      induction path with
      | refl => rfl
      | step _ edge ih =>
        obtain ⟨e, m, (⟨rfl, rfl⟩ | ⟨rfl, rfl⟩)⟩ := edge
        · exact ih.trans (zero eq.symm e m)
        · exact ih.trans (zero eq.symm e m).symm
    exact Int.ne_of_gt g.dpos ((s.high x a).symm.trans (same.trans (s.low y b)))

def twice (e : Edge n) : Edge n := {e with w := 2 * e.w, pos := Int.mul_pos (by decide) e.pos}

private theorem scale (es : List (Edge n)) (u h : Fin n → Int) :
    form u h (es.map twice) = 2 * form u h es := by
  induction es with
  | nil => simp [form]
  | cons e es ih => simp only [List.map_cons, form, ih, twice]; grind

theorem doubling (s : Solution g u) :
    let g' := {g with edges := g.edges.map twice}
    Solution g' u ∧ current g' u = (2 * (current g u).1, (current g u).2) := by
  refine ⟨⟨s.high, s.low, fun h vanishes => ?_⟩, Prod.ext (scale _ _ _) rfl⟩
  exact (scale _ _ _).trans (by rw [s.law h vanishes, Int.mul_zero])

end TileOp.Network
