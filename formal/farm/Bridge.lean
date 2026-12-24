import FarmLetter
import EastLetter
import TileOp.Background

/-!
# From the fifth port to the seventh (§3.2.3)

How much does it cost to insist on visiting the representative of
the sixth port? Count jumps from one representative to the other.
For the lower bounds we allow the entire Gaussian prime graph.
-/

namespace TileOp.Farm.Bridge
open Radial Background.BFS

set_option Elab.async false
set_option maxRecDepth 8192
set_option maxHeartbeats 2000000

/-- Translate a coordinate in the drawing into a Gaussian integer. -/
def atFace (d h : Int) : Point := (20000000 + d, 70206976 + h)

def five := point (rep .right 5)
def six := point (rep .right 6)
def seven := point (rep .right 7)

theorem positions :
    five = atFace (-1) 38 ∧ six = atFace 1 54 ∧ seven = atFace 3 74 := by
  decide +kernel

/-! A finite supply of neighbours for the three short searches.
    Only the points from which we still have to jump need a margin. -/

private def box (p : Point) : Bool :=
  decide (19999960 ≤ p.1 ∧ p.1 ≤ 20000040 ∧ 70206986 ≤ p.2 ∧ p.2 ≤ 70207066)

private def margin6 (p : Point) : Bool :=
  decide (19999966 ≤ p.1 ∧ p.1 ≤ 20000034 ∧ 70206992 ≤ p.2 ∧ p.2 ≤ 70207060)

private def crop : List Point :=
  ((List.range 2506).map point ++ (List.range 2540).map East.point).filter box

private theorem next_point {p q : Point} (safe : margin6 p)
    (e : Edge GPrime 36 p q) : q ∈ crop := by
  have width := e.2.2.2
  unfold distSq at width
  have hx := abs_bound_of_sq_le (u := p.1-q.1) (v := 6) (by decide)
    (by have := sq_nonneg (p.2-q.2); omega)
  have hy := abs_bound_of_sq_le (u := p.2-q.2) (v := 6) (by decide)
    (by have := sq_nonneg (p.1-q.1); omega)
  simp only [margin6,decide_eq_true_eq] at safe
  apply List.mem_filter.mpr
  have keep : box q := by simp only [box,decide_eq_true_eq]; omega
  refine ⟨?_,keep⟩
  apply List.mem_append.mpr
  by_cases h : q.1 ≤ 20000000
  · have hq : shell.graph.halo tile q := by
      change Grid.Halo 256 shell.C 78124 274246 q.1.toNat q.2.toNat
      rw [margin]
      unfold Grid.Halo Grid.WideBand
      omega
    obtain ⟨i,hi,eq⟩ := (halo_primes hq).mp e.2.1
    exact .inl (List.mem_map.mpr ⟨i,List.mem_range.mpr hi,eq⟩)
  · have hq : East.shell.graph.halo East.tile q := by
      change Grid.Halo 256 East.shell.C 78125 274246 q.1.toNat q.2.toNat
      rw [East.margin]
      unfold Grid.Halo Grid.WideBand
      omega
    obtain ⟨i,hi,eq⟩ := (East.halo_primes hq).mp e.2.1
    exact .inr (List.mem_map.mpr ⟨i,List.mem_range.mpr hi,eq⟩)

private def stepOK (a : List (Point × Nat)) (r : Nat) : Bool :=
  a.all fun v => decide (r ≤ v.2) || (margin6 v.1 && crop.all fun q =>
    decide (36 < distSq v.1 q) || a.any fun w => decide (w.1 = q ∧ w.2 ≤ v.2 + 1))

/-- There is no requirement that every entry be reachable. -/
private theorem encloses {a : List (Point × Nat)} {r : Nat} {p q : Point}
    (start : (p,0) ∈ a) (ok : stepOK a r) {n : Nat}
    (w : Background.BFS.Walk (Edge GPrime 36) p n q) (bound : n ≤ r) :
    ∃ v ∈ a, v.1 = q ∧ v.2 ≤ n := by
  induction w with
  | zero => exact ⟨(p,0),start,rfl,Nat.le_refl _⟩
  | @step k x y _ e prev =>
    obtain ⟨⟨z,j⟩,hj,rfl,h⟩ := prev (by omega)
    have row := List.all_eq_true.mp ok (z,j) hj
    simp only [Bool.or_eq_true, Bool.and_eq_true, decide_eq_true_eq] at row
    have ⟨safe,more⟩ := row.resolve_left (by omega)
    have line := List.all_eq_true.mp more y (next_point safe e)
    simp only [Bool.or_eq_true,decide_eq_true_eq,List.any_eq_true] at line
    obtain ⟨v,hv,eq,lt⟩ := line.resolve_left (Int.not_lt.mpr e.2.2.2)
    exact ⟨v,hv,eq,by omega⟩

