import TileOp.Collar32
import TileOp.LargeExamples

/-!
# From the origin to radius 24,289,458 at K = 34

What changes at radius 101 when 32 becomes 34? One prime joins the
collar. It has a short jump to an old member. This settles all the
starting marks without reading any tile report.

For a census we use the local summaries in Source32.Census. The outer
circle was chosen just beyond one jump from a candidate endpoint.
If the largest norm in the selected summaries is that of this point,
the scan is already negative. There is no separate assumption about
the component of the origin.
-/

namespace TileOp.Source34

open Radial Boundary OctantCount Overgraph Source32.Census

def shell : Annulus :=
  ⟨34, 101, 24289458, 256, by decide, by decide, by decide,
    by change 2 * Grid.floorRoot 34 < 256
       rw [show Grid.floorRoot 34 = 5 from Annulus.margin_eq (by decide) (by decide)]
       decide, by decide⟩

theorem arithmetic : shell.ArithmeticDomain := by
  have m : shell.C = 5 := Annulus.margin_eq (by decide) (by decide)
  exact ⟨by decide, by rw [m]; unfold Sieve.Supported; decide, by decide⟩

theorem columns : shell.columns = 67091 :=
  shell.columns_eq (m := 67090) (by decide) (by decide)

def tip : Point := (3587889, 24023000)
def extra : Point := (28, 103)

variable {p z : Point} {K n : Int}

theorem tip_data : Oct GPrime tip ∧ normSq tip = 589977476476321 :=
  ⟨⟨(gprime_fold _).mpr LargeExamples.k34.1, by decide⟩, by decide⟩

theorem collar_iff : SqrtSumLE n (101^2) 34 ↔ n ≤ 11412 := by
  have hi : SqrtSumLE 11412 (101^2) 34 := by decide
  have lo : ¬ SqrtSumLE 11413 (101^2) 34 := by decide
  constructor
  · intro h
    exact Int.le_of_not_gt (fun lt => lo (h.mono (by decide) (by decide)
      (by omega) (Int.le_refl _) (Int.le_refl _)))
  · exact fun h => hi.mono (by decide) (by decide) h (Int.le_refl _) (Int.le_refl _)

theorem outer_iff (hn : 0 ≤ n) :
    SqrtSumLE (24289458^2) n 34 ↔ 589977486672476 ≤ n := by
  have hi : SqrtSumLE (24289458^2) 589977486672476 34 := by decide
  have lo : ¬ SqrtSumLE (24289458^2) 589977486672475 34 := by decide
  constructor
  · intro h
    exact Int.le_of_not_gt (fun lt => lo (h.mono hn (by decide)
      (Int.le_refl _) (by omega) (Int.le_refl _)))
  · exact fun h => hi.mono (by decide) (by decide) (Int.le_refl _) h (Int.le_refl _)

/-- Both ambiguous integer norms are divisible by four. -/
theorem bands (n : Int) :
    (InnerBand 34 101 n ↔ n = 11412) ∧
    (OuterBand 34 24289458 n ↔ n = 589977486672476) := by
  have lo : Boundary.q 34 (101 ^ 2 - 1) = 1177 :=
    q_eq_of_squares (by decide) (by decide) (by decide)
  have hi : Boundary.q 34 (101 ^ 2) = 1177 :=
    q_eq_of_squares (by decide) (by decide) (by decide)
  have lo' : Boundary.q 34 (24289458 ^ 2) = 283261322 :=
    q_eq_of_squares (by decide) (by decide) (by decide)
  have hi' : Boundary.q 34 (24289458 ^ 2 + 1) = 283261322 :=
    q_eq_of_squares (by decide) (by decide) (by decide)
  rw [inner_band_iff (by decide) (by decide), outer_band_iff (by decide) (by decide),
    lo, hi, lo', hi']
  omega

theorem clean : Clean 34 101 24289458 := by
  intro p hp
  obtain ⟨i,o⟩ := bands (normSq p)
  rw [i,o]
  have := gprime_norm hp
  omega

theorem clearance :
    589977486672476 - normSq tip = 10196155 ∧
    SqrtSumLE (24289457^2) (normSq tip) 34 ∧
    ¬ SqrtSumLE (24289458^2) (normSq tip) 34 := by decide

