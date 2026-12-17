import TileOp.DetourData
import TileOp.Grid

/-!
# Why leave the tile to reach another prime in it?

E and Z both lie in tile (14015,93839). Even the full halo leaves
them disconnected. In the plane it takes 43 jumps. The proof makes
no assumption about a route to E from the origin.

The front lists have a simple use. Each jump advances at most one
layer. Z is absent before layer 43, so a shortest walk must use all
its jumps to advance. Working backwards from Z leaves very few
possible landings at each step. We enumerate the 720 resulting
walks as distinct lists of points, and check the excursion that
every walk between these two primes must make.

DetourData supplies the layer checks and prime certificates. The
last section here counts the different sites tested in the search.
-/

namespace TileOp.Detour
open Radial

set_option Elab.async false

variable {p q d : Point} {i j n : Nat} {xs : List Point} {P : Point → Prop}

theorem chord : distSq E Z = 5220 ∧ 12^2 * 34 < distSq E Z ∧ distSq E Z ≤ 13^2 * 34 :=
  by decide

/-! ## The 261 primes within 43 jumps -/

/-- Exactly n jumps from E, with repetitions allowed. -/
inductive Reaches : Nat → Point → Prop
  | start : Reaches 0 E
  | step {n p q} : Reaches n p → Edge GPrime 34 p q → Reaches (n+1) q

def Within (n : Nat) (q : Point) : Prop := ∃ i, i ≤ n ∧ Reaches i q

private theorem previous : ∀ i : Fin 43, ∀ q ∈ front (i.val+1),
    ∃ p ∈ front i.val, p ≠ q ∧ distSq p q ≤ 34 := by decide +kernel

theorem landed (le : i ≤ 43) (h : p ∈ front i) : Reaches i p := by
  induction i generalizing p with
  | zero =>
    change p ∈ [E] at h
    rw [List.mem_singleton] at h
    exact h.symm ▸ Reaches.start
  | succ i ih =>
    obtain ⟨u,near,jump⟩ := previous ⟨i,le⟩ p h
    exact (ih (by omega) near).step
      ⟨(front_prime (by omega) near).1.1,(front_prime le h).1.1,jump⟩

theorem visited (le : n ≤ 43) (h : Reaches n p) : ∃ i, i ≤ n ∧ p ∈ front i := by
  induction h with
  | start => exact ⟨0,by decide,by decide⟩
  | @step n p q _ edge ih =>
    obtain ⟨i,lo,old⟩ := ih (by omega)
    rcases (neighbours (by omega) old edge).1 with l | m | r
    · exact ⟨_,by omega,l⟩
    · exact ⟨_,by omega,m⟩
    · exact ⟨_,by omega,r⟩

private theorem within_iff (le : n ≤ 43) :
    p ∈ (List.range (n+1)).flatMap front ↔ Within n p := by
  rw [List.mem_flatMap]
  constructor
  · rintro ⟨i,mem,old⟩
    have up := List.mem_range.mp mem
    exact ⟨i,by omega,landed (by omega) old⟩
  · rintro ⟨i,up,route⟩
    obtain ⟨j,low,old⟩ := visited (by omega) route
    exact ⟨j,List.mem_range.mpr (by omega),old⟩

def found := (List.range 44).flatMap front

private theorem no_repeats : found.Nodup := by
  have different : (found.map fun p => (normSq p).toNat).Nodup := by decide +kernel
  exact (List.pairwise_map.mp different).imp (fun ne eq => ne (congrArg (fun p => (normSq p).toNat) eq))

theorem found_exact : found.Nodup ∧ found.length = 261 ∧
    ∀ p, p ∈ found ↔ Within 43 p :=
  ⟨no_repeats,by decide +kernel,fun _ => within_iff (by decide)⟩

/-- The layer index is the first arrival time. An earlier visit
    would put the same point twice in the checked enumeration. -/
theorem first_visit (le : i ≤ 43) :
    p ∈ front i ↔ Reaches i p ∧ ∀ j, j < i → ¬ Reaches j p := by
  constructor
  · intro mem
    refine ⟨landed le mem,?_⟩
    intro j lt route
    obtain ⟨k,lo,old⟩ := visited (by omega) route
    have nd := found_exact.1
    rw [found,show 44 = i+1+(44-(i+1)) by omega,List.range_add,List.flatMap_append] at nd
    have short := (List.nodup_append.mp nd).1
    rw [List.range_succ,List.flatMap_append,List.flatMap_singleton] at short
    have prior := List.mem_flatMap.mpr (show ∃ x ∈ List.range i, p ∈ front x from
      ⟨k,List.mem_range.mpr (by omega),old⟩)
    exact (List.nodup_append.mp short).2.2 _ prior _ mem rfl
  · rintro ⟨route,first⟩
    obtain ⟨j,lo,old⟩ := visited le route
    have eq : j = i := Nat.le_antisymm lo (Nat.le_of_not_gt fun lt =>
      first j lt (landed (by omega) old))
    exact eq ▸ old

/-- The largest horizontal offsets among all sites at these distances,
    including the dead ends. -/
theorem rightmost :
    ∀ r ∈ ([(35,-59),(36,-61),(37,-65),(38,-66),(39,-64),(40,-59),(41,-57)] :
        List (Nat × Int)),
      (∀ p ∈ front r.1, p.1 ≤ E.1 + r.2) ∧ (∃ p ∈ front r.1, p.1 = E.1 + r.2) := by
  decide +kernel

