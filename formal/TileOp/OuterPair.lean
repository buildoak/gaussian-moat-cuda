import TileOp.PackedPeak
import TileOp.Source34

/-!
# An outer mark eight lattice units to the right

Start at the reported endpoint E and move eight units to the right.
The new site A is a Gaussian prime in the outer collar. From A at
squared jump bound 34 we can jump to B, then only back to A.
Even a detour outside the annulus cannot get us to the origin.

We check the whole plane near the two points. The same disk test works
for the two small controls at the end of the file and for CarryPair.
-/

namespace TileOp.OuterPair

open Radial Lucas

set_option maxRecDepth 4096

variable {p q a b : Point} {K M : Int}

/-! ## Exhaustive neighborhoods through K = 40 -/

private def point (c : Point) (i : Nat) : Point :=
  (c.1 + ((i%13 : Nat) : Int) - 6,c.2 + ((i/13 : Nat) : Int) - 6)

def disk (c : Point) (K : Int) : List Point :=
  ((List.range 169).map (point c)).filter fun z => decide (distSq c z ≤ K)

def sites (a b : Point) (K : Int) : List Point :=
  disk a K ++ (disk b K).filter fun z => decide (K < distSq a z)

theorem mem_disk (cap : K ≤ 40) : q ∈ disk p K ↔ distSq p q ≤ K := by
  rw [disk,List.mem_filter,decide_eq_true_eq]
  refine ⟨And.right,fun d => ⟨?_,d⟩⟩
  have := bounds_of_distSq (C := 6) (by decide) (by omega) d
  let x := (q.1 - p.1 + 6).toNat
  let y := (q.2 - p.2 + 6).toNat
  have hx : x < 13 := by unfold x; omega
  have hy : y < 13 := by unfold y; omega
  refine List.mem_map.mpr ⟨x + 13*y,List.mem_range.mpr (by omega),?_⟩
  unfold point x y
  apply Prod.ext <;> dsimp <;> omega

theorem mem_sites (cap : K ≤ 40) :
    q ∈ sites a b K ↔ distSq a q ≤ K ∨ distSq b q ≤ K := by
  rw [sites,List.mem_append,List.mem_filter,mem_disk cap,mem_disk cap,decide_eq_true_eq]
  omega

private theorem disk_distinct (p : Point) (K : Int) : (disk p K).Nodup := by
  unfold disk List.Nodup
  apply List.Pairwise.filter
  apply List.pairwise_map.mpr
  apply List.pairwise_lt_range.imp
  intro i j lt eq
  have hx := congrArg Prod.fst eq
  have hy := congrArg Prod.snd eq
  simp only [point] at hx hy
  omega

theorem distinct (a b : Point) (cap : K ≤ 40) : (sites a b K).Nodup := by
  refine List.nodup_append.mpr ⟨disk_distinct _ _,List.Pairwise.filter _ (disk_distinct _ _),?_⟩
  intro z left w right same
  subst w
  have := (mem_disk cap).mp left
  have : K < distSq a z := of_decide_eq_true (List.mem_filter.mp right).2
  omega

/-- A convenient bound on the center. Every landing has positive
    imaginary part and both primality inputs fit in 64 bits. -/
abbrev Safe (p : Point) : Prop :=
  0 ≤ p.1 ∧ p.1 ≤ 25000000 ∧ 101 ≤ p.2 ∧ p.2 ≤ 25000000

def screen (z : Point) : Bool :=
  let n := if z.1 = 0 then z.2.natAbs else (normSq z).toNat
  decide (z.1 ≠ 0 ∨ n%4 = 3) && decide (n%2 ≠ 0) && decide (residue 64 n 2 (n-1) = 1)

/-- A survivor still needs a primality certificate. A failure is enough
    to rule out a jump. This implication covers the axis separately. -/
