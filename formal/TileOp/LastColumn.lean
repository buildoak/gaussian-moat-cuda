import TileOp.Columns
import TileOp.FixedWidth

/-!
# The last column can be active and redundant

The last lattice abscissa in the octant is X = floor(R/√2). Once a positive
number of complete columns covers X with its halos, every octant walk
is available to the mathematical scan. The protocol for recording an
actual negative run still calls for all the columns.
-/

namespace TileOp.Annulus
open Radial

/-- The whole question can sometimes be answered one column early. -/
theorem exact_prefix {a : Annulus} (A : a.Reports) {n : Nat} (hn : 0 < n)
    (far : Grid.floorRoot (a.R * a.R / 2) ≤ n * a.S + a.C) :
    (a.scan A n).span ↔ a.crossing := by
  refine ⟨a.positive A, fun h => ?_⟩
  rw [scan_corridor_iff A n]
  have keep {p : Point} (hp : Ring (Oct GPrime) a.r a.R p) :
      Ring (Oct (fun q => GPrime q ∧ q.1 ≤ (n * a.S + a.C : Nat))) a.r a.R p := by
    have diagonal := (Grid.ring_in_octant hp).diagonal
    have limit : p.1.toNat ≤ Grid.floorRoot (a.R * a.R / 2) := by
      rw [Grid.le_floorRoot]
      omega
    exact ⟨⟨⟨hp.1.1, by omega⟩, hp.1.2⟩, hp.2⟩
  obtain ⟨x, y, lo, hi, path⟩ := (gaussian_crosses_iff_octant a.K a.r a.R).mp h
  exact ⟨hn, x, y, ⟨keep lo.1, lo.2⟩, ⟨keep hi.1, hi.2⟩,
    path.mono fun _ _ e => ⟨keep e.1, keep e.2.1, e.2.2⟩⟩

namespace FixedWidth

abbrev fortyOne := shell 41 (by decide)

/-- The eighth column starts at 35. The seventh sees through 37.
    By the independent barrier argument this shell has no crossing. -/
theorem seven_of_eight (A : fortyOne.Reports) :
    fortyOne.columns = 8 ∧ (∃ t : fortyOne.Tile, t.col = 7) ∧
    Grid.floorRoot (fortyOne.R * fortyOne.R / 2) = 37 ∧
    7 * fortyOne.S + fortyOne.C = 37 ∧
    ((fortyOne.scan A 7).span ↔ fortyOne.crossing) ∧
    ¬ (fortyOne.scan A 7).span := by
  have x : Grid.floorRoot (fortyOne.R * fortyOne.R / 2) = 37 :=
    margin_eq (by decide) (by decide)
  have margin : fortyOne.C = 2 := margin_eq (n := 4) (by decide) (by decide)
  have right : 7 * fortyOne.S + fortyOne.C = 37 := by rw [margin]; decide
  have exact7 := exact_prefix A (n := 7) (by decide) (Nat.le_of_eq (x.trans right.symm))
  have count := fortyOne.columns_eq (m := 7) (by decide) (by decide)
  have last : 7 < fortyOne.columns := by rw [count]; decide
  obtain ⟨j, active⟩ := (Grid.exact_columns fortyOne.radii fortyOne.side).mp last
  refine ⟨count, ⟨⟨7, j, active⟩, rfl⟩, x, right, exact7, ?_⟩
  intro hit
  have impossible := (pattern (r := 41) (by decide) (by decide)).mp (exact7.mp hit)
  omega

end FixedWidth
end TileOp.Annulus
