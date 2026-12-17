import TileOp.IslandCheck

/-!
# A hole outside the starting component

Erase 66,899,419 i and leave 66,899,423 i in the drawing. A jump
of length four now crosses the boundary. Can an impala that starts
at (40,589, 66,869,520) ever make that jump?

The two axis primes belong to a component of just eleven primes in
the full plane. This calculation needs neither a drawing nor a bound
on the component of the starting prime.
-/

namespace TileOp.Puncture

open Radial Lucas Island

set_option maxRecDepth 4096

variable {p q : Point}

def hole : Point := (0,66899419)
def above : Point := (0,66899423)

def points : List Point :=
  [(0,66899407),
   (-5,66899408), (5,66899408),
   (-3,66899410), (3,66899410),
   (-1,66899414), (1,66899414),
   hole,
   (-1,66899420), (1,66899420),
   above]

def folded : List Point := points.filter fun z => decide (0 ≤ z.1)

theorem counts : points.Nodup ∧ points.length = 11 ∧ folded.length = 7 ∧
    (points.filter fun z => decide (z.1 = 0)).length = 3 := by decide +kernel

/-! ## Certificates for the component and one nearby axis coordinate -/

private def p2 := certify 2 1 [] rfl
private def p3 := certify 3 2 [p2] rfl
private def p5 := certify 5 2 [p2, p2] rfl
private def p7 := certify 7 3 [p2, p3] rfl
private def p11 := certify 11 2 [p2, p5] rfl
private def p13 := certify 13 2 [p2, p2, p3] rfl
private def p17 := certify 17 3 [p2, p2, p2, p2] rfl
private def p19 := certify 19 2 [p2, p3, p3] rfl
private def p23 := certify 23 5 [p2, p11] rfl
private def p31 := certify 31 3 [p2, p3, p5] rfl
private def p43 := certify 43 3 [p2, p3, p7] rfl
private def p79 := certify 79 3 [p2, p3, p13] rfl
private def p139 := certify 139 2 [p2, p3, p23] rfl
private def p163 := certify 163 2 [p2, p3, p3, p3, p3] rfl
private def p173 := certify 173 2 [p2, p2, p43] rfl
private def p191 := certify 191 19 [p2, p5, p19] rfl
private def p197 := certify 197 2 [p2, p2, p7, p7] rfl
private def p199 := certify 199 3 [p2, p3, p3, p11] rfl
private def p239 := certify 239 7 [p2, p7, p17] rfl
private def p257 := certify 257 3 [p2, p2, p2, p2, p2, p2, p2, p2] rfl
private def p347 := certify 347 2 [p2, p173] rfl
private def p491 := certify 491 2 [p2, p5, p7, p7] rfl
private def p983 := certify 983 5 [p2, p491] rfl
private def p1171 := certify 1171 2 [p2, p3, p3, p5, p13] rfl
private def p1289 := certify 1289 6 [p2, p2, p2, p7, p23] rfl
private def p1543 := certify 1543 5 [p2, p3, p257] rfl
private def p2593 := certify 2593 7 [p2, p2, p2, p2, p2, p3, p3, p3, p3] rfl
private def p6173 := certify 6173 2 [p2, p2, p1543] rfl
private def p7027 := certify 7027 2 [p2, p3, p1171] rfl
private def p7841 := certify 7841 12 [p2, p2, p2, p2, p2, p5, p7, p7] rfl
private def p16253 := certify 16253 2 [p2, p2, p17, p239] rfl
private def p16301 := certify 16301 2 [p2, p2, p5, p5, p163] rfl
private def p21011 := certify 21011 2 [p2, p5, p11, p191] rfl
private def p28109 := certify 28109 2 [p2, p2, p7027] rfl
private def p32507 := certify 32507 2 [p2, p16253] rfl
private def p168089 := certify 168089 3 [p2, p2, p2, p21011] rfl
private def p586837 := certify 586837 7 [p2, p2, p3, p3, p16301] rfl
private def p696061 := certify 696061 2 [p2, p2, p3, p3, p3, p5, p1289] rfl
private def p33449707 := certify 33449707 3 [p2, p3, p3, p3, p79, p7841] rfl
private def p66899401 := certify 66899401 11 [p2, p2, p2, p3, p5, p5, p43, p2593] rfl
private def p66899407 := certify 66899407 5 [p2, p3, p7, p7, p7, p32507] rfl
private def p66899419 := certify 66899419 2 [p2, p3, p19, p586837] rfl
private def p66899423 := certify 66899423 5 [p2, p199, p168089] rfl
private def p12946734601 := certify 12946734601 7 [p2, p2, p2, p3, p5, p5, p31, p696061] rfl
private def p22174976011 := certify 22174976011 10 [p2, p3, p5, p11, p197, p347, p983] rfl
private def p4475530790750489 := certify 4475530790750489 3
    [p2, p2, p2, p7, p6173, p12946734601] rfl
