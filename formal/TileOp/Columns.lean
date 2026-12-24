import TileOp.Theorem

/-!
# Where does a column end?

The first n columns end at the seam x = nS. Their halos continue another C.
For n positive, the scan answers exactly the crossing question for x ≤ nS + C.

But what if both ends of a jump lie to the right of the seam? Take the
lower endpoint. On the seam we can find a lattice point in the annulus
at the same height or at most C higher. Both ends of the jump lie within
C of that point in each coordinate. It need not be prime. All we use is
that it makes a tile active. The halo of that tile sees the whole jump.
-/

namespace TileOp.Annulus
open Radial

variable {a : Annulus} {n : Nat} {x y : Point}

private abbrev clipped (a : Annulus) (n : Nat) :=
  Ring (Oct (fun p => GPrime p ∧ p.1 ≤ (n * a.S + a.C : Nat))) a.r a.R

private abbrev links (a : Annulus) (n : Nat) :=
  Frontier.edges (Grid.hostSchedule a.valid) n

/-! ## From a reported crossing to a walk -/

private theorem in_range {t : a.Tile} (past : t.col < n)
    (point : a.graph.point x) (h : a.graph.halo t x) :
    clipped a n x := by
  have last : x.1.toNat ≤ (t.col + 1) * a.S + a.C := h.1.2
  have := Nat.mul_le_mul_right a.S (show t.col + 1 ≤ n from past)
  exact ⟨⟨⟨point.1.1, by omega⟩, point.1.2⟩, point.2⟩

private theorem at_node {u : a.graph.Host} (past : u.tile.col < n) (mem : u.members x) :
    clipped a n x := by
  obtain ⟨p, rfl⟩ := a.graph.host_surj u
  obtain ⟨point, halo⟩ := a.graph.group_valid a.valid (p := p) mem
  exact in_range past point halo

private theorem inside_node {u : a.graph.Host} (past : u.tile.col < n)
    (hx : u.members x) (hy : u.members y) :
    Reach (Edge (clipped a n) a.K) x y := by
  obtain ⟨p, rfl⟩ := a.graph.host_surj u
  change a.graph.group p y at hy
  rw [a.graph.group_at a.valid (p := p) hx] at hy
  exact hy.mono fun _ _ e =>
    ⟨in_range past e.2.2.1 e.1, in_range past e.2.2.2.1 e.2.1, e.2.2.2.2⟩

private theorem follow {u v : a.graph.Host} (first : u.tile.col < n)
    (hx : u.members x) (hy : v.members y) (path : Reach (links a n) u v) :
    Reach (Edge (clipped a n) a.K) x y := by
  induction path generalizing y with
  | refl => exact inside_node first hx hy
  | @step r s _ e ih =>
    obtain ⟨_, last, p, q, hp, hq, bridge⟩ := e
    obtain ⟨z, hz⟩ := a.graph.port_nonempty p
    have left : r.members z := by rw [← hp]; exact a.graph.group_mem hz
    rw [bridge.2] at hz
    have right : s.members z := by rw [← hq]; exact a.graph.group_mem hz
    exact (ih left).trans (inside_node last right hy)

/-- A crossing reported so far uses only sites in the halos seen so far. -/
private theorem corridor_of_scan (A : a.Reports) (yes : (a.scan A n).span) :
    0 < n ∧ Crosses (Oct (fun p => GPrime p ∧ p.1 ≤ (n * a.S + a.C : Nat))) a.K a.r a.R := by
  rw [a.scan_iff A n, (Frontier.invariant _ _ _ _).span] at yes
  obtain ⟨u, v, ⟨first, x, lo, hx⟩, ⟨last, y, hi, hy⟩, path⟩ := yes
  exact ⟨Nat.lt_of_le_of_lt (Nat.zero_le _) first, x, y,
    ⟨at_node first hx, lo.2⟩, ⟨at_node last hy, hi.2⟩, follow first hx hy path⟩

/-! ## From a walk to a reported crossing -/

private theorem point_of_corridor (h : clipped a n x) : a.graph.point x :=
  ⟨⟨h.1.1.1, h.1.2⟩, h.2⟩

open Grid

/-- The section lemma permits moving either up or down. If it moves down,
    use the old height. This is high enough for the inner circle and the
    move to the left keeps us inside the outer one. -/
private theorem seam {r R u v z c : Nat} (hr : r < R)
    (p : InOctant r R u v) (left : z ≤ u) (right : u ≤ z + c) :
    ∃ h, InOctant r R z h ∧ v ≤ h ∧ h ≤ v + c := by
  have small := Nat.mul_self_le_mul_self left
  have room := Nat.le_trans (Nat.add_le_add small small) p.diagonal
  obtain ⟨h, inside, near⟩ := section_transport hr p room (d := c) ⟨right, by omega⟩
  rcases Nat.le_total v h with low | high
  · exact ⟨h, inside, low, near.2⟩
  · have tall := Nat.mul_self_le_mul_self high
    exact ⟨v, ⟨Nat.le_trans left p.1, Nat.le_trans inside.2.1 (Nat.add_le_add_left tall _),
      Nat.le_trans (Nat.add_le_add_right small _) p.2.2⟩, Nat.le_refl _, Nat.le_add_right _ _⟩

