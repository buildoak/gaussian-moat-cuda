import TileOp.Replay32

/-!
# The 59 entry points at radius 101

For K = 32 the inner collar ends at squared norm 11,375. How can we be
sure we are allowed to start the impala on *any* prime in that collar?

Look at the whole disk through this cutoff. There are only 693 Gaussian
primes in the closed octant. From each one we can jump to zero or to
a strictly closer prime, even at K = 26. Reverse these steps to reach
the chosen prime from zero.

At K = 25 one point loses its inward neighbour. Can we still get there?
The last section gives a route and checks every possible last jump.
-/

namespace TileOp.Source32

open Radial OctantCount

-- For 106 < n < 107², a composite has a factor between 2 and
-- 106. One gcd with 106! replaces all those trial divisions.
private def fac : Nat → Nat
  | 0 => 1
  | n + 1 => (n + 1) * fac n

private theorem small {p m : Nat} (h : IsPrime p) (d : p ∣ fac m) : p ≤ m := by
  induction m with
  | zero =>
    have := Nat.eq_one_of_dvd_one d
    have := h.1
    omega
  | succ m ih =>
    rw [fac, ← Int.ofNat_dvd, Int.natCast_mul, Sieve.prime_dvd_mul h,
      Int.ofNat_dvd, Int.ofNat_dvd] at d
    exact d.elim (Nat.le_of_dvd (Nat.succ_pos m)) (fun g => Nat.le.step (ih g))

private theorem gcd_test {n : Nat} (lo : 106 < n) (hi : n < 107 * 107) :
    Nat.gcd n (fac 106) = 1 ↔ IsPrime n := by
  constructor
  · intro coprime
    apply Boundary.prime_by_trial (m := 107) (by omega) hi
    intro d hd div
    have allSmall : ∀ i : Fin 107, 2 ≤ i.val → i.val ∣ fac 106 := by decide +kernel
    have h := Nat.dvd_gcd div (allSmall d hd)
    rw [coprime] at h
    have := Nat.eq_one_of_dvd_one h
    omega
  · intro h
    rcases h.2 _ (Nat.gcd_dvd_left n (fac 106)) with one | bad
    · exact one
    have := Nat.gcd_dvd_right n (fac 106)
    rw [bad] at this
    exact False.elim (Nat.not_le.mpr lo (small h this))

private def decidePrime (n : Nat) : Decidable (IsPrime n) :=
  if h : 106 < n ∧ n < 107 * 107 then decidable_of_iff _ (gcd_test h.1 h.2)
  else Annulus.trialPrime n

private def isPrimeSite (p : Point) : Decidable (Oct GPrime p) := by
  letI := decidePrime
  unfold Oct GPrime Gaussian
  infer_instance

private def prime (p : Point) : Bool := @decide (Oct GPrime p) (isPrimeSite p)

private theorem prime_iff (p : Point) : prime p = true ↔ Oct GPrime p := by
  unfold prime
  rw [@decide_eq_true_eq _ (isPrimeSite p)]

private def row (y : Nat) : List Point :=
  ((List.range (y + 1)).map fun (x : Nat) => ((x : Int), (y : Int))).filter
    fun p => decide (normSq p ≤ 11375) && prime p

private def points : List Point := (List.range 107).flatMap row

private def predecessor (p q : Point) (K : Int) : Bool :=
  decide (distSq q p ≤ K ∧ normSq q < normSq p) && (q == (0, 0) || prime q)

-- A short list of candidates is enough to prove existence. Each jump
-- and the primality of its landing site are checked separately.
private def moves : List Point :=
  [(-1,-3), (1,-3), (-4,-2), (-2,-4), (2,-4), (-3,-3), (0,-2),
   (2,-2), (0,-4), (-3,-1), (-1,-1), (-4,2), (0,-1), (3,-3),
   (-2,0), (1,-2), (-4,0)]

private def hasPredecessor (p : Point) : Bool :=
  p == (0, 79) || moves.any fun d => predecessor p (Local.move p d) 25

