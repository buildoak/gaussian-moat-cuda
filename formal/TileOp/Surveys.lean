import TileOp.Latch
import TileOp.FourLoss
import TileOp.Background
import TileOp.Source32

/-!
# Two checks with the primes put back

In §B.2.4 take the primes in the two clipped halos of tiles A and B.
Certify the recovered route and a lower bound on its length in their
union. In §6.6 check one point in four halos against the ownership rule.
-/

namespace TileOp.Annulus.FourCut.Recovery

open Radial FourLoss Latch Background.BFS
set_option maxRecDepth 8192

private def within (t : narrow.Tile) (p : Point) : Bool :=
  decide (t.col * 5 ≤ p.1.toNat + 2 ∧ p.1.toNat ≤ (t.col+1)*5 + 2 ∧
    t.row * 5 ≤ p.2.toNat + 2 ∧ p.2.toNat ≤ (t.row+1)*5 + 2)

private theorem halo (t : narrow.Tile) (p : Point) :
    within t p = true ↔ narrow.graph.halo t p := by
  rw [within, decide_eq_true_eq]
  change _ ↔ Grid.Halo 5 narrow.C t.col t.row p.1.toNat p.2.toNat
  have margin : narrow.C = 2 := margin_eq (by decide) (by decide)
  rw [margin]
  simp only [Grid.Halo, Grid.WideBand, and_assoc]

def dots : List Point := small.filter fun p => within A p || within B p

theorem surveys (p : Point) : p ∈ dots ↔
    narrow.graph.point p ∧ (narrow.graph.halo A p ∨ narrow.graph.halo B p) := by
  simp only [dots, List.mem_filter, small_iff, Bool.or_eq_true, halo]

theorem two_letters :
    (small.filter (within A)).length = 17 ∧ (small.filter (within B)).length = 10 ∧
    (small.filter fun p => within A p && within B p).length = 8 ∧
    dots.Nodup ∧ dots.length = 19 ∧ dots.filter starts = [(20,31),(15,32)] ∧
    dots.filter finish47 = [(20,41),(17,42)] ∧
    (∀ p ∈ route, p ∈ dots) ∧ route.length = 8 ∧
    (∀ p ∈ [(15,34),(16,35),(18,35),(18,37)], within A p && within B p) := by
  decide +kernel

/-- Give all points at distance at least seven, including the unreachable
    points, the value seven. The values need only rise by at most one per
    jump and take the indicated values at the ends of the walk. -/
def level (p : Point) : Nat :=
  if p ∈ [(20,31),(15,32)] then 0 else
  if p ∈ [(20,33),(15,34)] then 1 else
  if p ∈ [(21,34),(16,35)] then 2 else
  if p ∈ [(18,35),(22,35)] then 3 else
  if p ∈ [(19,36),(18,37)] then 4 else
  if p = (17,38) then 5 else
  if p ∈ [(15,38),(16,39),(17,40)] then 6 else 7

private theorem check_level :
    (∀ p ∈ dots, starts p → level p = 0) ∧
    (∀ p ∈ dots, finish47 p → level p = 7) ∧
    (∀ p ∈ dots, ∀ q ∈ dots, distSq p q ≤ 4 → level q ≤ level p + 1) := by
  decide +kernel

/-- This lower bound is for the search on the regenerated sites. -/
theorem at_least_seven {x y : Point} {n : Nat}
    (first : x ∈ dots) (last : y ∈ dots) (lo : narrow.inner x) (hi : narrow.outer y)
    (walk : Walk (Edge (· ∈ dots) 4) x n y) : 7 ≤ n := by
  have bound : ∀ k z, Walk (Edge (· ∈ dots) 4) x k z → level z ≤ k := by
    intro k z h
    induction h with
    | zero =>
      have beginAt := (List.mem_filter.mp ((FourLoss.marks x).1.mpr lo)).2
      exact Nat.le_of_eq (check_level.1 x first beginAt)
    | @step m u v _ edge ih =>
      exact Nat.le_trans (check_level.2.2 u edge.1 v edge.2.1 edge.2.2.2)
        (Nat.succ_le_succ ih)
  have finish := (List.mem_filter.mp ((FourLoss.marks y).2.mpr hi)).2
  rw [← check_level.2.1 y last finish]
  exact bound n y walk

