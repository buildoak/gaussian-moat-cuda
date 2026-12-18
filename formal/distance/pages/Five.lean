import Book

/-!
# The jump immediately after Y

When the two walks meet again, the next jump is straight up by
four. Look at the endpoints and the three lattice sites in between.
This runs exactly the test used on the 5,133 columns in the proof.
-/

namespace TileOp.Distance.Paper.Five
open Enclosure Enclosure.Price

set_option Elab.async false

def pencil : Drawing :=
  fun x => if x = 6707227 then [(79731368,79731372)] else []

def ink (a b : Nat) : Rates :=
  fun x => if x = 6707227 then [(79731368,a),(79731372,b)] else []

/-- The old and new prices at Y and the next stop. Supply one proper
    divisor for each of the three omitted points, from bottom to top. -/
theorem paid :
    test pencil pencil (ink 8907 8908) (ink 8331 8332) 6707227 [2,13,2] = true := by
  decide +kernel

/-- The norm in the middle is odd. One divides it too. -/
theorem wrong_divisors :
    test pencil pencil (ink 8907 8908) (ink 8331 8332) 6707227 [2,2,2] = false ∧
    test pencil pencil (ink 8907 8908) (ink 8331 8332) 6707227 [2,1,2] = false := by
  decide +kernel

/-- Leave the new price at the top and copy the old one at the
    bottom. Going up looks cheap. Now try jumping back down. -/
theorem wrong_sheet :
    test pencil pencil (ink 8907 8908) (ink 8907 8332) 6707227 [2,13,2] = false := by
  decide +kernel

/-- Can I leave out Y on just the first sheet? The second sheet pays
    for division. The first sheet has to keep every mark on its land. -/
theorem erasure :
    test pencil pencil (fun x => (ink 8907 8908 x).tail)
      (ink 8331 8332) 6707227 [2,13,2] = false := by
  decide +kernel

end TileOp.Distance.Paper.Five