/-- Population of the disk and annulus, irrespective of reachability.
    The only numerical inputs here are two ordinary prime counts. -/
theorem population (top : pi 1 589977769933764 = 8944826158404)
    (axis : pi 3 24289458 = 762326) :
    Counts (Disk 589977769933764) 8944826920731 ∧
    Counts (Ring (Oct GPrime) 101 24289458) 8944826920097 := by
  have size : G 589977769933764 = 8944826920731 := by
    have root : Grid.floorRoot 589977769933764 = 24289458 :=
      Annulus.margin_eq (by decide) (by decide)
    rw [G, root, top, axis]
    decide
  have h := annulus_count 101 24289458 (by decide)
  rw [show (24289458 : Nat) ^ 2 = 589977769933764 by decide,
    show (101 : Nat) ^ 2 - 1 = 10200 by decide, size, Replay32.omitted] at h
  exact ⟨size ▸ disk_count _, h⟩

/-! ## One more prime in the collar -/

theorem extra_data : Oct GPrime extra ∧ normSq extra = 11393 := by
  have prime : IsPrime 11393 :=
    prime_by_trial (m := 107) (by decide) (by decide) (by decide +kernel)
  exact ⟨⟨.inl ⟨by decide,by decide,prime⟩,by decide⟩,by decide⟩

private theorem height (h : Disk 11412 p) : p.2 < 107 := by
  apply Int.lt_of_not_ge
  intro bad
  have := sq_mono (by decide : (0 : Int) ≤ 107) bad
  have := sq_nonneg p.1
  have low := h.2
  unfold normSq at low
  omega

/-- No axis square is in the added interval. Trial division checks
    the possible norms among the 37 new integers. The norm fixes the folded prime. -/
theorem new_point (h : Disk 11412 p) (lo : 11375 < normSq p) : p = extra := by
  have ht := height h
  have low := h.1.2
  have small := sq_mono (show (0 : Int) ≤ p.2 by omega) (show p.2 ≤ 106 by omega)
  have off : p.1 ≠ 0 := by
    intro eq
    unfold normSq at lo
    rw [eq] at lo
    omega
  have y : p.2 ≠ 0 := by omega
  have prime : IsPrime (normSq p).toNat :=
    (h.1.1.resolve_right fun a => a.elim (fun b => off b.1) (fun b => y b.1)).2.2
  have residue : (normSq p).toNat % 4 = 1 := by
    have pos := (gprime_norm h.1.1).resolve_left (by omega)
    have eq : (((normSq p).toNat % 4 : Nat) : Int) = 1 := by
      rw [Int.natCast_emod, Int.toNat_of_nonneg (normSq_nonneg _)]
      exact pos
    exact Int.ofNat_inj.mp eq
  have possibilities : ∀ i : Fin 37, (11376 + i.val) % 4 = 1 →
      11376 + i.val = 11393 ∨ ∃ d : Fin 32, 2 ≤ d.val ∧ d.val ∣ 11376 + i.val := by
    decide +kernel
  have high := h.2
  let i : Fin 37 := ⟨(normSq p).toNat - 11376, by omega⟩
  have eq : 11376 + i.val = (normSq p).toNat := by dsimp [i]; omega
  have only := possibilities i
  rw [eq] at only
  specialize only residue
  rcases only with same | ⟨d,hd,div⟩
  · rw [← Int.ofNat_inj, Int.toNat_of_nonneg (normSq_nonneg _)] at same
    exact norm_unique h.1 extra_data.1 (same.trans extra_data.2.symm)
  · have := prime.2 d.val div
    omega

theorem extended : Disk 11412 p ↔ p = extra ∨ Disk 11375 p := by
  constructor
  · intro h
    by_cases lo : normSq p ≤ 11375
    · exact .inr ⟨h.1,lo⟩
    exact .inl (new_point h (by omega))
  · rintro (rfl | h)
    · exact ⟨extra_data.1,by decide⟩
    exact ⟨h.1, Int.le_trans h.2 (by decide)⟩