theorem keeps (safe : Safe p) (near : distSq p q ≤ 40) (gp : GPrime q) : screen q = true := by
  have := bounds_of_distSq (C := 6) (by decide) (by decide) near
  obtain ⟨_,_,_,_⟩ := safe
  have test {n : Nat} (pn : IsPrime n) (lo : 2 < n) (hi : n < 2^64) :
      n%2 ≠ 0 ∧ residue 64 n 2 (n-1) = 1 := by
    have unit : ¬ n ∣ 2 := fun d => by have := Nat.le_of_dvd (by decide : 0 < 2) d; omega
    exact ⟨fun eq => by have := pn.2 2 (Nat.dvd_of_mod_eq_zero eq); omega,
      Overgraph.fermat_residue pn unit (by omega)⟩
  rcases gp with ⟨off,_,pn⟩ | ⟨axis,pn,three⟩ | ⟨zero,_,_⟩
  · have low : 0 + 95^2 ≤ normSq q :=
      Int.add_le_add (sq_nonneg _) (sq_mono (by decide) (by omega))
    have high : normSq q ≤ 25000006^2 + 25000006^2 :=
      Int.add_le_add (sq_le_of_abs_bound (by omega)) (sq_mono (by omega) (by omega))
    obtain ⟨odd,one⟩ := test pn (by omega) (by omega)
    simp [screen,off,odd,one]
  · obtain ⟨odd,one⟩ := test pn (by omega) (by omega)
    simp [screen,axis,three,odd,one]
  · omega

theorem landing (safe : Safe p) (cap : M ≤ 40) (le : K ≤ M)
    (e : Edge GPrime K p q) : q ∈ (disk p M).filter screen :=
  List.mem_filter.mpr ⟨(mem_disk cap).mpr (Int.le_trans e.2.2.2 le),
    keeps safe (Int.le_trans e.2.2.2 (Int.le_trans le cap)) e.2.1⟩

abbrev Pair (a b p : Point) : Prop := p = a ∨ p = b

theorem pair_landing (ha : Safe a) (hb : Safe b) (cap : M ≤ 40) (le : K ≤ M)
    (mem : Pair a b p) (e : Edge GPrime K p q) : q ∈ (sites a b M).filter screen := by
  have d := Int.le_trans e.2.2.2 le
  rcases mem with rfl | rfl
  · exact List.mem_filter.mpr ⟨(mem_sites cap).mpr (.inl d),keeps ha (Int.le_trans d cap) e.2.1⟩
  · exact List.mem_filter.mpr ⟨(mem_sites cap).mpr (.inr d),keeps hb (Int.le_trans d cap) e.2.1⟩

/-! ## Two connected primes with no other neighbors -/

structure Two (a b : Point) (K : Int) : Prop where
  jump : Edge GPrime K a b
  closed : ∀ p q, Pair a b p → Edge GPrime K p q → Pair a b q

theorem Two.prime (h : Two a b K) (hp : Pair a b p) : GPrime p := by
  rcases hp with rfl | rfl
  · exact h.jump.1
  · exact h.jump.2.1

theorem Two.component (h : Two a b K) (hp : Pair a b p) :
    Reach (Edge GPrime K) p q ↔ Pair a b q := by
  constructor
  · intro path
    induction path with
    | refl => exact hp
    | step _ e ih => exact h.closed _ _ ih e
  · rintro (rfl | rfl) <;> rcases hp with rfl | rfl
    · exact .refl
    · exact Reach.single (edge_symm _ _ _ _ h.jump)
    · exact Reach.single h.jump
    · exact .refl

theorem Two.no_origin (h : Two a b K) (lo : 2 ≤ K) (far : ¬ Pair a b (1,1))
    (hp : Pair a b p) : ¬ OriginReach GPrime K p := by
  intro route
  have path := (origin_iff_seed lo (prime_nonzero (h.prime hp))).mp route
  exact far ((h.component hp).mp (path.symm (edge_symm _ _)))

theorem Two.no_source {r R : Int} (h : Two a b K)
    (far : ∀ z, Pair a b z → ¬ Inner (Oct GPrime) K r R z) (hp : Pair a b p) :
    ¬ Overgraph.Arrived (Oct GPrime) K r R p := by
  rintro ⟨_,z,inner,path⟩
  have route : Reach (Edge GPrime K) z p := path.mono fun _ _ e => ⟨e.1.1.1,e.2.1.1.1,e.2.2⟩
  exact far _ ((h.component hp).mp (route.symm (edge_symm _ _))) inner

/-! ## The pair beside E -/

abbrev E := PackedPeak.endpoint
def A : Point := (3587897,24023000)
def B : Point := (3587898,24022997)
def C : Point := (3587900,24022991)

