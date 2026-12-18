import TileOp.Bands
import TileOp.Theorem

/-!
# A first band which misses the only useful start (§7.3)

The first band owns radii 11 through 12. The next one ends at 19.
A jump can have length √2. Where does the global inner collar end?

The distinction here is between two ways of marking the *same*
coordinate graph. Both use the exact partition at the cut. Both
test the same global outer collar. The example uses trial division.
-/

namespace TileOp.ThinBand

open Radial Bands

/-- When can we safely introduce no marks in a band? It suffices
    that every global seed is either already admitted or still to
    come. The old disk owns N and the arriving band owns M.
    Apply this once per collar. N, M and W are squared lengths. -/
theorem no_new_marks {P seed : Point → Prop} {N M K W : Int}
    (le : N ≤ M) (width : 0 ≤ W) (wide : K ≤ W)
    (away : ∀ p, P p → seed p → normSq p ≤ N ∨ M < normSq p) :
    advance (snapshot P seed K W N) (band P N M) (fun _ => False) K W M =
      snapshot P seed K W M := by
  let h := snapshot P seed K W N
  let B := band P N M
  have same : flags h B (fun _ => False) = flags h B seed := by
    funext p
    apply propext
    constructor
    · exact fun f => f.imp_right (fun x => False.elim x.2)
    · rintro (old | ⟨⟨⟨site,hi⟩,lo⟩,mark⟩)
      · exact .inl old
      · have := away p site mark
        omega
  rw [← stitch P seed le width wide]
  unfold advance
  rw [same]

/-- The whole annulus satisfies (4.1). The cut at 12 is internal. -/
def shell : Annulus :=
  ⟨2,11,19,3,by decide,by decide,by decide,
    by change 2 * Grid.floorRoot 2 < 3
       rw [Annulus.margin_eq (n := 2) (c := 1) (by decide) (by decide)]
       decide,by decide⟩

abbrev V := Ring (Oct GPrime) 11 19
abbrev I := Inner (Oct GPrime) 2 11 19
abbrev O := Outer (Oct GPrime) 2 11 19

private instance (p : Point) : Decidable (GPrime p) := by
  letI := Annulus.trialPrime
  unfold GPrime Gaussian
  infer_instance

private instance (p : Point) : Decidable (V p) := by
  unfold V Ring Oct
  infer_instance

/-! ## The three starts -/

private def box :=
  ((List.range 20).flatMap fun (a : Nat) =>
    (List.range 20).map fun (b : Nat) => ((a : Int),(b : Int))).filter fun p =>
      decide (p.1 ≤ p.2 ∧ 11^2 ≤ normSq p ∧ normSq p ≤ 19^2)

private def tests (p : Point) :=
  (normSq p ≤ 144 → p = (0,11) ∨ p = (4,11)) ∧
  (SqrtSumLE (normSq p) 121 2 → (p = (0,11) ∨ p = (4,11)) ∨ p = (7,10)) ∧
  (distSq (0,11) p ≤ 2 → p = (0,11)) ∧
  (distSq (4,11) p ≤ 2 → p = (4,11))

variable {p q : Point}

/-- Check all sites, including axis primes. -/
private theorem checked (h : V p) : tests p := by
  have all : ∀ x ∈ box, GPrime x → tests x := by unfold tests; decide +kernel
  obtain ⟨⟨prime,lo,order⟩,inner,outer⟩ := h
  have bound := abs_bound_of_sq_le (u := p.2) (v := 19) (by decide) (by
    have := sq_nonneg p.1
    unfold normSq at outer
    omega)
  refine all p (List.mem_filter.mpr ⟨List.mem_flatMap.mpr ?_,?_⟩) prime
  · refine ⟨p.1.toNat,List.mem_range.mpr (by omega),List.mem_map.mpr ?_⟩
    exact ⟨p.2.toNat,List.mem_range.mpr (by omega),by apply Prod.ext <;> dsimp <;> omega⟩
  · exact decide_eq_true ⟨order,inner,outer⟩

theorem first_band (p : Point) : disk V 144 p ↔ p = (0,11) ∨ p = (4,11) := by
  refine ⟨fun h => (checked h.1).1 h.2,?_⟩
  rintro (rfl | rfl) <;> unfold disk <;> decide +kernel

theorem starts (p : Point) :
    I p ↔ (p = (0,11) ∨ p = (4,11)) ∨ p = (7,10) := by
  refine ⟨fun h => (checked h.1).2.1 h.2,?_⟩
  rintro ((rfl | rfl) | rfl) <;> unfold I Inner Ring Oct <;> decide +kernel

/-- Even in the entire annulus, each old site forms a singleton. -/
theorem isolated (old : disk V 144 p) (walk : Reach (Edge V 2) p q) : q = p := by
  induction walk with
  | refl => rfl
  | step _ edge ih =>
    have stay := (checked edge.2.1).2.2
    have near := edge.2.2.2
    rw [ih] at near
    rcases (first_band _).mp old with rfl | rfl
    · exact stay.1 near
    · exact stay.2 near

