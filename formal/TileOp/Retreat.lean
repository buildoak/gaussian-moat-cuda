import TileOp.Detour

/-!
# How often must I jump inwards to get to E?

Allow arbitrary walks in the full plane. The price of a jump is one
if it takes me strictly closer to the origin and zero otherwise.
Price the 261 primes within 43 jumps of E. A price must not rise by
more than the price of a jump when I read my walk backwards. The
last layer lets us extend this local inequality to the entire plane.

There is also a small set with only one way out. On a simple route
back in, five consecutive inward jumps are forced.
-/

namespace TileOp.Detour.Retreat
open Radial

set_option Elab.async false
set_option maxRecDepth 4096

variable {p q r : Point} {i j n : Nat} {xs : List Point}

/-- The endpoint is E. The list contains the destination of each jump. -/
def Arrives : Point → List Point → Prop
  | p,[] => p = E
  | p,q::xs => Edge GPrime 34 p q ∧ Arrives q xs

def toll (p q : Point) : Nat := if normSq q < normSq p then 1 else 0

def inward : Point → List Point → Nat
  | _,[] => 0
  | p,q::xs => toll p q + inward q xs

/-! ## Checking the prices at every exit -/

/-- One number per prime in `front i` in that order. We only need
    the inequalities. The prices need not be chosen optimally. -/
private def prices : Nat → List Nat
  | 0 => [0]
  | 1 => [0, 0]
  | 2 => [0]
  | 3 => [0]
  | 4 => [0]
  | 5 => [1, 0]
  | 6 => [1, 0, 0]
  | 7 => [2, 0, 0]
  | 8 => [2, 2, 0, 0, 1]
  | 9 => [2, 0, 2]
  | 10 => [1, 3, 0, 2, 3]
  | 11 => [0, 4, 2, 4, 1, 1, 3, 0]
  | 12 => [0, 0, 0, 5, 5, 5, 5, 0]
  | 13 => [0, 0, 0, 0, 6, 6, 5, 5, 6]
  | 14 => [0, 0, 0, 0, 0, 6, 5, 5, 7, 6]
  | 15 => [0, 0, 0, 0, 0, 1, 7, 6, 7]
  | 16 => [1, 1, 0, 1, 6, 7, 7, 8]
  | 17 => [2, 2, 0, 1, 2, 6]
  | 18 => [3, 3, 0, 0, 0, 1]
  | 19 => [4, 4, 0, 0, 0, 0]
  | 20 => [4, 4, 5, 5, 5, 1, 0, 0]
  | 21 => [4, 6, 6, 6, 2, 2]
  | 22 => [7, 7, 3, 7, 2]
  | 23 => [8, 3, 3, 2, 4, 4]
  | 24 => [8, 9, 3, 3, 2, 5]
  | 25 => [4, 8, 8, 2]
  | 26 => [5, 2, 2, 2, 2, 2]
  | 27 => [3, 6, 2, 2]
  | 28 => [7, 2, 2, 3]
  | 29 => [8, 8, 8, 8, 2, 3, 4]
  | 30 => [8, 8, 8, 8, 9, 9, 9, 2, 2, 3, 4, 5, 5]
  | 31 => [8, 8, 9, 8, 2, 2, 2, 2, 2, 3, 5]
  | 32 => [9, 5]
  | 33 => [9, 10, 5]
  | 34 => [10, 10, 9, 5]
  | 35 => [11, 10, 10]
  | 36 => [12, 11, 10, 11, 10, 12]
  | 37 => [12, 12, 13, 10, 11, 10]
  | 38 => [11, 13, 11, 12, 11, 10]
  | 39 => [13, 11, 12, 10]
  | 40 => [11, 11, 14, 12, 12, 13, 11, 10, 10, 11]
  | 41 => [15, 13, 11, 11, 10, 10, 10, 10, 10, 10]
  | 42 => [15, 16, 15, 13, 16, 14, 16, 16, 10, 10, 10, 10]
  | 43 => [16, 17, 16, 17, 14, 17, 17, 15, 17, 17, 10, 10, 10, 10, 10, 10, 11, 11]
  | _ => []

private def price (i : Nat) (p : Point) : Nat :=
  (((front i).zip (prices i)).lookup p).getD 0

private def outside (p : Point) : Nat := if normSq p < normSq Z then 10 else 11

