import TileOp.Bands
import TileOp.Theorem

/-!
# The detour to 1 + 16i (§7.3)

Take K = 4 and stop at radius 16. The target has norm 257.
Reaching it needs a disk of squared radius at least 373.
One unmarked class on the old cut makes the return journey possible.

The small graphs below contain the mathematical Gaussian primes, tested
by trial division. They do not use the production sieve near zero.
-/

namespace TileOp.BandExample

open Radial Bands Frontier

private instance (p : Point) : Decidable (GPrime p) := by
  letI := Annulus.trialPrime
  unfold GPrime Gaussian
  infer_instance

private instance (p : Point) : Decidable (Oct GPrime p) := by
  unfold Oct
  infer_instance

private instance (p : Point) : Decidable (world (Oct GPrime) p) := by
  unfold world zero
  infer_instance

abbrev target : Point := (1,16)
abbrev start : Point := (8,13)

def seam := source (Oct GPrime) 4 4 256

def incoming (M : Int) := band (world (Oct GPrime)) 256 M

def reached (h : Handoff) (M : Int) (q : Point) :=
  marked (link h (incoming M) 4) h.bit q

variable {M K : Int} {x y : Point}

/-! ## Two finite checks -/

private def test (K : Int) (xs : List Point) (pass : Point → Point → Bool) :=
  xs.all fun p => (Boundary.moves 2 K).all fun d => pass p (Boundary.move p d)

private theorem checked {xs : List Point} {pass : Point → Point → Bool}
    (small : K < 9) (ok : test K xs pass = true) (here : x ∈ xs)
    (near : distSq y x ≤ K) : pass x y = true := by
  let d : Point := (y.1 - x.1,y.2 - x.2)
  have mem : d ∈ Boundary.moves 2 K := (Boundary.mem_moves_iff small d).mpr near
  have back : Boundary.move x d = y := by
    apply Prod.ext <;> dsimp [Boundary.move,d] <;> omega
  have result := List.all_eq_true.mp (List.all_eq_true.mp ok x here) d mem
  rwa [back] at result

private def leg (K M : Int) (p q : Point) : Bool :=
  decide ((q = (0,0) ∨ (Oct GPrime q ∧ normSq q ≤ M)) ∧ p ≠ q ∧ distSq p q ≤ K)

private def walk (K M : Int) (p : Point) : List Point → Bool
  | [] => true
  | q :: qs => leg K M p q && walk K M q qs

private theorem path {xs : List Point} (ok : walk K M x xs = true)
    (here : world (disk (Oct GPrime) M) x) :
    Reach (Edge (world (disk (Oct GPrime) M)) K) x (xs.getLastD x) := by
  induction xs generalizing x with
  | nil => exact .refl
  | cons y ys ih =>
    obtain ⟨first,rest⟩ := Bool.and_eq_true _ _ |>.mp ok
    obtain ⟨next,step⟩ := of_decide_eq_true first
    have edge : Edge (world (disk (Oct GPrime) M)) K x y := ⟨here,next,step⟩
    have eq : (y :: ys).getLastD x = ys.getLastD y := by cases ys <;> rfl
    rw [eq]
    exact (Reach.single edge).trans (ih rest next)

/-! ## A route and a lower bound -/

def before : List Point :=
  [(1,1),(1,2),(2,3),(2,5),(4,5),(5,6),(5,8),(7,8),(7,10),(7,12),start]

def after : List Point :=
  [(9,14),(9,16),(8,17),(7,18),(5,18),(5,16),(4,15),(2,15),target]

theorem first : OriginReach (disk (Oct GPrime) 256) 4 start :=
  path (xs := before) (by decide +kernel) (.inl rfl)

theorem route : OriginReach (disk (Oct GPrime) 373) 4 target :=
  path (xs := before ++ after) (by decide +kernel) (.inl rfl)

/-- These eight points have just two exits in the entire octant.
    Both lead out through 5 + 18i. -/
def room : List Point :=
  [(2,13),(1,14),target,(2,17),(2,15),(4,15),(5,16),(5,18)]

private def doorway (p q : Point) : Bool :=
  decide (world (Oct GPrime) q →
    q ∈ room ∨ p = (5,18) ∧ (q = (7,18) ∨ q = (6,19)))