theorem geometry :
    A = (E.1+8,E.2) ∧ B = (E.1+9,E.2-3) ∧ C = (E.1+11,E.2-9) ∧
    distSq A B = 10 ∧ distSq B C = 40 ∧ distSq A C = 90 ∧
    normSq A = 589977533882609 ∧ normSq B = 589977396920413 ∧
    normSq C = 589977122996081 := by decide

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
private def p41 := certify 41 6 [p2, p2, p2, p5] rfl
private def p43 := certify 43 3 [p2, p3, p7] rfl
private def p47 := certify 47 5 [p2, p23] rfl
private def p109 := certify 109 6 [p2, p2, p3, p3, p3] rfl
private def p131 := certify 131 2 [p2, p5, p13] rfl
private def p181 := certify 181 2 [p2, p2, p3, p3, p5] rfl
private def p257 := certify 257 3 [p2, p2, p2, p2, p2, p2, p2, p2] rfl
private def p271 := certify 271 6 [p2, p3, p3, p3, p5] rfl
private def p281 := certify 281 3 [p2, p2, p2, p5, p7] rfl
private def p421 := certify 421 2 [p2, p2, p3, p5, p7] rfl
private def p563 := certify 563 2 [p2, p281] rfl
private def p571 := certify 571 3 [p2, p3, p5, p19] rfl
private def p3527 := certify 3527 5 [p2, p41, p43] rfl
private def p4481 := certify 4481 3 [p2, p2, p2, p2, p2, p2, p2, p5, p7] rfl
private def p5711 := certify 5711 19 [p2, p5, p571] rfl
private def p117937 := certify 117937 5 [p2, p2, p2, p2, p3, p3, p3, p3, p7, p13] rfl
private def p322633 := certify 322633 5 [p2, p2, p2, p3, p3, p4481] rfl
private def p471749 := certify 471749 2 [p2, p2, p117937] rfl
private def p2962681 := certify 2962681 17 [p2, p2, p2, p3, p5, p7, p3527] rfl
private def p3773993 := certify 3773993 3 [p2, p2, p2, p471749] rfl
private def p28099501 := certify 28099501 2 [p2, p2, p3, p5, p5, p5, p11, p13, p131] rfl
private def p956531899 := certify 956531899 11 [p2, p3, p3, p7, p109, p257, p271] rfl
private def p7374714037451 := certify 7374714037451 2 [p2, p5, p5, p29, p181, p28099501] rfl
private def p589977122996081 := certify 589977122996081 3 [p2, p2, p2, p2, p5, p7374714037451] rfl
private def p589977396920413 := certify 589977396920413 2
    [p2, p2, p3, p3, p3, p5711, p956531899] rfl
private def p589977533882609 := certify 589977533882609 3
    [p2, p2, p2, p2, p17, p37, p47, p421, p2962681] rfl

theorem prime_A : GPrime A := .inl ⟨by decide,by decide,p589977533882609.certified⟩
theorem prime_B : GPrime B := .inl ⟨by decide,by decide,p589977396920413.certified⟩
theorem prime_C : GPrime C := .inl ⟨by decide,by decide,p589977122996081.certified⟩

theorem sizes :
    (sites A B 34).length = 146 ∧ (sites A B 36).length = 150 ∧
    (sites A B 40).length = 170 := by decide +kernel

theorem survivors : (sites A B 40).filter screen = [B,A,C] := by decide +kernel

/-- This is the unique way out at the first squared distance that works. -/
theorem exit_iff (cap : K ≤ 40) (hp : Pair A B p) (outside : ¬ Pair A B q) :
    Edge GPrime K p q ↔ K = 40 ∧ p = B ∧ q = C := by
  constructor
  · intro e
    have hit := pair_landing (by decide) (by decide) (by decide : (40:Int) ≤ 40) cap hp e
    rw [survivors] at hit
    simp only [List.mem_cons,List.not_mem_nil,or_false] at hit
    rcases hit with same | same | rfl
    · exact False.elim (outside (.inr same))
    · exact False.elim (outside (.inl same))
    have d := e.2.2.2
    rcases hp with rfl | rfl
    · rw [show distSq A C = 90 by decide] at d
      omega
    · rw [show distSq B C = 40 by decide] at d
      exact ⟨by omega,rfl,rfl⟩
  · rintro ⟨rfl,rfl,rfl⟩
    exact ⟨prime_B,prime_C,by decide,by decide⟩

