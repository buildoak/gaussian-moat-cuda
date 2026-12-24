import TileOp.Four

/-!
# Moving the outer circle by one unit

Keep K = 4, S = 5 and the inner radius 35. At outer radius 47 the
collar starts at 45. A route reaches the known farthest point (17,42).
At outer radius 48 the collar starts at 46. We exhaust the component
of *every* inner start in the larger annulus to prove the negative,
including the starting primes outside the origin component.

This gives two complete verdicts for the 256-byte mathematical reports.
The small inputs use exact prime masks and the two machine-word mark tests.
-/

namespace TileOp.Annulus.FourCut
open Radial

def narrow : Annulus :=
  ⟨4,35,47,5,by decide,by decide,by decide,
    by change 2 * Grid.floorRoot 4 < 5
       rw [margin_eq (n := 4) (c := 2) (by decide) (by decide)]
       decide, by decide⟩

def wide : Annulus :=
  ⟨4,35,48,5,by decide,by decide,by decide,
    by change 2 * Grid.floorRoot 4 < 5
       rw [margin_eq (n := 4) (c := 2) (by decide) (by decide)]
       decide, by decide⟩

/-! ## An independent finite check in the wider octant -/

def sites : List Point :=
  [(25,26), (25,28), (23,30), (29,30), (20,31), (26,31), (30,31), (15,32), (23,32),
   (27,32), (20,33), (28,33), (32,33), (9,34), (11,34), (15,34), (21,34), (29,34),
   (2,35), (8,35), (16,35), (18,35), (22,35), (24,35), (26,35), (1,36), (5,36),
   (19,36), (29,36), (2,37), (8,37), (18,37), (28,37), (30,37), (3,38), (7,38),
   (13,38), (15,38), (17,38), (23,38), (25,38), (10,39), (16,39), (1,40), (3,40),
   (11,40), (17,40), (23,40), (4,41), (14,41), (20,41), (5,42), (13,42), (17,42),
   (23,42), (0,43), (8,43), (10,43), (12,43), (9,44), (15,44), (19,44), (2,45),
   (8,45), (14,45), (16,45), (5,46), (11,46), (0,47), (2,47), (8,47)]

def reached : List Point :=
  [(17,42), (13,38), (17,40), (16,39), (15,38), (5,42), (17,38), (26,35), (4,41),
   (1,40), (18,37), (19,36), (24,35), (3,40), (18,35), (22,35), (7,38), (3,38),
   (16,35), (21,34), (8,37), (2,37), (15,34), (20,33), (25,28), (5,36), (1,36),
   (8,35), (2,35), (11,34), (9,34), (15,32), (20,31), (25,26)]

def route : List Point :=
  [(15,32), (15,34), (16,35), (18,35), (18,37), (17,38), (17,40), (17,42)]

/-- Compare the list against every lattice site in the bounding box.
    Check geometric conditions before testing primality. -/
private theorem complete :
    ∀ x y : Fin 49, x.val ≤ y.val → 35^2 ≤ x.val^2 + y.val^2 →
      x.val^2 + y.val^2 ≤ 48^2 → GPrime (x.val,y.val) → ((x.val,y.val) : Point) ∈ sites := by
  decide +kernel

theorem sites_iff (p : Point) : p ∈ sites ↔ wide.graph.point p := by
  constructor
  · have checked : ∀ q ∈ sites, Ring (Oct GPrime) 35 48 q := by
      unfold Ring Oct
      decide +kernel
    exact checked p
  · rintro ⟨⟨prime,xlo,xy⟩,lo,hi⟩
    change 35^2 ≤ normSq p at lo
    change normSq p ≤ 48^2 at hi
    have x := abs_bound_of_sq_le (v := 48) (u := p.1) (by decide)
      (by unfold normSq at hi; have := sq_nonneg p.2; omega)
    have y := abs_bound_of_sq_le (v := 48) (u := p.2) (by decide)
      (by unfold normSq at hi; have := sq_nonneg p.1; omega)
    have q : ((p.1.toNat,p.2.toNat) : Point) = p :=
      Prod.ext (by simp; omega) (by simp; omega)
    have eq : normSq p = ((p.1.toNat^2 + p.2.toNat^2 : Nat) : Int) := by
      conv => lhs; rw [← q]
      simp [normSq]
    have result := complete ⟨p.1.toNat,by omega⟩ ⟨p.2.toNat,by omega⟩
      (by simp; omega) (by simp; omega) (by simp; omega)
    simp only [q] at result
    exact result prime

