import ThirtyCuts

/-!
# The prime used to name the port

The definition of a port gives us a convenient meeting place. It says
nothing about the cost of visiting it. In this case every trip via that
meeting place admits a shortcut, for *any* other two endpoints in the
plane, even if we lose any other set of primes along the way.
-/

namespace TileOp.Thirty
open Radial
set_option Elab.async false
set_option maxHeartbeats 1600000
set_option maxRecDepth 8192

def R := atWall 1 54
def J := atWall 4 55

theorem name_of_six :
    R = Farm.point (Farm.rep .right 6) ∧ R = East.point (East.rep .left 6) ∧
    R ∈ six ∧ J ∈ six ∧ R ≠ start ∧ R ≠ goal := by
  decide +kernel

theorem neighbours (p : Point) : Edge GPrime 36 R p ↔ p = C ∨ p = J := by
  constructor
  · intro step
    have all : ∀ a ∈ nearby R, a = C ∨ a = J := by decide +kernel
    exact all _ (captured (by decide) step)
  · rintro (rfl|rfl) <;> exact
      ⟨prime (by decide +kernel),prime (by decide +kernel),by decide,by decide⟩

theorem triangle :
    distSq C R = 36 ∧ distSq R J = 10 ∧ distSq C J = 34 ∧ Edge GPrime 36 C J :=
  ⟨by decide,by decide,by decide,prime (by decide +kernel),prime (by decide +kernel),
    by decide,by decide⟩

variable {use : Point → Prop} {p q : Point} {xs ys : List Point}

def eraseR (use : Point → Prop) (p : Point) := use p ∧ p ≠ R

/-- A list of landings. In particular the empty trip ends where it begins. -/
def Trip (use : Point → Prop) : Point → List Point → Point → Prop
  | a, [], b => a = b
  | a, c::cs, b => Edge (Land use) 36 a c ∧ Trip use c cs b

theorem append (a : Trip use p xs q) {z : Point} (b : Trip use q ys z) :
    Trip use p (xs ++ ys) z := by
  induction xs generalizing p with
  | nil =>
    change p = q at a
    rw [a]
    exact b
  | cons h t ih =>
    rw [Trip] at a
    rw [List.cons_append,Trip]
    exact ⟨a.1,ih a.2⟩

theorem trip_iff : Reach (Edge (Land use) 36) p q ↔ ∃ xs, Trip use p xs q := by
  constructor
  · intro t
    induction t with
    | refl => exact ⟨[],rfl⟩
    | @step a b _ e ih =>
      obtain ⟨ys,g⟩ := ih
      exact ⟨_,append g (show Trip use a [b] b from ⟨e,rfl⟩)⟩
  · rintro ⟨ys,h⟩
    induction ys generalizing p with
    | nil =>
      change p = q at h
      rw [h]
      exact .refl
    | cons a rest ih =>
      rw [Trip] at h
      exact (Reach.single h.1).trans (ih h.2)

private theorem direct (a : Edge (Land use) 36 p R) (b : Edge (Land use) 36 R q) :
    p = q ∨ Edge (Land use) 36 p q := by
  by_cases eq : p = q
  · exact .inl eq
  have l := (neighbours p).mp (reverse ⟨a.1.1,a.2.1.1,a.2.2⟩)
  have r := (neighbours q).mp ⟨b.1.1,b.2.1.1,b.2.2⟩
  refine .inr ⟨a.1,b.2.1,eq,?_⟩
  rcases l with rfl|rfl <;> rcases r with rfl|rfl <;> decide

private theorem retain (e : Edge (Land use) 36 p q) (hp : p ≠ R) (hq : q ≠ R) :
    Edge (Land (eraseR use)) 36 p q :=
  ⟨⟨e.1.1,e.1.2,hp⟩,⟨e.2.1.1,e.2.1.2,hq⟩,e.2.2⟩

