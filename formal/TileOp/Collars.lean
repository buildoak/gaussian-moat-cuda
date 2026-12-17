import TileOp.Worked

/-!
# Two jump limits, one graph, two crossing answers

The example at the end of §4 uses the annulus 19 ≤ |z| ≤ 24.
Enumerate the canonical octant, including the axis primes, and certify
its nine components. The folding theorem transfers the crossing answers
to the whole annulus. No tile size or execution assumption is needed.
-/

namespace TileOp.Collars
open Radial Worked

/-- A difference of two lattice points cannot have squared norm three.
    This works for every vertex predicate, even one including the origin. -/
theorem same_edges (P : Point → Prop) : Edge P 2 = Edge P 3 := by
  funext p q
  have h : distSq p q % 4 ≠ 3 := Boundary.norm_mod_four (p.1 - q.1, p.2 - q.2)
  have bound : distSq p q ≤ 2 ↔ distSq p q ≤ 3 := by omega
  simp only [Edge, bound]

private instance (n : Nat) : Decidable (IsPrime n) := Annulus.trialPrime n

private instance (p : Point) : Decidable (Oct GPrime p) := by
  unfold Oct GPrime Gaussian
  infer_instance

def sites : Sites :=
  [(14,15), (10,17), (12,17), (7,18), (0,19), (6,19), (10,19), (14,19),
   (1,20), (3,20), (7,20), (11,20), (13,20), (4,21), (10,21), (5,22), (0,23)]

private def box : Sites :=
  (List.range 25).flatMap fun (b : Nat) =>
    (List.range (b + 1)).map fun (a : Nat) => ((a : Int), (b : Int))

private def keep (p : Point) : Bool :=
  decide (19 ^ 2 ≤ normSq p ∧ normSq p ≤ 24 ^ 2 ∧ Oct GPrime p)

private theorem enumeration : box.filter keep = sites := by decide +kernel

/-- Exact vertex list, ordered by y and then x. -/
theorem mem_sites (p : Point) : p ∈ sites ↔ Ring (Oct GPrime) 19 24 p := by
  rw [← enumeration, List.mem_filter, keep, decide_eq_true_eq]
  constructor
  · rintro ⟨_, lo, hi, prime⟩
    exact ⟨prime, lo, hi⟩
  · rintro ⟨prime, lo, hi⟩
    refine ⟨?_, lo, hi, prime⟩
    have h := prime.2
    have hx := sq_nonneg p.1
    unfold normSq at hi
    have hy := abs_bound_of_sq_le (u := p.2) (v := 24) (by decide) (by omega)
    apply List.mem_flatMap.mpr
    refine ⟨p.2.toNat, List.mem_range.mpr (by omega), ?_⟩
    exact List.mem_map.mpr ⟨p.1.toNat, List.mem_range.mpr (by omega),
      Prod.ext (by dsimp; omega) (by dsimp; omega)⟩

/-- Each undirected edge occurs once with the earlier point first. -/
def links : List (Point × Point) :=
  sites.flatMap fun p =>
    (sites.filter fun q => decide (RowBefore p q ∧ distSq p q ≤ 2)).map (p, ·)

theorem mem_links (p q : Point) : (p,q) ∈ links ↔
    RowBefore p q ∧ Edge (Ring (Oct GPrime) 19 24) 2 p q := by
  simp only [links, List.mem_flatMap, List.mem_map, List.mem_filter, decide_eq_true_eq,
    Prod.mk.injEq, mem_sites]
  constructor
  · rintro ⟨u, hu, v, ⟨hv, first, jump⟩, rfl, rfl⟩
    refine ⟨first, hu, hv, ?_, jump⟩
    intro eq
    subst v
    unfold RowBefore at first
    omega
  · rintro ⟨first, hp, hq, _, jump⟩
    exact ⟨p, hp, q, ⟨hq, first, jump⟩, rfl, rfl⟩

theorem edge_iff (p q : Point) :
    Edge (Ring (Oct GPrime) 19 24) 2 p q ↔ (p,q) ∈ links ∨ (q,p) ∈ links := by
  rw [mem_links, mem_links]
  constructor
  · intro h
    by_cases first : RowBefore p q
    · exact .inl ⟨first, h⟩
    refine .inr ⟨?_, edge_symm _ _ _ _ h⟩
    have ne := h.2.2.1
    unfold RowBefore at *
    by_cases eq : p.1 = q.1
    · have : p.2 ≠ q.2 := fun e => ne (Prod.ext eq e)
      omega
    · omega
  · exact fun h => h.elim And.right (fun h' => edge_symm _ _ _ _ h'.2)

def groups : Groups :=
  [[(14,15)], [(10,17)], [(12,17)], [(7,18),(6,19),(7,20)], [(0,19),(1,20)],
   [(10,19),(11,20),(10,21)], [(14,19),(13,20)], [(3,20),(4,21),(5,22)], [(0,23)]]

