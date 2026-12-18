import EveryRow
import OneNumber

/-!
# The numbers in Appendix C.2

How many *different* sites in the octant have one of the norms on
the list? At which of these sites will one particular edit to the
witness table change the verdict? No assertion about the completeness
of the underlying base-two enumeration enters either answer.
-/

namespace TileOp.Landings
open Radial FalseBridge

set_option maxRecDepth 16384

theorem counted :
    (entries.map Prod.fst).Nodup ∧ entries.length = 1595 ∧
    many entries 0 = 282 ∧ many entries 2 = 1304 ∧ many entries 4 = 9 ∧
    (∀ e ∈ entries, OctantCount.Counts (Site e.1) e.2) ∧
    OctantCount.Counts (On entries) 2644 :=
  ⟨on_paper.distinct, on_paper.sizes.1, on_paper.sizes.2.1,
    on_paper.sizes.2.2.1, on_paper.sizes.2.2.2, fun _ h => (on_paper.cases _ h).2,
    on_paper.total⟩

theorem errors {f : Nat → Int} (valid : Sieve.ValidRoots f) {z : Point}
    (here : On entries z) :
    ¬ GPrime z ∧ OneRound f z ∧ ¬ Both f witnesses z :=
  let h := on_paper.effect valid here
  ⟨h.1,h.2.1,h.2.2.1⟩

theorem index_entry : (n,2) ∈ entries := by decide +kernel

theorem one_edit {f : Nat → Int} (valid : Sieve.ValidRoots f) (z : Point) :
    On entries z ∧ Both f (plus witnesses) z ↔ z = other ∨ z = Z := by
  rw [← two_places]
  constructor
  · rintro ⟨h,ok⟩
    have at_n := (on_paper.effect valid h).2.2.2.mp ok
    obtain ⟨_,_,_,side⟩ := h
    exact ⟨at_n,side⟩
  · exact fun h => ⟨⟨_,index_entry,h⟩,(what_if valid h).2.2.2⟩

end TileOp.Landings
