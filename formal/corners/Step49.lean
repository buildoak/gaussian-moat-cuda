import Step49Book

/-!
# Eight units straight up

Allow all Gaussian primes except Z. From P to Q, without a limit
on x, exactly 49 jumps are necessary and sufficient. The 307,200
shortest walks together use 73 sites. On jump 30 every one goes
four units straight up, on x = 497. Even the rest of each shortest
walk stays inside this strip.
-/

namespace TileOp.Step49
open Radial
set_option Elab.async false
set_option maxRecDepth 8192
set_option maxHeartbeats 2000000

private theorem atStart : P ∈ sheets.front 0 := complete.within _ (by decide) _ complete.source

/-- The lower bound applies in the whole plane. -/
theorem lower {xs : List Point} (path : Goes P xs) : 49 ≤ xs.length := by
  simpa using complete.lower atStart path

/-- Distinguish walks by their sequences of landings. -/
theorem number : ∃ rs : List (List Point), rs.Nodup ∧ rs.length = 307200 ∧
    ∀ xs, xs ∈ rs ↔ Goes P xs ∧ xs.length = 49 := by
  refine ⟨routes sheets 49 0 P, complete.nodup (by decide) _, ?_, ?_⟩
  · rw [complete.counts complete.source (by decide)]
    decide +kernel
  · exact fun _ => complete.listed complete.source (by decide)

/-- Count P as well as the landings, counting a site only once. -/
theorem sites : ∃ ps : List Point, ps.Nodup ∧ ps.length = 73 ∧
    ∀ z, z ∈ ps ↔ ∃ xs, Goes P xs ∧ xs.length = 49 ∧ z ∈ P :: xs :=
  ⟨stops sheets, by decide +kernel, by decide +kernel, complete.used⟩

private theorem known {xs : List Point} (path : Goes P xs) (budget : xs.length ≤ 49)
    {n : Nat} (bound : n ≤ 49) {z : Point} (only : sheets.road n = [z]) :
    (P :: xs)[n]? = some z := by
  have := lower path
  have lt : n < (P :: xs).length := by rw [List.length_cons]; omega
  have atNth := List.getElem?_eq_getElem lt
  have here := complete.position atStart path (by omega) atNth
  rw [Nat.zero_add, only, List.mem_singleton] at here
  exact atNth.trans (congrArg some here)

theorem jump30 {xs : List Point} (path : Goes P xs) (budget : xs.length ≤ 49) :
    (P :: xs)[29]? = some (497,60010428) ∧
    (P :: xs)[30]? = some (497,60010432) :=
  ⟨known path budget (by decide) (by decide +kernel),
   known path budget (by decide) (by decide +kernel)⟩

theorem strip {xs : List Point} (path : Goes P xs) (budget : xs.length ≤ 49) :
    Walk.Checked 40 60000000 60032768 P 49 xs Q ∧ ∀ z ∈ P::xs, z ≠ Z ∧ z.1 ≤ 497 := by
  have proof := complete.bounded atStart path (by omega)
  rw [Nat.le_antisymm budget (lower path)] at proof
  exact proof

/-- Use one such walk to replace P → Z → Q on a crossing. -/
theorem detour :
    ∃ xs, Walk.Checked 40 60000000 60032768 (449,60010446) 49 xs (449,60010454) ∧
      ∀ z ∈ (449,60010446)::xs, z ≠ (450,60010451) ∧ z.1 ≤ 497 := by
  obtain ⟨rs, _, len, mem⟩ := number
  obtain ⟨xs, selected⟩ := List.length_pos_iff_exists_mem.mp
    (show 0 < rs.length by rw [len]; decide)
  obtain ⟨path, length⟩ := (mem _).mp selected
  exact ⟨xs, strip path (Nat.le_of_eq length)⟩

end TileOp.Step49
