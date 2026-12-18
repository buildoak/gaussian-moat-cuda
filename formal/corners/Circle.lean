import Disk

/-!
# Walking back along the circle

One square root per block is enough. Start at the last column of
the block, with the highest point on that column. Go one unit to
the left. Our point still fits. Can we go up one unit as well?

We need never ask this question twice in the same column. If we
could go up two, the point one unit above our previous position
would also have fitted. This is where we use the octant.
-/

namespace TileOp.Grid.Corners

/-- Read n columns, right to left, down to and including column base.
    y is the height we bring in. s counts all points so far. The two
    calls use literal natural number operations for kernel reduction. -/
def walk (t n base : Nat) : Nat → Nat → Nat :=
  Nat.rec (motive := fun _ => Nat → Nat → Nat)
    (fun _ s => s)
    (fun i next y s =>
      let x := Nat.add base i
      let z := Nat.add y 1
      bif Nat.ble (Nat.add (Nat.mul x x) (Nat.mul z z)) t
      then next z (Nat.add s (Nat.sub (Nat.add z 1) x))
      else next y (Nat.add s (Nat.sub z x))) n

private theorem step (t n a y s : Nat) :
    walk t (n+1) a y s =
      if (a+n)*(a+n) + (y+1)*(y+1) ≤ t
      then walk t n a (y+1) (s + (y+1+1-(a+n)))
      else walk t n a y (s + (y+1-(a+n))) := by
  let w := (a+n)*(a+n) + (y+1)*(y+1)
  change (bif w.ble t then walk t n a (y+1) (s + (y+1+1-(a+n)))
           else walk t n a y (s + (y+1-(a+n)))) =
    if w ≤ t then _ else _
  cases e : w.ble t
  · have h : ¬ w ≤ t := by rw [← Nat.ble_eq, e]; decide
    rw [if_neg h]
    rfl
  · rw [if_pos (Nat.le_of_ble_eq_true e)]
    rfl

private def Top (t x y : Nat) : Prop :=
  x ≤ y ∧ x*x + y*y ≤ t ∧ t < x*x + (y+1)*(y+1)

private def Ready (t x y : Nat) : Prop :=
  x ≤ y ∧ x*x + y*y ≤ t ∧ t < x*x + (y+2)*(y+2)

variable {t x y : Nat}

private theorem Top.ready (h : Top t x y) : Ready t x y := by
  obtain ⟨a,b,c⟩ := h
  have := Nat.mul_self_le_mul_self (show y+1 ≤ y+2 by omega)
  exact ⟨a,b,by omega⟩

private theorem square (i : Nat) : (i+1)*(i+1) = i*i + 2*i + 1 := by
  rw [Nat.succ_mul, Nat.mul_succ]
  omega

private theorem Top.previous (h : Top t (x+1) y) : Ready t x y := by
  unfold Top at h
  rw [square x] at h
  unfold Ready
  rw [show y+2 = y+1+1 from rfl, square (y+1)]
  omega

private theorem Top.height (h : Top t x y) : tall t x = y+1-x := by
  unfold Top at h
  have low : y ≤ floorRoot (t - x*x) := le_floorRoot.mpr (by omega)
  have high : ¬ y+1 ≤ floorRoot (t - x*x) := by
    rw [le_floorRoot]
    omega
  rw [tall, show floorRoot (t - x*x) = y from by omega]

private theorem sum_walk (t a n y s : Nat)
    (start : ∀ i, n = i+1 → Ready t (a+i) y) :
    partialSum t a + walk t n a y s = partialSum t (a+n) + s := by
  induction n generalizing y s with
  | zero => rfl
  | succ i ih =>
    have h := start i rfl
    rw [step, ← Nat.add_assoc a i 1, partialSum]
    split
    · rename_i valid
      have top : Top t (a+i) (y+1) := ⟨by have := h.1; omega, valid, h.2.2⟩
      have previous : ∀ j, i = j+1 → Ready t (a+j) (y+1) := by
        rintro j rfl
        exact top.previous
      rw [ih _ _ previous, top.height]
      omega
    · rename_i outside
      have top : Top t (a+i) y := ⟨h.1, h.2.1, Nat.lt_of_not_le outside⟩
      have previous : ∀ j, i = j+1 → Ready t (a+j) y := by
        rintro j rfl
        exact top.previous
      rw [ih _ _ previous, top.height]
      omega

/-- A count for the half-open interval of columns [lo,hi). -/
def Total (t lo hi n : Nat) : Prop :=
  partialSum t hi = partialSum t lo + n

/-- Besides the number of points we supply the highest ordinate in
    the last column. Check the two squares around that ordinate. -/
def verifies (t lo hi y n : Nat) : Bool :=
  let x := hi - 1
  decide (lo < hi ∧ x ≤ y ∧ x*x + y*y ≤ t ∧ t < x*x + (y+1)*(y+1)) &&
    walk t (hi-lo) lo y 0 == n

theorem summed (t lo hi y n : Nat) (check : verifies t lo hi y n = true) :
    Total t lo hi n := by
  simp only [verifies, Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq] at check
  obtain ⟨⟨lt, h⟩, count⟩ := check
  have top : Top t (hi-1) y := h
  have start : ∀ i, hi-lo = i+1 → Ready t (lo+i) y := by
    intro i gap
    rw [show lo+i = hi-1 by omega]
    exact top.ready
  have sum := sum_walk t lo (hi-lo) y 0 start
  rw [count, show lo+(hi-lo) = hi by omega, Nat.add_zero] at sum
  exact sum.symm

theorem combine {t a b c p q : Nat} (l : Total t a b p) (r : Total t b c q) :
    Total t a c (p+q) := by
  unfold Total at *
  rw [r, l, Nat.add_assoc]

theorem finish {t hi n : Nat} (all : Total t 0 hi n)
    (ends : 0 < hi ∧ 2*(hi-1)*(hi-1) ≤ t ∧ t < 2*hi*hi) :
    disk t = n := by
  rw [Nat.mul_assoc, Nat.mul_assoc 2 hi] at ends
  have lo : hi-1 ≤ last t := le_floorRoot.mpr (by omega)
  have up : ¬ hi ≤ last t := by
    rw [last, le_floorRoot]
    omega
  rw [disk, show last t + 1 = hi by omega, all, partialSum, Nat.zero_add]

end TileOp.Grid.Corners
