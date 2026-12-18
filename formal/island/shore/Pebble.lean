import TileOp.PrimeCertificate

/-!
# Four primes and one way in

Our jump of squared length 40 ends at (1473,66900092).
Could we have come in from the other side? It costs little to check
the whole neighbourhood of these four primes, even in the full plane.
-/

namespace TileOp.Island.Pebble
open Radial Lucas

set_option maxRecDepth 4096

variable {p q : Point} {K : Int}

def sites : List Point :=
  [(1473,66900092), (1469,66900090), (1470,66900089), (1472,66900093)]

theorem four : sites.Nodup ∧ sites.length = 4 := by decide

/-! ## Five prime norms, one of them for the point of departure -/

private def p2 := certify 2 1 [] rfl
private def p3 := certify 3 2 [p2] rfl
private def p5 := certify 5 2 [p2, p2] rfl
private def p7 := certify 7 3 [p2, p3] rfl
private def p11 := certify 11 2 [p2, p5] rfl
private def p13 := certify 13 2 [p2, p2, p3] rfl
private def p17 := certify 17 3 [p2, p2, p2, p2] rfl
private def p29 := certify 29 2 [p2, p2, p7] rfl
private def p37 := certify 37 2 [p2, p2, p3, p3] rfl
private def p41 := certify 41 6 [p2, p2, p2, p5] rfl
private def p59 := certify 59 2 [p2, p29] rfl
private def p61 := certify 61 2 [p2, p2, p3, p5] rfl
private def p67 := certify 67 2 [p2, p3, p11] rfl
private def p79 := certify 79 3 [p2, p3, p13] rfl
private def p83 := certify 83 2 [p2, p41] rfl
private def p89 := certify 89 3 [p2, p2, p2, p11] rfl
private def p101 := certify 101 2 [p2, p2, p5, p5] rfl
private def p103 := certify 103 5 [p2, p3, p17] rfl
private def p131 := certify 131 2 [p2, p5, p13] rfl
private def p137 := certify 137 3 [p2, p2, p2, p17] rfl
private def p151 := certify 151 6 [p2, p3, p5, p5] rfl
private def p179 := certify 179 2 [p2, p89] rfl
private def p193 := certify 193 5 [p2, p2, p2, p2, p2, p2, p3] rfl
private def p199 := certify 199 3 [p2, p3, p3, p11] rfl
private def p241 := certify 241 7 [p2, p2, p2, p2, p3, p5] rfl
private def p337 := certify 337 10 [p2, p2, p2, p2, p3, p7] rfl
private def p359 := certify 359 7 [p2, p179] rfl
private def p809 := certify 809 3 [p2, p2, p2, p101] rfl
private def p1051 := certify 1051 7 [p2, p3, p5, p5, p7] rfl
private def p2213 := certify 2213 2 [p2, p2, p7, p79] rfl
private def p3089 := certify 3089 3 [p2, p2, p2, p2, p193] rfl
private def p3583 := certify 3583 3 [p2, p3, p3, p199] rfl
private def p3851 := certify 3851 2 [p2, p5, p5, p7, p11] rfl
private def p7703 := certify 7703 5 [p2, p3851] rfl
private def p7901 := certify 7901 2 [p2, p2, p5, p5, p79] rfl
private def p28439 := certify 28439 11 [p2, p59, p241] rfl
private def p35831 := certify 35831 11 [p2, p5, p3583] rfl
private def p61781 := certify 61781 2 [p2, p2, p5, p3089] rfl
private def p82813 := certify 82813 2 [p2, p2, p3, p67, p103] rfl
private def p429973 := certify 429973 2 [p2, p2, p3, p35831] rfl
private def p2198863 := certify 2198863 3 [p2, p3, p3, p151, p809] rfl
private def p4204001 := certify 4204001 3 [p2, p2, p2, p2, p2, p5, p5, p5, p1051] rfl
private def p6245087 := certify 6245087 5 [p2, p17, p83, p2213] rfl
private def p11944381 := certify 11944381 2 [p2, p2, p3, p5, p7, p28439] rfl
private def p117812603 := certify 117812603 2 [p2, p137, p429973] rfl
private def p235625207 := certify 235625207 5 [p2, p117812603] rfl
private def p1460045033 := certify 1460045033 3 [p2, p2, p2, p83, p2198863] rfl
private def p569417562871 := certify 569417562871 3 [p2, p3, p5, p13, p1460045033] rfl
private def p4475621910368821 := certify 4475621910368821 2
    [p2, p2, p3, p5, p6245087, p11944381] rfl
private def p4475622044166061 := certify 4475622044166061 2
    [p2, p2, p3, p5, p131, p569417562871] rfl
private def p4475622311778193 := certify 4475622311778193 10
    [p2, p2, p2, p2, p3, p359, p61781, p4204001] rfl
private def p4475622445575433 := certify 4475622445575433 5
    [p2, p2, p2, p3, p37, p7703, p7901, p82813] rfl
