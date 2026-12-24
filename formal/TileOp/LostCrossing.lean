import TileOp.Examples
import TileOp.OctantCount
import TileOp.Walk

/-!
# An annular crossing lost below the sieve guard (Appendix C)

The annulus passes the geometry and boundary-zone checks. Its octant
graph has 40 inner starts and a crossing in 75 jumps. Applying
the mathematical sieve outside its radius domain would erase every
start, even with an exact final primality test.

This is a comparison of two mathematical graphs. It uses no device trace,
historical verdict, capacity assumption or route from the origin.
-/

namespace TileOp.LostCrossing

open Radial Sieve

/-- The constructor includes the two inequalities in (4.1). -/
def shell : Annulus :=
  ⟨36, 48, 450, 256, by decide, by decide, by decide,
    by change 2 * Grid.floorRoot 36 < 256
       rw [Annulus.margin_eq (n := 36) (c := 6) (by decide) (by decide)]
       decide, by decide⟩

theorem guards :
    (2 * shell.K < (shell.r : Int) ^ 2) ∧ Supported shell.R shell.S shell.C ∧
    shell.r < 100 ∧ ¬ shell.ArithmeticDomain := by
  have margin : shell.C = 6 := Annulus.margin_eq (n := 36) (by decide) (by decide)
  have small : shell.r < 100 := by decide
  exact ⟨by decide, by rw [margin]; unfold Supported; decide, small,
    fun h => Nat.not_lt.mpr h.radius small⟩

/-- The common corner (256,256) witnesses all four occupied squares. -/
theorem active_iff (i j : Nat) :
    Grid.Active 48 450 256 i j ↔ i ≤ 1 ∧ j ≤ 1 := by
  constructor
  · rintro ⟨x, y, p, ⟨xlo,_⟩, ⟨ylo,_⟩⟩
    have := p.bound
    have := p.1
    omega
  · rintro ⟨col, row⟩
    refine ⟨256,256, ?_, ?_, ?_⟩
    · unfold Grid.InOctant; decide
    · unfold Grid.Band; omega
    · unfold Grid.Band; omega

theorem bands (n : Int) :
    (Boundary.InnerBand 36 48 n ↔ n = 2915 ∨ n = 2916) ∧
    (Boundary.OuterBand 36 450 n ↔ n = 197136) :=
  Boundary.square_bands (t := 6) (r := 48) (R := 450)
    (by decide) (by decide) (by decide) n

theorem clean : Boundary.Clean 36 48 450 := by
  intro p hp
  obtain ⟨i, o⟩ := bands (normSq p)
  rw [i, o]
  have := Boundary.gprime_norm hp
  omega

/-! ## The inner starts -/

private theorem near_le {p : Point} (h : SqrtSumLE (normSq p) (48 ^ 2) 36) :
    normSq p ≤ 2916 := by
  apply Int.le_of_not_gt
  intro large
  have miss : ¬ SqrtSumLE 2917 (48 ^ 2) 36 := by decide
  exact miss (h.mono (by decide) (by decide) large (Int.le_refl _) (Int.le_refl _))

/-- The inner collar already fits in the smaller worked example.
    Widening its outer radius from 112 to 450 changes none of the starts. -/
theorem starts : OctantCount.Counts (Inner (Oct GPrime) 36 48 450) 40 := by
  let ps := Examples.dots.filter Examples.inner
  refine ⟨ps.map Examples.embed, ?_, ?_, ?_⟩
  · have nd : ps.Nodup := List.Pairwise.filter _ Examples.unique.2
    rw [List.Nodup, List.pairwise_map]
    refine List.Pairwise.imp ?_ nd
    rintro ⟨x,y⟩ ⟨a,b⟩ ne eq
    simp [Examples.embed] at eq
    exact ne (Prod.ext (Int.ofNat_inj.mp eq.1) (Int.ofNat_inj.mp eq.2))
  · intro p
    rw [List.mem_map]
    constructor
    · rintro ⟨⟨x,y⟩, hit, rfl⟩
      obtain ⟨⟨point, lo, hi⟩, near⟩ := (Examples.collars x y).1.mp hit
      exact ⟨⟨point, lo, Int.le_trans hi (by decide)⟩, near⟩
    · rintro ⟨⟨point, lo, _⟩, near⟩
      have eq : Examples.embed (p.1.toNat, p.2.toNat) = p := by
        obtain ⟨_, hx, hy⟩ := point
        exact Prod.ext (Int.toNat_of_nonneg hx) (Int.toNat_of_nonneg (by omega))
      refine ⟨(p.1.toNat, p.2.toNat), (Examples.collars _ _).1.mpr ?_, eq⟩
      rw [eq]
      exact ⟨⟨point, lo, Int.le_trans (near_le near) (by decide)⟩, near⟩
  · rw [List.length_map]
    exact Examples.picture_counts.2.2.1

