import TileOp.Island

/-!
# How many times does folding count the island?

The narrow rectangle used for the census sits far above both diagonals.
Only reflection in the imaginary axis can give another point in this
same component. Reflection fixes an axis point, so a path to one such
point connects the two copies.

The external inputs are explicit. An upper count only needs a list
covering the local prime component. An exact count also needs every
listed point to belong to it. The isolation argument in Island.lean
is independent of this stronger enumeration.
-/

namespace TileOp.Island.Census
open Radial

variable {p q z : Point} {xs ys : List Point}

/-! ## The graph in the smaller rectangle -/

def Box (p : Point) :=
  0 ≤ p.1 ∧ p.1 ≤ 107871 ∧ 66845884 ≤ p.2 ∧ p.2 ≤ 66960022

def Site (p : Point) := Box p ∧ Oct GPrime p

def Local (p : Point) := Reach (Edge Site 36) seed p

def Full (p : Point) := Reach (Edge GPrime 36) seed p

/-- The broad-phase graph in the same small rectangle. -/
def Candidate (p : Point) := Box p ∧ Overgraph.Kept 66845884 p

theorem seed_site : Site seed := ⟨by unfold Box seed; decide,seed_prime⟩

theorem domain (box : Box p) : 37 < normSq p ∧ normSq p < 2^54 := by
  obtain ⟨x0,xhi,ylo,yhi⟩ := box
  have := sq_mono x0 xhi
  have := sq_nonneg p.1
  have := sq_mono (by decide : (0:Int) ≤ 66845884) ylo
  have := sq_mono (by omega : 0 ≤ p.2) yhi
  unfold normSq
  omega

theorem retained (hp : Site p) : Candidate p := by
  have hi := (domain hp.1).2
  have lo := sq_mono (by decide : (0:Int) ≤ 66845884) hp.1.2.2.1
  have := sq_nonneg p.1
  have ring : Ring (Oct GPrime) 66845884 200000000 p :=
    ⟨hp.2,by unfold normSq; omega,by omega⟩
  exact ⟨hp.1,(Overgraph.coverage (by decide) p ring).1⟩

/-- For the upper direction, no false negatives in the rectangle
    suffice. With an exact vertex test the converse also holds. -/
theorem included {V : Point → Prop} (keep : ∀ p, Site p → V p) (h : Local z) :
    Reach (Edge V 36) seed z :=
  h.mono fun a b e => ⟨keep a e.1,keep b e.2.1,e.2.2⟩

theorem included_candidates (h : Local z) : Reach (Edge Candidate 36) seed z :=
  included (fun _ => retained) h

theorem local_site (h : Local p) : Site p := by
  cases h with
  | refl => exact seed_site
  | step _ e => exact e.2.1

theorem full_of_local (h : Local p) : Full p := included (fun _ h => h.2.1) h

/-- Bounds alone forbid an exit in one step. On the right, the last
    included column is seven units away. At the top and bottom there
    are eight units of clearance. The folded left edge is x = 0. -/
theorem no_exit (limits : Bounds p) (nonneg : 0 ≤ q.1) (jump : distSq p q ≤ 36) :
    Box q := by
  have := bounds_of_distSq (C := 6) (by decide) (by decide) jump
  unfold Box Bounds at *
  omega

def Limited : Prop := ∀ p, Local p → Bounds p

theorem cut (limits : Limited) : Island.Cut Local := by
  refine ⟨.refl,fun h => ?_,?_⟩
  · have := (local_site h).1.2.2.1
    contradiction
  · intro p q path edge
    have land := no_exit (limits p path) edge.2.1.2.1 edge.2.2.2
    exact path.step ⟨local_site path,⟨land,edge.2.1⟩,edge.2.2⟩

theorem in_box (limits : Limited) (h : Full p) : Local (fold p) :=
  (cut limits).contains (folded_path h)

/-! ## Which copies are connected? -/

def North (p : Point) :=
  -107864 ≤ p.1 ∧ p.1 ≤ 107864 ∧ 66845892 ≤ p.2 ∧ p.2 ≤ 66960014

/-- Knowing only the folded coordinate permits eight signed
    permutations. The predecessor of a genuine jump rules out moving
    into another sector, even when a point lies on the vertical axis. -/
theorem north (limits : Limited) (h : Full p) : North p := by
  induction h with
  | refl => unfold North seed; decide
  | @step a b prior jump ih =>
    have coords := bounds_of_distSq (C := 6) (by decide) (by decide) jump.2.2.2
    have target := limits _ (in_box limits (prior.step jump))
    rw [fold_formula] at target
    unfold Bounds at target
    dsimp at target
    unfold North at *
    omega

/-- A stronger exclusion than avoiding the diagonals themselves. -/
theorem wedge (limits : Limited) (h : Full p) :
    p.1+12 < p.2 ∧ -p.1+12 < p.2 ∧ 12 < p.2 := by
  have inside := north limits h
  unfold North at inside
  omega

theorem north_copies (h : North p) : fold p = p ∨ fold p = mirror p := by
  unfold North at h
  rw [fold_formula]
  by_cases sign : 0 ≤ p.1
  · left
    apply Prod.ext <;> dsimp <;> omega
  · right
    apply Prod.ext <;> dsimp [mirror] <;> omega

theorem only_two (limits : Limited) (h : Full p) : Local p ∨ Local (mirror p) := by
  have near := in_box limits h
  rcases north_copies (north limits h) with same | opposite
  · exact .inl (same ▸ near)
  · exact .inr (opposite ▸ near)

def Touches : Prop := ∃ p, Local p ∧ p.1 = 0

/-- To reach the reflected copy, go to an axis point, then take the
    reflected path from that point to the desired site. -/
theorem reflected (axis : Touches) (path : Full p) : Full (mirror p) := by
  obtain ⟨a,reach,onAxis⟩ := axis
  have first := full_of_local reach
  have back := mirror_path ((first.symm (edge_symm _ _)).trans path)
  rw [show mirror a = a by exact Prod.ext (by simp [mirror,onAxis]) rfl] at back
  exact first.trans back

theorem full_iff (limits : Limited) (axis : Touches) :
    Full p ↔ Local p ∨ Local (mirror p) := by
  refine ⟨only_two limits,?_⟩
  rintro (same | opposite)
  · exact full_of_local same
  · simpa [mirror_twice] using reflected axis (full_of_local opposite)

/-- For each folded site, this accounts for every signed permutation
    reachable in the full plane. The two alternatives coincide on x = 0. -/
theorem orbit (limits : Limited) (axis : Touches) (here : Local p) (same : fold q = p) :
    Full q ↔ q = p ∨ q = mirror p := by
  constructor
  · intro h
    rcases north_copies (north limits h) with a | b
    · exact .inl (a.symm.trans same)
    · exact .inr (by simpa [mirror_twice] using congrArg mirror (b.symm.trans same))
  · rintro (rfl | rfl)
    · exact full_of_local here
    · exact reflected axis (full_of_local here)

/-! ## Size of an enclosing rectangle and geometric diameter -/

theorem spans (limits : Limited) (a : Full p) (b : Full q) :
    -215728 ≤ p.1-q.1 ∧ p.1-q.1 ≤ 215728 ∧
    -114122 ≤ p.2-q.2 ∧ p.2-q.2 ≤ 114122 := by
  have u := north limits a
  have v := north limits b
  unfold North at *
  omega

theorem diameter (limits : Limited) (a : Full p) (b : Full q) :
    distSq p q ≤ 59562400868 ∧ distSq p q < 244055^2 := by
  obtain ⟨l,r,d,u⟩ := spans limits a b
  have x := sq_le_of_abs_bound ⟨l,r⟩
  have y := sq_le_of_abs_bound ⟨d,u⟩
  unfold distSq
  omega

theorem opposite_sides (axis : Touches) (right : Local p) (x : p.1 = 107864) :
    Full p ∧ Full (mirror p) ∧ distSq p (mirror p) = 215728^2 := by
  have pos := full_of_local right
  refine ⟨pos,reflected axis pos,?_⟩
  simp [mirror,distSq,x]

/-! ## A path to the axis gives the reflection independently of its count -/

