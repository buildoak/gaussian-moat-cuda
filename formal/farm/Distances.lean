import ThirtyPaths

/-!
# Where did the nineteen come from?

The proof of the lower bound only needs an outer approximation. Here we
check the actual ledger in §A.6. Every name is new and each name after
the first can be reached from someone on the preceding list.
-/

namespace TileOp.Thirty
open Radial
set_option Elab.async false
set_option maxHeartbeats 2500000
set_option maxRecDepth 8192

theorem sizes :
    (List.range 19).map (fun i => (layer i).length) =
      [1,1,3,6,3,6,13,3,4,5,5,4,8,10,11,14,8,14,15] := by
  decide +kernel

private def newNames (i : Nat) : Bool :=
  (layer i).all fun p => (List.range i).all fun j => decide (p ∉ layer j)

private theorem fresh : (List.range 19).all newNames = true := by
  decide +kernel

private def parents (i : Nat) : Bool :=
  (layer (i+1)).all fun p => (layer i).any fun q => decide (p ≠ q ∧ distSq p q ≤ 36)

private theorem links : (List.range 18).all parents = true := by
  decide +kernel

variable {i : Nat} {p : Point} {xs : List Point}

theorem attained (hi : i ≤ 18) (hp : p ∈ layer i) :
    ∃ ys, Goes p ys ∧ ys.length = i := by
  induction i generalizing p with
  | zero =>
    have eq := List.mem_singleton.mp (show p ∈ [goal] from hp)
    exact ⟨[],eq,rfl⟩
  | succ i ih =>
    have all := List.all_eq_true.mp links i (List.mem_range.mpr hi)
    obtain ⟨q,hq,h⟩ := List.any_eq_true.mp (List.all_eq_true.mp all p hp)
    obtain ⟨ys,g,n⟩ := ih (by omega) hq
    have edge : Edge GPrime 36 p q :=
      ⟨((facts hi).2 p hp).1,((facts (by omega : i ≤ 18)).2 q hq).1,of_decide_eq_true h⟩
    exact ⟨q::ys,by rw [Goes]; exact ⟨edge,g⟩,by rw [List.length_cons,n]⟩

theorem first_time (hi : i ≤ 18) (hp : p ∈ layer i) (g : Goes p xs) : i ≤ xs.length := by
  by_cases short : xs.length < i
  · obtain ⟨j,le,hj⟩ := arrived g (by omega)
    have all := List.all_eq_true.mp fresh i (List.mem_range.mpr (by omega))
    have no := List.all_eq_true.mp (List.all_eq_true.mp all p hp) j
      (List.mem_range.mpr (by omega))
    exact (of_decide_eq_true no hj).elim
  · omega

/-- Exact distance classes in the whole Gaussian plane. -/
theorem distance (hi : i ≤ 18) :
    p ∈ layer i ↔ (∃ xs, Goes p xs ∧ xs.length = i) ∧ ∀ ys, Goes p ys → i ≤ ys.length := by
  constructor
  · exact fun h => ⟨attained hi h,fun _ g => first_time hi h g⟩
  · rintro ⟨⟨xs,g,n⟩,minimal⟩
    obtain ⟨j,le,hj⟩ := arrived g (by omega)
    obtain ⟨ys,back,eq⟩ := attained (by omega) hj
    have := minimal ys back
    rwa [show i = j by omega]

end TileOp.Thirty
