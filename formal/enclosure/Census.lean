import Windows
import CensusData

/-!
# How many dots are there in the 386 intervals?

For each of the 32,144 sites we can supply one of two things. Either
the norm has a proper divisor or it has a Lucas certificate. In each
column we start at the bottom and read 27 bits at a time, low bits first.
Zero means we have to use the next Lucas certificate. Every other value
must itself be a proper divisor.

The calculation starts with the intervals in `windows`. It makes no
assumption about where they came from or which dots can reach the rim.
-/
namespace TileOp.Enclosure
open Radial Lucas

set_option Elab.async false
set_option maxRecDepth 8192

private abbrev Hits := List (Nat × Prime)
private abbrev Rows := List (Nat × Nat × Nat)

private def points (x : Nat) (ps : Hits) : List Point :=
  ps.map fun p => ((x : Int), (p.1 : Int))

private def line (x y n : Nat) (p : Point) : Prop :=
  p.1 = (x : Int) ∧ (y : Int) ≤ p.2 ∧ p.2 < (y : Int) + (n : Int)

private def Matches (x y n : Nat) (ps : List Point) : Prop :=
  ps.Nodup ∧ ∀ p, p ∈ ps ↔ line x y n p ∧ GPrime p

private theorem advance {x y n : Nat} {ps : List Point}
    (tail : Matches x (y+1) n ps) (hit : GPrime (x,y)) :
    Matches x y (n+1) ((x,y) :: ps) := by
  constructor
  · refine List.nodup_cons.mpr ⟨fun h => ?_,tail.1⟩
    have low : ((y+1 : Nat) : Int) ≤ (y : Int) := ((tail.2 _).mp h).1.2.1
    omega
  intro p
  rw [List.mem_cons,tail.2]
  constructor
  · rintro (rfl | ⟨⟨same,lo,hi⟩,prime⟩)
    · exact ⟨⟨rfl,Int.le_refl _,by simp; omega⟩,hit⟩
    · exact ⟨⟨same,by omega,by omega⟩,prime⟩
  · rintro ⟨⟨same,lo,hi⟩,prime⟩
    by_cases atBottom : p.2 = (y : Int)
    · exact .inl (Prod.ext same atBottom)
    · exact .inr ⟨⟨same,by omega,by omega⟩,prime⟩

private theorem discard {x y n : Nat} {ps : List Point}
    (tail : Matches x (y+1) n ps) (miss : ¬GPrime (x,y)) :
    Matches x y (n+1) ps := by
  refine ⟨tail.1,?_⟩
  intro p
  rw [tail.2]
  constructor
  · rintro ⟨⟨same,lo,hi⟩,prime⟩
    exact ⟨⟨same,by omega,by omega⟩,prime⟩
  · rintro ⟨⟨same,lo,hi⟩,prime⟩
    have diff : p.2 ≠ (y : Int) := by
      intro e
      exact miss ((show p = ((x : Int),(y : Int)) from Prod.ext same e) ▸ prime)
    exact ⟨⟨same,by omega,by omega⟩,prime⟩

private theorem off_axis {x y : Nat} (hx : 0 < x) (hy : 0 < y) :
    GPrime (x,y) ↔ IsPrime (x^2+y^2) := by
  have nz : (x : Int) ≠ 0 := by omega
  have ny : (y : Int) ≠ 0 := by omega
  simp only [GPrime,Gaussian,normSq,nz,ny,ne_eq,not_false_eq_true,
    ← Int.natCast_pow,← Int.natCast_add,Int.toNat_natCast,true_and,false_and,or_false]

private def scan (x : Nat) : Nat → Nat → Nat → Hits → Bool
  | 0,_,w,ps => (w == 0) && ps.isEmpty
  | k+1,y,w,ps =>
    if w % 134217728 = 0 then
      match ps with
      | [] => false
      | (t,q) :: qs => decide (t = y ∧ q.value = x^2+y^2) &&
        scan x k (y+1) (w / 134217728) qs
    else
      let d := w % 134217728
      let n := x^2+y^2
      decide (1 < d ∧ d < n ∧ n % d = 0) && scan x k (y+1) (w / 134217728) ps

