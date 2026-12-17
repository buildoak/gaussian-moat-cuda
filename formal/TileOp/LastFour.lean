import TileOp.Threshold
import TileOp.Walk

/-!
# How do you get to the last four primes?

The long walk ends P, A, B, T. Could we have arrived at T from somewhere
else? Draw the four closed disks of radius √40 about A, B, C and T.
They contain 274 lattice points in all. We exhibit a proper divisor for
269 norms and certify the remaining five by Lucas' criterion.

Of the four, only A can jump directly to P, the one other prime in the disks.
These facts hold in the full plane. No upper bound from a sweep or
assumption about the starting point of the long walk enters the proof.
-/

namespace TileOp.LastFour
open Radial Lucas

/-- In verification/direct-walk/exit.csv, add dx and dy to the coordinates
    of T below. The column label names one of the five primes. A blank label
    means that divisor gives a proper divisor of the squared norm. -/
def T : Point := (599595644, 609775515)

def shift (x y : Int) : Point := (T.1 + x, T.2 + y)
def A := shift (-7) (-7)
def B := shift (-4) (-4)
def C := shift (-1) (-5)
def P := shift (-13) (-9)
/-- A second way in when the squared jump increases to 50. -/
def Q := shift 4 (-10)

def Inside (p : Point) : Prop := p = A ∨ p = B ∨ p = C ∨ p = T

instance (p : Point) : Decidable (Inside p) := by
  unfold Inside
  infer_instance

variable {K : Int} {p q : Point}

/-! ## Six prime certificates

Each line gives the prime, a Lucas witness and the certified prime
factors of the predecessor with multiplicity. The kernel checks the
powers and factorization. Q is outside the four disks.
-/

set_option maxRecDepth 4096

private def p2 := certify 2 1 [] rfl
private def p3 := certify 3 2 [p2] rfl
private def p5 := certify 5 2 [p2, p2] rfl
private def p7 := certify 7 3 [p2, p3] rfl
private def p11 := certify 11 2 [p2, p5] rfl
private def p13 := certify 13 2 [p2, p2, p3] rfl
private def p17 := certify 17 3 [p2, p2, p2, p2] rfl
private def p19 := certify 19 2 [p2, p3, p3] rfl
private def p31 := certify 31 3 [p2, p3, p5] rfl
private def p37 := certify 37 2 [p2, p2, p3, p3] rfl
private def p41 := certify 41 6 [p2, p2, p2, p5] rfl
private def p43 := certify 43 3 [p2, p3, p7] rfl
private def p53 := certify 53 2 [p2, p2, p13] rfl
private def p61 := certify 61 2 [p2, p2, p3, p5] rfl
private def p73 := certify 73 5 [p2, p2, p2, p3, p3] rfl
private def p83 := certify 83 2 [p2, p41] rfl
private def p89 := certify 89 3 [p2, p2, p2, p11] rfl
private def p101 := certify 101 2 [p2, p2, p5, p5] rfl
private def p113 := certify 113 3 [p2, p2, p2, p2, p7] rfl
private def p149 := certify 149 2 [p2, p2, p37] rfl
private def p151 := certify 151 6 [p2, p3, p5, p5] rfl
private def p181 := certify 181 2 [p2, p2, p3, p3, p5] rfl
private def p199 := certify 199 3 [p2, p3, p3, p11] rfl
private def p227 := certify 227 2 [p2, p113] rfl
private def p271 := certify 271 6 [p2, p3, p3, p3, p5] rfl
private def p293 := certify 293 2 [p2, p2, p73] rfl
private def p439 := certify 439 15 [p2, p3, p73] rfl
private def p443 := certify 443 2 [p2, p13, p17] rfl
private def p587 := certify 587 2 [p2, p293] rfl
private def p811 := certify 811 3 [p2, p3, p3, p3, p3, p5] rfl
private def p911 := certify 911 17 [p2, p5, p7, p13] rfl
private def p997 := certify 997 7 [p2, p2, p3, p83] rfl
private def p1033 := certify 1033 5 [p2, p2, p2, p3, p43] rfl
private def p1217 := certify 1217 3 [p2, p2, p2, p2, p2, p2, p19] rfl
private def p2543 := certify 2543 5 [p2, p31, p41] rfl
private def p3499 := certify 3499 2 [p2, p3, p11, p53] rfl
private def p4759 := certify 4759 3 [p2, p3, p13, p61] rfl
private def p4993 := certify 4993 5 [p2, p2, p2, p2, p2, p2, p2, p3, p13] rfl
private def p10331 := certify 10331 2 [p2, p5, p1033] rfl
private def p13997 := certify 13997 2 [p2, p2, p3499] rfl
private def p29153 := certify 29153 3 [p2, p2, p2, p2, p2, p911] rfl
private def p29959 := certify 29959 6 [p2, p3, p4993] rfl
private def p53549 := certify 53549 2 [p2, p2, p11, p1217] rfl
private def p113501 := certify 113501 2 [p2, p2, p5, p5, p5, p227] rfl
private def p159349 := certify 159349 2 [p2, p2, p3, p7, p7, p271] rfl
private def p177907 := certify 177907 2 [p2, p3, p149, p199] rfl
private def p208261 := certify 208261 2 [p2, p2, p3, p3, p5, p13, p89] rfl
private def p213613 := certify 213613 2 [p2, p2, p3, p7, p2543] rfl
private def p268607 := certify 268607 5 [p2, p13, p10331] rfl
private def p628189 := certify 628189 2 [p2, p2, p3, p11, p4759] rfl
private def p2148857 := certify 2148857 3 [p2, p2, p2, p268607] rfl
private def p89552231 := certify 89552231 13 [p2, p5, p43, p208261] rfl
private def p94549709 := certify 94549709 2 [p2, p2, p11, p2148857] rfl
private def p179104463 := certify 179104463 5 [p2, p89552231] rfl
private def p31138706789 := certify 31138706789 2 [p2, p2, p7, p7, p997, p159349] rfl
private def p367267422971 := certify 367267422971 2 [p2, p5, p7, p7, p13997, p53549] rfl
private def p11272211857619 := certify 11272211857619 2 [p2, p181, p31138706789] rfl
private def p60945090702653683 := certify 60945090702653683 2
    [p2, p3, p3, p3, p7, p439, p367267422971] rfl
