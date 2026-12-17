import TileOp.FourCut

/-!
# Two wrong answers one unit apart

At K = 4 and inner radius 35 we already know both answers from
FourCut. A crossing exists at outer radius 47. At 48 none exists.

* At 47 remove one undirected jump. All primes and both collars
  stay put. Even with every possible detour the crossing disappears.
* At 48 allow one composite landing. A walk now joins two genuine
  collar primes and even reaches the start of the next example.

These are changes to the octant graph itself. A jump can be visible
in several tiles. Losing one copy need not erase it from the graph.
-/

namespace TileOp.Annulus.FourLoss

open Radial FourCut

def tip : Point := (17,42)
def hinge : Point := (17,40)
def extra : Point := (19,42)
def nextStart : Point := (19,44)

variable {p q : Point}

/-! ## Radius 47, with every jump present -/

def small := sites.filter fun p => decide (normSq p ≤ 47^2)

theorem small_iff (p : Point) : p ∈ small ↔ narrow.graph.point p := by
  rw [small, List.mem_filter, sites_iff, decide_eq_true_eq]
  exact ⟨fun ⟨h, hi⟩ => ⟨h.1, h.2.1, hi⟩,
    fun h => ⟨⟨h.1, h.2.1, Int.le_trans h.2.2 (by decide)⟩, h.2.2⟩⟩

def finish47 (p : Point) := decide (SqrtSumLE (47^2) (normSq p) 4)

theorem marks (p : Point) :
    (p ∈ small.filter starts ↔ narrow.inner p) ∧
    (p ∈ small.filter finish47 ↔ narrow.outer p) := by
  simp only [List.mem_filter, starts, finish47, decide_eq_true_eq, small_iff]
  exact ⟨Iff.rfl, Iff.rfl⟩

private theorem widen (hp : narrow.graph.point p) : wide.graph.point p :=
  ⟨hp.1, hp.2.1, Int.le_trans hp.2.2 (by decide)⟩

def FromInner (E : Point → Point → Prop) (p : Point) : Prop :=
  ∃ s, narrow.inner s ∧ Reach E s p

/-- The 34 points already certified in the wider shell fit in the
    smaller one, including every intermediate landing of every path. -/
theorem intact (p : Point) : FromInner narrow.graph.edge p ↔ p ∈ reached := by
  rw [reached_iff]
  constructor
  · rintro ⟨s, hs, path⟩
    exact ⟨s, (same_starts s).mp hs,
      path.mono fun _ _ e => ⟨widen e.1, widen e.2.1, e.2.2⟩⟩
  · rintro ⟨s, hs, path⟩
    refine ⟨s, (same_starts s).mpr hs, ?_⟩
    have smallPoint (p : Point) (hp : wide.graph.point p) (walk : Reach wide.graph.edge s p) :
        narrow.graph.point p :=
      ⟨hp.1, hp.2.1, Int.le_trans (farthest.1 p ⟨s, hs, walk⟩) (by decide)⟩
    induction path with
    | refl => exact .refl
    | step prev e ih =>
      exact ih.step ⟨smallPoint _ e.1 prev, smallPoint _ e.2.1 (prev.step e), e.2.2⟩

/-- Every crossing has the same last point in the outer collar. -/
theorem only_finish (p : Point) :
    FromInner narrow.graph.edge p ∧ narrow.outer p ↔ p = tip := by
  have exactEnd : ∀ p ∈ reached, SqrtSumLE (47^2) (normSq p) 4 ↔ p = tip := by decide +kernel
  constructor
  · exact fun ⟨h, out⟩ => (exactEnd p ((intact p).mp h)).mp out.2
  · rintro rfl
    exact ⟨(intact _).mpr (by decide), (marks _).2.mp (by decide +kernel)⟩

/-! ## Delete (17,40) — (17,42), in both directions -/

def Broken (p q : Point) :=
  narrow.graph.edge p q ∧ ¬ ((p = hinge ∧ q = tip) ∨ (p = tip ∧ q = hinge))