theorem prefix_count : Counts (Disk 11412) 694 := by
  obtain ⟨xs,nd,mem,len⟩ := Source32.disk_count
  refine ⟨extra :: xs, List.nodup_cons.mpr ⟨?_,nd⟩, ?_, by rw [List.length_cons, len]⟩
  · exact fun h => (by decide : ¬ normSq extra ≤ (11375 : Nat)) ((mem extra).mp h).2
  · intro z
    rw [List.mem_cons,mem,extended]

theorem inner_iff : shell.inner p ↔ p = extra ∨ Collar32.Strip p := by
  change Inner (Oct GPrime) 34 101 24289458 p ↔ _
  rw [Inner,Ring,collar_iff]
  constructor
  · rintro ⟨⟨prime,low,_⟩,hi⟩
    exact (extended.mp ⟨prime,hi⟩).imp_right fun h => ⟨prime,low,h.2⟩
  · rintro (rfl | ⟨prime,low,hi⟩)
    · exact ⟨⟨extra_data.1,by decide,by decide⟩,by decide⟩
    exact ⟨⟨prime,low,by omega⟩,by omega⟩

theorem collar_count : Counts shell.inner 60 := by
  refine ⟨extra :: Collar32.path,List.nodup_cons.mpr ⟨?_,Collar32.path_data.2.1⟩,?_,rfl⟩
  · decide
  · intro p
    rw [List.mem_cons,Collar32.mem_path,inner_iff]

theorem interior : Counts (Disk 10200) 634 := Replay32.omitted_disk

private theorem neighbour : Collar32.Strip (27,100) :=
  Collar32.mem_path.mp (by decide)

/-- The new mark appears one integer earlier, at 33. The prime was
    already in a marked component at 32 via the jump from (27,100). -/
theorem new_mark :
    ¬ SqrtSumLE (normSq extra) (101^2) 32 ∧
    SqrtSumLE (normSq extra) (101^2) 33 ∧
    Arrived (Oct GPrime) 32 101 24289458 extra := by
  have old := (Collar32.strip_iff (R := 24289458) (by decide)).mp neighbour
  have here : Ring (Oct GPrime) 101 24289458 extra := ⟨extra_data.1,by decide,by decide⟩
  exact ⟨by decide,by decide,here,_,old,Reach.single ⟨old.1,here,by decide,by decide⟩⟩

theorem same_marks : Inner (Oct GPrime) 33 101 24289458 p ↔ shell.inner p := by
  constructor
  · rintro ⟨site,mark⟩
    exact ⟨site,mark.mono (sq_nonneg _) (by decide) (Int.le_refl _) (Int.le_refl _) (by decide)⟩
  · intro h
    refine ⟨h.1,?_⟩
    rcases inner_iff.mp h with rfl | old
    · exact new_mark.2.1
    · exact (Source32.collar_iff.mpr old.2.2).mono (sq_nonneg _) (by decide)
        (Int.le_refl _) (Int.le_refl _) (by decide)

/-- Every one of the 694 primes has a strictly outward walk from
    zero, already at squared jump 26. The extra jump costs 10. -/
theorem outward_route (hk : 26 ≤ K) (h : Disk 11412 p) :
    Reach (fun x y => Edge (fun u => u = (0,0) ∨ Disk 11412 u) K x y ∧
      normSq x < normSq y) (0,0) p := by
  have lift {u : Point} (hu : u = (0,0) ∨ Disk 11375 u) :
      u = (0,0) ∨ Disk 11412 u := hu.imp_right fun a => extended.mpr (.inr a)
  have old {u : Point} (hu : Disk 11375 u) :
      Reach (fun x y => Edge (fun v => v = (0,0) ∨ Disk 11412 v) K x y ∧
        normSq x < normSq y) (0,0) u :=
    (Source32.outward_route hk hu).mono fun _ _ e =>
      ⟨⟨lift e.1.1,lift e.1.2.1,e.1.2.2⟩,e.2⟩
  rcases extended.mp h with rfl | before
  · have near : Disk 11375 (27,100) := ⟨neighbour.1,neighbour.2.2⟩
    exact (old near).step ⟨⟨lift (.inr near),.inr h,by decide,
      Int.le_trans (by decide) hk⟩,by decide⟩
  exact old before

theorem prefix_reached (h : Disk 11412 p) : OriginReach GPrime 34 p :=
  (outward_route (by decide) h).mono fun _ _ e =>
    ⟨e.1.1.imp_right (fun t => t.1.1),e.1.2.1.imp_right (fun t => t.1.1),e.1.2.2⟩