private def p731341088431844197 := certify 731341088431844197 2
    [p2, p2, p3, p60945090702653683] rfl
private def p731341098066093833 := certify 731341098066093833 3
    [p2, p2, p2, p19, p151, p177907, p179104463] rfl
private def p731341105322320721 := certify 731341105322320721 3
    [p2, p2, p2, p2, p5, p811, p11272211857619] rfl
private def p731341107598544929 := certify 731341107598544929 7
    [p2, p2, p2, p2, p2, p3, p3, p17, p61, p101, p113501, p213613] rfl
private def p731341107700343549 := certify 731341107700343549 2
    [p2, p2, p113, p587, p29153, p94549709] rfl
private def p731341114997289961 := certify 731341114997289961 13
    [p2, p2, p2, p3, p5, p17, p43, p443, p29959, p628189] rfl

theorem prime_A : GPrime A := .inl ⟨by decide, by decide, p731341098066093833.certified⟩
theorem prime_B : GPrime B := .inl ⟨by decide, by decide, p731341105322320721.certified⟩
theorem prime_C : GPrime C := .inl ⟨by decide, by decide, p731341107700343549.certified⟩
theorem prime_T : GPrime T := .inl ⟨by decide, by decide, p731341114997289961.certified⟩
theorem prime_P : GPrime P := .inl ⟨by decide, by decide, p731341088431844197.certified⟩
theorem prime_Q : GPrime Q := .inl ⟨by decide, by decide, p731341107598544929.certified⟩

theorem prime_inside (h : Inside p) : GPrime p := by
  rcases h with rfl | rfl | rfl | rfl
  · exact prime_A
  · exact prime_B
  · exact prime_C
  · exact prime_T

/-! ## All possible landings at K = 40