private theorem road_in_front : ∀ i : Fin 44, ∀ u ∈ road i.val, u ∈ front i.val :=
  by decide +kernel

theorem road_prime (hi : i ≤ 43) (mem : p ∈ road i) : Ring (Oct GPrime) 101 24289458 p :=
  front_prime hi (road_in_front ⟨i,by omega⟩ p mem)

/-! ## Why 42 jumps cannot suffice -/

/-- The list contains all the landings, including the last one.
    Only the jumps and primality in the full plane matter. -/
def Goes : Point → List Point → Prop
  | p,[] => p = Z
  | p,q::xs => Edge GPrime 34 p q ∧ Goes q xs

def Follows : Nat → List Point → Prop
  | _,[] => True
  | i,p::xs => p ∈ road i ∧ Follows (i+1) xs

private theorem late (lt : i < 43) : Z ∉ front i :=
  (by decide +kernel : ∀ j : Fin 43, Z ∉ front j.val) ⟨i,lt⟩

/-- A jump can advance at most one layer. With no time to spare,
    the walk must advance on every step and stay on the short lists. -/
private theorem tight (start : p ∈ front i) (walk : Goes p xs)
    (budget : i + xs.length ≤ 43) : i + xs.length = 43 ∧ Follows i (p::xs) := by
  induction xs generalizing i p with
  | nil =>
    change p = Z at walk
    subst p
    have last : i = 43 := by
      have long : ¬ i < 43 := fun small => late small start
      simp only [List.length_nil] at budget
      omega
    subst i
    exact ⟨rfl,by rw [Follows]; exact ⟨by decide, trivial⟩⟩
  | cons q xs ih =>
    rw [List.length_cons] at budget
    rw [Goes] at walk
    obtain ⟨whereNext,marked⟩ := neighbours (by omega) start walk.1
    rcases whereNext with earlier | same | later
    · have := (ih earlier walk.2 (by omega)).1
      omega
    · have := (ih same walk.2 (by omega)).1
      omega
    · obtain ⟨eq,follows⟩ := ih later walk.2 (by omega)
      have frontMarked : q ∈ road (i+1) := (show q ∈ road (i+1) ∧ _ from follows).1
      rw [List.length_cons,Follows]
      exact ⟨by omega,marked frontMarked,follows⟩

theorem lower (walk : Goes E xs) : 43 ≤ xs.length := by
  by_cases enough : 43 ≤ xs.length
  · exact enough
  have := (tight (i := 0) (by decide) walk (by omega)).1
  omega

theorem layers (walk : Goes E xs) (n : xs.length = 43) : Follows 0 (E::xs) :=
  (tight (by decide) walk (by omega)).2

/-! ## The halo -/

/-- Column 14,015, row 93,839, side 256 and margin 5. Bounds are
    inclusive and expressed in offsets from E. -/
def InHalo (p : Point) : Prop :=
  E.1-54 ≤ p.1 ∧ p.1 ≤ E.1+212 ∧ E.2-221 ≤ p.2 ∧ p.2 ≤ E.2+45

instance (p : Point) : Decidable (InHalo p) := by
  unfold InHalo
  infer_instance

theorem tile :
    Grid.Proper 256 14015 93839 E.1.toNat E.2.toNat ∧
    Grid.Proper 256 14015 93839 Z.1.toNat Z.2.toNat := by
  unfold Grid.Proper Grid.Band
  decide

theorem halo_iff :
    InHalo p ↔ Grid.Halo 256 5 14015 93839 p.1.toNat p.2.toNat := by
  unfold InHalo Grid.Halo Grid.WideBand
  dsimp [E]
  omega

/-- Two neighbouring halos contain the whole 43-step search.
    None of these walks can outrun E radially in that time. -/
theorem pooled (h : Within 43 p) :
    Ring (Oct GPrime) 101 24289458 p ∧ normSq p ≤ normSq E ∧
    (Grid.Halo 256 5 14014 93839 p.1.toNat p.2.toNat ∨ InHalo p) := by
  have area : ∀ q ∈ found, normSq q ≤ normSq E ∧
      (Grid.Halo 256 5 14014 93839 q.1.toNat q.2.toNat ∨ InHalo q) := by
    unfold Grid.Halo Grid.WideBand
    decide +kernel
  have mem := (found_exact.2.2 p).mpr h
  obtain ⟨i,old,used⟩ := List.mem_flatMap.mp mem
  have bound := List.mem_range.mp old
  exact ⟨front_prime (by omega) used,area p mem⟩

/-- All seven layers miss the halo. -/
private theorem misses (lo : 35 ≤ i) (hi : i ≤ 41) (mem : p ∈ front i) : ¬ InHalo p := by
  have no : ∀ j : Fin 7, ∀ x ∈ front (35 + j.val), ¬ InHalo x := by decide +kernel
  exact no ⟨i-35,by omega⟩ p (by dsimp; rwa [show 35 + (i-35) = i by omega])

def Here (p : Point) : Prop := GPrime p ∧ InHalo p