def starts (p : Point) := decide (SqrtSumLE (normSq p) (35^2) 4)
def finishes (p : Point) := decide (SqrtSumLE (48^2) (normSq p) 4)

theorem collars (p : Point) :
    (p ∈ sites.filter starts ↔ wide.inner p) ∧
    (p ∈ sites.filter finishes ↔ wide.outer p) := by
  simp only [List.mem_filter, starts, finishes, decide_eq_true_eq, sites_iff]
  exact ⟨Iff.rfl,Iff.rfl⟩

def outside (p : Point) := decide (fold p ∉ Four.sites)

theorem outside_iff {p : Point} (hp : p ∈ sites) :
    outside p = true ↔ ¬ OriginReach GPrime 4 p := by
  have nonzero := prime_nonzero ((sites_iff p).mp hp).1.1
  simp [outside, Four.origin_iff,nonzero]

theorem inventory :
    sites.Nodup ∧ sites.length = 71 ∧ reached.Nodup ∧ reached.length = 34 ∧
    (sites.filter starts).length = 9 ∧ (sites.filter finishes).length = 14 ∧
    ((sites.filter starts).filter outside).length = 7 := by decide +kernel

/-- Read the list from its tail to its head. Each point is either a
    starting vertex or has a jump from a point already reached. -/
private def grows : List Point → Bool
  | [] => true
  | p :: ps => decide (p ∈ sites) &&
      (starts p || ps.any fun q => decide (distSq q p ≤ 4)) && grows ps

def Arrived (p : Point) : Prop := ∃ s, wide.inner s ∧ Reach wide.graph.edge s p

private theorem grows_sound {ps : List Point} (ok : grows ps = true)
    {p : Point} (hp : p ∈ ps) : wide.graph.point p ∧ Arrived p := by
  induction ps generalizing p with
  | nil => contradiction
  | cons x xs ih =>
    simp only [grows, Bool.and_eq_true, Bool.or_eq_true, List.any_eq_true, decide_eq_true_eq] at ok
    rcases List.mem_cons.mp hp with rfl | tail
    · have present := (sites_iff p).mp ok.1.1
      refine ⟨present,?_⟩
      rcases ok.1.2 with start | ⟨q,hq,near⟩
      · exact ⟨p,(collars p).1.mp (List.mem_filter.mpr ⟨ok.1.1,start⟩),.refl⟩
      obtain ⟨valid,s,hs,path⟩ := ih ok.2 hq
      by_cases same : q = p
      · exact ⟨s,hs,same ▸ path⟩
      exact ⟨s,hs,path.step ⟨valid,present,same,near⟩⟩
    · exact ih ok.2 tail

/-- Every possible start is included and no edge can leave the list. -/
private theorem closed :
    (∀ p ∈ sites, starts p = true → p ∈ reached) ∧
    ∀ p ∈ reached, ∀ q ∈ sites, distSq p q ≤ 4 → q ∈ reached := by decide +kernel

theorem reached_iff (p : Point) : p ∈ reached ↔ Arrived p := by
  constructor
  · exact fun h => (grows_sound (ps := reached) (by decide +kernel) h).2
  · rintro ⟨s,start,path⟩
    induction path with
    | refl =>
      obtain ⟨hs,mark⟩ := List.mem_filter.mp ((collars s).1.mpr start)
      exact closed.1 s hs mark
    | step _ edge ih =>
      exact closed.2 _ ih _ ((sites_iff _).mpr edge.2.1) edge.2.2.2

theorem farthest :
    (∀ p, Arrived p → normSq p ≤ 2053) ∧ Arrived (17,42) ∧ normSq (17,42) = 2053 := by
  have checked : ∀ p ∈ reached, normSq p ≤ 2053 := by decide +kernel
  exact ⟨fun p h => checked p ((reached_iff p).mpr h),
    (reached_iff _).mp (by decide +kernel),by decide⟩

/-- No start reaches the outer collar in the wider shell. -/
theorem no_span : ¬ wide.crossing := by
  intro path
  obtain ⟨p,q,hp,hq,walk⟩ := (gaussian_crosses_iff_octant 4 35 48).mp path
  have bound := farthest.1 q ⟨p,hp,walk⟩
  have bad : ¬ SqrtSumLE (48^2) 2053 4 := by decide
  exact bad (hq.2.mono (normSq_nonneg q) (by decide) (Int.le_refl _) bound (Int.le_refl _))

theorem route_valid : narrow.Witness route :=
  (narrow.checkSmall_iff route).mp (by decide +kernel)

theorem span : narrow.crossing := narrow.witness_crossing route_valid