/-- Both ends are in the last halo strip, possibly above a clipped row. -/
private theorem beyond {i : Nat} (hx : clipped a (i + 1) x) (hy : clipped a (i + 1) y)
    (left : (i + 1) * a.S ≤ x.1.toNat) (right : (i + 1) * a.S ≤ y.1.toNat)
    (low : x.2.toNat ≤ y.2.toNat) (high : y.2.toNat ≤ x.2.toNat + a.C) :
    ∃ t : a.Tile, t.col < i + 1 ∧ a.graph.halo t x ∧ a.graph.halo t y := by
  have ex : x.1.toNat ≤ (i + 1) * a.S + a.C := by have := hx.1.1.2; omega
  have ey : y.1.toNat ≤ (i + 1) * a.S + a.C := by have := hy.1.1.2; omega
  obtain ⟨h, in_ring, lo, hi⟩ := seam a.radii (ring_in_octant (point_of_corridor hx)) left ex
  have proper : Proper a.S i (h / a.S) ((i + 1) * a.S) h :=
    ⟨Band.stop i _, band_of_div a.side h⟩
  let t : a.Tile := ⟨i, h / a.S, _, _, in_ring, proper⟩
  refine ⟨t, Nat.lt_succ_self _, edge_coverage proper ?_ ?_, edge_coverage proper ?_ ?_⟩ <;>
    dsimp only [Near] <;> omega

/-- Every jump in the clipped annulus has a witness in the processed prefix.
    The two points may coincide. This also covers an isolated starting point. -/
private theorem cover_pair (hn : 0 < n) (hx : clipped a n x) (hy : clipped a n y)
    (jump : distSq x y ≤ a.K) :
    ∃ t : a.Tile, t.col < n ∧ a.graph.halo t x ∧ a.graph.halo t y := by
  have near : Near a.C x.1.toNat y.1.toNat ∧ Near a.C x.2.toNat y.2.toNat := by
    have := bounds_of_distSq (by omega) (margin_spec a.jump).2 jump
    unfold Near C
    omega
  have past {t : a.Tile} {z : Point} (p : a.graph.proper t z)
      (before : z.1.toNat < n * a.S) : t.col < n := by
    have start : t.col * a.S ≤ z.1.toNat := p.1.1
    exact Nat.lt_of_not_ge fun later => Nat.not_le.mpr before
      (Nat.le_trans (Nat.mul_le_mul_right a.S later) start)
  by_cases l : x.1.toNat < n * a.S
  · obtain ⟨t, ht⟩ := a.valid.cover x (point_of_corridor hx)
    exact ⟨t, past ht l, a.valid.inside _ _ ht, edge_coverage ht near.1 near.2⟩
  by_cases r : y.1.toNat < n * a.S
  · obtain ⟨t, ht⟩ := a.valid.cover y (point_of_corridor hy)
    exact ⟨t, past ht r, edge_coverage ht near.1.symm near.2.symm, a.valid.inside _ _ ht⟩
  obtain ⟨i, rfl⟩ := Nat.exists_eq_succ_of_ne_zero (Nat.ne_of_gt hn)
  rcases Nat.le_total x.2.toNat y.2.toNat with lo | hi
  · exact beyond hx hy (Nat.le_of_not_gt l) (Nat.le_of_not_gt r) lo near.2.2
  obtain ⟨t, seen, b, c⟩ := beyond hy hx (Nat.le_of_not_gt r) (Nat.le_of_not_gt l) hi near.2.1
  exact ⟨t, seen, c, b⟩

private theorem one_face {p : a.graph.Port} {u : a.Tile}
    (past : p.tile.col < n) (seen : u.col < n)
    (hp : a.graph.group p x) (hu : a.graph.halo u x) (face : a.graph.Facing p.tile u) :
    ∃ q : a.graph.Port, q.tile = u ∧ a.graph.group q x ∧
      Reach (links a n) (a.graph.hostOf p) (a.graph.hostOf q) := by
  obtain ⟨f, g, opp⟩ := face
  obtain ⟨point, ht⟩ := a.graph.group_valid a.valid hp
  have strip := (a.valid.shared _ _ _ _ x opp).mpr ⟨ht, hu⟩
  obtain ⟨r, rt, rf, hr⟩ := a.graph.port_exists point strip
  rw [← rt, ← rf] at opp
  obtain ⟨q, qt, _, b, _⟩ := a.graph.copy_port a.valid r opp
  have same := a.graph.host_eq_iff.mpr (a.graph.group_overlap a.valid rt (a.graph.group_mem hr) hp)
  rw [b.2] at hr
  have last : q.tile.col < n := by rw [qt]; exact seen
  exact ⟨q, qt, a.graph.group_mem hr, Reach.single ⟨past, last, r, q, same, rfl, b⟩⟩