private theorem trapped (path : Reach (Edge Here 34) E p) :
    ∃ i, i ≤ 34 ∧ p ∈ front i := by
  induction path with
  | refl => exact ⟨0,by decide,by decide⟩
  | @step a b _ jump ih =>
    obtain ⟨i,lo,old⟩ := ih
    have edge : Edge GPrime 34 a b := ⟨jump.1.1,jump.2.1.1,jump.2.2⟩
    rcases (neighbours (by omega) old edge).1 with l | m | r
    · exact ⟨_,by omega,l⟩
    · exact ⟨_,lo,m⟩
    · have upper : i+1 ≤ 34 := by
        apply Nat.le_of_not_gt
        intro past
        exact misses (by omega) (by omega) r jump.2.1.2
      exact ⟨_,upper,r⟩

theorem separated : ¬ Reach (Edge Here 34) E Z := by
  intro path
  obtain ⟨_,lo,hit⟩ := trapped path
  exact late (by omega) hit

def clipped := ((List.range 35).flatMap front).filter fun p => decide (InHalo p)

/-- The entire local component of E, including the halo. -/
theorem local_component : clipped.Nodup ∧ clipped.length = 184 ∧
    ∀ p, p ∈ clipped ↔ Reach (Edge Here 34) E p := by
  have previous : ∀ j : Fin 34, ∀ v ∈ front (j.val+1), InHalo v →
      ∃ u ∈ front j.val, InHalo u ∧ u ≠ v ∧ distSq u v ≤ 34 := by decide +kernel
  have get {i : Nat} {p : Point} (lo : i ≤ 34) (mem : p ∈ front i) (inside : InHalo p) :
      Reach (Edge Here 34) E p := by
    induction i generalizing p with
    | zero =>
      change p ∈ [E] at mem
      rw [List.mem_singleton] at mem
      rw [mem]
      exact .refl
    | succ i ih =>
      obtain ⟨q,old,h,qstep⟩ := previous ⟨i,lo⟩ p mem inside
      exact (ih (by omega) old h).step
        ⟨⟨(front_prime (by omega) old).1.1,h⟩,⟨(front_prime (by omega) mem).1.1,inside⟩,qstep⟩
  refine ⟨?_,by decide +kernel,?_⟩
  · have nd := found_exact.1
    rw [found,show List.range 44 = List.range 35 ++ List.range' 35 9 by decide,
      List.flatMap_append] at nd
    exact (List.nodup_append.mp nd).1.sublist List.filter_sublist
  · intro p
    rw [clipped,List.mem_filter,List.mem_flatMap,decide_eq_true_eq]
    constructor
    · rintro ⟨⟨j,early,h⟩,inside⟩
      have n := List.mem_range.mp early
      exact get (by omega) h inside
    · intro walk
      obtain ⟨i,lo,mem⟩ := trapped walk
      refine ⟨⟨i,List.mem_range.mpr (by omega),mem⟩,?_⟩
      cases walk with
      | refl => decide
      | step _ e => exact e.2.1.2

/-- Seven consecutive landings outside. The prefix and suffix
    can each be empty. -/
def Excursion (xs : List Point) : Prop :=
  ∃ a b c : List Point, xs = a ++ b ++ c ∧ b.length = 7 ∧ ∀ u ∈ b, ¬ InHalo u

private theorem carry {past : List Point} (walk : Goes p xs) (mem : p ∈ front i)
    (away : ∀ u ∈ past, ¬ InHalo u) (short : past.length ≤ 7) (depth : i ≤ 34 + past.length) :
    Excursion (past ++ xs) := by
  induction xs generalizing p i past with
  | nil =>
    change p = Z at walk
    subst p
    exact False.elim (late (by omega) mem)
  | cons q xs ih =>
    by_cases hit : past.length = 7
    · exact ⟨[],past,q::xs,rfl,hit,away⟩
    rw [Goes] at walk
    have advance : ∃ j, j ≤ i+1 ∧ q ∈ front j := by
      rcases (neighbours (by omega) mem walk.1).1 with a | b | c
      · exact ⟨_,by omega,a⟩
      · exact ⟨_,by omega,b⟩
      · exact ⟨_,Nat.le_refl _,c⟩
    obtain ⟨j,step,next⟩ := advance
    by_cases localPoint : InHalo q
    · have low : j ≤ 34 := by
        apply Nat.le_of_not_gt
        intro high
        exact misses (by omega) (by omega) next localPoint
      obtain ⟨a,b,c,eq,len,out⟩ := ih (past := []) walk.2 next (by simp) (by decide) low
      refine ⟨past ++ q::a,b,c,?_,len,out⟩
      rw [List.nil_append] at eq
      simp [eq,List.append_assoc]
    · have out : ∀ u ∈ past ++ [q], ¬ InHalo u := by
        intro u h
        rw [List.mem_append,List.mem_singleton] at h
        exact h.elim (away u) (fun eq => eq.symm ▸ localPoint)
      have more := ih walk.2 next out (by simp; omega) (by simp; omega)
      simpa using more

/-- This holds even for walks much longer than the shortest one.
    To get to the next local group we must spend seven consecutive
    landings outside the halo. -/
theorem excursion (walk : Goes E xs) : Excursion xs :=
  carry (i := 0) (past := []) walk (by decide) (by simp) (by decide) (by decide)

def Gate (i : Nat) (p : Point) : Prop :=
  (InHalo p ↔ i < 35 ∨ 42 ≤ i) ∧
  (i = 34 → p = atE (-54) (-42)) ∧
  (i = 35 → p = atE (-59) (-39)) ∧
  (i = 41 → p = atE (-57) (-55)) ∧
  (i = 42 → p = atE (-52) (-58))

private instance (i : Nat) (p : Point) : Decidable (Gate i p) := by
  unfold Gate
  infer_instance

