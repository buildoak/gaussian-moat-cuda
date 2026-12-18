import ThirtyGeometry

/-!
# What if we go the long way round?

For each of the six ways to block both branches, colour a small set
of points containing the goal. Check *every* possible way of leaving
the set, including jumps to points the drawing does not show.

The implication proved here holds even if the walker has fewer places
to land elsewhere. The converse in Thirty.lean uses the rule of the
experiment. Only the original members of port 6 may be crossed out.
-/

namespace TileOp.Thirty
open Radial
set_option Elab.async false
set_option maxHeartbeats 3000000
set_option maxRecDepth 8192

def Works (ok : Point → Prop) :=
  (ok A ∧ (ok D ∨ ok E)) ∨ (ok B ∧ ok C ∧ (ok F ∨ ok G ∨ ok H))

def Land (ok : Point → Prop) (p : Point) := GPrime p ∧ ok p

def Via (ok : Point → Prop) := Reach (Edge (Land ok) 36) start goal

/-- The common part of all six sets. The order gives a route from
    the goal to each prime via earlier entries (see Enclosures). -/
def room : List Point :=
  [goal, atWall 7 76, atWall 10 73, atWall 10 81, atWall 11 74, atWall 12 71,
     atWall 13 72, atWall 14 75, atWall 12 81, atWall 13 82, atWall 17 74,
     atWall 12 67, atWall 20 77, atWall 21 70, atWall 7 64, atWall 9 64,
     atWall 14 63, atWall 21 64, atWall 23 66, atWall 25 72, atWall 5 68,
     atWall 9 60, atWall 12 59, atWall 14 59, atWall 17 62, atWall 18 61,
     atWall 20 63, atWall 24 63]

def upper := [D,E]
def bottom := [F,G,H,atWall 4 55,atWall 1 54]

def sealed (xs shut : List Point) (n : Nat) : Bool :=
  decide (start ∉ xs ∧ goal ∈ xs ∧ xs.Nodup ∧ xs.length = n) &&
    xs.all fun p => live p && decide (safe p) &&
      (nearby p).all fun q => decide (q ∈ xs ∨ q ∈ shut)

/-- The sizes count distinct primes in each enclosure. -/
theorem six_checks :
    sealed (room ++ upper ++ bottom ++ [C]) [A,B] 36 = true ∧
    sealed (room ++ upper ++ bottom) [A,C] 35 = true ∧
    sealed (room ++ bottom ++ [C]) [B,D,E] 34 = true ∧
    sealed (room ++ bottom) [C,D,E] 33 = true ∧
    sealed (room ++ upper) [A,F,G,H] 30 = true ∧
    sealed room [D,E,F,G,H] 28 = true := by
  decide +kernel

private def Touch (ok : Point → Prop) : List Point → Prop
  | [] => False
  | p::ps => ok p ∨ Touch ok ps

private theorem touched {ok : Point → Prop} {p : Point} {ps : List Point}
    (h : p ∈ ps) (v : ok p) : Touch ok ps := by
  induction ps with
  | nil => contradiction
  | cons q ps ih =>
    rw [Touch]
    rcases List.mem_cons.mp h with rfl|later
    · exact .inl v
    · exact .inr (ih later)

private theorem hit {ok : Point → Prop} (h : Via ok) {xs shut : List Point} {n : Nat}
    (check : sealed xs shut n = true) : Touch ok shut := by
  rw [sealed,Bool.and_eq_true,decide_eq_true_eq,List.all_eq_true] at check
  have walk := Reach.symm h (fun _ _ e => reverse e)
  have step {q : Point} (r : Reach (Edge (Land ok) 36) goal q) :
      q ∈ xs ∨ Touch ok shut := by
    induction r with
    | refl => exact .inl check.1.2.1
    | @step p q _ e ih =>
      rcases ih with mem|done
      · have t := check.2 p mem
        rw [Bool.and_eq_true,Bool.and_eq_true,decide_eq_true_eq,List.all_eq_true] at t
        have primeEdge : Edge GPrime 36 p q := ⟨e.1.1,e.2.1.1,e.2.2⟩
        have near := captured t.1.2 primeEdge
        exact (of_decide_eq_true (t.2 q near)).imp_right fun a => touched a e.2.1.2
      · exact .inr done
  exact (step walk).resolve_left check.1.1

private theorem logic {a b c d e f g h : Prop}
    (ab : a ∨ b) (ac : a ∨ c) (bde : b ∨ d ∨ e) (cde : c ∨ d ∨ e)
    (afgh : a ∨ f ∨ g ∨ h) (defgh : d ∨ e ∨ f ∨ g ∨ h) :
    (a ∧ (d ∨ e)) ∨ (b ∧ c ∧ (f ∨ g ∨ h)) := by
  grind

theorem necessary {ok : Point → Prop} (h : Via ok) : Works ok := by
  obtain ⟨ab,ac,bde,cde,afgh,defgh⟩ := six_checks
  apply logic
  · simpa only [Touch,or_false] using hit h ab
  · simpa only [Touch,or_false] using hit h ac
  · simpa only [Touch,or_false] using hit h bde
  · simpa only [Touch,or_false] using hit h cde
  · simpa only [Touch,or_false] using hit h afgh
  · simpa only [Touch,or_false] using hit h defgh

end TileOp.Thirty
