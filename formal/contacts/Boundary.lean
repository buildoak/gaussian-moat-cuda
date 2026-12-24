import Contacts
import Network

/-!
# What can be read from the contacts alone? (§7.6)

Give the jobs just the graph of a network. Their reports determine the
sign of the effective conductance. If a connection exists, doubling
every conductance gives the same graph and a different current.
-/

namespace TileOp.Network
open Contacts

variable {n : Nat} {g : Graph n} {u : Fin n → Int} {J : Type}

theorem sign_from_contacts (s : Solution g u) (D : Cover g.adj J) :
    0 < (current g u).1 ↔ answer (D.report g.high g.low) :=
  (positive_iff s).trans (D.correct g.high g.low)

theorem same_edges (g : Graph n) :
    ({g with edges := g.edges.map twice} : Graph n).adj = g.adj := by
  funext x y
  apply propext
  constructor
  · rintro ⟨f, mem, ends⟩
    obtain ⟨e, inside, rfl⟩ := List.mem_map.mp mem
    exact ⟨e, inside, ends⟩
  · rintro ⟨e, mem, ends⟩
    exact ⟨twice e, List.mem_map.mpr ⟨e, mem, rfl⟩, ends⟩

/-- The two terminal sets and the potential stay fixed. The common
    denominator stays positive while the numerator strictly increases. -/
theorem larger_current (s : Solution g u) (D : Cover g.adj J)
    (yes : answer (D.report g.high g.low)) :
    let g' := {g with edges := g.edges.map twice}
    g'.adj = g.adj ∧ Solution g' u ∧
    (current g' u).2 = (current g u).2 ∧ (current g u).1 < (current g' u).1 := by
  have pos := (sign_from_contacts s D).mpr yes
  obtain ⟨ok, dbl⟩ := doubling s
  refine ⟨same_edges g, ok, ?_⟩
  rw [dbl]
  exact ⟨rfl, show (current g u).1 < 2 * (current g u).1 by omega⟩

end TileOp.Network