private theorem exits : test 4 room doorway = true := by decide +kernel

theorem door (member : x ∈ room) (edge : Edge (world (Oct GPrime)) 4 x y) :
    y ∈ room ∨ x = (5,18) ∧ (y = (7,18) ∨ y = (6,19)) := by
  have pass := checked (by decide) exits member
    (y := y) (by rw [distSq_symm]; exact edge.2.2.2)
  exact of_decide_eq_true pass edge.2.1

/-- Both possible exits really are edges. -/
theorem exits_exist :
    Edge (world (Oct GPrime)) 4 (5,18) (7,18) ∧ normSq (7,18) = 373 ∧
    Edge (world (Oct GPrime)) 4 (5,18) (6,19) ∧ normSq (6,19) = 397 := by
  unfold Edge
  decide +kernel

/-- The exact octant component just before the first exit opens.
    The eight points in the list are in walking order. -/
theorem eight (p : Point) :
    Reach (Edge (disk (Oct GPrime) 372) 4) target p ↔ p ∈ room := by
  constructor
  · intro h
    induction h with
    | refl => decide
    | step _ e ih =>
      have hit := door ih ⟨.inr e.1.1,.inr e.2.1.1,e.2.2⟩
      have cap := e.2.1.2
      rcases hit with inside | ⟨_,rfl | rfl⟩
      · exact inside
      · exact False.elim ((show ¬ normSq (7,18) ≤ 372 by decide) cap)
      · exact False.elim ((show ¬ normSq (6,19) ≤ 372 by decide) cap)
  · let R := Reach (Edge (disk (Oct GPrime) 372) 4) target
    have a : R (1,14) := Reach.single (by unfold Edge disk; decide +kernel)
    have b : R (2,13) := Reach.step a (by unfold Edge disk; decide +kernel)
    have c : R (2,17) := Reach.single (by unfold Edge disk; decide +kernel)
    have d : R (2,15) := Reach.step c (by unfold Edge disk; decide +kernel)
    have e : R (4,15) := Reach.step d (by unfold Edge disk; decide +kernel)
    have f : R (5,16) := Reach.step e (by unfold Edge disk; decide +kernel)
    have g : R (5,18) := Reach.step f (by unfold Edge disk; decide +kernel)
    simp only [room,List.mem_cons,List.not_mem_nil,or_false]
    rintro (rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl)
    exact b
    exact a
    exact .refl
    exact c
    exact d
    exact e
    exact f
    exact g

private theorem backwards {E : Point → Point → Prop} {xs : List Point}
    (p : Reach E x y) (dest : y ∈ xs) (closed : ∀ a b, E a b → b ∈ xs → a ∈ xs) :
    x ∈ xs := by
  induction p with
  | refl => exact dest
  | step _ edge ih => exact ih (closed _ _ edge dest)

/-- Even if more sites are removed from the octant, a journey
    from the origin into the room must use one of the two doors. -/
theorem necessary {V : Point → Prop} (valid : ∀ p, V p → Oct GPrime p)
    (visit : OriginReach V 4 x) (member : x ∈ room) :
    V (7,18) ∨ V (6,19) := by
  by_cases possible : V (7,18) ∨ V (6,19)
  · exact possible
  apply False.elim
  apply (show (0,0) ∉ room by decide)
  apply backwards visit member
  rintro a b ⟨ha,hb,ne,jump⟩ inside
  have incl (p : Point) (h : world V p) : world (Oct GPrime) p :=
    h.imp_right (valid p)
  have e := edge_symm _ _ _ _ (show Edge (world (Oct GPrime)) 4 a b from
    ⟨incl a ha,incl b hb,ne,jump⟩)
  rcases door inside e with safe | ⟨_,rfl | rfl⟩
  · exact safe
  · exact False.elim (possible (.inl (ha.resolve_left (by decide))))
  · exact False.elim (possible (.inr (ha.resolve_left (by decide))))

theorem lower (hit : OriginReach (disk (Oct GPrime) M) 4 x) (mem : x ∈ room) :
    373 ≤ M := by
  rcases necessary (fun _ h => h.1) hit mem with entry | entry
  · exact entry.2
  · exact Int.le_trans (by decide : 373 ≤ normSq (6,19)) entry.2

