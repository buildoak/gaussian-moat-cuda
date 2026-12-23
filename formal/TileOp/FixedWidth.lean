import TileOp.FourLoss
import TileOp.Overgraph

/-!
# Moving both circles

Keep the squared jump bound 4 and the width 12. With inner radius
35 we have a crossing. With 36 through 42 we do not. With 43 through
46 we do again. This also holds for the packed mathematical reports.

For all eleven translated shells after the first we need only two
smaller barriers and one longer walk. We can move the inner circle
out to the last entry and the outer circle in to the first exit.
-/

namespace TileOp.Overgraph

open Radial

/-- Move just the inner circle. Any old target still inside the new
    ring stays reachable. If the old path dips below the new inner
    circle, restart it when it comes back up. -/
theorem Arrived.restrict_inner {P : Point → Prop} {K a r R : Int} {z : Point}
    (hk : 0 ≤ K) (ha : 0 ≤ a) (le : a ≤ r) (h : Arrived P K a R z)
    (keep : r ^ 2 ≤ normSq z) : Arrived P K r R z := by
  obtain ⟨wide,x,hx,walk⟩ := h
  clear wide
  induction walk with
  | refl =>
    have site : Ring P r R x := ⟨hx.1.1,keep,hx.1.2.2⟩
    exact ⟨site,x,⟨site,hx.2.mono (sq_nonneg _) hk
      (Int.le_refl _) (sq_mono ha le) (Int.le_refl _)⟩,.refl⟩
  | @step p q _ e ih =>
    have site : Ring P r R q := ⟨e.2.1.1,keep,e.2.1.2.2⟩
    by_cases low : normSq p < r ^ 2
    · exact ⟨site,q,inner_of_witness site low (by rw [distSq_symm]; exact e.2.2.2),.refl⟩
    · obtain ⟨prev,u,hu,path⟩ := ih (Int.le_of_not_gt low)
      exact ⟨site,u,hu,path.step ⟨prev,site,e.2.2⟩⟩

end TileOp.Overgraph

namespace TileOp.Radial

/-- Any crossing of [a,b] forces a crossing of [r,R] inside it,
    provided the latter is wider than one allowed jump. -/
theorem crossing_subannulus {P : Point → Prop} {K a r R b : Int}
    (hk : 0 ≤ K) (ha : 0 ≤ a) (lower : a ≤ r) (hr : 0 < r)
    (gap : r < R) (width : K < (R - r) ^ 2) (upper : R ≤ b)
    (h : Crosses P K a b) : Crosses P K r R := by
  apply crossing_narrow hk hr gap width upper
  obtain ⟨x,y,hx,hy,path⟩ := h
  have keep : r ^ 2 ≤ normSq y := by
    apply Int.le_of_not_gt
    intro inside
    exact Int.not_le.mpr width ((sqrtSumLE_radii hk hr gap).mp
      (hy.2.mono (normSq_nonneg _) hk (sq_mono (by omega) upper)
        (Int.le_of_lt inside) (Int.le_refl _)))
  obtain ⟨site,u,hu,walk⟩ := Overgraph.Arrived.restrict_inner hk ha lower
    ⟨hy.1,x,hx,path⟩ keep
  exact ⟨u,y,hu,⟨site,hy.2⟩,walk⟩

end TileOp.Radial

namespace TileOp.Annulus.FixedWidth

open Radial FourCut

/-- All the translations have the same spacing and width checks. -/
def shell (r : Nat) (lo : 35 ≤ r) : Annulus :=
  ⟨4,r,r+12,5,by decide,by omega,by omega,
    by change 2 * Grid.floorRoot 4 < 5
       rw [margin_eq (n := 4) (c := 2) (by decide) (by decide)]
       decide,
    by rw [show ((r+12 : Nat) : Int) - r = 12 by omega]; decide⟩

abbrev middle := shell 36 (by decide)

variable {p q : Point}

/-! ## The first translation, from [35,47] to [36,48] -/

def retained (p : Point) := decide (36^2 ≤ normSq p)
def start (p : Point) := decide (SqrtSumLE (normSq p) (36^2) 4)
def points := sites.filter retained

theorem points_iff (p : Point) : p ∈ points ↔ middle.graph.point p := by
  rw [points,List.mem_filter,sites_iff,retained,decide_eq_true_eq]
  exact ⟨fun ⟨h,lo⟩ => ⟨h.1,lo,h.2.2⟩,
    fun h => ⟨⟨h.1,Int.le_trans (by decide) h.2.1,h.2.2⟩,h.2.1⟩⟩