private theorem lengths : ∀ i : Fin 44, (prices i.val).length = (front i.val).length :=
  by decide +kernel

private theorem rim : ∀ p ∈ front 43, outside p ≤ price 43 p := by decide +kernel

private def Good (i : Nat) : Prop :=
  ∀ p ∈ front i, ∀ j ∈ [i-1,i,i+1], ∀ q ∈ front j,
    distSq p q ≤ 34 → price j q ≤ price i p + toll q p

private instance (i : Nat) : Decidable (Good i) := by unfold Good; infer_instance

-- Split the finite check to bound peak kernel memory.
private theorem first : ∀ i : Fin 15, Good i.val := by decide +kernel
private theorem middle : ∀ i : Fin 14, Good (i.val + 15) := by decide +kernel
private theorem last : ∀ i : Fin 14, Good (i.val + 29) := by decide +kernel

private theorem check_step (i : Fin 43) : Good i.val := by
  by_cases lo : i.val < 15
  · exact first ⟨i.val,lo⟩
  by_cases mid : i.val < 29
  · have ok : Good (i.val-15+15) := middle ⟨i.val-15,by omega⟩
    rwa [Nat.sub_add_cancel (by omega)] at ok
  · have ok : Good (i.val-29+29) := last ⟨i.val-29,by omega⟩
    rwa [Nat.sub_add_cancel (by omega)] at ok

/-- Outside the table, use ten below the radius of Z and eleven
    elsewhere. Passing this threshold on the way out costs one. -/
private theorem outside_step (p q : Point) :
    outside q ≤ outside p + toll q p := by
  unfold outside toll
  split <;> split <;> split <;> omega

/-- Allow the exterior price everywhere. If it has not been paid
    we must know which row of the local table we are on. -/
private def Paid (p : Point) (n : Nat) : Prop :=
  outside p ≤ n ∨ ∃ i, i < 43 ∧ p ∈ front i ∧ price i p ≤ n

private theorem backwards (paid : Paid p n) (edge : Edge GPrime 34 q p) :
    Paid q (toll q p + n) := by
  rcases paid with full | ⟨i,lt,atP,budget⟩
  · left
    have := outside_step p q
    omega
  have next := (neighbours lt atP (edge_symm _ _ _ _ edge)).1
  have someRow : ∃ j ∈ [i-1,i,i+1], q ∈ front j := by
    rcases next with prev | now | later
    · exact ⟨i-1,by simp,prev⟩
    · exact ⟨i,by simp,now⟩
    · exact ⟨i+1,by simp,later⟩
  obtain ⟨j,row,h⟩ := someRow
  have bill := check_step ⟨i,lt⟩ p atP j row q h (edge_symm _ _ _ _ edge).2.2.2
  change price j q ≤ price i p + toll q p at bill
  by_cases inside : j < 43
  · exact Or.inr ⟨j,inside,h,by omega⟩
  have endRow : j = 43 := by
    simp at row
    omega
  subst j
  have := rim q h
  left
  omega

private theorem account (walk : Arrives p xs) : Paid p (inward p xs) := by
  induction xs generalizing p with
  | nil =>
    change p = E at walk
    subst p
    exact Or.inr ⟨0,by decide,by decide,by decide⟩
  | cons q xs ih =>
    rw [Arrives] at walk
    exact backwards (ih walk.2) walk.1

private theorem due (walk : Arrives p xs) (far : ∀ i : Fin 43, p ∉ front i.val) :
    outside p ≤ inward p xs := by
  rcases account walk with bill | ⟨i,lt,h,_⟩
  · exact bill
  · exact False.elim (far ⟨i,lt⟩ h)

theorem eleven (walk : Arrives Z xs) : 11 ≤ inward Z xs :=
  due walk (by decide +kernel)

theorem ten (walk : Arrives (1,1) xs) : 10 ≤ inward (1,1) xs :=
  due walk (by decide +kernel)

/-- The six points in the last layer priced at ten all fall short of
    Z in squared norm. The closest misses by exactly 523512876. -/
private theorem six :
    let cheap := (front 43).filter fun p => price 43 p == 10
    (front 43).length = 18 ∧ cheap.length = 6 ∧
      (∀ p ∈ cheap, normSq p + 523512876 ≤ normSq Z) ∧
      ∃ p ∈ cheap, normSq p + 523512876 = normSq Z := by
  decide +kernel

/-! ## Checking all shortest walks