/-! Give the possible landing points distances from the representatives.
    The first and third lists cover nine jumps, the middle one three.
    A trip of at most eighteen jumps from five to seven would leave
    something in both of the nine-jump lists. -/

private def ballA : List (Point × Nat) := [
  (atFace (-1) 38,0), (atFace (-5) 40,1), (atFace (-2) 39,1),
  (atFace 5 38,1), (atFace (-11) 40,2), (atFace (-10) 37,2),
  (atFace (-10) 43,2), (atFace (-9) 38,2), (atFace (-6) 43,2),
  (atFace 8 37,2), (atFace (-15) 42,3), (atFace (-12) 39,3),
  (atFace (-11) 34,3), (atFace 8 31,3), (atFace 10 33,3),
  (atFace 11 40,3), (atFace 13 34,3), (atFace (-19) 44,4),
  (atFace (-18) 37,4), (atFace (-17) 34,4), (atFace (-16) 35,4),
  (atFace (-12) 29,4), (atFace 8 29,4), (atFace 10 31,4),
  (atFace (-24) 43,5), (atFace (-23) 34,5), (atFace (-21) 38,5),
  (atFace (-19) 48,5), (atFace (-14) 25,5), (atFace (-25) 38,6),
  (atFace (-24) 33,6), (atFace (-23) 52,6), (atFace (-19) 24,6),
  (atFace (-16) 23,6), (atFace (-26) 49,7), (atFace (-25) 28,7),
  (atFace (-23) 22,7), (atFace (-22) 57,7), (atFace (-30) 47,8),
  (atFace (-28) 21,8), (atFace (-27) 24,8), (atFace (-26) 25,8),
  (atFace (-25) 26,8), (atFace (-24) 59,8), (atFace (-22) 17,8),
  (atFace (-18) 59,8), (atFace (-32) 21,9), (atFace (-30) 21,9),
  (atFace (-30) 23,9), (atFace (-24) 65,9), (atFace (-22) 11,9),
  (atFace (-13) 62,9)]

private theorem checkA : stepOK ballA 9 = true := by
  decide +kernel

private def ballB : List (Point × Nat) := [
  (atFace 1 54,0), (atFace 1 60,1), (atFace 4 55,1),
  (atFace (-4) 63,2), (atFace 3 62,2), (atFace 4 63,2),
  (atFace 6 59,2), (atFace (-8) 61,3), (atFace (-7) 64,3),
  (atFace (-6) 59,3), (atFace (-3) 66,3), (atFace 2 67,3),
  (atFace 3 66,3), (atFace 5 68,3), (atFace 7 64,3),
  (atFace 9 60,3), (atFace 9 64,3), (atFace 12 59,3)]

private theorem checkB : stepOK ballB 3 = true := by
  decide +kernel

private def ballC : List (Point × Nat) := [
  (atFace 3 74,0), (atFace 7 76,1), (atFace 10 73,2),
  (atFace 10 81,2), (atFace 11 74,2), (atFace 12 71,3),
  (atFace 12 81,3), (atFace 13 72,3), (atFace 13 82,3),
  (atFace 14 75,3), (atFace 17 74,3), (atFace 12 67,4),
  (atFace 20 77,4), (atFace 21 70,4), (atFace 7 64,5),
  (atFace 9 64,5), (atFace 14 63,5), (atFace 21 64,5),
  (atFace 23 66,5), (atFace 25 72,5), (atFace 2 67,6),
  (atFace 3 62,6), (atFace 3 66,6), (atFace 4 63,6),
  (atFace 5 68,6), (atFace 6 59,6), (atFace 9 60,6),
  (atFace 12 59,6), (atFace 14 59,6), (atFace 17 62,6),
  (atFace 18 61,6), (atFace 20 63,6), (atFace 24 63,6),
  (atFace (-3) 66,7), (atFace 1 60,7), (atFace 4 55,7),
  (atFace (-7) 64,8), (atFace (-5) 70,8), (atFace (-4) 63,8),
  (atFace 1 54,8), (atFace (-13) 64,9), (atFace (-10) 67,9),
  (atFace (-8) 61,9), (atFace (-6) 59,9), (atFace (-5) 76,9)]

