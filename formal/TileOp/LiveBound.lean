import TileOp.Height
import TileOp.WalkArithmetic

/-!
# How many classes survive a complete column?

A live node has a port on the right. Choose one prime on that port.
Two such choices within one jump already belong to the same class of
the *processed* graph. The jump can be seen in an active halo of the
last column, even if the two right ports came from different jobs.

This bounds the number of classes after a column update. A class may
still have many references. It says nothing about temporary workspace
while processing a column or the number of bytes in a device report.
-/

namespace TileOp.Annulus

open Grid Radial

variable {a : Annulus} {n : Nat}

/-! ## A jump visible before the next column arrives -/

/-- Start in the lower job. If the second point is above its halo,
    both points fit in the following row. That row is active because
    the active rows form an interval, including both closed ends. -/
private theorem common_above {t u : a.Tile} {x y : Point}
    (col : t.col = u.col) (ord : t.row ≤ u.row)
    (hx : a.graph.halo t x) (hy : a.graph.halo u y)
    (near : Near a.C x.2.toNat y.2.toNat) :
    ∃ v : a.Tile, v.col = t.col ∧ a.graph.halo v x ∧ a.graph.halo v y := by
  change Halo a.S a.C t.col t.row x.1.toNat x.2.toNat at hx
  change Halo a.S a.C u.col u.row y.1.toNat y.2.toNat at hy
  rw [← col] at hy
  have lower := Nat.le_trans (Nat.mul_le_mul_right a.S ord) hy.2.1
  by_cases top : y.2.toNat ≤ (t.row + 1) * a.S + a.C
  · exact ⟨t, rfl, hx, hy.1, lower, top⟩
  have next : t.row + 1 ≤ u.row := by
    exact Nat.lt_of_le_of_ne ord (fun eq => top (eq.symm ▸ hy.2.2))
  have last := u.active
  rw [← col] at last
  let v : a.Tile := ⟨t.col, t.row + 1,
    active_interval a.radii t.active last (Nat.le_succ _) next⟩
  have bound : 2 * a.C < a.S := a.spacing
  have hi := hx.2.2
  have short := near.2
  have more : (t.row + 1 + 1) * a.S = (t.row + 1) * a.S + a.S :=
    Nat.succ_mul _ _
  refine ⟨v, rfl, ⟨hx.1, ?_⟩, ⟨hy.1, ?_⟩⟩
  · change WideBand a.S a.C (t.row + 1) x.2.toNat
    unfold WideBand
    omega
  · change WideBand a.S a.C (t.row + 1) y.2.toNat
    unfold WideBand
    omega

private theorem common_halo {t u : a.Tile} {x y : Point}
    (col : t.col = u.col) (hx : a.graph.halo t x) (hy : a.graph.halo u y)
    (near : Near a.C x.2.toNat y.2.toNat) :
    ∃ v : a.Tile, v.col = t.col ∧ a.graph.halo v x ∧ a.graph.halo v y := by
  rcases Nat.le_total t.row u.row with ord | ord
  · exact common_above col ord hx hy near
  obtain ⟨v, same, right, left⟩ := common_above col.symm ord hy hx near.symm
  exact ⟨v, same.trans col.symm, left, right⟩

variable (A : a.Reports)

private theorem one_node {p q : a.graph.Port} {z : Point}
    (tile : p.tile = q.tile) (hp : a.graph.group p z) (hq : a.graph.group q z) :
    A.node p = A.node q :=
  (A.host_eq a.valid rfl a.bound).mp
    (a.graph.host_eq_iff.mpr (a.graph.group_overlap a.valid tile hp hq))

/-- Transfer an occurrence to a second halo in this column. When the
    jobs differ they share a vertical bridge in the consumed prefix. -/