private def p4475622579396277 := certify 4475622579396277 2
    [p2, p2, p3, p7, p11, p61, p337, p235625207] rfl

theorem prime (h : p ∈ sites) : GPrime p := by
  simp only [sites,List.mem_cons,List.not_mem_nil,or_false] at h
  rcases h with rfl | rfl | rfl | rfl
  · exact .inl ⟨by decide,by decide,p4475622311778193.certified⟩
  · exact .inl ⟨by decide,by decide,p4475622044166061.certified⟩
  · exact .inl ⟨by decide,by decide,p4475621910368821.certified⟩
  · exact .inl ⟨by decide,by decide,p4475622445575433.certified⟩

theorem first : GPrime (1473,66900092) := prime (by decide)

theorem entry : Edge GPrime 40 (1479,66900094) (1473,66900092) :=
  ⟨.inl ⟨by decide,by decide,p4475622579396277.certified⟩,first,by decide,by decide⟩

theorem clique (hp : p ∈ sites) (hq : q ∈ sites) (ne : p ≠ q) : Edge GPrime 36 p q := by
  have close : ∀ a ∈ sites, ∀ b ∈ sites, distSq a b ≤ 20 := by decide +kernel
  exact ⟨prime hp,prime hq,ne,Int.le_trans (close _ hp _ hq) (by decide)⟩

/-! ## All four disks fit in one square

Each row starts at x = 1463, and the bottom row comes first.
Zero is outside the disks. One marks a certified prime.
Every other entry is a proper divisor of the norm at that site.
-/

private def point (i : Nat) : Point :=
  (1463 + ((i%17 : Nat) : Int), 66900083 + ((i/17 : Nat) : Int))

private def table : List Nat :=
  [0, 0, 0, 0, 0, 113, 2, 113, 2, 46133, 0, 0, 0, 0, 0, 0, 0,
   0, 0, 0, 0, 3, 2, 205417, 2, 1061, 2, 3, 0, 0, 0, 0, 0, 0,
   0, 0, 0, 1621, 2, 13, 2, 5, 2, 173, 2, 181, 0, 0, 0, 0, 0,
   0, 0, 13, 2, 5, 2, 109, 2, 2141, 2, 5, 2, 3989, 0, 0, 0, 0,
   0, 3, 2, 5, 2, 29, 2, 3, 2, 53, 2, 5, 2, 3, 0, 0, 0,
   953, 2, 17, 2, 17794193, 2, 5, 2, 5, 2, 7199429, 2, 1277, 2, 37, 0, 0,
   2, 373, 2, 29, 2, 5, 2, 1, 2, 5, 2, 7471417, 2, 13, 2, 5, 0,
   2389481, 2, 5, 2, 3, 2, 1, 2, 13, 2, 3, 2, 5, 2, 2861, 2, 3,
   2, 17, 2, 13, 2, 5, 2, 7158517, 2, 5, 2, 61, 2, 101, 2, 5, 2,
   7, 2, 61, 2, 89, 2, 5, 2, 5, 2, 1, 2, 1061, 2, 7, 2, 5,
   0, 3, 2, 5, 2, 17, 2, 3, 2, 1, 2, 5, 2, 3, 2, 557, 2,
   0, 0, 29, 2, 5, 2, 17, 2, 1030121, 2, 5, 2, 66288109, 2, 5, 2, 1,
   0, 0, 0, 13, 2, 53, 2, 5, 2, 13, 2, 2713, 2, 17, 2, 37, 0,
   0, 0, 0, 0, 3, 2, 29, 2, 13, 2, 3, 2, 2310421, 2, 5, 0, 0,
   0, 0, 0, 0, 0, 18493, 2, 41, 2, 29, 2, 5, 2, 5, 0, 0, 0,
   0, 0, 0, 0, 0, 0, 5, 2, 5, 2, 8363581, 2, 6029, 0, 0, 0, 0,
   0, 0, 0, 0, 0, 0, 0, 3, 2, 5, 2, 57815237, 0, 0, 0, 0, 0]

private def near (z : Point) : Bool :=
  sites.any fun a => decide (distSq z a ≤ 40)

private def test (cell : Nat × Nat) : Bool :=
  let z := point cell.2
  let d := cell.1
  let n := (normSq z).toNat
  if near z then
    if d = 1 then decide (z ∈ sites ∨ z = (1479,66900094))
    else decide (1 < d ∧ d < n ∧ n%d = 0)
  else d == 0

private theorem checked : table.zipIdx.all test = true := by decide +kernel

def disks : List Point := ((List.range 289).map point).filter near

theorem mem_disks : p ∈ disks ↔ ∃ q ∈ sites, distSq p q ≤ 40 := by
  simp only [disks,List.mem_filter,near,List.any_eq_true,decide_eq_true_eq]
  refine ⟨And.right,fun h => ⟨?_,h⟩⟩
  obtain ⟨q,mem,close⟩ := h
  have centers : ∀ z ∈ sites,
      1469 ≤ z.1 ∧ z.1 ≤ 1473 ∧ 66900089 ≤ z.2 ∧ z.2 ≤ 66900093 := by decide
  have := centers _ mem
  have := bounds_of_distSq (C := 6) (by decide) (by decide) close
  let x := (p.1 - 1463).toNat
  let y := (p.2 - 66900083).toNat
  have hx : x < 17 := by unfold x; omega
  have hy : y < 17 := by unfold y; omega
  refine List.mem_map.mpr ⟨x + 17*y,List.mem_range.mpr (by omega),?_⟩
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

