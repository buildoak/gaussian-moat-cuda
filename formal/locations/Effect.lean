import Still
import TwinFirst

/-!
# Read position 70,807 twice

`same_letters` uses the true graph plus exactly this one wrong decision.
Here we also run the two rounds of the sieve on both complete drawings
using the actual witness words, first as they are and then with just
one word changed. The statement is local. We do not assume that the
two rounds give the true primes everywhere else.
-/

namespace TileOp.Landings
open Radial FalseBridge

theorem keep : ∀ i, 0 < (plus witnesses i).toNat := by
  intro i
  unfold plus
  split
  · decide
  · exact positive _

theorem both {f : Nat → Int} (valid : Sieve.ValidRoots f) :
    Bridge (Both f (plus witnesses)) ∧
    (∀ z, Reach (Edge (Both f (plus witnesses)) 40) Twin.Z' z ↔ z ∈ Twin.board) ∧
    Twin.board.Nodup ∧ Twin.board.length = 206 ∧
    ¬ Reach (Edge (Both f (plus witnesses)) 40) P Twin.Z' :=
  both_drawings valid rfl keep

theorem even_without_a_sieve :
    (∀ z, Reach (Edge GPrime 40) P z ↔ z = P) ∧
    (∀ z, Reach (Edge GPrime 40) Q z ↔ z = Q) ∧
    (∀ z, Reach (Edge GPrime 40) Twin.A z ↔ z = Twin.A) ∧
    (∀ z, Reach (Edge GPrime 40) Twin.B z ↔ z ∈ Twin.crew) ∧
    Twin.crew.length = 204 :=
  actual

/-- Ask about the new pairs in either order. Then ask for the
    letter from absolutely any one of the farms. -/
theorem invisible (prior : ring.Tile → Prop) :
    (∀ p q, New p q ↔ (p,q) ∈ list ∨ (q,p) ∈ list) ∧
    (∀ p q, (p,q) ∈ list → (Ink.graph ring GPrime).point p ∧ (Ink.graph ring GPrime).point q) ∧
    list.Nodup ∧ list.length = 205 ∧ (∀ a ∈ list, (a.2,a.1) ∉ list) ∧
    ring.packets ring.ideal prior = Ink.letter ring wrong ring.innerTest ring.outerTest prior :=
  ⟨fun _ _ => answer,fun _ _ => in_ring,how_many.1,how_many.2.1,how_many.2.2,same_letters prior⟩

end TileOp.Landings
