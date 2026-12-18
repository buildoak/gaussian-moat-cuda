import Fence

/-!
# Take Z away

How far to the right do we now have to go? We can keep every green
square from the first drawing. Add 47 columns to its right. Any jump
entirely in the old strip is already dealt with in `Thin.out`. For all
other jumps we need to look at just the last 53 columns.

This time the first jump out of green goes straight up four units.
-/

namespace TileOp.Erased
open Radial Walk Thin

set_option Elab.async false
set_option maxRecDepth 4096
set_option maxHeartbeats 2000000

def U : Point := (497,60010428)
def V : Point := (497,60010432)

-- Same six-bit heights as in ThinBand. The first new green height is
-- for 451. The orange heights start six columns earlier to check the join.
private def green (x : Nat) : Nat :=
  if x ≤ 450 then level bottom x else
    level 0x155134d34d34d351551349249249351559659761969b71d81f79e79e79f8218a3925a27 (x-451)

private def orange (j : Fin 53) : Nat :=
  level 0x1b6db69965969b6db6db69961969b71c71d79f8a39259a69a69a59259a7aabb2dbaebaebadb6db2b j.val

def Green (p : Point) : Prop := p.2 ≤ (green p.1.toNat : Int)

private theorem bounded (x : Nat) : 60010407 ≤ green x ∧ green x ≤ 60010470 := by
  unfold green
  split <;> exact limits _ _

-- The first possible height above the orange needs too long a jump.
private theorem room : ∀ i j : Fin 53,
    let x : Int := 445 + i.val
    let u : Int := 445 + j.val
    let a := green (445+i.val)
    let b := orange j
    40 < (x-u)^2 ∨ (a ≤ b ∧ 40 - (x-u)^2 < ((b : Int)-a+1)^2) := by
  decide +kernel

-- Only 68 different divisors are needed off the axis here.
private def blank (p : Point) : Bool :=
  let n := (normSq p).toNat
  [2,3,5,7,13,17,19,29,37,41,53,61,73,89,101,113,173,181,197,229,233,241,
   269,277,349,389,409,593,673,701,773,809,997,1093,1109,1481,1601,1693,
   1753,1933,2377,2689,2693,2797,2909,4493,4657,5101,8069,8537,9241,9721,
   10133,13781,14461,14869,20089,49697,85081,180097,293773,502769,961613,
   6297209,18910429,32869141,38148401,46183981].any fun d =>
      decide (1 < d ∧ d < n ∧ n%d = 0)

variable {p q r : Point} {n : Nat} {xs : List Point}

private theorem composite (prime : GPrime p) (x : 0 < p.1) (y : 0 < p.2)
    (bad : blank p = true) : False := by
  rcases prime with ⟨_,_,yes⟩|⟨off,_⟩|⟨off,_⟩
  · obtain ⟨d,_,ok⟩ := List.any_eq_true.mp bad
    obtain ⟨small,proper,dvd⟩ := of_decide_eq_true ok
    exact (yes.2 d (Nat.dvd_of_mod_eq_zero dvd)).elim
      (Nat.ne_of_gt small) (Nat.ne_of_lt proper)
  · omega
  · omega

private theorem belt : ∀ j : Fin 53,
    let x := 445+j.val
    orange j ≤ green x + 10 ∧ ∀ k : Fin 10,
      let y := green x + 1 + k.val
      let v : Point := (x,y)
      orange j < y ∨ v = Z ∨ v = V ∨ blank v = true := by
  decide +kernel

private theorem around : ∀ i : Fin 7, ∀ j : Fin 13,
    let p : Point := (491+(i.val : Int),60010426+(j.val : Int))
    p = U ∨ 40 < distSq p V ∨ (green p.1.toNat : Int) < p.2 ∨ blank p = true := by
  decide +kernel

private theorem fromGreen (prime : GPrime p) (east : p.1 ≤ 497) (low : Green p)
    (near : distSq p V ≤ 40) : p = U := by
  have bounds := bounds_of_distSq (C:=6) (by decide) (by decide) near
  simp only [V] at bounds
  let i : Fin 7 := ⟨(p.1-491).toNat,by omega⟩
  let j : Fin 13 := ⟨(p.2-60010426).toNat,by omega⟩
  have h := around i j
  dsimp only at h
  rw [show 491+(i.val : Int) = p.1 by dsimp [i]; omega,
    show 60010426+(j.val : Int) = p.2 by dsimp [j]; omega] at h
  rcases h with yes|far|above|bad
  · exact yes
  · exact False.elim (Int.not_lt.mpr near far)
  · exact False.elim (Int.not_lt.mpr low above)
  · exact False.elim (composite prime (by omega) (by omega) bad)