Read a list from `Detour.shortest` backwards. The first point of
the result is Z and the last is E. -/

def home (xs : List Point) := (E::xs).reverse.tail

private theorem turn (walk : Goes p xs) {ys : List Point} (rest : Arrives p ys) :
    ∃ us, (p::xs).reverse = Z::us ∧ Arrives Z (us ++ ys) := by
  induction xs generalizing p ys with
  | nil =>
    change p = Z at walk
    subst p
    exact ⟨[],rfl,rest⟩
  | cons q xs ih =>
    rw [Goes] at walk
    obtain ⟨us,rev,good⟩ := ih walk.2
      (show Arrives q (p::ys) from ⟨edge_symm _ _ _ _ walk.1,rest⟩)
    refine ⟨us++[p],?_,?_⟩
    · rw [List.reverse_cons,rev,List.cons_append]
    · simpa using good

theorem returning (walk : Goes E xs) : (E::xs).reverse = Z::home xs ∧ Arrives Z (home xs) := by
  obtain ⟨us,rev,good⟩ := turn walk (show Arrives E [] from rfl)
  simp only [home,rev,List.tail_cons]
  exact ⟨True.intro,by simpa using good⟩


private theorem turn_back (walk : Arrives p xs) {ys : List Point} (rest : Goes p ys) :
    ∃ us, (p::xs).reverse = E::us ∧ Goes E (us ++ ys) := by
  induction xs generalizing p ys with
  | nil =>
    change p = E at walk
    subst p
    exact ⟨[],rfl,rest⟩
  | cons q xs ih =>
    rw [Arrives] at walk
    obtain ⟨us,rev,good⟩ := ih walk.2
      (show Goes q (p::ys) from ⟨edge_symm _ _ _ _ walk.1,rest⟩)
    refine ⟨us++[p],?_,?_⟩
    · rw [List.reverse_cons,rev,List.cons_append]
    · simpa using good

private theorem fromZ (walk : Arrives Z xs) :
    ∃ us, home us = xs ∧ Goes E us ∧ us.length = xs.length := by
  obtain ⟨us,rev,good⟩ := turn_back walk (show Goes Z [] from rfl)
  refine ⟨us,?_,by simpa using good,?_⟩
  · simp [home,← rev]
  · have len := congrArg List.length rev
    simpa using len.symm

theorem least (walk : Arrives Z xs) : 43 ≤ xs.length := by
  obtain ⟨ys,_,go,len⟩ := fromZ walk
  exact len ▸ lower go

def returningWalks := shortest.map home

theorem returning_iff : xs ∈ returningWalks ↔ Arrives Z xs ∧ xs.length = 43 := by
  rw [returningWalks,List.mem_map]
  constructor
  · rintro ⟨ys,mem,rfl⟩
    obtain ⟨go,len⟩ := complete.mp mem
    obtain ⟨rev,good⟩ := returning go
    have h := congrArg List.length rev
    exact ⟨good,by simpa [len] using h.symm⟩
  · rintro ⟨walk,len⟩
    obtain ⟨ys,eq,go,n⟩ := fromZ walk
    exact ⟨ys,complete.mpr ⟨go,n.trans len⟩,eq⟩

theorem distinct : returningWalks.Nodup ∧ returningWalks.length = 720 := by
  refine ⟨?_,by simp [returningWalks,count.2]⟩
  unfold returningWalks
  apply List.pairwise_map.mpr
  apply count.1.imp_of_mem
  intro as bs ha hb ne eq
  have same := (returning (complete.mp ha).1).1.trans
    ((congrArg (List.cons Z) eq).trans (returning (complete.mp hb).1).1.symm)
  exact ne (List.cons.inj (List.reverse_inj.mp same)).2

def shortestBills := returningWalks.map (inward Z)

theorem distribution : shortestBills.count 11 = 135 ∧ shortestBills.count 12 = 315 ∧
    shortestBills.count 13 = 225 ∧ shortestBills.count 14 = 45 :=
  ⟨by decide +kernel,by decide +kernel,by decide +kernel,by decide +kernel⟩