-- Checking a few rows at a time keeps the kernel's memory use bounded.
private def Checked (s n m : Nat) : Prop :=
  let block := (List.range' s n).flatMap row
  block.length = m ∧ block.all hasPredecessor = true

private theorem join {s n m k r : Nat} (h : Checked s n m) (t : Checked (s+n) k r) :
    Checked s (n+k) (m+r) := by
  unfold Checked at *
  dsimp only at *
  rw [← List.range'_append_1, List.flatMap_append, List.length_append,
    List.all_append, h.1, t.1, h.2, t.2]
  exact ⟨rfl, rfl⟩

private instance (s n m : Nat) : Decidable (Checked s n m) := by
  unfold Checked
  infer_instance

private theorem rows0 : Checked 0 16 33 := by decide +kernel
private theorem rows1 : Checked 16 16 73 := by decide +kernel
private theorem rows2 : Checked 32 16 105 := by decide +kernel
private theorem rows3 : Checked 48 16 134 := by decide +kernel
private theorem rows4 : Checked 64 16 159 := by decide +kernel
private theorem rows5 : Checked 80 16 148 := by decide +kernel
private theorem rows6 : Checked 96 11 41 := by decide +kernel

private theorem checked : points.length = 693 ∧ points.all hasPredecessor = true := by
  unfold points
  rw [List.range_eq_range']
  exact join rows0 (join rows1 (join rows2 (join rows3 (join rows4 (join rows5 rows6)))))

private theorem rows_nodup {ys : List Nat} (h : ys.Nodup) :
    (ys.flatMap row).Nodup := by
  induction ys with
  | nil => exact List.Pairwise.nil
  | cons y ys ih =>
    obtain ⟨absent, rest⟩ := List.nodup_cons.mp h
    rw [List.flatMap_cons, List.nodup_append]
    refine ⟨?_, ih rest, ?_⟩
    · apply List.Pairwise.filter
      apply List.pairwise_map.mpr
      apply List.nodup_range.imp
      intro a b ne eq
      exact ne (Int.ofNat_inj.mp (congrArg Prod.fst eq))
    · intro a ha b hb eq
      obtain ⟨x, _, rfl⟩ := List.mem_map.mp (List.mem_filter.mp ha).1
      obtain ⟨v, hv, hv'⟩ := List.mem_flatMap.mp hb
      obtain ⟨u, _, rfl⟩ := List.mem_map.mp (List.mem_filter.mp hv').1
      have yv : y = v := Int.ofNat_inj.mp (congrArg Prod.snd eq)
      exact absent (yv.symm ▸ hv)

theorem prefix_height {p : Point} (h : Disk 11375 p) : p.2 < 107 := by
  apply Int.lt_of_not_ge
  intro bad
  have hhi := sq_mono (by decide : (0 : Int) ≤ 107) bad
  have := sq_nonneg p.1
  have bound := h.2
  unfold normSq at bound
  omega

private theorem mem_points {p : Point} : p ∈ points ↔ Disk 11375 p := by
  simp only [points, row, List.mem_flatMap, List.mem_filter, List.mem_map, List.mem_range,
    Bool.and_eq_true, decide_eq_true_eq, prime_iff]
  constructor
  · rintro ⟨_, _, _, h, hp⟩
    exact ⟨hp, h⟩
  · rintro ⟨hp, h⟩
    have hsmall := prefix_height ⟨hp, h⟩
    have := hp.2
    refine ⟨p.2.toNat, by omega, ⟨p.1.toNat, by omega, ?_⟩, h, hp⟩
    exact Prod.ext (by dsimp; omega) (by dsimp; omega)

/-- The closed disk, counting its folded primes once each. -/
theorem disk_count : Counts (Disk 11375) 693 :=
  ⟨points, rows_nodup List.nodup_range, fun _ => mem_points, checked.1⟩

theorem collar_iff {n : Int} : SqrtSumLE n (101^2) 32 ↔ n ≤ 11375 := by
  have hi : SqrtSumLE 11375 (101^2) 32 := by decide
  have lo : ¬SqrtSumLE 11376 (101^2) 32 := by decide
  constructor
  · intro h
    exact Int.le_of_not_gt (fun lt => lo (h.mono (by decide) (by decide)
      (by omega) (Int.le_refl _) (Int.le_refl _)))
  · exact fun h => hi.mono (by decide) (by decide) h (Int.le_refl _) (Int.le_refl _)

theorem collar_count {R : Int} (hR : 107 ≤ R) :
    Counts (Inner (Oct GPrime) 32 101 R) 59 := by
  have top : G 11375 = 693 := (OctantCount.disk_count _).unique disk_count
  have h := interval_count 10201 11375 (by decide)
  rw [top, show 10201 - (1 : Nat) = 10200 by decide, Replay32.omitted] at h
  obtain ⟨ps, nd, mem, len⟩ := h
  refine ⟨ps, nd, ?_, len⟩
  intro p
  rw [mem, Inner, Ring, collar_iff]
  have hi := sq_mono (by decide : (0 : Int) ≤ 107) hR
  constructor
  · rintro ⟨hp, l, u⟩
    exact ⟨⟨hp, l, by omega⟩, u⟩
  · exact fun ⟨⟨hp, l, _⟩, u⟩ => ⟨hp, l, u⟩

/-! ## Walking to a point of the prefix -/

/-- A strictly outward jump from zero or from a closer point of the disk. -/
def Outward (K : Int) (p q : Point) : Prop :=
  Edge (fun z => z = (0, 0) ∨ Disk 11375 z) K p q ∧ normSq p < normSq q

private theorem step_of_test {p q : Point} {K : Int} (hp : Disk 11375 p)
    (test : predecessor p q K = true) : Outward K q p := by
  simp only [predecessor, Bool.and_eq_true, decide_eq_true_eq, Bool.or_eq_true, beq_iff_eq,
    prime_iff] at test
  obtain ⟨⟨hjump, hlt⟩, hq⟩ := test
  refine ⟨⟨hq.imp_right (fun h => ⟨h, Int.le_trans (Int.le_of_lt hlt) hp.2⟩),
    .inr hp, ?_, hjump⟩, hlt⟩
  rintro rfl
  omega

theorem closer {p : Point} (hp : Disk 11375 p) :
    p = (0, 79) ∨ ∃ q, Outward 25 q p := by
  have valid := List.all_eq_true.mp checked.2 p (mem_points.mpr hp)
  simp only [hasPredecessor, Bool.or_eq_true, beq_iff_eq, List.any_eq_true] at valid
  exact valid.imp_right fun ⟨d, _, h⟩ => ⟨Local.move p d, step_of_test hp h⟩

theorem jump26 : Outward 26 (1, 74) (0, 79) := by
  have h : prime (0, 79) = true := by decide +kernel
  exact step_of_test ⟨(prime_iff _).mp h, by decide⟩ (by decide +kernel)

/-- In this small disk, repeated inward steps always suffice. Reversing them
    gives a strictly outward walk. The bound 26 works for all 693 starts. -/
theorem outward_route {p : Point} {K : Int} (hk : 26 ≤ K) (hp : Disk 11375 p) :
    Reach (Outward K) (0, 0) p := by
  have step {p : Point} (h : Disk 11375 p) : ∃ q, Outward K q p := by
    have e : ∃ q, Outward 26 q p := by
      rcases closer h with rfl | ⟨q, ⟨src, dst, ne, near⟩, lt⟩
      · exact ⟨_, jump26⟩
      · exact ⟨q, ⟨src, dst, ne, by omega⟩, lt⟩
    obtain ⟨q, ⟨src, dst, ne, near⟩, lt⟩ := e
    exact ⟨q, ⟨src, dst, ne, by omega⟩, lt⟩
  generalize h : (normSq p).toNat = n
  induction n using Nat.strongRecOn generalizing p with
  | ind n ih =>
    obtain ⟨q, e⟩ := step hp
    apply Reach.step _ e
    rcases e.1.1 with rfl | hq
    · exact .refl
    · have := e.2
      have := normSq_nonneg q
      exact ih _ (by omega) hq rfl

theorem prefix_reached {p : Point} (hp : Disk 11375 p) :
    OriginReach (Disk 11375) 32 p :=
  (outward_route (K := 32) (by decide) hp).mono fun _ _ h => h.1

theorem prefix_full {p : Point} (hp : Disk 11375 p) :
    OriginReach GPrime 32 p := by
  have h := prefix_reached hp
  exact h.mono fun _ _ e =>
    ⟨e.1.imp_right (fun t => t.1.1), e.2.1.imp_right (fun t => t.1.1), e.2.2⟩

theorem inner_reached {p : Point} {R : Int} (hp : Inner (Oct GPrime) 32 101 R p) :
    OriginReach GPrime 32 p :=
  prefix_full ⟨hp.1.1, collar_iff.mp hp.2⟩

/-! ## Why one extra unit of squared jump length matters

The single exception to strict descent at K = 25 is 79i. It is
reachable. The last jump must point inwards, even in the full plane.
-/

/-- Successive landings after zero. -/
def detour : List Point :=
  [(0,3), (0,7), (0,11), (2,15), (0,19), (0,23), (2,27), (0,31),
   (2,35), (3,38), (5,42), (5,46), (7,50), (10,53), (8,57), (10,61),
   (8,65), (5,68), (5,72), (4,75), (4,79), (0,79)]

def Start (p : Point) := p = (0, 0) ∨ GPrime p

private instance (K : Int) (p q : Point) : Decidable (Edge Start K p q) := by
  letI := decidePrime
  unfold Edge Start GPrime Gaussian
  infer_instance

theorem detour_steps :
    detour.length = 22 ∧ ∀ e ∈ ((0, 0) :: detour).zip detour,
      Edge Start 20 e.1 e.2 ∧ (normSq e.1 < normSq e.2 ↔ e.2 ≠ (0, 79)) := by
  exact ⟨by decide, by decide +kernel⟩

private theorem traverse {x : Point} {xs : List Point}
    (ok : ∀ e ∈ (x :: xs).zip xs, Edge Start 20 e.1 e.2) :
    Reach (Edge Start 20) x (xs.getLastD x) := by
  induction xs generalizing x with
  | nil => exact .refl
  | cons y ys ih =>
    rw [List.zip_cons_cons] at ok
    rw [List.getLastD_cons]
    exact (Reach.single (ok _ List.mem_cons_self)).trans
      (ih fun _ h => ok _ (List.mem_cons_of_mem _ h))

theorem reachable_79 : OriginReach GPrime 25 (0, 79) := by
  have path : OriginReach GPrime 20 (0, 79) :=
    traverse (x := (0, 0)) (xs := detour) fun e he => (detour_steps.2 e he).1
  exact path.mono fun _ _ h => ⟨h.1, h.2.1, h.2.2.1, Int.le_trans h.2.2.2 (by decide)⟩

def neighbours : List Point :=
  [(-4,79), (-4,81), (-3,82), (0,83), (3,82), (4,79), (4,81)]

theorem neighbours_iff (p : Point) :
    Edge Start 25 p (0, 79) ↔ p ∈ neighbours := by
  have list : ((Local.box 5).map (Local.move (0, 79))).filter
      (fun q => decide (Edge Start 25 q (0, 79))) = neighbours := by decide +kernel
  rw [← list, List.mem_filter, decide_eq_true_eq]
  refine ⟨fun h => ⟨?_, h⟩, And.right⟩
  have bound := bounds_of_distSq (C := 5) (by decide) (by decide) h.2.2.2
  apply List.mem_map.mpr
  refine ⟨Local.offset (0, 79) p, ?_, Local.move_offset _ _⟩
  rw [Local.box, List.mem_flatMap]
  exact ⟨_, (Local.axis_mem _ _).mpr bound.1, List.mem_map.mpr
    ⟨_, (Local.axis_mem _ _).mpr bound.2, rfl⟩⟩

theorem forced_inward {p : Point} (h : Edge Start 25 p (0, 79)) :
    normSq (0, 79) < normSq p :=
  (by decide : ∀ q ∈ neighbours, normSq (0, 79) < normSq q) p ((neighbours_iff p).mp h)

theorem no_nondecreasing_route :
    ¬ Reach (fun p q => Edge Start 25 p q ∧ normSq p ≤ normSq q) (0, 0) (0, 79) := by
  intro path
  cases path with
  | step _ e => exact (Int.not_le.mpr (forced_inward e.1)) e.2

/-- To reach *every* point of this finite prefix without ever moving
    inwards, the exact squared jump threshold is 26. -/
theorem monotone_threshold {K : Int} :
    (∀ p, Disk 11375 p →
      Reach (fun x y => Edge Start K x y ∧ normSq x ≤ normSq y) (0, 0) p) ↔ 26 ≤ K := by
  constructor
  · intro h
    apply Int.le_of_not_gt
    intro small
    have point : Disk 11375 (0, 79) := jump26.1.2.1.resolve_left (by decide)
    apply no_nondecreasing_route
    exact (h _ point).mono fun _ _ e =>
      ⟨⟨e.1.1, e.1.2.1, e.1.2.2.1, Int.le_trans e.1.2.2.2 (by omega)⟩, e.2⟩
  · intro h p hp
    have start {x : Point} (hx : x = (0, 0) ∨ Disk 11375 x) : Start x :=
      hx.imp_right fun t => t.1.1
    exact (outward_route h hp).mono fun _ _ e =>
      ⟨⟨start e.1.1, start e.1.2.1, e.1.2.2⟩, Int.le_of_lt e.2⟩

end TileOp.Source32