theorem marks (p : Point) :
    (p ∈ points.filter start ↔ middle.inner p) ∧
    (p ∈ points.filter finishes ↔ middle.outer p) := by
  simp only [List.mem_filter,start,finishes,decide_eq_true_eq,points_iff]
  exact ⟨Iff.rfl,Iff.rfl⟩

def gained (p : Point) := p = (23,30) ∨ p = (23,32)
def visited := (23,30) :: (23,32) :: reached.filter retained

/-- Four of the nine inner marks survive. The only new mark outside
    the old reached set belongs to a two-vertex component. Removing the
    five points below the new inner circle leaves 29 of the old 34 landings. -/
theorem changed_marks :
    ((points.filter start).filter starts).length = 4 ∧
    (points.filter start).filter (fun p => decide (p ∉ reached)) = [(23,30)] ∧
    (reached.filter retained).length = 29 ∧ (23,32) ∉ reached := by decide +kernel

theorem gain_edge : middle.inner (23,30) ∧ middle.graph.edge (23,30) (23,32) := by
  have first : middle.inner (23,30) := (marks _).1.mp (by decide +kernel)
  exact ⟨first,first.1,(points_iff _).mp (by decide +kernel),by decide,by decide⟩

theorem gain_closed (a : gained p) (e : middle.graph.edge p q) : gained q := by
  have check : ∀ p ∈ [(23,30),(23,32)], ∀ q ∈ points, distSq p q ≤ 4 → gained q := by
    unfold gained
    decide +kernel
  exact check _ (by simpa [gained] using a) _ ((points_iff _).mpr e.2.1) e.2.2.2

/-- The five points below 36 disappear. The rest of the previous
    reached set survives even if a particular path went below 36. -/
theorem visited_iff (p : Point) :
    p ∈ visited ↔ Overgraph.Arrived (Oct GPrime) 4 36 48 p := by
  simp only [visited,List.mem_cons,List.mem_filter,retained,decide_eq_true_eq]
  constructor
  · rintro (rfl | rfl | ⟨old,keep⟩)
    · exact ⟨gain_edge.1.1,_,gain_edge.1,.refl⟩
    · exact ⟨gain_edge.2.2.1,_,gain_edge.1,Reach.single gain_edge.2⟩
    · have present : ∀ q ∈ reached, q ∈ sites := by decide +kernel
      obtain ⟨s,mark,path⟩ := (reached_iff p).mp old
      exact Overgraph.Arrived.restrict_inner (by decide) (by decide)
        (show (35 : Int) ≤ 36 by decide)
        ⟨(sites_iff _).mp (present p old),s,mark,path⟩ keep
  · rintro ⟨site,s,hs,path⟩
    have check : ∀ s ∈ points.filter start, s = (23,30) ∨ s ∈ reached := by decide +kernel
    rcases check s ((marks s).1.mpr hs) with eq | old
    · have keep : gained p := by
        clear site
        induction path with
        | refl => exact .inl eq
        | step _ e ih => exact gain_closed ih e
      exact keep.elim Or.inl (fun b => .inr (.inl b))
    · have larger (z : Point) (h : middle.graph.point z) : wide.graph.point z :=
        ⟨h.1,Int.le_trans (by decide) h.2.1,h.2.2⟩
      obtain ⟨x,mark,earlier⟩ := (reached_iff _).mp old
      have back : Reach wide.graph.edge s p :=
        path.mono fun _ _ e => ⟨larger _ e.1,larger _ e.2.1,e.2.2⟩
      exact .inr (.inr ⟨(reached_iff _).mpr ⟨x,mark,earlier.trans back⟩,site.2.1⟩)

theorem inventory36 :
    points.Nodup ∧ points.length = 66 ∧
    (points.filter start).length = 9 ∧ (points.filter finishes).length = 14 ∧
    visited.Nodup ∧ visited.length = 31 := by decide +kernel

theorem farthest36 : Overgraph.Maximum (Oct GPrime) 4 36 48 2053 := by
  have upper : ∀ p ∈ visited, normSq p ≤ 2053 := by decide +kernel
  exact ⟨fun p h => upper p ((visited_iff _).mpr h),
    .inr ⟨(17,42),(visited_iff _).mp (by decide +kernel),by decide⟩⟩