private theorem gates : ∀ j : Fin 44, ∀ z ∈ road j.val, Gate j.val z := by decide +kernel

private theorem on_road {j : Nat} (h : Follows j xs) (mem : xs[i]? = some p) :
    p ∈ road (j+i) := by
  induction xs generalizing j i with
  | nil => contradiction
  | cons q xs ih =>
    rw [Follows] at h
    cases i with
    | zero =>
      simp only [List.getElem?_cons_zero,Option.some.injEq] at mem
      exact mem ▸ h.1
    | succ i =>
      rw [List.getElem?_cons_succ] at mem
      rw [show j + i.succ = j+1+i by omega]
      exact ih h.2 mem

/-- Count the starting prime as step zero. Every shortest walk
    lands outside on steps 35 through 41, with the same directed
    jumps out and back. -/
theorem forced (walk : Goes E xs) (n : xs.length = 43) (mem : (E::xs)[i]? = some p) :
    Gate i p := by
  have lo : i < 44 := by
    have := (List.getElem?_eq_some_iff.mp mem).choose
    rw [List.length_cons,n] at this
    exact this
  have seen := on_road (layers walk n) mem
  rw [Nat.zero_add] at seen
  exact gates ⟨i,lo⟩ p seen

/-! ## All shortest walks, counted as lists of landings -/

private def choices (n : Nat) (p : Point) : List Point :=
  (road (43-n)).filter fun q => decide (p ≠ q ∧ distSq p q ≤ 34)

def routes : Nat → Point → List (List Point)
  | 0,p => if p = Z then [[]] else []
  | n+1,p => (choices n p).flatMap fun q => (routes n q).map fun ys => q::ys

private theorem distinct : ∀ j : Fin 44, (road j.val).Nodup := by decide +kernel

private theorem unique (n : Nat) (p : Point) : (routes n p).Nodup := by
  induction n generalizing p with
  | zero => rw [routes]; split <;> decide
  | succ n ih =>
    rw [routes]
    apply List.pairwise_flatMap.mpr
    refine ⟨?_,?_⟩
    · intro q _
      apply List.pairwise_map.mpr
      exact (ih q).imp (fun ne eq => ne (List.cons.inj eq).2)
    · have nodup : (choices n p).Nodup :=
        List.Pairwise.filter _ (distinct ⟨43-n,by omega⟩)
      apply nodup.imp
      intro a b ne x hx y hy eq
      obtain ⟨u,_,rfl⟩ := List.mem_map.mp hx
      obtain ⟨v,_,rfl⟩ := List.mem_map.mp hy
      exact ne (List.cons.inj eq).1

private theorem included (walk : Goes p xs) (f : Follows i (p::xs))
    (len : i + xs.length = 43) : xs ∈ routes xs.length p := by
  induction xs generalizing p i with
  | nil =>
    change p = Z at walk
    subst p
    simp [routes]
  | cons q ys ih =>
    rw [Goes] at walk
    rw [Follows] at f
    rw [List.length_cons] at len ⊢
    rw [routes,List.mem_flatMap]
    have frontMarked : q ∈ road (i+1) :=
      (show q ∈ road (i+1) ∧ _ from f.2).1
    refine ⟨q,?_,List.mem_map.mpr ⟨ys,ih walk.2 f.2 (by omega),rfl⟩⟩
    rw [choices,List.mem_filter,decide_eq_true_eq,show 43 - ys.length = i+1 by omega]
    exact ⟨frontMarked,walk.1.2.2⟩

/-- Positive walks stay in the recorded annulus. -/
private theorem drawn (mem : xs ∈ routes n p) (h : p ∈ road i) (len : i+n = 43) :
    Walk.Checked 34 101 24289458 p n xs Z := by
  induction n generalizing xs p i with
  | zero =>
    rw [routes] at mem
    split at mem
    next eq =>
      subst p
      rw [List.mem_singleton] at mem
      subst xs
      exact .stop (road_prime (by omega) h)
    next => contradiction
  | succ n ih =>
    rw [routes,List.mem_flatMap] at mem
    obtain ⟨q,eligible,cons⟩ := mem
    obtain ⟨ys,tail,rfl⟩ := List.mem_map.mp cons
    rw [choices,List.mem_filter,decide_eq_true_eq,show 43-n = i+1 by omega] at eligible
    exact .jump ⟨road_prime (by omega) h,road_prime (by omega) eligible.1,eligible.2⟩
      (ih tail eligible.1 (by omega))

private theorem forget (path : Walk.Checked 34 101 24289458 p n xs Z) : Goes p xs := by
  induction xs generalizing p n with
  | nil => cases path; rfl
  | cons q ys ih =>
    cases path with
    | jump e trail => exact ⟨⟨e.1.1.1,e.2.1.1.1,e.2.2⟩,ih trail⟩

def shortest := routes 43 E

theorem checked (mem : xs ∈ shortest) : Walk.Checked 34 101 24289458 E 43 xs Z :=
  drawn mem (i := 0) (by decide) rfl

theorem complete : xs ∈ shortest ↔ Goes E xs ∧ xs.length = 43 := by
  constructor
  · intro mem
    exact ⟨forget (checked mem),(checked mem).count⟩
  · rintro ⟨walk,len⟩
    have h := included walk (layers walk len) (by omega)
    rw [len] at h
    exact h