private theorem scan_sound {x y k w : Nat} {ps : Hits} (hx : 0 < x) (hy : 0 < y)
    (ok : scan x k y w ps = true) : Matches x y k (points x ps) := by
  induction k generalizing y w ps with
  | zero =>
    cases ps with
    | nil =>
      refine ⟨List.nodup_nil,?_⟩
      intro p
      simp only [points,List.map_nil,List.not_mem_nil,false_iff]
      rintro ⟨⟨_,lo,hi⟩,_⟩
      omega
    | cons => simp [scan] at ok
  | succ k ih =>
    rw [scan.eq_def] at ok; dsimp only at ok
    split at ok
    · cases ps with
      | nil => contradiction
      | cons a qs =>
        rcases a with ⟨t,q⟩
        simp only [Bool.and_eq_true,decide_eq_true_eq] at ok
        obtain ⟨⟨rfl,eq⟩,tail⟩ := ok
        apply advance (ih (by omega) tail)
        exact (off_axis hx hy).mpr (eq ▸ q.certified)
    · obtain ⟨⟨lo,hi,dvd⟩,tail⟩ := (show _ ∧ _ from
        (Bool.and_eq_true _ _).mp ok).imp_left of_decide_eq_true
      apply discard (ih (by omega) tail)
      intro h
      exact (((off_axis hx hy).mp h).2 _ (Nat.dvd_of_mod_eq_zero dvd)).elim
        (Nat.ne_of_gt lo) (Nat.ne_of_lt hi)

/-! ## The columns, from left to right -/

private def table : Rows → List (Nat × Hits) → List Point
  | (x,_,_)::rs, (_,ps)::ws => points x ps ++ table rs ws
  | _, _ => []

private def check (stop : Nat) : Nat → Rows → List (Nat × Hits) → Bool
  | prev,[],[] => prev == stop
  | prev,(x,lo,hi)::rs,(w,ps)::ws =>
      decide (prev < x ∧ 0 < lo ∧ lo ≤ hi) &&
      scan x (hi-lo+1) lo w ps && check stop x rs ws
  | _,_,_ => false

private def covered (rs : Rows) (p : Point) : Prop :=
  ∃ t ∈ rs, p.1 = (t.1 : Int) ∧ (t.2.1 : Int) ≤ p.2 ∧ p.2 ≤ (t.2.2 : Int)

private theorem split_row {x lo hi : Nat} (order : lo ≤ hi) (rs : Rows) (p : Point) :
    covered ((x,lo,hi)::rs) p ↔ line x lo (hi-lo+1) p ∨ covered rs p := by
  constructor
  · rintro ⟨t,mem,h⟩
    rcases List.mem_cons.mp mem with rfl | tail
    · change p.1 = (x : Int) ∧ (lo : Int) ≤ p.2 ∧ p.2 ≤ (hi : Int) at h
      exact .inl ⟨h.1,h.2.1,by omega⟩
    · exact .inr ⟨t,tail,h⟩
  · rintro (⟨same,a,b⟩|⟨t,mem,h⟩)
    · exact ⟨_,List.mem_cons_self,same,a,show p.2 ≤ (hi : Int) by omega⟩
    · exact ⟨t,List.mem_cons_of_mem _ mem,h⟩