private def p4475531058348109 := certify 4475531058348109 2
    [p2, p2, p3, p11, p11, p139, p22174976011] rfl
private def p4475531593543397 := certify 4475531593543397 2 [p2, p2, p33449707, p33449707] rfl
private def p4475532396336401 := certify 4475532396336401 6
    [p2, p2, p2, p2, p5, p5, p7, p7, p17, p17, p28109, p28109] rfl

theorem prime (h : p ∈ points) : GPrime p := by
  simp only [points,List.mem_cons,List.not_mem_nil,or_false] at h
  rcases h with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
  · exact .inr (.inl ⟨by decide,p66899407.certified,by decide⟩)
  · exact .inl ⟨by decide,by decide,p4475530790750489.certified⟩
  · exact .inl ⟨by decide,by decide,p4475530790750489.certified⟩
  · exact .inl ⟨by decide,by decide,p4475531058348109.certified⟩
  · exact .inl ⟨by decide,by decide,p4475531058348109.certified⟩
  · exact .inl ⟨by decide,by decide,p4475531593543397.certified⟩
  · exact .inl ⟨by decide,by decide,p4475531593543397.certified⟩
  · exact .inr (.inl ⟨by decide,p66899419.certified,by decide⟩)
  · exact .inl ⟨by decide,by decide,p4475532396336401.certified⟩
  · exact .inl ⟨by decide,by decide,p4475532396336401.certified⟩
  · exact .inr (.inl ⟨by decide,p66899423.certified,by decide⟩)

/-! ## Check every possible landing in the full plane

At distance at most six from any listed point the first coordinate
lies between −11 and 11, the second between 66,899,401 and 66,899,429.
The eleven closed disks occupy 415 of the 667 lattice sites in this box.
-/

private def point (i : Nat) : Point :=
  (((i%23 : Nat) : Int)-11,66899401 + ((i/23 : Nat) : Int))

private def box : List Point := (List.range 667).map point

private def near (z : Point) : Bool := points.any fun u => decide (distSq u z ≤ 36)

def sites : List Point := box.filter near

private theorem centers : ∀ z ∈ points,
    -5 ≤ z.1 ∧ z.1 ≤ 5 ∧ 66899407 ≤ z.2 ∧ z.2 ≤ 66899423 := by decide +kernel

theorem mem_sites : q ∈ sites ↔ ∃ p ∈ points, distSq p q ≤ 36 := by
  simp only [sites,List.mem_filter,near,List.any_eq_true,decide_eq_true_eq]
  refine ⟨And.right,fun h => ⟨?_,h⟩⟩
  obtain ⟨p,hp,distance⟩ := h
  have := centers _ hp
  have := bounds_of_distSq (C := 6) (by decide) (by decide) distance
  let x := (q.1 + 11).toNat
  let y := (q.2 - 66899401).toNat
  have hx : x < 23 := by unfold x; omega
  have hy : y < 29 := by unfold y; omega
  refine List.mem_map.mpr ⟨x + 23*y,List.mem_range.mpr (by omega),?_⟩
  unfold point x y
  apply Prod.ext <;> dsimp <;> omega

theorem distinct : sites.Nodup := by
  unfold sites box List.Nodup
  apply List.Pairwise.filter
  apply List.pairwise_map.mpr
  apply List.pairwise_lt_range.imp
  intro i j lt eq
  have hx := congrArg Prod.fst eq
  have hy := congrArg Prod.snd eq
  simp only [point] at hx hy
  omega

theorem size : sites.length = 415 := by decide +kernel

