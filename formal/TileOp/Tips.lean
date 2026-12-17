import TileOp.FromOne
import TileOp.Overgraph
import TileOp.OctantCount

/-!
# One annulus and a walk from 1 + i

The walk proves that we can get to a particular prime. The scan
starts at every retained site in the inner collar and must bound
every retained point it can reach. If that bound equals the squared
norm of the proposed prime and misses the outer collar, we have the
maximum in the entire plane.

There is no presumption that the walk moves outwards, or that a
scan gives the proposed number. The byte sequence, its primality
tests and the scan result appear as hypotheses.
-/

namespace TileOp.Tips

open Radial Overgraph FromOne Detour

set_option Elab.async false

variable {K r R M : Int} {p q : Point} {n : Nat} {js : List Byte}

/-! ## What is being bounded? -/

structure Ceiling (K M : Int) : Prop where
  origin : ∀ z, OriginReach GPrime K z → normSq z ≤ M
  seed : ∀ z, SeedReach GPrime K z → normSq z ≤ M
  walks : ∀ i z, Steps K i z → normSq z ≤ M

/-- The endpoint is attained in both graphs. Equality determines the
    prime up to signs and swapping coordinates. -/
structure Exact (K : Int) (tip : Point) : Prop extends Ceiling K (normSq tip) where
  canonical : Oct GPrime tip
  from_origin : OriginReach GPrime K tip
  from_seed : SeedReach GPrime K tip
  attained : ∃ i, Steps K i tip
  origin_equality : ∀ z, OriginReach GPrime K z ∧ normSq z = normSq tip ↔ fold z = tip
  seed_equality : ∀ z, SeedReach GPrime K z ∧ normSq z = normSq tip ↔ fold z = tip

private theorem ceiling (low : 2 ≤ K)
    (from_origin : ∀ z, OriginReach GPrime K z → normSq z ≤ M) : Ceiling K M := by
  have seed (z : Point) (path : SeedReach GPrime K z) :=
    from_origin z (origin_of_seed low path)
  exact ⟨from_origin,seed,fun i z h => seed z (reachable_iff.mpr ⟨i,h⟩)⟩

private theorem at_prime (hit : SeedReach GPrime K p) : GPrime p := by
  cases hit with
  | refl => exact prime_one_add_i
  | step _ e => exact e.2.1

theorem exact_of_hit (low : 2 ≤ K) (bound : Ceiling K (normSq p))
    (here : Oct GPrime p) (hit : SeedReach GPrime K p) : Exact K p := by
  have atOrigin := origin_of_seed low hit
  have atSeed : ∀ z, SeedReach GPrime K z ∧ normSq z = normSq p ↔ fold z = p := by
    intro z
    constructor
    · rintro ⟨path,eq⟩
      exact OctantCount.norm_unique ⟨(gprime_fold _).mpr (at_prime path),fold_octant _⟩ here
        ((normSq_fold z).trans eq)
    · intro eq
      have folded : OriginReach GPrime K (fold z) := eq.symm ▸ atOrigin
      have prime : GPrime z := (gprime_fold z).mp (eq.symm ▸ here.1)
      exact ⟨(origin_iff_seed low (prime_nonzero prime)).mp (origin_unfold folded),
        by rw [← normSq_fold z,eq]⟩
  refine ⟨bound,here,atOrigin,hit,reachable_iff.mp hit,?_,atSeed⟩
  intro z
  rw [← atSeed z]
  constructor
  · rintro ⟨path,eq⟩
    rcases seed_of_origin low path with rfl | walk
    · have lower := prime_norm_lower here.1
      have zero : normSq (0,0) = 0 := by decide
      omega
    · exact ⟨walk,eq⟩
  · exact fun h => ⟨origin_of_seed low h.1,h.2⟩

/-! ## The numerical premise

The lower circle must lie inside the reported bound. The upper
collar is closed, so its threshold is a strict upper limit on M.
-/

theorem of_scan (hk : 2 ≤ K ∧ K ≤ 40) (hr : 2 ≤ r) (gap : r+12 < R)
    (bound : Upper (Kept r) K r R M) (lo : r^2 ≤ M) (hi : M < outerLimit K R) :
    ¬ Crosses GPrime K r R ∧ Ceiling K M := by
  refine ⟨exclude ⟨by omega,hk.2⟩ (by omega) gap (Int.le_refl _)
    (coverage (by omega)) bound hi,ceiling hk.1 ?_⟩
  exact fun _ path => origin_upper hk hr gap bound lo hi path

/-- A proposed tip outside the inner circle already puts a floor
    under any retained upper bound that clears the outer collar. -/