/-- The unique finish has degree one. -/
theorem neighbour (p : Point) : narrow.graph.edge p tip ↔ p = hinge := by
  have test : ∀ p ∈ small, p ≠ tip → distSq p tip ≤ 4 → p = hinge := by decide +kernel
  constructor
  · exact fun e => test p ((small_iff _).mpr e.1) e.2.2.1 e.2.2.2
  · rintro rfl
    exact ⟨(small_iff _).mp (by decide), (small_iff _).mp (by decide), by decide, by decide⟩

private theorem reverse (e : narrow.graph.edge p q) : narrow.graph.edge q p :=
  ⟨e.2.1, e.1, Ne.symm e.2.2.1, by rw [distSq_symm]; exact e.2.2.2⟩

theorem broken_iff :
    Broken p q ↔ narrow.graph.edge p q ∧ p ≠ tip ∧ q ≠ tip := by
  constructor
  · rintro ⟨e, ok⟩
    refine ⟨e, ?_, ?_⟩
    · rintro rfl
      exact ok (.inr ⟨rfl, (neighbour _).mp (reverse e)⟩)
    · rintro rfl
      exact ok (.inl ⟨(neighbour _).mp e, rfl⟩)
  · rintro ⟨e, a, b⟩
    exact ⟨e, fun h => h.elim (fun x => b x.2) (fun x => a x.1)⟩

/-- Replace each visit to the dead end by another copy of its only
    neighbour. A trip out and back collapses to a walk of length zero. -/
private def collapse (p : Point) := if p = tip then hinge else p

private theorem contract (e : narrow.graph.edge p q) :
    Reach Broken (collapse p) (collapse q) := by
  by_cases a : p = tip
  · subst p
    rw [(neighbour _).mp (reverse e), show collapse tip = collapse hinge by decide]
    exact .refl
  by_cases b : q = tip
  · subst q
    rw [(neighbour _).mp e, show collapse tip = collapse hinge by decide]
    exact .refl
  simp only [collapse, if_neg a, if_neg b]
  exact Reach.single (broken_iff.mpr ⟨e, a, b⟩)

theorem damaged (p : Point) : FromInner Broken p ↔ p ∈ reached.erase tip := by
  rw [inventory.2.2.1.mem_erase_iff, ← intact]
  have first {s : Point} (hs : narrow.inner s) : s ≠ tip := by
    rintro rfl
    exact (by decide : ¬ SqrtSumLE (normSq tip) (35^2) 4) hs.2
  constructor
  · rintro ⟨s, hs, path⟩
    refine ⟨?_, s, hs, path.mono fun _ _ e => e.1⟩
    cases path with
    | refl => exact first hs
    | step _ e => exact (broken_iff.mp e).2.2
  · rintro ⟨ne, s, hs, path⟩
    have route := path.map collapse (fun _ _ => contract)
    simp only [collapse, if_neg (first hs), if_neg ne] at route
    exact ⟨s, hs, route⟩

theorem no_detour : ¬ Crossing Broken narrow.inner narrow.outer := by
  rintro ⟨s, p, hs, hp, path⟩
  have mem := (damaged _).mp ⟨s, hs, path⟩
  obtain ⟨ne, ok⟩ := inventory.2.2.1.mem_erase_iff.mp mem
  exact ne ((only_finish p).mp ⟨(intact p).mpr ok, hp⟩)

/-- The negative verdict would even give a false bound for a real
    origin walk. The endpoint lies beyond 47 − 2. -/
theorem false_negative :
    Crossing narrow.graph.edge narrow.inner narrow.outer ∧
    ¬ Crossing Broken narrow.inner narrow.outer ∧
    OriginReach GPrime 4 tip ∧ (47-2)^2 < normSq tip := by
  obtain ⟨⟨s, hs, path⟩, outer⟩ := (only_finish tip).mpr rfl
  exact ⟨⟨s, tip, hs, outer, path⟩, no_detour, Four.endpoint.1, by decide⟩

/-! ## Radius 48, with one composite landing allowed -/

def Granted (p : Point) := GPrime p ∨ p = extra

def Plus := Ring (Oct Granted) 35 48

theorem composite : normSq extra = 125*17 ∧ ¬ GPrime extra := by
  refine ⟨by decide, ?_⟩
  rintro (⟨_, _, pn⟩ | ⟨z, _⟩ | ⟨z, _⟩)
  · exact (by decide : ¬ (17 = 1 ∨ 17 = (normSq extra).toNat)) (pn.2 17 (by decide))
  · exact (by decide : extra.1 ≠ 0) z
  · exact (by decide : extra.2 ≠ 0) z