theorem count : shortest.Nodup ∧ shortest.length = 720 :=
  ⟨unique _ _,by decide +kernel⟩

def exampleWalk : List Point :=
  [atE 1 (-3), atE (-1) (-7), atE (-3) (-9), atE (-6) (-12), atE (-4) (-16),
   atE (-4) (-18), atE (-1) (-23), atE 3 (-27), atE 6 (-28), atE 11 (-31),
   atE 6 (-34), atE 1 (-37), atE 0 (-40), atE (-4) (-44), atE (-3) (-49),
   atE 1 (-51), atE (-1) (-55), atE (-5) (-55), atE (-7) (-57), atE (-11) (-53),
   atE (-15) (-49), atE (-20) (-46), atE (-24) (-48), atE (-28) (-50), atE (-32) (-48),
   atE (-34) (-46), atE (-32) (-42), atE (-34) (-38), atE (-39) (-37), atE (-44) (-38),
   atE (-46) (-38), atE (-50) (-34), atE (-52) (-38), atE (-54) (-42), atE (-59) (-39),
   atE (-62) (-42), atE (-67) (-45), atE (-66) (-48), atE (-64) (-52), atE (-60) (-54),
   atE (-57) (-55), atE (-52) (-58), Z]

theorem example_checked : Walk.Checked 34 101 24289458 E 43 exampleWalk Z :=
  checked (by decide +kernel)

/-! ## How much more space would one tile need? -/

/-- All six sites in layer 38 lie at least 12 units beyond the
    left edge of the halo. Every route must pass this layer,
    even in a subgraph obtained by restricting the vertices. -/
theorem bottleneck (sub : ∀ z, P z → GPrime z) (path : Reach (Edge P 34) E Z) :
    ∃ z ∈ front 38, P z ∧ z.1 ≤ E.1 - 66 := by
  have far : ∀ z ∈ front 38, z.1 ≤ E.1 - 66 := by decide +kernel
  have pass {x : Point} (h : Reach (Edge P 34) E x) :
      (∃ i, i ≤ 37 ∧ x ∈ front i) ∨ ∃ z ∈ front 38, P z ∧ z.1 ≤ E.1 - 66 := by
    induction h with
    | refl => exact .inl ⟨0,by decide,by decide⟩
    | @step a b _ e ih =>
      rcases ih with ⟨i,lo,old⟩ | done
      · have edge : Edge GPrime 34 a b := ⟨sub _ e.1,sub _ e.2.1,e.2.2⟩
        rcases (neighbours (by omega) old edge).1 with l | m | r
        · exact .inl ⟨_,by omega,l⟩
        · exact .inl ⟨_,lo,m⟩
        · by_cases now : i+1 = 38
          · rw [now] at r
            exact .inr ⟨b,r,e.2.1,far _ r⟩
          · exact .inl ⟨_,by omega,r⟩
      · exact .inr done
  apply (pass path).resolve_left
  rintro ⟨i,small,mem⟩
  exact late (by omega) mem

private theorem restrict (walk : Goes p xs) (keep : ∀ u ∈ p::xs, GPrime u → P u) :
    Reach (Edge P 34) p Z := by
  induction xs generalizing p with
  | nil =>
    change p = Z at walk
    rw [walk]
    exact .refl
  | cons q xs ih =>
    rw [Goes] at walk
    have k := fun u (h : u ∈ q::xs) => keep u (List.mem_cons_of_mem _ h)
    exact (Reach.single (show Edge P 34 p q from
      ⟨keep _ List.mem_cons_self walk.1.1,k _ List.mem_cons_self walk.1.2.1,walk.1.2.2⟩)).trans
      (ih walk.2 k)

theorem deep (walk : Goes E xs) : ∃ z ∈ xs, z.1 ≤ E.1 - 66 := by
  let kept (z : Point) := GPrime z ∧ z ∈ E :: xs
  have path := restrict (P := kept) walk fun _ h prime => ⟨prime,h⟩
  obtain ⟨z,_,⟨_,mem⟩,le⟩ := bottleneck (fun _ h => h.1) path
  exact ⟨z,(List.mem_cons.mp mem).resolve_left (by intro eq; subst z; omega),le⟩

def leftmost : List Point → Int
  | [] => E.1
  | p::xs => min p.1 (leftmost xs)

/-- Horizontal distance to the left of the halo, in lattice units. -/
def beyond (xs : List Point) : Int := E.1 - 54 - leftmost xs

theorem required (walk : Goes E xs) : 12 ≤ beyond xs := by
  have low {ys : List Point} {u : Point} (h : u ∈ ys) : leftmost ys ≤ u.1 := by
    induction ys with
    | nil => contradiction
    | cons a ys ih =>
      rw [leftmost]
      rcases List.mem_cons.mp h with rfl | rest
      · omega
      · have := ih rest
        omega
  obtain ⟨z,h,far⟩ := deep walk
  unfold beyond
  have := low h
  omega

/-- The first witness above goes 13 units beyond the halo. Changing
    just landing 37 gives a shortest walk that goes exactly 12. -/
def tightWalk := exampleWalk.set 36 (atE (-65) (-45))

theorem sharp : Walk.Checked 34 101 24289458 E 43 tightWalk Z ∧
    beyond tightWalk = 12 ∧ beyond exampleWalk = 13 :=
  ⟨checked (by decide +kernel),by decide +kernel⟩

/-- Here we vary only the size of the geometric halo. The legal
    jump length and the definition of the annulus do not change. -/