private theorem enlarge {U V : Point → Prop} (inc : ∀ p, U p → V p)
    (h : OriginReach U K x) : OriginReach V K x :=
  h.mono fun _ _ e => ⟨e.1.imp_right (inc _),e.2.1.imp_right (inc _),e.2.2⟩

theorem threshold (M : Int) :
    OriginReach (disk (Oct GPrime) M) 4 target ↔ 373 ≤ M := by
  refine ⟨fun h => lower h (by decide),fun le => ?_⟩
  exact enlarge (fun _ h => ⟨h.1,Int.le_trans h.2 le⟩) route

/-- The same sharp threshold in the whole plane. Folding keeps
    the disk bound and cannot increase the size of any jump. -/
theorem plane (M : Int) : OriginReach (disk GPrime M) 4 target ↔ 373 ≤ M := by
  rw [← threshold M]
  refine ⟨?_,enlarge (fun _ h => ⟨h.1.1,h.2⟩)⟩
  have inside (p : Point) (h : world (disk GPrime M) p) :
      world (disk (Oct GPrime) M) (fold p) := by
    rcases h with rfl | ⟨hp,le⟩
    · exact .inl rfl
    · exact .inr ⟨⟨(gprime_fold _).mpr hp,fold_octant _⟩,by rwa [normSq_fold]⟩
  intro h
  change Reach (Edge (world (disk (Oct GPrime) M)) 4) (fold (0,0)) (fold target)
  apply h.map fold
  intro a b e
  by_cases eq : fold a = fold b
  · rw [eq]
    exact .refl
  · exact Reach.single ⟨inside a e.1,inside b e.2.1,eq,
      Int.le_trans (fold_nonexpansive a b) e.2.2.2⟩

/-! ## The complete handoff at radius 16 -/

def contacts : List Point := [(1,14),(2,15),(4,15),start]

private def sites :=
  ((List.range 17).flatMap fun (a : Nat) =>
    (List.range 17).map fun (b : Nat) => ((a : Int),(b : Int))).filter fun p =>
      decide (196 ≤ normSq p ∧ normSq p ≤ 256) && decide (Oct GPrime p)

private theorem enumerated : sites = contacts := by decide +kernel

theorem contact_iff (p : Point) : seam.contact p ↔ p ∈ contacts := by
  have guard16 : guard 4 256 p ↔ 196 ≤ normSq p :=
    (guard_iff (r := 16) (c := 2) (by decide) (by decide) p).trans
      (or_iff_right (by decide))
  change (disk (world (Oct GPrime)) 256 p ∧ guard 4 256 p) ↔ _
  rw [guard16,← enumerated,sites,List.mem_filter,Bool.and_eq_true,
    decide_eq_true_eq,decide_eq_true_eq]
  constructor
  · rintro ⟨⟨rfl | prime,hi⟩,lo⟩
    · exact False.elim ((by decide : ¬ 196 ≤ normSq (0,0)) lo)
    refine ⟨List.mem_flatMap.mpr ?_,⟨lo,hi⟩,prime⟩
    obtain ⟨_,nonneg,order⟩ := prime
    have bound := abs_bound_of_sq_le (u := p.2) (v := 16) (by decide) (by
      have h := sq_nonneg p.1
      unfold normSq at hi
      omega)
    refine ⟨p.1.toNat,List.mem_range.mpr (by omega),List.mem_map.mpr ?_⟩
    exact ⟨p.2.toNat,List.mem_range.mpr (by omega),by apply Prod.ext <;> dsimp <;> omega⟩
  · exact fun h => ⟨⟨.inr h.2.2,h.2.1.2⟩,h.2.1.1⟩

theorem bit_iff (p : Point) : seam.bit p ↔ p = start := by
  have read := origin_bit (P := Oct GPrime) (K := 4) (W := 4) (N := 256) (x := p)
    (by decide)
  constructor
  · intro hit
    obtain ⟨kept,path⟩ := read.mp hit
    have h := (contact_iff p).mp kept
    simp only [contacts,List.mem_cons,List.not_mem_nil,or_false] at h
    rcases h with rfl | rfl | rfl | rfl
    · have := lower path (by decide)
      omega
    · have := lower path (by decide)
      omega
    · have := lower path (by decide)
      omega
    · rfl
  · rintro rfl
    exact read.mpr ⟨(contact_iff _).mpr (by decide),first⟩