In either coordinate the centers range from −7 to 0 relative to T.
A jump can change either coordinate by at most 6. We therefore need
only the 20 by 20 square with offsets from −13 to 6. Scan in order of
increasing y, breaking ties by increasing x.
-/

private def site (i : Nat) : Point :=
  shift ((i % 20 : Nat) - (13 : Int)) ((i / 20 : Nat) - (13 : Int))

private def near (p : Point) : Prop :=
  distSq A p ≤ 40 ∨ distSq B p ≤ 40 ∨ distSq C p ≤ 40 ∨ distSq T p ≤ 40

private instance (p : Point) : Decidable (near p) := by
  unfold near
  infer_instance

def sites : List Point := ((List.range 400).map site).filter fun q => decide (near q)

private theorem center_bounds (h : Inside p) :
    T.1 - 7 ≤ p.1 ∧ p.1 ≤ T.1 ∧ T.2 - 7 ≤ p.2 ∧ p.2 ≤ T.2 := by
  rcases h with rfl | rfl | rfl | rfl <;> decide

/-- Membership in the list is exactly membership in the union of closed disks.
    In particular the surrounding square is large enough in the full plane. -/
theorem mem_sites : q ∈ sites ↔ ∃ p, Inside p ∧ distSq p q ≤ 40 := by
  rw [sites, List.mem_filter, decide_eq_true_eq]
  constructor
  · rintro ⟨_, h⟩
    rcases h with h | h | h | h
    · exact ⟨A, by decide, h⟩
    · exact ⟨B, by decide, h⟩
    · exact ⟨C, by decide, h⟩
    · exact ⟨T, by decide, h⟩
  · rintro ⟨p, hp, h⟩
    have := center_bounds hp
    have := bounds_of_distSq (C := 6) (by decide) (by decide) h
    let x := (q.1 - T.1 + 13).toNat
    let y := (q.2 - T.2 + 13).toNat
    have hx : x < 20 := by unfold x; omega
    have hy : y < 20 := by unfold y; omega
    constructor
    · refine List.mem_map.mpr ⟨x + 20 * y, List.mem_range.mpr (by omega), ?_⟩
      unfold site shift x y
      apply Prod.ext <;> dsimp <;> omega
    · unfold near
      rcases hp with rfl | rfl | rfl | rfl <;> simp [h]

theorem distinct : sites.Nodup := by
  unfold sites List.Nodup
  apply List.Pairwise.filter
  apply List.pairwise_map.mpr
  apply List.pairwise_lt_range.imp
  intro i j lt eq
  have hx := congrArg Prod.fst eq
  have hy := congrArg Prod.snd eq
  simp only [site, shift] at hx hy
  omega

/-- The positions for which we supply proper divisors. -/
def others : List Point := sites.filter fun q => decide (¬ Inside q ∧ q ≠ P)

theorem count : sites.length = 274 ∧ others.length = 269 := by decide +kernel

/-- The five sites omitted from the factor list in the order of the scan. -/
theorem five : sites.filter (fun q => decide (Inside q ∨ q = P)) = [P,A,C,B,T] := by
  decide +kernel

/-- Read the nonempty divisor column of exit.csv from top to bottom.
    Each line below corresponds to one row of the square. -/