theorem seven :
    ∃ x y, x ∈ dots ∧ y ∈ dots ∧ narrow.inner x ∧ narrow.outer y ∧
      Walk (Edge (· ∈ dots) 4) x 7 y := by
  refine ⟨(15,32),(17,42), by decide +kernel, by decide +kernel,
    (FourLoss.marks _).1.mp (by decide +kernel), (FourLoss.marks _).2.mp (by decide +kernel), ?_⟩
  apply Walk.step (x := (17,40))
  · apply Walk.step (x := (17,38))
    · apply Walk.step (x := (18,37))
      · apply Walk.step (x := (18,35))
        · apply Walk.step (x := (16,35))
          · apply Walk.step (x := (15,34))
            · exact Walk.step .zero (by unfold Edge; decide +kernel)
            · unfold Edge; decide +kernel
          · unfold Edge; decide +kernel
        · unfold Edge; decide +kernel
      · unfold Edge; decide +kernel
    · unfold Edge; decide +kernel
  · unfold Edge; decide +kernel

end TileOp.Annulus.FourCut.Recovery

namespace TileOp.Source32.Fence

open Radial Replay32 Census
set_option maxRecDepth 8192
def P : Point := (256,261)

private instance point : Decidable (shell.graph.point P) := by
  letI := Annulus.trialPrime
  change Decidable (Ring (Oct GPrime) 101 2823061 P)
  unfold Ring Oct GPrime Gaussian
  infer_instance

theorem prime : shell.graph.point P ∧ normSq P = 133657 := by
  decide +kernel

/-- The composite corner suffices to make all four jobs active. -/
theorem jobs (i j : Nat) (hi : i ≤ 1) (hj : j ≤ 1) :
    Grid.Active 101 2823061 256 i j := by
  refine ⟨256,256,by unfold Grid.InOctant; decide,?_,?_⟩ <;> unfold Grid.Band <;> omega

theorem four (t : shell.Tile) :
    shell.graph.halo t P ↔ t.col ≤ 1 ∧ t.row ≤ 1 := by
  change Grid.Halo 256 shell.C t.col t.row 256 261 ↔ _
  have margin : shell.C = 5 := Annulus.margin_eq (by decide) (by decide)
  rw [margin]
  unfold Grid.Halo Grid.WideBand
  omega

theorem one (t : shell.Tile) : Owns shell t P ↔ t.col = 1 ∧ t.row = 1 := by
  rw [owns_iff]
  rfl

theorem bytes (t : shell.Tile) (owned : Owns shell t P) :
    packed shell t P / 65536 = 133657 ∧
    packed shell t P / 256 % 256 = 0 ∧ packed shell t P % 256 = 5 := by
  obtain ⟨col,row⟩ := (one t).mp owned
  unfold packed
  rw [col,row]
  decide +kernel


def lowerRight : shell.Tile := ⟨1,0,jobs 1 0 (by decide) (by decide)⟩

theorem two_strips : shell.graph.strip lowerRight .left P ∧
    shell.graph.strip lowerRight .top P := by
  change Grid.Strip 256 shell.C 1 0 .left 256 261 ∧ Grid.Strip 256 shell.C 1 0 .top 256 261
  have margin : shell.C = 5 := Annulus.margin_eq (by decide) (by decide)
  rw [margin]
  simp only [Grid.Strip, Grid.Halo, Grid.WideBand, Grid.Near]
  decide

theorem no_owner (q : Point) (h : shell.graph.point q) :
    ¬ Owns shell lowerRight q := by
  have octant := Grid.ring_in_octant h
  have le : q.1.toNat ≤ q.2.toNat := octant.1
  intro owns
  have left : 1 * 256 ≤ q.1.toNat := owns.1
  have top : q.2.toNat < (0+1)*256 := owns.2.2.2
  omega

end TileOp.Source32.Fence
