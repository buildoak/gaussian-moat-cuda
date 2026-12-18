import Windows
import Defence
import Dilation

/-!
# A closed set for the six-unit impala

Colour every possible takeoff on the map green. Give the impala every
possible landing, even a composite. To get back to the green after one
jump on primes we only need to examine the sites in the margin.

There is no assumption that the green cells are prime, connected,
or minimal. No primality tests or searches are needed in the interior.
-/

namespace TileOp.Enclosure
open Radial FromRim FromRim.Wide

set_option Elab.async false

def blank : Column := ⟨[],[]⟩

/-- Each list travels as a single numeral, low entry first.
    The proof checks the decoded data. -/
def unpack (base : Nat) : Nat → Nat → List Nat
  | 0, _ => []
  | n+1, w => (w % base) :: unpack base n (w / base)

def intervals : Nat → Nat → Spans
  | 0, _ => []
  | n+1, w => (w % 67108864, w / 67108864 % 67108864) ::
      intervals n (w / 4503599627370496)

def column (n a m b : Nat) : Column := ⟨intervals n a,intervals m b⟩

variable {x a b c : Nat} {f : Nat → Column} {p q : Point}

def middle : Point := (39409741,53308694)
def peak : Point := (39411816,53311081)

def Under (p : Point) : Prop := normSq p < normSq peak ∨ p = peak

theorem before_collar {p : Point} (h : Under p) :
    normSq p < (66869528 : Int)^2 := by
  have gap : normSq peak < (66869528 : Int)^2 := by decide
  exact h.elim (fun lt => Int.lt_trans lt gap) (fun e => e.symm ▸ gap)

private def near (x : Nat) (s : Spans) : Bool :=
  s.all fun e => Nat.blt (x*x + e.2*e.2) 4395362597806417 ||
    (x == 39411816 && e.2 == 53311081)

private theorem near_sound {s : Spans} (ok : near x s = true)
    {y : Int} (m : Mem s y) : Under (x,y) := by
  obtain ⟨i,mem,lo,hi⟩ := m
  have z := List.all_eq_true.mp ok i mem
  simp only [Bool.or_eq_true, Bool.and_eq_true, Nat.blt_eq, beq_iff_eq] at z
  rcases z with bound | ⟨eq,ey⟩
  · left
    have top : normSq peak = 4395362597806417 := by decide
    rw [top]
    have t := Int.ofNat_lt.mpr bound
    simp only [Int.natCast_add,Int.natCast_mul] at t
    refine Int.lt_of_le_of_lt (Int.add_le_add_left (sq_mono (by omega) hi) ((x : Int)^2)) ?_
    simp only [Int.pow_succ, Int.pow_zero, Int.one_mul]
    exact t
  · subst x
    rw [ey] at hi
    by_cases eq : y = (53311081 : Int)
    · right
      rw [eq]
      rfl
    · left
      have lt : y < (53311081 : Int) := by omega
      exact Int.add_lt_add_left (sq_strict (by omega) lt) _

structure Good (f : Nat → Column) (x : Nat) : Prop where
  land : Contained x f
  back : Defended x (f x)
  bound : ∀ y : Int, Mem (f x).inside y → Under (x,y)

theorem blank_good (empty : f x = blank) : Good f x := by
  constructor
  · intro y u v hit
    simp [empty, blank, Mem] at hit
  · intro y hit
    simp [empty, blank, Mem] at hit
  · intro y hit
    simp [empty, blank, Mem] at hit

def admits (f : Nat → Column) (x n w : Nat) : Bool :=
  fan x f && near x (f x).inside && defend x (f x) (unpack 67108864 n w)

theorem admits_sound (n w : Nat) (ok : admits f x n w = true) : Good f x := by
  simp only [admits, Bool.and_eq_true] at ok
  exact ⟨fan_sound ok.1.1,defend_sound ok.2,fun _ h => near_sound ok.1.2 h⟩

/-- The half-open ranges in this paragraph concern the *column
    indices*. Every vertical interval in the drawing is closed. -/
def Band (f : Nat → Column) (a b : Nat) : Prop :=
  ∀ x, a ≤ x → x < b → Good f x

theorem one (h : Good f a) : Band f a (a+1) := by
  intro x lo hi
  exact (show a = x by omega) ▸ h

theorem join (left : Band f a b) (right : Band f b c) : Band f a c := by
  intro x lo hi
  by_cases cut : x < b
  · exact left x lo cut
  · exact right x (by omega) hi

def Green (f : Nat → Column) (p : Point) : Prop :=
  ∃ i : Nat, p.1 = (i : Int) ∧ Mem (f i).inside p.2

theorem stays (ok : ∀ i, Good f i) (first : Green f p)
    (prime : GPrime q) (nearby : distSq p q ≤ 36) : Green f q := by
  obtain ⟨x,e,inside⟩ := first
  have h := (ok x).land p.2 q.1 q.2 inside (by simpa only [← e] using nearby)
  obtain ⟨u,j,v⟩ := h
  refine ⟨u,j,(ok u).back _ v ?_⟩
  rw [← j]
  exact prime

theorem bound (ok : ∀ i, Good f i) (h : Green f p) : Under p := by
  obtain ⟨x,e,inside⟩ := h
  have t := (ok x).bound _ inside
  rw [← e] at t
  exact t

theorem cap (ok : ∀ i, Good f i) (hit : Green f p)
    (walk : Reach (Edge GPrime 36) p q) : Under q := by
  apply bound ok
  induction walk with
  | refl => exact hit
  | step _ e ih => exact stays ok ih e.2.1 e.2.2.2

end TileOp.Enclosure