def divisors : List Nat :=
  [269, 2, 29, 2, 5,
   5, 2, 3, 2, 13, 2, 63029,
   5, 2, 229, 2, 5, 2, 89, 2, 17, 2, 5, 2, 148279181,
   2089, 2, 17, 2, 7793, 2, 13, 2, 5, 2, 52889, 2, 37, 2, 89,
   2, 3, 2, 97, 2, 5, 2, 3, 2, 2897, 2, 5, 2, 3, 2, 5,
   2, 29, 2, 5, 2, 5, 2, 14033, 2, 281, 2, 17, 2, 5, 2, 5, 2, 13,
   5, 2, 128521, 2, 109, 2, 2, 5, 2, 5, 2, 9257, 2, 202277, 2, 61, 2, 5,
   2, 5, 2, 13, 2, 3, 2, 5, 2, 7, 2, 3, 2, 1109, 2, 2389, 2, 3, 2,
   113489, 2, 41, 2, 5, 2, 13, 2, 29, 2, 157, 2, 2, 5, 2, 2897, 2, 421,
   5, 2, 61, 2, 233, 2, 5, 2, 2, 5, 2, 898189, 2, 41, 2, 5, 2,
   3, 2, 19, 2, 41, 2, 3, 2, 5, 2, 17, 2, 3, 2, 13, 2, 5,
   5, 2, 5, 2, 53, 2, 13, 2, 37, 2, 5, 2, 5, 2, 1591277, 2, 29,
   13, 2, 5, 2, 11353, 2, 23789, 2, 5, 2, 977, 2, 5, 2, 977, 2,
   3, 2, 10477, 2, 5, 2, 3, 2, 2, 75653, 2, 3, 2, 5,
   5, 2, 257, 2, 13, 2, 5, 2, 73, 2, 5, 2, 53, 2,
   291853, 2, 17, 2, 89, 2, 5, 2, 5, 2, 17, 2, 1193,
   3, 2, 5, 2, 89, 2, 3, 2, 53, 2, 5,
   5081, 2, 5, 2, 81151141, 2, 61, 2, 5,
   41, 2, 17, 2, 5, 2, 37,
   3, 2, 281, 2, 61]

def Proper (p : Point) (d : Nat) : Prop :=
  p.1 ≠ 0 ∧ p.2 ≠ 0 ∧ 2 ≤ d ∧ d < (normSq p).toNat ∧ (normSq p).toNat % d = 0

instance (p : Point) (d : Nat) : Decidable (Proper p d) := by
  unfold Proper
  infer_instance

/-- Match a divisor to each point. Lists of unequal length fail. -/
private def check : List Point → List Nat → Bool
  | [], [] => true
  | p :: ps, d :: ds => decide (Proper p d) && check ps ds
  | _, _ => false

private theorem has_factor {ps : List Point} {ds : List Nat}
    (ok : check ps ds = true) (mem : p ∈ ps) : ∃ d ∈ ds, Proper p d := by
  induction ps generalizing ds with
  | nil => simp at mem
  | cons a ps ih =>
    cases ds with
    | nil => contradiction
    | cons d ds =>
      rw [check, Bool.and_eq_true, decide_eq_true_eq] at ok
      rcases List.mem_cons.mp mem with rfl | tail
      · exact ⟨d, List.mem_cons_self, ok.1⟩
      obtain ⟨e, he, witness⟩ := ih ok.2 tail
      exact ⟨e, List.mem_cons_of_mem _ he, witness⟩

theorem factor (h : p ∈ others) : ∃ d ∈ divisors, Proper p d :=
  has_factor (by decide +kernel : check others divisors = true) h

/-- Exactly five Gaussian primes occur in the 274 sites. -/
theorem classification (h : p ∈ sites) : GPrime p ↔ Inside p ∨ p = P := by
  constructor
  · intro prime
    apply Decidable.byContradiction
    intro wrong
    have mem : p ∈ others := List.mem_filter.mpr ⟨h, decide_eq_true (not_or.mp wrong)⟩
    obtain ⟨d, _, hx, hy, lo, hi, hd⟩ := factor mem
    rcases prime with ⟨_, _, hp⟩ | ⟨eq, _⟩ | ⟨eq, _⟩
    · rcases hp.2 d (Nat.dvd_of_mod_eq_zero hd) with h' | h' <;> omega
    · exact hx eq
    · exact hy eq
  · rintro (inside | rfl)
    · exact prime_inside inside
    · exact prime_P

/-! ## The one way out

Why does the same check work up to 49? The two ends of any prime
jump of odd squared length include a prime of norm two. Even with
seven units of reach we are nowhere near such a point. The largest
even sum of two squares at most 49 is 40.
-/

theorem distances :
    distSq A B = 18 ∧ distSq B C = 10 ∧ distSq C T = 26 ∧
    distSq B T = 32 ∧ distSq A C = 40 ∧ distSq A T = 98 ∧
    distSq A P = 40 ∧ distSq C Q = 50 := by decide