/-! ## The positive certificate -/

/-- Coordinates in walking order, starting at (10,53). -/
def path : List Point :=
  [(10,53), (13,58), (17,62), (18,67), (20,71), (25,74),
   (30,77), (34,81), (38,85), (41,90), (42,95), (47,98),
   (50,103), (52,107), (55,112), (58,117), (58,123), (62,127),
   (65,132), (65,138), (70,141), (74,145), (77,150), (82,153),
   (85,158), (88,163), (92,167), (95,172), (98,177), (103,178),
   (106,181), (109,186), (113,190), (116,195), (116,201), (118,205),
   (121,210), (121,216), (124,221), (125,226), (127,230), (131,234),
   (135,238), (140,241), (144,245), (144,251), (148,255), (151,260),
   (151,266), (154,271), (156,275), (159,280), (159,286), (160,291),
   (160,297), (160,301), (164,305), (167,310), (171,314), (175,318),
   (178,323), (182,327), (182,333), (185,338), (185,342), (188,345),
   (191,350), (194,355), (197,360), (199,364), (202,367), (206,371),
   (209,376), (212,377), (215,382), (218,387)]

private def factorial : Nat → Nat
  | 0 => 1
  | n + 1 => (n + 1) * factorial n

private theorem dvd_factorial {d n : Nat} (hd : 0 < d) (le : d ≤ n) :
    d ∣ factorial n := by
  induction n with
  | zero => omega
  | succ n ih =>
    rw [factorial]
    by_cases small : d ≤ n
    · exact Nat.dvd_trans (ih small) (Nat.dvd_mul_left _ _)
    · rw [show d = n + 1 by omega]
      exact Nat.dvd_mul_right _ _

/-- Any composite norm at most 450² has a factor between 2 and 450.
    One gcd with 450! tests all those divisors at once. -/
private theorem prime {n : Nat}
    (h : 2 ≤ n ∧ n ≤ 450 * 450 ∧ Nat.gcd n (factorial 450) = 1) : IsPrime n := by
  obtain ⟨lo, hi, gcd⟩ := h
  apply Boundary.prime_by_trial (m := 451) lo (by omega)
  intro d big dv
  have divides := Nat.dvd_gcd dv (dvd_factorial (n := 450) (by omega) (by omega))
  rw [gcd, Nat.dvd_one] at divides
  omega

set_option maxRecDepth 4096 in
private theorem primes : ∀ p ∈ path, IsPrime (normSq p).toNat := by
  have ok : ∀ p ∈ path,
      let n := (normSq p).toNat
      2 ≤ n ∧ n ≤ 450 * 450 ∧ Nat.gcd n (factorial 450) = 1 := by
    decide +kernel
  exact fun p hp => prime (ok p hp)

/-- The walk checker accepts a list of certified ordinary primes.
    All points of this walk are off-axis, so each certificate is for its norm. -/
private def certificates : List Lucas.Prime :=
  path.attach.map fun p => ⟨(normSq p.val).toNat, primes p.val p.property⟩

set_option maxRecDepth 4096 in
theorem route : Walk.Checked 36 48 450 (10,53) 75 path.tail (218,387) :=
  Walk.of_check 36 48 450 (10,53) (218,387) path.tail certificates (by decide +kernel)

theorem crossing : Crosses GPrime 36 48 450 := route.crossing (by decide) (by decide)

/-! ## What the sieve would discard -/

/-- Every integer n ≥ 2 that passes the complete off-axis division screen
    exceeds the screen limit. Otherwise a smallest such n would be prime,
    and n itself would remove it. -/