private theorem check_sound {prev stop : Nat} {rs : Rows} {ws : List (Nat × Hits)}
    (ok : check stop prev rs ws = true) :
    (∀ p ∈ table rs ws, (prev : Int) < p.1) ∧
    (table rs ws).Nodup ∧ (∀ p, p ∈ table rs ws ↔ covered rs p ∧ GPrime p) := by
  induction rs generalizing prev ws with
  | nil =>
    simp [table,covered]
  | cons t rs ih =>
    rcases t with ⟨x,lo,hi⟩
    cases ws with
    | nil => contradiction
    | cons e ws =>
      rcases e with ⟨w,ps⟩
      rw [check,Bool.and_eq_true,Bool.and_eq_true,decide_eq_true_eq] at ok
      obtain ⟨⟨⟨gt,pos,le⟩,row⟩,rest⟩ := ok
      obtain ⟨distinct,thisRow⟩ := scan_sound (by omega) pos row
      obtain ⟨later,unique,otherRows⟩ := ih rest
      rw [table]
      refine ⟨?_,List.nodup_append.mpr ⟨distinct,unique,?_⟩,?_⟩
      · intro p mem
        rcases List.mem_append.mp mem with first|tail
        · have h := ((thisRow p).mp first).1.1
          omega
        · have h := later p tail
          omega
      · intro p first q tail eq
        have same := ((thisRow p).mp first).1.1
        have away := later q tail
        subst q
        omega
      · intro p
        rw [List.mem_append,thisRow,otherRows,split_row le]
        exact or_and_right.symm

/-! ## The checked list -/

def candidates : List Point := table windows specimens

/-! Check the columns in groups. A group ends by checking the first
    coordinate to be passed to the next group. Both lists split in the
    same place, so there is no new assumption at a join. -/

private theorem join {a b c : Nat} {rs ts : Rows} {us vs : List (Nat × Hits)}
    (left : check b a rs us = true) (right : check c b ts vs = true) :
    check c a (rs ++ ts) (us ++ vs) = true := by
  induction rs generalizing a us with
  | nil =>
    cases us with
    | nil =>
      rw [check,beq_iff_eq] at left
      subst a
      exact right
    | cons => contradiction
  | cons t rs ih =>
    rcases t with ⟨x,lo,hi⟩
    cases us with
    | nil => contradiction
    | cons h us =>
      rcases h with ⟨w,ps⟩
      rw [check,Bool.and_eq_true] at left
      rw [List.cons_append,List.cons_append,check,Bool.and_eq_true]
      exact ⟨left.1,ih left.2⟩

private def before (i : Nat) : Nat :=
  if i = 0 then 0 else (windows[i-1]?.getD (0,0,0)).1

private def Done (i : Nat) := check (before 386) (before i)
  (windows.drop i) (specimens.drop i) = true

private theorem block (i n : Nat) (rest : Done (i+n))
    (ok : check (before (i+n)) (before i) ((windows.drop i).take n)
      ((specimens.drop i).take n) = true) : Done i := by
  unfold Done at rest ⊢
  rw [← List.drop_drop,← List.drop_drop] at rest
  have h := join ok rest
  rw [List.take_append_drop,List.take_append_drop] at h
  exact h

private theorem part384 : Done 384 := by unfold Done; decide +kernel
private theorem part368 : Done 368 := block 368 16 part384 (by decide +kernel)
private theorem part352 : Done 352 := block 352 16 part368 (by decide +kernel)
private theorem part336 : Done 336 := block 336 16 part352 (by decide +kernel)
private theorem part320 : Done 320 := block 320 16 part336 (by decide +kernel)
private theorem part304 : Done 304 := block 304 16 part320 (by decide +kernel)
private theorem part288 : Done 288 := block 288 16 part304 (by decide +kernel)
private theorem part272 : Done 272 := block 272 16 part288 (by decide +kernel)
private theorem part256 : Done 256 := block 256 16 part272 (by decide +kernel)
private theorem part240 : Done 240 := block 240 16 part256 (by decide +kernel)
private theorem part224 : Done 224 := block 224 16 part240 (by decide +kernel)
private theorem part208 : Done 208 := block 208 16 part224 (by decide +kernel)
private theorem part192 : Done 192 := block 192 16 part208 (by decide +kernel)
private theorem part176 : Done 176 := block 176 16 part192 (by decide +kernel)
private theorem part160 : Done 160 := block 160 16 part176 (by decide +kernel)
private theorem part144 : Done 144 := block 144 16 part160 (by decide +kernel)
private theorem part128 : Done 128 := block 128 16 part144 (by decide +kernel)
private theorem part112 : Done 112 := block 112 16 part128 (by decide +kernel)
private theorem part96 : Done 96 := block 96 16 part112 (by decide +kernel)
private theorem part80 : Done 80 := block 80 16 part96 (by decide +kernel)
private theorem part64 : Done 64 := block 64 16 part80 (by decide +kernel)
private theorem part48 : Done 48 := block 48 16 part64 (by decide +kernel)
private theorem part32 : Done 32 := block 32 16 part48 (by decide +kernel)
private theorem part16 : Done 16 := block 16 16 part32 (by decide +kernel)
private theorem part0 : Done 0 := block 0 16 part16 (by decide +kernel)