private theorem before {u : Point} (a : Collar32.Strip u) : shell.inner u :=
  inner_iff.mpr (.inr a)

private theorem newcomer : shell.inner extra := inner_iff.mpr (.inl rfl)

theorem connected (hk : 26 ≤ K) (a : shell.inner p) (b : shell.inner z) :
    Reach (Edge shell.inner K) p z := by
  have from_neighbour {u : Point} (h : shell.inner u) :
      Reach (Edge shell.inner K) (27,100) u := by
    rcases inner_iff.mp h with rfl | old
    · exact Reach.single ⟨before neighbour,newcomer,by decide,Int.le_trans (by decide) hk⟩
    · exact (Collar32.connected hk neighbour old).mono fun _ _ e =>
        ⟨before e.1,before e.2.1,e.2.2⟩
  exact ((from_neighbour a).symm (fun _ _ e =>
    ⟨e.2.1,e.1,Ne.symm e.2.2.1,by rw [distSq_symm]; exact e.2.2.2⟩)).trans (from_neighbour b)

/-- Replacing the new point by its neighbour cannot lengthen a
    legal jump at K = 34 from any of the 59 old collar sites. -/
private def back (x : Point) := if x = extra then (27,100) else x

private theorem fixed (a : Collar32.Strip p) : back p = p := by
  unfold back
  rw [if_neg]
  intro eq
  rw [eq] at a
  exact (by decide : ¬ normSq extra ≤ 11375) a.2.2

private theorem back_step (a : shell.inner p) (b : shell.inner z)
    (small : distSq p z ≤ 34) : distSq (back p) (back z) ≤ distSq p z := by
  have check : ∀ u ∈ Collar32.path,
      distSq extra u ≤ 34 → distSq (27,100) u ≤ distSq extra u := by decide +kernel
  rcases inner_iff.mp a with rfl | x <;> rcases inner_iff.mp b with rfl | y
  · decide
  · rw [fixed y]
    exact check _ (Collar32.mem_path.mpr y) small
  · rw [fixed x, distSq_symm, distSq_symm p]
    exact check _ (Collar32.mem_path.mpr x) (by rw [distSq_symm]; exact small)
  · rw [fixed x, fixed y]
    exact Int.le_refl _

/-- With all 60 sites held fixed the first connected graph is
    still the one at squared jump 26. -/
theorem threshold :
    (∀ x y, shell.inner x → shell.inner y → Reach (Edge shell.inner K) x y) ↔ 26 ≤ K := by
  constructor
  · intro all
    by_cases big : 26 ≤ K
    · exact big
    have maps {x : Point} (h : shell.inner x) : Collar32.Strip (back x) := by
      rcases inner_iff.mp h with rfl | old
      · exact neighbour
      · rwa [fixed old]
    apply Collar32.threshold.mp
    intro x y a b
    have walk := all _ _ (before a) (before b)
    rw [← fixed a, ← fixed b]
    apply walk.map
    intro u v e
    by_cases same : back u = back v
    · rw [same]
      exact .refl
    exact Reach.single ⟨maps e.1,maps e.2.1,same,Int.le_trans
      (back_step e.1 e.2.1 (Int.le_trans e.2.2.2 (by omega))) e.2.2.2⟩
  · exact fun hk _ _ => connected hk

/-! ## A single inner label, before the first merge -/

def first : shell.Tile :=
  ⟨0,0,0,103,by unfold Grid.InOctant; decide,
    by unfold Grid.Band; decide,by unfold Grid.Band; decide⟩

theorem first_job : first.col = 0 ∧ first.row = 0 ∧ first.number = 0 := by
  refine ⟨rfl,rfl,?_⟩
  unfold Grid.Job.number
  change 0 + (0 - _) = 0
  omega

theorem owned (h : shell.inner p) : Owns shell first p := by
  have high := height ⟨h.1.1,collar_iff.mp h.2⟩
  have ord := h.1.1.2
  change 0 * 256 ≤ p.1.toNat ∧ p.1.toNat < (0+1) * 256 ∧
    0 * 256 ≤ p.2.toNat ∧ p.2.toNat < (0+1) * 256
  omega