theorem isolated (lo : 10 ≤ K) (cap : K ≤ 39) : Two A B K := by
  refine ⟨⟨prime_A,prime_B,by decide,Int.le_trans (by decide) lo⟩,?_⟩
  intro p q hp e
  by_cases mem : Pair A B q
  · exact mem
  · have := ((exit_iff (by omega) hp mem).mp e).1
    omega

theorem component (lo : 10 ≤ K) (cap : K ≤ 39) (hp : Pair A B p) :
    Reach (Edge GPrime K) p q ↔ Pair A B q :=
  (isolated lo cap).component hp

theorem no_origin (lo : 10 ≤ K) (cap : K ≤ 39) (hp : Pair A B p) :
    ¬ OriginReach GPrime K p :=
  (isolated lo cap).no_origin (by omega) (by decide) hp

/-! ## What the scan sees

All three primes E, A and B are owned by the same tile. Only A is an
outer mark. Its entire group is internal to the tile and has no port.
-/

open Source34 (shell)
open Source32.Census (Owns)

theorem site_A : shell.graph.point A := ⟨⟨prime_A,by decide,by decide⟩,by decide,by decide⟩
theorem site_B : shell.graph.point B := ⟨⟨prime_B,by decide,by decide⟩,by decide,by decide⟩

theorem collar : shell.outer A ∧ ¬ shell.outer B ∧ ¬ shell.outer E := by
  have out : ¬ SqrtSumLE (24289458^2) (normSq B) 34 := by decide
  exact ⟨⟨site_A,by decide⟩,fun h => out h.2,fun h => Source34.clearance.2.2 h.2⟩

theorem no_inner (hp : Pair A B p) : ¬ shell.inner p := by
  intro h
  have small := Source34.collar_iff.mp h.2
  rcases hp with rfl | rfl <;> contradiction

theorem no_source (hp : Pair A B p) : ¬ Source34.Source p :=
  (isolated (by decide : (10:Int) ≤ 34) (by decide)).no_source (fun _ => no_inner) hp

theorem unreachable_mark : shell.outer A ∧ ¬ Source34.Source A ∧ ¬ OriginReach GPrime 34 A :=
  ⟨collar.1,no_source (.inl rfl),no_origin (by decide) (by decide) (.inl rfl)⟩

theorem separated (hp : Pair A B p) : ¬ Reach (Edge GPrime 34) E p :=
  fun path => (by decide : ¬ Pair A B E)
    ((component (by decide) (by decide) hp).mp (path.symm (edge_symm _ _)))

def tile : shell.Tile :=
  ⟨14015,93839,3587889,24023000,Grid.ring_in_octant PackedPeak.endpoint_site,
    by unfold Grid.Band; decide,by unfold Grid.Band; decide⟩

theorem owners : Owns shell tile E ∧ Owns shell tile A ∧ Owns shell tile B := by
  unfold Owns
  decide

theorem margin : shell.C = 5 := Annulus.margin_eq (by decide) (by decide)

theorem no_strip (hp : Pair A B p) (f : Grid.Face) : ¬ shell.graph.strip tile f p := by
  change ¬ Grid.Strip 256 shell.C 14015 93839 f p.1.toNat p.2.toNat
  rw [margin]
  rcases hp with rfl | rfl <;> cases f <;>
    unfold Grid.Strip Grid.Halo Grid.WideBand Grid.Near <;> decide

/-- The pair remains a whole component of any induced region containing
    both members, in particular a tile halo or a face strip. -/
theorem Two.restrict (h : Two a b 34) (ha : shell.graph.point a) (hb : shell.graph.point b)
    {region : Point → Prop} (ra : region a) (rb : region b) :
    Reach (shell.graph.induced region) a p ↔ Pair a b p := by
  constructor
  · intro path
    apply (h.component (.inl rfl)).mp
    exact (shell.graph.global_walk path).mono fun _ _ e => ⟨e.1.1.1,e.2.1.1.1,e.2.2⟩
  · rintro (rfl | rfl)
    · exact .refl
    · exact Reach.single ⟨ra,rb,ha,hb,h.jump.2.2⟩

theorem halo : Reach (shell.graph.induced (shell.graph.halo tile)) A p ↔ Pair A B p :=
  (isolated (by decide) (by decide)).restrict site_A site_B
    (shell.valid.inside _ _ (Source32.Census.proper _ owners.2.1))
    (shell.valid.inside _ _ (Source32.Census.proper _ owners.2.2))

