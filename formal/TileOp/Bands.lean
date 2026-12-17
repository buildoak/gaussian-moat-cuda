import TileOp.Barrier
import TileOp.Frontier

/-!
# A radial cut through a coordinate graph (§7.3)

The old disk owns the cut. The next band owns precisely the newly
admitted points. A walk need not go outwards, even within one band.

All thresholds are squared. At a cut N = r² a guard parameter W = c²
retains the interval [max(0,r−c), r]. Taking W = K also works. This
is a statement about points. An abstract port can straddle the cut.
-/

namespace TileOp.Bands

open Radial Frontier

def disk (P : Point → Prop) (N : Int) (p : Point) : Prop :=
  P p ∧ normSq p ≤ N

def band (P : Point → Prop) (N M : Int) (p : Point) : Prop :=
  disk P M p ∧ N < normSq p

def guard (W N : Int) (p : Point) : Prop := SqrtSumLE N (normSq p) W

/-- For a contact, `same` includes the diagonal even at an isolated point.
    The bit means that the component already meets a marked point. -/
structure Handoff where
  contact : Point → Prop
  same : Point → Point → Prop
  bit : Point → Prop

def trim (V : Point → Prop) (E : Point → Point → Prop)
    (flags : Point → Prop) (W N : Int) : Handoff :=
  let keep := fun p => V p ∧ guard W N p
  ⟨keep, fun p q => keep p ∧ keep q ∧ Reach E p q,
    fun p => keep p ∧ marked E flags p⟩

/-- Specification using the entire disk. -/
def snapshot (P seed : Point → Prop) (K W N : Int) : Handoff :=
  trim (disk P N) (Edge (disk P N) K) (fun p => disk P N p ∧ seed p) W N

/-- The transition reads just the handoff and the new band. -/
def active (h : Handoff) (B : Point → Prop) (x : Point) := h.contact x ∨ B x

def link (h : Handoff) (B : Point → Prop) (K : Int) (x y : Point) :=
  h.same x y ∨ (Edge (active h B) K x y ∧ (B x ∨ B y))

def flags (h : Handoff) (B seed : Point → Prop) (x : Point) :=
  h.bit x ∨ (B x ∧ seed x)

def advance (h : Handoff) (B seed : Point → Prop) (K W M : Int) : Handoff :=
  trim (active h B) (link h B K) (flags h B seed) W M

variable {P seed : Point → Prop} {K W N M : Int} {x y z : Point}

/-- In particular c = ⌈√K⌉ works. No rounding of the point radius. -/
theorem guard_iff {r c : Int} (hr : 0 ≤ r) (hc : 0 ≤ c) (p : Point) :
    guard (c^2) (r^2) p ↔ r ≤ c ∨ (r-c)^2 ≤ normSq p := by
  have hn := normSq_nonneg p
  by_cases narrow : r ≤ c
  · have h := sq_mono hr narrow
    exact ⟨fun _ => .inl narrow, fun _ => .inl (by omega)⟩
  rw [or_iff_right narrow]
  by_cases zero : c = 0
  · subst c
    simp only [guard, SqrtSumLE, Int.sub_zero, Int.zero_pow (by decide : 2 ≠ 0),
      Int.add_zero, Int.mul_zero]
    refine ⟨?_,Or.inl⟩
    rintro (h | h)
    · exact h
    · have bounds := abs_bound_of_sq_le (v := 0) (by decide) (by simpa using h)
      omega
  have swap : guard (c^2) (r^2) p ↔ SqrtSumLE (r^2) (c^2) (normSq p) := by
    unfold guard SqrtSumLE
    rw [Int.add_comm (normSq p), show r^2 - normSq p - c^2 = r^2 - c^2 - normSq p by omega,
      show 4 * normSq p * c^2 = 4 * c^2 * normSq p by grind]
  exact swap.trans (sqrtSumLE_radii hn (by omega) (by omega))

/-- Even the first integer norm beyond the cut must fit in the
    jump from x. This is stronger than the closed collar test. -/
