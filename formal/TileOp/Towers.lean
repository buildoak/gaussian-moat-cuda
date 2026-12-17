import TileOp.Grid
import TileOp.Host
import TileOp.Frontier
import TileOp.Radial

/-!
# From the integer grid to the moving frontier

The same job type is used for the cover, the port graph and the schedule.
Only active tiles are present. Membership in the graph still requires a
point of the clipped annulus, regardless of where the tile extends.
-/

namespace TileOp.Grid

variable {r R S C : Nat}

/-- Apply the geometry to any clipped graph in the octant. -/
def survey {A : Type} (r R S C : Nat) (x y : A → Nat)
    (point : A → Prop) (edge : A → A → Prop) : Survey A (Job r R S) Face where
  point := point
  edge := edge
  proper t p := Proper S t.col t.row (x p) (y p)
  halo t p := Halo S C t.col t.row (x p) (y p)
  strip t f p := Strip S C t.col t.row f (x p) (y p)
  opposite := Opposite

theorem survey_valid {A : Type} (x y : A → Nat)
    (point : A → Prop) (edge : A → A → Prop)
    (hr : r < R) (h : 2 * C < S)
    (clip : ∀ p, point p → InOctant r R (x p) (y p))
    (ends : ∀ p q, edge p q → point p ∧ point q)
    (symm : ∀ p q, edge p q → edge q p)
    (step : ∀ p q, edge p q → Near C (x p) (x q) ∧ Near C (y p) (y q)) :
    (survey r R S C x y point edge).Valid where
  ends := ends
  symm := symm
  cover p hp := tile_coverage (by omega) (clip p hp)
  inside _ _ hp := Proper.inside hp
  jump _ p q hp e := edge_coverage hp (step p q e).1 (step p q e).2
  margin _ _ hp hproper := halo_margin hp hproper
  strip_inside _ _ _ hp := hp.1
  opposite_symm _ _ _ _ e := opposite_symm e
  shared _ _ _ _ _ e := shared_strip e
  overlap t u _ _ hp hq := overlap_walk (t := t) (u := u) hr h hp hq

open Radial

variable {P : Point → Prop} {K : Int}

/-- In the octant both coordinates are nonnegative, so converting to
    natural numbers preserves coordinates and all squared norms. -/
def octantSurvey (P : Point → Prop) (K : Int) (r R S C : Nat) :
    Survey Point (Job r R S) Face :=
  survey r R S C (fun p => p.1.toNat) (fun p => p.2.toNat)
    (Ring (Oct P) r R) (Edge (Ring (Oct P) r R) K)

theorem ring_in_octant {p : Point} (hp : Ring (Oct P) r R p) :
    InOctant r R p.1.toNat p.2.toNat := by
  obtain ⟨⟨_, hx, hy⟩, lo, hi⟩ := hp
  have hy' : 0 ≤ p.2 := by omega
  have hnorm : ((p.1.toNat * p.1.toNat + p.2.toNat * p.2.toNat : Nat) : Int) =
      normSq p := by
    rw [Int.natCast_add, Int.natCast_mul, Int.natCast_mul,
      Int.toNat_of_nonneg hx, Int.toNat_of_nonneg hy']
    unfold normSq
    grind
  refine ⟨by omega, Int.ofNat_le.mp ?_, Int.ofNat_le.mp ?_⟩
  · rw [hnorm, Int.natCast_mul]
    grind
  · rw [hnorm, Int.natCast_mul]
    grind

/-- Lemmas 4.1, 4.4 and 4.5 supply the geometric facts used by the port
    correspondence. The parameter C can be any safe coordinate margin. -/
theorem octant_valid (P : Point → Prop) (hr : r < R) (h : 2 * C < S)
    (hc : K < ((C : Int) + 1) ^ 2) :
    (octantSurvey P K r R S C).Valid := by
  refine survey_valid _ _ _ _ hr h (fun _ hp => ring_in_octant hp)
    (fun _ _ e => ⟨e.1, e.2.1⟩) (edge_symm _ _) ?_
  intro p q e
  have bound := bounds_of_distSq (p := p) (q := q) (by omega) hc e.2.2.2
  change Near C p.1.toNat q.1.toNat ∧ Near C p.2.toNat q.2.toNat
  unfold Near
  omega

private theorem band_diameter {i : Nat} {x y : Int}
    (hx : 0 ≤ x) (hy : 0 ≤ y) (p : Band S i x.toNat) (q : Band S i y.toNat) :
    -(S : Int) ≤ x - y ∧ x - y ≤ (S : Int) := by
  unfold Band at p q
  rw [Nat.succ_mul] at p q
  omega

/-- A portless component lies in the proper square. Equation (4.7) makes
    that square too small to reach both collars. -/
theorem octant_separated (P : Point → Prop) (hk : 0 ≤ K) (hi : 0 < r)
    (hr : r < R)
    (hw : ¬ SqrtSumLE (((R : Int) - r) ^ 2) (2 * (S : Int) ^ 2) (4 * K)) :
    (octantSurvey P K r R S C).Separated
      (Inner (Oct P) K r R) (Outer (Oct P) K r R) := by
  intro t p q hp hq htp htq
  obtain ⟨_, px, pxy⟩ := hp.1.1
  obtain ⟨_, qx, qxy⟩ := hq.1.1
  have far := collar_separation hk (by omega) (by omega) hw hp hq
  have close := distSq_of_box (p := p) (q := q) (S := S)
    (band_diameter px qx htp.1 htq.1)
    (band_diameter (by omega) (by omega) htp.2 htq.2)
  omega

/-- Place each contracted host node in its actual tile column. -/
def hostSchedule (v : (octantSurvey P K r R S C).Valid) :
    Frontier.Schedule (octantSurvey P K r R S C).hostEdge where
  col x := x.tile.col
  right := (octantSurvey P K r R S C).hostRight (fun f => f = Face.right)
  symm := (octantSurvey P K r R S C).host_symm v
  adjacent := (octantSurvey P K r R S C).host_adjacent Job.col (fun f => f = Face.right)
    (fun _ _ _ _ e lt => opposite_adjacent e lt)

/-- The inclusive final column contains all its boundary-only jobs. -/
theorem schedule_cover (hr : r < R) (hS : 0 < S)
    (v : (octantSurvey P K r R S C).Valid) :
    ∀ x, (hostSchedule v).col x < columnCount R S :=
  fun x => x.tile.col_lt hr hS

/-- Every host node comes from a selected row in the scheduled column. -/
theorem scheduled_job (hr : r < R) (hS : 0 < S)
    (v : (octantSurvey P K r R S C).Valid) (x : (octantSurvey P K r R S C).Host) :
    (hostSchedule v).col x < columnCount R S ∧
      selects x.tile.row (rows r R S ((hostSchedule v).col x)) = true ∧
      x.tile.number < jobCount r R S :=
  ⟨schedule_cover hr hS v x, (exact_enumeration hr hS).mpr x.tile.active,
    (number_range hr hS).mpr ⟨x.tile, rfl⟩⟩

end TileOp.Grid