def Padded (m : Nat) (p : Point) :=
  Ring (Oct GPrime) 101 24289458 p ∧ Grid.Halo 256 m 14015 93839 p.1.toNat p.2.toNat

/-- The count of 184 still holds after clipping the halo to the
    annulus. Every reachable point was already in that annulus. -/
theorem after_clipping : p ∈ clipped ↔ Reach (Edge (Padded 5) 34) E p := by
  rw [local_component.2.2]
  have in_ring {z : Point} (h : Reach (Edge Here 34) E z) :
      Ring (Oct GPrime) 101 24289458 z := by
    obtain ⟨i,lo,hit⟩ := trapped h
    exact front_prime (by omega) hit
  constructor
  · intro path
    induction path with
    | refl => exact .refl
    | step prior e ih =>
      exact ih.step ⟨⟨in_ring prior,halo_iff.mp e.1.2⟩,
        ⟨in_ring (prior.step e),halo_iff.mp e.2.1.2⟩,e.2.2⟩
  · intro path
    exact path.mono fun _ _ e =>
      ⟨⟨e.1.1.1.1,halo_iff.mpr e.1.2⟩,⟨e.2.1.1.1.1,halo_iff.mpr e.2.1.2⟩,e.2.2⟩

theorem margin_iff (m : Nat) : Reach (Edge (Padded m) 34) E Z ↔ 17 ≤ m := by
  constructor
  · intro path
    obtain ⟨z,_,⟨_,hx,_⟩,far⟩ := bottleneck (fun _ h => h.1.1.1) path
    unfold Grid.WideBand at hx
    dsimp [E] at far
    omega
  · intro room
    have fits : ∀ z ∈ E::tightWalk, (0 ≤ z.1 ∧ z.1 ≤ z.2) ∧
        (101^2 ≤ normSq z ∧ normSq z ≤ 24289458^2) ∧
        Grid.Halo 256 17 14015 93839 z.1.toNat z.2.toNat := by
      unfold Grid.Halo Grid.WideBand
      decide +kernel
    have walk := forget sharp.1
    apply restrict walk
    intro z mem prime
    obtain ⟨oct,bounds,held⟩ := fits _ mem
    refine ⟨⟨⟨prime,oct⟩,bounds⟩,?_⟩
    unfold Grid.Halo Grid.WideBand at held ⊢
    omega

theorem depths :
    (shortest.filter fun xs => decide (beyond xs = 12)).length = 480 ∧
    (shortest.filter fun xs => decide (beyond xs = 13)).length = 240 := by
  decide +kernel

/-! ## Which 60 primes occur? Where does the factor 720 come from? -/

def used : List Point := (List.range 44).flatMap road

/-- Four of the walks cover every listed prime. -/
private def sample : List (List Point) :=
  [0,287,126,24].filterMap fun i => shortest[i]?

theorem occurrences : used.Nodup ∧ used.length = 60 ∧
    ∀ p, p ∈ used ↔ ∃ xs ∈ shortest, p ∈ E::xs := by
  have cover : ∀ u ∈ used, ∃ ys ∈ sample, u ∈ E::ys := by decide +kernel
  refine ⟨by decide +kernel,by decide +kernel,?_⟩
  intro u
  constructor
  · intro h
    obtain ⟨ys,pick,mem⟩ := cover u h
    obtain ⟨i,_,eq⟩ := List.mem_filterMap.mp pick
    exact ⟨ys,List.mem_iff_getElem?.mpr ⟨i,eq⟩,mem⟩
  · rintro ⟨ys,route,mem⟩
    obtain ⟨walk,len⟩ := complete.mp route
    obtain ⟨i,eq⟩ := List.mem_iff_getElem?.mp mem
    have bound := (List.getElem?_eq_some_iff.mp eq).choose
    rw [List.length_cons,len] at bound
    have mark := on_road (layers walk len) eq
    rw [Nat.zero_add] at mark
    exact List.mem_flatMap.mpr ⟨i,List.mem_range.mpr bound,mark⟩

/-- Stop after the first 34 jumps, leaving the final nine unchosen. -/
private def partials : Nat → Point → List (List Point)
  | 0,_ => [[]]
  | n+1,p => (choices (n+9) p).flatMap fun q => (partials n q).map fun ys => q::ys

def openings := partials 34 E
def endings := routes 9 (atE (-54) (-42))

private theorem factor {k : Nat} (top : i+k = 34) (start : p ∈ road i) :
    routes (k+9) p = (partials k p).flatMap fun a => endings.map fun b => a ++ b := by
  induction k generalizing i p with
  | zero =>
    have eq : i = 34 := by omega
    subst i
    change p ∈ [atE (-54) (-42)] at start
    rw [List.mem_singleton] at start
    subst p
    change endings = [[]].flatMap fun a => endings.map fun b => a ++ b
    simp
  | succ k ih =>
    rw [Nat.succ_add,routes,partials,List.flatMap_assoc]
    apply congrArg List.flatten
    apply List.map_congr_left
    intro q hq
    have seen : q ∈ road (43-(k+9)) := (List.mem_filter.mp hq).1
    rw [show 43-(k+9) = i+1 by omega] at seen
    rw [ih (by omega) seen,List.map_flatMap,List.flatMap_map]
    simp only [List.map_map,Function.comp_def,List.cons_append]

/-- Exactly the product, with no endpoint repeated at the join.
    An opening ends on the halo boundary. An ending begins with
    the first point outside. -/