private theorem transfer_row {p : a.graph.Port} {x : Point} {v : a.Tile}
    (hp : a.graph.group p x) (hv : a.graph.halo v x)
    (col : v.col = p.tile.col) (past : p.tile.col < n) :
    ∃ q : a.graph.Port, q.tile = v ∧ a.graph.group q x ∧
      Reach (Frontier.edges (a.schedule A) n) (A.node p) (A.node q) := by
  obtain ⟨point, here⟩ := a.graph.group_valid a.valid hp
  have step := (halo_overlap (t := p.tile) (u := v) a.spacing here hv).2
  rcases step.eq_or_next with eq | next
  · exact ⟨p, Job.ext col.symm eq, hp, .refl⟩
  have faces : a.graph.Facing p.tile v := by
    rcases next with up | down
    · exact ⟨.top, .bottom, up, col.symm⟩
    · exact ⟨.bottom, .top, down, col.symm⟩
  obtain ⟨f, g, opp⟩ := faces
  have strip := (a.valid.shared _ _ _ _ x opp).mpr ⟨here, hv⟩
  obtain ⟨r, rt, rf, hr⟩ := a.graph.port_exists point strip
  rw [← rt, ← rf] at opp
  obtain ⟨q, qt, _, bridge, _⟩ := a.graph.copy_port a.valid r opp
  have node := one_node A rt.symm hp (a.graph.group_mem hr)
  have edge : A.nodeEdge (A.node p) (A.node q) := by
    rw [node, A.host_edge a.valid rfl a.bound, A.host_node a.valid rfl a.bound,
      A.host_node a.valid rfl a.bound]
    exact ⟨r, q, rfl, rfl, bridge⟩
  rw [bridge.2] at hr
  have qpast : q.tile.col < n := by rw [qt, col]; exact past
  exact ⟨q, qt, a.graph.group_mem hr, Reach.single ⟨past, qpast, edge⟩⟩

/-- The equality is in the current scan. No path in the unprocessed
    part of the graph is used. -/