theorem count : disks.length = 203 := by decide +kernel

theorem landings (mem : p ∈ disks) : GPrime p ↔ p ∈ sites ∨ p = (1479,66900094) := by
  constructor
  · intro gp
    obtain ⟨box,inside⟩ := List.mem_filter.mp mem
    obtain ⟨i,hi,rfl⟩ := List.mem_map.mp box
    have idx : i < table.length := by
      rw [show table.length = 289 by decide]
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
  · rintro (h | rfl)
    · exact prime h
    · exact entry.1

/-! ## If we delete just this directed edge, there is no way in -/

theorem enter (outside : p ∉ sites) (inside : q ∈ sites) (e : Edge GPrime 40 p q) :
    p = (1479,66900094) ∧ q = (1473,66900092) := by
  have near : p ∈ disks := mem_disks.mpr ⟨q,inside,e.2.2.2⟩
  have eq := ((landings near).mp e.1).resolve_left outside
  have only : ∀ z ∈ sites, distSq (1479,66900094) z ≤ 40 → z = (1473,66900092) := by decide
  exact ⟨eq,only _ inside (eq ▸ e.2.2.2)⟩

theorem no_entry {a z : Point} (outside : a ∉ sites) (inside : z ∈ sites) :
    ¬ Reach (fun p q => Edge GPrime 40 p q ∧
      (p ≠ (1479,66900094) ∨ q ≠ (1473,66900092))) a z := by
  intro path
  induction path with
  | refl => exact outside inside
  | step _ e ih =>
    obtain ⟨u,v⟩ := enter ih inside e.1
    exact e.2.elim (fun ne => ne u) (fun ne => ne v)

theorem no_detour :
    ¬ Reach (fun p q => Edge GPrime 40 p q ∧
      (p ≠ (1479,66900094) ∨ q ≠ (1473,66900092))) (40589,66869520) (1473,66900092) :=
  no_entry (by decide) (by decide)

theorem barrier (h : K < 40) (outside : p ∉ sites) (inside : q ∈ sites) :
    ¬ Reach (Edge GPrime K) p q := by
  intro path
  apply no_entry outside inside
  refine path.mono fun a b e => ⟨⟨e.1,e.2.1,e.2.2.1,Int.le_trans e.2.2.2 (Int.le_of_lt h)⟩,?_⟩
  by_cases ha : a = (1479,66900094)
  · right
    intro hb
    have d := e.2.2.2
    rw [ha,hb,show distSq (1479,66900094) (1473,66900092) = 40 by decide] at d
    omega
  · exact .inl ha

theorem separate (h : K < 40) : ¬ Reach (Edge GPrime K) (40589,66869520) (1473,66900092) :=
  barrier h (by decide) (by decide)

theorem exactly (z : Point) : Reach (Edge GPrime 36) (1473,66900092) z ↔ z ∈ sites := by
  constructor
  · intro path
    apply Decidable.byContradiction
    intro outside
    exact barrier (K := 36) (q := (1473,66900092)) (by decide) outside (by decide)
      (path.symm (edge_symm _ _))
  · intro hz
    by_cases eq : (1473,66900092) = z
    · subst z
      exact .refl
    · exact Reach.single (clique (by decide) hz eq)

/-! ## May I split the jump in two? -/

def middle : List Point :=
  disks.filter fun z => decide (distSq (1479,66900094) z ≤ 36 ∧ distSq z (1473,66900092) ≤ 36)

theorem choices : middle.length = 41 ∧ middle.Nodup := by
  exact ⟨by decide +kernel,List.Pairwise.filter _ distinct⟩

theorem either_end :
    p ∈ middle ↔ distSq (1479,66900094) p ≤ 36 ∧ distSq p (1473,66900092) ≤ 36 := by
  simp only [middle,List.mem_filter,decide_eq_true_eq]
  refine ⟨And.right,fun pair => ⟨?_,pair⟩⟩
  exact mem_disks.mpr ⟨(1473,66900092),by decide,Int.le_trans pair.2 (by decide)⟩

theorem all_composite (mem : p ∈ middle) : ¬ GPrime p := by
  have bound := either_end.mp mem
  have far : ∀ z ∈ sites, 36 < distSq (1479,66900094) z := by decide
  rw [landings (List.mem_filter.mp mem).1]
  rintro (inside | rfl)
  · exact Int.not_lt.mpr bound.1 (far _ inside)
  · exact (by decide : ¬ distSq (1479,66900094) (1473,66900092) ≤ 36) bound.2

end TileOp.Island.Pebble