theorem touches_of_walk {n m : Nat} {r R : Int}
    (limits : Limited) (route : Walk.Checked 36 r R seed n xs q)
    (junction : p ∈ seed :: xs) (branch : Walk.Checked 36 r R p m ys z) (fixed : z.1 = 0) :
    Touches := by
  have tail : Reach (Edge GPrime 36) p z :=
    branch.reach.mono fun _ _ e => ⟨e.1.1.1,e.2.1.1.1,e.2.2⟩
  have path : Full z := (route.connected junction).trans tail
  exact ⟨fold z,in_box limits path,by rw [fold_formula]; dsimp; omega⟩

/-! ## Counting without repetitions

The list in an inventory is a mathematical enumeration. A program may
report its statistics without retaining the list. Coverage suffices for
an upper bound. To claim equality every listed point must also be in
the exact local component.
-/

structure Inventory (xs : List Point) : Prop where
  unique : xs.Nodup
  cover : ∀ p, Local p → p ∈ xs
  bounds : ∀ p ∈ xs, 0 ≤ p.1 ∧ Bounds p

def Exact (xs : List Point) := ∀ p ∈ xs, Local p

/-- In particular, a component in the earlier enlarged graph is a
    suitable upper inventory when computed on this smaller rectangle. -/
theorem inventory_of_candidates
    (unique : xs.Nodup) (all : ∀ p, p ∈ xs ↔ Reach (Edge Candidate 36) seed p)
    (limits : ∀ p ∈ xs, Bounds p) : Inventory xs := by
  refine ⟨unique,fun p h => (all p).mpr (included_candidates h),?_⟩
  intro p hp
  refine ⟨?_,limits p hp⟩
  cases (all p).mp hp with
  | refl => decide
  | step _ e => exact e.2.1.1.1

theorem Inventory.limited (inv : Inventory xs) : Limited :=
  fun p h => (inv.bounds p (inv.cover p h)).2

def onAxis (xs : List Point) := xs.filter fun p => decide (p.1 = 0)
def offAxis (xs : List Point) := xs.filter fun p => decide (p.1 ≠ 0)

def unfoldList (xs : List Point) := xs ++ (offAxis xs).map mirror

theorem axis_split (xs : List Point) :
    (onAxis xs).length + (offAxis xs).length = xs.length := by
  unfold onAxis offAxis
  induction xs with
  | nil => rfl
  | cons a rest ih =>
    by_cases zero : a.1 = 0 <;> simp [zero] at ih ⊢ <;> omega

theorem length (xs : List Point) :
    (unfoldList xs).length = 2*xs.length - (onAxis xs).length := by
  have := axis_split xs
  rw [unfoldList,List.length_append,List.length_map]
  omega

theorem Inventory.nodup (inv : Inventory xs) : (unfoldList xs).Nodup := by
  have positive : ∀ p ∈ offAxis xs, 0 < p.1 := by
    intro p hp
    obtain ⟨old,nonzero⟩ := List.mem_filter.mp hp
    have ne : p.1 ≠ 0 := of_decide_eq_true nonzero
    have := (inv.bounds _ old).1
    omega
  have kept : (offAxis xs).Nodup := List.Pairwise.filter _ inv.unique
  have mirrored : ((offAxis xs).map mirror).Nodup := by
    unfold List.Nodup
    rw [List.pairwise_map]
    apply List.Pairwise.imp _ kept
    intro a b ne eq
    exact ne (by simpa [mirror_twice] using congrArg mirror eq)
  refine List.nodup_append.mpr ⟨inv.unique,mirrored,?_⟩
  intro p hp q hq eq
  obtain ⟨u,hu,rfl⟩ := List.mem_map.mp hq
  have left := (inv.bounds p hp).1
  have right := positive u hu
  rw [eq] at left
  change 0 ≤ -u.1 at left
  omega

theorem Inventory.covers (inv : Inventory xs) (h : Full p) : p ∈ unfoldList xs := by
  apply List.mem_append.mpr
  rcases only_two inv.limited h with same | opposite
  · exact .inl (inv.cover _ same)
  have mem := inv.cover _ opposite
  by_cases fixed : (mirror p).1 = 0
  · have eq : mirror p = p := by
      change -p.1 = 0 at fixed
      exact Prod.ext (by dsimp [mirror]; omega) rfl
    exact .inl (eq ▸ mem)
  · exact .inr (List.mem_map.mpr ⟨mirror p,List.mem_filter.mpr
      ⟨mem,decide_eq_true fixed⟩,mirror_twice _⟩)

theorem touches_of_count (exact : Exact xs) (positive : 0 < (onAxis xs).length) : Touches := by
  obtain ⟨p,hp⟩ := List.exists_mem_of_length_pos positive
  obtain ⟨mem,fixed⟩ := List.mem_filter.mp hp
  exact ⟨p,exact p mem,of_decide_eq_true fixed⟩

theorem Inventory.full_list (inv : Inventory xs) (exact : Exact xs) (axis : Touches) (p : Point) :
    p ∈ unfoldList xs ↔ Full p := by
  refine ⟨?_,inv.covers⟩
  intro hp
  rcases List.mem_append.mp hp with same | opposite
  · exact full_of_local (exact _ same)
  · obtain ⟨q,hq,rfl⟩ := List.mem_map.mp opposite
    exact reflected axis (full_of_local (exact _ (List.mem_filter.mp hq).1))

/-- Every point appears in this list exactly once. A point on the axis
    contributes one entry. Every other folded point contributes two. -/
theorem full_count (inv : Inventory xs) (exact : Exact xs) (axis : Touches) :
    ∃ pts : List Point, pts.Nodup ∧ (∀ p, p ∈ pts ↔ Full p) ∧
      pts.length = 2*xs.length - (onAxis xs).length :=
  ⟨unfoldList xs,inv.nodup,inv.full_list exact axis,length xs⟩

/-! ## Which primality facts enter the census?

The strong probable-prime test has two distinct uses. The forward
implication is elementary and proved below. The converse for a specified
list of bases in a bounded range is a separate number-theoretic result.
The optional count uses Sorenson and Webster, Theorem 1.1, cited in
verification/island/README.md. Its required implication is explicit
in `Converse` below.
We name exactly the converse needed here and keep it as a hypothesis.
-/

namespace Strong

def bases : List Nat := [2,3,5,7,11,13,17,19,23,29,31,37]

def Pass (n a d s : Nat) : Prop :=
  a^d % n = 1 ∨ ∃ j : Nat, j < s ∧ a^(d*2^j) % n = n-1

def Twelve (n : Nat) : Prop :=
  ∃ d s : Nat, d%2 = 1 ∧ 0 < s ∧ d*2^s = n-1 ∧ ∀ a ∈ bases, Pass n a d s

variable {n a d s x : Nat}

/-- A square root of one modulo a prime is either 1 or −1. -/
theorem unity (prime : IsPrime n) (test : x*x%n = 1) :
    x%n = 1 ∨ x%n = n-1 := by
  let r := x%n
  have large := prime.1
  have lt : r < n := Nat.mod_lt _ (by omega)
  have sq : r*r%n = 1 := by
    unfold r
    rw [Nat.mod_mul_mod,Nat.mul_mod_mod]
    exact test
  have h : (n:Int) ∣ ((r:Int)-1)*((r:Int)+1) := by
    rw [show ((r:Int)-1)*((r:Int)+1) = (r:Int)*r-1 by grind,
      Int.dvd_iff_emod_eq_zero,← Int.emod_eq_emod_iff_emod_sub_eq_zero,
      ← Int.natCast_mul,← Int.natCast_emod,sq]
    exact (Int.emod_eq_of_lt (by decide) (by omega)).symm
  change r = 1 ∨ r = n-1
  rcases (Sieve.prime_dvd_mul prime).mp h with plus | minus
  · rw [Int.dvd_iff_emod_eq_zero,← Int.emod_eq_emod_iff_emod_sub_eq_zero,
      Int.emod_eq_of_lt (by omega) (by omega),Int.emod_eq_of_lt (by decide) (by omega)] at plus
    omega
  · have dvd : n ∣ r+1 := Int.ofNat_dvd.mp minus
    have := Nat.le_of_dvd (by omega) dvd
    omega

