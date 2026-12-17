import TileOp.Theorem
import TileOp.Boundary

/-!
# Small examples in the paper

These checks use the same Gaussian-prime predicate, closed jump condition,
integer grid and moving frontier as the proof. Each example states which
coordinates or reports it starts from. None uses a historical run result.
-/

namespace TileOp.Examples

open Radial

/-! ## The first jumps (§§1.1–1.2) -/

private instance (p : Point) : Decidable (GPrime p) := by
  letI := Annulus.trialPrime
  unfold GPrime Gaussian
  infer_instance

theorem on_and_off_axis :
    GPrime (2,1) ∧ GPrime (2,-1) ∧ ¬ GPrime (5,0) ∧
    ((2*2 - 1*(-1), 2*(-1) + 1*2) : Point) = (5,0) ∧
    GPrime (3,0) ∧ GPrime (7,0) ∧ GPrime (11,0) ∧ ¬ GPrime (0,0) := by
  decide +kernel

theorem reflections :
    let orbit : List Point := [(1,2),(1,-2),(-1,2),(-1,-2),(2,1),(2,-1),(-2,1),(-2,-1)]
    orbit.Nodup ∧ ∀ p ∈ orbit, GPrime p ∧ fold p = (1,2) := by
  decide +kernel

theorem jumps :
    Edge GPrime 36 (10,19) (16,19) ∧
    GPrime (10,27) ∧ ¬ Edge GPrime 36 (10,19) (10,27) ∧
    distSq (10,19) (16,19) = 36 ∧ distSq (10,19) (10,27) = 64 := by
  unfold Edge
  decide +kernel

/-- All marked points of the introductory lattice and jump diagrams.
    The centre p is omitted from its own neighbour list. -/