/-- The axis requires a prime coordinate congruent to 3 modulo 4.
    Off the axis use the norm. A Fermat failure rules out primality. -/
private def screen (z : Point) : Bool :=
  let n := if z.1 = 0 then z.2.natAbs else (normSq z).toNat
  decide (z.1 ≠ 0 ∨ n%4 = 3) && decide (n%2 ≠ 0) && decide (residue 64 n 2 (n-1) = 1)

private theorem survivors : (box.filter screen).filter near = points := by decide +kernel

private theorem keeps (mem : p ∈ sites) (gp : GPrime p) : screen p = true := by
  obtain ⟨z,h,distance⟩ := mem_sites.mp mem
  have := centers _ h
  have := bounds_of_distSq (C := 6) (by decide) (by decide) distance
  have test {n : Nat} (pn : IsPrime n) (lo : 2 < n) (hi : n < 2^64) :
      n%2 ≠ 0 ∧ residue 64 n 2 (n-1) = 1 := by
    have unit : ¬ n ∣ 2 := fun d => by have := Nat.le_of_dvd (by decide : 0 < 2) d; omega
    exact ⟨fun eq => by have := pn.2 2 (Nat.dvd_of_mod_eq_zero eq); omega,
      Overgraph.fermat_residue pn unit (by omega)⟩
  rcases gp with ⟨off,_,pn⟩ | ⟨axis,pn,three⟩ | ⟨zero,_,_⟩
  · have low : 0 + 66899401^2 ≤ normSq p :=
      Int.add_le_add (sq_nonneg _) (sq_mono (by decide) (by omega))
    have high : normSq p ≤ 11^2 + 66899429^2 :=
      Int.add_le_add (sq_le_of_abs_bound (by omega)) (sq_mono (by omega) (by omega))
    obtain ⟨odd,one⟩ := test pn (by omega) (by omega)
    simp [screen,off,odd,one]
  · obtain ⟨odd,one⟩ := test pn (by omega) (by omega)
    simp [screen,axis,three,odd,one]
  · omega

theorem landings (mem : p ∈ sites) : GPrime p ↔ p ∈ points := by
  refine ⟨fun hp => ?_,prime⟩
  have test := keeps mem hp
  obtain ⟨inBox,close⟩ := List.mem_filter.mp mem
  rw [← survivors]
  exact List.mem_filter.mpr ⟨List.mem_filter.mpr ⟨inBox,test⟩,close⟩

theorem closed (mem : p ∈ points) (jump : Edge GPrime 36 p q) : q ∈ points :=
  (landings (mem_sites.mpr ⟨p,mem,jump.2.2.2⟩)).mp jump.2.1

/-! ## Walks from the hole

Six jumps connect the seven sites in the octant. Reflecting those
walks across the imaginary axis gives the other four destinations.
-/

private theorem oct_prime (h : p ∈ folded) : Oct GPrime p := by
  obtain ⟨mem,nonneg⟩ := List.mem_filter.mp h
  have := centers _ mem
  exact ⟨prime mem,of_decide_eq_true nonneg,by omega⟩

theorem distance : distSq hole above = 16 := by decide

theorem jump : Edge (Oct GPrime) 36 hole above :=
  ⟨oct_prime (by decide),oct_prime (by decide),by decide,by decide⟩

private theorem extend (walk : Reach (Edge (Oct GPrime) 36) hole p) (q : Point)
    (ok : p ∈ folded ∧ q ∈ folded ∧ p ≠ q ∧ distSq p q ≤ 36) :
    Reach (Edge (Oct GPrime) 36) hole q :=
  walk.step ⟨oct_prime ok.1,oct_prime ok.2.1,ok.2.2⟩

theorem oct_walk (h : p ∈ folded) : Reach (Edge (Oct GPrime) 36) hole p := by
  have root : Reach (Edge (Oct GPrime) 36) hole hole := .refl
  have a := extend root (1,66899414) (by decide)
  have b := extend a (3,66899410) (by decide)
  rw [show folded = [(0,66899407),(5,66899408),(3,66899410),(1,66899414),
    hole,(1,66899420),above] by decide] at h
  simp only [List.mem_cons,List.not_mem_nil,or_false] at h
  rcases h with rfl | rfl | rfl | rfl | rfl | rfl | rfl
  · exact extend b _ (by decide)
  · exact extend b _ (by decide)
  · exact b
  · exact a
  · exact root
  · exact extend root _ (by decide)
  · exact Reach.single jump