private theorem erase_aux (n : Nat) (h : xs.length < n) (t : Trip use p xs q)
    (hp : p ≠ R) (hq : q ≠ R) :
    ∃ ys, Trip (eraseR use) p ys q ∧ ys.length ≤ xs.length ∧
      (R ∈ xs → ys.length < xs.length) := by
  induction n generalizing p xs with
  | zero => omega
  | succ n ih =>
    cases xs with
    | nil => exact ⟨[],t,Nat.le_refl _,by simp⟩
    | cons a rest =>
      rw [List.length_cons] at h ⊢
      rw [Trip] at t
      by_cases ar : a = R
      · subst a
        cases rest with
        | nil =>
          have eq : R = q := t.2
          exact (hq eq.symm).elim
        | cons b tail =>
          rw [List.length_cons] at h ⊢
          rw [Trip] at t
          have br := Ne.symm t.2.1.2.2.1
          obtain ⟨ys,g,le,_⟩ := ih (by omega : tail.length < n) t.2.2 br
          rcases direct t.1 t.2.1 with rfl|e
          · exact ⟨ys,g,by omega,by omega⟩
          · exact ⟨b::ys,⟨retain e hp br,g⟩,by rw [List.length_cons]; omega,
                by rw [List.length_cons]; omega⟩
      · obtain ⟨ys,g,le,lt⟩ := ih (by omega : rest.length < n) t.2 ar
        refine ⟨a::ys,⟨retain t.1 hp ar,g⟩,by rw [List.length_cons]; omega,?_⟩
        intro mem
        have := lt ((List.mem_cons.mp mem).resolve_left (Ne.symm ar))
        rw [List.length_cons]
        omega

theorem shortcut (t : Trip use p xs q) (hp : p ≠ R) (hq : q ≠ R) :
    ∃ ys, Trip (eraseR use) p ys q ∧ ys.length ≤ xs.length ∧
      (R ∈ xs → ys.length < xs.length) :=
  erase_aux (xs.length+1) (by omega) t hp hq

private theorem recover (t : Trip (eraseR use) p xs q) : Trip use p xs q := by
  induction xs generalizing p with
  | nil => exact t
  | cons a rest ih =>
    rw [Trip] at t ⊢
    exact ⟨⟨⟨t.1.1.1,t.1.1.2.1⟩,⟨t.1.2.1.1,t.1.2.1.2.1⟩,t.1.2.2⟩,ih t.2⟩

private theorem transfer (t : Trip use p xs q) (hp : p ≠ R) (absent : R ∉ xs) :
    Trip (eraseR use) p xs q := by
  induction xs generalizing p with
  | nil => exact t
  | cons a rest ih =>
    rw [Trip] at t ⊢
    have ar : a ≠ R := fun e => absent (List.mem_cons.mpr (.inl e.symm))
    exact ⟨retain t.1 hp ar,ih t.2 ar (fun hr => absent (List.mem_cons_of_mem _ hr))⟩

theorem without_R (hp : p ≠ R) (hq : q ≠ R) :
    Reach (Edge (Land use) 36) p q ↔ Reach (Edge (Land (eraseR use)) 36) p q := by
  rw [trip_iff,trip_iff]
  constructor
  · rintro ⟨ys,h⟩
    obtain ⟨zs,g,_⟩ := shortcut h hp hq
    exact ⟨zs,g⟩
  · rintro ⟨ys,h⟩
    exact ⟨ys,recover h⟩

def Fastest (use : Point → Prop) (p : Point) (xs : List Point) (q : Point) :=
  Trip use p xs q ∧ ∀ ys, Trip use p ys q → xs.length ≤ ys.length

/-- Equality of the sets of all shortest walks, including ties. -/
theorem same_walks (hp : p ≠ R) (hq : q ≠ R) :
    Fastest use p xs q ↔ Fastest (eraseR use) p xs q := by
  constructor
  · rintro ⟨t,least⟩
    have absent : R ∉ xs := by
      intro mem
      obtain ⟨ys,g,_,lt⟩ := shortcut t hp hq
      exact Nat.not_lt_of_le (least _ (recover g)) (lt mem)
    exact ⟨transfer t hp absent, fun _ w => least _ (recover w)⟩
  · rintro ⟨t,least⟩
    refine ⟨recover t,?_⟩
    intro ys w
    obtain ⟨zs,g,le,_⟩ := shortcut w hp hq
    exact Nat.le_trans (least _ g) le

end TileOp.Thirty