private theorem checkC : stepOK ballC 9 = true := by
  decide +kernel

private theorem add_first {p q x : Point} {n : Nat}
    (edge : Edge GPrime 36 p q) (w : Walk (Edge GPrime 36) q n x) :
    Walk (Edge GPrime 36) p (n+1) x := by
  induction w with
  | zero => exact .step .zero edge
  | step _ e h => exact .step h e

/-- If the two budgets cover the walk, we can meet somewhere. -/
private theorem meet {p q : Point} {l r n : Nat}
    (w : Walk (Edge GPrime 36) p n q) (h : n ≤ l + r) :
    ∃ x i j, i ≤ l ∧ j ≤ r ∧ Walk (Edge GPrime 36) p i x ∧ Walk (Edge GPrime 36) q j x := by
  induction w generalizing r with
  | zero => exact ⟨_,0,0,Nat.zero_le _,Nat.zero_le _,.zero,.zero⟩
  | @step k x y walk e ih =>
    by_cases small : k + 1 ≤ l
    · exact ⟨y,k+1,0,small,Nat.zero_le _,.step walk e,.zero⟩
    obtain ⟨z,i,j,hi,hj,a,b⟩ := ih (r := r-1) (by omega)
    exact ⟨z,i,j+1,hi,by omega,a,add_first (edge_symm _ _ _ _ e) b⟩

private def apart (left right : List (Point × Nat)) (l r : Nat) : Bool :=
  left.all fun u => right.all fun v => decide (u.2 ≤ l → v.2 ≤ r → u.1 ≠ v.1)

/-- Disjoint enclosures give a lower bound on distance.
    The radii l and r may be smaller than the depths L and R checked. -/
private theorem lower {p q : Point} {l r n L R : Nat} {a b : List (Point × Nat)}
    (s : (p,0) ∈ a) (t : (q,0) ∈ b) (ha : stepOK a L) (hb : stepOK b R)
    (le : l ≤ L) (re : r ≤ R) (no : apart a b l r)
    (w : Walk (Edge GPrime 36) p n q) : l + r + 1 ≤ n := by
  apply Nat.lt_of_not_ge
  intro short
  obtain ⟨x,i,j,hi,hj,wa,wb⟩ := meet w short
  obtain ⟨u,hu,eq1,d⟩ := encloses s ha wa (Nat.le_trans hi le)
  obtain ⟨v,hv,eq2,e⟩ := encloses t hb wb (Nat.le_trans hj re)
  have separate := List.all_eq_true.mp (List.all_eq_true.mp no u hu) v hv
  exact (of_decide_eq_true separate) (Nat.le_trans d hi) (Nat.le_trans e hj) (eq1.trans eq2.symm)

theorem min57 {n : Nat} (w : Walk (Edge GPrime 36) five n seven) : 19 ≤ n :=
  lower (a := ballA) (b := ballC) (l := 9) (r := 9)
    (by decide +kernel) (by decide +kernel) checkA checkC
    (by decide) (by decide) (by decide +kernel) w

theorem min56 {n : Nat} (w : Walk (Edge GPrime 36) five n six) : 13 ≤ n :=
  lower (a := ballA) (b := ballB) (l := 9) (r := 3)
    (by decide +kernel) (by decide +kernel) checkA checkB
    (by decide) (by decide) (by decide +kernel) w

theorem min67 {n : Nat} (w : Walk (Edge GPrime 36) six n seven) : 8 ≤ n :=
  lower (a := ballB) (b := ballC) (l := 3) (r := 4)
    (by decide +kernel) (by decide +kernel) checkB checkC
    (by decide) (by decide) (by decide +kernel) w

/-! The actual jumps. Each list records the landings after the start.
    The witnesses paired with them are site indices in T or U. -/