def witness : List Point := [
    atE (-52) (-58), atE (-57) (-55), atE (-60) (-54), atE (-64) (-52),
    atE (-66) (-48), atE (-67) (-45), atE (-62) (-42), atE (-59) (-39),
    atE (-54) (-42), atE (-52) (-38), atE (-50) (-34), atE (-46) (-38),
    atE (-44) (-38), atE (-39) (-37), atE (-34) (-38), atE (-32) (-42),
    atE (-34) (-46), atE (-32) (-48), atE (-28) (-50), atE (-24) (-48),
    atE (-20) (-46), atE (-15) (-49), atE (-11) (-53), atE (-7) (-57),
    atE (-5) (-55), atE (-1) (-55), atE 1 (-51), atE (-3) (-49),
    atE (-4) (-44), atE 0 (-40), atE 1 (-37), atE 6 (-34),
    atE 11 (-31), atE 6 (-28), atE 3 (-27), atE (-1) (-25),
    atE (-3) (-21), atE (-4) (-16), atE (-6) (-12), atE (-3) (-9),
    atE (-1) (-7), atE 1 (-3), atE 0 0]

/-- Longest run of strictly inward steps on this route, counting a
    preceding run of length k. -/
def streak : Nat → Point → List Point → Nat
  | k,_,[] => k
  | k,p,q::xs =>
      if normSq q < normSq p then streak (k+1) q xs else max k (streak 0 q xs)

theorem attained : Arrives Z witness ∧ witness.length = 43 ∧ inward Z witness = 11 ∧
    (Z::witness).Nodup ∧ streak 0 Z witness = 5 :=
  ⟨(returning_iff.mp (by decide +kernel)).1,by decide +kernel,
    by decide +kernel,by decide +kernel,by decide +kernel⟩

def shortestStreaks := returningWalks.map (streak 0 Z)

theorem streak_distribution : shortestStreaks.count 5 = 432 ∧ shortestStreaks.count 6 = 144 ∧
    shortestStreaks.count 7 = 144 :=
  ⟨by decide +kernel,by decide +kernel,by decide +kernel⟩

theorem cheapest : ∀ xs ∈ returningWalks, inward Z xs = 11 → streak 0 Z xs = 5 :=
  by decide +kernel

/-! ## A single way into 164 primes -/

def A := atE (-34) (-38)
def B := atE (-32) (-42)
def C := atE (-34) (-46)
def D := atE (-32) (-48)
def F := atE (-28) (-50)
def entries := [atE (-39) (-37),atE (-38) (-34),atE (-34) (-36),atE (-34) (-34)]

/-- The side containing E. In layers 28 to 34 the horizontal
    coordinate suffices to choose the right part of the layer. -/
private def keep (i : Nat) (p : Point) : Bool :=
  decide (i < 28 ∨ i ≤ 34 ∧ E.1-28 < p.1)

def enclosure := (List.range 35).flatMap fun i => (front i).filter (keep i)

private theorem membership : p ∈ enclosure ↔
    ∃ i, i < 35 ∧ p ∈ front i ∧ keep i p = true := by
  simp only [enclosure,List.mem_flatMap,List.mem_range,List.mem_filter]

theorem size : enclosure.Nodup ∧ enclosure.length = 164 ∧ E ∈ enclosure ∧
    A ∉ enclosure ∧ B ∈ enclosure ∧ C ∈ enclosure ∧ F ∈ enclosure := by
  have different : (enclosure.map fun p => (normSq p).toNat).Nodup := by decide +kernel
  exact ⟨(List.pairwise_map.mp different).imp
    (fun ne eq => ne (congrArg (fun p => (normSq p).toNat) eq)),by decide +kernel⟩

private theorem boundary :
    ∀ i : Fin 35, ∀ q ∈ front i.val,
      ∀ j ∈ [i.val-1,i.val,i.val+1], ∀ p ∈ front j, distSq q p ≤ 34 → keep i.val q = true →
        (j < 35 ∧ keep j p = true) ∨ (q = B ∧ p = A) := by
  decide +kernel

theorem one_way (hp : p ∉ enclosure) (hq : q ∈ enclosure) (jump : Edge GPrime 34 p q) :
    p = A ∧ q = B := by
  obtain ⟨i,lt,mem,good⟩ := membership.mp hq
  have rev := edge_symm _ _ _ _ jump
  have step := boundary ⟨i,lt⟩ q mem
  have someRow : ∃ j ∈ [i-1,i,i+1], p ∈ front j := by
    rcases (neighbours (by omega) mem rev).1 with a | b | c
    · exact ⟨_,by simp,a⟩
    · exact ⟨_,by simp,b⟩
    · exact ⟨_,by simp,c⟩
  obtain ⟨j,row,h⟩ := someRow
  rcases step j row p h rev.2.2.2 good with inside | pair
  · exact False.elim (hp (membership.mpr ⟨j,inside.1,h,inside.2⟩))
  · exact pair.symm

