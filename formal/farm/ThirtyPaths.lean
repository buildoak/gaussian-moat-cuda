import ThirtyGeometry

/-!
# Nineteen jumps, 120 ways

Work back from the goal. If the next jump could go anywhere except
to the previous, current or next list, the certificate would fail.
Only lists 0 through 17 are used as points of departure in this check.
List 18 has to contain every possible landing from list 17. We do not
need to search from it.
-/

namespace TileOp.Thirty
open Radial
set_option Elab.async false
set_option maxHeartbeats 2500000
set_option maxRecDepth 8192

def layer : Nat → List Point
  | 0 => [goal]
  | 1 => [atWall 7 76]
  | 2 => [atWall 10 73, atWall 10 81, atWall 11 74]
  | 3 => [atWall 12 71, atWall 12 81, atWall 13 72, atWall 13 82, atWall 14 75, atWall 17 74]
  | 4 => [atWall 12 67, atWall 20 77, atWall 21 70]
  | 5 => [atWall 7 64, atWall 9 64, atWall 14 63, atWall 21 64, atWall 23 66, atWall 25 72]
  | 6 => [D, F, E, G, atWall 5 68, H,
     atWall 9 60, atWall 12 59, atWall 14 59, atWall 17 62, atWall 18 61, atWall 20 63,
     atWall 24 63]
  | 7 => [A, C, atWall 4 55]
  | 8 => [atWall (-7) 64, I, B, atWall 1 54]
  | 9 => [atWall (-13) 64, atWall (-10) 67, atWall (-8) 61, atWall (-6) 59, atWall (-5) 76]
  | 10 => [atWall (-15) 66, atWall (-13) 62, atWall (-8) 79, atWall (-5) 78, atWall (-5) 82]
  | 11 => [atWall (-18) 59, atWall (-12) 79, atWall (-3) 84, atWall 0 85]
  | 12 => [atWall (-24) 59, atWall (-22) 57, atWall (-16) 79, atWall (-16) 83, atWall (-15) 78, atWall 1 88,
     atWall 2 81, atWall 2 87]
  | 13 => [atWall (-24) 65, atWall (-23) 52, atWall (-22) 79, atWall (-20) 81, atWall (-20) 85, atWall (-13) 86,
     atWall (-2) 91, atWall 0 93, atWall 1 94, atWall 5 90]
  | 14 => [atWall (-26) 49, atWall (-26) 85, atWall (-25) 70, atWall (-25) 78, atWall (-25) 86, atWall (-24) 83,
     atWall (-23) 66, atWall (-22) 87, atWall (-19) 48, atWall (-2) 99, atWall 1 100]
  | 15 => [atWall (-31) 78, atWall (-30) 47, atWall (-30) 67, atWall (-30) 73, atWall (-30) 87, atWall (-28) 77,
     atWall (-25) 72, atWall (-25) 90, atWall (-19) 44, atWall (-8) 99, atWall (-7) 102, atWall (-4) 103,
     atWall 3 102, atWall 5 102]
  | 16 => [atWall (-35) 70, atWall (-35) 76, atWall (-33) 74, atWall (-31) 64, atWall (-24) 43, atWall (-15) 42,
     atWall (-7) 104, atWall 7 102]
  | 17 => [atWall (-40) 75, atWall (-39) 68, atWall (-39) 70, atWall (-38) 81, atWall (-37) 66, atWall (-25) 38,
     atWall (-21) 38, atWall (-18) 37, atWall (-12) 39, atWall (-11) 40, atWall (-10) 43, atWall 7 96,
     atWall 12 99, atWall 12 101]
  | 18 => [atWall (-45) 76, atWall (-44) 75, atWall (-37) 84, atWall (-24) 33, atWall (-23) 34, atWall (-17) 34,
     atWall (-16) 35, atWall (-11) 34, atWall (-10) 37, atWall (-9) 38, atWall (-6) 43, atWall (-5) 40,
     atWall 11 94, atWall 13 96, atWall 15 106]
  | _ => []

private def test (i : Nat) :=
  decide (layer i |>.Nodup) && (layer i).all fun p =>
    live p && decide (safe p) && (decide (18 ≤ i) ||
      (nearby p).all fun q => decide (q ∈ layer (i-1) ∨ q ∈ layer i ∨ q ∈ layer (i+1)))

private theorem checked : (List.range 19).all test = true := by
  decide +kernel

variable {p q : Point} {i n : Nat} {xs : List Point}

theorem facts (hi : i ≤ 18) :
    (layer i).Nodup ∧ ∀ a ∈ layer i, GPrime a ∧
      (i < 18 → ∀ b, Edge GPrime 36 a b →
        b ∈ layer (i-1) ∨ b ∈ layer i ∨ b ∈ layer (i+1)) := by
  have ok := List.all_eq_true.mp checked i (List.mem_range.mpr (by omega))
  rw [test,Bool.and_eq_true,decide_eq_true_eq,List.all_eq_true] at ok
  refine ⟨ok.1,?_⟩
  intro a ha
  have v := ok.2 a ha
  rw [Bool.and_eq_true,Bool.and_eq_true,decide_eq_true_eq,Bool.or_eq_true,
      decide_eq_true_eq,List.all_eq_true] at v
  refine ⟨prime v.1.1,?_⟩
  intro small b edge
  exact of_decide_eq_true ((v.2.resolve_left (by omega)) b (captured v.1.2 edge))

