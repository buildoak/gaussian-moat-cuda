import TileOp.Tips
import TileOp.Grid

/-!
# Is there a jump out of a set of cells?

Consider the upper certificate of John Tinsman, doi:10.5281/zenodo.24600452.
His row b and column a correspond to our point (b,a). We only need the
set of cells the file describes. There is no appeal to simplicity or
orientation of a curve.

In each target row enlarge the gaps by the possible horizontal reach
of a jump. Only source cells covered by some enlarged gap need to be
tested. When a gap has no right endpoint, intersect it with the range
of columns the checker visits. The proofs need only that the resulting
intervals cover each possible outside endpoint.

The hypotheses below are the checks on the supplied data. Lean does
not read the archive or establish that the programs met them.
-/

namespace TileOp.Curve

open Radial Tips

set_option Elab.async false

variable {K M : Int} {p q : Point} {I : Point → Prop} {d : Int → Int}

/-- d(t) is the horizontal allowance for a difference t in row number.
    An overestimate works provided the extra tests succeed as well. -/
def Widths (K : Int) (d : Int → Int) : Prop :=
  ∀ t : Int, t^2 ≤ K → 0 ≤ d t ∧ K - t^2 < (d t + 1)^2

theorem rectangle (width : Widths K d) (near : distSq p q ≤ K) :
    (p.1 - q.1)^2 ≤ K ∧
    p.2 - d (p.1 - q.1) ≤ q.2 ∧ q.2 ≤ p.2 + d (p.1 - q.1) := by
  have h := sq_nonneg (p.2 - q.2)
  unfold distSq at near
  have ht : (p.1 - q.1)^2 ≤ K := by omega
  obtain ⟨h₀,h₁⟩ := width _ ht
  have hx : distSq (0,p.2) (0,q.2) ≤ K - (p.1 - q.1)^2 := by
    simp only [distSq, Int.sub_self]
    omega
  have h₂ := (bounds_of_distSq h₀ h₁ hx).2
  dsimp at h₂
  exact ⟨ht,by omega,by omega⟩

def radius (K t : Int) : Int := Grid.floorRoot (K - t^2).toNat

theorem widths (K : Int) : Widths K (radius K) := by
  intro t ht
  exact ⟨Int.natCast_nonneg _,(Grid.margin_spec (K := K-t^2) (by omega)).2⟩

/-- At the integer square root, the interval test is exact. -/
theorem rectangle_iff :
    distSq p q ≤ K ↔
      (p.1 - q.1)^2 ≤ K ∧
      p.2 - radius K (p.1 - q.1) ≤ q.2 ∧
      q.2 ≤ p.2 + radius K (p.1 - q.1) := by
  refine ⟨rectangle (widths K),?_⟩
  rintro ⟨ht,left,right⟩
  have h : (p.2-q.2)^2 ≤ radius K (p.1-q.1)^2 :=
    sq_le_of_abs_bound ⟨by omega,by omega⟩
  have h₁ : radius K (p.1-q.1)^2 ≤ K - (p.1-q.1)^2 :=
    (Grid.margin_spec (by omega)).1
  unfold distSq
  omega

/-- A source meets the dilation of a gap exactly when its interval of
    possible landing columns overlaps the gap. -/
theorem dilation {l u x r : Int} (interval : l ≤ u) (radius : 0 ≤ r) :
    l - r ≤ x ∧ x ≤ u + r ↔
      ∃ y, l ≤ y ∧ y ≤ u ∧ x-r ≤ y ∧ y ≤ x+r := by
  constructor
  · intro h
    exact ⟨max l (x-r),by omega,by omega,by omega,by omega⟩
  · rintro ⟨y,hl,hu,hx,hy⟩
    omega

/-- intervals b l u records the inclusive columns [l,u] in row b. -/
abbrev Intervals := Int → Int → Int → Prop

def Covers (J : Intervals) (p : Point) : Prop :=
  ∃ l u, J p.1 l u ∧ l ≤ p.2 ∧ p.2 ≤ u