private theorem only {exits : List Point} (lt : i < 43) (mem : p ∈ front i)
    (checked : ∀ q ∈ front (i-1) ++ front i ++ front (i+1),
      p ≠ q → distSq p q ≤ 34 → q ∈ exits)
    (jump : Edge GPrime 34 p q) : q ∈ exits := by
  refine checked q ?_ jump.2.2.1 jump.2.2.2
  simp only [List.mem_append,or_assoc]
  exact (neighbours lt mem jump).1

private theorem viaA (jump : Edge GPrime 34 A q) : q = B ∨ q ∈ entries :=
  List.mem_cons.mp (only (exits := B::entries) (i := 28) (by decide) (by decide +kernel)
    (by decide +kernel) jump)

private theorem viaB (jump : Edge GPrime 34 B q) : q = A ∨ q = C := by
  simpa only [List.mem_cons,List.not_mem_nil,or_false] using
    only (exits := [A,C]) (i := 27) (by decide) (by decide +kernel) (by decide +kernel) jump

private theorem viaC (jump : Edge GPrime 34 C q) : q = B ∨ q = D := by
  simpa only [List.mem_cons,List.not_mem_nil,or_false] using
    only (exits := [B,D]) (i := 26) (by decide) (by decide +kernel) (by decide +kernel) jump

private theorem viaD (jump : Edge GPrime 34 D q) : q = C ∨ q = F := by
  simpa only [List.mem_cons,List.not_mem_nil,or_false] using
    only (exits := [C,F]) (i := 25) (by decide) (by decide +kernel) (by decide +kernel) jump

/-- Shrink the enclosure by B. Its only possible entrance is now
    from B to C. -/
private def Core (p : Point) : Prop := p ∈ enclosure ∧ p ≠ B

private theorem port (out : ¬ Core p) (inside : Core q) (jump : Edge GPrime 34 p q) :
    p = B ∧ q = C := by
  have eq : p = B := by
    by_cases mem : p ∈ enclosure
    · exact Decidable.byContradiction (fun h => out ⟨mem,h⟩)
    · exact False.elim (inside.2 (one_way mem inside.1 jump).2)
  subst p
  exact ⟨rfl,(viaB jump).resolve_left (fun h => size.2.2.2.1 (h ▸ inside.1))⟩

/-- Deleting A leaves exactly these 164 primes in E's component. -/
theorem after_deletion : p ∈ enclosure ↔ Reach (Edge (fun q => GPrime q ∧ q ≠ A) 34) E p := by
  have earlier : ∀ i : Fin 34, ∀ p ∈ front (i.val+1), keep (i.val+1) p = true →
      ∃ q ∈ front i.val, keep i.val q = true ∧ q ≠ p ∧ distSq q p ≤ 34 :=
    by decide +kernel
  have good {i : Nat} {p : Point} (lt : i < 35) (mem : p ∈ front i) (ok : keep i p = true) :
      GPrime p ∧ p ≠ A :=
    ⟨(front_prime (by omega) mem).1.1,fun eq =>
      size.2.2.2.1 (eq ▸ membership.mpr ⟨i,lt,mem,ok⟩)⟩
  constructor
  · intro h
    obtain ⟨i,lt,mem,ok⟩ := membership.mp h
    clear h
    induction i generalizing p with
    | zero =>
      change p ∈ [E] at mem
      rw [List.mem_singleton] at mem
      rw [mem]
      exact .refl
    | succ i ih =>
      obtain ⟨q,old,valid,step⟩ := earlier ⟨i,by omega⟩ p mem ok
      exact (ih (by omega) old valid).step ⟨good (by omega) old valid,good lt mem ok,step⟩
  · intro path
    induction path with
    | refl => exact size.2.2.1
    | @step u v _ jump ih =>
      have edge : Edge GPrime 34 u v := ⟨jump.1.1,jump.2.1.1,jump.2.2⟩
      exact Decidable.byContradiction fun no =>
        jump.2.1.2 (one_way no ih (edge_symm _ _ _ _ edge)).1