/-- A list of landings, excluding the start and including the goal.
    There is no halo or annulus predicate here. -/
def Goes : Point → List Point → Prop
  | p, [] => p = goal
  | p, q::xs => Edge GPrime 36 p q ∧ Goes q xs

theorem arrived (g : Goes p xs) (short : xs.length ≤ 18) :
    ∃ i, i ≤ xs.length ∧ p ∈ layer i := by
  induction xs generalizing p with
  | nil =>
    change p = goal at g
    exact ⟨0,Nat.le_refl _,List.mem_singleton.mpr g⟩
  | cons q xs ih =>
    rw [Goes] at g
    rw [List.length_cons] at short ⊢
    obtain ⟨j,le,atJ⟩ := ih g.2 (by omega)
    rcases ((facts (by omega : j ≤ 18)).2 q atJ).2 (by omega) p (reverse g.1)
      with a|a|a
    · exact ⟨_,by omega,a⟩
    · exact ⟨_,by omega,a⟩
    · exact ⟨_,by omega,a⟩

def Late (p : Point) (n : Nat) := ∀ i, i < n → p ∉ layer i

private theorem notYet : Late start 19 := by
  intro i hi
  exact (by decide +kernel : ∀ j : Fin 19, start ∉ layer j.val) ⟨i,hi⟩

theorem lower (g : Goes start xs) : 19 ≤ xs.length := by
  by_cases long : 19 ≤ xs.length
  · exact long
  obtain ⟨j,le,atJ⟩ := arrived g (by omega)
  exact (notYet j (by omega) atJ).elim

private theorem remaining (h : Late p (n+1)) (le : n ≤ 18)
    (e : Edge GPrime 36 p q) : Late q n := by
  intro i hi atI
  rcases ((facts (by omega : i ≤ 18)).2 q atI).2 (by omega) p (reverse e) with a|a|a
  · exact h (i-1) (by omega) a
  · exact h i (by omega) a
  · exact h (i+1) (by omega) a

private def choices (n : Nat) (p : Point) :=
  (layer n).filter fun q => decide (p ≠ q ∧ distSq p q ≤ 36)

def routes : Nat → Point → List (List Point)
  | 0,p => if p = goal then [[]] else []
  | n+1,p => (choices n p).flatMap fun q => (routes n q).map fun ys => q::ys

theorem listed (late : Late p n) (le : n ≤ 19) (site : GPrime p) :
    xs ∈ routes n p ↔ Goes p xs ∧ xs.length = n := by
  induction n generalizing p xs with
  | zero =>
    cases xs <;> by_cases eq : p = goal <;> simp [Goes,routes,eq]
  | succ n ih =>
    rw [routes,List.mem_flatMap]
    constructor
    · rintro ⟨q,hq,mem⟩
      obtain ⟨ys,sub,rfl⟩ := List.mem_map.mp mem
      rw [choices,List.mem_filter,decide_eq_true_eq] at hq
      have primeQ := ((facts (by omega : n ≤ 18)).2 q hq.1).1
      have e : Edge GPrime 36 p q := ⟨site,primeQ,hq.2⟩
      obtain ⟨g,eq⟩ := (ih (remaining late (by omega) e) (by omega) primeQ).mp sub
      rw [Goes,List.length_cons,eq]
      exact ⟨⟨e,g⟩,rfl⟩
    · rintro ⟨g,eq⟩
      cases xs with
      | nil => contradiction
      | cons q ys =>
        rw [Goes] at g
        rw [List.length_cons,Nat.succ.injEq] at eq
        have next := remaining late (by omega) g.1
        obtain ⟨j,lj,mem⟩ := arrived g.2 (by omega)
        have lo : ¬ j < n := fun small => next j small mem
        have en : j = n := by omega
        subst j
        refine ⟨q,?_,List.mem_map.mpr
          ⟨ys,(ih next (by omega) g.1.2.1).mpr ⟨g.2,eq⟩,rfl⟩⟩
        exact List.mem_filter.mpr ⟨mem,decide_eq_true g.1.2.2⟩

private theorem distinct (le : n ≤ 19) (p : Point) : (routes n p).Nodup := by
  induction n generalizing p with
  | zero => rw [routes]; split <;> decide
  | succ n ih =>
    rw [routes]
    apply List.pairwise_flatMap.mpr
    refine ⟨?_,?_⟩
    · intro q _
      apply List.pairwise_map.mpr
      exact (ih (by omega) q).imp (fun ne eq => ne (List.cons.inj eq).2)
    · have nd : (choices n p).Nodup :=
        List.Pairwise.filter _ (facts (by omega : n ≤ 18)).1
      apply nd.imp
      intro a b ne x hx y hy eq
      obtain ⟨u,_,rfl⟩ := List.mem_map.mp hx
      obtain ⟨v,_,rfl⟩ := List.mem_map.mp hy
      exact ne (List.cons.inj eq).1

def shortest := routes 19 start

theorem complete : xs ∈ shortest ↔ Goes start xs ∧ xs.length = 19 :=
  listed notYet (by decide) (prime (by decide +kernel))

theorem hundred_twenty : shortest.Nodup ∧ shortest.length = 120 :=
  ⟨distinct (by decide) _,by decide +kernel⟩

end TileOp.Thirty