/-- Repeatedly undo squaring until the exponent is odd or −1 appears. -/
private theorem descent (prime : IsPrime n) (h : a^(d*2^s) % n = 1) :
    Pass n a d s := by
  induction s with
  | zero => exact .inl (by simpa using h)
  | succ s ih =>
    rw [Nat.pow_succ,← Nat.mul_assoc,Nat.pow_mul,show ∀ t : Nat, t^2 = t*t by
      intro t; simp [Nat.pow_succ]] at h
    rcases unity prime h with plus | minus
    · rcases ih plus with first | ⟨j,lt,test⟩
      · exact .inl first
      · exact .inr ⟨j,by omega,test⟩
    · exact .inr ⟨s,by omega,minus⟩

theorem pass (prime : IsPrime n) (unit : ¬ n ∣ a) (split : d*2^s = n-1) :
    Pass n a d s :=
  descent prime (by rw [split]; exact Overgraph.fermat prime unit)

private theorem odd_part (m : Nat) (pos : 0 < m) :
    ∃ d s : Nat, d%2 = 1 ∧ d*2^s = m := by
  induction m using Nat.strongRecOn with
  | ind m ih =>
    by_cases odd : m%2 = 1
    · exact ⟨m,0,odd,by simp⟩
    obtain ⟨d,s,hd,eq⟩ := ih (m/2) (by omega) (by omega)
    exact ⟨d,s+1,hd,by rw [Nat.pow_succ,← Nat.mul_assoc,eq]; omega⟩

theorem twelve (prime : IsPrime n) (large : 37 < n) : Twelve n := by
  obtain ⟨d,s,odd,split⟩ := odd_part (n-1) (by omega)
  have pos : 0 < s := by
    by_cases zero : s = 0
    · rw [zero,Nat.pow_zero,Nat.mul_one] at split
      have := prime.2 2 (Nat.dvd_of_mod_eq_zero (by omega))
      omega
    · omega
  refine ⟨d,s,odd,pos,split,?_⟩
  intro a mem
  apply pass prime _ split
  intro dvd
  have range : 2 ≤ a ∧ a ≤ 37 := by
    simp [bases] at mem
    omega
  have := Nat.le_of_dvd (by omega) dvd
  omega

/-- The bounded converse is an external input. Only this small part
    of the first-twelve-bases result is needed by this rectangle. -/
def Converse : Prop :=
  ∀ n : Nat, 37 < n → n < 2^54 → n%2 = 1 → Twelve n → IsPrime n

def Final (p : Point) := Candidate p ∧ (p.1 ≠ 0 → Twelve (normSq p).toNat)

theorem keeps (h : Site p) : Final p := by
  refine ⟨retained h,fun off => ?_⟩
  have := (domain h.1).1
  have y := h.1.2.2.1
  rcases h.2.1 with ⟨_,_,prime⟩ | ⟨zero,_⟩ | ⟨zero,_⟩
  · exact twelve prime (by omega)
  · contradiction
  · omega

theorem exact_iff (external : Converse) : Final p ↔ Site p := by
  refine ⟨?_,keeps⟩
  rintro ⟨⟨box,h,x0,xy⟩,test⟩
  obtain ⟨lo,high⟩ := domain box
  have y0 := box.2.2.1
  refine ⟨box,?_,x0,xy⟩
  rcases h with ⟨axis,_,three,trial⟩ | one | ⟨positive,_,parity,_,_⟩
  · have eq : p.2.toNat = p.2.natAbs := by omega
    rw [eq] at trial three
    exact .inr (.inl ⟨axis,(Overgraph.trial_iff _).mp trial,three⟩)
  · subst p
    contradiction
  · have odd : ¬ (2:Int) ∣ normSq p := fun hit =>
      parity ((Sieve.parity_rule _ _).mp hit)
    rw [Int.dvd_iff_emod_eq_zero] at odd
    exact .inl ⟨by omega,by omega,
      external _ (by omega) (by omega) (by omega) (test (by omega))⟩

theorem inventory
    (unique : xs.Nodup) (all : ∀ p, p ∈ xs ↔ Reach (Edge Final 36) seed p)
    (limits : ∀ p ∈ xs, Bounds p) : Inventory xs := by
  refine ⟨unique,fun p h => (all p).mpr (included (fun _ => keeps) h),?_⟩
  intro p hp
  refine ⟨?_,limits p hp⟩
  cases (all p).mp hp with
  | refl => decide
  | step _ e => exact e.2.1.1.1.1

theorem exact_list (external : Converse)
    (all : ∀ p, p ∈ xs ↔ Reach (Edge Final 36) seed p) : Exact xs := by
  intro p hp
  exact ((all p).mp hp).mono fun _ _ e =>
    ⟨(exact_iff external).mp e.1,(exact_iff external).mp e.2.1,e.2.2⟩

end Strong

/-! ## The second Montgomery convention

The strong tests in verification/island/measure.cpp use a negative
inverse and add the correction. The output is a residue below m.
The domain leaves space for the sum of the two products.
-/

namespace Arithmetic

open Overgraph.Montgomery

variable {m x y z w t : Int}

def inv (m : Int) : Int := (-approx m 5) % radix
def addend (m t : Int) := correction radix (inv m) t
def mul (m z w : Int) : Int :=
  let t := z*w
  let r := (t + addend m t * m) / radix
  if r < m then r else r-m

def Enc (m x z : Int) : Prop := 0 ≤ z ∧ z < m ∧ m ∣ z-x*radix

private theorem scale {a b : Int} (h : a ∣ b) (k : Int) : a ∣ b*k :=
  Int.dvd_trans h (Int.dvd_mul_right _ _)

private theorem wrap (a b : Int) : b ∣ a%b-a :=
  Int.dvd_iff_emod_eq_zero.mpr (Int.emod_eq_emod_iff_emod_sub_eq_zero.mp (Int.emod_emod a b))

theorem negative_inverse (odd : m%2 = 1) : radix ∣ m*inv m+1 := by
  have moved := scale (wrap (-approx m 5) radix) m
  rw [show m*inv m+1 = ((-approx m 5)%radix - (-approx m 5))*m - (m*approx m 5-1)
        by unfold inv; grind]
  exact Int.dvd_sub moved (inverse odd)

private theorem cancel (odd : m%2 = 1) (h : m ∣ x*radix) : m ∣ x := by
  obtain ⟨k,eq⟩ := negative_inverse odd
  have id : x = x*radix*k-m*(inv m*x) := by
    rw [show x*radix*k = x*(radix*k) by grind,← eq]
    grind
  exact id ▸ (show m ∣ x*radix*k-m*(inv m*x) from
    Int.dvd_sub (scale h k) (Int.dvd_mul_right _ _))

/-- Even the sum before the high word is taken fits in 128 bits. -/
theorem reduction (pos : 0 < m) (room : 2*m < radix) (odd : m%2 = 1)
    (lo : 0 ≤ t) (hi : t < m*radix) :
    let a := t + addend m t * m
    0 ≤ a ∧ a < radix^2 ∧ radix ∣ a ∧ a/radix < 2*m := by
  have base : 0 < radix := by decide
  let q := addend m t
  have q0 : 0 ≤ q := Int.emod_nonneg _ (by decide : radix ≠ 0)
  have qB : q < radix := Int.emod_lt_of_pos _ base
  have high : q*m < m*radix := by
    rw [Int.mul_comm m]
    exact Int.mul_lt_mul_of_pos_right qB pos
  have low := Int.mul_nonneg q0 (Int.le_of_lt pos)
  have limit : t+q*m < 2*m*radix := by rw [Int.mul_assoc]; omega
  have quotient := Int.ediv_lt_of_lt_mul base limit
  have fit := Int.mul_lt_mul_of_pos_right room base
  have d : radix ∣ q-t*inv m := by
    rw [show q-t*inv m = (q-t%radix*inv m)+(t%radix-t)*inv m by grind]
    exact Int.dvd_add (wrap _ _) (scale (wrap t radix) (inv m))
  change 0 ≤ t+q*m ∧ t+q*m < radix^2 ∧ radix ∣ t+q*m ∧ _
  refine ⟨by omega,?_,?_,quotient⟩
  · rw [show radix^2 = radix*radix by decide]
    omega
  · rw [show t+q*m = (q-t*inv m)*m + (m*inv m+1)*t by grind]
    exact Int.dvd_add (scale d _) (scale (negative_inverse odd) _)