private theorem exact_list :
    candidates.Nodup ∧ ∀ p, p ∈ candidates ↔ Here p ∧ GPrime p :=
  (check_sound (prev:=0) (rs:=windows) (ws:=specimens) (stop:=before 386) part0).2

theorem candidate_iff (p : Point) : p ∈ candidates ↔ Here p ∧ GPrime p :=
  exact_list.2 p

theorem candidate_count : candidates.Nodup ∧ candidates.length = 1030 :=
  ⟨exact_list.1,by decide +kernel⟩

theorem census : ∃ ps : List Point, ps.Nodup ∧ ps.length = 1030 ∧
    (∀ p, p ∈ ps ↔ Here p ∧ GPrime p) :=
  ⟨candidates,candidate_count.1,candidate_count.2,candidate_iff⟩

theorem square_count : windows.length = 386 ∧
    (windows.map fun t => t.2.2 - t.2.1 + 1).sum = 32144 := by decide +kernel

theorem selected : FromRim.Wide.start ∈ candidates ∧ Below.second ∈ candidates :=
  by decide +kernel

/-- Count the primes remaining after setting P and Q aside. -/
theorem remaining :
    (candidates.filter fun p => decide (p ≠ FromRim.Wide.start ∧ p ≠ Below.second)).length =
      1028 := by decide +kernel

/-- All primes in the intervals in the closed six-unit collar beginning at r. -/
def inBand (r : Int) (p : Point) : Bool :=
  decide (r^2 ≤ normSq p ∧ normSq p ≤ (r+6)^2)

def inAny (p : Point) : Bool :=
  inBand 66294371 p || inBand 66294372 p || inBand 66294373 p

/-- The third column in §6.19. The collars overlap. -/
theorem collars :
    (candidates.filter (inBand 66294371)).length = 54 ∧
    (candidates.filter (inBand 66294372)).length = 53 ∧
    (candidates.filter (inBand 66294373)).length = 62 ∧
    (candidates.filter inAny).length = 81 := by decide +kernel

theorem through :
    (candidates.filter fun p => decide (normSq p < normSq FromRim.Wide.start)).length = 1006 ∧
    (candidates.filter fun p => decide (normSq p ≤ 66294378^2)).length = 1013 ∧
    (candidates.filter fun p => decide (normSq p ≤ normSq Below.second)).length = 1023 ∧
    (candidates.filter fun p => decide (normSq p ≤ 66294379^2)).length = 1030 :=
  by decide +kernel

/-- The two smallest norms occur once each. The first prime is isolated.
    The second one is the starting point of the large search in §6.19. -/
theorem first_two :
    normSq Below.lone < normSq (39409466,53308589) ∧
    (candidates.filter fun p => decide (normSq p ≤ normSq (39409466,53308589))) =
      [Below.lone,(39409466,53308589)] := by decide +kernel

end TileOp.Enclosure