theorem at_most_40 (cap : K ≤ 49) (hp : Inside p) (jump : Edge GPrime K p q) :
    distSq p q ≤ 40 := by
  have bound := Int.le_trans jump.2.2.2 cap
  have far : 8 < p.1 := by rcases hp with rfl | rfl | rfl | rfl <;> decide
  have box := bounds_of_distSq (C := 7) (by decide) (by decide) bound
  have even : distSq p q % 2 = 0 := by
    have h : distSq p q % 2 ≠ 1 := by
      intro odd
      rcases Threshold.odd_endpoint jump.1 jump.2.1 odd with h | h <;>
        unfold Threshold.Exceptional at h <;> omega
    omega
  obtain ⟨_, _, _, gap⟩ := Threshold.start49_spec (K := 49) (by decide) (by decide)
  rw [show Threshold.start49 49 = 40 by decide] at gap
  exact Int.le_of_not_gt fun gt => gap _ gt bound ⟨even, p.1-q.1, p.2-q.2, rfl⟩

private theorem from_P (h : Inside p) : distSq p P ≤ 40 → p = A ∧ distSq p P = 40 := by
  rcases h with rfl | rfl | rfl | rfl <;> decide

/-- This quantifies over the full plane and both endpoints of a jump. -/
theorem exit_iff (cap : K ≤ 49) :
    Inside p ∧ ¬ Inside q ∧ Edge GPrime K p q ↔ 40 ≤ K ∧ p = A ∧ q = P := by
  constructor
  · rintro ⟨hin, hout, jump⟩
    have small := at_most_40 cap hin jump
    have mem : q ∈ sites := mem_sites.mpr ⟨p, hin, small⟩
    obtain rfl := ((classification mem).mp jump.2.1).resolve_left hout
    obtain ⟨eq, d⟩ := from_P hin small
    exact ⟨d ▸ jump.2.2.2, eq, rfl⟩
  · rintro ⟨lo, rfl, rfl⟩
    exact ⟨by decide, by decide, prime_A, prime_P, by decide,
      Int.le_trans (by decide : distSq A P ≤ 40) lo⟩

/-- The first additional exit, with displacement (+5,−5). -/
theorem second_exit (lo : 50 ≤ K) : Inside C ∧ ¬ Inside Q ∧ Edge GPrime K C Q :=
  ⟨by decide, by decide, prime_C, prime_Q, by decide,
    Int.le_trans (by decide : distSq C Q ≤ 50) lo⟩

/-- Exactly which squared jump limits give this single exit? -/
theorem unique_exit (K : Int) :
    (∀ p q, Inside p ∧ ¬ Inside q ∧ Edge GPrime K p q ↔ p = A ∧ q = P) ↔
      40 ≤ K ∧ K ≤ 49 := by
  constructor
  · intro h
    obtain ⟨_, _, _, _, _, low⟩ := (h A P).mpr ⟨rfl, rfl⟩
    rw [show distSq A P = 40 by decide] at low
    have high : ¬ 50 ≤ K := fun lo =>
      (by decide : C ≠ A) ((h C Q).mp (second_exit lo)).1
    omega
  · rintro ⟨lo, hi⟩ p q
    rw [exit_iff hi]
    exact and_iff_right lo

/-! ## The component containing T -/

theorem isolated (small : K < 26) : Reach (Edge GPrime K) T p ↔ p = T := by
  constructor
  · intro path
    induction path with
    | refl => rfl
    | @step u v _ edge ih =>
      subst u
      have h : Inside v := by
        apply Decidable.byContradiction
        intro out
        have := (exit_iff (by omega : K ≤ 49)).mp ⟨by decide, out, edge⟩
        omega
      have d := edge.2.2.2
      have far : v = T ∨ 26 ≤ distSq T v := by
        rcases h with rfl | rfl | rfl | rfl <;> decide
      exact far.resolve_right (by omega)
  · rintro rfl
    exact .refl