private theorem screened_large {n : Nat} (lo : 2 ≤ n) (clear : Screened n) :
    10000 < n := by
  induction n using Nat.strongRecOn with
  | ind n ih =>
    by_cases high : 10000 < n
    · exact high
    have pn : IsPrime n := by
      apply prime_by_divisors lo
      intro d dv
      have := Nat.pos_of_dvd_of_pos dv (by omega)
      by_cases one : d.val = 1
      · exact one
      have pass : Screened d.val :=
        fun p hp lim hd => clear p hp lim (Nat.dvd_trans hd dv)
      have := ih d.val d.isLt (by omega) pass
      omega
    exact False.elim (clear n pn (by omega) (Nat.dvd_refl _))

variable {f : Nat → Int} {test : Nat → Prop} {w : Point}

/-- The only coordinate congruent to 3 modulo 4 between 48 and 54 is
    51. The split mask for 17 removes this site even on the axis. -/
private theorem rejected (hf : ValidRoots f) (hy : w.1 ≤ w.2)
    (lo : 48 ^ 2 ≤ normSq w) (near : SqrtSumLE (normSq w) (48 ^ 2) 36)
    (axis : w.1 = 0 → w.2.natAbs % 4 = 3) : ¬ Candidate f w := by
  intro candidate
  have hi := near_le near
  by_cases zero : w.1 = 0
  · have residue := axis zero
    simp only [normSq, zero, Int.zero_pow (by decide : 2 ≠ 0), Int.zero_add] at lo hi
    have lower : 48 ≤ w.2 := by
      apply Int.le_of_not_gt
      intro small
      exact Int.not_lt.mpr lo (sq_strict (by omega) small)
    have := abs_bound_of_sq_le (v := 54) (by decide) hi
    have eq : w = (0,51) := Prod.ext zero (by change w.2 = 51; omega)
    rw [eq] at candidate
    have prime : IsPrime 17 := prime_by_divisors (by decide) (by decide)
    exact ((axis_iff f 51).mp candidate).2 17 prime (by decide) (by decide) (by decide)
  · have above := screened_large (by omega) ((off_axis_iff hf zero).mp candidate)
    omega

/-- Every genuine start is already absent at the mask stage. -/
theorem erased (hf : ValidRoots f) (start : Inner (Oct GPrime) 36 48 450 w) :
    ¬ Candidate f w := by
  obtain ⟨⟨⟨prime, _, hy⟩, lo, _⟩, near⟩ := start
  apply rejected hf hy lo near
  intro zero
  rcases prime with ⟨ne, _⟩ | ⟨_, _, rem⟩ | ⟨y, _, rem⟩
  · exact False.elim (ne zero)
  · exact rem
  · omega

/-- Even an arbitrary final test cannot put a point into the inner
    collar. This also rules out a false start from a composite. -/
theorem no_inner (hf : ValidRoots f) (kept : Accepted f test 48 450 w) :
    ¬ SqrtSumLE (normSq w) (48 ^ 2) 36 := by
  obtain ⟨candidate, _, hy, lo, _, kind⟩ := kept
  intro near
  refine rejected hf hy lo near ?_ candidate
  intro zero
  rcases kind with ⟨_, rem, _⟩ | ⟨ne, _⟩
  · exact rem
  · exact False.elim (ne zero)

/-- The squared test used at a tile cannot set an inner flag either. -/
theorem no_tile_start (hf : ValidRoots f) {t : shell.Tile}
    (kept : shell.screened f test t w) : ¬ shell.innerTest w := by
  intro marked
  exact no_inner hf kept.2 (Or.inr marked)

theorem no_crossing (hf : ValidRoots f) :
    ¬ Crosses (Accepted f test 48 450) 36 48 450 := by
  rintro ⟨_, _, ⟨⟨kept, _⟩, near⟩, _⟩
  exact no_inner hf kept near

/-- The clean boundary zones and the geometric conditions both hold,
    yet ignoring the sieve's radius restriction changes the answer. -/
theorem lost_crossing :
    Boundary.Clean 36 48 450 ∧ Crosses GPrime 36 48 450 ∧
    ¬ Crosses (Accepted findRoot IsPrime 48 450) 36 48 450 :=
  ⟨clean, crossing, no_crossing valid_findRoot⟩

end TileOp.LostCrossing