private theorem left_of {r R S : Nat} {t u : Job r R S}
    (h : Facing t u) (lt : t.col < u.col) : t.col + 1 = u.col ∧ t.row = u.row := by
  obtain ⟨f, g, face⟩ := h
  obtain ⟨_, rfl⟩ := opposite_adjacent face lt
  cases g <;> simp [Opposite] at face <;> exact face

/-- A corner switch between two different tiles never needs an unseen tile.
    An unseen neighbour could touch the prefix on only one of its faces. -/
private theorem change_tile {p : a.graph.Port} {u : a.Tile}
    (past : p.tile.col < n) (seen : u.col < n)
    (hp : a.graph.group p x) (hu : a.graph.halo u x) :
    ∃ q : a.graph.Port, q.tile = u ∧ a.graph.group q x ∧
      Reach (links a n) (a.graph.hostOf p) (a.graph.hostOf q) := by
  obtain ⟨point, ht⟩ := a.graph.group_valid a.valid hp
  rcases a.valid.overlap _ _ _ point ht hu with eq | face | ⟨v, tv, vu, hv⟩
  · exact ⟨p, eq, hp, .refl⟩
  · exact one_face past seen hp hu face
  · by_cases early : v.col < n
    · obtain ⟨r, rt, hr, first⟩ := one_face past early hp hv tv
      rw [← rt] at vu early
      obtain ⟨q, qt, hq, second⟩ := one_face early seen hr hu vu
      exact ⟨q, qt, hq, first.trans second⟩
    · obtain ⟨f, g, opp⟩ := vu
      obtain ⟨pc, pr⟩ := left_of tv (by omega)
      obtain ⟨uc, ur⟩ := left_of (t := u) (u := v) ⟨g, f, opposite_symm opp⟩ (by omega)
      exact ⟨p, Job.ext (Nat.succ.inj (pc.trans uc.symm)) (pr.trans ur.symm), hp, .refl⟩

private theorem lift_inside {p : a.graph.Port} (hn : 0 < n)
    (past : p.tile.col < n) (hp : a.graph.group p x)
    (path : Reach (Edge (clipped a n) a.K) x y) :
    ∃ q : a.graph.Port, q.tile.col < n ∧ a.graph.group q y ∧
      Reach (links a n) (a.graph.hostOf p) (a.graph.hostOf q) := by
  induction path with
  | refl => exact ⟨p, past, hp, .refl⟩
  | @step z b _ e ih =>
    obtain ⟨r, prev, hr, first⟩ := ih
    have step : a.graph.edge z b := ⟨point_of_corridor e.1, point_of_corridor e.2.1, e.2.2⟩
    obtain ⟨t, seen, hz, hb⟩ := cover_pair hn e.1 e.2.1 e.2.2.2
    obtain ⟨q, qt, hq, second⟩ := change_tile prev seen hr hz
    rw [← qt] at hz hb seen
    exact ⟨q, seen, a.graph.group_step hq ⟨hz, hb, step⟩, first.trans second⟩

/-- The exact vertical cut for every finite prefix, including the empty one. -/
theorem scan_corridor_iff (A : a.Reports) (n : Nat) :
    (a.scan A n).span ↔
    0 < n ∧ Crosses (Oct (fun p => GPrime p ∧ p.1 ≤ (n * a.S + a.C : Nat))) a.K a.r a.R := by
  refine ⟨corridor_of_scan A, ?_⟩
  rw [a.scan_iff A n, (Frontier.invariant _ _ _ _).span]
  rintro ⟨hn, x, y, lo, hi, path⟩
  have start : a.inner x := ⟨point_of_corridor lo.1, lo.2⟩
  have stop : a.outer y := ⟨point_of_corridor hi.1, hi.2⟩
  have walk : Reach a.graph.edge x y :=
    path.mono fun _ _ e => ⟨point_of_corridor e.1, point_of_corridor e.2.1, e.2.2⟩
  have zero : distSq x x ≤ a.K := by simpa [distSq] using a.jump
  obtain ⟨t, seen, ht, _⟩ := cover_pair hn lo.1 lo.1 zero
  have contact : ∃ p : a.graph.Port, p.tile = t ∧ a.graph.group p x := by
    apply Classical.byContradiction
    intro none
    exact a.separated _ _ _ start stop
      (a.graph.portless_closed a.valid start.1 ht none .refl).1
      (a.graph.portless_closed a.valid start.1 ht none walk).1
  obtain ⟨p, pt, hp⟩ := contact
  rw [← pt] at seen
  obtain ⟨q, last, hq, lifts⟩ := lift_inside hn seen hp path
  exact ⟨a.graph.hostOf p, a.graph.hostOf q,
    ⟨seen, x, start, hp⟩, ⟨last, y, stop, hq⟩, lifts⟩

end TileOp.Annulus