theorem only_tip36 :
    Overgraph.Arrived (Oct GPrime) 4 36 48 p ∧ 2053 ≤ normSq p ↔ p = (17,42) := by
  have top : ∀ q ∈ visited, 2053 ≤ normSq q → q = (17,42) := by decide +kernel
  rw [← visited_iff]
  exact ⟨fun h => top _ h.1 h.2,by rintro rfl; decide +kernel⟩

theorem edges36 :
    (FourLoss.jumps points).Nodup ∧ (FourLoss.jumps points).length = 53 ∧
    ∀ p q, middle.graph.edge p q ↔
      (p,q) ∈ FourLoss.jumps points ∨ (q,p) ∈ FourLoss.jumps points :=
  ⟨FourLoss.jumps_nodup inventory36.1,by decide +kernel,
    fun _ _ => FourLoss.unordered points_iff⟩

/-! ## Two smaller barriers cover seven translations -/

private theorem exclusion {r R M : Int} (bound : Overgraph.Upper (Oct GPrime) 4 r R M)
    (miss : ¬ SqrtSumLE (R ^ 2) M 4) : ¬ Crosses GPrime 4 r R := by
  intro hit
  obtain ⟨x,y,hx,hy,path⟩ := (gaussian_crosses_iff_octant _ _ _).mp hit
  exact miss (hy.2.mono (normSq_nonneg _) (by decide) (Int.le_refl _)
    (bound y ⟨hy.1,x,hx,path⟩) (Int.le_refl _))

/-- All the starts in [38,48] are among the 31 reached in [36,48]. -/
theorem first_barrier : ¬ Crosses GPrime 4 38 48 := by
  apply exclusion (M := 2053) _ (by decide)
  rintro p ⟨site,x,hx,path⟩
  have sub (p : Point) (h : Ring (Oct GPrime) 38 48 p) : middle.graph.point p :=
    ⟨h.1,Int.le_trans (by decide) h.2.1,h.2.2⟩
  have check : ∀ x ∈ points, 38^2 ≤ normSq x →
      SqrtSumLE (normSq x) (38^2) 4 → x ∈ visited := by decide +kernel
  obtain ⟨_,z,hz,prior⟩ := (visited_iff x).mp
    (check x ((points_iff _).mpr (sub _ hx.1)) hx.1.2.1 hx.2)
  exact farthest36.1 p ⟨sub p site,z,hz,prior.trans
    (path.mono fun _ _ e => ⟨sub _ e.1,sub _ e.2.1,e.2.2⟩)⟩

/-- Colour enough sites to include all the starts in [42,51],
    making sure that no jump within the ring can leave the colour. -/
def shade : List Point :=
  [(11,46), (32,37), (10,47), (28,37), (30,37), (8,47), (29,36), (8,45), (9,44),
   (10,43), (12,43), (17,42), (29,34), (0,43), (5,42), (8,43), (13,42), (14,41),
   (16,39), (17,40), (24,35), (26,35), (28,33), (30,31)]

private theorem starts_shaded (h : Inner (Oct GPrime) 4 42 51 p) : p ∈ shade := by
  have check : ∀ x y : Fin 45, x.val ≤ y.val → 42^2 ≤ x.val^2 + y.val^2 →
      x.val^2 + y.val^2 ≤ 44^2 → GPrime (x.val,y.val) → ((x.val,y.val) : Point) ∈ shade :=
    by decide +kernel
  obtain ⟨⟨⟨prime,lo,diag⟩,lower,_⟩,mark⟩ := h
  have upper : normSq p ≤ 44^2 := by
    apply Int.le_of_not_gt
    intro high
    exact (by decide : ¬ SqrtSumLE (44^2+1) (42^2) 4)
      (mark.mono (by decide) (by decide) (by omega) (Int.le_refl _) (Int.le_refl _))
  have y := abs_bound_of_sq_le (v := 44) (u := p.2) (by decide)
    (by unfold normSq at upper; have := sq_nonneg p.1; omega)
  have eq : ((p.1.toNat,p.2.toNat) : Point) = p := Prod.ext (by simp; omega) (by simp; omega)
  have norm : normSq p = ((p.1.toNat^2 + p.2.toNat^2 : Nat) : Int) := by
    conv => lhs; rw [← eq]
    simp [normSq]
  have result := check ⟨p.1.toNat,by omega⟩ ⟨p.2.toNat,by omega⟩
    (by simp; omega) (by simp; omega) (by simp; omega)
  simp only [eq] at result
  exact result prime