private theorem hub (h : x ∈ contacts) (diff : x ≠ start) :
    Reach (Edge (disk (world (Oct GPrime)) 256) 4) x (2,15) := by
  simp only [contacts,List.mem_cons,List.not_mem_nil,or_false] at h
  rcases h with rfl | rfl | rfl | rfl
  · exact Reach.single (by unfold Edge disk; decide +kernel)
  · exact .refl
  · exact Reach.single (by unfold Edge disk; decide +kernel)
  · contradiction

/-- Precisely two classes. One marked singleton and one neutral triple. -/
theorem partition (x y : Point) :
    seam.same x y ↔ x ∈ contacts ∧ y ∈ contacts ∧ (x = start ↔ y = start) := by
  have send {a b : Point} (kept : seam.contact b)
      (leg : Reach (Edge (disk (world (Oct GPrime)) 256) 4) a b) (eq : a = start) :
      b = start := by
    obtain ⟨_,p,src,way⟩ := (bit_iff a).mpr eq
    exact (bit_iff b).mp ⟨kept,p,src,way.trans leg⟩
  constructor
  · rintro ⟨hx,hy,p⟩
    exact ⟨(contact_iff _).mp hx,(contact_iff _).mp hy,send hy p,
      send hx (p.symm (edge_symm _ _))⟩
  · rintro ⟨hx,hy,iff⟩
    refine ⟨(contact_iff _).mpr hx,(contact_iff _).mpr hy,?_⟩
    by_cases eq : x = start
    · rw [iff.mp eq,eq]
      exact .refl
    · exact (hub hx eq).trans ((hub hy (mt iff.mpr eq)).symm (edge_symm _ _))

theorem admitted (h : 257 ≤ M) : incoming M target :=
  ⟨⟨.inr (by decide +kernel),h⟩,by decide⟩

theorem correct (h : 257 ≤ M) : reached seam M target ↔ 373 ≤ M :=
  (origin (by decide) (show 256 ≤ M by omega) (by decide) (.inr (admitted h))).trans
    (threshold M)

/-! ## Two ways to go wrong at exactly the same cut -/

def reseed : Handoff := { seam with bit := seam.contact }

def dropNeutral : Handoff :=
  ⟨seam.bit,fun x y => seam.bit x ∧ seam.bit y ∧ seam.same x y,seam.bit⟩

def forgetLinks : Handoff :=
  ⟨seam.contact,fun x y => seam.contact x ∧ x = y,seam.bit⟩

/-- The incorrect re-seeding has an immediate one-jump witness,
    from 1 + 14i to 1 + 16i. -/
theorem too_early (h : 257 ≤ M) : reached reseed M target := by
  have keep : seam.contact (1,14) := (contact_iff _).mpr (by decide)
  have new := admitted h
  exact ⟨(1,14),keep,Reach.single
    (.inr ⟨⟨.inl keep,.inr new,by decide,by decide⟩,.inr new⟩)⟩

/-- With no old links, the only possible predecessors of these
    four points via new edges are again among the four. -/
private def pocket : List Point := [(1,14),(2,15),target,(2,17)]

private def no_entry (p q : Point) : Bool :=
  decide (world (Oct GPrime) q → 256 < normSq p ∨ 256 < normSq q → q ∈ pocket)

private theorem trapped : test 4 pocket no_entry = true := by decide +kernel

private theorem miss {h : Handoff} (legal : ∀ p, h.contact p → world (Oct GPrime) p)
    (bit : ∀ p, h.bit p → p = start) (single : ∀ a b, h.same a b → a = b) :
    ¬ reached h M target := by
  rintro ⟨s,hs,path⟩
  have inside : s ∈ pocket := by
    apply backwards path (by decide)
    rintro a b (old | ⟨⟨ha,_,_,step⟩,fresh⟩) hb
    · rwa [single a b old]
    · have pass := checked (by decide) trapped hb step
      apply of_decide_eq_true pass
      · exact ha.elim (legal a) fun v => v.1.1
      · exact fresh.symm.imp And.right And.right
  rw [bit s hs] at inside
  exact (show start ∉ pocket by decide) inside