theorem bracket (hk : 2 ≤ K ∧ K ≤ 40) (hr : 2 ≤ r) (gap : r+12 < R)
    (bound : Upper (Kept r) K r R M) (hi : M < outerLimit K R)
    (inside : r^2 ≤ normSq p) (hit : SeedReach GPrime K p) :
    normSq p ≤ M ∧ Ceiling K M := by
  have seen := origin_bound hk hr gap (coverage (by omega)) bound hi (origin_of_seed hk.1 hit)
  have le := seen.resolve_left (Int.not_lt.mpr inside)
  exact ⟨le,(of_scan hk hr gap bound (Int.le_trans inside le) hi).2⟩

theorem exact_of_scan (hk : 2 ≤ K ∧ K ≤ 40) (hr : 2 ≤ r) (gap : r+12 < R)
    (bound : Upper (Kept r) K r R (normSq p)) (lo : r^2 ≤ normSq p)
    (hi : normSq p < outerLimit K R) (here : Oct GPrime p) (hit : SeedReach GPrime K p) :
    Exact K p :=
  exact_of_hit hk.1 (of_scan hk hr gap bound lo hi).2 here hit
/-- A negative answer alone gives the weaker ceiling one integer
    below the outer collar. -/
theorem of_negative (hk : 2 ≤ K ∧ K ≤ 40) (hr : 2 ≤ r) (gap : r+12 < R)
    (none : ¬ Crosses (Kept r) K r R) : Ceiling K (outerLimit K R - 1) := by
  have k0 : 0 ≤ K := by omega
  have big : K ≤ R^2 := by
    have := sq_mono (by decide : (0 : Int) ≤ 13) (show 13 ≤ R by omega)
    omega
  have past : r^2 < outerLimit K R := by
    apply Int.lt_of_not_ge
    intro tooLow
    have fit := (outer_limit k0 big).mpr tooLow
    have small := (sqrtSumLE_radii k0 (by omega : 0 < r) (by omega)).mp fit
    have := sq_mono (by decide : (0 : Int) ≤ 13) (show 13 ≤ R-r by omega)
    omega
  have bound : Upper (Kept r) K r R (outerLimit K R - 1) := by
    rintro z ⟨site,x,start,path⟩
    have misses : ¬ outerLimit K R ≤ normSq z :=
      fun high => none ⟨x,z,start,⟨site,(outer_limit k0 big).mpr high⟩,path⟩
    omega
  exact (of_scan hk hr gap bound (by omega) (by omega)).2

/-! ## The slab calculation

At K = 34 the coordinate displacement is bounded by five. The six
columns already used by Overgraph.Slabs include these five, and the
same proof of the bound applies. -/

theorem coordinate34 {V : Point → Prop} (step : Edge V 34 p q) :
    (-5 ≤ p.1-q.1 ∧ p.1-q.1 ≤ 5) ∧ (-5 ≤ p.2-q.2 ∧ p.2-q.2 ≤ 5) :=
  bounds_of_distSq (C := 5) (by decide) (by decide) step.2.2.2

theorem strip34 {V : Point → Prop} (s : Slabs V 34) (step : Edge V 34 p q)
    (later : s.index p < s.index q) :
    s.Right p q ∧ s.start (s.index p + 1) - 5 ≤ p.1 ∧ q.1 < s.start (s.index q) + 5 := by
  have across := s.adjacent step later
  have a := (s.contains p step.1).2
  have b := (s.contains q step.2.1).1
  have next := across.2.1
  rw [next] at b ⊢
  have jump := (coordinate34 step).1
  exact ⟨across,by omega⟩

theorem of_slabs {α : Type} {key : Point → α} {top : α → Int}
    (grid : Slabs (Ring (Kept r) r R) K) (merges : grid.Merges key)
    (large : ∀ z, Ring (Kept r) r R z → normSq z ≤ top (key z))
    (active : ∀ k, grid.Active key k → top k ≤ M)
    (hk : 2 ≤ K ∧ K ≤ 40) (hr : 2 ≤ r) (gap : r+12 < R)
    (lo : r^2 ≤ M) (hi : M < outerLimit K R) :
    ¬ Crosses GPrime K r R ∧ Ceiling K M :=
  of_scan hk hr gap (grid.upper merges large active) lo hi
/-! ## Two proposed outer circles

Only the outer radii are fixed in the next results. There is room
to choose the inner radius to match the available computation.
-/

theorem outer34 : outerLimit 34 24289458 = 589977486672476 := by
  have o : term 34 24289458 = 283261322 :=
    Boundary.q_eq_of_squares (by decide) (by decide) (by decide)
  rw [outerLimit,o]
  decide

theorem outer36 : outerLimit 36 66869534 = 4471533774942784 := by
  rw [outerLimit36 (by decide)]
  decide

theorem clearance :
    outerLimit 34 24289458 - normSq E = 10196155 ∧
    outerLimit 36 66869534 - normSq tip36 = 72573363 := by
  rw [outer34,outer36]
  decide

private theorem below34 (hr : 2 ≤ r) (gap : r+12 < 24289458) : r^2 ≤ normSq E :=
  Int.le_trans (sq_mono (by omega) (show r ≤ 24289445 by omega)) (by decide)