theorem product :
    shortest = openings.flatMap (fun a => endings.map fun b => a ++ b) ∧
    openings.Nodup ∧ openings.length = 120 ∧ endings.Nodup ∧ endings.length = 6 ∧
    (∀ a ∈ openings, a.length = 34 ∧ a.getLast? = some (atE (-54) (-42))) ∧
    (∀ b ∈ endings, b.length = 9 ∧ b.head? = some (atE (-59) (-39))) := by
  have eq : shortest = openings.flatMap (fun a => endings.map fun b => a ++ b) :=
    factor (i := 0) (k := 34) (by decide) (by decide)
  refine ⟨eq,?_,by decide +kernel,by decide +kernel,by decide +kernel,
    by decide +kernel,by decide +kernel⟩
  have nd := count.1
  rw [eq] at nd
  apply (List.pairwise_flatMap.mp nd).2.imp
  intro a b disjoint same
  subst b
  have nonempty : endings ≠ [] := by decide +kernel
  have y := List.head_mem nonempty
  have seen : a ++ endings.head nonempty ∈ endings.map (fun z => a ++ z) :=
    List.mem_map.mpr ⟨_,y,rfl⟩
  exact disjoint _ seen _ seen rfl

/-! ## The smallest margin for each individual shortest walk -/

def Fits (m : Nat) (xs : List Point) : Prop :=
  ∀ p ∈ E::xs, Grid.Halo 256 m 14015 93839 p.1.toNat p.2.toNat

private instance (m : Nat) (xs : List Point) : Decidable (Fits m xs) := by
  unfold Fits Grid.Halo Grid.WideBand
  infer_instance

private theorem min_iff (a : Int) :
    a ≤ leftmost xs ↔ ∀ z ∈ E::xs, a ≤ z.1 := by
  induction xs with
  | nil => simp [leftmost]
  | cons p ps ih =>
    simp only [leftmost,Int.le_min,ih,List.forall_mem_cons]
    exact ⟨fun h => ⟨h.2.1,h.1,h.2.2⟩,fun h => ⟨h.2.1,h.1,h.2.2⟩⟩

theorem clearance (mem : xs ∈ shortest) :
    12 ≤ beyond xs ∧ beyond xs ≤ 13 ∧ ∀ m : Nat, Fits m xs ↔ beyond xs + 5 ≤ m := by
  have area : ∀ u ∈ used, E.1-67 ≤ u.1 ∧ u.1 ≤ E.1+212 ∧
      E.2-221 ≤ u.2 ∧ u.2 ≤ E.2+45 := by decide +kernel
  have crop (u : Point) (h : u ∈ E::xs) :=
    area u ((occurrences.2.2 u).mpr ⟨xs,mem,h⟩)
  have low := required (complete.mp mem).1
  have left : E.1-67 ≤ leftmost xs := (min_iff _).mpr fun u h => (crop u h).1
  refine ⟨low,by unfold beyond; omega,?_⟩
  intro m
  have target : beyond xs + 5 ≤ m ↔ E.1-49-m ≤ leftmost xs := by unfold beyond; omega
  rw [target,min_iff]
  constructor
  · intro fits x h
    have xlo := (fits x h).1.1
    have range := crop x h
    dsimp [E] at range ⊢
    omega
  · intro good x h
    have bound := good x h
    have range := crop x h
    have room : 17 ≤ m := by
      have common := (min_iff _).mpr good
      omega
    dsimp [E] at range bound
    unfold Grid.Halo Grid.WideBand
    omega

theorem margins :
    (shortest.filter fun xs => decide (Fits 17 xs)).length = 480 ∧
    (shortest.filter fun xs => decide (¬ Fits 17 xs ∧ Fits 18 xs)).length = 240 ∧
    (∀ xs ∈ shortest, Fits 18 xs) := by
  have at17 : (shortest.filter fun xs => decide (Fits 17 xs)) =
      shortest.filter fun xs => decide (beyond xs = 12) := by
    apply List.filter_congr
    intro ys mem
    obtain ⟨lo,_,rule⟩ := clearance mem
    simp only [decide_eq_decide,rule]
    omega
  have at18 : (shortest.filter fun xs => decide (¬ Fits 17 xs ∧ Fits 18 xs)) =
      shortest.filter fun xs => decide (beyond xs = 13) := by
    apply List.filter_congr
    intro ys mem
    obtain ⟨_,_,rule⟩ := clearance mem
    simp only [decide_eq_decide,rule]
    omega
  rw [at17,at18]
  refine ⟨depths.1,depths.2,?_⟩
  intro ys mem
  obtain ⟨_,hi,rule⟩ := clearance mem
  exact (rule 18).mpr (by omega)

/-! ## How many different landings need testing?

Draw the 108 possible offsets as bits in a rectangle, with 160 bits
per row. Shift the same pattern to each site that can be reached in
at most 42 steps. A bitwise union counts overlapping tests once.
The lemma box checks that the coordinates fit, so a bit cannot wrap
around into another row.
-/

def expanded := (List.range 43).flatMap front

private def base (p : Point) : Nat :=
  (p.1-E.1+95).toNat + 160 * (p.2-E.2+95).toNat

private def slot (d : Point) : Nat :=
  (d.1+5).toNat + 160 * (d.2+5).toNat

private def stamp : Nat := deltas.foldr (fun d mask => 2 ^ slot d ||| mask) 0

