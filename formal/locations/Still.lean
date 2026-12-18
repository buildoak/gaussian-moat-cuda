import Ink
import PairsLost

/-!
# Give me every byte of every report

The program may have got 205 answers about connectivity wrong. Even
if I gave you the entire collection of reports you could not tell from
them which of the two graphs I used. Here we keep the inputs to the
earlier status check fixed. The concrete checks on the numbers of
sites and edges before packing are separate.
-/

namespace TileOp.Landings
open Radial FalseBridge Ink

abbrev ring := Annulus.selected40

/-- The whole of each affected component fits in its own tiny box.
    The boxes are attached to the original coordinate system. -/
def Boxes (u : Point) :=
  (175926685 ≤ u.1 ∧ u.1 ≤ 175926691 ∧ 836802520 ≤ u.2 ∧ u.2 ≤ 836802526) ∨
  (280907413 ≤ u.1 ∧ u.1 ≤ 280907510 ∧ 807638300 ≤ u.2 ∧ u.2 ≤ 807638430)

private theorem small_box {u : Point} (h : Trio u) : Boxes u := by
  rcases h with rfl | rfl | rfl <;> left <;> decide

theorem boxes {z u : Point} (p : wrong z) (e : ¬ GPrime z)
    (h : Reach (Edge wrong 40) z u) : Boxes u := by
  rcases p.resolve_left e with rfl | rfl
  · exact small_box (three.mp h)
  · exact .inr (Twin.bounds (large.mp h))

/-- No point of either box touches a strip of *any* tile. -/
theorem no_strip {u : Point} (h : Boxes u) (t : ring.Tile) (f : Grid.Face) :
    ¬ (graph ring wrong).strip t f u := by
  have six : ring.C = 6 :=
    Annulus.margin_eq (n:=40) (c:=6) (by decide) (by decide)
  change ¬ Grid.Strip 256 ring.C t.col t.row f u.1.toNat u.2.toNat
  rw [six]
  intro bad
  have near := bad.2
  cases f <;> dsimp only [Grid.Near] at near <;> rcases h with h | h <;> omega

theorem away {u : Point} (h : Boxes u) :
    0 < u.1 ∧ u.1 < u.2 ∧
    (855000001+7)^2 < normSq u ∧ normSq u < (855262145-7)^2 := by
  unfold normSq
  rcases h with ⟨a,b,c,d⟩ | ⟨a,b,c,d⟩ <;>
    have := sq_mono (by decide) a <;>
    have := sq_mono (by decide) c <;>
    have := sq_mono (by omega) b <;>
    have := sq_mono (by omega) d <;> omega

theorem no_mark {u : Point} (h : Boxes u) :
    ¬ ring.innerTest u ∧ ¬ ring.outerTest u := by
  have bound := away h
  constructor
  · change ¬ (normSq u - 855000001^2 - 40)^2 ≤ 4 * 855000001^2 * 40
    have test := sq_mono (x:=(855000001+7)^2 - 855000001^2 - 40)
      (y:=normSq u - 855000001^2 - 40) (by decide) (by omega)
    omega
  · change ¬ (855262145^2 - normSq u + 40)^2 ≤ 4 * 855262145^2 * 40
    have test := sq_mono (x:=855262145^2 - (855262145-7)^2 + 40)
      (y:=855262145^2 - normSq u + 40) (by decide) (by omega)
    omega

/-- If the new vertex has a real neighbour, the nonempty bit
    presents no additional problem. Here are the two neighbours. -/
theorem already {z : Point} (p : wrong z) (e : ¬ GPrime z) :
    ∃ y, (graph ring GPrime).point y ∧ distSq z y ≤ ring.K := by
  rcases p.resolve_left e with rfl | rfl
  · exact ⟨P,⟨⟨prime_P,by decide,by decide⟩,by decide,by decide⟩,by decide⟩
  · have m : Twin.A ∈ Twin.dots := List.mem_cons_self
    have yes := (Twin.prime_iff (Twin.on_map (List.mem_cons_of_mem _ m))).mpr m
    exact ⟨Twin.A,⟨⟨yes,by decide,by decide⟩,by decide,by decide⟩,by decide⟩

/-- Equality at every tile and every address in the packet. No input
    here from either of the large searches. -/
theorem same_letters (prior : ring.Tile → Prop) :
    ring.packets ring.ideal prior = letter ring wrong ring.innerTest ring.outerTest prior := by
  rw [← Ink.original]
  apply with_neighbours ring GPrime wrong ring.innerTest ring.outerTest prior
    (fun _ h => .inl h)
  · intro z hz fake u route
    have small := boxes hz.1.1 fake route
    exact ⟨(no_mark small).1,(no_mark small).2,no_strip small⟩
  · intro z hz fake
    exact already hz.1.1 fake

theorem in_ring {p q : Point} (pair : (p,q) ∈ list) :
    (graph ring GPrime).point p ∧ (graph ring GPrime).point q := by
  have member (w : Point) (pr : GPrime w)
      (x : Boxes w) : (graph ring GPrime).point w := by
    obtain ⟨h,g,lo,hi⟩ := away x
    change Ring (Oct GPrime) 855000001 855262145 w
    exact ⟨⟨pr,by omega,by omega⟩,by omega,by omega⟩
  have gain := answer.mpr (Or.inl pair)
  have points : Boxes p ∧ Boxes q := by
    rcases origins gain with ⟨a,b⟩ | ⟨a,b⟩
    · exact ⟨small_box a,small_box b⟩
    · exact ⟨.inr (Twin.bounds a),.inr (Twin.bounds b)⟩
  exact ⟨member p gain.1 points.1,
    member q gain.2.1 points.2⟩

end TileOp.Landings