theorem only_start (src : I p) (dst : O q) (walk : Reach (Edge V 2) p q) :
    p = (7,10) := by
  rcases (starts _).mp src with old | hit
  · have same := isolated ((first_band _).mpr old) walk
    have far := dst.2
    rw [same] at far
    rcases old with rfl | rfl <;> revert far <;> decide
  · exact hit

/-! ## Six jumps -/

def route : List Point := [(7,10),(6,11),(7,12),(8,13),(9,14),(10,13),(11,14)]

theorem witness : shell.Witness route :=
  (shell.checkSmall_iff route).mp (by decide +kernel)

theorem span : Crosses GPrime 2 11 19 := shell.witness_crossing witness

theorem walk : Reach (Edge V 2) (7,10) (11,14) :=
  shell.witness_walk (p := (7,10)) (xs := route.tail) witness

/-- Restrict the *starts*, leaving the annulus and both collars fixed.
    Folding gives the same sharp threshold in the whole plane. -/
theorem cutoff (N : Int) :
    Crossing (Edge (Ring GPrime 11 19) 2)
      (fun p => Inner GPrime 2 11 19 p ∧ normSq p ≤ N) (Outer GPrime 2 11 19) ↔
    149 ≤ N := by
  have preserve : ∀ x, GPrime x → GPrime (fold x) := fun x => (gprime_fold x).mpr
  have key {x y} (src : Inner GPrime 2 11 19 x) (dst : Outer GPrime 2 11 19 y)
      (path : Reach (Edge (Ring GPrime 11 19) 2) x y) : normSq x = 149 := by
    have eq := only_start (p := fold x) (q := fold y)
      ⟨fold_ring preserve src.1,by rw [normSq_fold]; exact src.2⟩
      ⟨fold_ring preserve dst.1,by rw [normSq_fold]; exact dst.2⟩
      (path.map fold (fun _ _ => fold_step preserve))
    rw [← normSq_fold x,eq]
    decide
  constructor
  · rintro ⟨x,y,⟨src,le⟩,dst,path⟩
    rwa [key src dst path] at le
  · intro enough
    obtain ⟨x,y,src,dst,path⟩ := span
    exact ⟨x,y,⟨src,by rwa [key src dst path]⟩,dst,path⟩

/-! ## Read the same handoff twice -/

/-- Keep a guard of width two at radius 12. -/
def seam := snapshot V I 2 4 144

def nextBand := band V 144 361

/-- Which new inner marks do we load when we add the second band? -/
def detected (load : Point → Prop) :=
  ∃ q, O q ∧ (advance seam nextBand load 2 4 361).bit q

private theorem joined (a : active seam nextBand p) (b : active seam nextBand q) :
    Reach (link seam nextBand 2) p q ↔ Reach (Edge V 2) p q := by
  have full : disk V 361 = V :=
    funext fun x => propext ⟨And.left,fun h => ⟨h,h.2.2⟩⟩
  have h := components (P := V) (seed := I) (K := 2) (W := 4) (N := 144) (M := 361)
    (by decide) (by decide) a b
  rwa [full] at h

/-- Among valid inner marks, exactly one matters in the second band. -/
theorem detects_iff {load : Point → Prop} (valid : ∀ x, load x → I x) :
    detected load ↔ load (7,10) := by
  constructor
  · rintro ⟨y,dst,⟨visible,_⟩,x,flag,path⟩
    have seen : active seam nextBand x :=
      flag.imp (fun h => h.1) And.left
    have leg := (joined seen visible).mp path
    rcases flag with ⟨_,s,⟨early,src⟩,oldWalk⟩ | ⟨_,now⟩
    · have first : Reach (Edge V 2) s x :=
        oldWalk.mono fun _ _ e => ⟨e.1.1,e.2.1.1,e.2.2⟩
      have before := early.2
      rw [only_start src dst (first.trans leg)] at before
      exact False.elim ((by decide : ¬ normSq (7,10) ≤ 144) before)
    · rwa [only_start (valid _ now) dst leg] at now
  · intro now
    have first : nextBand (7,10) := ⟨⟨(valid _ now).1,by decide⟩,by decide⟩
    have last : O (11,14) := by unfold O Outer Ring Oct; decide +kernel
    have fresh : nextBand (11,14) := ⟨⟨last.1,by decide⟩,by decide⟩
    exact ⟨(11,14),last,⟨.inr fresh,by unfold Bands.guard; decide⟩,
      (7,10),.inr ⟨first,now⟩,(joined (.inr first) (.inr fresh)).mpr walk⟩

theorem false_negative : detected I ∧ ¬ detected (fun _ => False) :=
  ⟨(detects_iff (fun _ h => h)).mpr ((starts _).mpr (.inr rfl)),
    (detects_iff (fun _ impossible => False.elim impossible)).mp⟩

end TileOp.ThinBand