/-- Read back from the first entrance to the core. There is no
    simplicity assumption yet. A return to B may interrupt the
    longer descent. -/
private theorem enter (walk : Arrives p xs) (out : ¬ Core p) :
    ∃ ys, Arrives C ys ∧ (
      (p = B ∧ xs = C::ys) ∨
      (p = A ∧ xs = B::C::ys) ∨
      ∃ u ∈ B::entries, ∃ pre, p::xs = pre ++ u::A::B::C::ys) := by
  induction xs generalizing p with
  | nil =>
    change p = E at walk
    subst p
    exact False.elim (out ⟨size.2.2.1,by decide⟩)
  | cons q xs ih =>
    rw [Arrives] at walk
    by_cases inside : Core q
    · have eq := port out inside walk.1
      obtain ⟨rfl,rfl⟩ := eq
      exact ⟨xs,walk.2,.inl ⟨rfl,rfl⟩⟩
    obtain ⟨ys,rest,next⟩ := ih walk.2 inside
    refine ⟨ys,rest,?_⟩
    rcases next with ⟨rfl,rfl⟩ | ⟨rfl,rfl⟩ | ⟨u,mem,pre,eq⟩
    · have ne : p ≠ C := by
        intro h
        subst p
        exact out ⟨size.2.2.2.2.2.1,by decide⟩
      exact .inr (.inl ⟨(viaB (edge_symm _ _ _ _ walk.1)).resolve_right ne,rfl⟩)
    · exact .inr (.inr ⟨p,List.mem_cons.mpr (viaA (edge_symm _ _ _ _ walk.1)),[],rfl⟩)
    · exact .inr (.inr ⟨u,mem,p::pre,congrArg (List.cons p) eq⟩)

private theorem chain (walk : Arrives p xs) (out : p ∉ enclosure) (start : p ≠ A) :
    ∃ u ∈ B::entries, ∃ pre ys, p::xs = pre ++ u::A::B::C::ys ∧ Arrives C ys := by
  obtain ⟨ys,rest,next⟩ := enter walk (fun h => out h.1)
  have ne : p ≠ B := fun h => out (h.symm ▸ size.2.2.2.2.1)
  obtain ⟨u,mem,pre,eq⟩ := (next.resolve_left (fun h => ne h.1)).resolve_left (fun h => start h.1)
  exact ⟨u,mem,pre,ys,eq,rest⟩

theorem pair (walk : Arrives p xs) (out : p ∉ enclosure) (start : p ≠ A) :
    [A,B,C] <:+: (p::xs) ∧ normSq A > normSq B ∧ normSq B > normSq C := by
  obtain ⟨u,_,pre,ys,eq,_⟩ := chain walk out start
  exact ⟨⟨pre++[u],ys,by simp [eq]⟩,by decide +kernel⟩

private theorem forced (rest : Arrives C xs) (nd : (B::C::xs).Nodup) :
    ∃ ys, xs = D::F::ys := by
  cases xs with
  | nil => exact False.elim ((by decide : C ≠ E) rest)
  | cons t xs =>
    rw [Arrives] at rest
    have diff : t ≠ B := by
      intro eq
      exact (List.nodup_cons.mp nd).1 (by simp [eq])
    have eq := (viaC rest.1).resolve_left diff
    subst t
    cases xs with
    | nil => exact False.elim ((by decide : D ≠ E) rest.2)
    | cons t ys =>
      have no : t ≠ C := by
        intro eq
        exact (List.nodup_cons.mp (List.nodup_cons.mp nd).2).1 (by simp [eq])
      have more : Arrives D (t::ys) := rest.2
      rw [Arrives] at more
      obtain rfl := (viaD more.1).resolve_left no
      exact ⟨ys,rfl⟩

/-- The net loss in radius is greater than 1123/100. Multiply
    radii by 100 before taking squares. -/
theorem drops : ∀ u ∈ entries, normSq F < normSq D ∧ normSq D < normSq C ∧
    normSq C < normSq B ∧ normSq B < normSq A ∧ normSq A < normSq u ∧
    ¬ SqrtSumLE (10000 * normSq u) (10000 * normSq F) (1123^2) := by
  decide +kernel

