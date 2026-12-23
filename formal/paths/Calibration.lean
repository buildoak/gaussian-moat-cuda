import Crossing
import TileOp.Overgraph

/-!
# One more jump in §D.4

The last prime in the §6.1 walk is one jump from the point reported by
the wider search. All the prime factors needed for its Lucas certificate
already have proofs in the walk. Only the exclusion uses a bound from
the search.
-/

namespace TileOp.PaperRoute
open Radial Walk Overgraph
set_option maxRecDepth 4096

private theorem widen {K r T R : Int} {x y : Point} {n : Nat} {xs : List Point}
    (walk : Checked K r T x n xs y) (le : T ^ 2 ≤ R ^ 2) : Checked K r R x n xs y := by
  have keep {z : Point} (h : Ring (Oct GPrime) r T z) : Ring (Oct GPrime) r R z :=
    ⟨h.1, h.2.1, Int.le_trans h.2.2 le⟩
  induction walk with
  | stop site => exact .stop (keep site)
  | jump edge _ ih => exact .jump ⟨keep edge.1, keep edge.2.1, edge.2.2⟩ ih

/-- The same 10,331 jumps and one further landing, even in the original annulus. -/
theorem extended : Checked 36 80000000 80015782 (6703874, 79718621) 10332
    (landings ++ [(6707370, 79734161)]) (6707370, 79734161) := by
  have prime : IsPrime 6402525242690821 :=
    Lucas.check_sound 6402525242690821 6
      [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩, ⟨5, p5⟩, ⟨29, p29⟩,
       ⟨73, p73⟩, ⟨859, p859⟩, ⟨1567, p1567⟩, ⟨37447, p37447⟩] rfl
  have site : Ring (Oct GPrime) 80000000 80015782 (6707370, 79734161) :=
    site_sound (c := ⟨6402525242690821, prime⟩) rfl
  have jump : distSq (6707371, 79734156) (6707370, 79734161) = 26 := by decide
  exact route.append (m := 1)
    (.jump ⟨route.last, site, by decide, by rw [jump]; decide⟩ (.stop site))

theorem span787 : Crosses GPrime 36 80000000 80015787 :=
  (widen extended (R := 80015787) (by decide)).crossing (by decide) (by decide)

theorem arrived790 :
    Arrived (Oct GPrime) 36 80000000 80015790 (6707370, 79734161) ∧
    normSq (6707370, 79734161) = 6402525242690821 := by
  have walk := widen extended (R := 80015790) (by decide)
  exact ⟨⟨walk.last, _, ⟨walk.first, by decide⟩, walk.reach⟩, by decide⟩

/-- The hypothesis is the upper bound on the wider overgraph, supplied by the CPU scan. -/
theorem exclude788 (bound : Wide 6402525242690821) : ¬ Crosses GPrime 36 80000000 80015788 :=
  exclude (R := 80015790) (by decide) (by decide) (by decide) (by decide)
    (coverage (by decide)) bound (by rw [outerLimit36 (by decide)]; decide)

#check extended
#check span787
#check arrived790
#check exclude788
#print axioms extended
#print axioms span787
#print axioms arrived790
#print axioms exclude788

end TileOp.PaperRoute