private theorem seam (x : 445 ≤ p.1) (x' : p.1 ≤ 497) (u : 445 ≤ q.1) (u' : q.1 ≤ 497)
    (low : Green p) (high : ¬ Green q) (near : distSq p q ≤ 40)
    (prime : GPrime q) (ok : q ≠ Z) : q = V := by
  let i : Fin 53 := ⟨(p.1-445).toNat,by omega⟩
  let j : Fin 53 := ⟨(q.1-445).toNat,by omega⟩
  have move := room i j
  dsimp only at move
  rw [show 445+(i.val : Int) = p.1 by dsimp [i]; omega,
    show 445+(j.val : Int) = q.1 by dsimp [j]; omega,
    show 445+i.val = p.1.toNat by dsimp [i]; omega] at move
  unfold Green at low high
  unfold distSq at near
  have := sq_nonneg (p.2 - q.2)
  obtain ⟨_,fits⟩ := move.resolve_left (by omega)
  have rise : distSq (0,p.2) (0,q.2) ≤ 40 - (p.1-q.1)^2 := by
    simp only [distSq,Int.sub_self]
    omega
  have within := (bounds_of_distSq (by omega) fits rise).2
  dsimp at within
  have band := belt j
  dsimp only at band
  rw [show 445+j.val = q.1.toNat by dsimp [j]; omega] at band
  let k : Fin 10 := ⟨(q.2 - green q.1.toNat - 1).toNat,by omega⟩
  have h := band.2 k
  have eq : ((q.1.toNat : Int), ((green q.1.toNat + 1 + k.val : Nat) : Int)) = q := by
    apply Prod.ext <;> dsimp [k] <;> omega
  rw [eq] at h
  rcases h with above|here|yes|bad
  · dsimp [k] at above
    omega
  · exact False.elim (ok here)
  · exact yes
  · exact False.elim (composite prime (by omega) (by omega) bad)

theorem out (x : 0 ≤ p.1) (x' : p.1 ≤ 497) (u : 0 ≤ q.1) (u' : q.1 ≤ 497)
    (e : Edge GPrime 40 p q) (low : Green p) (high : ¬ Green q) (ok : q ≠ Z) :
    p = U ∧ q = V := by
  by_cases old : p.1 ≤ 450 ∧ q.1 ≤ 450
  · have same {r : Point} (small : r.1 ≤ 450) : Green r ↔ Under r := by
      simp only [Green,green,if_pos (by omega : r.1.toNat ≤ 450),Under]
    exact False.elim (ok (Thin.out x old.1 u old.2 e ((same old.1).mp low)
      (fun h => high ((same old.2).mpr h))).2)
  have := (bounds_of_distSq (C:=6) (by decide) (by decide) e.2.2.2).1
  have eq := seam (by omega) x' (by omega) u' low high e.2.2.2 e.2.1 ok
  exact ⟨fromGreen e.1 x' low (eq ▸ e.2.2.2),eq⟩

private theorem start (close : SqrtSumLE (normSq p) (60000000^2) 40) : Green p := by
  unfold Green
  have := (bounded p.1.toNat).1
  apply Classical.byContradiction
  intro bad
  have bound : 60010408^2 ≤ normSq p := by
    have := sq_mono (x:=60010408) (y:=p.2) (by decide) (by omega)
    have := sq_nonneg p.1
    unfold normSq
    omega
  exact absurd (close.mono (by decide) (by decide) bound (Int.le_refl _) (Int.le_refl _))
    (by decide)

private theorem finish (oct : 0 ≤ p.1 ∧ p.1 ≤ p.2) (east : p.1 ≤ 497)
    (close : SqrtSumLE (60032768^2) (normSq p) 40) : ¬ Green p := by
  intro low
  unfold Green at low
  have := (bounded p.1.toNat).2
  have bound : normSq p ≤ 497^2 + 60010470^2 :=
    Int.add_le_add (sq_mono oct.1 east) (sq_mono (by omega) (by omega))
  exact absurd (close.mono (normSq_nonneg p) (by decide) (Int.le_refl _) bound (Int.le_refl _))
    (by decide)

/-- The two consecutive landings occur even if the impala turns back. -/
theorem forced (path : Checked 40 60000000 60032768 p n xs r)
    (keep : ∀ t ∈ p::xs, t ≠ Z ∧ t.1 ≤ 497)
    (inner : SqrtSumLE (normSq p) (60000000^2) 40)
    (outer : SqrtSumLE (60032768^2) (normSq r) 40) :
    ∃ before after, p::xs = before ++ U::V::after := by
  have low := start inner
  clear inner
  induction path with
  | stop ok => exact False.elim (finish ok.1.2 (keep _ List.mem_cons_self).2 outer low)
  | @jump p q r n xs e _ ih =>
    have rest : ∀ t ∈ q::xs, t ≠ Z ∧ t.1 ≤ 497 := fun t m =>
      keep t (List.mem_cons_of_mem _ m)
    by_cases stay : Green q
    · obtain ⟨a,b,h⟩ := ih rest outer stay
      exact ⟨p::a,b,congrArg (List.cons p) h⟩
    · have h := rest _ List.mem_cons_self
      obtain ⟨rfl,rfl⟩ := out e.1.1.2.1 (keep _ List.mem_cons_self).2 e.2.1.1.2.1
        h.2 ⟨e.1.1.1,e.2.1.1.1,e.2.2⟩ low stay h.1
      exact ⟨[],xs,rfl⟩