private theorem site (h : shell.inner p) :
    shell.graph.point p ∧ shell.graph.halo first p :=
  ⟨h.1,shell.valid.inside _ _ (proper shell (owned h))⟩

theorem unique_halo {t : shell.Tile} (h : shell.inner p) (inside : shell.graph.halo t p) :
    t = first := by
  have high := height ⟨h.1.1,collar_iff.mp h.2⟩
  have ord := h.1.1.2
  change Grid.Halo 256 shell.C t.col t.row p.1.toNat p.2.toNat at inside
  have margin : shell.C = 5 := Annulus.margin_eq (by decide) (by decide)
  rw [margin] at inside
  unfold Grid.Halo Grid.WideBand at inside
  apply Grid.Job.ext
  · change t.col = 0
    omega
  · change t.row = 0
    omega

variable (A : shell.Reports)

theorem same_label (a : shell.inner p) (b : shell.inner z) :
    label shell A first p = label shell A first z := by
  have walk : Reach (shell.graph.induced (shell.graph.halo first)) p z :=
    (connected (K := 34) (by decide) a b).mono fun _ _ e =>
      ⟨(site e.1).2,(site e.2.1).2,e.1.1,e.2.1.1,e.2.2⟩
  rw [Local.clip shell.graph (K := shell.K) rfl] at walk
  have same := (Local.labels_iff ((A.bits first).scan_pass shell.bound)
    (A.bits first).index_inj (site a) (site b)).mpr walk
  exact congrArg (A.dense shell.inner shell.outer first) same

theorem one_label :
    ∃ n : Nat, 0 < n ∧
      (∀ p, shell.inner p → label shell A first p = n) ∧
      ∀ t j, A.markBit shell.inner shell.outer shell.inner t j = true ↔
        t = first ∧ j + 1 = n := by
  have listed := ((A.bits first).sites_mem extra).mpr (site newcomer)
  have keep : A.retained shell.inner shell.outer first
      (Local.rootAt shell.graph shell.K shell.C A.bits first extra) :=
    ⟨extra,listed,rfl,.inl newcomer⟩
  refine ⟨label shell A first extra,?_,fun _ h => same_label A h newcomer,?_⟩
  · rw [label,A.dense_rank shell.inner shell.outer keep]
    omega
  · intro t j
    rw [A.markBit_iff]
    constructor
    · rintro ⟨x,seen,inner,eq⟩
      have atFirst := unique_halo inner (((A.bits t).sites_mem x).mp seen).2
      subst t
      exact ⟨rfl,eq.symm.trans (same_label A inner newcomer)⟩
    · rintro ⟨rfl,eq⟩
      exact ⟨extra,listed,newcomer,eq.symm⟩

/-! ## Transferring the annular census to the origin -/

abbrev Source := Arrived (Oct GPrime) 34 101 24289458

def Component (p : Point) : Prop := Oct GPrime p ∧ OriginReach GPrime 34 p

def Negative : Prop := shell.Reported 67091 false

theorem negative_iff : Negative ↔ ¬ Crosses (Oct GPrime) 34 101 24289458 := by
  unfold Negative
  rw [← columns]
  refine ⟨shell.reported_negative,fun no => (shell.reported_complete false).mpr ?_⟩
  exact ⟨fun impossible => False.elim (Bool.false_ne_true impossible),
    fun yes => False.elim (no ((gaussian_crosses_iff_octant _ _ _).mp yes))⟩

/-- Strict enclosure requires only a complete negative with exact
    mathematical reports. Neither count nor maximum is needed. -/
theorem strict (negative : Negative) (h : OriginReach GPrime 34 p) :
    normSq p < 589977486672476 := by
  have clear := gaussian_barrier (by decide) (by decide) (by decide) (by decide)
    (negative_iff.mp negative) h
  exact Int.lt_of_not_ge fun high => clear ((outer_iff (normSq_nonneg p)).mpr high)