theorem exit_bound (past : N < normSq y) (step : distSq x y ≤ K) :
    SqrtSumLE (N+1) (normSq x) K :=
  (triangle x y).mono (normSq_nonneg x) (distSq_nonneg x y)
    (by omega) (Int.le_refl _) step

theorem separator (wide : K ≤ W) (old : disk P N x) (past : N < normSq y)
    (step : distSq x y ≤ K) : (snapshot P seed K W N).contact x :=
  ⟨old, (exit_bound past step).mono (normSq_nonneg x)
    (Int.le_trans (distSq_nonneg x y) step) (by omega) (Int.le_refl _) wide⟩

private theorem grow (le : N ≤ M) (h : disk P N x) : disk P M x :=
  ⟨h.1, Int.le_trans h.2 le⟩

private theorem included (le : N ≤ M)
    (h : active (snapshot P seed K W N) (band P N M) x) : disk P M x :=
  h.elim (fun o => grow le o.1) And.left

private theorem visible_old
    (h : active (snapshot P seed K W N) (band P N M) x) (old : disk P N x) :
    (snapshot P seed K W N).contact x := by
  rcases h with kept | new
  · exact kept
  · exact False.elim (Int.not_lt_of_ge old.2 new.2)

private theorem old_pair (p : Reach (Edge (disk P N) K) x y) :
    x = y ∨ (disk P N x ∧ disk P N y) := by
  induction p with
  | refl => exact .inl rfl
  | step _ e ih =>
    right
    exact ⟨ih.elim (fun h => h.symm ▸ e.1) And.left,e.2.1⟩

/-- Between two visible endpoints an entire old excursion costs
    at most one application of the stored partition. -/
private theorem collapse
    (hx : active (snapshot P seed K W N) (band P N M) x)
    (hy : active (snapshot P seed K W N) (band P N M) y)
    (p : Reach (Edge (disk P N) K) x y) :
    Reach (link (snapshot P seed K W N) (band P N M) K) x y := by
  rcases old_pair p with rfl | ⟨ox,oy⟩
  · exact .refl
  · exact Reach.single (.inl ⟨visible_old hx ox,visible_old hy oy,p⟩)

private theorem new_edge (wide : K ≤ W) (e : Edge (disk P M) K x y)
    (fresh : N < normSq x ∨ N < normSq y) :
    active (snapshot P seed K W N) (band P N M) x ∧
    active (snapshot P seed K W N) (band P N M) y ∧
    link (snapshot P seed K W N) (band P N M) K x y := by
  obtain ⟨a,b,ne,step⟩ := e
  have hx : active (snapshot P seed K W N) (band P N M) x := by
    by_cases h : N < normSq x
    · exact .inr ⟨a,h⟩
    · exact .inl (separator wide ⟨a.1,by omega⟩ (fresh.resolve_left h) step)
  have hy : active (snapshot P seed K W N) (band P N M) y := by
    by_cases h : N < normSq y
    · exact .inr ⟨b,h⟩
    · rw [distSq_symm] at step
      exact .inl (separator wide ⟨b.1,by omega⟩ (fresh.resolve_right h) step)
  exact ⟨hx,hy,.inr ⟨⟨hx,hy,ne,step⟩,fresh.imp (fun h => ⟨a,h⟩) (fun h => ⟨b,h⟩)⟩⟩

private theorem expand (le : N ≤ M)
    (p : Reach (link (snapshot P seed K W N) (band P N M) K) x y) :
    Reach (Edge (disk P M) K) x y := by
  induction p with
  | refl => exact .refl
  | step _ e ih =>
    rcases e with ⟨_,_,old⟩ | ⟨⟨hx,hy,jump⟩,_⟩
    · exact ih.trans (old.mono fun _ _ h => ⟨grow le h.1,grow le h.2.1,h.2.2⟩)
    · exact ih.step ⟨included le hx,included le hy,jump⟩

/-- The first alternative uses only old edges or no edges at all.
    Otherwise there are two old tails, possibly empty, with a walk
    in the joined graph between them. The middle can change sides
    any number of times. -/