theorem necessary (x : Int) (yes : Crosses (Oct (fun p => GPrime p ∧ p ≠ Z ∧ p.1 ≤ x))
    40 60000000 60032768) : 497 ≤ x := by
  obtain ⟨a,b,low,high,path⟩ := yes
  apply Int.le_of_not_gt
  intro lt
  have e := high.1.1.1.2.2
  apply finish high.1.1.2 (by omega) high.2
  clear high e
  induction path with
  | refl => exact start low.2
  | @step p q _ e ih =>
    by_cases stay : Green q
    · exact stay
    have m := e.1.1
    have n := e.2.1.1
    have h := out m.2.1 (Int.le_trans m.1.2.2 (by omega)) n.2.1 (Int.le_trans n.1.2.2 (by omega))
      ⟨m.1.1,n.1.1,e.2.2⟩ ih stay n.1.2.1
    have : V.1 ≤ x := h.2 ▸ n.1.2.2
    unfold V at this
    omega

/-! ## Enough room

Replace Z by P on the original walk. What becomes of the old jumps
incident to Z? A jump to or from P disappears. A jump to or from Q
can be replaced by the bypass, in whichever direction we need it.
-/

private abbrev Old := Ring (Oct (fun t => GPrime t ∧ t.1 ≤ 450)) 60000000 60032768
private abbrev New (x : Int) :=
  Ring (Oct (fun t => GPrime t ∧ t ≠ Z ∧ t.1 ≤ x)) 60000000 60032768

private def replace (p : Point) := if p = Z then P else p

private theorem inside {x : Int} (h : 497 ≤ x) (path : Checked 40 60000000 60032768 p n xs q)
    (keep : ∀ t ∈ p::xs, t ≠ Z ∧ t.1 ≤ 497) : Reach (Edge (New x) 40) p q := by
  have lift {t : Point} (v : Ring (Oct GPrime) 60000000 60032768 t)
      (bound : t ≠ Z ∧ t.1 ≤ 497) : New x t :=
    ⟨⟨⟨v.1.1,bound.1,Int.le_trans bound.2 h⟩,v.1.2⟩,v.2⟩
  induction path with
  | stop => exact .refl
  | jump e _ ih =>
    have rest := fun t m => keep t (List.mem_cons_of_mem _ m)
    exact (Reach.single ⟨lift e.1 (keep _ List.mem_cons_self),
      lift e.2.1 (rest _ List.mem_cons_self),e.2.2⟩).trans (ih rest)

theorem threshold (x : Int)
    (narrow : Crosses (Oct (fun p => GPrime p ∧ p.1 ≤ 450)) 40 60000000 60032768)
    (detour : ∃ xs, Checked 40 60000000 60032768 P 49 xs Q ∧
      ∀ t ∈ P::xs, t ≠ Z ∧ t.1 ≤ 497) :
    Crosses (Oct (fun p => GPrime p ∧ p ≠ Z ∧ p.1 ≤ x)) 40 60000000 60032768 ↔ 497 ≤ x := by
  refine ⟨necessary x, fun h => ?_⟩
  obtain ⟨xs,around,keep⟩ := detour
  have leave {t : Point} (e : Edge Old 40 Z t) : Reach (Edge (New x) 40) P (replace t) := by
    rw [replace,if_neg (Ne.symm e.2.2.1)]
    rcases (two e.2.1.1.1.2).mp ⟨primeZ,e.2.1.1.1.1,e.2.2⟩ with rfl|rfl
    · exact .refl
    · exact inside h around keep
  have lift {t : Point} (v : Old t) (ok : t ≠ Z) : New x t :=
    ⟨⟨⟨v.1.1.1,ok,Int.le_trans v.1.1.2 (by omega)⟩,v.1.2⟩,v.2⟩
  have move (p q : Point) (e : Edge Old 40 p q) :
      Reach (Edge (New x) 40) (replace p) (replace q) := by
    by_cases a : p = Z
    · subst p
      exact leave e
    by_cases b : q = Z
    · subst q
      exact (leave (edge_symm _ _ _ _ e)).symm (edge_symm _ _)
    rw [replace,if_neg a,replace,if_neg b]
    exact .single ⟨lift e.1 a,lift e.2.1 b,e.2.2⟩
  obtain ⟨a,b,low,high,path⟩ := narrow
  have m : a ≠ Z := by rintro rfl; exact absurd low.2 (by decide)
  have n : b ≠ Z := by rintro rfl; exact absurd high.2 (by decide)
  have route := path.map replace move
  rw [replace,if_neg m,replace,if_neg n] at route
  exact ⟨a,b,⟨lift low.1 m,low.2⟩,⟨lift high.1 n,high.2⟩,route⟩

end TileOp.Erased