theorem same_starts (p : Point) : narrow.inner p ↔ wide.inner p := by
  change Inner (Oct GPrime) 4 35 47 p ↔ Inner (Oct GPrime) 4 35 48 p
  constructor
  · rintro ⟨⟨v,lo,hi⟩,mark⟩
    exact ⟨⟨v,lo,Int.le_trans hi (by decide)⟩,mark⟩
  · rintro ⟨⟨v,lo,hi⟩,mark⟩
    refine ⟨⟨v,lo,?_⟩,mark⟩
    apply Int.le_of_not_gt
    intro beyond
    exact (by decide : ¬ SqrtSumLE (47^2) (35^2) 4)
      (mark.mono (sq_nonneg _) (by decide) (Int.le_of_lt beyond) (Int.le_refl _) (Int.le_refl _))

/-- At the same inner radius every still larger integer shell fails.
    This uses only containment of a crossing, without a monotonicity
    assumption on scans at translated radii. -/
theorem transition (R : Nat) (lo : 47 ≤ R) : Crosses GPrime 4 35 R ↔ R = 47 := by
  constructor
  · intro cross
    by_cases eq : R = 47
    · exact eq
    exact False.elim (no_span (crossing_narrow (by decide) (by decide)
      (by decide) (by decide) (by change (48 : Int) ≤ R; omega) cross))
  · rintro rfl
    exact span

/-! ## Counting the jobs -/

open Grid

def interval (R : Nat) : Nat → Nat × Nat
  | 0 | 1 | 2 => (6,9)
  | 3 => (5, if R = 47 then 8 else 9)
  | 4 => (4,8)
  | 5 => (4, if R = 47 then 7 else 8)
  | _ => (5,7)

private def touches (R i j : Nat) : Prop :=
  ∃ x y : Fin 6, InOctant 35 R (i*5+x.val) (j*5+y.val)

private theorem touch {R i j : Nat} (w : touches R i j) : Active 35 R 5 i j := by
  obtain ⟨x,y,h⟩ := w
  exact ⟨_,_,h,by unfold Band; omega⟩

private theorem selected (R i : Nat) (hR : R ∈ [47,48]) (hi : i < 7) :
    rows 35 R 5 i = some (interval R i) := by
  have inputs : ∀ r ∈ [47,48], ∀ k : Fin 7,
      let l := (interval r k.val).1
      let h := (interval r k.val).2
      0 < l ∧ touches r k.val l ∧ touches r k.val h ∧
      cornerScreen 35 r 5 k.val (l-1) = false ∧
      cornerScreen 35 r 5 k.val (h+1) = false := by
    unfold touches InOctant
    decide +kernel
  have hit (j : Nat) := exact_enumeration (r := 35) (R := R) (S := 5) (i := i)
    (j := j) (by simp at hR; omega) (by decide)
  obtain ⟨l,h,eq⟩ : ∃ l h, interval R i = (l,h) := ⟨_,_,rfl⟩
  have tests := inputs R hR ⟨i,hi⟩
  simp only [eq] at tests
  obtain ⟨pos, first, last, left, right⟩ := tests
  have a := (hit _).mpr (touch first)
  have b := (hit _).mpr (touch last)
  have c : ¬ selects (l-1) (rows 35 R 5 i) = true :=
    fun e => Bool.false_ne_true (left.symm.trans (corner_safe ((hit _).mp e)))
  have d : ¬ selects (h+1) (rows 35 R 5 i) = true :=
    fun e => Bool.false_ne_true (right.symm.trans (corner_safe ((hit _).mp e)))
  cases res : rows 35 R 5 i with
  | none => simp [res,selects] at a
  | some pair =>
    obtain ⟨x,y⟩ := pair
    simp only [res,selects,decide_eq_true_eq] at a b c d
    rw [eq,show x = l by omega,show y = h by omega]

theorem seven_columns : narrow.columns = 7 ∧ wide.columns = 7 :=
  ⟨narrow.columns_eq (m := 6) (by decide) (by decide),
   wide.columns_eq (m := 6) (by decide) (by decide)⟩

/-- The numbers of tile reports in the columns of §7.2. -/
theorem pile (R i : Nat) (hR : R ∈ [47,48]) (hi : i < 7) :
    height 35 R 5 i = (interval R i).2 + 1 - (interval R i).1 := by
  unfold height
  rw [selected R i hR hi]