private theorem stay (hp : p ∈ shade) (e : Edge (Ring (Oct GPrime) 42 51) 4 p q) :
    q ∈ shade := by
  have check : ∀ z ∈ shade, ∀ i j : Fin 5,
      let t : Point := (z.1 + i.val - 2,z.2 + j.val - 2)
      distSq z t ≤ 4 → Ring (Oct GPrime) 42 51 t → t ∈ shade := by
    unfold Ring Oct
    decide +kernel
  obtain ⟨hx, hy⟩ := bounds_of_distSq (C := 2) (by decide) (by decide) e.2.2.2
  let i : Fin 5 := ⟨(q.1 - p.1 + 2).toNat,by omega⟩
  let j : Fin 5 := ⟨(q.2 - p.2 + 2).toNat,by omega⟩
  have eq : ((p.1 + i.val - 2,p.2 + j.val - 2) : Point) = q :=
    Prod.ext (by dsimp [i]; omega) (by dsimp [j]; omega)
  have test := check p hp i j
  dsimp only at test
  rw [eq] at test
  exact test e.2.2.2 e.2.1

theorem second_barrier : ¬ Crosses GPrime 4 42 51 := by
  apply exclusion (M := 2393) _ (by decide)
  rintro p ⟨site,x,hx,path⟩
  clear site
  have upper : ∀ z ∈ shade, normSq z ≤ 2393 := by decide +kernel
  apply upper
  induction path with
  | refl => exact starts_shaded hx
  | step _ e ih => exact stay ih e

/-! ## A single crossing suffices for the four larger translations -/

def bridge : Annulus :=
  ⟨4,43,58,5,by decide,by decide,by decide,
    by change 2 * Grid.floorRoot 4 < 5
       rw [margin_eq (n := 4) (c := 2) (by decide) (by decide)]
       decide,by decide⟩

def walk : List Point :=
  [(23,38),(23,40),(23,42),(22,43),(21,44),(21,46),(20,47),(20,49),(20,51),(20,53)]

theorem bridge_walk : bridge.Witness walk :=
  (bridge.checkSmall_iff walk).mp (by decide +kernel)

theorem pattern {r : Int} (lo : 35 ≤ r) (hi : r ≤ 46) :
    Crosses GPrime 4 r (r + 12) ↔ r = 35 ∨ 43 ≤ r := by
  constructor
  · intro hit
    by_cases ends : r = 35 ∨ 43 ≤ r
    · exact ends
    exfalso
    by_cases small : r ≤ 38
    · exact first_barrier (crossing_subannulus (by decide) (by omega) small
        (by decide) (by decide) (by decide) (by omega) hit)
    · exact second_barrier (crossing_subannulus (by decide) (by omega) (by omega)
        (by decide) (by decide) (by decide) (by omega) hit)
  · rintro (rfl | later)
    · exact span
    · have hit : Crosses GPrime 4 43 58 := bridge.witness_crossing bridge_walk
      exact crossing_subannulus (by decide) (by decide) later (by omega) (by omega)
        (by rw [show r + 12 - r = 12 by omega]; decide) (by omega) hit

theorem three_shells :
    Crosses GPrime 4 35 47 ∧ ¬ Crosses GPrime 4 36 48 ∧ Crosses GPrime 4 46 58 :=
  ⟨span,exclusion farthest36.1 (by decide),Four.shell.witness_crossing Four.six_points⟩

/-- §7.5. The two crossing walks cannot belong to one component.
    Even the start of the first and the end of the second are separated
    in the full plane, with no restriction on the intervening walk. -/
theorem separate_crossings (a : Inner GPrime 4 35 47 p) (b : Outer GPrime 4 46 58 q) :
    ¬ Reach (Edge GPrime 4) p q := by
  have low : normSq p ≤ 37 ^ 2 := by
    apply Int.le_of_not_gt
    intro h
    exact (by decide : ¬ SqrtSumLE (37^2 + 1) (35^2) 4)
      (a.2.mono (sq_nonneg _) (by decide) (by omega) (Int.le_refl _) (Int.le_refl _))
  have high : 56 ^ 2 ≤ normSq q := by
    apply Int.le_of_not_gt
    intro h
    exact (by decide : ¬ SqrtSumLE (58^2) (56^2 - 1) 4)
      (b.2.mono (normSq_nonneg _) (by decide) (Int.le_refl _) (by omega) (Int.le_refl _))
  intro path
  have blocked := strict_barrier_from (by decide) (by decide) (by decide) (by decide)
    first_barrier (Int.lt_of_le_of_lt low (by decide))
    (path.mono fun _ _ e => ⟨.inr e.1,.inr e.2.1,e.2.2⟩)
  exact blocked (.inl (by omega))