private theorem below36 (hr : 2 ≤ r) (gap : r+12 < 66869534) : r^2 ≤ normSq tip36 :=
  Int.le_trans (sq_mono (by omega) (show r ≤ 66869521 by omega)) (by decide)

theorem exact34 (hr : 2 ≤ r) (gap : r+12 < 24289458)
    (bound : Upper (Kept r) 34 r 24289458 589977476476321)
    (ok : check 34 5 E (1,1) js = true)
    (primes : ∀ z ∈ landings 5 (1,1) js, primeTest z) : Exact 34 E := by
  obtain ⟨path,_,hit,_⟩ := route34 ok primes
  exact exact_of_scan (by decide) hr gap bound (below34 hr gap)
    (by rw [outer34]; decide) path.last.1 hit

theorem exact36 (hr : 2 ≤ r) (gap : r+12 < 66869534)
    (bound : Upper (Kept r) 36 r 66869534 4471533702369421)
    (ok : check 36 6 tip36 (1,1) js = true)
    (primes : ∀ z ∈ landings 6 (1,1) js, primeTest z) : Exact 36 tip36 := by
  obtain ⟨path,_,hit,_⟩ := route36 ok primes
  exact exact_of_scan (by decide) hr gap bound (below36 hr gap)
    (by rw [outer36]; decide) path.last.1 hit

/-- A higher value in the retained graph can still be a useful upper
    bound. Its attaining site need not be a prime or reachable from zero. -/
theorem bracket34 (hr : 2 ≤ r) (gap : r+12 < 24289458)
    (bound : Upper (Kept r) 34 r 24289458 M) (small : M < 589977486672476)
    (ok : check 34 5 E (1,1) js = true)
    (primes : ∀ z ∈ landings 5 (1,1) js, primeTest z) :
    SeedReach GPrime 34 E ∧ 589977476476321 ≤ M ∧ Ceiling 34 M := by
  have hit : SeedReach GPrime 34 E := (route34 ok primes).2.2.1
  exact ⟨hit,bracket (by decide) hr gap bound (by rwa [outer34]) (below34 hr gap) hit⟩

theorem bracket36 (hr : 2 ≤ r) (gap : r+12 < 66869534)
    (bound : Upper (Kept r) 36 r 66869534 M) (small : M < 4471533774942784)
    (ok : check 36 6 tip36 (1,1) js = true)
    (primes : ∀ z ∈ landings 6 (1,1) js, primeTest z) :
    SeedReach GPrime 36 tip36 ∧ 4471533702369421 ≤ M ∧ Ceiling 36 M := by
  have hit : SeedReach GPrime 36 tip36 := (route36 ok primes).2.2.1
  exact ⟨hit,bracket (by decide) hr gap bound (by rwa [outer36]) (below36 hr gap) hit⟩

/-! ## Three choices of inner radius -/

theorem settings :
    24289458 - (24027314 : Int) = 262144 ∧
    innerLimit 34 24027314 = 577312098258854 ∧
    66869534 - (66607390 : Int) = 262144 ∧
    innerLimit 36 66607390 = 4436545201900816 ∧
    66869534 - (66269534 : Int) = 600000 ∧
    innerLimit 36 66269534 = 4391651931811600 := by
  have a : term 34 24027314 = 280204224 :=
    Boundary.q_eq_of_squares (by decide) (by decide) (by decide)
  have b : term 36 66607390 = 799288680 :=
    Boundary.q_eq_of_squares (by decide) (by decide) (by decide)
  have c : term 36 66269534 = 795234408 :=
    Boundary.q_eq_of_squares (by decide) (by decide) (by decide)
  simp only [innerLimit,a,b,c]
  decide

theorem example34 (bound : Upper (Kept 24027314) 34 24027314 24289458 589977476476321)
    (ok : check 34 5 E (1,1) js = true)
    (primes : ∀ z ∈ landings 5 (1,1) js, primeTest z) :
    Exact 34 (3587889,24023000) :=
  exact34 (by decide) (by decide) bound ok primes

theorem example36 (bound : Upper (Kept 66269534) 36 66269534 66869534 4471533702369421)
    (ok : check 36 6 tip36 (1,1) js = true)
    (primes : ∀ z ∈ landings 6 (1,1) js, primeTest z) :
    Exact 36 (33129139,58086090) :=
  exact36 (by decide) (by decide) bound ok primes

/-- The short annulus does something different. One genuine
    crossing suffices to rule out the proposed upper premise. -/
theorem too_short (crossing : Crosses GPrime 36 66607390 66869534) :
    ¬ Upper (Kept 66607390) 36 66607390 66869534 4471533702369421 := by
  intro bound
  exact (of_scan (by decide) (by decide) (by decide) bound (by decide)
    (by rw [outer36]; decide)).1 crossing

end TileOp.Tips