theorem extra_finish : Outer (Oct Granted) 4 35 48 extra :=
  ⟨⟨⟨.inr rfl, by decide, by decide⟩, by decide, by decide⟩, by decide⟩

theorem plus_iff (p : Point) : Plus p ↔ wide.graph.point p ∨ p = extra := by
  constructor
  · rintro ⟨⟨prime | eq, x, y⟩, lo, hi⟩
    · exact .inl ⟨⟨prime, x, y⟩, lo, hi⟩
    · exact .inr eq
  · rintro (⟨⟨prime, x, y⟩, lo, hi⟩ | rfl)
    · exact ⟨⟨.inl prime, x, y⟩, lo, hi⟩
    · exact extra_finish.1

theorem plus_starts (p : Point) : Inner (Oct Granted) 4 35 48 p ↔ wide.inner p := by
  constructor
  · rintro ⟨hp, hit⟩
    rcases (plus_iff _).mp hp with real | rfl
    · exact ⟨real, hit⟩
    · exact False.elim ((by decide : ¬ SqrtSumLE (normSq extra) (35^2) 4) hit)
  · exact fun h => ⟨(plus_iff _).mpr (.inl h.1), h.2⟩

theorem plus_finishes (p : Point) :
    Outer (Oct Granted) 4 35 48 p ↔ wide.outer p ∨ p = extra := by
  constructor
  · rintro ⟨hp, hit⟩
    exact ((plus_iff p).mp hp).imp_left fun real => ⟨real, hit⟩
  · rintro (h | rfl)
    · exact ⟨(plus_iff _).mpr (.inl h.1), h.2⟩
    · exact extra_finish

/-- Granting this one vertex introduces three incident jumps. -/
theorem new_neighbours (p : Point) :
    Edge Plus 4 p extra ↔ p ∈ [(17,42), (19,44), (20,41)] := by
  have test : ∀ p ∈ sites, distSq p extra ≤ 4 ↔ p ∈ [(17,42), (19,44), (20,41)] :=
    by decide +kernel
  have present : ∀ p ∈ ([(17,42), (19,44), (20,41)] : List Point), p ∈ sites := by decide
  constructor
  · rintro ⟨h, _, ne, step⟩
    have trueSite := ((plus_iff p).mp h).resolve_right ne
    exact (test _ ((sites_iff _).mpr trueSite)).mp step
  · intro h
    have hp := (sites_iff p).mp (present p h)
    refine ⟨(plus_iff _).mpr (.inl hp), extra_finish.1, ?_, (test _ (present _ h)).mpr h⟩
    rintro rfl
    exact composite.2 hp.1.1

theorem two_jumps :
    Edge Plus 4 tip extra ∧ Edge Plus 4 extra nextStart ∧
      distSq tip extra = 4 ∧ distSq extra nextStart = 4 :=
  ⟨(new_neighbours tip).mpr (by decide),
    edge_symm _ _ _ _ ((new_neighbours nextStart).mpr (by decide)), by decide, by decide⟩

/-- Start with the exact path from FourCut, then take two steps of
    length two. Both the first and last points are genuine primes. -/
theorem augmented_walk : Reach (Edge Plus 4) (15,32) nextStart := by
  have walk : Reach narrow.graph.edge (15,32) tip :=
    narrow.witness_walk (p := (15,32)) (xs := route.tail) route_valid
  have includeSite {z : Point} (h : narrow.graph.point z) : Plus z :=
    (plus_iff _).mpr (.inl (widen h))
  have path : Reach (Edge Plus 4) (15,32) tip :=
    walk.mono fun _ _ e => ⟨includeSite e.1, includeSite e.2.1, e.2.2⟩
  exact (path.step two_jumps.1).step two_jumps.2.1

/-- Even if the composite itself is forbidden as a finish, the next
    jump reaches a genuine finish. It is also the first point of the
    six-point crossing at radii 46 and 58. -/
