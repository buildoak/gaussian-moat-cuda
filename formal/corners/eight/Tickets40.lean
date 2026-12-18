import Book40

/-!
# One price, two places or three

Read the drawing in horizontal rows, beginning at y = 60,000,000.
The first six bits tell us how many places are marked. For each place
read x in ten bits and three prices in fifteen bits apiece. A price
of 32767 means there is no mark at that place on that drawing.

Each row occupies 2,316 bits. Eight rows share a word. For the
separate list of blanks we use one 26-bit divisor per blank.
-/

namespace TileOp.Corridor

set_option Elab.async false

def divisors : Nat → Nat → List Nat
  | 0, _ => []
  | n+1, w => w % 67108864 :: divisors n (w >>> 26)

private def read (shift : Nat) : Nat → Nat → List (Nat × Nat)
  | 0, _ => []
  | n+1, w =>
    let a := (w >>> shift) % 32768
    let rest := read shift n (w >>> 55)
    bif Nat.beq a 32767 then rest else (w % 1024, a) :: rest

def row (word : Nat → Nat) (shift : Nat) : Rates := fun t =>
  bif Nat.blt t 32769 then
    let chunk := word (t/8)
    let data := (chunk >>> (2316 * (t%8))) % (1 <<< 2316)
    read shift (data % 64) (data >>> 6)
  else []

end TileOp.Corridor