theorem job_counts : jobCount 35 47 5 = 28 ∧ jobCount 35 48 5 = 30 := by
  have short : columnCount 47 5 = 7 := seven_columns.1
  have long : columnCount 48 5 = 7 := seven_columns.2
  have r (i : Nat) (hi : i < 7) := selected 47 i (by decide) hi
  have s (i : Nat) (hi : i < 7) := selected 48 i (by decide) hi

  simp only [jobCount, short, long, firstId, height,
    r 0 (by decide), r 1 (by decide), r 2 (by decide), r 3 (by decide),
    r 4 (by decide), r 5 (by decide), r 6 (by decide),
    s 0 (by decide), s 1 (by decide), s 2 (by decide), s 3 (by decide),
    s 4 (by decide), s 5 (by decide), s 6 (by decide)]
  decide +kernel

/-! ## Complete mathematical packets and verdicts -/

noncomputable def wire (a : Annulus) : a.Tile → Local.Packet.Wire :=
  a.ideal.emit a.wordInner a.wordOuter a.valid face (fun _ => True)

private structure Verified (a : Annulus) : Prop where
  accepted : ∀ t, Local.Packet.accepted (wire a t)
  complete : (a.decoded (wire a) a.columns).span ↔ a.crossing
  positive : ∀ n, (a.decoded (wire a) n).span → a.crossing

private theorem setup (a : Annulus) (hk : a.K = 4) (hs : a.S = 5) (hr : a.r = 35)
    (ho : a.R ≤ 48) : Verified a := by
  have h : a.C = 2 := by
    unfold Annulus.C
    rw [hk]
    exact margin_eq (by decide) (by decide)
  let c : a.Cover :=
    ⟨2,5,by decide,by unfold Annulus.pitch; rw [hs,h]; decide,by rw [hk]; decide⟩
  have fits : Sieve.Supported a.R a.S a.C := by
    rw [hs,h]
    unfold Sieve.Supported
    omega
  have bound : a.K ≤ 40 := by omega
  have mark : a.K ≤ (a.r : Int) ^ 2 := by rw [hk,hr]; decide
  have cap (t : a.Tile) : a.ideal.capacities a.innerTest a.outerTest face t :=
    c.capacities a.ideal (by change 5 * 5 ≤ 48; decide) _ _ t
  have eq : wire a = a.packets a.ideal (fun _ => True) :=
    a.word_packets _ _ fits bound
  have good (t : a.Tile) : Local.Packet.accepted (wire a t) := by
    rw [eq, a.packet_accepted]
    exact ⟨True.intro,cap t⟩
  refine ⟨good, a.word_complete _ _ fits bound mark (fun t => ⟨True.intro,cap t⟩), ?_⟩
  intro n claimed
  have decoded := a.decoded_prefix a.ideal (wire a) (fun _ => True) (n := n) mark
    (fun _ _ => congrFun eq _) (fun t _ => good t)
  exact a.positive _ (decoded.mp claimed)

private theorem short_check : Verified narrow :=
  setup narrow (by decide) (by decide) (by decide) (by decide)

private theorem long_check : Verified wide :=
  setup wide (by decide) (by decide) (by decide) (by decide)

theorem packets_accepted :
    (∀ t, Local.Packet.accepted (wire narrow t)) ∧
    (∀ t, Local.Packet.accepted (wire wide t)) :=
  ⟨short_check.accepted,long_check.accepted⟩

theorem packed_span : (narrow.decoded (wire narrow) 7).span := by
  rw [← seven_columns.1]
  exact short_check.complete.mpr span

theorem packed_moat : ¬ (wide.decoded (wire wide) 7).span := by
  rw [← seven_columns.2]
  exact fun h => no_span (long_check.complete.mp h)

theorem no_prefix (n : Nat) : ¬ (wide.decoded (wire wide) n).span :=
  fun h => no_span (long_check.positive n h)

/-- Apply the finite negative to all paths from the origin. The resulting
    radius bound is sharp to the next integer, since (17,42) is reachable. -/
theorem origin_bound :
    (∀ p, OriginReach GPrime 4 p → normSq p < 46^2) ∧
    OriginReach GPrime 4 (17,42) ∧ 45^2 < normSq (17,42) := by
  refine ⟨?_,Four.endpoint.1,by decide⟩
  intro p h
  have no : ¬ wide.crossing := by
    intro cross
    apply packed_moat
    rw [← seven_columns.2]
    exact long_check.complete.mpr cross
  have neg : ¬ (wide.scan wide.ideal wide.columns).span :=
    fun latch => no ((wide.exact_verdict wide.ideal).mp latch)
  exact below_square (ro := 48) (j := 2) (wide.barrier wide.ideal neg h)

end TileOp.Annulus.FourCut