theorem false_positive :
    ¬ wide.crossing ∧ Crossing (Edge Plus 4) wide.inner wide.outer ∧
    Four.shell.inner nextStart := by
  have first : narrow.inner (15,32) := route_valid.1
  have last : wide.outer nextStart := (collars nextStart).2.mp (by decide)
  exact ⟨no_span, ⟨(15,32), nextStart, (same_starts _).mp first, last, augmented_walk⟩,
    Four.six_points.1⟩

theorem changed_answer :
    ¬ Crosses (Oct GPrime) 4 35 48 ∧ Crosses (Oct Granted) 4 35 48 := by
  obtain ⟨no, ⟨s, p, hs, hp, walk⟩, _⟩ := false_positive
  exact ⟨fun h => no ((gaussian_crosses_iff_octant 4 35 48).mpr h),
    s, p, (plus_starts _).mpr hs, (plus_finishes _).mpr (.inl hp), walk⟩

theorem false_origin :
    OriginReach Granted 4 nextStart ∧ ¬ OriginReach GPrime 4 nextStart := by
  have route : OriginReach Granted 4 tip := Four.endpoint.1.mono fun _ _ e =>
    ⟨e.1.imp_right Or.inl, e.2.1.imp_right Or.inl, e.2.2⟩
  have jump {p q : Point} (e : Edge Plus 4 p q) :
      Edge (fun z => z = (0,0) ∨ Granted z) 4 p q :=
    ⟨.inr e.1.1.1, .inr e.2.1.1.1, e.2.2⟩
  refine ⟨(route.step (jump two_jumps.1)).step (jump two_jumps.2.1), ?_⟩
  intro path
  exact (by decide : ¬ normSq nextStart ≤ 2053) (Four.upper path)

/-! ## Exactly which points were gained? -/

def enlarged := extra :: sites

def gained := extra :: nextStart :: (20,41) :: reached

theorem enlarged_iff (p : Point) : p ∈ enlarged ↔ Plus p := by
  rw [enlarged, List.mem_cons, sites_iff, plus_iff, or_comm]

def ArrivedPlus (p : Point) := ∃ s, wide.inner s ∧ Reach (Edge Plus 4) s p

private theorem closed (hp : p ∈ gained) (e : Edge Plus 4 p q) : q ∈ gained := by
  have newOnly : ∀ p ∈ ([extra, nextStart, (20,41)] : List Point), ∀ q ∈ enlarged,
      distSq p q ≤ 4 → q ∈ gained := by decide +kernel
  by_cases old : p ∈ reached
  · obtain ⟨s, hs, path⟩ := (reached_iff p).mp old
    rcases (plus_iff _).mp e.2.1 with hq | rfl
    · have here : wide.graph.point p := by
        cases path with
        | refl => exact hs.1
        | step _ step => exact step.2.1
      have mem := (reached_iff q).mpr ⟨s, hs, path.step ⟨here, hq, e.2.2⟩⟩
      simp [gained, mem]
    · exact List.mem_cons_self
  · have fresh : p ∈ ([extra, nextStart, (20,41)] : List Point) := by
      simpa [gained, old] using hp
    exact newOnly _ fresh _ ((enlarged_iff _).mpr e.2.1) e.2.2.2

theorem gained_iff (p : Point) : ArrivedPlus p ↔ p ∈ gained := by
  have old {p : Point} (hp : p ∈ reached) : ArrivedPlus p := by
    obtain ⟨s, start, path⟩ := (reached_iff p).mp hp
    exact ⟨s, start, path.mono fun _ _ e =>
      ⟨(plus_iff _).mpr (.inl e.1), (plus_iff _).mpr (.inl e.2.1), e.2.2⟩⟩
  constructor
  · rintro ⟨s, hs, path⟩
    induction path with
    | refl =>
      have h := (reached_iff s).mpr ⟨s, hs, .refl⟩
      simp [gained, h]
    | step _ e ih => exact closed ih e
  · intro hp
    obtain ⟨s, hs, path⟩ := old (p := tip) (by decide)
    have toExtra := path.step two_jumps.1
    simp only [gained, List.mem_cons] at hp
    rcases hp with rfl | rfl | rfl | h
    · exact ⟨s, hs, toExtra⟩
    · exact ⟨s, hs, toExtra.step two_jumps.2.1⟩
    · have edge := (new_neighbours (20,41)).mpr (by decide)
      exact ⟨s, hs, toExtra.step (edge_symm _ _ _ _ edge)⟩
    · exact old h

