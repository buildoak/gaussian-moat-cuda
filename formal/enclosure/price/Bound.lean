import Race
import AllPages

/-!
# The results of the race

The statements here have no assumptions about a search, a distance
table or a curve. The list of 386 starting intervals is fixed in Here.
-/
namespace TileOp.Enclosure.Price
open Radial

set_option Elab.async false

variable {p q : Point} {n : Nat} {r : Int}

/-- Even without the inner circle there are only three possible finishes. -/
theorem three (start : Other p)
    (walk : Trip p n q) (last : (66297530 : Int)^2 ≤ normSq q) :
    q = peak ∨ q = third ∨ q = early := one_of_three every start walk last

/-- Starting on the second prime, going the farthest takes one extra jump. -/
theorem from_runner_start :
    (∀ q n, Trip runner n q → (66297530 : Int)^2 ≤ normSq q →
      1424 ≤ n ∧ (n = 1424 → q = early) ∧ (q = peak ∨ q = third → 1425 ≤ n)) ∧
    Trip runner 1424 early ∧ Trip runner 1425 peak ∧ Trip runner 1425 third :=
  ⟨fun _ _ => runner_bound every,unrestricted fast_runner,
    unrestricted shorter,unrestricted third_runner⟩

/-- The lower bound does not even require the impala to remain inside
    the annulus or to stay in the octant after its first jump. -/
theorem lower (m : First r p) (walk : Trip p n q) (last : (66297530 : Int)^2 ≤ normSq q) :
    fewest r ≤ n ∧ (n = fewest r → Prize r p ∧ q = early) ∧
    ((q = peak ∨ q = third) →
       fewest r + 1 ≤ n ∧ (n = fewest r + 1 → Prize r p)) :=
  race every m walk last

private theorem attempt {k : Nat} (h : Realised r p k q) :
    fewest r ≤ k ∧ (k = fewest r → Prize r p ∧ q = early) ∧
    ((q = peak ∨ q = third) →
       fewest r + 1 ≤ k ∧ (k = fewest r + 1 → Prize r p)) := by
  obtain ⟨s,t,_,walk⟩ := h
  exact lower s (unrestricted walk)
    ((Overgraph.outer36 (by decide : (6:Int) ≤ 66297536)).mp t.2)

/-- All winners for each of the three starting collars. The three
    minima on the left are attained with both circles in place. -/
theorem winners (lo : 66294371 ≤ r) (hi : r ≤ 66294373) :
    (Realised r p (fewest r) q ↔ Prize r p ∧ q = early) ∧
    (Realised r p (fewest r+1) peak ↔ Prize r p) ∧
    (Realised r p (fewest r+1) third ↔ Prize r p) := by
  constructor
  · constructor
    · exact fun h => (attempt h).2.1 rfl
    · rintro ⟨m,rfl⟩
      exact (win lo hi m).1
  · exact ⟨⟨fun h => ((attempt h).2.2 (.inl rfl)).2 rfl,
        fun h => (win lo hi h).2.1⟩,
      ⟨fun h => ((attempt h).2.2 (.inr rfl)).2 rfl,
        fun h => (win lo hi h).2.2⟩⟩

/-- A final check that the first result is not vacuous. -/
theorem choices :
    (launches.Nodup ∧ launches.length = 4) ∧
    (∀ p, Prize 66294371 p ↔ p ∈ launches) ∧
    (∀ p, Prize 66294372 p ↔ p = middle) ∧
    (∀ p, Prize 66294373 p ↔ p = middle) ∧
    fewest 66294371 = 1309 ∧ fewest 66294372 = 1308 ∧ fewest 66294373 = 1308 :=
  ⟨by decide,fun _ => by simp [Prize],fun _ => by simp [Prize],
    fun _ => by simp [Prize],by decide,by decide,by decide⟩

end TileOp.Enclosure.Price