/-- After the first translation even a route to the outer collar
    starting anywhere in the ring must stay outside the component of
    zero. Here we allow the route to wander through the full plane. -/
theorem detached {r : Int} (lo : 36 ≤ r) (out : Outer GPrime 4 r (r+12) q)
    (path : Reach (Edge GPrime 4) p q) : ¬ OriginReach GPrime 4 p := by
  intro seed
  have hit : OriginReach GPrime 4 q := seed.trans
    (path.mono fun _ _ e => ⟨.inr e.1,.inr e.2.1,e.2.2⟩)
  exact (by decide : ¬ SqrtSumLE (48^2) 2053 4)
    (out.2.mono (normSq_nonneg _) (by decide) (sq_mono (by decide) (by omega))
      (Four.upper hit) (Int.le_refl _))

/-! ## The same pattern after packing -/

variable {r : Nat}

private theorem fits (lo : 35 ≤ r) (hi : r ≤ 46) :
    Sieve.Supported (shell r lo).R (shell r lo).S (shell r lo).C := by
  have margin : (shell r lo).C = 2 := margin_eq (n := 4) (by decide) (by decide)
  rw [margin]
  change Sieve.Supported (r+12) 5 2
  unfold Sieve.Supported
  omega

private theorem cap (lo : 35 ≤ r) (t : (shell r lo).Tile) :
    (shell r lo).ideal.capacities (shell r lo).innerTest (shell r lo).outerTest face t := by
  let a := shell r lo
  have margin : a.C = 2 := margin_eq (n := 4) (by decide) (by decide)
  let cover : a.Cover :=
    ⟨2,5,by decide,by unfold Annulus.pitch; rw [margin]; change 10 ≤ 5 * 2; decide,
      by change (2 : Int) * (2 - 1)^2 ≤ 4; decide⟩
  exact cover.capacities a.ideal (by decide : 5 * 5 ≤ 48) _ _ t

theorem packets_accepted (lo : 35 ≤ r) (hi : r ≤ 46) (t : (shell r lo).Tile) :
    Local.Packet.accepted (wire (shell r lo) t) := by
  let a := shell r lo
  have same : wire a = a.packets a.ideal (fun _ => True) :=
    a.word_packets _ _ (fits lo hi) (by decide : (4 : Int) ≤ 40)
  rw [same, a.packet_accepted]
  exact ⟨True.intro,cap lo t⟩

theorem packed_pattern (lo : 35 ≤ r) (hi : r ≤ 46) :
    let a := shell r lo
    (a.decoded (wire a) a.columns).span ↔ r = 35 ∨ 43 ≤ r := by
  let a := shell r lo
  have mark : a.K ≤ (a.r : Int) ^ 2 := Int.le_trans (by decide : (4 : Int) ≤ 35^2)
    (sq_mono (by decide) (by change (35 : Int) ≤ r; omega))
  refine (a.word_complete a.ideal (fun _ => True) (fits lo hi) (by decide : (4 : Int) ≤ 40) mark
    (fun t => ⟨True.intro,cap lo t⟩)).trans ?_
  change Crosses GPrime 4 (r : Int) ((r + 12 : Nat) : Int) ↔ _
  rw [Int.natCast_add,show ((12 : Nat) : Int) = 12 by decide,pattern (by omega) (by omega)]
  omega

theorem three_packed :
    (narrow.decoded (wire narrow) 7).span ∧
    ¬ (middle.decoded (wire middle) 7).span ∧
    (Four.shell.decoded (wire Four.shell) 9).span := by
  have cols : middle.columns = 7 := middle.columns_eq (m := 6) (by decide) (by decide)
  refine ⟨packed_span,?_,Four.packed_span⟩
  rw [← cols]
  exact fun h => (by decide : ¬ (36 = 35 ∨ 43 ≤ (36 : Nat)))
    ((packed_pattern (r := 36) (by decide) (by decide)).mp h)

end TileOp.Annulus.FixedWidth