theorem five (walk : Arrives p xs) (out : p ∉ enclosure) (start : p ≠ A)
    (simple : (p::xs).Nodup) :
    ∃ u ∈ entries, [u,A,B,C,D,F] <:+: p::xs := by
  obtain ⟨u,mem,pre,ys,eq,rest⟩ := chain walk out start
  rw [eq] at simple
  have nd := (List.nodup_append.mp simple).2.1
  have inList : u ∈ entries := (List.mem_cons.mp mem).resolve_left (by
    intro same
    exact (List.nodup_cons.mp nd).1 (by simp [same]))
  obtain ⟨zs,rfl⟩ := forced rest (List.nodup_cons.mp (List.nodup_cons.mp nd).2).2
  exact ⟨u,inList,pre,zs,by simp [eq]⟩

theorem from_either (h : p = Z ∨ p = (1,1)) : p ∉ enclosure ∧ p ≠ A := by
  rcases h with rfl | rfl <;> decide +kernel

private theorem streak_le (p : Point) (xs : List Point) (k : Nat) :
    k ≤ streak k p xs ∧ streak 0 p xs ≤ streak k p xs := by
  suffices ∀ j, j ≤ k → k ≤ streak k p xs ∧ streak j p xs ≤ streak k p xs from
    this 0 (Nat.zero_le _)
  induction xs generalizing p k with
  | nil => intro j le; exact ⟨Nat.le_refl _,le⟩
  | cons q xs ih =>
    intro j le
    rw [streak,streak]
    split
    · have := ih q (k+1) (j+1) (by omega)
      omega
    · omega

private def longest : List Point → Nat
  | [] => 0
  | p::xs => streak 0 p xs

private theorem suffix (pre : List Point) (p : Point) (xs : List Point) :
    streak 0 p xs ≤ longest (pre ++ p::xs) := by
  induction pre with
  | nil => exact Nat.le_refl _
  | cons q pre ih =>
    apply Nat.le_trans ih
    rw [List.cons_append]
    generalize pre ++ p::xs = ys
    cases ys with
    | nil => exact Nat.zero_le _
    | cons r zs =>
      change streak 0 r zs ≤ streak 0 q (r::zs)
      rw [streak]
      split
      · exact (streak_le r zs 1).2
      · omega

theorem simple_run (walk : Arrives p xs) (h : p = Z ∨ p = (1,1))
    (nd : (p::xs).Nodup) : 5 ≤ streak 0 p xs := by
  obtain ⟨out,na⟩ := from_either h
  obtain ⟨u,entry,pre,ys,eq⟩ := five walk out na nd
  obtain ⟨f,d,c,b,a,_⟩ := drops u entry
  change 5 ≤ longest (p::xs)
  rw [← eq,List.append_assoc]
  apply Nat.le_trans _ (suffix pre u (A::B::C::D::F::ys))
  simp only [streak,a,b,c,d,f,if_true]
  exact (streak_le F ys 5).1

theorem any_run (walk : Arrives p xs) (h : p = Z ∨ p = (1,1)) :
    2 ≤ streak 0 p xs := by
  obtain ⟨out,na⟩ := from_either h
  obtain ⟨⟨pre,ys,eq⟩,a,b⟩ := pair walk out na
  change 2 ≤ longest (p::xs)
  rw [← eq,List.append_assoc]
  apply Nat.le_trans _ (suffix pre A (B::C::ys))
  simp only [streak,show normSq B < normSq A from a,show normSq C < normSq B from b,if_true]
  exact (streak_le C ys 2).1

/-- Replace each inward jump by a jump, a return and the jump again. -/
def interrupt : Point → List Point → List Point
  | _,[] => []
  | p,q::xs =>
    if normSq q < normSq p then q::p::q::interrupt q xs else q::interrupt q xs

theorem interrupt_valid (walk : Arrives p xs) : Arrives p (interrupt p xs) := by
  induction xs generalizing p with
  | nil => exact walk
  | cons q xs ih =>
    rw [Arrives] at walk
    rw [interrupt]
    split
    · exact ⟨walk.1,edge_symm _ _ _ _ walk.1,walk.1,ih walk.2⟩
    · exact ⟨walk.1,ih walk.2⟩

theorem with_repeats : Arrives Z (interrupt Z witness) ∧ (interrupt Z witness).length = 65 ∧
    inward Z (interrupt Z witness) = 22 ∧ streak 0 Z (interrupt Z witness) = 2 :=
  ⟨interrupt_valid attained.1,by decide +kernel⟩

end TileOp.Detour.Retreat
