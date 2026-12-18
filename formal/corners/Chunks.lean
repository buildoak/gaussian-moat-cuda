import Corners
import Circle

/-!
# Can we do the accounting without finding a single prime?

The count of jobs in the complete grid and two counts for a prefix
of it. Give me the number of the last column the host used and the
target size of a batch. I can work out how many letters were written.

All the statements here concern geometry. They cannot say which
column will have the answer, or whether the machine followed this rule.
-/

namespace TileOp.Grid.Corners

private theorem root {t m : Nat} (ok : m*m ≤ t ∧ t < (m+1)*(m+1)) :
    floorRoot t = m := by
  have := le_floorRoot.mpr ok.1
  have := le_floorRoot (a := m+1) (n := t)
  omega

theorem grid (r R S a b axis lo hi jobs : Nat)
    (inner : disk (inside r S) = a) (outer : disk (outside R S) = b)
    (check : 0 < r ∧ r < R ∧ 0 < S ∧
      (axis*axis ≤ inside r S ∧ inside r S < (axis+1)*(axis+1)) ∧
      (lo*lo ≤ inside r S / 2 ∧ inside r S / 2 < (lo+1)*(lo+1)) ∧
      (hi*hi ≤ outside R S / 2 ∧ outside R S / 2 < (hi+1)*(hi+1)) ∧
      jobs + a + lo = b + axis + 1 + hi) :
    jobCount r R S = jobs ∧ columnCount R S = hi+1 := by
  obtain ⟨pos,h,s,x,y,z,e⟩ := check
  have eq := count pos h s
  rw [inner, outer, root x, last, last, root y, root z] at eq
  rw [upper_columns _ s, last, root z]
  omega

theorem at_column (r R S a b axis lo k jobs : Nat)
    (inner : Total (inside r S) 0 (k+1) a) (outer : Total (outside R S) 0 k b)
    (check : 0 < r ∧ r < R ∧ 0 < S ∧
      (axis*axis ≤ inside r S ∧ inside r S < (axis+1)*(axis+1)) ∧
      (lo*lo ≤ inside r S / 2 ∧ inside r S / 2 < (lo+1)*(lo+1)) ∧
      k*k ≤ outside R S / 2 ∧ jobs + a = b + (axis + 1) + (k - (lo + 1))) :
    firstId r R S k = jobs := by
  obtain ⟨pos,h,s,x,y,z,e⟩ := check
  have limit : k ≤ last (outside R S) := le_floorRoot.mpr z
  have eq := prefix_count pos h s (Nat.le_succ_of_le limit)
  unfold Total at inner outer
  rw [inner, outer, partialSum.eq_1, partialSum.eq_1, root x, last, root y] at eq
  omega

/-- The interval of whole columns starting at i, ending just before j,
    is maximal at this capacity. The start and end counters are cumulative. -/
def Batch (r R S cap i start j stop : Nat) :=
  firstId r R S i = start ∧ firstId r R S j = stop ∧
  i < j ∧ j < columnCount R S ∧
  ∀ k, firstId r R S k ≤ start + cap ↔ k ≤ j

theorem take_batch {r R S cap i start j stop next : Nat}
    (first : firstId r R S i = start) (here : firstId r R S j = stop)
    (after : firstId r R S (j+1) = next)
    (check : i < j ∧ 0 < S ∧ j*j ≤ outside R S / 2 ∧ stop ≤ start + cap ∧ start + cap < next) :
    Batch r R S cap i start j stop := by
  obtain ⟨gap,side,hit,small,big⟩ := check
  refine ⟨first,here,gap,?_,?_⟩
  · rw [upper_columns _ side, Nat.lt_succ_iff, last, le_floorRoot]
    exact hit
  · intro k
    constructor
    · intro room
      apply Classical.byContradiction
      intro no
      have := firstId_mono (r:=r) (R:=R) (S:=S) (show j+1 ≤ k by omega)
      omega
    · intro before
      exact Nat.le_trans (firstId_mono before) (here.symm ▸ small)

/-- The previous batches have all been consumed when the answer arrives,
    and it arrives in this batch. -/
theorem stop_at {r R S cap i start j stop k used : Nat}
    (page : Batch r R S cap i start j stop)
    (answered : firstId r R S k = used)
    (where_ : i < k ∧ k ≤ j) :
    firstId r R S k = used ∧ firstId r R S j = stop ∧
    i < k ∧ k ≤ j ∧ used ≤ stop :=
  ⟨answered, page.2.1, where_.1, where_.2, answered ▸ page.2.1 ▸ firstId_mono where_.2⟩

end TileOp.Grid.Corners
