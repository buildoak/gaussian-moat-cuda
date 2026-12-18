import ThinBand

/-!
# Will 449 do?

We allow a walk to turn round and visit the same prime again.
The first move from green to a point outside green has to be P to Z.
The impala can then come back to P or go on to Q. It can come back
as often as it likes. Once it gets across, the three consecutive
landings P, Z, Q must appear somewhere in its itinerary.
-/

namespace TileOp.Thin
open Radial Walk

variable {p q r : Point} {G : Point → Prop} {n : Nat} {xs : List Point}

private theorem start (h : Inner (Oct G) 40 60000000 60032768 p) : Under p := by
  have low := (limits bottom p.1.toNat).1
  unfold Under
  apply Classical.byContradiction
  intro bad
  have tall := sq_mono (x:=60010408) (y:=p.2) (by decide) (by omega)
  have far : 60010408^2 ≤ normSq p := by
    unfold normSq
    have := sq_nonneg p.1
    omega
  have close := h.2.mono (by decide) (by decide) far (Int.le_refl _) (Int.le_refl _)
  exact absurd close (by decide)

private theorem finish (h : Outer (Oct G) 40 60000000 60032768 p)
    (east : p.1 ≤ 450) : ¬ Under p ∧ p ≠ Z := by
  have north : 60010470 < p.2 := by
    have x0 := h.1.1.2.1
    have y0 := h.1.1.2.2
    apply Classical.byContradiction
    intro bad
    have low : normSq p ≤ 450^2 + 60010470^2 :=
      Int.add_le_add (sq_mono x0 east) (sq_mono (by omega) (by omega))
    have close := h.2.mono (normSq_nonneg p) (by decide) (Int.le_refl _) low (Int.le_refl _)
    exact absurd close (by decide)
  have := (limits bottom p.1.toNat).2
  refine ⟨?_,?_⟩
  · unfold Under
    omega
  · rintro rfl
    exact absurd north (by decide)

theorem positions : Under P ∧ ¬ Under Z ∧ ¬ Within Q ∧ ¬ Under Q := by
  unfold Under Within
  decide +kernel

theorem distances : distSq P Z = 26 ∧ distSq Z Q = 10 ∧ distSq P Q = 64 := by decide

/-- The only jump that can take us across the green line. -/
theorem out (x0 : 0 ≤ p.1) (x1 : p.1 ≤ 450) (u0 : 0 ≤ q.1) (u1 : q.1 ≤ 450)
    (e : Edge GPrime 40 p q) (from_green : Under p) (to_white : ¬ Under q) :
    p = P ∧ q = Z := by
  have inside := land x0 x1 u0 u1 from_green e.2.2.2
  have eq := gap u0 u1 e.2.1 inside to_white
  subst q
  refine ⟨?_,rfl⟩
  rcases (two x1).mp (edge_symm _ _ _ _ e) with h | h
  · exact h
  · exact False.elim (positions.2.2.2 (h ▸ from_green))

/-- A walk confined one unit farther west can never leave green. -/
theorem no449 :
    ¬ Crosses (Oct (fun p => GPrime p ∧ p.1 ≤ 449)) 40 60000000 60032768 := by
  rintro ⟨a,b,low,high,path⟩
  apply (finish high (Int.le_trans high.1.1.1.2 (by decide))).1
  clear high
  induction path with
  | refl => exact start low
  | @step p q _ e ih =>
    by_cases ok : Under q
    · exact ok
    have x := e.1.1
    have y := e.2.1.1
    have h := out x.2.1 (Int.le_trans x.1.2 (by decide)) y.2.1
      (Int.le_trans y.1.2 (by decide)) ⟨x.1.1,y.1.1,e.2.2⟩ ih ok
    exact absurd (h.2 ▸ y.1.2 : Z.1 ≤ 449) (by decide)

def Through (points : List Point) : Prop :=
  ∃ before after, points = before ++ P :: Z :: Q :: after

private theorem prepend (a : Point) (has : Through xs) : Through (a::xs) := by
  obtain ⟨before,after,rfl⟩ := has
  exact ⟨a::before,after,rfl⟩

/-- To use induction on the remaining walk we also allow the impala
    to start on Z, with the possibility of going straight to Q. -/
private theorem passage (path : Checked 40 60000000 60032768 p n xs r)
    (small : ∀ t ∈ p::xs, t.1 ≤ 450) (far : ¬ Under r ∧ r ≠ Z)
    (from_here : Under p ∨ p = Z) :
    Through (p::xs) ∨ (p = Z ∧ ∃ tail, xs = Q::tail) := by
  induction path with
  | stop _ => exact False.elim (from_here.elim far.1 far.2)
  | @jump p q r n xs e _ ih =>
    have east : p.1 ≤ 450 := small p List.mem_cons_self
    have rest : ∀ t ∈ q::xs, t.1 ≤ 450 := fun t m =>
      small t (List.mem_cons_of_mem _ m)
    have bound := rest q List.mem_cons_self
    have jump : Edge GPrime 40 p q := ⟨e.1.1.1,e.2.1.1.1,e.2.2⟩
    rcases from_here with low|rfl
    · left
      by_cases stay : Under q
      · rcases ih rest far (.inl stay) with hit | ⟨same,_⟩
        · exact prepend p hit
        · exact False.elim (positions.2.1 (same ▸ stay))
      · obtain ⟨rfl,rfl⟩ := out e.1.1.2.1 east e.2.1.1.2.1 bound jump low stay
        rcases ih rest far (.inr rfl) with hit | ⟨_,tail,rfl⟩
        · exact prepend P hit
        · exact ⟨[],tail,rfl⟩
    · rcases (two bound).mp jump with rfl|rfl
      · rcases ih rest far (.inl positions.1) with hit | ⟨bad,_⟩
        · exact .inl (prepend Z hit)
        · exact absurd bad (by decide)
      · exact .inr ⟨rfl,xs,rfl⟩

private theorem at_finish (path : Checked 40 60000000 60032768 p n xs r) :
    r ∈ p::xs := by
  induction path with
  | stop _ => exact List.mem_cons_self
  | jump _ _ ih => exact List.mem_cons_of_mem _ ih

/-- Every crossing in this strip, regardless of endpoints, length,
    repeated landings or the direction of any other jump. -/
theorem forced (path : Checked 40 60000000 60032768 p n xs r)
    (small : ∀ t ∈ p::xs, t.1 ≤ 450)
    (inner : SqrtSumLE (normSq p) (60000000 ^ 2) 40)
    (outer : SqrtSumLE (60032768 ^ 2) (normSq r) 40) :
    Through (p::xs) := by
  have beginAt := start (G := GPrime) ⟨path.first,inner⟩
  have endAt := finish (G := GPrime) ⟨path.last,outer⟩ (small r (at_finish path))
  rcases passage path small endAt (.inl beginAt) with hit | ⟨same,_⟩
  · exact hit
  · exact False.elim (positions.2.1 (same ▸ beginAt))

end TileOp.Thin