theorem genuine_finish (p : Point) : ArrivedPlus p ∧ wide.outer p ↔ p = nextStart := by
  have check : ∀ p ∈ gained, p ∈ sites.filter finishes ↔ p = nextStart := by decide +kernel
  rw [gained_iff, ← (collars _).2]
  exact ⟨fun ⟨h, out⟩ => (check p h).mp out, by rintro rfl; decide⟩

/-! ## Counting undirected jumps

List the earlier point first, comparing x then y. Each edge has a
unique orientation. Test the cheap horizontal bound before squaring.
-/

def Earlier (p q : Point) : Prop := p.1 < q.1 ∨ (p.1 = q.1 ∧ p.2 < q.2)

private instance (p q : Point) : Decidable (Earlier p q) := by
  unfold Earlier
  infer_instance

theorem orientation (ne : p ≠ q) : Earlier p q ↔ ¬ Earlier q p := by
  have diff : p.1 ≠ q.1 ∨ p.2 ≠ q.2 := by
    by_cases h : p.1 = q.1
    · exact .inr fun eq => ne (Prod.ext h eq)
    · exact .inl h
  unfold Earlier
  omega

private def pairs (xs ys : List Point) :=
  xs.flatMap fun p =>
    (ys.filter fun q => decide (Earlier p q ∧ q.1 ≤ p.1 + 2 ∧ distSq p q ≤ 4)).map
      fun q => (p,q)

def jumps (xs : List Point) := pairs xs xs

private theorem mem_pairs {xs ys : List Point} :
    (p,q) ∈ pairs xs ys ↔ p ∈ xs ∧ q ∈ ys ∧ Earlier p q ∧ distSq p q ≤ 4 := by
  simp only [pairs, List.mem_flatMap, List.mem_map, List.mem_filter, decide_eq_true_eq]
  constructor
  · rintro ⟨_, a, _, ⟨b, c, _, d⟩, eq⟩
    cases eq
    exact ⟨a, b, c, d⟩
  · rintro ⟨a, b, c, d⟩
    have := (bounds_of_distSq (C := 2) (by decide) (by decide) d).1
    exact ⟨p, a, q, ⟨b, c, by omega, d⟩, rfl⟩

private theorem pairs_nodup {xs ys : List Point} (a : xs.Nodup) (b : ys.Nodup) :
    (pairs xs ys).Nodup := by
  induction xs with
  | nil => exact List.Pairwise.nil
  | cons x xs ih =>
    obtain ⟨absent, rest⟩ := List.nodup_cons.mp a
    rw [pairs, List.flatMap_cons, List.nodup_append]
    refine ⟨?_, ih rest, ?_⟩
    · apply List.pairwise_map.mpr
      exact List.Pairwise.imp (fun h eq => h (congrArg Prod.snd eq))
        (b.sublist List.filter_sublist)
    · intro e he u hu eq
      obtain ⟨y, _, rfl⟩ := List.mem_map.mp he
      subst u
      exact absent (mem_pairs.mp hu).1

theorem jumps_iff {xs : List Point} {V : Point → Prop} (all : ∀ p, p ∈ xs ↔ V p) :
    (p,q) ∈ jumps xs ↔ Edge V 4 p q ∧ Earlier p q := by
  rw [jumps, mem_pairs, all, all]
  constructor
  · rintro ⟨a, b, order, jump⟩
    refine ⟨⟨a, b, ?_, jump⟩, order⟩
    rintro rfl
    unfold Earlier at order
    omega
  · exact fun ⟨e, order⟩ => ⟨e.1, e.2.1, order, e.2.2.2⟩

theorem jumps_nodup {xs : List Point} (h : xs.Nodup) : (jumps xs).Nodup :=
  pairs_nodup h h

theorem unordered {xs : List Point} {V : Point → Prop} (all : ∀ p, p ∈ xs ↔ V p) :
    Edge V 4 p q ↔ (p,q) ∈ jumps xs ∨ (q,p) ∈ jumps xs := by
  rw [jumps_iff all, jumps_iff all]
  constructor
  · intro e
    by_cases order : Earlier q p
    · exact .inr ⟨edge_symm _ _ _ _ e, order⟩
    · exact .inl ⟨e, (orientation e.2.2.1).mpr order⟩
  · exact fun h => h.elim And.left (fun h => edge_symm _ _ _ _ h.1)