theorem sizes : sites.length = 17 ∧ sites.Nodup ∧
    links.length = 8 ∧ links.Nodup ∧ groups.length = 9 := by decide +kernel

theorem components : Partition sites (Edge (Ring (Oct GPrime) 19 24) 2) vertical groups := by
  have eq : (· ∈ sites) = Ring (Oct GPrime) 19 24 := funext fun p => propext (mem_sites p)
  rw [← eq]
  exact certify_jumps (by decide +kernel)

/-- A path in the octant lies in one of the nine listed components. -/
private theorem together {p q : Point} (hp : Ring (Oct GPrime) 19 24 p)
    (walk : Reach (Edge (Ring (Oct GPrime) 19 24) 2) p q) :
    ∃ g ∈ groups, p ∈ g ∧ q ∈ g := by
  have member := components.covers.mem_iff.mp ((mem_sites p).mpr hp)
  obtain ⟨g, hg, h⟩ := List.mem_flatten.mp member
  exact ⟨g, hg, h, (components.exact _ hg _ h _).mp walk⟩

/-- At K = 2 the collars miss one another in every component. -/
theorem no_crossing : ¬ Crosses GPrime 2 19 24 := by
  have cut : ∀ g ∈ groups, ∀ p ∈ g, ∀ q ∈ g,
      SqrtSumLE (normSq p) (19 ^ 2) 2 → ¬ SqrtSumLE (24 ^ 2) (normSq q) 2 := by
    decide +kernel
  rw [gaussian_crosses_iff_octant]
  rintro ⟨p, q, hp, hq, walk⟩
  obtain ⟨g, hg, h, h'⟩ := together hp.1 walk
  exact cut g hg p h q h' hp.2 hq.2

set_option synthInstance.maxSize 512 in
/-- With the wider collars the only possible octant endpoints are
    (3,20) and (5,22). The first point already qualified at K = 2. -/
theorem endpoints {p q : Point} (hp : Inner (Oct GPrime) 3 19 24 p)
    (hq : Outer (Oct GPrime) 3 19 24 q)
    (walk : Reach (Edge (Ring (Oct GPrime) 19 24) 3) p q) :
    p = (3,20) ∧ q = (5,22) := by
  have check : ∀ g ∈ groups, ∀ p ∈ g, ∀ q ∈ g,
      SqrtSumLE (normSq p) (19 ^ 2) 3 → SqrtSumLE (24 ^ 2) (normSq q) 3 →
        p = (3,20) ∧ q = (5,22) := by decide +kernel
  rw [← same_edges] at walk
  obtain ⟨g, hg, h, h'⟩ := together hp.1 walk
  exact check g hg p h q h' hp.2 hq.2

theorem prime_norms : IsPrime 409 ∧ IsPrime 457 ∧ IsPrime 509 := by
  decide +kernel

/-- The displayed route and the squared norms used for primality. -/
theorem route :
    normSq (3,20) = 409 ∧ normSq (4,21) = 457 ∧ normSq (5,22) = 509 ∧
    distSq (3,20) (4,21) = 2 ∧ distSq (4,21) (5,22) = 2 ∧
    Edge (Ring (Oct GPrime) 19 24) 2 (3,20) (4,21) ∧
    Edge (Ring (Oct GPrime) 19 24) 2 (4,21) (5,22) ∧
    Inner (Oct GPrime) 2 19 24 (3,20) ∧ Inner (Oct GPrime) 3 19 24 (3,20) ∧
    ¬ Outer (Oct GPrime) 2 19 24 (5,22) ∧ Outer (Oct GPrime) 3 19 24 (5,22) := by
  unfold Edge Inner Outer Ring
  decide +kernel

/-- The gap 24 − √509 lies strictly between 1.4385 and 1.4395.
    Compare 2000√509 with the two positive integer cutoffs. -/
theorem rounding :
    (48000 - 2879 : Nat) ^ 2 < 4000000 * 509 ∧
    4000000 * 509 < (48000 - 2877 : Nat) ^ 2 := by decide

theorem crossing : Crosses GPrime 3 19 24 := by
  obtain ⟨_, _, _, _, _, ab, bc, _, first, _, last⟩ := route
  rw [gaussian_crosses_iff_octant]
  refine ⟨(3,20), (5,22), first, last, ?_⟩
  rw [← same_edges]
  exact (Reach.single ab).step bc

/-- Same graph, different crossing answers on the full annulus. -/
theorem changes :
    Edge (Ring GPrime 19 24) 2 = Edge (Ring GPrime 19 24) 3 ∧
    ¬ Crosses GPrime 2 19 24 ∧ Crosses GPrime 3 19 24 :=
  ⟨same_edges _, no_crossing, crossing⟩

/-! ## How far could the impala get from the origin?

A small second certificate makes the distinction between annular crossing
and origin reach concrete. Starting at 1+i, the following fourteen primes
in the octant form one component even without radial clipping. -/

