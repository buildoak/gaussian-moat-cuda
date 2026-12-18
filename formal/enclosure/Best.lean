import Journey
import Approach
import Footprint
import Seeds

/-!
# Which of the other 1,028 would you start from?

Give the impala the entire plane after its first landing. The prime
nearest the origin in the list is isolated. The second nearest attains
the exact upper bound for all the starts other than P and Q. The last
1,310 jumps of our walk give a second solution, this time with both
circles in place.
-/

namespace TileOp.Enclosure
open Radial FromRim FromRim.Wide
set_option Elab.async false
set_option maxRecDepth 8192
set_option maxHeartbeats 6000000

def Other (p : Point) := Here p ∧ GPrime p ∧ p ≠ start ∧ p ≠ Below.second

theorem runner_up : Other runner ∧
    (candidates.filter fun z => decide (normSq z ≤ normSq runner)) = [Below.lone,runner] ∧
    normSq Below.lone < normSq runner := by
  have h := (candidate_iff runner).mp (by decide +kernel)
  exact ⟨⟨h.1,h.2,by decide,by decide⟩, first_two.2, first_two.1⟩

theorem three_starts : Other common ∧ Other middle ∧
    normSq start < normSq middle ∧ normSq middle < normSq Below.second := by
  have a := (candidate_iff common).mp (by decide +kernel)
  have b := (candidate_iff middle).mp (by decide +kernel)
  exact ⟨⟨a.1,a.2,by decide,by decide⟩,⟨b.1,b.2,by decide,by decide⟩,
    distances.2.1,distances.2.2.1⟩

private theorem change_ring {p q : Point} {n : Nat} {xs : List Point}
    {r t R T : Int} (lo : 0 ≤ t) (inside : t ≤ r) (hi : 0 ≤ R) (outside : R ≤ T)
    (h : Walk.Checked 36 r R p n xs q) : Walk.Checked 36 t T p n xs q := by
  have embed : ∀ z, Ring (Oct GPrime) r R z → Ring (Oct GPrime) t T z :=
    fun _ a => ⟨a.1, Int.le_trans (sq_mono lo inside) a.2.1,
      Int.le_trans a.2.2 (sq_mono hi outside)⟩
  induction h with
  | stop a => exact .stop (embed _ a)
  | jump e _ ih => exact .jump ⟨embed _ e.1,ih.first,e.2.2⟩ ih

theorem last_part :
    Walk.Checked 36 66294373 66297531 common 1310 (middle :: journey) peak := by
  have tailWalk : Walk.Checked 36 66294373 66297531 middle 1309 journey peak :=
    change_ring (by decide) (by decide) (by decide) (by decide) walk
  have first : Ring (Oct GPrime) 66294373 66297531 common :=
    ⟨lead.last.1,by decide,by decide⟩
  exact .jump ⟨first,tailWalk.first,by decide,by decide⟩ tailWalk

theorem whole :
    Walk.Checked 36 66294129 66297531 runner 1426 (approach ++ middle :: journey) peak :=
  lead.append (change_ring (by decide) (by decide) (by decide) (by decide) last_part)

private theorem plane {r R : Int} {p q : Point} {n : Nat} {xs : List Point}
    (h : Walk.Checked 36 r R p n xs q) : Reach (Edge GPrime 36) p q :=
  h.reach.mono fun _ _ e => ⟨e.1.1.1,e.2.1.1.1,e.2.2⟩

/-- Put the circles back. P and Q are forbidden as starts only.
    After the first vertex the impala can leave the octant. -/
def Try (r R : Int) : Prop :=
  ∃ p q, Other p ∧ Inner GPrime 36 r R p ∧ Outer GPrime 36 r R q ∧
    Reach (Edge (Ring GPrime r R) 36) p q

theorem in_reach {r R : Int} (lo : 66294371 ≤ r) (hi : r ≤ 66294373)
    (past : 66297531 ≤ R) (stop : R ≤ 66297536) : Try r R := by
  have route : Walk.Checked 36 r R common 1310 (middle :: journey) peak :=
    change_ring (by omega) hi (by decide) past last_part
  refine ⟨common,peak,three_starts.1,⟨⟨route.first.1.1,route.first.2⟩,?_⟩,
    ⟨⟨route.last.1.1,route.last.2⟩,?_⟩,?_⟩
  · apply (Overgraph.inner36 (by omega : 0 ≤ r)).mpr
    exact Int.le_trans (by decide : normSq common ≤ (66294377:Int)^2)
      (sq_mono (by decide) (by omega))
  · apply (Overgraph.outer36 (by omega : 6 ≤ R)).mpr
    exact Int.le_trans (sq_mono (by omega) (by omega : R - 6 ≤ 66297530))
      (by decide)
  · exact route.reach.mono fun _ _ e => ⟨⟨e.1.1.1,e.1.2⟩,⟨e.2.1.1.1,e.2.1.2⟩,e.2.2⟩

theorem from_runner : Reach (Edge GPrime 36) runner peak := plane whole

end TileOp.Enclosure