def Test (K : Int) (d : Int → Int) (gaps : Intervals) (p : Point) : Prop :=
  ∃ b l u, 0 ≤ b ∧ (p.1-b)^2 ≤ K ∧ gaps b l u ∧
    l - d (p.1-b) ≤ p.2 ∧ p.2 ≤ u + d (p.1-b)

theorem must_test {gaps : Intervals} (width : Widths K d) (row : 0 ≤ q.1)
    (near : distSq p q ≤ K) (outside : Covers gaps q) : Test K d gaps p := by
  obtain ⟨l,u,g,hl,hu⟩ := outside
  obtain ⟨ht,ha,hb⟩ := rectangle width near
  exact ⟨q.1,l,u,row,ht,g,by omega,by omega⟩

/-- "keep" can be a one-sided test. Every prime in the octant must
    survive it. The separate tail test can use an exact prime check. -/
structure Report (K M : Int) (I : Point → Prop)
    (gaps : Intervals) (d : Int → Int) (keep : Point → Prop) : Prop where
  start : I (1,1)
  widths : Widths K d
  cover : ∀ p q, I p → distSq p q ≤ K →
    0 ≤ q.1 → q.1 ≤ q.2 → ¬I q → Covers gaps q
  primes : ∀ q, Oct GPrime q → keep q
  pairs : ∀ p, I p → keep p → Test K d gaps p →
    ∀ q, 0 ≤ q.1 → q.1 ≤ q.2 → ¬I q →
    (p.1-q.1)^2 ≤ K →
    p.2 - d (p.1-q.1) ≤ q.2 → q.2 ≤ p.2 + d (p.1-q.1) →
    keep q → ¬GPrime p ∨ ¬GPrime q
  tails : ∀ p, I p → 0 ≤ p.1 → p.1 ≤ p.2 → M < normSq p → ¬GPrime p

variable {gaps : Intervals} {keep : Point → Prop}

theorem stays (r : Report K M I gaps d keep)
    (inside : I p) (jump : Edge (Oct GPrime) K p q) : I q := by
  obtain ⟨a,b,_,dist⟩ := jump
  obtain ⟨h₁,h₂⟩ := b.2
  apply Classical.byContradiction
  intro out
  have mark := must_test r.widths h₁ dist (r.cover p q inside dist h₁ h₂ out)
  obtain ⟨ht,hx,hy⟩ := rectangle r.widths dist
  rcases r.pairs p inside (r.primes p a) mark q h₁ h₂ out ht hx hy (r.primes q b) with h | h
  · exact h a.1
  · exact h b.1

theorem trapped (r : Report K M I gaps d keep)
    (path : SeedReach (Oct GPrime) K p) : I p ∧ Oct GPrime p := by
  induction path with
  | refl => exact ⟨r.start,prime_one_add_i,by decide,by decide⟩
  | step _ jump ih => exact ⟨stays r ih.1 jump,jump.2.1⟩

theorem upper (r : Report K M I gaps d keep)
    (path : SeedReach GPrime K p) : normSq p ≤ M := by
  obtain ⟨inside,prime,lo,hi⟩ := trapped r (seed_fold path)
  rw [← normSq_fold p]
  exact Int.le_of_not_gt fun h => r.tails _ inside lo hi h prime

theorem ceiling (r : Report K M I gaps d keep) (low : 2 ≤ K) : Ceiling K M := by
  refine ⟨?_,fun _ => upper r,fun i z h => upper r (FromOne.reachable_iff.mpr ⟨i,h⟩)⟩
  intro z path
  rcases seed_of_origin low path with h | h
  · subst z
    have := upper (p := (1,1)) r Reach.refl
    exact Int.le_trans (by decide) this
  · exact upper r h

/-- The path and the curve are separate witnesses. -/
theorem together (low : 2 ≤ K) (r : Report K (normSq p) I gaps d keep)
    (prime : Oct GPrime p) (path : SeedReach GPrime K p) : Exact K p :=
  exact_of_hit low (ceiling r low) prime path

end TileOp.Curve