/-! ## Two small controls

At 563 i the two mirror jumps first appear at K = 34. At the prime
(632,1837) the full graph still has no jump even at K = 39.
-/

def axis : Point := (0,563)
def lone : Point := (632,1837)

theorem axis_site : Ring (Oct GPrime) 101 768 axis :=
  ⟨⟨.inr (.inl ⟨rfl,p563.certified,by decide⟩),by decide,by decide⟩,by decide,by decide⟩

theorem lone_site : Ring (Oct GPrime) 101 2048 lone :=
  ⟨⟨.inl ⟨by decide,by decide,p3773993.certified⟩,by decide,by decide⟩,by decide,by decide⟩

private theorem axis_test :
    (disk axis 40).filter screen = [axis,(-3,568),(3,568)] := by decide +kernel

theorem axis_neighbors (cap : K ≤ 40) :
    Edge GPrime K axis q ↔ 34 ≤ K ∧ (q = (-3,568) ∨ q = (3,568)) := by
  constructor
  · intro e
    have mem := landing (by decide) (by decide : (40:Int) ≤ 40) cap e
    rw [axis_test] at mem
    simp only [List.mem_cons,List.not_mem_nil,or_false] at mem
    have d := e.2.2.2
    rcases mem with rfl | rfl | rfl
    · exact False.elim (e.2.2.1 rfl)
    · exact ⟨Int.le_trans (by decide) d,.inl rfl⟩
    · exact ⟨Int.le_trans (by decide) d,.inr rfl⟩
  · rintro ⟨lo,rfl | rfl⟩
    · exact ⟨axis_site.1.1,.inl ⟨by decide,by decide,p322633.certified⟩,by decide,
        Int.le_trans (by decide) lo⟩
    · exact ⟨axis_site.1.1,.inl ⟨by decide,by decide,p322633.certified⟩,by decide,
        Int.le_trans (by decide) lo⟩

theorem folded_axis (cap : K ≤ 40) :
    Edge (Oct GPrime) K axis q ↔ 34 ≤ K ∧ q = (3,568) := by
  constructor
  · intro e
    obtain ⟨lo,hq⟩ := (axis_neighbors cap).mp ⟨e.1.1,e.2.1.1,e.2.2⟩
    refine ⟨lo,hq.resolve_left ?_⟩
    intro same
    have nonneg := e.2.1.2.1
    rw [same] at nonneg
    exact (by decide : ¬ (0:Int) ≤ -3) nonneg
  · rintro ⟨lo,rfl⟩
    have e := (axis_neighbors cap).mpr ⟨lo,.inr rfl⟩
    exact ⟨axis_site.1,⟨e.2.1,by decide,by decide⟩,e.2.2⟩

private theorem lone_test : (disk lone 39).filter screen = [lone] := by decide +kernel

theorem no_jump (cap : K ≤ 39) : ¬ Edge GPrime K lone q := by
  intro e
  have mem := landing (by decide) (by decide : (39:Int) ≤ 40) cap e
  rw [lone_test,List.mem_singleton] at mem
  exact e.2.2.1 mem.symm

private theorem singleton (none : ∀ q, ¬ Edge GPrime K p q) :
    Reach (Edge GPrime K) p q ↔ q = p := by
  constructor
  · intro path
    induction path with
    | refl => rfl
    | step _ e ih => exact False.elim (none _ (ih ▸ e))
  · rintro rfl
    exact .refl

theorem axis_isolated (cap : K ≤ 33) : Reach (Edge GPrime K) axis q ↔ q = axis :=
  singleton fun _ e => by have := ((axis_neighbors (by omega)).mp e).1; omega

theorem lone_isolated (cap : K ≤ 39) : Reach (Edge GPrime K) lone q ↔ q = lone :=
  singleton fun _ => no_jump cap

theorem lone_unreachable (lo : 2 ≤ K) (cap : K ≤ 39) : ¬ OriginReach GPrime K lone := by
  intro path
  have route := (origin_iff_seed lo (by decide)).mp path
  exact (by decide : (1,1) ≠ lone) ((lone_isolated cap).mp (route.symm (edge_symm _ _)))

end TileOp.OuterPair