/-- The whole future is allowed. A larger band cannot repair
    deletion of the neutral class at this cut. -/
theorem too_late (M : Int) : ¬ reached dropNeutral M target :=
  miss (fun _ h => h.1.1.1) (fun p => (bit_iff p).mp)
    (fun a b h => ((bit_iff a).mp h.1).trans ((bit_iff b).mp h.2.1).symm)

/-- Keeping all the points and marks but adding only the new
    edges also fails when the old partition has been erased. -/
theorem lost_links (M : Int) : ¬ reached forgetLinks M target :=
  miss (fun _ h => h.1.1) (fun p => (bit_iff p).mp) fun _ _ h => h.2

/-- On the left the disk ends at 19, on the right at 20.
    The target first fits just beyond 16. -/
theorem two_answers :
    (reached reseed 361 target ∧ ¬ reached seam 361 target) ∧
    (reached seam 400 target ∧ ¬ reached dropNeutral 400 target ∧
      ¬ reached forgetLinks 400 target) :=
  ⟨⟨too_early (by decide),mt (correct (by decide)).mp (by decide)⟩,
   ⟨(correct (by decide)).mpr (by decide),too_late _,lost_links _⟩⟩

/-! ## The mistake can persist even without an outer bound -/

private def island : List Point := [(4,5),(5,6),(5,4),(6,5)]

private def stay (_ q : Point) : Bool := decide (q = (0,0) ∨ GPrime q → q ∈ island)

private theorem closed : test 2 island stay = true := by decide +kernel

/-- The two octant primes and their reflections across the diagonal
    have no neighbour outside this list anywhere in the plane. -/
theorem island_closed (hx : x ∈ [(4,5),(5,6),(5,4),(6,5)]) (e : Edge GPrime 2 x y) :
    y ∈ [(4,5),(5,6),(5,4),(6,5)] := by
  have near := e.2.2.2
  rw [distSq_symm] at near
  exact of_decide_eq_true (checked (by decide) closed hx near) (.inr e.2.1)

theorem four (p : Point) :
    Reach (Edge GPrime 2) (5,6) p ↔ p ∈ [(4,5),(5,6),(5,4),(6,5)] := by
  constructor
  · intro h
    induction h with
    | refl => decide
    | step _ e ih => exact island_closed ih e
  · have left : Reach (Edge GPrime 2) (5,6) (4,5) :=
      Reach.single (by unfold Edge; decide +kernel)
    simp only [List.mem_cons,List.not_mem_nil,or_false]
    rintro (rfl | rfl | rfl | rfl)
    · exact left
    · exact .refl
    · exact left.step (by unfold Edge; decide +kernel)
    · exact Reach.single (by unfold Edge; decide +kernel)

theorem never : ¬ OriginReach GPrime 2 (5,6) := by
  intro p
  apply (show (0,0) ∉ island by decide)
  apply backwards p (by decide)
  intro u v e hv
  exact of_decide_eq_true (checked (by decide) closed hv e.2.2.2) e.1

/-- At radius 7 the origin mark reaches 7i. Re-seeding all contacts
    adds a spurious route from 4 + 5i to 5 + 6i. Even the true
    inner collar of the next band contains this unreachable target. -/
theorem false_origin :
    let h := source (Oct GPrime) 2 4 49
    let B := band (world (Oct GPrime)) 49 64
    h.bit (0,7) ∧ Inner (Oct GPrime) 2 7 8 (5,6) ∧
      marked (link h B 2) h.contact (5,6) ∧ ¬ marked (link h B 2) h.bit (5,6) ∧
      ¬ OriginReach GPrime 2 (5,6) := by
  let h := source (Oct GPrime) 2 4 49
  let B := band (world (Oct GPrime)) 49 64
  have old : h.contact (4,5) := ⟨⟨.inr (by decide +kernel),by decide⟩,by unfold Bands.guard; decide⟩
  have fresh : B (5,6) := ⟨⟨.inr (by decide +kernel),by decide⟩,by decide⟩
  have hop : link h B 2 (4,5) (5,6) :=
    .inr ⟨⟨.inl old,.inr fresh,by decide,by decide⟩,.inr fresh⟩
  refine ⟨(origin_bit (by decide)).mpr ⟨?_,?_⟩,?_,⟨_,old,Reach.single hop⟩,?_,never⟩
  · exact ⟨⟨.inr (by decide +kernel),by decide⟩,by unfold Bands.guard; decide⟩
  · exact path (xs := [(1,1),(1,2),(0,3),(1,4),(2,5),(1,6),(0,7)])
      (by decide +kernel) (.inl rfl)
  · unfold Inner Ring
    decide +kernel
  · intro hit
    have reached := (origin (by decide) (show 49 ≤ 64 by decide)
      (show 2 ≤ 4 by decide) (.inr fresh)).mp hit
    exact never (enlarge (fun _ hp => hp.1.1) reached)