theorem multiply (pos : 0 < m) (room : 2*m < radix) (odd : m%2 = 1)
    (left : Enc m x z) (right : Enc m y w) : Enc m (x*y) (mul m z w) := by
  obtain ⟨zl,zh,zr⟩ := left
  obtain ⟨wl,wh,wr⟩ := right
  have prod : z*w < m*radix := Int.lt_of_le_of_lt (Int.mul_le_mul_of_nonneg_right
    (Int.le_of_lt zh) wl) (Int.mul_lt_mul_of_pos_left (by omega) pos)
  obtain ⟨low,_,dvd,high⟩ := reduction pos room odd (Int.mul_nonneg zl wl) prod
  let r := (z*w + addend m (z*w)*m) / radix
  have quot : 0 ≤ r := Int.ediv_nonneg low (by decide : 0 ≤ radix)
  have eq : r*radix = z*w + addend m (z*w)*m := by
    rw [Int.mul_comm r]
    exact Int.mul_ediv_cancel' dvd
  have ok : m ∣ r-x*y*radix := by
    apply cancel odd
    rw [Int.sub_mul,eq,show z*w + addend m (z*w)*m - x*y*radix*radix =
      (z-x*radix)*w + (w-y*radix)*(x*radix) + m*addend m (z*w) by grind]
    exact Int.dvd_add (Int.dvd_add (scale zr _) (scale wr _)) (Int.dvd_mul_right _ _)
  change r < 2*m at high
  change Enc m (x*y) (if r < m then r else r-m)
  split
  · exact ⟨quot,by omega,ok⟩
  · refine ⟨by omega,by omega,?_⟩
    rw [show r-m-x*y*radix = (r-x*y*radix)-m by omega]
    exact Int.dvd_sub ok (Int.dvd_refl _)

theorem one_enc (pos : 0 < m) : Enc m 1 (one radix m) := by
  rw [one,Int.sub_emod_right]
  exact ⟨Int.emod_nonneg _ (by omega),Int.emod_lt_of_pos _ pos,by
    rw [Int.one_mul]; exact wrap _ _⟩

theorem initial (pos : 0 < m) (a : Int) : Enc m a (one radix m * a % m) := by
  refine ⟨Int.emod_nonneg _ (by omega),Int.emod_lt_of_pos _ pos,?_⟩
  have repr := (one_enc pos).2.2
  rw [show one radix m*a%m - a*radix =
    (one radix m*a%m - one radix m*a) + (one radix m-1*radix)*a by grind]
  exact Int.dvd_add (wrap _ _) (scale repr a)

theorem initial_fits (pos : 0 < m) (high : m < 2^54) (a : Int) (lo : 0 ≤ a) (hi : a ≤ 37) :
    0 ≤ one radix m*a ∧ one radix m*a < radix := by
  obtain ⟨l,h,_⟩ := one_enc pos
  have := Int.mul_le_mul_of_nonneg_left hi l
  exact ⟨Int.mul_nonneg l lo,by unfold radix at *; omega⟩

theorem same (odd : m%2 = 1) (left : Enc m x z) (right : Enc m y w) :
    z = w ↔ x%m = y%m := by
  have less : m ∣ (z-w)-(x-y)*radix := by
    rw [show (z-w)-(x-y)*radix = (z-x*radix)-(w-y*radix) by grind]
    exact Int.dvd_sub left.2.2 right.2.2
  rw [Int.emod_eq_emod_iff_emod_sub_eq_zero,← Int.dvd_iff_emod_eq_zero]
  constructor
  · intro eq
    apply cancel odd
    rw [show (x-y)*radix = 0 - ((z-w)-(x-y)*radix) by omega]
    exact Int.dvd_sub (Int.dvd_zero _) less
  · intro h
    have dvd := Int.dvd_add less (scale h radix)
    rw [Int.sub_add_cancel,Int.dvd_iff_emod_eq_zero,
      ← Int.emod_eq_emod_iff_emod_sub_eq_zero,
      Int.emod_eq_of_lt left.1 left.2.1,Int.emod_eq_of_lt right.1 right.2.1] at dvd
    exact dvd

theorem minus_one (pos : 1 < m) (odd : m%2 = 1) :
    Enc m (m-1) (m-one radix m) := by
  have o := one_enc (by omega : 0 < m)
  have nonzero : one radix m ≠ 0 := by
    have z : Enc m 0 0 := ⟨by decide,by omega,by simp⟩
    rw [ne_eq,same odd o z,Int.emod_eq_of_lt (by decide) pos,Int.zero_emod]
    decide
  obtain ⟨lo,hi,repr⟩ := o
  refine ⟨by omega,by omega,?_⟩
  rw [show m-one radix m - (m-1)*radix = m*(1-radix) - (one radix m-1*radix) by grind]
  exact Int.dvd_sub (Int.dvd_mul_right _ _) repr

/-- The leading one is already represented by z. Recursing on d/2
    and returning through the calls consumes the remaining bits from
    most to least significant. -/
def power (m z : Int) : Nat → Nat → Int
  | 0,_ => z
  | k+1,d =>
    if d ≤ 1 then z else
    let u := power m z k (d/2)
    let v := mul m u u
    if d%2 = 1 then mul m v z else v

def squares (m z : Int) : Nat → Int
  | 0 => z
  | j+1 => mul m (squares m z j) (squares m z j)

variable {a d k n s : Nat}

theorem powering (pos : 0 < m) (room : 2*m < radix) (odd : m%2 = 1)
    (base : Enc m a z) (lo : 0 < d) (hi : d < 2^k) :
    Enc m ((a^d : Nat) : Int) (power m z k d) := by
  induction k generalizing d with
  | zero => rw [Nat.pow_zero] at hi; omega
  | succ k ih =>
    rw [Nat.pow_succ] at hi
    rw [power]
    split
    · rw [show d = 1 by omega,Nat.pow_one]
      exact base
    · have half := ih (d := d/2) (by omega) (by omega)
      have squared := multiply pos room odd half half
      rw [← Int.natCast_mul,← Nat.pow_add] at squared
      dsimp only
      split
      · have extra := multiply pos room odd squared base
        rw [← Int.natCast_mul,← Nat.pow_succ,show (d/2+d/2).succ = d by omega] at extra
        exact extra
      · rwa [show d/2+d/2 = d by omega] at squared

theorem squaring (pos : 0 < m) (room : 2*m < radix) (odd : m%2 = 1)
    (start : Enc m ((a^d : Nat) : Int) z) (j : Nat) :
    Enc m ((a^(d*2^j) : Nat) : Int) (squares m z j) := by
  induction j with
  | zero => simpa [squares] using start
  | succ j ih =>
    have next := multiply pos room odd ih ih
    rw [← Int.natCast_mul,← Nat.pow_add,← Nat.mul_two,
      Nat.mul_assoc,← Nat.pow_succ] at next
    exact next

def start (n a d : Nat) : Int :=
  power n (one radix n * a % n) 64 d

def Test (n a d s : Nat) : Prop :=
  let z := start n a d
  z = one radix n ∨ ∃ j : Nat, j < s ∧ squares n z j = n-one radix n

private theorem recognize (odd : n%2 = 1)
    (state : Enc n x z) (target : Enc n y w) (lo : 0 ≤ y) (hi : y < n) :
    z = w ↔ x%(n:Int) = y := by
  rw [same (by omega) state target,Int.emod_eq_of_lt lo hi]

theorem test_iff (pos : 37 < n) (high : n < 2^54) (odd : n%2 = 1)
    (lo : 0 < d) (hi : d < n) : Test n a d s ↔ Strong.Pass n a d s := by
  have p : 0 < (n:Int) := by omega
  have room : 2*(n:Int) < radix := by unfold radix; omega
  have parity : (n:Int)%2 = 1 := by omega
  have base := initial p (a:Int)
  have h : Enc n ((a^d : Nat) : Int) (start n a d) :=
    powering p room parity base lo (by omega : d < 2^64)
  have plus : start n a d = one radix n ↔ a^d%n = 1 := by
    rw [recognize odd h (one_enc p) (by decide) (by omega),
      ← Int.natCast_emod,← Int.ofNat_inj]
    omega
  have minus (j : Nat) :
      squares n (start n a d) j = n-one radix n ↔ a^(d*2^j)%n = n-1 := by
    rw [recognize odd (squaring p room parity h j)
        (minus_one (by omega) parity) (by omega) (by omega),
      ← Int.natCast_emod,← Int.ofNat_inj]
    omega
  unfold Test Strong.Pass
  simp only [plus,minus]