theorem factor (le : N ≤ M) (wide : K ≤ W) :
    Reach (Edge (disk P M) K) x y ↔
      Reach (Edge (disk P N) K) x y ∨
        ∃ a b, active (snapshot P seed K W N) (band P N M) a ∧
          active (snapshot P seed K W N) (band P N M) b ∧
          Reach (Edge (disk P N) K) x a ∧
          Reach (link (snapshot P seed K W N) (band P N M) K) a b ∧
          Reach (Edge (disk P N) K) b y := by
  constructor
  · intro path
    induction path with
    | refl => exact .inl .refl
    | @step u v _ e ih =>
      by_cases fresh : N < normSq u ∨ N < normSq v
      · obtain ⟨hu,hv,edge⟩ := new_edge (seed := seed) wide e fresh
        rcases ih with old | ⟨a,b,ha,hb,first,mid,last⟩
        · exact .inr ⟨u,v,hu,hv,old,Reach.single edge,.refl⟩
        · exact .inr ⟨a,v,ha,hv,first,(mid.trans (collapse hb hu last)).step edge,.refl⟩
      · have step : Edge (disk P N) K u v :=
          ⟨⟨e.1.1,by omega⟩,⟨e.2.1.1,by omega⟩,e.2.2⟩
        rcases ih with old | ⟨a,b,ha,hb,first,mid,last⟩
        · exact .inl (old.step step)
        · exact .inr ⟨a,b,ha,hb,first,mid,last.step step⟩
  · have lift {u v} (h : Reach (Edge (disk P N) K) u v) : Reach (Edge (disk P M) K) u v :=
      h.mono fun _ _ e => ⟨grow le e.1,grow le e.2.1,e.2.2⟩
    rintro (old | ⟨_,_,_,_,first,mid,last⟩)
    · exact lift old
    · exact ((lift first).trans (expand le mid)).trans (lift last)

/-- The handoff preserves every pair in the visible graph, even
    when neither endpoint has a mark. -/
theorem components (le : N ≤ M) (wide : K ≤ W)
    (hx : active (snapshot P seed K W N) (band P N M) x)
    (hy : active (snapshot P seed K W N) (band P N M) y) :
    Reach (link (snapshot P seed K W N) (band P N M) K) x y ↔
      Reach (Edge (disk P M) K) x y := by
  refine ⟨expand le,fun p => ?_⟩
  rcases (factor (seed := seed) le wide).mp p with old | ⟨_,_,ha,hb,first,mid,last⟩
  · exact collapse hx hy old
  · exact ((collapse hx ha first).trans mid).trans (collapse hb hy last)

private theorem load_bit (src : disk P M x ∧ seed x)
    (visible : active (snapshot P seed K W N) (band P N M) y)
    (old : Reach (Edge (disk P N) K) x y) :
    flags (snapshot P seed K W N) (band P N M) seed y := by
  rcases old_pair old with rfl | ⟨ox,oy⟩
  · rcases visible with h | h
    · exact .inl ⟨h,x,⟨h.1,src.2⟩,.refl⟩
    · exact .inr ⟨h,src.2⟩
  · exact .inl ⟨visible_old visible oy,x,⟨ox,src.2⟩,old⟩

/-- A mark can be in the discarded interior, on a retained point
    or in the new band. The update needs just the bits and new marks. -/
theorem marked_iff (le : N ≤ M) (wide : K ≤ W)
    (hy : active (snapshot P seed K W N) (band P N M) y) :
    marked (link (snapshot P seed K W N) (band P N M) K)
      (flags (snapshot P seed K W N) (band P N M) seed) y ↔
    marked (Edge (disk P M) K) (fun p => disk P M p ∧ seed p) y := by
  constructor
  · rintro ⟨a,flag,path⟩
    rcases flag with ⟨_,x,⟨inside,src⟩,old⟩ | ⟨fresh,src⟩
    · have p : Reach (Edge (disk P M) K) x a :=
        old.mono fun _ _ e => ⟨grow le e.1,grow le e.2.1,e.2.2⟩
      exact ⟨x,⟨grow le inside,src⟩,p.trans (expand le path)⟩
    · exact ⟨a,⟨fresh.1,src⟩,expand le path⟩
  · rintro ⟨x,src,path⟩
    rcases (factor (seed := seed) le wide).mp path with old | ⟨a,_,ha,hb,first,mid,last⟩
    · exact ⟨y,load_bit src hy old,.refl⟩
    · exact ⟨a,load_bit src ha first,mid.trans (collapse hb hy last)⟩

