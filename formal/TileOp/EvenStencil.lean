import TileOp.Local
import TileOp.Threshold

/-!
# How many of the lookups could ever succeed? (§7.1)

The standard backward table lists every geometrically possible jump.
If all occupied sites have the same colour on a chessboard, a jump
which changes colour is a wasted lookup. This argument works even
for a sieve which has let some composites through.

We prove equality of the two lists of successful lookups, including
the order. There is no claim about GPU execution time.
-/

namespace TileOp.EvenStencil

open Local

def keep (d : Pair) : Bool := decide ((d.1 + d.2) % 2 = 0)

def table (K : Int) (C : Nat) := (stencil K C).filter keep

variable {V : Pair → Prop} (B : Bitmap V)

/-- The shortened list of offsets is used before looking up the bits. -/
def targets (p : Pair) (ds : List Pair) :=
  ((ds.filter keep).map (move p)).filter fun q => decide (B.bits[B.site q]? = some true)

def scan (K : Int) (C : Nat) :=
  B.sites.flatMap fun p => (targets B p (stencil K C)).map fun q => (p, q)

/-- Once the origin of the jump is occupied, every discarded
    displacement lands on an unoccupied square. -/
theorem lookups (same : ∀ p q, V p → V q → (p.1 + p.2) % 2 = (q.1 + q.2) % 2)
    {p : Pair} (hp : V p) (ds : List Pair) :
    targets B p ds =
      (ds.map (move p)).filter fun q => decide (B.bits[B.site q]? = some true) := by
  unfold targets
  induction ds with
  | nil => rfl
  | cons d ds ih =>
    by_cases ok : keep d = true
    · simp only [List.filter_cons, ok, if_true, List.map_cons, ih]
    · have empty : B.bits[B.site (move p d)]? ≠ some true := by
        intro hit
        have eq := same p (move p d) hp ((B.occupied _).mp hit)
        unfold move at eq
        simp only [keep, decide_eq_true_eq] at ok
        omega
      simp only [List.filter_cons, ok, Bool.false_eq_true, if_false, List.map_cons, ih, decide_eq_true_eq, empty]

theorem same_scan (same : ∀ p q, V p → V q → (p.1 + p.2) % 2 = (q.1 + q.2) % 2)
    (K : Int) (C : Nat) : scan B K C = B.scan K C := by
  unfold scan Bitmap.scan
  simp only [List.flatMap_def]
  congr 1
  apply List.map_congr_left
  intro p hp
  rw [lookups B same ((B.sites_mem p).mp hp)]
  rfl

theorem sizes :
    ((stencil 36 6).length, (table 36 6).length) = (56, 30) ∧
    ((stencil 40 6).length, (table 40 6).length) = (64, 34) ∧
    ((stencil 50 7).length, (table 50 7).length) = (80, 40) := by
  decide +kernel

/-- Crossing the square 49 adds two rows and two columns to a halo.
    It adds no usable offset in the same-colour calculation. -/
theorem at_seven : (stencil 49 7).length = 74 ∧ table 49 7 = table 40 6 := by
  decide +kernel

open Radial

private theorem parity (x : Int) : x ^ 2 % 2 = x % 2 := by
  rw [show x ^ 2 = x * x by grind, Int.mul_emod]
  rcases (show x % 2 = 0 ∨ x % 2 = 1 by omega) with h | h <;> rw [h] <;> decide

/-- For arbitrary subsets of the primes beyond the four exceptions
    in §4.6, no assumption on the shape of the tile is needed. -/
theorem away (domain : ∀ p, V p → GPrime p ∧ ¬ Threshold.Exceptional p)
    (K : Int) (C : Nat) : scan B K C = B.scan K C := by
  apply same_scan
  intro p q hp hq
  have a := domain p hp
  have b := domain q hq
  have even : distSq p q % 2 ≠ 1 := fun h =>
    (Threshold.odd_endpoint a.1 b.1 h).elim a.2 b.2
  have := parity (p.1 - q.1)
  have := parity (p.2 - q.2)
  unfold distSq at even
  omega

/-- Symmetrize the shortened table as in the original undirected graph. -/
def jumps (K : Int) (C : Nat) (p q : Point) :=
  offset p q ∈ table K C ∨ offset q p ∈ table K C

theorem colour {K : Int} {C : Nat} {p q : Point} (h : Reach (jumps K C) p q) :
    (p.1 + p.2) % 2 = (q.1 + q.2) % 2 := by
  induction h with
  | refl => rfl
  | step _ edge ih =>
    simp only [jumps, table, List.mem_filter, keep, decide_eq_true_eq, offset] at edge
    omega

/-- At the origin we would lose a connection even given every
    lattice point as an intermediate landing. -/
theorem first_step {K : Int} (unit : 1 ≤ K) (C : Nat) :
    Edge GPrime K (1,1) (1,2) ∧ ¬ Reach (jumps K C) (1,1) (1,2) := by
  refine ⟨⟨prime_one_add_i, prime_one_add_two_i, by decide, ?_⟩, fun h => ?_⟩
  · exact Int.le_trans (by decide) unit
  · have := colour h
    revert this
    decide

end TileOp.EvenStencil