theorem scan_same_of_jump {p q : a.graph.Port} {x y : Point}
    (left : Frontier.live (a.schedule A) n (A.node p))
    (right : Frontier.live (a.schedule A) n (A.node q))
    (hp : a.graph.group p x) (hq : a.graph.group q y)
    (jump : distSq x y ≤ a.K) :
    (a.scan A n).same (A.node p) (A.node q) := by
  have col : p.tile.col = q.tile.col := Nat.succ.inj (left.1.trans right.1.symm)
  obtain ⟨px, tx⟩ := a.graph.group_valid a.valid hp
  obtain ⟨py, ty⟩ := a.graph.group_valid a.valid hq
  have near : Near a.C x.2.toNat y.2.toNat := by
    have d := (bounds_of_distSq (by omega) (margin_spec a.jump).2 jump).2
    unfold Near C
    omega
  obtain ⟨v, vc, vx, vy⟩ := common_halo col tx ty near
  have pseen : p.tile.col < n := Nat.le_of_eq left.1
  have qseen : q.tile.col < n := Nat.le_of_eq right.1
  obtain ⟨b, bt, bx, first⟩ := transfer_row A hp vx vc pseen
  obtain ⟨c, ct, cy, last⟩ := transfer_row A hq vy (vc.trans col) qseen
  have by' : a.graph.group b y := by
    by_cases equal : x = y
    · exact equal ▸ bx
    apply a.graph.group_step bx
    rw [bt]
    exact ⟨vx, vy, px, py, equal, jump⟩
  rw [one_node A (bt.trans ct.symm) by' cy] at first
  apply ((Frontier.invariant (a.schedule A) (A.nodeMark a.inner) (A.nodeMark a.outer) n).same _ _).mpr
  exact ⟨left, right, first.trans (last.symm fun _ _ e =>
    ⟨e.2.1, e.1, (a.schedule A).symm _ _ e.2.2⟩)⟩

/-- Choose one right port for each live node. Only nodes in the input
    need to be live. -/
private theorem choose_port (x : A.Node) :
    ∃ p : a.graph.Port, A.node p = x ∧
      (Frontier.live (a.schedule A) n x → p.face = .right) := by
  by_cases live : Frontier.live (a.schedule A) n x
  · obtain ⟨_, _, right, p, tile, face, _, label⟩ := live.2
    exact ⟨p, A.node_ext tile label, fun _ => face.trans right⟩
  obtain ⟨p, eq⟩ := A.node_surj x
  exact ⟨p, eq, fun h => False.elim (live h)⟩

/-- A list drawn from pairwise different current classes admits equally
    many primes on its last right strip, separated by more than a jump.
    Even an exposed right face is allowed. No mark is required. -/
theorem live_primes {xs : List A.Node}
    (live : ∀ x ∈ xs, Frontier.live (a.schedule A) n x)
    (apart : xs.Pairwise (fun x y => ¬ (a.scan A n).same x y)) :
    ∃ ps : List Point, ps.length = xs.length ∧
      (∀ p ∈ ps, a.graph.point p ∧ Near a.C (n * a.S) p.1.toNat ∧ a.C < p.1.toNat) ∧
      ps.Pairwise (fun p q => a.K < distSq p q) := by
  let port := fun x => Classical.choose (choose_port (n := n) A x)
  have chosen (x : A.Node) : A.node (port x) = x ∧
      (Frontier.live (a.schedule A) n x → (port x).face = .right) :=
    Classical.choose_spec (choose_port (n := n) A x)
  let site := fun x => A.sample (port x)
  have visible (x : A.Node) (hx : x ∈ xs) : Frontier.live (a.schedule A) n (A.node (port x)) := by
    rw [(chosen x).1]
    exact live x hx
  refine ⟨xs.map site, List.length_map site, ?_, ?_⟩
  · intro p hp
    obtain ⟨x, hx, rfl⟩ := List.mem_map.mp hp
    obtain ⟨point, strip⟩ := a.graph.member_valid a.valid (A.member (port x))
    rw [(chosen x).2 (live x hx)] at strip
    have here : (port x).tile.col + 1 = n := (visible x hx).1
    have cut : Near a.C (((port x).tile.col + 1) * a.S) (site x).1.toNat := strip.2
    rw [here] at cut
    refine ⟨point, cut, ?_⟩
    have start := Nat.le_mul_of_pos_left a.S (show 0 < n by omega)
    have side : 2 * a.C < a.S := a.spacing
    have := cut.1
    omega
  · rw [List.pairwise_map]
    apply List.Pairwise.imp_of_mem _ apart
    intro x y hx hy different
    apply Int.lt_of_not_ge
    intro jump
    apply different
    rw [← (chosen x).1, ← (chosen y).1]
    exact scan_same_of_jump A (visible x hx) (visible y hy)
      (a.graph.group_mem (A.member (port x))) (a.graph.group_mem (A.member (port y))) jump

/-! ## Disjoint boxes on the last right strip -/

/-- Use U+1 lattice positions across and V+1 vertically. The first
    horizontal block starts at the left edge of the strip. Each block
    starts counting heights at its own lowest occupied ordinate. -/
def liveBound (W C U V : Nat) : Nat :=
  (2 * C / (U + 1) + 1) * ((rise W + U) / (V + 1) + 1)

private theorem bottom (P : Nat → Prop) : ∃ b, ∀ y, P y → b ≤ y ∧ P b := by
  by_cases hit : ∃ n, P n
  · obtain ⟨n, hn⟩ := hit
    induction n using Nat.strongRecOn with
    | ind n ih =>
      by_cases prev : ∃ m, m < n ∧ P m
      · obtain ⟨m, lt, hm⟩ := prev
        exact ih m lt hm
      · exact ⟨n, fun y hy => ⟨Nat.le_of_not_gt (fun h => prev ⟨y, h, hy⟩), hn⟩⟩
  exact ⟨0, fun y hy => False.elim (hit ⟨y, hy⟩)⟩

private theorem bucket {d b x y : Nat} (first : b ≤ x) (last : b ≤ y)
    (eq : (x - b) / (d + 1) = (y - b) / (d + 1)) : Near d x y := by
  have xl := Nat.div_add_mod (x - b) (d + 1)
  have yl := Nat.div_add_mod (y - b) (d + 1)
  rw [eq] at xl
  have pos : 0 < d + 1 := Nat.succ_pos d
  have xr := Nat.mod_lt (x - b) pos
  have yr := Nat.mod_lt (y - b) pos
  unfold Near
  omega

private theorem capacity {xs ys : List Nat} (unique : xs.Nodup) (sub : xs ⊆ ys) :
    xs.length ≤ ys.length := by
  induction xs generalizing ys with
  | nil => exact Nat.zero_le _
  | cons x xs ih =>
    obtain ⟨absent, tail⟩ := List.nodup_cons.mp unique
    have here : x ∈ ys := sub List.mem_cons_self
    have rest : xs ⊆ ys.erase x := by
      intro y hy
      have ne : y ≠ x := fun eq => absent (eq ▸ hy)
      exact (List.mem_erase_of_ne ne).mpr (sub (List.mem_cons_of_mem _ hy))
    have := ih tail rest
    rw [List.length_erase_of_mem here] at this
    have := List.length_pos_of_mem here
    rw [List.length_cons]
    omega

/-- Every horizontal block meets sections whose combined vertical
    spread is at most rise W + U. No assumption about a full
    rectangular grid of active jobs is needed. -/
private theorem pack {r R C seam U V : Nat} {ps : List Point}
    (hr : r < R)
    (inside : ∀ p ∈ ps, InOctant r R p.1.toNat p.2.toNat ∧ Near C seam p.1.toNat)
    (apart : ps.Pairwise (fun p q =>
      Near U p.1.toNat q.1.toNat → Near V p.2.toNat q.2.toNat → False)) :
    ps.length ≤ liveBound (R - r) C U V := by
  let cols := 2 * C / (U + 1) + 1
  let rows := (rise (R - r) + U) / (V + 1) + 1
  let left := seam - C
  let block := fun p : Point => (p.1.toNat - left) / (U + 1)
  have horizontal (p : Point) (hp : p ∈ ps) :
      left ≤ p.1.toNat ∧ block p < cols := by
    have step := (inside p hp).2
    unfold Near at step
    refine ⟨by unfold left; omega, Nat.lt_succ_of_le (Nat.div_le_div_right ?_)⟩
    unfold left
    omega
  have close (p q : Point) (hp : p ∈ ps) (hq : q ∈ ps) (eq : block p = block q) :
      Near U p.1.toNat q.1.toNat :=
    bucket (horizontal p hp).1 (horizontal q hq).1 eq
  let used := fun b y => ∃ p ∈ ps, block p = b ∧ p.2.toNat = y
  let base := fun b => Classical.choose (bottom (used b))
  have vertical (p : Point) (hp : p ∈ ps) :
      base (block p) ≤ p.2.toNat ∧ p.2.toNat ≤ base (block p) + U + rise (R - r) := by
    obtain ⟨low, q, hq, same, height⟩ :=
      Classical.choose_spec (bottom (used (block p))) p.2.toNat ⟨p, hp, rfl, rfl⟩
    refine ⟨low, ?_⟩
    have high := slab_span hr (inside q hq).1 (inside p hp).1 (close q p hq hp same)
    rw [height] at high
    exact high
  let level := fun p : Point => (p.2.toNat - base (block p)) / (V + 1)
  have fits (p : Point) (hp : p ∈ ps) : level p < rows := by
    have := (vertical p hp).2
    exact Nat.lt_succ_of_le (Nat.div_le_div_right (by omega))
  let slot := fun p => block p + cols * level p
  have bound (p : Point) (hp : p ∈ ps) : slot p < cols * rows := by
    apply Nat.lt_of_lt_of_le (Nat.add_lt_add_right (horizontal p hp).2 _)
    rw [Nat.add_comm, ← Nat.mul_succ]
    exact Nat.mul_le_mul_left _ (fits p hp)
  have unique : (ps.map slot).Nodup := by
    rw [List.Nodup, List.pairwise_map]
    apply List.Pairwise.imp_of_mem _ apart
    intro p q hp hq far eq
    have c₁ := (horizontal p hp).2
    have c₂ := (horizontal q hq).2
    have pos : 0 < cols := Nat.lt_of_le_of_lt (Nat.zero_le _) c₁
    unfold slot at eq
    have cx := congrArg (fun k => k % cols) eq
    have cy := congrArg (fun k => k / cols) eq
    simp only [Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt c₁, Nat.mod_eq_of_lt c₂] at cx
    simp only [Nat.add_mul_div_left _ _ pos, Nat.div_eq_of_lt c₁, Nat.div_eq_of_lt c₂,
      Nat.zero_add] at cy
    have low := (vertical p hp).1
    unfold level at cy
    rw [cx] at cy low
    exact far (close p q hp hq cx) (bucket low (vertical q hq).1 cy)
  have sub : ps.map slot ⊆ List.range (cols * rows) := by
    intro i hi
    obtain ⟨p, hp, rfl⟩ := List.mem_map.mp hi
    exact List.mem_range.mpr (bound p hp)
  simpa only [List.length_map, List.length_range] using capacity unique sub

private theorem cover_sites {ps : List Point} {d b : Nat} (U V : Nat)
    (fits : ∀ p q : Point, a.graph.point p → a.graph.point q →
      a.C < p.1.toNat → a.C < q.1.toNat →
      Near U p.1.toNat q.1.toNat → Near V p.2.toNat q.2.toNat → distSq p q ≤ a.K)
    (sites : ∀ p ∈ ps, a.graph.point p ∧ Near d b p.1.toNat ∧ a.C < p.1.toNat)
    (separate : ps.Pairwise (fun p q => a.K < distSq p q)) :
    ps.length ≤ liveBound (a.R - a.r) d U V := by
  apply pack (seam := b) a.radii (fun p hp =>
    ⟨ring_in_octant (sites p hp).1, (sites p hp).2.1⟩)
  apply List.Pairwise.imp_of_mem _ separate
  intro p q hp hq far x y
  exact Int.not_le.mpr far (fits p q (sites p hp).1 (sites q hq).1
    (sites p hp).2.2 (sites q hq).2.2 x y)

/-- An arbitrary box test is sufficient. In particular, arithmetic
    restrictions on Gaussian primes may exclude some corner pairs. -/
theorem scan_live_cover (U V : Nat)
    (fits : ∀ p q : Point, a.graph.point p → a.graph.point q →
      a.C < p.1.toNat → a.C < q.1.toNat →
      Near U p.1.toNat q.1.toNat → Near V p.2.toNat q.2.toNat → distSq p q ≤ a.K)
    {xs : List A.Node}
    (live : ∀ x ∈ xs, Frontier.live (a.schedule A) n x)
    (apart : xs.Pairwise (fun x y => ¬ (a.scan A n).same x y)) :
    xs.length ≤ liveBound (a.R - a.r) a.C U V := by
  obtain ⟨ps, len, sites, separate⟩ := live_primes A live apart
  rw [← len]
  exact cover_sites U V fits sites separate

private theorem box {U V : Nat} {p q : Point} (hp : a.graph.point p) (hq : a.graph.point q)
    (hx : Near U p.1.toNat q.1.toNat) (hy : Near V p.2.toNat q.2.toNat) :
    (-(U : Int) ≤ p.1 - q.1 ∧ p.1 - q.1 ≤ U) ∧
    (-(V : Int) ≤ p.2 - q.2 ∧ p.2 - q.2 ≤ V) := by
  have px : 0 ≤ p.1 := hp.1.2.1
  have py : p.1 ≤ p.2 := hp.1.2.2
  have qx : 0 ≤ q.1 := hq.1.2.1
  have qy : q.1 ≤ q.2 := hq.1.2.2
  unfold Near at hx hy
  omega

/-- A rectangle whose diagonal is a legal jump contains at most
    one representative of distinct live classes. -/
theorem scan_live_bound (U V : Nat) (fits : (U : Int)^2 + (V : Int)^2 ≤ a.K)
    {xs : List A.Node}
    (live : ∀ x ∈ xs, Frontier.live (a.schedule A) n x)
    (apart : xs.Pairwise (fun x y => ¬ (a.scan A n).same x y)) :
    xs.length ≤ liveBound (a.R - a.r) a.C U V := by
  refine scan_live_cover A U V ?_ live apart
  intro p q hp hq _ _ hx hy
  obtain ⟨x, y⟩ := box hp hq hx hy
  exact Int.le_trans (Int.add_le_add (sq_le_of_abs_bound x) (sq_le_of_abs_bound y)) fits

/-- In a single vertical section consecutive representatives must
    differ in height by at least C+1. -/
theorem scan_live_vertical {xs : List A.Node}
    (live : ∀ x ∈ xs, Frontier.live (a.schedule A) n x)
    (apart : xs.Pairwise (fun x y => ¬ (a.scan A n).same x y)) :
    xs.length ≤ (2 * a.C + 1) * (rise (a.R - a.r) / (a.C + 1) + 1) := by
  have fits : (0 : Int)^2 + (a.C : Int)^2 ≤ a.K := by
    simpa only [Int.zero_pow (by decide : 2 ≠ 0), Int.zero_add] using (margin_spec a.jump).1
  simpa only [liveBound, Nat.zero_add, Nat.div_one, Nat.add_zero] using
    scan_live_bound A 0 a.C fits live apart

/-! ## The missing corner of a five by six box -/

private theorem odd_site {p : Point} (large : 34 ≤ a.K)
    (hp : a.graph.point p) (off : a.C < p.1.toNat) :
    (p.1 + p.2) % 2 = 1 := by
  have c : 1 ≤ a.C := le_floorRoot.mpr (by omega)
  have square := sq_mono (by decide : (0 : Int) ≤ 2) (show 2 ≤ p.1 by omega)
  have := sq_nonneg p.2
  apply WalkArithmetic.odd_sum hp.1.1
  unfold normSq
  omega

/-- The only offsets in this box with squared length greater than 34
    are (±4, ±5). Their coordinate sum is odd. Both representatives
    are beyond the exceptional prime 1+i, even in the first column. -/
private theorem five_six {p q : Point} (large : 34 ≤ a.K)
    (hp : a.graph.point p) (hq : a.graph.point q)
    (p₁ : a.C < p.1.toNat) (q₁ : a.C < q.1.toNat)
    (hx : Near 4 p.1.toNat q.1.toNat) (hy : Near 5 p.2.toNat q.2.toNat) :
    distSq p q ≤ a.K := by
  have op := odd_site large hp p₁
  have oq := odd_site large hq q₁
  obtain ⟨x, y⟩ := box hp hq hx hy
  unfold distSq
  by_cases short : -4 ≤ p.2 - q.2 ∧ p.2 - q.2 ≤ 4
  · have := sq_le_of_abs_bound x
    have := sq_le_of_abs_bound short
    omega
  have slim : -3 ≤ p.1 - q.1 ∧ p.1 - q.1 ≤ 3 := by omega
  have := sq_le_of_abs_bound slim
  have := sq_le_of_abs_bound y
  omega

/-- The parity improvement applies to both squared jumps 36 and 40. -/
theorem scan_live_34 (large : 34 ≤ a.K) {xs : List A.Node}
    (live : ∀ x ∈ xs, Frontier.live (a.schedule A) n x)
    (apart : xs.Pairwise (fun x y => ¬ (a.scan A n).same x y)) :
    xs.length ≤ liveBound (a.R - a.r) a.C 4 5 :=
  scan_live_cover A 4 5 (fun _ _ => five_six large) live apart

/-- A numerical upper bound at every column of the lower K=36 shell. -/
theorem lower36_live (B : lower36.Reports) {xs : List B.Node}
    (live : ∀ x ∈ xs, Frontier.live (lower36.schedule B) n x)
    (apart : xs.Pairwise (fun x y => ¬ (lower36.scan B n).same x y)) :
    xs.length ≤ 23175 := by
  have c : lower36.C = 6 := margin_eq (by decide) (by decide)
  have h : rise (lower36.R - lower36.r) = 46340 := margin_eq (by decide) (by decide)
  have limit : liveBound (lower36.R - lower36.r) lower36.C 4 5 = 23175 := by
    rw [liveBound, c, h]
  rw [← limit]
  exact scan_live_34 B (by decide) live apart

/-- The same geometry for the selected K=40 shell. -/
theorem selected40_live (B : selected40.Reports) {xs : List B.Node}
    (live : ∀ x ∈ xs, Frontier.live (selected40.schedule B) n x)
    (apart : xs.Pairwise (fun x y => ¬ (selected40.scan B n).same x y)) :
    xs.length ≤ 185367 := by
  have c : selected40.C = 6 := margin_eq (by decide) (by decide)
  have h : rise (selected40.R - selected40.r) = 370727 := margin_eq (by decide) (by decide)
  have limit : liveBound (selected40.R - selected40.r) selected40.C 4 5 = 185367 := by
    rw [liveBound, c, h]
  rw [← limit]
  exact scan_live_34 B (by decide) live apart

/-- Complementary filters cannot omit or double count any occurrence. -/
private theorem divide (ps : List Point) (f : Point → Bool) :
    ps.length = (ps.filter f).length + (ps.filter (fun p => !(f p))).length := by
  induction ps with
  | nil => rfl
  | cons p ps ih =>
    cases h : f p <;> simp only [List.filter_cons, h, Bool.not_true, Bool.not_false,
      Bool.false_eq_true, if_false, if_true, List.length_cons] <;> omega

/-- When C = 6, the thirteen positions split into 5 + 5 + 3. The
    last block permits seven heights at K = 40 since 2² + 6² = 40. -/
theorem scan_live_40 (large : 40 ≤ a.K) (small : a.K < 49) {xs : List A.Node}
    (live : ∀ x ∈ xs, Frontier.live (a.schedule A) n x)
    (apart : xs.Pairwise (fun x y => ¬ (a.scan A n).same x y)) :
    xs.length ≤ 2 * ((rise (a.R - a.r) + 4) / 6 + 1) +
      ((rise (a.R - a.r) + 2) / 7 + 1) := by
  obtain ⟨ps, len, sites, separate⟩ := live_primes A live apart
  have c : a.C = 6 := margin_eq (by omega) (by omega)
  let seam := n * a.S
  let left := fun p : Point => decide (p.1.toNat + 2 ≤ seam)
  let right := fun p : Point => decide (seam + 4 ≤ p.1.toNat)
  let rest := ps.filter (fun p => !(left p))
  have sub : rest.Sublist ps := List.filter_sublist
  have wide {qs : List Point} (part : qs.Sublist ps) (b : Nat)
      (pos : ∀ p ∈ qs, Near 2 b p.1.toNat) :
      qs.length ≤ (rise (a.R - a.r) + 4) / 6 + 1 := by
    have hs (p : Point) (hp : p ∈ qs) :
        a.graph.point p ∧ Near 2 b p.1.toNat ∧ a.C < p.1.toNat :=
      ⟨(sites p (part.subset hp)).1, pos p hp, (sites p (part.subset hp)).2.2⟩
    have h := cover_sites 4 5 (fun _ _ => five_six (by omega)) hs (separate.sublist part)
    simpa only [liveBound, show 2 * 2 / (4 + 1) + 1 = 1 by decide, Nat.one_mul] using h
  have cut (p : Point) (hp : p ∈ ps) : Near 6 seam p.1.toNat := by
    rw [← c]
    exact (sites p hp).2.1
  have first : (ps.filter left).length ≤ (rise (a.R - a.r) + 4) / 6 + 1 := by
    apply wide List.filter_sublist (seam - 4)
    intro p hp
    obtain ⟨mem, low⟩ := List.mem_filter.mp hp
    simp only [left, decide_eq_true_eq] at low
    have := cut p mem
    unfold Near at *
    omega
  have middle : (rest.filter (fun p => !(right p))).length ≤
      (rise (a.R - a.r) + 4) / 6 + 1 := by
    apply wide (List.filter_sublist.trans sub) (seam + 1)
    intro p hp
    obtain ⟨mem, low⟩ := List.mem_filter.mp hp
    have high := (List.mem_filter.mp mem).2
    simp [right] at low
    simp [left] at high
    unfold Near
    omega
  have last : (rest.filter right).length ≤ (rise (a.R - a.r) + 2) / 7 + 1 := by
    have hs (p : Point) (hp : p ∈ rest.filter right) :
        a.graph.point p ∧ Near 1 (seam + 5) p.1.toNat ∧ a.C < p.1.toNat := by
      obtain ⟨mem, high⟩ := List.mem_filter.mp hp
      have here := sub.subset mem
      refine ⟨(sites p here).1, ?_, (sites p here).2.2⟩
      simp only [right, decide_eq_true_eq] at high
      have := cut p here
      unfold Near at *
      omega
    have h := cover_sites 2 6 (a := a) (fun p q hp hq _ _ hx hy => by
      obtain ⟨x, y⟩ := box hp hq hx hy
      have := sq_le_of_abs_bound x
      have := sq_le_of_abs_bound y
      unfold distSq
      omega) hs ((separate.sublist sub).filter right)
    simpa only [liveBound, show 2 * 1 / (2 + 1) + 1 = 1 by decide, Nat.one_mul] using h
  rw [← len, divide ps left]
  change (ps.filter left).length + rest.length ≤ _
  rw [divide rest right]
  omega

theorem selected40_live_finer (B : selected40.Reports) {xs : List B.Node}
    (live : ∀ x ∈ xs, Frontier.live (selected40.schedule B) n x)
    (apart : xs.Pairwise (fun x y => ¬ (selected40.scan B n).same x y)) :
    xs.length ≤ 176540 := by
  have h : rise (selected40.R - selected40.r) = 370727 := margin_eq (by decide) (by decide)
  have total := scan_live_40 B (by decide) (by decide) live apart
  rw [h] at total
  exact total

/-- Such a list can represent the entire frontier. Otherwise we could
    keep adding an unrepresented live node and violate the vertical
    bound. The empty frontier is included. Every bound above applies
    to the list obtained here. -/
theorem scan_representatives (n : Nat) :
    ∃ xs : List A.Node,
      (∀ x ∈ xs, Frontier.live (a.schedule A) n x) ∧
      xs.Pairwise (fun x y => ¬ (a.scan A n).same x y) ∧
      ∀ y, Frontier.live (a.schedule A) n y → ∃ x ∈ xs, (a.scan A n).same y x := by
  apply Classical.byContradiction
  intro missing
  have grow (m : Nat) : ∃ xs : List A.Node, xs.length = m ∧
      (∀ x ∈ xs, Frontier.live (a.schedule A) n x) ∧
      xs.Pairwise (fun x y => ¬ (a.scan A n).same x y) := by
    induction m with
    | zero => exact ⟨[], rfl, by simp, .nil⟩
    | succ m ih =>
      obtain ⟨xs, size, live, apart⟩ := ih
      have fresh : ∃ y, Frontier.live (a.schedule A) n y ∧
          ¬ ∃ x ∈ xs, (a.scan A n).same y x := by
        apply Classical.byContradiction
        intro none
        apply missing
        refine ⟨xs, live, apart, ?_⟩
        exact fun y hy => Classical.byContradiction fun h => none ⟨y, hy, h⟩
      obtain ⟨y, hy, unused⟩ := fresh
      refine ⟨y :: xs, by rw [List.length_cons, size], ?_, ?_⟩
      · intro z hz
        rcases List.mem_cons.mp hz with eq | mem
        · exact eq.symm ▸ hy
        · exact live z mem
      · exact .cons (fun x hx same => unused ⟨x, hx, same⟩) apart
  obtain ⟨xs, size, live, apart⟩ := grow
    ((2 * a.C + 1) * (rise (a.R - a.r) / (a.C + 1) + 1) + 1)
  have tooMany := scan_live_vertical A live apart
  rw [size] at tooMany
  exact Nat.not_succ_le_self _ tooMany

end TileOp.Annulus
