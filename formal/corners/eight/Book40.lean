import Gradient40

/-!
# Three races across two columns

Write a number on every prime, zero at every start and at least
twice the desired answer at every finish. Pay at most two per jump.
Do this three times. The drawing is always the same except that
one copy ends at x = 450 and another is missing one dot.

The long part of the check is looking for missing primes. We need
do this just once. Extra dots, if any, only help the impala.
-/

namespace TileOp.Corridor
open Radial Walk
set_option Elab.async false

abbrev Row := List (Nat × Nat)
def width (t : Nat) := if Nat.beq t 32768 then 1 else 519

def factor (n d : Nat) : Bool :=
  Nat.ble 2 d && Nat.ble (d+1) n && Nat.beq (n%d) 0

def blank (x y d : Nat) : Bool :=
  if Nat.beq x 0 then !(Nat.beq (y%4) 3) || factor y d else factor (x*x+y*y) d

/-- One divisor for each blank, reading left to right. On the y-axis
    use a divisor of the height, or a dummy if its residue rules it out. -/
def scan (y : Nat) : Nat → Nat → Row → List Nat → Bool
  | 0, _, r, ds => r.isEmpty && ds.isEmpty
  | n+1, x, r, ds =>
    if Nat.beq (r.headD (519,0)).1 x then scan y n (x+1) r.tail ds
    else match ds with
      | [] => false
      | d::rest => blank x y d && scan y n (x+1) r rest

def narrowRow (r : Row) : Row := r.filter fun e => Nat.ble e.1 450

def erasedRow (t : Nat) (r : Row) : Row :=
  if Nat.beq t 10451 then r.filter fun e => !(Nat.beq e.1 450) else r

def prices (r : Row) (t n : Nat) : Bool :=
  (Nat.blt 6 t || r.all fun e => Nat.beq e.2 0) &&
    (Nat.blt t 32762 || r.all fun e => Nat.ble (2*n) e.2)

/-- The laps have two compulsory stops. An odd price can never
    occur on a fastest crossing. -/
def checkpoints (r : Row) (t k : Nat) : Bool :=
  r.all fun e =>
    (!(Nat.beq e.2 5332) || (Nat.beq e.1 444 && Nat.beq t 10405)) &&
    (!(Nat.beq e.2 (2*k)) || (Nat.beq e.1 442 && Nat.beq t 10533))

def test (f g h : Rates) (t : Nat) (ds : List Nat) : Bool :=
  scan (60000000+t) (width t) 0 (g t) ds &&
    (f t).map Prod.fst == (narrowRow (g t)).map Prod.fst &&
    (h t).map Prod.fst == (erasedRow t (g t)).map Prod.fst &&
    prices (f t) t 8426 && prices (g t) t 8415 && prices (h t) t 8423 &&
    agrees f t && agrees g t && agrees h t &&
    checkpoints (g t) t 2700 && checkpoints (h t) t 2708

def Block (f g h : Rates) (lo hi : Nat) : Prop :=
  ∀ t, lo ≤ t → t < hi → ∃ ds, test f g h t ds = true

theorem one (f g h : Rates) (t : Nat) (ds : List Nat)
    (ok : test f g h t ds = true) : Block f g h t (t+1) := by
  intro u a b
  exact (show t = u by omega) ▸ (show ∃ d, test f g h t d = true from ⟨ds,ok⟩)

theorem join {f g h : Rates} {lo mid hi : Nat}
    (l : Block f g h lo mid) (r : Block f g h mid hi) : Block f g h lo hi := by
  intro u a b
  by_cases cut : u < mid
  · exact l _ a cut
  · exact r _ (by omega) b

def Lower (cap : Int) (erase : Bool) (cost : Nat) : Prop :=
  ∀ {p q : Point} {m : Nat} {xs : List Point},
    Checked 40 60000000 60032768 p m xs q →
    (∀ z ∈ p :: xs, z.1 ≤ cap ∧ (erase = true → z ≠ (450,60010451))) →
    SqrtSumLE (normSq p) (60000000^2) 40 → SqrtSumLE (60032768^2) (normSq q) 40 → cost ≤ m

end TileOp.Corridor