private theorem plane (e : Edge (Oct GPrime) 36 p q) : Edge GPrime 36 p q :=
  ⟨e.1.1,e.2.1.1,e.2.2⟩

theorem axis_jump : Edge GPrime 36 hole above := plane jump

/-- Every possible jump from a listed prime is accounted for here. -/
def neighbors (p : Point) : List Point :=
  points.filter fun q => decide (p ≠ q ∧ distSq p q ≤ 36)

def octNeighbors (p : Point) : List Point :=
  (neighbors p).filter fun q => decide (0 ≤ q.1)

theorem mem_neighbors (h : p ∈ points) : q ∈ neighbors p ↔ Edge GPrime 36 p q := by
  rw [neighbors,List.mem_filter,decide_eq_true_eq]
  exact ⟨fun a => ⟨prime h,prime a.1,a.2⟩,fun e => ⟨closed h e,e.2.2⟩⟩

theorem mem_octNeighbors (h : p ∈ folded) : q ∈ octNeighbors p ↔ Edge (Oct GPrime) 36 p q := by
  have hp := (List.mem_filter.mp h).1
  rw [octNeighbors,List.mem_filter,mem_neighbors hp]
  exact ⟨fun a => ⟨oct_prime h,oct_prime (List.mem_filter.mpr ⟨closed hp a.1,a.2⟩),a.1.2.2⟩,
    fun e => ⟨plane e,decide_eq_true e.2.1.2.1⟩⟩

theorem hole_neighbors :
    neighbors hole = [(-1,66899414),(1,66899414),(-1,66899420),(1,66899420),above] ∧
    octNeighbors hole = [(1,66899414),(1,66899420),above] := by decide +kernel

theorem walk (h : p ∈ points) : Reach (Edge GPrime 36) hole p := by
  have path {u : Point} (hu : u ∈ folded) : Reach (Edge GPrime 36) hole u :=
    (oct_walk hu).mono fun _ _ => plane
  by_cases nonneg : 0 ≤ p.1
  · exact path (List.mem_filter.mpr ⟨h,decide_eq_true nonneg⟩)
  have reflected : ∀ z ∈ points, z.1 < 0 → mirror z ∈ folded := by decide +kernel
  have route := mirror_path (path (reflected _ h (by omega)))
  rwa [show mirror hole = hole by decide,mirror_twice] at route

theorem component (h : p ∈ points) : Reach (Edge GPrime 36) p q ↔ q ∈ points := by
  constructor
  · intro path
    induction path with
    | refl => exact h
    | step _ e ih => exact closed ih e
  · exact fun mem => ((walk h).symm (edge_symm _ _)).trans (walk mem)

theorem folded_component (h : p ∈ folded) :
    Reach (Edge (Oct GPrime) 36) p q ↔ q ∈ folded := by
  constructor
  · intro path
    induction path with
    | refl => exact h
    | step _ e ih =>
      exact List.mem_filter.mpr
        ⟨closed (List.mem_filter.mp ih).1 (plane e),decide_eq_true e.2.1.2.1⟩
  · exact fun mem => ((oct_walk h).symm (edge_symm _ _)).trans (oct_walk mem)

/-- Six lattice units below the lowest prime we find an
    ordinary prime times i. Its residue class matters on the axis. -/
theorem axial_exception : IsPrime 66899401 ∧ 66899401%4 = 1 ∧
    (0,66899401) ∈ sites ∧ ¬ GPrime (0,66899401) := by
  have h : (0,66899401) ∈ sites := mem_sites.mpr ⟨(0,66899407),by decide,by decide⟩
  exact ⟨p66899401.certified,by decide,h,fun gp => (by decide : (0,66899401) ∉ points)
    ((landings h).mp gp)⟩

/-! ## The impala and the drawing

The component cannot be entered from the starting prime, even with
unlimited room to detour. In the folded graph a cut containing the
upper prime must still contain the hole. These are separate facts.
-/