def firstTen : List Point := [
  atFace (-5) 40, atFace (-11) 40, atFace (-15) 42, atFace (-19) 44,
  atFace (-19) 48, atFace (-23) 52, atFace (-22) 57, atFace (-18) 59,
  atFace (-13) 62, atFace (-8) 61]

def lastSix : List Point := [
  atFace 7 64, atFace 12 67, atFace 12 71,
  atFace 10 73, atFace 7 76, atFace 3 74]

def enter := atFace (-6) 59
def leave := atFace 6 59
def green := [atFace (-4) 63, atFace 1 60, leave]
def drawn := firstTen ++ [enter] ++ green ++ lastSix
def direct := firstTen ++ green ++ lastSix
def toName := firstTen ++ [atFace (-4) 63, atFace 1 60, six]
def fromName := [atFace 4 55, leave] ++ lastSix

private def listed (p : Point) : Bool × Nat → Bool
  | (false,i) => decide (i < 2506 ∧ point i = p)
  | (true,i) => decide (i < 2540 ∧ East.point i = p)

private theorem listed_prime {p : Point} {k : Bool × Nat} (h : listed p k) :
    Ring (Oct GPrime) 73000000 73008192 p := by
  rcases k with ⟨(_|_),i⟩
  · simp only [listed,decide_eq_true_eq] at h
    exact ((sites p).mpr ⟨i,h⟩).1
  · simp only [listed,decide_eq_true_eq] at h
    exact ((East.sites p).mpr ⟨i,h⟩).1

private def inspect (q : Point) : Point → List Point → List (Bool × Nat) → Bool
  | p, [], [] => decide (p = q)
  | p, x :: xs, k :: ks =>
      listed x k && decide (p ≠ x ∧ distSq p x ≤ 36) && inspect q x xs ks
  | _, _, _ => false

private theorem read {p q : Point} {xs : List Point} {k : Bool × Nat} {ks : List (Bool × Nat)}
    (first : listed p k) (test : inspect q p xs ks) :
    TileOp.Walk.Checked 36 73000000 73008192 p xs.length xs q ∧
    Walk (Edge GPrime 36) p xs.length q := by
  induction xs generalizing p k ks with
  | nil =>
    cases ks with
    | nil =>
      have eq := of_decide_eq_true (show decide (p = q) = true from test)
      subst q
      exact ⟨.stop (listed_prime first),.zero⟩
    | cons => contradiction
  | cons x xs ih =>
    cases ks with
    | nil => contradiction
    | cons i ks =>
      simp only [inspect,Bool.and_eq_true,decide_eq_true_eq] at test
      obtain ⟨⟨h,edge⟩,tail⟩ := test
      obtain ⟨a,b⟩ := ih h tail
      have start := listed_prime first
      have mid := listed_prime h
      exact ⟨.jump ⟨start,mid,edge⟩ a,add_first ⟨start.1.1,mid.1.1,edge⟩ b⟩

private def beginning := [422,421,429,450,483,517,574,595,623,614].map fun i : Nat => (false,i)
private def ending := [630,659,692,709,741,718].map fun i : Nat => (true,i)
private def middle := [639,606,597].map fun i : Nat => (false,i)

/-- The walk in the drawing has twenty jumps and misses the name of the port. -/
theorem picture :
    TileOp.Walk.Checked 36 73000000 73008192 five 20 drawn seven ∧
    (five :: drawn).Nodup ∧ six ∉ five :: drawn := by
  refine ⟨?_,by decide +kernel,by decide +kernel⟩
  exact (read (p := five) (q := seven) (xs := drawn) (k := (false,399))
    (ks := beginning ++ [(false,596)] ++ middle ++ ending)
    (by decide +kernel) (by decide +kernel)).1

/-- Skip the landing at (-6,59). This saves exactly one jump. -/
theorem shortcut :
    TileOp.Walk.Checked 36 73000000 73008192 five 19 direct seven ∧
    (five :: direct).Nodup ∧ six ∉ five :: direct ∧
    Level (Edge GPrime 36) five 19 seven := by
  have h := read (p := five) (q := seven) (xs := direct) (k := (false,399))
    (ks := beginning ++ middle ++ ending)
    (by decide +kernel) (by decide +kernel)
  exact ⟨h.1,by decide +kernel,by decide +kernel,h.2,fun _ w => min57 w⟩