/-- Arithmetic form of the test with a shared factorization of n−1.
    The proof is over integers, with the word-size bounds above. -/
def Check (n : Nat) :=
  ∃ d s : Nat, d%2 = 1 ∧ 0 < s ∧ d*2^s = n-1 ∧ ∀ a ∈ Strong.bases, Test n a d s

theorem check_iff (pos : 37 < n) (high : n < 2^54) (odd : n%2 = 1) :
    Check n ↔ Strong.Twelve n := by
  have bounds (d s : Nat) (lo : d%2 = 1) (eq : d*2^s = n-1) : 0 < d ∧ d < n := by
    have := Nat.le_mul_of_pos_right d (Nat.two_pow_pos s)
    omega
  constructor
  · rintro ⟨d,s,lo,hs,eq,tests⟩
    obtain ⟨l,h⟩ := bounds d s lo eq
    exact ⟨d,s,lo,hs,eq,fun a mem => (test_iff pos high odd l h).mp (tests a mem)⟩
  · rintro ⟨d,s,lo,hs,eq,tests⟩
    obtain ⟨l,h⟩ := bounds d s lo eq
    exact ⟨d,s,lo,hs,eq,fun a mem => (test_iff pos high odd l h).mpr (tests a mem)⟩

theorem at_site (candidate : Candidate p) (off : p.1 ≠ 0) :
    Check (normSq p).toNat ↔ Strong.Twelve (normSq p).toNat := by
  obtain ⟨box,h,_,_⟩ := candidate
  obtain ⟨lo,hi⟩ := domain box
  rcases h with ⟨axis,_⟩ | one | ⟨_,_,parity,_⟩
  · contradiction
  · subst p
    contradiction
  · have odd : ¬ (2:Int) ∣ normSq p := fun hit => parity ((Sieve.parity_rule _ _).mp hit)
    rw [Int.dvd_iff_emod_eq_zero] at odd
    exact check_iff (by omega) (by omega) (by omega)

end Arithmetic

/-! ## Lucas certificates for factors and individual prime sites -/

namespace Certificates

private def p2 := Lucas.certify 2 1 [] (by decide +kernel)
private def p3 := Lucas.certify 3 2 [p2] (by decide +kernel)
private def p7 := Lucas.certify 7 3 [p2,p3] (by decide +kernel)
private def p43 := Lucas.certify 43 3 [p2,p3,p7] (by decide +kernel)
private def p37 := Lucas.certify 37 2 [p2,p2,p3,p3] (by decide +kernel)
private def p149 := Lucas.certify 149 2 [p2,p2,p37] (by decide +kernel)
private def p22962689 := Lucas.certify 22962689 3 [p2,p2,p2,p2,p2,p2,p2,p2,p2,p7,p43,p149] (by decide +kernel)
private def p17 := Lucas.certify 17 3 [p2,p2,p2,p2] (by decide +kernel)
private def p195182849 := Lucas.certify 195182849 3 [p2,p2,p2,p2,p2,p2,p2,p2,p7,p17,p43,p149] (by decide +kernel)
private def p307 := Lucas.certify 307 5 [p2,p3,p3,p17] (by decide +kernel)
private def p5 := Lucas.certify 5 2 [p2,p2] (by decide +kernel)
private def p41 := Lucas.certify 41 6 [p2,p2,p2,p5] (by decide +kernel)
private def p83 := Lucas.certify 83 2 [p2,p41] (by decide +kernel)
private def p13613 := Lucas.certify 13613 2 [p2,p2,p41,p83] (by decide +kernel)
private def p33433529 := Lucas.certify 33433529 3 [p2,p2,p2,p307,p13613] (by decide +kernel)
private def p133734113 := Lucas.certify 133734113 3 [p2,p2,p2,p2,p2,p307,p13613] (by decide +kernel)
private def p13 := Lucas.certify 13 2 [p2,p2,p3] (by decide +kernel)
private def p131 := Lucas.certify 131 2 [p2,p5,p13] (by decide +kernel)
private def p28297 := Lucas.certify 28297 5 [p2,p2,p2,p3,p3,p3,p131] (by decide +kernel)
private def p64969913 := Lucas.certify 64969913 3 [p2,p2,p2,p7,p41,p28297] (by decide +kernel)
private def p29 := Lucas.certify 29 2 [p2,p2,p7] (by decide +kernel)
private def p68931493 := Lucas.certify 68931493 5 [p2,p2,p3,p7,p29,p28297] (by decide +kernel)
private def p20129 := Lucas.certify 20129 3 [p2,p2,p2,p2,p2,p17,p37] (by decide +kernel)
private def p7890569 := Lucas.certify 7890569 3 [p2,p2,p2,p7,p7,p20129] (by decide +kernel)
private def p568120897 := Lucas.certify 568120897 5 [p2,p2,p2,p2,p2,p2,p3,p3,p7,p7,p20129] (by decide +kernel)
private def p19 := Lucas.certify 19 2 [p2,p3,p3] (by decide +kernel)
private def p163 := Lucas.certify 163 2 [p2,p3,p3,p3,p3] (by decide +kernel)
private def p653 := Lucas.certify 653 2 [p2,p2,p163] (by decide +kernel)
private def p48635441 := Lucas.certify 48635441 3 [p2,p2,p2,p2,p5,p7,p7,p19,p653] (by decide +kernel)
private def p92151361 := Lucas.certify 92151361 19 [p2,p2,p2,p2,p2,p2,p3,p3,p5,p7,p7,p653] (by decide +kernel)
private def p31 := Lucas.certify 31 3 [p2,p3,p5] (by decide +kernel)
private def p311 := Lucas.certify 311 17 [p2,p5,p31] (by decide +kernel)
private def p8087 := Lucas.certify 8087 5 [p2,p13,p311] (by decide +kernel)
private def p113 := Lucas.certify 113 3 [p2,p2,p2,p2,p7] (by decide +kernel)
private def p757 := Lucas.certify 757 2 [p2,p2,p3,p3,p3,p7] (by decide +kernel)
private def p53 := Lucas.certify 53 2 [p2,p2,p13] (by decide +kernel)
private def p107 := Lucas.certify 107 2 [p2,p53] (by decide +kernel)
private def p857 := Lucas.certify 857 3 [p2,p2,p2,p107] (by decide +kernel)
private def p1319555467 := Lucas.certify 1319555467 2 [p2,p3,p3,p113,p757,p857] (by decide +kernel)
private def p4481922925884181 := Lucas.certify 4481922925884181 14 [p2,p2,p3,p5,p7,p8087,p1319555467] (by decide +kernel)
private def p11 := Lucas.certify 11 2 [p2,p5] (by decide +kernel)
private def p89 := Lucas.certify 89 3 [p2,p2,p2,p11] (by decide +kernel)
private def p179 := Lucas.certify 179 2 [p2,p89] (by decide +kernel)
private def p105253 := Lucas.certify 105253 6 [p2,p2,p3,p7,p7,p179] (by decide +kernel)
private def p151 := Lucas.certify 151 6 [p2,p3,p5,p5] (by decide +kernel)
private def p23 := Lucas.certify 23 5 [p2,p11] (by decide +kernel)
private def p61 := Lucas.certify 61 2 [p2,p2,p3,p5] (by decide +kernel)
private def p367 := Lucas.certify 367 6 [p2,p3,p61] (by decide +kernel)
private def p50647 := Lucas.certify 50647 3 [p2,p3,p23,p367] (by decide +kernel)
private def p443566427 := Lucas.certify 443566427 2 [p2,p29,p151,p50647] (by decide +kernel)
private def p4481922925538977 := Lucas.certify 4481922925538977 5 [p2,p2,p2,p2,p2,p3,p105253,p443566427] (by decide +kernel)
private def p47 := Lucas.certify 47 5 [p2,p23] (by decide +kernel)
private def p283 := Lucas.certify 283 3 [p2,p3,p47] (by decide +kernel)
private def p65657 := Lucas.certify 65657 3 [p2,p2,p2,p29,p283] (by decide +kernel)
private def p71 := Lucas.certify 71 7 [p2,p5,p7] (by decide +kernel)
private def p569 := Lucas.certify 569 3 [p2,p2,p2,p71] (by decide +kernel)
private def p6829 := Lucas.certify 6829 2 [p2,p2,p3,p569] (by decide +kernel)
private def p284427851 := Lucas.certify 284427851 2 [p2,p5,p5,p7,p7,p17,p6829] (by decide +kernel)
private def p4481923059145681 := Lucas.certify 4481923059145681 11 [p2,p2,p2,p2,p3,p5,p65657,p284427851] (by decide +kernel)
private def p16901 := Lucas.certify 16901 2 [p2,p2,p5,p5,p13,p13] (by decide +kernel)
private def p191 := Lucas.certify 191 19 [p2,p5,p19] (by decide +kernel)
private def p383 := Lucas.certify 383 5 [p2,p191] (by decide +kernel)
private def p2927 := Lucas.certify 2927 5 [p2,p7,p11,p19] (by decide +kernel)
private def p23417 := Lucas.certify 23417 3 [p2,p2,p2,p2927] (by decide +kernel)
private def p197311643 := Lucas.certify 197311643 2 [p2,p11,p383,p23417] (by decide +kernel)
private def p1183869859 := Lucas.certify 1183869859 2 [p2,p3,p197311643] (by decide +kernel)
private def p4481922925078817 := Lucas.certify 4481922925078817 3 [p2,p2,p2,p2,p2,p7,p16901,p1183869859] (by decide +kernel)
private def p359 := Lucas.certify 359 7 [p2,p179] (by decide +kernel)
private def p67 := Lucas.certify 67 2 [p2,p3,p11] (by decide +kernel)
private def p2707 := Lucas.certify 2707 2 [p2,p3,p11,p41] (by decide +kernel)
private def p43313 := Lucas.certify 43313 3 [p2,p2,p2,p2,p2707] (by decide +kernel)
private def p3244403579 := Lucas.certify 3244403579 2 [p2,p13,p43,p67,p43313] (by decide +kernel)
private def p240085864847 := Lucas.certify 240085864847 5 [p2,p37,p3244403579] (by decide +kernel)
private def p4481922924963797 := Lucas.certify 4481922924963797 2 [p2,p2,p13,p359,p240085864847] (by decide +kernel)