theorem first_radius (R : Nat) :
    ¬ SqrtSumLE ((R : Int)^2) (normSq tip) 34 ↔ 24289458 ≤ R := by
  constructor
  · intro miss
    apply Nat.le_of_not_gt
    intro small
    exact miss (clearance.2.1.mono (normSq_nonneg _) (by decide)
      (sq_mono (Int.natCast_nonneg _) (by omega)) (Int.le_refl _) (Int.le_refl _))
  · intro big hit
    exact clearance.2.2 (hit.mono (normSq_nonneg _) (by decide)
      (sq_mono (by decide) (by omega)) (Int.le_refl _) (Int.le_refl _))

theorem source_reached (h : Source p) : Component p := by
  obtain ⟨hp,_,entry,path⟩ := h
  have origin := prefix_reached ⟨entry.1.1,collar_iff.mp entry.2⟩
  refine ⟨hp.1,origin.trans ?_⟩
  exact path.mono fun _ _ e => ⟨.inr e.1.1.1,.inr e.2.1.1.1,e.2.2⟩

/-- Re-entering the central disk is allowed. The first step back
    into the annulus supplies a new inner mark. -/
theorem last_entry (negative : Negative) (path : SeedReach (Oct GPrime) 34 p) :
    normSq p < 101^2 ∨ Source p := by
  induction path with
  | refl => exact .inl (by decide)
  | @step x y route e ih =>
    by_cases low : normSq y < 101^2
    · exact .inl low
    have full := origin_of_seed (by decide) (seed_of_octant (route.step e))
    have high := strict negative full
    have here : Ring (Oct GPrime) 101 24289458 y := ⟨e.2.1,by omega,by omega⟩
    refine .inr ⟨here,?_⟩
    rcases ih with below | ⟨was,z,hz,through⟩
    · exact ⟨y,inner_of_witness here below (by rw [distSq_symm]; exact e.2.2.2),.refl⟩
    · exact ⟨z,hz,through.step ⟨was,here,e.2.2⟩⟩

theorem split (negative : Negative) (p : Point) :
    Component p ↔ Disk 10200 p ∨ Source p := by
  constructor
  · rintro ⟨hp,route⟩
    have same := norm_unique ⟨(gprime_fold _).mpr hp.1,fold_octant p⟩ hp (normSq_fold p)
    have path := (origin_iff_octant_seed (by decide) (prime_nonzero hp.1)).mp route
    rw [same] at path
    exact (last_entry negative path).imp_left fun l => ⟨hp,by omega⟩
  · rintro (⟨hp,low⟩ | h)
    · exact ⟨hp,prefix_reached ⟨hp,by omega⟩⟩
    · exact source_reached h

theorem shell_iff (negative : Negative) (hp : shell.graph.point p) :
    OriginReach GPrime 34 p ↔ Source p := by
  have low : 101^2 ≤ normSq p := hp.2.1
  exact ⟨fun h => ((split negative p).mp ⟨hp.1,h⟩).resolve_left (fun ⟨_,u⟩ => by omega),
    fun h => (source_reached h).2⟩

theorem component_count {m : Nat} (negative : Negative) (count : Counts Source m) :
    Counts Component (634 + m) := by
  obtain ⟨inside,ni,hi,li⟩ := interior
  obtain ⟨outside,no',ho,lo⟩ := count
  refine ⟨inside ++ outside,List.nodup_append.mpr ⟨ni,no',?_⟩,?_,?_⟩
  · intro p hp z hz eq
    subst z
    have := ((hi p).mp hp).2
    have := ((ho p).mp hz).1.2.1
    omega
  · intro p
    rw [List.mem_append,hi,ho,split negative]
  · rw [List.length_append,li,lo]

/-- The extra prime alone seeds the same set as all 60 inner marks. -/
theorem single_source :
    Source p ↔ shell.graph.point p ∧ Reach shell.graph.edge extra p := by
  constructor
  · rintro ⟨last,x,a,path⟩
    have walk : Reach shell.graph.edge extra x :=
      (connected (K := 34) (by decide) newcomer a).mono fun _ _ e =>
        ⟨e.1.1,e.2.1.1,e.2.2⟩
    exact ⟨last,walk.trans path⟩
  · rintro ⟨last,path⟩
    exact ⟨last,extra,newcomer,path⟩

/-- Comparison with a whole-disk walk from 1+i. Apply the strict
    bound to each successive prefix to keep the walk in the disk. -/