private def diagram : List Point → Nat
  | [] => 0
  | p::ps => (stamp <<< base p) ||| diagram ps

private def unroll (j : Nat) : Point :=
  (E.1 - 100 + ↑(j % 160), E.2 - 100 + ↑(j / 160))

/-- Decode each marked bit once. -/
def probes : List Point :=
  ((List.range 17600).filter (diagram expanded).testBit).map unroll

set_option maxRecDepth 50000 in
theorem probes_count : probes.length = 7031 := by
  rw [probes,List.length_map]
  decide +kernel

private theorem stamped :
    stamp.testBit j = true ↔ ∃ d ∈ deltas, slot d = j := by
  unfold stamp
  generalize deltas = ds
  induction ds with
  | nil => simp
  | cons d ds ih => simp [Nat.testBit_or,Nat.testBit_two_pow,ih]

private theorem lit {xs : List Point} :
    (diagram xs).testBit j = true ↔
      ∃ p ∈ xs, ∃ d ∈ deltas, base p + slot d = j := by
  induction xs with
  | nil => simp [diagram]
  | cons p ps ih =>
    rw [diagram,Nat.testBit_or,Nat.testBit_shiftLeft,Bool.or_eq_true,Bool.and_eq_true,
      decide_eq_true_eq,stamped,ih]
    constructor
    · rintro (⟨_,d,hd,eq⟩ | ⟨q,hq,w⟩)
      · exact ⟨p,List.mem_cons_self,d,hd,by omega⟩
      · exact ⟨q,List.mem_cons_of_mem _ hq,w⟩
    · rintro ⟨q,hq,d,hd,eq⟩
      rcases List.mem_cons.mp hq with rfl | later
      · exact .inl ⟨by omega,d,hd,by omega⟩
      · exact .inr ⟨q,later,d,hd,eq⟩

private theorem box (a : p ∈ expanded) (h : d ∈ deltas) :
    base p + slot d < 17600 ∧ unroll (base p + slot d) = Local.move p d := by
  have small : ∀ z ∈ expanded, E.1-92 ≤ z.1 ∧ z.1 ≤ E.1+37 ∧
      E.2-90 ≤ z.2 ∧ z.2 ≤ E.2 := by decide +kernel
  have short : ∀ z ∈ deltas, -5 ≤ z.1 ∧ z.1 ≤ 5 ∧ -5 ≤ z.2 ∧ z.2 ≤ 5 := by decide +kernel
  have := small p a
  have := short d h
  unfold base slot unroll Local.move
  exact ⟨by omega,Prod.ext (by dsimp; omega) (by dsimp; omega)⟩

theorem probes_distinct : probes.Nodup := by
  apply List.pairwise_map.mpr
  have nd : ((List.range 17600).filter (diagram expanded).testBit).Nodup :=
    List.nodup_range.sublist List.filter_sublist
  apply nd.imp
  intro a b ne eq
  have hx := congrArg Prod.fst eq
  have hy := congrArg Prod.snd eq
  dsimp [unroll] at hx hy
  omega

/-- A nonzero displacement of squared length at most 34 from a
    prime reached before the final round. -/
def Candidate (q : Point) : Prop :=
  ∃ p, Within 42 p ∧ p ≠ q ∧ distSq p q ≤ 34

private theorem centres : p ∈ expanded ↔ Within 42 p := within_iff (by decide)

theorem probes_exact : q ∈ probes ↔ Candidate q := by
  rw [probes,List.mem_map]
  constructor
  · rintro ⟨j,seen,rfl⟩
    obtain ⟨p,hp,d,hd,rfl⟩ := lit.mp (List.mem_filter.mp seen).2
    rw [(box hp hd).2]
    have valid := of_decide_eq_true (List.mem_filter.mp hd).2
    refine ⟨p,centres.mp hp,?_,?_⟩
    · intro same
      have e := Local.offset_move p d
      rw [← same] at e
      exact valid.1 (e.symm.trans (by simp [Local.offset]))
    · rw [← Local.offset_norm,Local.offset_move]
      exact valid.2
  · rintro ⟨p,near,ne,small⟩
    have hp := centres.mpr near
    have hd := offset_mem ne small
    have chosen := box hp hd
    exact ⟨_,List.mem_filter.mpr ⟨List.mem_range.mpr chosen.1,
      lit.mpr ⟨p,hp,_,hd,rfl⟩⟩,chosen.2.trans (Local.move_offset p q)⟩

/-- Exactly the 261 sites in found survive among the 7,031 tested. -/
theorem prime_candidates : q ∈ found ↔ Candidate q ∧ GPrime q := by
  rw [found_exact.2.2]
  constructor
  · rintro ⟨i,low,path⟩
    cases path with
    | start =>
      exact ⟨⟨atE 1 (-3),⟨1,by decide,landed (by decide) (by decide)⟩,by decide,by decide⟩,
        (front_prime (i := 0) (by decide) (by decide)).1.1⟩
    | step prior e => exact ⟨⟨_,⟨_,by omega,prior⟩,e.2.2⟩,e.2.1⟩
  · rintro ⟨⟨p,⟨i,lo,path⟩,edge⟩,prime⟩
    obtain ⟨j,b,hp⟩ := visited (by omega) path
    exact ⟨i+1,by omega,path.step ⟨(front_prime (by omega) hp).1.1,prime,edge⟩⟩

end TileOp.Detour