end Certificates

/-! ## Explicit false positives in the larger graph

Each entry has a Lucas certificate for each prime factor, passes trial
division through 4,096 and the Fermat test. The first rejecting base
is checked too. Two sites pass the strong test at base 2.
These checks concern individual sites. They do not by themselves
establish membership in the component of the starting prime.
-/

namespace Survivors
open Certificates

private theorem unique_split {a b s t : Nat} (ha : a%2 = 1) (hb : b%2 = 1)
    (eq : a*2^s = b*2^t) : a = b ∧ s = t := by
  induction s generalizing t with
  | zero =>
    cases t with
    | zero => simpa using eq
    | succ t => rw [Nat.pow_zero,Nat.pow_succ,← Nat.mul_assoc] at eq; omega
  | succ s ih =>
    cases t with
    | zero => rw [Nat.pow_zero,Nat.pow_succ,← Nat.mul_assoc] at eq; omega
    | succ t =>
      rw [Nat.pow_succ,Nat.pow_succ,← Nat.mul_assoc,← Nat.mul_assoc] at eq
      have := ih (t := t) (by omega)
      omega

private def fails (n a d s : Nat) : Bool :=
  decide (d < 2^64 ∧ Lucas.residue 64 n a d ≠ 1) &&
    (List.range s).all fun j => decide (d*2^j < 2^64 ∧
      Lucas.residue 64 n a (d*2^j) ≠ n-1)

private theorem rejected {n a d s : Nat} (test : fails n a d s = true) :
    ¬ Strong.Pass n a d s := by
  simp only [fails,Bool.and_eq_true,decide_eq_true_eq,List.all_eq_true,List.mem_range] at test
  rintro (plus | ⟨j,lt,minus⟩)
  · exact test.1.2 ((Lucas.residue_eq _ _ _ _ test.1.1).trans plus)
  · have wrong := test.2 j lt
    exact wrong.2 ((Lucas.residue_eq _ _ _ _ wrong.1).trans minus)

def First (n k : Nat) :=
  ∃ d s : Nat, d%2 = 1 ∧ 0 < s ∧ d*2^s = n-1 ∧ k ∈ Strong.bases ∧
    ¬ Strong.Pass n k d s ∧ (k = 2 ∨ k = 3 ∧ Strong.Pass n 2 d s)

def Example (p : Point) (a b k : Nat) :=
  (normSq p).toNat = a*b ∧ IsPrime a ∧ IsPrime b ∧ Candidate p ∧
  ¬ Site p ∧ ¬ Strong.Final p ∧ First (normSq p).toNat k

private theorem verify {a b n d s k : Nat}
    (ha : IsPrime a) (hb : IsPrime b) (large : 4096 < a ∧ 4096 < b)
    (eq : (normSq p).toNat = n) (product : n = a*b)
    (box : Box p) (off : 0 < p.1 ∧ p.1 < p.2 ∧ p.1%2 ≠ p.2%2)
    (passes : Lucas.residue 64 n 2 (n-1) = 1)
    (base : k ∈ Strong.bases) (odd : d%2 = 1) (split : d*2^s = n-1)
    (test : fails n k d s = true)
    (first : 0 < s ∧ (k = 2 ∨ k = 3 ∧ 1 < s ∧ d*2 < 2^64 ∧
      Lucas.residue 64 n 2 (d*2) = n-1)) : Example p a b k := by
  have low := ha.1
  have high := hb.1
  have cert := eq.trans product
  have screen : Overgraph.Screened 66845884 4096 p := by
    rintro t ⟨prime,_,limit⟩ hit
    rw [cert,← Int.ofNat_dvd,Int.natCast_mul,Sieve.prime_dvd_mul prime,
      Int.ofNat_dvd,Int.ofNat_dvd] at hit
    have := prime.1
    rcases hit with h | h
    · have := ha.2 t h
      omega
    · have := hb.2 t h
      omega
  have outside : ¬ Strong.Twelve (normSq p).toNat := by
    rw [eq]
    rintro ⟨u,v,hu,_,e,all⟩
    obtain ⟨rfl,rfl⟩ := unique_split odd hu (split.trans e.symm)
    exact rejected test (all k base)
  have n64 := (domain box).2
  have good : Overgraph.Fermat (normSq p).toNat := by
    rw [eq]
    exact (Overgraph.fermat_test _ (by omega)).mp passes
  obtain ⟨x0,xy,parity⟩ := off
  have cand : Candidate p :=
    ⟨box,.inr (.inr ⟨x0,xy,parity,screen,good⟩),by omega,by omega⟩
  have bad : ¬ Strong.Final p := fun h => outside (h.2 (by omega))
  refine ⟨cert,ha,hb,cand,fun h => bad (Strong.keeps h),bad,?_⟩
  rw [eq]
  refine ⟨d,s,odd,first.1,split,base,rejected test,?_⟩
  rcases first.2 with two | ⟨three,j,lt,res⟩
  · exact .inl two
  · refine .inr ⟨three,.inr ⟨1,j,?_⟩⟩
    rw [Nat.pow_one]
    exact (Lucas.residue_eq _ _ _ _ lt).symm.trans res

theorem site28769 : Example (28769,66947160) 22962689 195182849 2 :=
  verify (n := 4481923059720961) (k := 2) (d := 17507511952035) (s := 8)
    p22962689.certified p195182849.certified (by decide) (by decide) (by decide)
    (by unfold Box; decide) (by decide) (by decide +kernel)
    (by decide) (by decide) (by decide) (by decide +kernel) (by decide +kernel)