/-- Split the kernel computation into two batches of first endpoints.
    Each batch still tests every possible second endpoint. -/
private theorem batches {xs : List Point} (a b : Nat)
    (left : (pairs (xs.take 32) xs).length = a)
    (right : (pairs (xs.drop 32) xs).length = b) : (jumps xs).length = a+b := by
  have split : jumps xs = pairs (xs.take 32) xs ++ pairs (xs.drop 32) xs := by
    unfold jumps pairs
    rw [← List.flatMap_append, List.take_append_drop]
  rw [split, List.length_append, left, right]

private theorem small_left : (pairs (small.take 32) small).length = 25 := by decide +kernel
private theorem small_right : (pairs (small.drop 32) small).length = 25 := by decide +kernel
theorem small_edges : (jumps small).length = 50 :=
  batches 25 25 small_left small_right

private theorem wide_left : (pairs (sites.take 32) sites).length = 26 := by decide +kernel
private theorem wide_right : (pairs (sites.drop 32) sites).length = 33 := by decide +kernel
theorem wide_edges : (jumps sites).length = 59 :=
  batches 26 33 wide_left wide_right

private theorem plus_left : (pairs (enlarged.take 32) enlarged).length = 27 := by decide +kernel
private theorem plus_right : (pairs (enlarged.drop 32) enlarged).length = 35 := by decide +kernel
theorem plus_edges : (jumps enlarged).length = 62 :=
  batches 27 35 plus_left plus_right

theorem narrow_inventory :
    small.Nodup ∧ small.length = 63 ∧
    (small.filter starts).length = 9 ∧ (small.filter finish47).length = 12 ∧
    reached.Nodup ∧ reached.length = 34 ∧
    (reached.erase tip).Nodup ∧ (reached.erase tip).length = 33 := by
  obtain ⟨nd, _, nr, len, _⟩ := inventory
  exact ⟨nd.sublist List.filter_sublist, by decide, by decide, by decide, nr, len, nr.erase _,
    by decide⟩

theorem wide_inventory :
    sites.Nodup ∧ sites.length = 71 ∧
    (sites.filter starts).length = 9 ∧ (sites.filter finishes).length = 14 ∧
    enlarged.Nodup ∧ enlarged.length = 72 ∧
    gained.Nodup ∧ gained.length = 37 := by
  obtain ⟨nd, n, nr, _, a, b, _⟩ := inventory
  refine ⟨nd, n, a, b, List.nodup_cons.mpr ⟨by decide, nd⟩, by decide, ?_, by decide⟩
  exact List.nodup_cons.mpr ⟨by decide, List.nodup_cons.mpr
    ⟨by decide, List.nodup_cons.mpr ⟨by decide, nr⟩⟩⟩

def remaining := (jumps small).erase (hinge, tip)

theorem remaining_iff : (p,q) ∈ remaining ↔ Broken p q ∧ Earlier p q := by
  have nd := jumps_nodup narrow_inventory.1
  rw [remaining, nd.mem_erase_iff, jumps_iff small_iff]
  constructor
  · rintro ⟨ne, e, order⟩
    refine ⟨⟨e, ?_⟩, order⟩
    rintro (⟨rfl, rfl⟩ | ⟨rfl, rfl⟩)
    · exact ne rfl
    · exact (by decide : ¬ Earlier tip hinge) order
  · rintro ⟨⟨e, omitted⟩, order⟩
    refine ⟨?_, e, order⟩
    intro eq
    exact omitted (.inl ⟨congrArg Prod.fst eq, congrArg Prod.snd eq⟩)

theorem missing_one : remaining.Nodup ∧ remaining.length = 49 := by
  have present : (hinge, tip) ∈ jumps small :=
    (jumps_iff small_iff).mpr ⟨(neighbour _).mpr rfl, by decide⟩
  refine ⟨(jumps_nodup narrow_inventory.1).erase _, ?_⟩
  rw [remaining, List.length_erase_of_mem present, small_edges]

end TileOp.Annulus.FourLoss