/-- A very narrow band can leave some of the old contacts in the
    next guard. Reading only the newly added points would lose them. -/
theorem next_guard (le : N ≤ M) (width : 0 ≤ W) :
    (advance (snapshot P seed K W N) (band P N M) seed K W M).contact x ↔
      (snapshot P seed K W M).contact x := by
  constructor
  · exact fun h => ⟨included le h.1,h.2⟩
  · rintro ⟨hx,near⟩
    refine ⟨?_,near⟩
    by_cases fresh : N < normSq x
    · exact .inr ⟨hx,fresh⟩
    · exact .inl ⟨⟨hx.1,by omega⟩,SqrtSumLE.mono near (normSq_nonneg x) width
        le (Int.le_refl _) (Int.le_refl _)⟩

/-- Exact equality of the contact set, partition and bits. No
    lower bound on band thickness and no monotonicity of paths. -/
theorem stitch (P seed : Point → Prop) (le : N ≤ M) (width : 0 ≤ W) (wide : K ≤ W) :
    advance (snapshot P seed K W N) (band P N M) seed K W M =
      snapshot P seed K W M := by
  let old := snapshot P seed K W N
  let new := snapshot P seed K W M
  let out := advance old (band P N M) seed K W M
  have sites (x : Point) : out.contact x ↔ new.contact x := next_guard le width
  have eq : out.same = new.same := by
    funext x y
    apply propext
    constructor
    · rintro ⟨hx,hy,path⟩
      exact ⟨(sites x).mp hx,(sites y).mp hy,expand le path⟩
    · rintro ⟨hx,hy,path⟩
      have a := (sites x).mpr hx
      have b := (sites y).mpr hy
      exact ⟨a,b,(components le wide a.1 b.1).mpr path⟩
  have marks : out.bit = new.bit := by
    funext x
    apply propext
    constructor
    · rintro ⟨hx,hit⟩
      exact ⟨(sites x).mp hx,(marked_iff le wide hx.1).mp hit⟩
    · rintro ⟨hx,hit⟩
      have h := (sites x).mpr hx
      exact ⟨h,(marked_iff le wide h.1).mpr hit⟩
  change Handoff.mk out.contact out.same out.bit = Handoff.mk new.contact new.same new.bit
  exact congr (congr (congrArg Handoff.mk (funext fun x => propext (sites x))) eq) marks

def scan (P seed : Point → Prop) (K W : Int) : Int → Handoff → List Int → Handoff
  | _, h, [] => h
  | n, h, m :: ms => scan P seed K W m (advance h (band P n m) seed K W m) ms

theorem continuation (P seed : Point → Prop) (width : 0 ≤ W) (wide : K ≤ W)
    (cuts : List Int) (ordered : (N :: cuts).Pairwise (· ≤ ·)) :
    scan P seed K W N (snapshot P seed K W N) cuts =
      snapshot P seed K W (cuts.getLastD N) := by
  induction cuts generalizing N with
  | nil => rfl
  | cons m ms ih =>
    obtain ⟨head,tail⟩ := List.pairwise_cons.mp ordered
    rw [scan,stitch _ _ (head m List.mem_cons_self) width wide,ih tail]
    cases ms <;> rfl

/-- A whole old class missing the guard can never acquire another
    point, even after removing the upper radius altogether. -/
