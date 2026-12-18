import TileOp.PrimeCertificate

/-!
# The landing in Figure 28

The jump from P to Q goes six to the right and two up. Give the
impala its old legs back at Q. Where can it go?

There is one more prime, Q'. Look at both of them from the outside.
When we allow squared length 40 again, we have three ways in.
-/

namespace TileOp.Island.Ticket
open Radial Lucas

set_option maxRecDepth 4096

variable {p q : Point} {K : Int}

abbrev P : Point := (78919,66888840)
abbrev Q : Point := (78925,66888842)
abbrev Q' : Point := (78928,66888837)
abbrev R : Point := (78934,66888835)
abbrev S : Point := (78934,66888839)

def sites : List Point := [Q,Q']

theorem two : sites.Nodup ∧ sites.length = 2 := by decide

theorem distances : distSq Q Q' = 34 ∧ distSq P Q = 40 ∧
    distSq R Q' = 40 ∧ distSq S Q' = 40 := by decide

/-! ## The five primes -/

private def p2 := certify 2 1 [] rfl
private def p3 := certify 3 2 [p2] rfl
private def p5 := certify 5 2 [p2, p2] rfl
private def p7 := certify 7 3 [p2, p3] rfl
private def p11 := certify 11 2 [p2, p5] rfl
private def p13 := certify 13 2 [p2, p2, p3] rfl
private def p17 := certify 17 3 [p2, p2, p2, p2] rfl
private def p19 := certify 19 2 [p2, p3, p3] rfl
private def p23 := certify 23 5 [p2, p11] rfl
private def p29 := certify 29 2 [p2, p2, p7] rfl
private def p37 := certify 37 2 [p2, p2, p3, p3] rfl
private def p43 := certify 43 3 [p2, p3, p7] rfl
private def p59 := certify 59 2 [p2, p29] rfl
private def p71 := certify 71 7 [p2, p5, p7] rfl
private def p173 := certify 173 2 [p2, p2, p43] rfl
private def p191 := certify 191 19 [p2, p5, p19] rfl
private def p199 := certify 199 3 [p2, p3, p3, p11] rfl
private def p223 := certify 223 3 [p2, p3, p37] rfl
private def p233 := certify 233 3 [p2, p2, p2, p29] rfl
private def p251 := certify 251 6 [p2, p5, p5, p5] rfl
private def p313 := certify 313 10 [p2, p2, p2, p3, p13] rfl
private def p383 := certify 383 5 [p2, p191] rfl
private def p397 := certify 397 5 [p2, p2, p3, p3, p11] rfl
private def p461 := certify 461 2 [p2, p2, p5, p23] rfl
private def p503 := certify 503 5 [p2, p251] rfl
private def p593 := certify 593 3 [p2, p2, p2, p2, p37] rfl
private def p751 := certify 751 3 [p2, p3, p5, p5, p5] rfl
private def p947 := certify 947 2 [p2, p11, p43] rfl
private def p1123 := certify 1123 2 [p2, p3, p11, p17] rfl
private def p1187 := certify 1187 2 [p2, p593] rfl
private def p2383 := certify 2383 5 [p2, p3, p397] rfl
private def p2389 := certify 2389 2 [p2, p2, p3, p199] rfl
private def p2767 := certify 2767 3 [p2, p3, p461] rfl
private def p4493 := certify 4493 2 [p2, p2, p1123] rfl
private def p7577 := certify 7577 3 [p2, p2, p2, p947] rfl
private def p9497 := certify 9497 3 [p2, p2, p2, p1187] rfl
private def p17497 := certify 17497 5 [p2, p2, p2, p3, p3, p3, p3, p3, p3, p3] rfl
private def p31543 := certify 31543 3 [p2, p3, p7, p751] rfl
private def p126173 := certify 126173 2 [p2, p2, p31543] rfl
private def p393373 := certify 393373 5 [p2, p2, p3, p3, p7, p7, p223] rfl
private def p4720477 := certify 4720477 2 [p2, p2, p3, p393373] rfl
private def p6970841 := certify 6970841 3 [p2, p2, p2, p5, p23, p7577] rfl
private def p9512947 := certify 9512947 2 [p2, p3, p3, p191, p2767] rfl
private def p9859963 := certify 9859963 3 [p2, p3, p7, p23, p59, p173] rfl
private def p723032225801 := certify 723032225801 3
    [p2, p2, p2, p5, p5, p17, p233, p383, p2383] rfl
private def p18642179769809 := certify 18642179769809 6
    [p2, p2, p2, p2, p7, p17497, p9512947] rfl
private def p4474122478233581 := certify 4474122478233581 2
    [p2, p2, p5, p2389, p9497, p9859963] rfl
private def p4474122744841753 := certify 4474122744841753 5
    [p2, p2, p2, p3, p313, p126173, p4720477] rfl
private def p4474123013344277 := certify 4474123013344277 2
    [p2, p2, p71, p503, p4493, p6970841] rfl
private def p4474123144754161 := certify 4474123144754161 7
    [p2, p2, p2, p2, p3, p5, p18642179769809] rfl
private def p4474123413256589 := certify 4474123413256589 2
    [p2, p2, p7, p13, p17, p723032225801] rfl

theorem prime (h : p ∈ sites) : GPrime p := by
  simp only [sites,List.mem_cons,List.not_mem_nil,or_false] at h
  rcases h with rfl | rfl
  · exact .inl ⟨by decide,by decide,p4474123413256589.certified⟩
  · exact .inl ⟨by decide,by decide,p4474122744841753.certified⟩

theorem direct : Edge GPrime 40 P Q :=
  ⟨.inl ⟨by decide,by decide,p4474123144754161.certified⟩,prime (by decide),by decide,by decide⟩

theorem first : Edge GPrime 40 R Q' :=
  ⟨.inl ⟨by decide,by decide,p4474122478233581.certified⟩,prime (by decide),by decide,by decide⟩

theorem second : Edge GPrime 40 S Q' :=
  ⟨.inl ⟨by decide,by decide,p4474123013344277.certified⟩,prime (by decide),by decide,by decide⟩

theorem across : Edge GPrime 34 Q Q' := ⟨direct.2.1,first.2.1,by decide,by decide⟩

theorem next_door : Edge GPrime 16 R S := ⟨first.1,second.1,by decide,by decide⟩

/-! ## Two disks in a rectangle, 16 columns by 18 rows

Start at (78919,66888831). Read each row from left to right,
then move one unit up. Zero lies outside both closed disks of
radius √40. One marks one of the five primes. Every other entry
is a proper divisor of the norm at that site.
-/

private def point (i : Nat) : Point :=
  (78919 + ((i%16 : Nat) : Int), 66888831 + ((i/16 : Nat) : Int))

def table : List Nat :=
  [0, 0, 0, 0, 0, 0, 0, 39484541, 2, 5, 2, 3, 0, 0, 0, 0,
   0, 0, 0, 0, 0, 0, 13, 2, 29, 2, 5, 2, 5, 0, 0, 0,
   0, 0, 0, 0, 0, 5, 2, 5, 2, 233, 2, 17, 2, 17, 0, 0,
   0, 0, 0, 0, 5, 2, 53, 2, 3, 2, 1895909, 2, 13, 2, 3, 0,
   0, 0, 0, 3361, 2, 17, 2, 19, 2, 21277, 2, 5, 2, 53, 2, 1,
   0, 0, 0, 2, 5, 2, 7, 2, 5, 2, 153277, 2, 13, 2, 5, 2,
   0, 0, 0, 29, 2, 3, 2, 5, 2, 1, 2, 3, 2, 1629869, 2, 5,
   0, 0, 5, 2, 37963049, 2, 13, 2, 990809, 2, 5, 2, 5, 2, 17, 2,
   0, 17, 2, 5, 2, 46589, 2, 10389361, 2, 5, 2, 13, 2, 5, 2, 1,
   1, 2, 3, 2, 197, 2, 5, 2, 3, 2, 29, 2, 44501, 2, 3, 0,
   2, 1709, 2, 5, 2, 37, 2, 14177, 2, 5, 2, 1033, 2, 5, 0, 0,
   5, 2, 5, 2, 29, 2, 1, 2, 13, 2, 5, 2, 5, 0, 0, 0,
   2, 8209, 2, 13, 2, 3, 2, 5, 2, 6101, 2, 3, 2, 0, 0, 0,
   29, 2, 409, 2, 5, 2, 11, 2, 5, 2, 13, 2, 241, 0, 0, 0,
   0, 5, 2, 173, 2, 881, 2, 61, 2, 73, 2, 5, 0, 0, 0, 0,
   0, 0, 3, 2, 5, 2, 37, 2, 3, 2, 181, 0, 0, 0, 0, 0,
   0, 0, 0, 277, 2, 5, 2, 5, 2, 13, 0, 0, 0, 0, 0, 0,
   0, 0, 0, 0, 13, 2, 2448437, 2, 1607477, 0, 0, 0, 0, 0, 0, 0]

private def near (z : Point) : Bool :=
  sites.any fun a => decide (distSq z a ≤ 40)

private def test (cell : Nat × Nat) : Bool :=
  let z := point cell.2
  let d := cell.1
  let n := (normSq z).toNat
  if near z then
    if d = 1 then decide (z ∈ sites ∨ z = P ∨ z = R ∨ z = S)
    else decide (1 < d ∧ d < n ∧ n%d = 0)
  else d == 0

private theorem checked : table.zipIdx.all test = true := by decide +kernel

theorem inventory : table.length = 288 ∧ table.count 0 = 88 ∧ table.count 1 = 5 ∧
    (table.filter fun d => 1 < d).length = 195 := by decide +kernel

def disks : List Point := ((List.range 288).map point).filter near

theorem mem_disks : p ∈ disks ↔ ∃ q ∈ sites, distSq p q ≤ 40 := by
  simp only [disks,List.mem_filter,near,List.any_eq_true,decide_eq_true_eq]
  refine ⟨And.right,fun h => ⟨?_,h⟩⟩
  obtain ⟨q,mem,close⟩ := h
  have centers : ∀ z ∈ sites,
      78925 ≤ z.1 ∧ z.1 ≤ 78928 ∧ 66888837 ≤ z.2 ∧ z.2 ≤ 66888842 := by decide
  have := centers _ mem
  have := bounds_of_distSq (C := 6) (by decide) (by decide) close
  let x := (p.1 - 78919).toNat
  let y := (p.2 - 66888831).toNat
  have hx : x < 16 := by unfold x; omega
  have hy : y < 18 := by unfold y; omega
  refine List.mem_map.mpr ⟨x + 16*y,List.mem_range.mpr (by omega),?_⟩
  unfold point x y
  apply Prod.ext <;> dsimp <;> omega

theorem distinct : disks.Nodup := by
  unfold disks List.Nodup
  apply List.Pairwise.filter
  apply List.pairwise_map.mpr
  apply List.pairwise_lt_range.imp
  intro i j lt eq
  have hx := congrArg Prod.fst eq
  have hy := congrArg Prod.snd eq
  simp only [point] at hx hy
  omega

theorem count : disks.length = 200 := by decide +kernel

theorem landings (mem : p ∈ disks) : GPrime p ↔ p ∈ sites ∨ p = P ∨ p = R ∨ p = S := by
  constructor
  · intro gp
    obtain ⟨box,inside⟩ := List.mem_filter.mp mem
    obtain ⟨i,hi,rfl⟩ := List.mem_map.mp box
    have idx : i < table.length := by
      rw [inventory.1]
      exact List.mem_range.mp hi
    have found : (table[i],i) ∈ table.zipIdx :=
      List.mem_zipIdx_iff_getElem?.mpr (List.getElem?_eq_getElem idx)
    have ok := List.all_eq_true.mp checked _ found
    simp only [test,inside,↓reduceIte] at ok
    split at ok
    · exact of_decide_eq_true ok
    · obtain ⟨lo,hi,div⟩ := of_decide_eq_true ok
      rcases gp with ⟨_,_,pn⟩ | ⟨axis,_,_⟩ | ⟨axis,_,_⟩
      · have := pn.2 _ (Nat.dvd_of_mod_eq_zero div)
        omega
      · simp only [point] at axis
        omega
      · simp only [point] at axis
        omega
  · rintro (h | rfl | rfl | rfl)
    · exact prime h
    · exact direct.1
    · exact first.1
    · exact second.1

/-! ## Every way in costs the full 40 -/

theorem enter (outside : p ∉ sites) (inside : q ∈ sites) (e : Edge GPrime 40 p q) :
    (p = P ∧ q = Q) ∨ (p = R ∧ q = Q') ∨ (p = S ∧ q = Q') := by
  have near : p ∈ disks := mem_disks.mpr ⟨q,inside,e.2.2.2⟩
  have src := ((landings near).mp e.1).resolve_left outside
  have only : ∀ a ∈ [P,R,S], ∀ b ∈ sites, distSq a b ≤ 40 →
      (a = P ∧ b = Q) ∨ (a = R ∧ b = Q') ∨ (a = S ∧ b = Q') := by decide
  have hp : p ∈ [P,R,S] := by
    simp only [List.mem_cons,List.not_mem_nil,or_false]
    exact src
  exact only _ hp _ inside e.2.2.2

theorem incoming : (p ∉ sites ∧ q ∈ sites ∧ Edge GPrime 40 p q) ↔
    (p = P ∧ q = Q) ∨ (p = R ∧ q = Q') ∨ (p = S ∧ q = Q') := by
  refine ⟨fun h => enter h.1 h.2.1 h.2.2,?_⟩
  rintro (⟨rfl,rfl⟩ | ⟨rfl,rfl⟩ | ⟨rfl,rfl⟩)
  · exact ⟨by decide,by decide,direct⟩
  · exact ⟨by decide,by decide,first⟩
  · exact ⟨by decide,by decide,second⟩

theorem cost (outside : p ∉ sites) (inside : q ∈ sites) (e : Edge GPrime 40 p q) :
    distSq p q = 40 := by
  rcases enter outside inside e with ⟨rfl,rfl⟩ | ⟨rfl,rfl⟩ | ⟨rfl,rfl⟩ <;> decide

theorem barrier (h : K < 40) (outside : p ∉ sites) (inside : q ∈ sites) :
    ¬ Reach (Edge GPrime K) p q := by
  intro path
  induction path with
  | refl => exact outside inside
  | step _ e ih =>
    have d := cost ih inside ⟨e.1,e.2.1,e.2.2.1,Int.le_trans e.2.2.2 (Int.le_of_lt h)⟩
    exact (Int.ne_of_lt (Int.lt_of_le_of_lt e.2.2.2 h)) d

theorem component (lo : 34 ≤ K) (hi : K < 40) (z : Point) :
    Reach (Edge GPrime K) Q z ↔ z ∈ sites := by
  constructor
  · intro path
    apply Decidable.byContradiction
    intro outside
    exact barrier (q := Q) hi outside (by decide) (path.symm (edge_symm _ _))
  · intro hz
    simp only [sites,List.mem_cons,List.not_mem_nil,or_false] at hz
    rcases hz with rfl | rfl
    · exact .refl
    · exact Reach.single ⟨across.1,across.2.1,across.2.2.1,Int.le_trans across.2.2.2 lo⟩

theorem exactly (z : Point) : Reach (Edge GPrime 36) Q z ↔ z ∈ sites :=
  component (by decide) (by decide) z

end TileOp.Island.Ticket