def seedSites : Sites :=
  [(1,1), (1,2), (0,3), (2,3), (1,4), (2,5), (1,6), (0,7),
   (2,7), (3,8), (4,9), (5,8), (3,10), (4,11)]

/-- Every neighbour of a listed point is listed, provided it is an
    octant prime. No bound on the destination radius is assumed. -/
private theorem closed {p q : Point} (hp : p ∈ seedSites)
    (step : Edge (Oct GPrime) 2 p q) : q ∈ seedSites := by
  have check : ∀ p ∈ seedSites, ∀ v ∈ Boundary.moves 1 2,
      Oct GPrime (Boundary.move p v) → Boundary.move p v ∈ seedSites := by decide +kernel
  let v : Point := (q.1 - p.1, q.2 - p.2)
  have hv : v ∈ Boundary.moves 1 2 := by
    rw [Boundary.mem_moves_iff (by decide)]
    change distSq q p ≤ 2
    rw [distSq_symm]
    exact step.2.2.2
  have eq : Boundary.move p v = q := by
    apply Prod.ext <;> dsimp [Boundary.move, v] <;> omega
  have h := check p hp v hv
  rw [eq] at h
  exact h step.2.1

theorem seed_iff (p : Point) : SeedReach (Oct GPrime) 2 p ↔ p ∈ seedSites := by
  constructor
  · intro h
    induction h with
    | refl => decide
    | step _ e ih => exact closed ih e
  · intro hp
    have parts : Partition seedSites (Edge (· ∈ seedSites) 2) vertical [seedSites] :=
      certify_jumps (by decide +kernel)
    have prime : ∀ q ∈ seedSites, Oct GPrime q := by decide +kernel
    have walk := (parts.exact seedSites (by decide) (1,1) (by decide) p).mpr hp
    exact walk.mono fun _ _ e => ⟨prime _ e.1, prime _ e.2.1, e.2.2⟩

theorem origin_iff {K : Int} (hk : K = 2 ∨ K = 3) (p : Point) :
    OriginReach GPrime K p ↔ p = (0,0) ∨ fold p ∈ seedSites := by
  have eq : OriginReach GPrime K p ↔ OriginReach GPrime 2 p := by
    rcases hk with rfl | rfl
    · rfl
    · rw [OriginReach, OriginReach, same_edges]
  rw [eq]
  by_cases h : p = (0,0)
  · subst p
    exact ⟨fun _ => .inl rfl, fun _ => .refl⟩
  · rw [origin_iff_octant_seed (by decide) h, seed_iff, or_iff_right h]

/-- The farthest squared norm is exactly 137 for both jump limits. -/
theorem maximum {K : Int} (hk : K = 2 ∨ K = 3) :
    OriginReach GPrime K (4,11) ∧ normSq (4,11) = 137 ∧
    ∀ p, OriginReach GPrime K p → normSq p ≤ 137 := by
  refine ⟨(origin_iff hk _).mpr (by decide +kernel), by decide, ?_⟩
  intro p hp
  have bound : ∀ q ∈ seedSites, normSq q ≤ 137 := by decide +kernel
  rcases (origin_iff hk p).mp hp with rfl | h
  · decide
  · simpa only [normSq_fold] using bound _ h

theorem unreachable {K : Int} (hk : K = 2 ∨ K = 3) {p : Point}
    (hp : Ring GPrime 19 24 p) : ¬ OriginReach GPrime K p := by
  intro h
  have := (maximum hk).2.2 p h
  have lo := hp.2.1
  omega

/-- Count the full-plane vertices, including zero, after unfolding signs
    and coordinate order. Every vertex lies in the box by the bound above. -/
def reached : Sites :=
  ((List.range 23).flatMap fun (i : Nat) =>
    (List.range 23).map fun (j : Nat) => ((i : Int) - 11, (j : Int) - 11)).filter
    fun p => decide (p = (0,0) ∨ fold p ∈ seedSites)

theorem mem_reached {K : Int} (hk : K = 2 ∨ K = 3) (p : Point) :
    p ∈ reached ↔ OriginReach GPrime K p := by
  rw [reached, List.mem_filter, decide_eq_true_eq, ← origin_iff hk]
  refine ⟨And.right, fun hp => ⟨?_, hp⟩⟩
  have le := (maximum hk).2.2 p hp
  have h := bounds_of_distSq (p := p) (q := (0,0)) (C := 11) (K := 137)
    (by decide) (by decide) (by simpa [distSq, normSq] using le)
  dsimp at h
  apply List.mem_flatMap.mpr
  refine ⟨(p.1 + 11).toNat, List.mem_range.mpr (by omega), ?_⟩
  exact List.mem_map.mpr ⟨(p.2 + 11).toNat, List.mem_range.mpr (by omega),
    Prod.ext (by dsimp; omega) (by dsimp; omega)⟩

theorem origin_count :
    reached.Nodup ∧ reached.length = 101 ∧
    (reached.filter fun p => decide (normSq p = 137)).length = 8 := by decide +kernel

end TileOp.Collars