theorem sealed (wide : K ≤ W) (start : disk P N x)
    (no : ∀ p, Reach (Edge (disk P N) K) x p → ¬ guard W N p) :
    Reach (Edge P K) x y ↔ Reach (Edge (disk P N) K) x y := by
  constructor
  · intro path
    induction path with
    | refl => exact .refl
    | @step u v _ e ih =>
      have hu : disk P N u := (old_pair ih).elim (fun h => h ▸ start) (fun h => h.2)
      by_cases past : N < normSq v
      · have kept := separator (seed := fun _ => False) wide hu past e.2.2.2
        exact False.elim (no u ih kept.2)
      · exact ih.step ⟨hu,⟨e.2.1,by omega⟩,e.2.2⟩
  · exact fun path => path.mono fun _ _ e => ⟨e.1.1,e.2.1.1,e.2.2⟩

/-! ## Following the origin -/

def zero (p : Point) := p = (0,0)

def world (P : Point → Prop) (p : Point) := zero p ∨ P p

def source (P : Point → Prop) (K W N : Int) :=
  snapshot (world P) zero K W N

private theorem world_disk (P : Point → Prop) (hn : 0 ≤ N) :
    disk (world P) N = world (disk P N) := by
  funext p
  apply propext
  constructor
  · rintro ⟨h | h,inside⟩
    · exact .inl h
    · exact .inr ⟨h,inside⟩
  · rintro (rfl | ⟨h,inside⟩)
    · exact ⟨.inl rfl,hn⟩
    · exact ⟨.inr h,inside⟩

theorem origin_bit (hn : 0 ≤ N) :
    (source P K W N).bit x ↔
      (source P K W N).contact x ∧ OriginReach (disk P N) K x := by
  constructor
  · rintro ⟨keep,_,⟨_,rfl⟩,path⟩
    rw [world_disk P hn] at path
    exact ⟨keep,path⟩
  · rintro ⟨keep,path⟩
    refine ⟨keep,(0,0),⟨⟨.inl rfl,hn⟩,rfl⟩,?_⟩
    rw [world_disk P hn]
    exact path

/-- The incoming marks suffice. The origin cannot be in the new band. -/
theorem origin (hn : 0 ≤ N) (le : N ≤ M) (wide : K ≤ W)
    (hx : active (source P K W N) (band (world P) N M) x) :
    marked (link (source P K W N) (band (world P) N M) K) (source P K W N).bit x ↔
      OriginReach (disk P M) K x := by
  have flags_eq : flags (source P K W N) (band (world P) N M) zero = (source P K W N).bit := by
    funext p
    apply propext
    refine ⟨?_,Or.inl⟩
    rintro (bit | ⟨fresh,rfl⟩)
    · exact bit
    · exact False.elim (Int.not_lt_of_ge hn fresh.2)
  rw [← flags_eq,source,marked_iff le wide hx]
  have hm := Int.le_trans hn le
  constructor
  · rintro ⟨_,⟨_,rfl⟩,path⟩
    rw [world_disk P hm] at path
    exact path
  · intro path
    refine ⟨(0,0),⟨⟨.inl rfl,hm⟩,rfl⟩,?_⟩
    rw [world_disk P hm]
    exact path

/-- With a complete disk and no marked contact, the disk computation
    already gives the entire origin component, including all its
    interior points. A surviving contact alone does not prove an exit. -/
theorem terminal (hn : 0 ≤ N) (wide : K ≤ W)
    (empty : ∀ p, ¬ (source P K W N).bit p) (p : Point) :
    OriginReach P K p ↔ OriginReach (disk P N) K p ∧ ¬ guard W N p := by
  have start : disk (world P) N (0,0) := ⟨.inl rfl,hn⟩
  have no (q : Point) (path : Reach (Edge (disk (world P) N) K) (0,0) q) :
      ¬ guard W N q := by
    have hq := (old_pair path).elim (fun h => h ▸ start) (fun h => h.2)
    exact fun near => empty q ⟨⟨hq,near⟩,(0,0),⟨start,rfl⟩,path⟩
  have eq := sealed (y := p) wide start no
  rw [world_disk P hn] at eq no
  exact ⟨fun h => ⟨eq.mp h,no p (eq.mp h)⟩,fun h => eq.mpr h.1⟩

end TileOp.Bands