/-! ## Rounding the guard down can change the answer -/

abbrev beyond : Point := (10,39)

private def trip : List Point :=
  [(1,1),(0,3),(2,5),(2,7),(4,9),(4,11),(2,13),(4,15),(5,16),(5,18),
   (3,20),(5,22),(5,24),(4,25),(2,27),(4,29),(6,31),(8,33),(8,35),(8,37),beyond]

theorem arrives : OriginReach (disk (Oct GPrime) 1681) 8 beyond :=
  path (xs := trip) (by decide +kernel) (.inl rfl)

private def last (_ q : Point) : Bool :=
  decide (world (Oct GPrime) q → normSq q ≤ 1681 → q ≠ beyond → q = (8,37))

private theorem unique : test 8 [beyond] last = true := by decide +kernel

/-- There is just one possible predecessor in the disk of radius 41.
    That predecessor lies strictly inside the circle of radius 38. -/
theorem only_predecessor (here : world (Oct GPrime) x) (inside : normSq x ≤ 1681)
    (diff : x ≠ beyond) (near : distSq x beyond ≤ 8) :
    x = (8,37) ∧ normSq x < 38^2 := by
  have eq := of_decide_eq_true (checked (by decide) unique List.mem_cons_self near)
    here inside diff
  exact ⟨eq,by rw [eq]; decide⟩

/-- K = 8. At radius 40 the least integer width giving the right
    answer about 10 + 39i in the next disk is exactly three. -/
theorem round_up (c : Int) (hc : 0 ≤ c) :
    let B := band (world (Oct GPrime)) 1600 1681
    let h := source (Oct GPrime) 8 (c^2) 1600
    marked (link h B 8) h.bit beyond ↔ 3 ≤ c := by
  let B := band (world (Oct GPrime)) 1600 1681
  let h := source (Oct GPrime) 8 (c^2) 1600
  have new : B beyond := ⟨⟨.inr (by decide +kernel),by decide⟩,by decide⟩
  have no : ¬ h.contact beyond := fun kept => Int.not_lt_of_ge kept.1.2 new.2
  constructor
  case mpr =>
    intro wide
    have bound := Int.le_trans (by decide : 8 ≤ (3 : Int)^2) (sq_mono (by decide) wide)
    exact (origin (by decide) (by decide) bound (.inr new)).mpr arrives
  rintro ⟨_,startBit,path⟩
  apply Int.le_of_not_gt
  intro narrow
  have bound := sq_mono hc (show c ≤ 2 by omega)
  cases path with
  | refl => exact no startBit.1
  | step _ e =>
    rcases e with old | ⟨⟨ha,_,diff,near⟩,_⟩
    · exact no old.2.1
    · rcases ha with kept | fresh
      · have nearCut := SqrtSumLE.mono kept.2 (normSq_nonneg _) (sq_nonneg c)
          (Int.le_refl _) (Int.le_refl _) bound
        have lo := (guard_iff (r := 40) (c := 2) (by decide) (by decide) _).mp nearCut
        have small := (only_predecessor kept.1.1 (Int.le_trans kept.1.2 (by decide))
          diff near).2
        omega
      · have small := (only_predecessor fresh.1.1 fresh.1.2 diff near).2
        exact Int.not_lt_of_ge (Int.le_trans (Int.le_of_lt small) (by decide)) fresh.2

end TileOp.BandExample
