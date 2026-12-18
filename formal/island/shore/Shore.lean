import Defence
import Dilation
import Axis
import TileOp.Island

/-!
# A drawing with two edges

Suppose every jump from green lands on the page and every square
on the page outside the green has a composite norm. A prime can
never leave the green. On the axis we have to test the ordinate
instead, and we need not worry about a landing in negative x since
we fold the walk first.

The proof requires no contour tracing or component enumeration.
It applies to any two drawings on which these checks succeed.
-/

namespace TileOp.Island.Shore
open Radial Enclosure

set_option Elab.async false

abbrev Drawing := Nat → Column

/-- Inclusive lower and upper endpoints, 26 bits apiece. -/
def spans : Nat → Nat → Spans
  | 0, _ => []
  | n+1, w =>
    (w % 67108864, w / 67108864 % 67108864) :: spans n (w / 4503599627370496)

def row (n u m v : Nat) : Column := ⟨spans n u,spans m v⟩

def unpack : Nat → Nat → List Nat
  | 0, _ => []
  | n+1, w => w % 67108864 :: unpack n (w / 67108864)

def Green (f : Drawing) (p : Point) : Prop :=
  ∃ x : Nat, p.1 = (x : Int) ∧ Mem (f x).inside p.2

structure Good (f : Drawing) (x : Nat) : Prop where
  land : ∀ y u v : Int, 0 ≤ u → Mem (f x).inside y →
    distSq (x,y) (u,v) ≤ 36 → Mem (f u.toNat).outside v
  prime : Defended x (f x)
  high : ∀ y : Int, Mem (f x).inside y → 66000000 ≤ y ∧ y ≤ 67000000

def test (f : Drawing) (x : Nat) (ds : List Nat) : Bool :=
  folded x f &&
  (if x = 0 then axis (f x) ds else defend x (f x) ds) &&
  (f x).inside.all fun s => Nat.ble 66000000 s.1 && Nat.ble s.2 67000000

variable {x i j k : Nat} {f : Drawing}

theorem test_sound {ds : List Nat} (ok : test f x ds = true) : Good f x := by
  simp only [test,Bool.and_eq_true] at ok
  refine ⟨folded_sound ok.1.1,?_,?_⟩
  · by_cases eq : x = 0
    · subst x
      exact axis_sound (ds:=ds) (by simpa using ok.1.2)
    · exact defend_sound (ds:=ds) (by simpa [eq] using ok.1.2)
  · rintro y ⟨s,m,a,b⟩
    have t := List.all_eq_true.mp ok.2 s m
    simp only [Bool.and_eq_true,Nat.ble_eq] at t
    omega

/-- Consume exactly one list of divisors per column. -/
def check (f : Drawing) : Nat → List (List Nat) → Bool
  | _, [] => true
  | x, ds::next => test f x ds && check f (x+1) next

def Band (f : Drawing) (i j : Nat) := ∀ x, i ≤ x → x < j → Good f x

theorem band (ds : List (List Nat)) (len : i + ds.length = j)
    (yes : check f i ds = true) : Band f i j := by
  induction ds generalizing i with
  | nil =>
    intro x a b
    simp only [List.length_nil] at len
    omega
  | cons first next ih =>
    simp only [List.length_cons] at len
    rw [check,Bool.and_eq_true] at yes
    intro x a b
    by_cases eq : x = i
    · exact eq.symm ▸ test_sound yes.1
    exact ih (i:=i+1) (by omega) yes.2 x (by omega) b

theorem join (u : Band f i j) (v : Band f j k) : Band f i k := by
  intro x a b
  by_cases small : x < j
  · exact u x a small
  · exact v x (by omega) b

theorem blank (empty : (f x).inside = []) (none : (f x).outside = []) : Good f x := by
  constructor
  · simp [empty,Mem]
  · simp [Defended,none,Mem]
  · simp [empty,Mem]

/-- Stay on the page, then use primality of the landing to get back
    into the green, even if that landing lies on the imaginary axis. -/
theorem island (all : ∀ x, Good f x) (first : Green f seed) : Cut (Green f) := by
  refine ⟨first,?_,?_⟩
  · rintro ⟨x,_,m⟩
    exact (by decide : ¬ (66000000 : Int) ≤ 1) ((all x).high _ m).1
  · rintro p q ⟨x,e,m⟩ edge
    have nonneg := edge.2.1.2.1
    have hit := (all x).land p.2 q.1 q.2 nonneg m (by rw [← e]; exact edge.2.2.2)
    have eq := (Int.toNat_of_nonneg nonneg).symm
    refine ⟨q.1.toNat,eq,(all _).prime q.2 hit ?_⟩
    rw [← eq]
    exact edge.2.1.1

theorem bounded (all : ∀ x, Good f x) : ∀ p, Green f p → p.2 ≤ 67000000 := by
  rintro p ⟨x,_,m⟩
  exact ((all x).high _ m).2

end TileOp.Island.Shore