/-- Use T → C → B → A. The squared lengths are 26, 10 and 18. -/
theorem connected (lo : 26 ≤ K) (h : Inside p) : Reach (Edge GPrime K) T p := by
  have c : Reach (Edge GPrime K) T C :=
    Reach.single ⟨prime_T, prime_C, by decide, Int.le_trans (by decide) lo⟩
  have b : Reach (Edge GPrime K) T B :=
    c.step ⟨prime_C, prime_B, by decide, Int.le_trans (by decide) lo⟩
  rcases h with rfl | rfl | rfl | rfl
  · exact b.step ⟨prime_B, prime_A, by decide, Int.le_trans (by decide) lo⟩
  · exact b
  · exact c
  · exact .refl

theorem component (lo : 26 ≤ K) (hi : K < 40) :
    Reach (Edge GPrime K) T p ↔ Inside p := by
  refine ⟨?_, connected lo⟩
  intro path
  induction path with
  | refl => decide
  | step _ edge ih =>
    apply Decidable.byContradiction
    intro out
    have := (exit_iff (by omega : K ≤ 49)).mp ⟨ih, out, edge⟩
    omega

/-- The lower and upper ends of the four-point interval are both sharp. -/
theorem exactly_four (K : Int) :
    (∀ p, Reach (Edge GPrime K) T p ↔ Inside p) ↔ 26 ≤ K ∧ K < 40 := by
  constructor
  · intro eq
    have a := (eq A).mpr (by decide)
    have lo : ¬ K < 26 := fun small => (by decide : A ≠ T) ((isolated small).mp a)
    have hi : ¬ 40 ≤ K := by
      intro h
      have step : Edge GPrime K A P :=
        ⟨prime_A, prime_P, by decide, Int.le_trans (by decide) h⟩
      exact (by decide : ¬ Inside P) ((eq P).mp (a.step step))
    omega
  · rintro ⟨lo, hi⟩ p
    exact component lo hi

/-! ## Must a walk use this edge?

Color the four points. Any route from an uncolored point to a colored
one has a first jump into the set. We can take E below to consist of
just the directed jumps used on that route, even when it wanders
arbitrarily far from the four points.
-/

theorem forced_entry {E : Point → Point → Prop} (cap : K ≤ 49)
    (steps : ∀ u v, E u v → Edge GPrime K u v)
    (outside : ¬ Inside p) (route : Reach E p q) (inside : Inside q) : E P A := by
  induction route with
  | refl => exact False.elim (outside inside)
  | @step a b _ jump ih =>
    by_cases ha : Inside a
    · exact ih ha
    have back := edge_symm GPrime K a b (steps a b jump)
    obtain ⟨_, rfl, rfl⟩ := (exit_iff cap).mp ⟨inside, ha, back⟩
    exact jump

/-- Removing just the directed jump P → A rules out every arrival from outside. -/
theorem deleted (cap : K ≤ 49) (out : ¬ Inside p) :
    ¬ Reach (fun x y => Edge GPrime K x y ∧ (x, y) ≠ (P, A)) p T := by
  intro route
  have h := forced_entry cap (fun _ _ e => e.1) out route (by decide)
  exact h.2 rfl

/-- In a checked walk the two coordinates must occur consecutively,
    in the stated order. The symbol <:+: denotes a contiguous sublist. -/
theorem checked_entry {r R : Int} {n : Nat} {xs : List Point} (cap : K ≤ 49)
    (route : Walk.Checked K r R p n xs q) (outside : ¬ Inside p) (inside : Inside q) :
    [P,A] <:+: p :: xs := by
  induction route with
  | stop => exact False.elim (outside inside)
  | @jump u v z _ ys edge _ ih =>
    by_cases hv : Inside v
    · have back : Edge GPrime K v u :=
        edge_symm GPrime K u v ⟨edge.1.1.1, edge.2.1.1.1, edge.2.2⟩
      obtain ⟨_, rfl, rfl⟩ := (exit_iff cap).mp ⟨hv, outside, back⟩
      exact ⟨[], ys, rfl⟩
    · exact List.infix_cons (ih hv inside)

theorem not_in_inner (h : SqrtSumLE (normSq p) (855000001 ^ 2) 40) : ¬ Inside p := by
  intro hp
  revert h
  rcases hp with rfl | rfl | rfl | rfl <;> decide