theorem disk_component (negative : Negative) :
    SeedReach (Disk 589977769933764) 34 = Component := by
  have keep {x : Point} (path : SeedReach (Oct GPrime) 34 x) :
      SeedReach (Disk 589977769933764) 34 x := by
    have small {z : Point} (h : SeedReach (Oct GPrime) 34 z) : normSq z ≤ 589977769933764 :=
      Int.le_trans (Int.le_of_lt (strict negative
        (origin_of_seed (by decide) (seed_of_octant h)))) (by decide)
    induction path with
    | refl => exact .refl
    | step prior e ih =>
      exact ih.step ⟨⟨e.1,small prior⟩,⟨e.2.1,small (prior.step e)⟩,e.2.2⟩
  funext p
  apply propext
  constructor
  · intro path
    refine ⟨?_,origin_of_seed (by decide)
      (path.mono fun _ _ e => ⟨e.1.1.1,e.2.1.1.1,e.2.2⟩)⟩
    cases path with
    | refl => exact ⟨prime_one_add_i,by decide⟩
    | step _ e => exact e.2.1.1
  · rintro ⟨hp,h⟩
    have same := norm_unique ⟨(gprime_fold _).mpr hp.1,fold_octant p⟩ hp (normSq_fold p)
    exact same ▸ keep ((origin_iff_octant_seed (by decide) (prime_nonzero hp.1)).mp h)

/-! ## What the maximum in the local summaries would imply -/

/-- The largest source norm alone can certify a negative. The first
    possible outer mark would require a strictly larger integer. -/
theorem negative_of_bound (cap : ∀ p, Source p → normSq p < 589977486672476) :
    Negative := by
  apply negative_iff.mpr
  rintro ⟨x,y,a,b,path⟩
  exact (Int.not_le.mpr (cap y ⟨b.1,x,a,path⟩)) ((outer_iff (normSq_nonneg y)).mp b.2)

/-- Both endpoints are strict, in trillionths of a unit. -/
theorem enclosure :
    24289451959159576723^2 < 10^24 * normSq tip ∧
    10^24 * normSq tip < 24289451959159576724^2 := by decide

/-- A complete negative, the count in the closed octant, a reached
    point of greatest norm and the full-plane interpretation. -/
structure Result (m : Nat) : Prop where
  negative : Negative
  count : Counts Component (634 + m)
  reached : OriginReach GPrime 34 tip
  maximum : ∀ z, OriginReach GPrime 34 z → normSq z ≤ normSq tip
  unique : ∀ z, OriginReach GPrime 34 z → normSq z = normSq tip → fold z = tip

/-- Every reflection and coordinate swap of the tip is reached. -/
theorem orbit {m : Nat} (h : Result m) :
    OriginReach GPrime 34 p ∧ normSq p = normSq tip ↔ fold p = tip := by
  constructor
  · exact fun a => h.unique p a.1 a.2
  · intro eq
    exact ⟨origin_unfold (by rw [eq]; exact h.reached),by rw [← normSq_fold p,eq]⟩

/-- The first negative at this fixed inner radius. Reaching the tip
    forces a crossing one integer radius earlier. -/
theorem crossing {m : Nat} (h : Result m) {R : Int} (outside : 101 < R) :
    Crosses GPrime 34 101 R ↔ R ≤ 24289457 := by
  rw [gaussian_crosses_iff_octant]
  constructor
  · intro yes
    apply Int.le_of_not_gt
    intro far
    exact negative_iff.mp h.negative
      (crossing_narrow (by decide) (by decide) (by decide) (by decide) (by omega) yes)
  · intro early
    by_cases apart : 107 ≤ R
    · have hit : Crosses (Oct GPrime) 34 101 24289457 := by
        apply Classical.byContradiction
        intro no
        exact gaussian_barrier (by decide) (by decide) (by decide) (by decide) no
          h.reached clearance.2.1
      have width := sq_mono (by decide : (0 : Int) ≤ 6) (show 6 ≤ R - 101 by omega)
      exact crossing_narrow (by decide) (by decide) outside (by omega) early hit
    · have a : Collar32.Strip (10,101) := Collar32.mem_path.mp (by decide)
      have site : Ring (Oct GPrime) 101 R (10,101) :=
        ⟨a.1,a.2.1,Int.le_trans (by decide : normSq (10,101) ≤ 102^2)
          (sq_mono (by decide) (by omega))⟩
      have last : SqrtSumLE (106^2) (normSq (10,101)) 34 := by decide
      exact ⟨_,_,⟨site,by decide⟩,⟨site,last.mono (normSq_nonneg _) (by decide)
        (sq_mono (by omega) (by omega)) (Int.le_refl _) (Int.le_refl _)⟩,.refl⟩

