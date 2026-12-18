import Appointment

/-!
# The same two lines on every sheet

The reader numbers jumps from 1. Internally, landing i + 1 is entry
i of the Lean list. We must remove the later entry first.
-/

namespace TileOp.Thirty
open Radial
set_option Elab.async false
set_option maxHeartbeats 2500000
set_option maxRecDepth 8192

def cutTwo (w : List Point) (i j : Nat) := (w.eraseIdx j).eraseIdx i

private theorem clean : ∀ w ∈ shortest, R ∉ w ∧ J ∉ w ∧
    w[10]? ≠ some C ∧ w[12]? ≠ some C := by
  decide +kernel

private theorem moves {xs : List Point} {i k : Nat} {p : Point}
    (h : xs[k]? = some p) (ne : k ≠ i) :
    ∃ t : Nat, (xs.eraseIdx i)[t]? = some p := by
  by_cases lo : k < i
  · exact ⟨k,by rwa [List.getElem?_eraseIdx_of_lt lo]⟩
  · refine ⟨k-1,?_⟩
    rwa [List.getElem?_eraseIdx_of_ge (by omega),show k-1+1 = k by omega]

private theorem required {xs : List Point} {i j k : Nat} {p : Point}
    (ij : i < j) (h : xs[k]? = some p) (off : p ∉ cutTwo xs i j) : i = k ∨ j = k := by
  by_cases a : j = k
  · exact .inr a
  by_cases b : i = k
  · exact .inl b
  apply False.elim
  by_cases lo : k < j
  · have H : (xs.eraseIdx j)[k]? = some p := by rwa [List.getElem?_eraseIdx_of_lt lo]
    obtain ⟨_,v⟩ := moves H (Ne.symm b)
    exact off (List.mem_of_getElem? v)
  · have H : (xs.eraseIdx j)[k-1]? = some p := by
      rwa [List.getElem?_eraseIdx_of_ge (by omega),show k-1+1 = k by omega]
    obtain ⟨_,v⟩ := moves (i := i) H (by omega)
    exact off (List.mem_of_getElem? v)

private theorem snip : ∀ w ∈ meetings,
    cutTwo w 12 13 = shorten w ∧ (w[13]? = some C → cutTwo w 11 12 = shorten w) := by
  decide +kernel

/-- The complete answer for all 56 walks and every possible pair of
    distinct rows in the internal zero-based convention. -/
theorem two_lines {w : List Point} (h : w ∈ meetings) {i j : Nat} (ij : i < j) :
    cutTwo w i j ∈ shortest ↔
      (i = 12 ∧ j = 13) ∨ (i = 11 ∧ j = 12 ∧ w[13]? = some C) := by
  obtain ⟨c,r,either⟩ := visits.2.2.2.2.2.2.1 _ h
  constructor
  · intro hit
    obtain ⟨nr,nj,eleven,thirteen⟩ := clean _ hit
    have one := required ij r nr
    rcases either with ⟨back,_⟩ | ⟨past,_⟩
    · rcases one with rfl | rfl
      · have le : j ≤ 13 := by
          apply Classical.byContradiction
          intro bad
          apply thirteen
          rw [cutTwo,List.getElem?_eraseIdx_of_ge (by decide),
              List.getElem?_eraseIdx_of_lt (by omega)]
          exact back
        exact .inl ⟨rfl,by omega⟩
      · have ge : 11 ≤ i := by
          apply Classical.byContradiction
          intro bad
          apply eleven
          rw [cutTwo,List.getElem?_eraseIdx_of_ge (by omega),
              List.getElem?_eraseIdx_of_lt (by decide)]
          exact c
        exact .inr ⟨by omega,rfl,back⟩
    · have two := required ij past nj
      exact .inl ⟨by omega,by omega⟩
  · intro answer
    have works := (List.mem_filter.mp (saving.2.2.1 w h)).1
    rcases answer with ⟨rfl,rfl⟩|⟨rfl,rfl,back⟩
    · rwa [(snip _ h).1]
    · rwa [(snip _ h).2 back]

/-- Only rows 13 and 14 work on every sheet. -/
theorem same_two {a b : Nat} (p : 1 ≤ a) (q : a < b) :
    (∀ w ∈ meetings, cutTwo w (a-1) (b-1) ∈ shortest) ↔ a = 13 ∧ b = 14 := by
  have lt : a-1 < b-1 := by omega
  constructor
  · intro every
    have j : ∃ w ∈ meetings, w[13]? ≠ some C := by decide +kernel
    obtain ⟨w,h,u⟩ := j
    rcases (two_lines h lt).mp (every _ h) with good|bad
    · omega
    · exact (u bad.2.2).elim
  · intro eq w h
    exact (two_lines h lt).mpr (.inl ⟨by omega,by omega⟩)

end TileOp.Thirty