theorem site53309 : Example (53309,66867036) 33433529 133734113 2 :=
  verify (n := 4471203345274777) (k := 2) (d := 558900418159347) (s := 3)
    p33433529.certified p133734113.certified (by decide) (by decide) (by decide)
    (by unfold Box; decide) (by decide) (by decide +kernel)
    (by decide) (by decide) (by decide) (by decide +kernel) (by decide +kernel)

theorem site57797 : Example (57797,66921370) 64969913 68931493 3 :=
  verify (n := 4478473103170109) (k := 3) (d := 1119618275792527) (s := 2)
    p64969913.certified p68931493.certified (by decide) (by decide) (by decide)
    (by unfold Box; decide) (by decide) (by decide +kernel)
    (by decide) (by decide) (by decide) (by decide +kernel) (by decide +kernel)

theorem site58987 : Example (58987,66953668) 7890569 568120897 3 :=
  verify (n := 4482797138120393) (k := 3) (d := 560349642265049) (s := 3)
    p7890569.certified p568120897.certified (by decide) (by decide) (by decide)
    (by unfold Box; decide) (by decide) (by decide +kernel)
    (by decide) (by decide) (by decide) (by decide +kernel) (by decide +kernel)

theorem site83449 : Example (83449,66946360) 48635441 92151361 2 :=
  verify (n := 4481822080985201) (k := 2) (d := 280113880061575) (s := 4)
    p48635441.certified p92151361.certified (by decide) (by decide) (by decide)
    (by unfold Box; decide) (by decide) (by decide +kernel)
    (by decide) (by decide) (by decide) (by decide +kernel) (by decide +kernel)

end Survivors

/-! ## Two rows of the rectangle

The short example in verification/island starts on the right edge.
The five genuine sites are linked by jumps of squared lengths 36, 26,
10 and 4. To prove there are no others we need only inspect the last
23 columns. Getting any farther left would require a jump longer than
six from every listed point.
-/

namespace Rows
open Certificates

def start : Point := (28770,66947159)
def extra : Point := (28769,66947160)
def five : List Point :=
  [start,(28764,66947159),(28759,66947160),(28756,66947159),(28754,66947159)]
def six := extra :: five

def Mask (V : Point → Prop) (p : Point) :=
  (0 ≤ p.1 ∧ p.1 ≤ 28770 ∧ 66947159 ≤ p.2 ∧ p.2 ≤ 66947160) ∧ V p

def From (V : Point → Prop) (p : Point) := Reach (Edge (Mask V) 36) start p

private theorem prime (h : p ∈ five) : Mask Site p := by
  simp only [five,List.mem_cons,List.not_mem_nil,or_false] at h
  rcases h with rfl | rfl | rfl | rfl | rfl <;>
    refine ⟨by decide,by unfold Box; decide,.inl ⟨by decide,by decide,?_⟩,by decide,by decide⟩
  · exact p4481922925884181.certified
  · exact p4481922925538977.certified
  · exact p4481923059145681.certified
  · exact p4481922925078817.certified
  · exact p4481922924963797.certified

private theorem path (h : p ∈ five) : From Site p := by
  have a : From Site (28764,66947159) :=
    .single ⟨prime (by decide),prime (by decide),by decide,by decide⟩
  have b : From Site (28759,66947160) :=
    a.step ⟨prime (by decide),prime (by decide),by decide,by decide⟩
  have c : From Site (28756,66947159) :=
    b.step ⟨prime (by decide),prime (by decide),by decide,by decide⟩
  have d : From Site (28754,66947159) :=
    c.step ⟨prime (by decide),prime (by decide),by decide,by decide⟩
  simp only [five,List.mem_cons,List.not_mem_nil,or_false] at h
  rcases h with rfl | rfl | rfl | rfl | rfl
  · exact .refl
  · exact a
  · exact b
  · exact c
  · exact d

private theorem check : ∀ x : Fin 23, ∀ y : Fin 2,
    let t : Point := (28748 + x.val,66947159 + y.val)
    let n := (normSq t).toNat
    t.1%2 ≠ t.2%2 → Lucas.residue 64 n 2 (n-1) = 1 → t ∈ six := by
  decide +kernel

private theorem closed (p_in : p ∈ six) (target : Mask Candidate q)
    (near : distSq p q ≤ 36) : q ∈ six := by
  have far : ∀ t ∈ six, 28754 ≤ t.1 := by decide
  have low := far p p_in
  have := bounds_of_distSq (C := 6) (by decide) (by decide) near
  obtain ⟨⟨_,hi,bot,top⟩,box,h,_⟩ := target
  let i : Fin 23 := ⟨(q.1-28748).toNat,by omega⟩
  let j : Fin 2 := ⟨(q.2-66947159).toNat,by omega⟩
  have eq : ((28748+i.val,66947159+j.val) : Point) = q := by
    apply Prod.ext <;> dsimp [i,j] <;> omega
  have hit := check i j
  rw [eq] at hit
  have := (domain box).2
  rcases h with ⟨axis,_⟩ | one | ⟨_,_,parity,_,fermat⟩
  · omega
  · rw [one] at bot; contradiction
  · exact hit parity ((Overgraph.fermat_test _ (by omega)).mpr fermat)

private theorem lift {U V : Point → Prop} (keep : ∀ t, U t → V t) (h : From U p) :
    From V p :=
  h.mono fun a b e =>
    ⟨⟨e.1.1,keep a e.1.2⟩,⟨e.2.1.1,keep b e.2.1.2⟩,e.2.2⟩

theorem larger : From Candidate p ↔ p ∈ six := by
  constructor
  · intro h
    induction h with
    | refl => decide
    | step _ e ih => exact closed ih e.2.1 e.2.2.2
  · intro mem
    rcases List.mem_cons.mp mem with rfl | rest
    · have hs := prime (p := start) (by decide)
      exact .single ⟨⟨hs.1,retained hs.2⟩,
        ⟨by decide,Survivors.site28769.2.2.2.1⟩,by decide,by decide⟩
    · exact lift (fun _ => retained) (path rest)

private theorem smaller {V : Point → Prop} (keep : ∀ t, Site t → V t)
    (sub : ∀ t, V t → Candidate t) (bad : ¬ V extra) : From V p ↔ p ∈ five := by
  refine ⟨fun h => ?_,fun mem => lift keep (path mem)⟩
  have here : V p := by
    cases h with
    | refl => exact keep _ (prime (by decide)).2
    | step _ e => exact e.2.1.2
  rcases List.mem_cons.mp (larger.mp (lift sub h)) with rfl | rest
  · exact False.elim (bad here)
  · exact rest

theorem genuine : From Site p ↔ p ∈ five :=
  smaller (fun _ h => h) (fun _ => retained) Survivors.site28769.2.2.2.2.1

/-- With the row limits in force, the rectangle and octant constraints
    on Site are automatic. -/
theorem primes : From GPrime p ↔ p ∈ five := by
  have same : Mask GPrime = Mask Site := by
    funext u
    apply propext
    refine ⟨?_,fun h => ⟨h.1,h.2.2.1⟩⟩
    rintro ⟨rows,h⟩
    obtain ⟨lo,hi,bot,top⟩ := rows
    exact ⟨⟨lo,hi,bot,top⟩,⟨lo,by omega,by omega,by omega⟩,h,lo,by omega⟩
  unfold From
  rw [same]
  exact genuine

theorem filtered : From Strong.Final p ↔ p ∈ five :=
  smaller (fun _ => Strong.keeps) (fun _ h => h.1) Survivors.site28769.2.2.2.2.2.1

theorem counts : six.Nodup ∧ six.length = 6 ∧ five.Nodup ∧ five.length = 5 := by decide

end Rows

/-! ## Interpreting the two runs

Each hypothesis describes the component enumerated inside the tight
box, before any reflection. The five scalar statistics alone are no
substitute for a faithful enumeration of the specified graph.
-/

def Measured (V : Point → Prop) (n a : Nat) : Prop :=
  ∃ xs : List Point, xs.Nodup ∧ (∀ p, p ∈ xs ↔ Reach (Edge V 36) seed p) ∧
    (∀ p ∈ xs, Bounds p) ∧ xs.length = n ∧ (onAxis xs).length = a