def window (x y w h : Nat) : List Point :=
  (List.range' x w).flatMap fun (a : Nat) =>
    (List.range' y h).map fun (b : Nat) => ((a : Int), (b : Int))

def marked (x y w h : Nat) := (window x y w h).filter fun p => decide (GPrime p)

def neighbours := (marked 2 11 17 19).filter fun q =>
  decide ((10,19) ≠ q ∧ distSq (10,19) q ≤ 36)

theorem neighbours_iff (q : Point) : q ∈ neighbours ↔ Edge GPrime 36 (10,19) q := by
  rw [neighbours, marked, List.mem_filter, List.mem_filter, decide_eq_true_eq, decide_eq_true_eq]
  constructor
  · rintro ⟨⟨_, prime⟩, jump⟩
    exact ⟨jumps.1.1, prime, jump⟩
  · rintro ⟨_, prime, jump⟩
    refine ⟨⟨?_,prime⟩,jump⟩
    have range := bounds_of_distSq (C := 6) (by decide) (by decide) jump.2
    simp only [window, List.mem_flatMap, List.mem_range', List.mem_map]
    refine ⟨q.1.toNat, ⟨q.1.toNat-2, by omega, by omega⟩, q.2.toNat,
      ⟨q.2.toNat-11, by omega, by omega⟩, ?_⟩
    exact Prod.ext (by simp; omega) (by simp; omega)

theorem introductory_counts :
    (marked 0 0 6 6).length = 13 ∧ (marked 2 11 17 19).length = 61 ∧
    neighbours.Nodup ∧ neighbours.length = 23 := by decide +kernel

/-! ## A crossing and its grid (§§3.1 and 3.3) -/

/-- Divisors sufficient to test every norm smaller than 129². Their
    coverage is checked below. They need not themselves be certified primes. -/
def divisors : List Nat :=
  [2,3,5,7,11,13,17,19,23,29,31,37,41,43,47,53,59,61,67,71,
   73,79,83,89,97,101,103,107,109,113,127]

def trial (n : Nat) : Bool :=
  decide (2 ≤ n) && divisors.all fun d => decide (n ≤ d ∨ ¬ d ∣ n)

theorem trial_iff {n : Nat} (bound : n < 129 * 129) : trial n = true ↔ IsPrime n := by
  rw [trial, Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true]
  have coverage : ∀ d : Fin 129, 2 ≤ d.val → ∃ p ∈ divisors, p ∣ d.val := by decide +kernel
  have proper : ∀ p ∈ divisors, 2 ≤ p := by decide +kernel
  constructor
  · rintro ⟨hn, ok⟩
    apply Boundary.prime_by_trial (m := min n 129) hn
    · rw [Nat.min_def]
      split
      · simpa using Nat.mul_lt_mul_of_pos_right (show 1 < n by omega) (show 0 < n by omega)
      · exact bound
    · intro d lo div
      obtain ⟨lt, high⟩ := Nat.lt_min.mp d.isLt
      obtain ⟨p,hp,hd⟩ := coverage ⟨d.val,high⟩ lo
      have le := Nat.le_of_dvd (show 0 < d.val by omega) hd
      have h := (of_decide_eq_true (ok p hp)).resolve_right (fun bad => bad (Nat.dvd_trans hd div))
      omega
  · rintro ⟨hn, prime⟩
    refine ⟨hn, fun d hd => decide_eq_true ?_⟩
    have := proper d hd
    by_cases h : d ∣ n
    · rcases prime d h with eq | eq <;> omega
    · exact .inr h

def shell : Annulus :=
  ⟨36, 48, 112, 16, by decide, by decide, by decide,
    by change 2 * Grid.floorRoot 36 < 16
       rw [Annulus.margin_eq (n := 36) (c := 6) (by decide) (by decide)]
       decide, by decide⟩

def route : List Point :=
  [(34,41), (39,44), (39,50), (42,55), (47,58), (50,63),
   (52,67), (55,72), (59,76), (64,79), (64,85)]

theorem route_valid : shell.Witness route :=
  (shell.checkSmall_iff route).mp (by decide +kernel)

theorem route_spans (A : shell.Reports) : (shell.scan A shell.columns).span :=
  (shell.exact_verdict A).mpr (shell.witness_crossing route_valid)

/-- Count in short runs of consecutive rows. The last block includes row
    112. Larger rows cannot pass the outer-circle test. -/
def block (i : Nat) : List (Nat × Nat) :=
  (List.range' (i*4) 4).flatMap fun y =>
    ((List.range (y+1)).filter fun x => decide (48*48 ≤ x*x+y*y ∧ x*x+y*y ≤ 112*112)).map
      (fun x => (x,y))

def dot (p : Nat × Nat) : Bool :=
  let (x,y) := p
  if x = 0 then trial y && decide (y % 4 = 3) else trial (x*x+y*y)

def lattice := (List.range 29).flatMap block
def dots := lattice.filter dot

def embed (p : Nat × Nat) : Point := (p.1,p.2)
def inner (p : Nat × Nat) := decide (SqrtSumLE (normSq (embed p)) (48^2) 36)
def outer (p : Nat × Nat) := decide (SqrtSumLE (112^2) (normSq (embed p)) 36)

def counts (i : Nat) :=
  let ps := (block i).filter dot
  ((block i).length, ps.length, (ps.filter inner).length, (ps.filter outer).length)

private theorem mem_block {i x y : Nat} :
    (x,y) ∈ block i ↔ i*4 ≤ y ∧ y < i*4+4 ∧ Grid.InOctant 48 112 x y := by
  simp only [block,List.mem_flatMap,List.mem_map,List.mem_filter,List.mem_range',
    List.mem_range,decide_eq_true_eq,Prod.mk.injEq]
  constructor
  · rintro ⟨z, ⟨n,hn,eq⟩, a, ⟨lt,lo,hi⟩, rfl, rfl⟩
    exact ⟨by omega,by omega,by omega,lo,hi⟩
  · rintro ⟨lo,hi,xy,bounds⟩
    exact ⟨y, ⟨y-i*4, by omega, by omega⟩, x, ⟨by omega, bounds⟩, rfl, rfl⟩

theorem lattice_iff (x y : Nat) : (x,y) ∈ lattice ↔ Grid.InOctant 48 112 x y := by
  simp only [lattice, List.mem_flatMap, List.mem_range, mem_block]
  refine ⟨fun ⟨_,_,_,_,h⟩ => h, fun h => ?_⟩
  have := h.bound
  exact ⟨y/4,by omega,by omega,by omega,h⟩

theorem unique : lattice.Nodup ∧ dots.Nodup := by
  suffices h : lattice.Nodup from ⟨h, List.Pairwise.filter _ h⟩
  rw [lattice, List.Nodup, List.pairwise_flatMap]
  constructor
  · intro i _
    rw [block, List.pairwise_flatMap]
    constructor
    · intro y _
      rw [List.pairwise_map]
      refine List.Pairwise.imp ?_ (List.Pairwise.filter _ List.nodup_range)
      exact fun ne eq => ne (congrArg Prod.fst eq)
    · refine List.Pairwise.imp ?_ (List.nodup_range' 1)
      rintro a b ne x hx y hy eq
      obtain ⟨_, _, rfl⟩ := List.mem_map.mp hx
      obtain ⟨_, _, rfl⟩ := List.mem_map.mp hy
      exact ne (congrArg Prod.snd eq)
  · refine List.Pairwise.imp ?_ List.nodup_range
    rintro a b ne ⟨x,y⟩ hx z hz rfl
    obtain ⟨la,ha,_⟩ := mem_block.mp hx
    obtain ⟨lb,hb,_⟩ := mem_block.mp hz
    omega

theorem dots_iff (x y : Nat) :
    (x,y) ∈ dots ↔ shell.graph.point ((x : Int), (y : Int)) := by
  have sq : normSq ((x : Int), (y : Int)) = ((x*x + y*y : Nat) : Int) := by
    simp [normSq, Int.pow_succ]
  have graph : shell.graph.point ((x : Int), (y : Int)) ↔
      Grid.InOctant 48 112 x y ∧ GPrime ((x : Int), (y : Int)) := by
    change Ring (Oct GPrime) 48 112 _ ↔ _
    simp only [Ring, Oct, sq, Grid.InOctant]
    constructor
    · rintro ⟨⟨p,_,xy⟩,lo,hi⟩
      exact ⟨⟨by omega,by omega,by omega⟩,p⟩
    · rintro ⟨⟨xy,lo,hi⟩,p⟩
      exact ⟨⟨p,by omega,by omega⟩,by omega,by omega⟩
  rw [dots, List.mem_filter, lattice_iff, graph]
  apply and_congr_right
  intro h
  have hy := h.bound
  obtain ⟨xy,_,hi⟩ := h
  by_cases hx : x = 0
  · subst x
    simp [dot, GPrime, Gaussian, trial_iff (by omega : y < 129 * 129)]
  · have yp : y ≠ 0 := by omega
    simp [dot, GPrime, Gaussian, sq, hx, yp, trial_iff (by omega : x*x+y*y < 129*129)]
    rw [← Int.natCast_mul, ← Int.natCast_mul, ← Int.natCast_add, Int.toNat_natCast]

theorem collars (x y : Nat) :
    ((x,y) ∈ dots.filter inner ↔ Inner (Oct GPrime) 36 48 112 (embed (x,y))) ∧
    ((x,y) ∈ dots.filter outer ↔ Outer (Oct GPrime) 36 48 112 (embed (x,y))) := by
  simp only [List.mem_filter, inner, outer, decide_eq_true_eq, dots_iff]
  exact ⟨Iff.rfl, Iff.rfl⟩

-- Avoid keeping several large kernel reductions in memory at once.
section
set_option Elab.async false

private theorem c0 : counts 0 = (0,0,0,0) := by decide +kernel
private theorem c1 : counts 1 = (0,0,0,0) := by decide +kernel
private theorem c2 : counts 2 = (0,0,0,0) := by decide +kernel
private theorem c3 : counts 3 = (0,0,0,0) := by decide +kernel
private theorem c4 : counts 4 = (0,0,0,0) := by decide +kernel
private theorem c5 : counts 5 = (0,0,0,0) := by decide +kernel
private theorem c6 : counts 6 = (0,0,0,0) := by decide +kernel
private theorem c7 : counts 7 = (0,0,0,0) := by decide +kernel
private theorem c8 : counts 8 = (4,1,1,0) := by decide +kernel
private theorem c9 : counts 9 = (33,3,3,0) := by decide +kernel
private theorem c10 : counts 10 = (72,12,8,0) := by decide +kernel
private theorem c11 : counts 11 = (125,19,10,0) := by decide +kernel
private theorem c12 : counts 12 = (202,31,14,0) := by decide +kernel
private theorem c13 : counts 13 = (218,32,4,0) := by decide +kernel
private theorem c14 : counts 14 = (234,36,0,0) := by decide +kernel
private theorem c15 : counts 15 = (250,35,0,0) := by decide +kernel
private theorem c16 : counts 16 = (266,40,0,0) := by decide +kernel
private theorem c17 : counts 17 = (282,40,0,0) := by decide +kernel
private theorem c18 : counts 18 = (298,40,0,0) := by decide +kernel
private theorem c19 : counts 19 = (314,40,0,1) := by decide +kernel
private theorem c20 : counts 20 = (310,50,0,4) := by decide +kernel
private theorem c21 : counts 21 = (291,40,0,6) := by decide +kernel
private theorem c22 : counts 22 = (271,39,0,4) := by decide +kernel
private theorem c23 : counts 23 = (248,37,0,8) := by decide +kernel
private theorem c24 : counts 24 = (222,27,0,7) := by decide +kernel
private theorem c25 : counts 25 = (191,24,0,9) := by decide +kernel
private theorem c26 : counts 26 = (152,19,0,17) := by decide +kernel
private theorem c27 : counts 27 = (93,15,0,15) := by decide +kernel
private theorem c28 : counts 28 = (1,0,0,0) := by decide +kernel

theorem picture_counts :
    lattice.length = 4077 ∧ dots.length = 580 ∧
    (dots.filter inner).length = 40 ∧ (dots.filter outer).length = 71 := by
  unfold dots lattice
  simp only [List.filter_flatMap, List.length_flatMap]
  change ((List.range 29).map fun i => (counts i).1).sum = 4077 ∧
    ((List.range 29).map fun i => (counts i).2.1).sum = 580 ∧
    ((List.range 29).map fun i => (counts i).2.2.1).sum = 40 ∧
    ((List.range 29).map fun i => (counts i).2.2.2).sum = 71
  rw [show List.range 29 = [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,
    15,16,17,18,19,20,21,22,23,24,25,26,27,28] from rfl]
  simp only [List.map_cons, List.map_nil, c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,c10,c11,c12,c13,c14,
    c15,c16,c17,c18,c19,c20,c21,c22,c23,c24,c25,c26,c27,c28]
  decide

end

open Grid

/-- At (2,1) the cheap corner test passes. The octant cuts the square
    down to (32,32), which lies inside the inner circle. -/
theorem screened_out :
    cornerScreen 48 112 16 2 1 = true ∧ ¬ Active 48 112 16 2 1 := by
  refine ⟨by decide, ?_⟩
  rintro ⟨x, y, ⟨xy, lo, _⟩, ⟨left, _⟩, _, top⟩
  rw [show x = 32 by omega, show y = 32 by omega] at lo
  exact (by decide : ¬ 48 * 48 ≤ 32 * 32 + 32 * 32) lo

private theorem rejected {i j : Nat} (no : cornerScreen 48 112 16 i j = false) :
    ¬ Active 48 112 16 i j :=
  fun h => Bool.false_ne_true (no.symm.trans (corner_safe h))

/-- Two endpoint witnesses and the two adjacent failed rows
    determine a whole tower by the discrete interval theorem. -/
private theorem tower (i l h : Nat) (pos : 0 < l)
    (lo : Active 48 112 16 i l) (hi : Active 48 112 16 i h)
    (before : ¬ Active 48 112 16 i (l - 1))
    (after : cornerScreen 48 112 16 i (h + 1) = false) :
    rows 48 112 16 i = some (l, h) := by
  have hit (j : Nat) :=
    exact_enumeration (r := 48) (R := 112) (S := 16) (i := i) (j := j)
      (by decide) (by decide)
  have a := (hit l).mpr lo
  have b := (hit h).mpr hi
  have c : ¬ selects (l - 1) (rows 48 112 16 i) = true :=
    fun p => before ((hit _).mp p)
  have d : ¬ selects (h + 1) (rows 48 112 16 i) = true :=
    fun p => Bool.false_ne_true (after.symm.trans (corner_safe ((hit _).mp p)))
  cases res : rows 48 112 16 i with
  | none => simp [res, selects] at a
  | some pair =>
    obtain ⟨x, y⟩ := pair
    simp only [res, selects, decide_eq_true_eq] at a b c d
    rw [show x = l by omega, show y = h by omega]

theorem towers :
    rows 48 112 16 0 = some (2, 7) ∧
    rows 48 112 16 1 = some (2, 6) ∧
    rows 48 112 16 2 = some (2, 6) ∧
    rows 48 112 16 3 = some (2, 6) ∧
    rows 48 112 16 4 = some (3, 5) := by
  refine ⟨tower _ _ _ (by decide) ⟨0, 48, ?_⟩ ⟨0, 112, ?_⟩ (rejected (by decide)) (by decide),
    tower _ _ _ (by decide) ⟨16, 48, ?_⟩ ⟨16, 96, ?_⟩ (rejected (by decide)) (by decide),
    tower _ _ _ (by decide) ⟨32, 48, ?_⟩ ⟨32, 96, ?_⟩ screened_out.2 (by decide),
    tower _ _ _ (by decide) ⟨48, 48, ?_⟩ ⟨48, 96, ?_⟩ (rejected (by decide)) (by decide),
    tower _ _ _ (by decide) ⟨64, 64, ?_⟩ ⟨64, 80, ?_⟩ (rejected (by decide)) (by decide)⟩
  all_goals unfold InOctant Band; decide

theorem columns : columnCount 112 16 = 5 :=
  shell.columns_eq (m := 4) (by decide) (by decide)

theorem jobs : jobCount 48 112 16 = 24 ∧ firstId 48 112 16 3 = 16 ∧
    ∀ t : Job 48 112 16, t.col = 3 → t.row = 5 → t.number = 19 := by
  obtain ⟨a,b,c,d,e⟩ := towers
  simp [jobCount, columns, firstId, height, a, b, c, d, e]
  intro t ht hr
  simp [Job.number, ht, hr, firstId, height, rowStart, a, b, c, d]

def identified (i j id : Nat) := ∃ t : Job 48 112 16, t.col = i ∧ t.row = j ∧ t.number = id

theorem highlighted_jobs :
    identified 0 7 5 ∧ identified 3 2 16 ∧ identified 3 5 19 ∧ identified 4 3 21 := by
  obtain ⟨a,b,c,d,e⟩ := towers
  have find (i j m : Nat) (hit : selects j (rows 48 112 16 i) = true)
      (id : firstId 48 112 16 i + (j - rowStart 48 112 16 i) = m) :
      identified i j m :=
    ⟨⟨i, j, (exact_enumeration (by decide) (by decide)).mp hit⟩, rfl, rfl, id⟩
  refine ⟨find _ _ _ ?_ ?_, find _ _ _ ?_ ?_, find _ _ _ ?_ ?_, find _ _ _ ?_ ?_⟩
  all_goals simp [firstId, height, rowStart, a, b, c, d, e, selects]

def siteAt (i j x y : Nat) : Prop := InOctant 48 112 x y ∧ Band 16 i x ∧ Band 16 j y

/-- Three tiles have only a single lattice witness. The other active
    tiles have two explicit witnesses with consecutive first coordinates. -/
theorem boundary_contacts :
    (∀ x y, siteAt 0 7 x y ↔ x = 0 ∧ y = 112) ∧
    (∀ x y, siteAt 3 2 x y ↔ x = 48 ∧ y = 48) ∧
    (∀ x y, siteAt 4 3 x y ↔ x = 64 ∧ y = 64) ∧
    (∀ t : Job 48 112 16, t.number ≠ 5 → t.number ≠ 16 → t.number ≠ 21 →
      ∃ x y u v, siteAt t.col t.row x y ∧ siteAt t.col t.row u v ∧ x ≠ u) := by
  refine ⟨?_, ?_, ?_, ?_⟩
  · intro x y
    constructor
    · rintro ⟨r, _, lo, _⟩
      have hy := r.bound
      have eq : y = 112 := by omega
      have h := r.2.2
      rw [eq] at h
      exact ⟨le_of_square_le (b := 0) (by omega) |> Nat.eq_zero_of_le_zero, eq⟩
    · rintro ⟨rfl, rfl⟩
      unfold siteAt InOctant Band; decide
  · intro x y
    constructor
    · rintro ⟨⟨xy, _⟩, ⟨lo, _⟩, _, hi⟩
      omega
    · rintro ⟨rfl, rfl⟩
      unfold siteAt InOctant Band; decide
  · intro x y
    constructor
    · rintro ⟨⟨xy, _⟩, ⟨lo, _⟩, _, hi⟩
      omega
    · rintro ⟨rfl, rfl⟩
      unfold siteAt InOctant Band; decide
  · intro t a b c
    have col := t.col_lt (by decide) (by decide)
    rw [columns] at col
    have rg := (exact_enumeration (by decide) (by decide)).mpr t.active
    obtain ⟨p,q,r,s,z⟩ := towers
    have bounds : t.row < 8 ∧
        (t.col ≤ 2 ∧ 2 ≤ t.row ∧ t.row ≤ 6 ∨
         t.col = 3 ∧ 3 ≤ t.row ∧ t.row ≤ 6 ∨
         t.col = 4 ∧ 4 ≤ t.row ∧ t.row ≤ 5) := by
      have : t.col = 0 ∨ t.col = 1 ∨ t.col = 2 ∨ t.col = 3 ∨ t.col = 4 := by omega
      rcases this with h | h | h | h | h <;>
        simp [h, p,q,r,s,z, selects, Job.number, firstId, height, rowStart] at rg a b c <;>
        omega
    have pair : ∀ i : Fin 5, ∀ j : Fin 8,
        (i.val ≤ 2 ∧ 2 ≤ j.val ∧ j.val ≤ 6 ∨
         i.val = 3 ∧ 3 ≤ j.val ∧ j.val ≤ 6 ∨
         i.val = 4 ∧ 4 ≤ j.val ∧ j.val ≤ 5) →
      siteAt i.val j.val (i.val * 16) (max 48 (j.val * 16)) ∧
      siteAt i.val j.val (i.val * 16 + 1) (max 48 (j.val * 16 + 1)) := by
      unfold siteAt InOctant Band
      decide +kernel
    have w := pair ⟨t.col, col⟩ ⟨t.row, bounds.1⟩ bounds.2
    exact ⟨_, _, _, _, w.1, w.2, Nat.ne_of_lt (Nat.lt_succ_self _)⟩

/-! ## Two proof illustrations (§§4.2 and 4.6) -/

namespace Geometry

/-- Heights in the illustrated column. At b = 4 a single point also
    belongs to the lower row. Missing that contact loses an entire job. -/
theorem heights : Bounds (Projected 5 16 4 1) 4 15 := by
  refine ⟨by decide, fun b => ⟨?_,fun h => ?_⟩⟩
  · rintro ⟨a,ring,band⟩
    have := ring.bound
    have ha := ring.1
    have bound := ring.2.2
    unfold Band at band
    have four : 4 * 4 ≤ a * a := Nat.mul_self_le_mul_self (by omega)
    have lt : b < 16 := by
      apply Nat.lt_of_not_ge
      intro high
      have big := Nat.mul_self_le_mul_self high
      omega
    omega
  · exact projection_interval (by decide)
      (u := 4) (v := 15)
      ⟨4,by unfold InOctant Band; decide⟩
      ⟨4,by unfold InOctant Band; decide⟩ h.1 h.2

theorem four_rows : Bounds (Active 5 16 4 1) 0 3 ∧
    ∀ x y, (InOctant 5 16 x y ∧ Band 4 1 x ∧ Band 4 0 y) ↔ (x = 4 ∧ y = 4) := by
  refine ⟨row_bounds (by decide) heights, ?_⟩
  intro x y
  constructor
  · rintro ⟨⟨xy,_⟩,⟨lo,_⟩,_,hi⟩
    omega
  · rintro ⟨rfl,rfl⟩
    unfold InOctant Band
    decide

/-- Only the radii are drawn here. These are not prime locations. -/
def radii : List Nat := [0,3,6,10,12,9,7,10,14,12,16,20,23,26,28]

def atIndex (i : Nat) := radii[i]?.getD 0

/-- The first visit to the outer collar is at index 13. The last
    previous point below the inner circle is at index 6. -/
theorem last_entry :
    radii.length = 15 ∧
    (∀ i : Fin 14, Near 4 (atIndex i.val) (atIndex (i.val+1))) ∧
    (∀ i : Fin 13, atIndex i.val < 25) ∧
    atIndex 6 < 9 ∧ 9 ≤ atIndex 7 ∧ atIndex 7 < 13 ∧
    (∀ i : Fin 14, 7 ≤ i.val → 9 ≤ atIndex i.val ∧ atIndex i.val ≤ 29) ∧
    25 ≤ atIndex 13 ∧ atIndex 13 < 29 := by
  unfold Near
  decide +kernel

end Geometry

/-! ## A reduced sieve (§3.2.1)

The drawing uses just 2, 3 and 5. This fixture is independent of the
production table and its primality routine. -/

namespace SieveExample

inductive Outcome
  | sieved | clipped | composite | accepted
  deriving DecidableEq

open Outcome

def outcome (x y : Nat) : Outcome :=
  let n := x*x + y*y
  if 2 ∣ n ∨ 3 ∣ n ∨ 5 ∣ n then sieved
  else if n < 116*116 ∨ 128*128 < n then clipped
  else if trial n then accepted else composite

/-- Acceptance anywhere in the illustrated halo means exactly a prime
    in the clipped octant, including both circular boundaries. -/
theorem accepted_iff {x y : Nat}
    (hx : 50 ≤ x ∧ x ≤ 66) (hy : 100 ≤ y ∧ y ≤ 116) :
    outcome x y = accepted ↔ Ring (Oct GPrime) 116 128 ((x : Int), (y : Int)) := by
  have n : normSq ((x : Int), (y : Int)) = ((x*x + y*y : Nat) : Int) := by
    simp [normSq, Int.pow_succ]
  have hx0 : (x : Int) ≠ 0 := by omega
  have hy0 : (y : Int) ≠ 0 := by omega
  have rate : 116 * 116 ≤ x * x + y * y → IsPrime (x*x+y*y) →
      ¬ (2 ∣ x*x+y*y ∨ 3 ∣ x*x+y*y ∨ 5 ∣ x*x+y*y) := by
    intro lo prime h
    rcases h with d | d | d
    · have := prime.2 _ d; omega
    · have := prime.2 _ d; omega
    · have := prime.2 _ d; omega
  simp only [Ring, Oct, GPrime, Gaussian, n, hx0, hy0, ne_eq, not_false_eq_true,
    true_and, false_and, or_false, Int.toNat_natCast]
  unfold outcome
  dsimp only
  split
  · rename_i div
    exact ⟨(fun e => by cases e), fun h => False.elim (rate (by omega) h.1.1 div)⟩
  split
  · exact ⟨(fun e => by cases e), fun _ => by omega⟩
  have bound : x*x+y*y < 129 * 129 := by omega
  split
  · rename_i ok
    exact ⟨fun _ => ⟨⟨(trial_iff bound).mp ok, by omega, by omega⟩, by omega, by omega⟩,
      fun _ => rfl⟩
  · rename_i no
    exact ⟨(fun e => by cases e), fun h => False.elim (no ((trial_iff bound).mpr h.1.1))⟩

def sites : List Outcome :=
  (List.range' 100 17).flatMap fun y => (List.range' 50 17).map fun x => outcome x y

theorem counts :
    sites.length = 289 ∧ sites.count sieved = 205 ∧ sites.count clipped = 26 ∧
    sites.count composite = 30 ∧ sites.count accepted = 28 := by decide +kernel

theorem highlighted_column :
    ((List.range' 100 17).filter fun y => decide (outcome 51 y ≠ sieved)).map
      (fun y => (y, 51*51 + y*y, outcome 51 y)) =
      [(100,12601,clipped), (104,13417,clipped), (106,13837,composite),
       (110,14701,composite), (116,16057,accepted)] := by decide +kernel

def word (y : Nat) : Nat :=
  ((List.range 17).map fun x => if outcome (50+x) y = accepted then 2^x else 0).sum

theorem bitmap :
    (List.range' 100 17).map word =
      [2048,65536,32768,0,2080,20740,35328,260,32768,80,8832,1,32,1029,0,80,2] :=
  by decide +kernel

end SieveExample

/-! ## The three reports (§3.4 and Appendix B.1)

A label is local. Tagging each list with its own tile before zipping the
two sides makes equal slot numbers do the matching. -/

namespace Reports

open Frontier

inductive Node where
  | A (label : Nat) | B (label : Nat) | C (label : Nat)
  deriving DecidableEq

open Node

def ar := [1,2,1,3].map A
def bl := [2,2,3,1].map B
def br := [2,3].map B
def cl := [1,2].map C

def bridges := ar.zip bl ++ br.zip cl

def edge (x y : Node) : Prop := (x,y) ∈ bridges ∨ (y,x) ∈ bridges

instance (x y : Node) : Decidable (edge x y) := by unfold edge; infer_instance

def col : Node → Nat
  | .A _ => 0
  | .B _ => 1
  | .C _ => 2

def right (x : Node) := x ∈ ar ∨ x ∈ br

def six := [A 1, A 2, B 2, B 3, C 1, C 2]
def two := [A 3, B 1]

theorem pairs : ar.length = bl.length ∧ br.length = cl.length ∧
    bridges = [(A 1, B 2), (A 2, B 2), (A 1, B 3),
      (A 3, B 1), (B 2, C 1), (B 3, C 2)] := by decide

private theorem joined {x y : Node} (h : (x,y) ∈ bridges) :
    col x + 1 = col y ∧ right x ∧
    ((x ∈ six ∧ y ∈ six) ∨ (x ∈ two ∧ y ∈ two)) := by
  simp only [pairs.2.2, List.mem_cons, Prod.mk.injEq, List.not_mem_nil, or_false] at h
  rcases h with h | h | h | h | h | h <;> obtain ⟨rfl,rfl⟩ := h <;>
    unfold right <;> decide

def schedule : Schedule edge where
  col := col
  right := right
  symm _ _ h := Or.symm h
  adjacent x y e lt := by
    rcases e with f | b
    · exact ⟨(joined f).1, (joined f).2.1⟩
    · have := (joined b).1
      omega

def I (x : Node) := x = A 1
def O (x : Node) := x = C 1

/-- Every edge stays inside one of the two displayed sets. -/
private theorem closed {x y : Node} (h : edge x y) :
    (x ∈ six ↔ y ∈ six) ∧ (x ∈ two ↔ y ∈ two) := by
  have disjoint (u : Node) (a : u ∈ six) (b : u ∈ two) : False := by
    simp [six, two] at a b
    grind
  have f {u v : Node} (k : (u,v) ∈ bridges) :
      (u ∈ six ↔ v ∈ six) ∧ (u ∈ two ↔ v ∈ two) := by
    rcases (joined k).2.2 with ⟨a, b⟩ | ⟨a, b⟩
    · exact ⟨iff_of_true a b, iff_of_false (disjoint _ a) (disjoint _ b)⟩
    · exact ⟨iff_of_false (fun s => disjoint _ s a) (fun s => disjoint _ s b),
        iff_of_true a b⟩
  exact h.elim f (fun k => ⟨(f k).1.symm, (f k).2.symm⟩)

theorem components (x : Node) :
    (Reach edge (A 1) x ↔ x ∈ six) ∧ (Reach edge (A 3) x ↔ x ∈ two) := by
  constructor
  · constructor
    · intro h
      induction h with
      | refl => decide
      | step _ k ih => exact (closed k).1.mp ih
    · have b : Reach edge (A 1) (B 2) := Reach.single (by decide)
      have d : Reach edge (A 1) (B 3) := Reach.single (by decide)
      simp only [six, List.mem_cons, List.not_mem_nil, or_false]
      rintro (rfl | rfl | rfl | rfl | rfl | rfl)
      · exact .refl
      · exact b.step (by decide)
      · exact b
      · exact d
      · exact b.step (by decide)
      · exact d.step (by decide)
  · constructor
    · intro h
      induction h with
      | refl => decide
      | step _ k ih => exact (closed k).2.mp ih
    · simp only [two, List.mem_cons, List.not_mem_nil, or_false]
      rintro (rfl | rfl)
      · exact .refl
      · exact Reach.single (by decide)

theorem distinct : ¬ Reach edge (A 1) (B 1) :=
  fun h => (by decide : B 1 ∉ six) (((components _).1).mp h)

private theorem not_yet {n : Nat} (lt : n ≤ 2) : ¬ (run schedule I O n).span := by
  intro h
  obtain ⟨x, y, _, ⟨seen, isC⟩, _⟩ := (invariant schedule I O n).span.mp h
  change y = C 1 at isC
  rw [isC] at seen
  exact Nat.not_lt_of_ge lt seen

/-- The repeated label at positions one and three is one vertex. The
    first column alone contains no joins between distinct vertices. -/
theorem after_A :
    (∀ x y, (run schedule I O 1).same x y ↔ x ∈ ar ∧ x = y) ∧
    ¬ (run schedule I O 1).span := by
  have l (x : Node) : live schedule 1 x ↔ x ∈ ar := by
    cases x <;> simp [live, schedule, col, right, ar, br]
  have no (x y : Node) (h : edges schedule 1 x y) : False := by
    change col x < 1 ∧ col y < 1 ∧ _ at h
    rcases h with ⟨_, _, f | b⟩
    · have := (joined f).1; omega
    · have := (joined b).1; omega
  refine ⟨fun x y => ?_, not_yet (by decide)⟩
  rw [(invariant schedule I O 1).same, l x, l y]
  constructor
  · rintro ⟨a, _, path⟩
    cases path with
    | refl => exact ⟨a, rfl⟩
    | step _ h => exact False.elim (no _ _ h)
  · rintro ⟨a, rfl⟩
    exact ⟨a, a, .refl⟩

/-- B's surviving entries carry A's mark through a route which turns
    left. The unmarked pair A3 and B1 retires here. -/
theorem after_B :
    (∀ x, live schedule 2 x ↔ x = B 2 ∨ x = B 3) ∧
    (run schedule I O 2).same (B 2) (B 3) ∧
    (run schedule I O 2).inner (B 2) ∧ (run schedule I O 2).inner (B 3) ∧
    ¬ (run schedule I O 2).span := by
  have l (x : Node) : live schedule 2 x ↔ x = B 2 ∨ x = B 3 := by
    cases x <;> simp [live, schedule, col, right, ar, br]
  have b : Reach (edges schedule 2) (A 1) (B 2) :=
    Reach.single ⟨by decide, by decide, by decide⟩
  have d : Reach (edges schedule 2) (A 1) (B 3) :=
    Reach.single ⟨by decide, by decide, by decide⟩
  have bt : Reach (edges schedule 2) (B 2) (A 1) :=
    Reach.single ⟨by decide, by decide, by decide⟩
  have u : live schedule 2 (B 2) := (l _).mpr (.inl rfl)
  have v : live schedule 2 (B 3) := (l _).mpr (.inr rfl)
  have p : seen schedule 2 I (A 1) := ⟨by decide, rfl⟩
  have inv := invariant schedule I O 2
  exact ⟨l, (inv.same _ _).mpr ⟨u, v, bt.trans d⟩, (inv.inner _).mpr ⟨u, _, p, b⟩,
    (inv.inner _).mpr ⟨v, _, p, d⟩, not_yet (by decide)⟩

/-- The final right face is empty. The host has already latched the
    crossing before retiring the last component. -/
theorem after_C :
    (run schedule I O 3).span ∧ (∀ x, ¬ live schedule 3 x) := by
  have cover (x : Node) : schedule.col x < 3 := by cases x <;> simp [schedule, col]
  refine ⟨(complete schedule I O 3 cover).mpr ⟨A 1, C 1, rfl, rfl,
    (components (C 1)).1.mpr (by decide)⟩, ?_⟩
  intro x
  cases x <;> simp [live, schedule, col, right, ar, br]

end Reports

/-! ## One column split over storage units (Appendix B.2) -/

theorem nineteen_jobs :
    let columns := [3,10,2,4]
    let batches := [[0],[1],[2,3]]
    let chunks := [[3],[8,2],[6]]
    let slabs := [[[3]],[[3,3,2],[2]],[[3,3]]]
    batches.flatten = List.range 4 ∧ columns.sum = 19 ∧
    batches.map (fun b => (b.map (fun i => columns[i]!)).sum) = [3,10,6] ∧
    chunks.map List.sum = [3,10,6] ∧
    slabs.map (List.map List.sum) = chunks ∧
    chunks.flatten.all (· ≤ 8) ∧ slabs.flatten.flatten.all (· ≤ 3) := by decide
end TileOp.Examples
