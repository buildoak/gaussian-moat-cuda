import TileOp.Walk

/-!
# Get off at the right stop

We want the first 42,035 jumps of a much longer walk. They end
halfway through one of the pieces. We can take what we need from
that piece without proving the primality of the same points again.
-/

namespace TileOp.Walk
open Radial

variable {K r R : Int} {p q z : Point} {n i : Nat} {xs : List Point}

theorem Checked.get_off (a : Checked K r R p n xs q)
    (stop : ((p :: xs).drop i).head? = some z) :
    Checked K r R p i (xs.take i) z := by
  induction a generalizing i with
  | stop here =>
    cases i with
    | zero =>
      obtain rfl := Option.some.inj stop
      exact .stop here
    | succ => simp at stop
  | jump edge route ih =>
    cases i with
    | zero =>
      obtain rfl := Option.some.inj stop
      exact .stop edge.1
    | succ i => exact .jump edge (ih (i:=i) stop)

theorem Checked.in_plane (a : Checked K r R p n xs q) :
    Reach (Edge GPrime K) p q :=
  a.reach.mono fun _ _ h => ⟨h.1.1.1,h.2.1.1.1,h.2.2⟩

end TileOp.Walk