def AtMost (n : Nat) : Prop :=
  ∃ pts : List Point, pts.Nodup ∧ (∀ p, Full p → p ∈ pts) ∧ pts.length = n

def Exactly (n : Nat) : Prop :=
  ∃ pts : List Point, pts.Nodup ∧ (∀ p, p ∈ pts ↔ Full p) ∧ pts.length = n

theorem less_than_or_equal (inv : Inventory xs) :
    AtMost (2*xs.length - (onAxis xs).length) :=
  ⟨unfoldList xs,inv.nodup,fun _ => inv.covers,length xs⟩

theorem candidate_upper {n a : Nat} (report : Measured Candidate n a) : AtMost (2*n-a) := by
  obtain ⟨xs,unique,all,limits,rfl,rfl⟩ := report
  exact less_than_or_equal (inventory_of_candidates unique all limits)

theorem strong_upper {n a : Nat} (report : Measured Strong.Final n a) : AtMost (2*n-a) := by
  obtain ⟨xs,unique,all,limits,rfl,rfl⟩ := report
  exact less_than_or_equal (Strong.inventory unique all limits)

theorem strong_geometry {n a : Nat} (report : Measured Strong.Final n a) :
    Limited ∧ (∀ p, Full p → North p) ∧
    (∀ p q, Full p → Full q → distSq p q ≤ 59562400868 ∧ distSq p q < 244055^2) := by
  obtain ⟨xs,unique,all,limits,_⟩ := report
  have bounded := (Strong.inventory unique all limits).limited
  exact ⟨bounded,fun _ => north bounded,fun _ _ => diameter bounded⟩

theorem strong_count {n a : Nat} (report : Measured Strong.Final n a)
    (positive : 0 < a) (external : Strong.Converse) : Exactly (2*n-a) := by
  obtain ⟨xs,unique,all,limits,rfl,rfl⟩ := report
  have genuine := Strong.exact_list external all
  exact full_count (Strong.inventory unique all limits) genuine (touches_of_count genuine positive)

/-- The usual published deterministic threshold, if taken as an input,
    is more than sufficient. The checks below use only 37 < n < 2^54. -/
theorem converse_of_threshold
    (external : ∀ n : Nat, 37 < n → n < 318665857834031151167461 →
      n%2 = 1 → Strong.Twelve n → IsPrime n) : Strong.Converse :=
  fun n lo hi => external n lo (by omega)

/-- The covering run uses no strong-test converse. -/
theorem measured_upper (report : Measured Candidate 107983663 95) :
    AtMost 215967231 := candidate_upper report

/-- The tighter upper bound needs the filtered run but no converse. -/
theorem measured_filtered_upper (report : Measured Strong.Final 107983662 95) :
    AtMost 215967229 := strong_upper report

/-- For equality we also need the converse, which is not proved here. -/
theorem measured_exact (report : Measured Strong.Final 107983662 95)
    (external : Strong.Converse) : Exactly 215967229 :=
  strong_count report (by decide) external

/-- Using the reported rightmost vertex gives a lower bound on
    the geometric diameter of the component in the full plane. -/
theorem measured_span (report : Measured Strong.Final 107983662 95)
    (external : Strong.Converse)
    (right : Reach (Edge Strong.Final 36) seed (107864,66875571)) :
    Full (107864,66875571) ∧ Full (-107864,66875571) ∧
      distSq (107864,66875571) (-107864,66875571) = 215728^2 := by
  obtain ⟨xs,_,all,_,_,count⟩ := report
  have exact := Strong.exact_list external all
  have axis := touches_of_count exact (by omega)
  exact opposite_sides axis (exact _ ((all _).mpr right)) rfl

/-- One can also sharpen the first count without a twelve-base run.
    It suffices to locate this particular composite in the enlarged
    component, for example by reaching the same site from both starts. -/
theorem measured_erase (report : Measured Candidate 107983663 95)
    (from_seed : Reach (Edge Candidate 36) seed q)
    (from_extra : Reach (Edge Candidate 36) (28769,66947160) q) : AtMost 215967229 := by
  obtain ⟨xs,unique,all,limits,count,fixed⟩ := report
  have old := inventory_of_candidates unique all limits
  let extra : Point := (28769,66947160)
  have mem : extra ∈ xs :=
    (all _).mpr (from_seed.trans (from_extra.symm (edge_symm _ _)))
  have bad : ¬ Site extra := Survivors.site28769.2.2.2.2.1
  have inv : Inventory (xs.erase extra) := by
    refine ⟨List.Nodup.erase _ unique,?_,fun _ h => old.bounds _ (List.mem_of_mem_erase h)⟩
    intro p path
    have ne : p ≠ extra := fun h => bad (h ▸ local_site path)
    exact (List.mem_erase_of_ne ne).mpr (old.cover _ path)
  have away : extra ∉ onAxis xs := by
    intro h
    have on : extra.1 = 0 := of_decide_eq_true (List.mem_filter.mp h).2
    exact (by decide : (28769:Int) ≠ 0) on
  have eq : onAxis (xs.erase extra) = onAxis xs := by
    unfold onAxis
    rw [← List.erase_filter]
    exact List.erase_of_not_mem away
  have result := less_than_or_equal inv
  rw [eq,List.length_erase_of_mem mem,fixed,count] at result
  exact result

private theorem fills (unique : xs.Nodup) (sub : xs ⊆ ys) (eq : xs.length = ys.length) :
    ys ⊆ xs := by
  induction xs generalizing ys with
  | nil =>
    have : ys = [] := List.eq_nil_of_length_eq_zero eq.symm
    exact this ▸ List.Subset.refl _
  | cons x rest ih =>
    obtain ⟨absent,tail⟩ := List.nodup_cons.mp unique
    have here : x ∈ ys := sub List.mem_cons_self
    have later : rest ⊆ ys.erase x := by
      intro z hz
      have ne : z ≠ x := fun h => absent (h ▸ hz)
      exact (List.mem_erase_of_ne ne).mpr (sub (List.mem_cons_of_mem _ hz))
    intro p hp
    by_cases same : p = x
    · exact List.mem_cons.mpr (.inl same)
    · apply List.mem_cons_of_mem
      exact ih tail later (by rw [List.length_erase_of_mem here]; simp at eq; omega)
        ((List.mem_erase_of_ne same).mpr hp)

/-- With both counts and the common nearest site, this is the sole
    difference between the two folded components. In particular, its
    deletion does not disconnect any other site from the seed. -/
theorem only_loss (broad : Measured Candidate 107983663 95)
    (narrow : Measured Strong.Final 107983662 95)
    (from_seed : Reach (Edge Candidate 36) seed (51793,66845892))
    (from_extra : Reach (Edge Candidate 36) (28769,66947160) (51793,66845892)) :
    Reach (Edge Strong.Final 36) seed p ↔
      Reach (Edge Candidate 36) seed p ∧ p ≠ (28769,66947160) := by
  let extra : Point := (28769,66947160)
  obtain ⟨xs,distinct,small,_,n,_⟩ := narrow
  obtain ⟨ys,_,big,_,m,_⟩ := broad
  have away : extra ∉ xs := by
    intro mem
    have bad : ¬ Strong.Final extra := Survivors.site28769.2.2.2.2.2.1
    have reached : Reach (Edge Strong.Final 36) seed (28769,66947160) := (small _).mp mem
    cases reached with
    | step _ e => exact bad e.2.1
  have sub : extra :: xs ⊆ ys := by
    intro u hu
    apply (big _).mpr
    rcases List.mem_cons.mp hu with rfl | mem
    · exact from_seed.trans (from_extra.symm (edge_symm _ _))
    · exact ((small u).mp mem).mono fun _ _ e => ⟨e.1.1,e.2.1.1,e.2.2⟩
  rw [← small,← big]
  refine ⟨fun mem => ⟨sub (List.mem_cons_of_mem _ mem),fun eq => away (show (28769,66947160) ∈ xs from eq ▸ mem)⟩,?_⟩
  rintro ⟨mem,ne⟩
  have same := fills (List.nodup_cons.mpr ⟨away,distinct⟩) sub (by simp [n,m])
  exact (List.mem_cons.mp (same mem)).resolve_left ne

end TileOp.Island.Census