/-- Apply this directly to a certificate of a walk from the inner collar. -/
theorem from_inner {R : Int} {n : Nat} {xs : List Point}
    (route : Walk.Checked 40 855000001 R p n xs T)
    (start : SqrtSumLE (normSq p) (855000001 ^ 2) 40) :
    [P,A] <:+: p :: xs :=
  checked_entry (by decide) route (not_in_inner start) (by decide)

/-! ## Two ways to finish

There is no shortcut of one or two jumps from P to T. With three
jumps there is a choice. The recorded walk takes B. Replacing it
by C also works and requires another jump of squared length 40.
-/

private theorem predecessor (cap : K ≤ 49) (step : Edge GPrime K p q)
    (hit : Inside q) (ne : q ≠ A) : Inside p := by
  apply Decidable.byContradiction
  intro out
  exact ne ((exit_iff cap).mp ⟨hit, out, edge_symm _ _ _ _ step⟩).2.1

private theorem last_jump (cap : K ≤ 49) (step : Edge GPrime K p T) : p = B ∨ p = C := by
  have inside := predecessor cap step (by decide) (by decide)
  have h : distSq p T ≤ 49 := Int.le_trans step.2.2.2 cap
  have ne : p ≠ T := step.2.2.1
  revert h ne
  rcases inside with rfl | rfl | rfl | rfl <;> decide

theorem no_shortcut (cap : K ≤ 49) :
    ¬ Edge GPrime K P T ∧ ¬ ∃ p, Edge GPrime K P p ∧ Edge GPrime K p T := by
  have out : ¬ Inside P := by decide
  refine ⟨fun step => out (predecessor cap step (by decide) (by decide)), ?_⟩
  rintro ⟨v, first, last⟩
  rcases last_jump cap last with rfl | rfl <;>
    exact out (predecessor cap first (by decide) (by decide))

theorem three_jumps (lo : 40 ≤ K) (cap : K ≤ 49) :
    Edge GPrime K P p ∧ Edge GPrime K p q ∧ Edge GPrime K q T ↔
      p = A ∧ (q = B ∨ q = C) := by
  have entry : Edge GPrime K P A :=
    ⟨prime_P, prime_A, by decide, Int.le_trans (by decide) lo⟩
  constructor
  · rintro ⟨first, middle, last⟩
    have choice := last_jump cap last
    have inside : Inside p := by
      rcases choice with rfl | rfl <;> exact predecessor cap middle (by decide) (by decide)
    have forced := (exit_iff cap).mp ⟨inside, by decide, edge_symm _ _ _ _ first⟩
    exact ⟨forced.2.1, choice⟩
  · rintro ⟨rfl, rfl | rfl⟩
    · exact ⟨entry, ⟨prime_A, prime_B, by decide, Int.le_trans (by decide) lo⟩,
        prime_B, prime_T, by decide, Int.le_trans (by decide) lo⟩
    · exact ⟨entry, ⟨prime_A, prime_C, by decide, Int.le_trans (by decide) lo⟩,
        prime_C, prime_T, by decide, Int.le_trans (by decide) lo⟩

theorem outward :
    normSq P < normSq A ∧ normSq A < normSq B ∧ normSq B < normSq C ∧
    normSq C < normSq T ∧ normSq T = 731341114997289961 := by decide

theorem outer_collar (hp : Inside p) :
    SqrtSumLE (855184848 ^ 2) (normSq p) 40 ↔ p = T := by
  rcases hp with rfl | rfl | rfl | rfl <;> decide

theorem via_B : Walk.Checked 40 855000001 855184848 P 3 [A,B,T] T :=
  Walk.of_check 40 855000001 855184848 P T [A,B,T]
    [p731341088431844197, p731341098066093833, p731341105322320721, p731341114997289961] rfl

theorem via_C : Walk.Checked 40 855000001 855184848 P 3 [A,C,T] T :=
  Walk.of_check 40 855000001 855184848 P T [A,C,T]
    [p731341088431844197, p731341098066093833, p731341107700343549, p731341114997289961] rfl

end TileOp.LastFour