theorem unreachable (h : p ∈ points) : ¬ Reach (Edge GPrime 36) seed p :=
  fun path => (by decide : seed ∉ points) ((component h).mp (path.symm (edge_symm _ _)))

theorem no_hole : ¬ Reach (Edge GPrime 36) (40589,66869520) (0,66899419) :=
  unreachable (by decide)

variable {C : Point → Prop}

theorem not_cut (kept : C above) (missing : ¬ C hole) : ¬ Cut C :=
  fun cut => missing (cut.closed _ _ kept (edge_symm _ _ _ _ jump))

/-- No assumptions on the construction or decoding of the drawing. -/
theorem drawing_fails {g : IslandCheck.Drawing} (kept : IslandCheck.inside g above = true)
    (missing : IslandCheck.inside g hole = false) : IslandCheck.check g = false := by
  cases h : IslandCheck.check g with
  | false => rfl
  | true =>
    have bad := not_cut (IslandCheck.inside_iff.mp kept)
      (fun inside => Bool.false_ne_true (missing.symm.trans (IslandCheck.inside_iff.mpr inside)))
    exact False.elim (bad (Outline.cut (IslandCheck.sound h)))

/-- Removing the entire eleven-point component preserves closure. -/
theorem remove_component (cut : Cut C) : Cut (fun z => C z ∧ z ∉ points) := by
  refine ⟨⟨cut.inside,by decide⟩,fun h => cut.outside h.1,?_⟩
  intro p q prior e
  exact ⟨cut.closed _ _ prior.1 e,fun h => prior.2 (closed h (edge_symm _ _ _ _ (plane e)))⟩

/-- Removing just the hole keeps the folded image of every reachable
    prime and still excludes 1+i. It breaks the all-jumps check. -/
theorem puncture (cut : Cut C) (kept : C above) :
    let D := fun z => C z ∧ z ≠ hole
    (∀ p, Reach (Edge GPrime 36) seed p → D (fold p)) ∧ ¬ D (1,1) ∧ ¬ Cut D := by
  refine ⟨?_,fun h => cut.outside h.1,not_cut ⟨kept,by decide⟩ (fun h => h.2 rfl)⟩
  intro p path
  have mem := (remove_component cut).contains (folded_path path)
  exact ⟨mem.1,fun eq => mem.2 (eq.symm ▸ (by decide : hole ∈ points))⟩

/-! ## What changes if the entire component switches sides?

An edge crosses a boundary exactly when its endpoints lie on
opposite sides. Flipping both answers or neither leaves this test
unchanged, even for an arbitrary set C.
-/

def Toggle {α : Type} (C S : α → Prop) (z : α) := ¬ (C z ↔ S z)

theorem toggle_boundary {α : Type} {U S : α → Prop} {a b : α} (same : S a ↔ S b) :
    (Toggle U S a ↔ Toggle U S b) ↔ (U a ↔ U b) := by
  unfold Toggle
  grind

theorem toggle_edge (e : Edge GPrime 36 p q) :
    (Toggle C (fun z => z ∈ points) p ↔ Toggle C (fun z => z ∈ points) q) ↔ (C p ↔ C q) :=
  toggle_boundary ⟨fun h => closed h e,fun h => closed h (edge_symm _ _ _ _ e)⟩

theorem toggle_cut {S : Point → Prop} (cut : Cut C)
    (start : ¬ S seed) (target : ¬ S (1,1))
    (isolated : ∀ p q, S p → Edge (Oct GPrime) 36 p q → S q) : Cut (Toggle C S) := by
  refine ⟨by simp [Toggle,cut.inside,start],by simp [Toggle,cut.outside,target],?_⟩
  intro p q h e
  have back := edge_symm _ _ _ _ e
  have same : S p ↔ S q := ⟨fun a => isolated p q a e,fun b => isolated q p b back⟩
  have sides : C p ↔ C q := ⟨fun a => cut.closed p q a e,fun b => cut.closed q p b back⟩
  exact ((toggle_boundary same).mpr sides).mp h

theorem toggle_component (cut : Cut C) : Cut (Toggle C (fun z => z ∈ points)) :=
  toggle_cut cut (by decide) (by decide) fun _ _ h e => closed h (plane e)

end TileOp.Puncture