/-- Insist on passing through (1,54). The best two legs take 13 and 8 jumps. -/
theorem with_name :
    TileOp.Walk.Checked 36 73000000 73008192 five 21 (toName ++ fromName) seven ∧
    (five :: (toName ++ fromName)).Nodup ∧ six ∈ toName ∧
    Level (Edge GPrime 36) five 13 six ∧ Level (Edge GPrime 36) six 8 seven := by
  have a := read (p := five) (q := six) (xs := toName) (k := (false,399))
    (ks := beginning ++ [(false,639),(false,606),(false,542)])
    (by decide +kernel) (by decide +kernel)
  have b := read (p := six) (q := seven) (xs := fromName) (k := (true,540))
    (ks := [(true,555),(true,586)] ++ ending) (by decide +kernel) (by decide +kernel)
  exact ⟨a.1.append b.1,by decide +kernel,by decide +kernel,
    ⟨a.2,fun _ w => min56 w⟩,⟨b.2,fun _ w => min67 w⟩⟩

/-- Splitting at any visit to the representative costs at least 21 jumps. -/
theorem penalty {m n : Nat} (a : Walk (Edge GPrime 36) five m six)
    (b : Walk (Edge GPrime 36) six n seven) : 21 ≤ m+n :=
  Nat.add_le_add (min56 a) (min67 b)

/-! Could the three jumps inside port 6 themselves have been shortened? -/

private theorem no_middle {p : Point}
    (a : Edge GPrime 36 enter p) (b : Edge GPrime 36 p leave) : False := by
  have left := a.2.2.2
  have right := b.2.2.2
  change (19999994-p.1)^2 + (70207035-p.2)^2 ≤ 36 at left
  change (p.1-20000006)^2 + (p.2-70207035)^2 ≤ 36 at right
  have lo := abs_bound_of_sq_le (u := 19999994-p.1) (v := 6) (by decide)
    (by have := sq_nonneg (70207035-p.2); omega)
  have hi := abs_bound_of_sq_le (u := p.1-20000006) (v := 6) (by decide)
    (by have := sq_nonneg (p.2-70207035); omega)
  have x : p.1 = 20000000 := by omega
  rw [x] at left
  have v := abs_bound_of_sq_le (u := 70207035-p.2) (v := 0) (by decide) (by omega)
  have y : p.2 = 70207035 := by omega
  have h := a.2.1
  rw [show p = (20000000,70207035) from Prod.ext x y] at h
  rcases h with ⟨_,_,_,prime⟩ | ⟨z,_⟩ | ⟨z,_⟩
  · have bad := prime 5 (by decide +kernel)
    exact (by decide +kernel : ¬(5 = 1 ∨ 5 = (normSq (20000000,70207035)).toNat)) bad
  · exact (by decide : (20000000 : Int) ≠ 0) z
  · exact (by decide : (70207035 : Int) ≠ 0) z

/-- With the two endpoints in port 6 fixed, even the full graph needs three jumps. -/
theorem three :
    (∀ p ∈ enter :: green, names .right 6 p) ∧
    TileOp.Walk.Checked 36 73000000 73008192 enter 3 green leave ∧
    Level (Edge GPrime 36) enter 3 leave := by
  have h := read (p := enter) (q := leave) (xs := green) (k := (false,596))
    (ks := middle) (by decide +kernel) (by decide +kernel)
  refine ⟨?_,h.1,h.2,?_⟩
  · intro p hp
    simp only [green,List.mem_cons,List.not_mem_nil,or_false] at hp
    rcases hp with rfl|rfl|rfl|rfl
    · exact ⟨596,by decide,by decide +kernel,by decide +kernel⟩
    · exact ⟨639,by decide,by decide +kernel,by decide +kernel⟩
    · exact ⟨606,by decide,by decide +kernel,by decide +kernel⟩
    · exact ⟨597,by decide,by decide +kernel,by decide +kernel⟩
  · intro n w
    cases n with
    | zero => cases w
    | succ n =>
      cases w with
      | step prev e =>
        cases n with
        | zero =>
          cases prev
          exact False.elim ((by decide +kernel : ¬ distSq enter leave ≤ 36) e.2.2.2)
        | succ n =>
          cases n with
          | zero =>
            cases prev with
            | step w a =>
              cases w
              exact False.elim (no_middle a e)
          | succ => omega

end TileOp.Farm.Bridge