private theorem conclude {v : Totals} (stats : Measures Source v)
    (peak : v.peak = 589977476476321) : Result v.count := by
  obtain ⟨size,upper,hit⟩ := stats
  have cap (p : Point) (h : Source p) : normSq p ≤ normSq tip := by
    have high := upper p h
    rw [peak] at high
    rw [tip_data.2]
    exact high
  have negative := negative_of_bound fun p h => Int.lt_of_le_of_lt (cap p h) (by decide)
  have at_tip : Source tip := by
    rcases hit with zero | ⟨p,reached,eq⟩
    · omega
    · have same := norm_unique reached.1.1 tip_data.1 (by rw [eq,peak,tip_data.2]; decide)
      exact same ▸ reached
  have below (z : Point) (h : OriginReach GPrime 34 z) :
      normSq z < normSq tip ∨ Source (fold z) := by
    by_cases zero : z = (0,0)
    · subst z
      exact .inl (by decide)
    have route := (origin_iff_octant_seed (by decide) zero).mp h
    exact (last_entry negative route).imp_left fun low => by
      rw [normSq_fold] at low
      exact Int.lt_trans low (by decide)
  refine ⟨negative,component_count negative size,(source_reached at_tip).2,?_,?_⟩
  · intro p h
    rcases below p h with lt | outside
    · exact Int.le_of_lt lt
    · rw [← normSq_fold p]
      exact cap _ outside
  · intro p h eq
    have outside := (below p h).resolve_left (Int.not_lt.mpr (Int.le_of_eq eq.symm))
    exact norm_unique outside.1.1 tip_data.1 ((normSq_fold p).trans eq)

/-- Even without naming an endpoint, the selected summaries decide
    the crossing and, on a negative, the origin count. -/
theorem grouped_census {reports : shell.Reports} {groups : List (List (Item shell))}
    (good : Exact shell reports groups.flatten) :
    (Negative ↔ (total shell groups).peak < 589977486672476) ∧
    (Negative → Counts Component (634 + (total shell groups).count)) := by
  obtain ⟨size,upper,hit⟩ := grouped shell reports good
  refine ⟨⟨?_,?_⟩,fun neg => component_count neg size⟩
  · intro neg
    rcases hit with zero | ⟨p,h,eq⟩
    · rw [zero]
      decide
    · have bound := strict neg (source_reached h).2
      rw [eq] at bound
      exact Int.ofNat_lt.mp bound
  · intro small
    apply negative_of_bound
    intro p h
    exact Int.lt_of_le_of_lt (upper p h) (Int.ofNat_lt.mpr small)

/-- Each selected local group contributes once. No separate path to
    the named tip, global count or negative verdict is assumed. -/
theorem weighted_replay {reports : shell.Reports} {groups : List (List (Item shell))}
    (good : Exact shell reports groups.flatten)
    (peak : (total shell groups).peak = 589977476476321) :
    Result (total shell groups).count :=
  conclude (grouped shell reports good) peak

/-- An alternative starting from all 128 slots per tile, before
    selecting the contributing groups. Each local count and maximum
    must measure exactly the points owned by that tile and label. -/
theorem from_table {reports : shell.Reports} {rows : List (Item shell)}
    (distinct : (rows.map Item.key).Nodup)
    (fits : ∀ t, (reports.rootMask shell.inner shell.outer t).count true ≤ 128)
    (slots : ∀ t j, j < 128 → (t,j+1) ∈ rows.map Item.key)
    (truth : ∀ row ∈ rows, Measures (Contains shell reports row.key) row.value)
    (peak : (sum shell (contributing shell reports rows)).peak = 589977476476321) :
    Result (sum shell (contributing shell reports rows)).count :=
  conclude (exact_sum shell reports
    (exact_of_table shell reports distinct fits slots truth)) peak

end TileOp.Source34
