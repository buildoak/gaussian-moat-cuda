import TileOp.Source32Data
import TileOp.Overgraph

/-!
# Counting from the origin at K = 32

This file separates three questions. Which components of the annulus
can we enter from zero? Which tile reports account for their points?
What must the totals be if the complete summaries are correct?

The numerical result of a large run is *not* an axiom here. We require
exact reports and explicit hypotheses about the per-group summaries.
-/

namespace TileOp.Source32

open Radial OctantCount Overgraph

/-! ## Adding the central disk exactly once -/

/-- All the folded primes reached from zero. The starting vertex is
    excluded, and each prime on an axis is counted once. -/
def Component (p : Point) := Oct GPrime p ∧ OriginReach GPrime 32 p

/-- Union of the shell components meeting the inner collar. -/
abbrev Source (R : Int) := Arrived (Oct GPrime) 32 101 R

variable {R : Int} {p : Point}

/-- An annular path can be prefixed by a genuine route from zero, since
    the point it starts from is one of the certified entries. -/
theorem source_reached (h : Source R p) : Component p := by
  obtain ⟨hp, _, entry, path⟩ := h
  refine ⟨hp.1, Reach.trans (inner_reached entry) ?_⟩
  exact path.mono fun _ _ e => ⟨.inr e.1.1.1, .inr e.2.1.1.1, e.2.2⟩

/-- Each return to the central disk resets the argument. The next
    outward crossing of radius 101 necessarily supplies a new entry. -/
theorem last_entry (hR : 113 ≤ R) (no : ¬Crosses (Oct GPrime) 32 101 R)
    (path : SeedReach (Oct GPrime) 32 p) : normSq p < 101^2 ∨ Source R p := by
  have gap : 4 * 32 < (R - 101)^2 :=
    Int.lt_of_lt_of_le (by decide : (4 : Int) * 32 < 12^2)
      (sq_mono (by decide) (by omega))
  induction path with
  | refl => exact .inl (by decide)
  | @step x y route e ih =>
    by_cases low : normSq y < 101^2
    · exact .inl low
    have full := origin_of_seed (by decide) (seed_of_octant route)
    have bound := gaussian_barrier (by decide) (by decide) (by omega) gap no full
    have here : Ring (Oct GPrime) 101 R y :=
      ⟨e.2.1, by omega, Int.le_of_lt (landing_before_outer bound e.2.2.2)⟩
    refine .inr ⟨here, ?_⟩
    rcases ih with below | ⟨was, z, hz, through⟩
    · exact ⟨y, inner_of_witness here below (by rw [distSq_symm]; exact e.2.2.2), .refl⟩
    · exact ⟨z, hz, through.step ⟨was, here, e.2.2⟩⟩

theorem split (hR : 113 ≤ R) (no : ¬Crosses (Oct GPrime) 32 101 R) (p : Point) :
    Component p ↔ Disk 10200 p ∨ Source R p := by
  constructor
  · rintro ⟨hp, route⟩
    have fixed : fold p = p := norm_unique ⟨(gprime_fold _).mpr hp.1, fold_octant p⟩ hp
      (normSq_fold p)
    have path := (origin_iff_octant_seed (by decide) (prime_nonzero hp.1)).mp route
    rw [fixed] at path
    exact (last_entry hR no path).imp_left fun l => ⟨hp, by omega⟩
  · rintro (⟨hp, low⟩ | h)
    · exact ⟨hp, prefix_full ⟨hp, by omega⟩⟩
    · exact source_reached h

theorem shell_iff (hR : 113 ≤ R) (no : ¬Crosses (Oct GPrime) 32 101 R)
    (hp : Ring (Oct GPrime) 101 R p) :
    OriginReach GPrime 32 p ↔ Source R p := by
  have l := hp.2.1
  exact ⟨fun h => ((split hR no p).mp ⟨hp.1, h⟩).resolve_left (fun ⟨_, u⟩ => by omega),
    fun h => (source_reached h).2⟩

/-- The shell count may involve several distinct components. Each is
    included once regardless of its number of entries. -/
theorem component_count {n : Nat} (hR : 113 ≤ R) (no : ¬Crosses (Oct GPrime) 32 101 R)
    (count : Counts (Source R) n) : Counts Component (634 + n) := by
  obtain ⟨inside, ni, hi, li⟩ := Replay32.omitted_disk
  obtain ⟨outside, no', ho, lo⟩ := count
  refine ⟨inside ++ outside, List.nodup_append.mpr ⟨ni, no', ?_⟩, ?_, ?_⟩
  · intro p hp q hq eq
    subst q
    have := ((hi p).mp hp).2
    have := ((ho p).mp hq).1.2.1
    omega
  · intro p
    rw [List.mem_append, hi, ho, split hR no]
  · rw [List.length_append, li, lo]

/-- The maximum needs no adjustment. The central disk lies strictly
    inside every site of the annulus. The target may be given in any
    reflected orientation. -/
theorem farthest (hR : 113 ≤ R) (no : ¬Crosses (Oct GPrime) 32 101 R)
    (at_tip : Source R (fold p)) (cap : Upper (Oct GPrime) 32 101 R (normSq p)) :
    OriginReach GPrime 32 p ∧ ∀ q, OriginReach GPrime 32 q → normSq q ≤ normSq p := by
  refine ⟨origin_unfold (source_reached at_tip).2, ?_⟩
  have lower := at_tip.1.2.1
  rw [normSq_fold] at lower
  intro q hq
  by_cases zero : q = (0, 0)
  · rw [zero]
    exact normSq_nonneg p
  have path := (origin_iff_octant_seed (by decide) zero).mp hq
  rw [← normSq_fold q]
  exact (last_entry hR no path).elim (fun h => by omega) (cap _)

/-- Application to the measured geometry. The no-crossing report and
    both numerical summaries are explicit mathematical hypotheses. -/
theorem replay {n : Nat} (result : Replay32.Negative)
    (count : Counts (Source 2823061) n) (at_tip : Source 2823061 (fold p))
    (cap : Upper (Oct GPrime) 32 101 2823061 (normSq p)) :
    Counts Component (634 + n) ∧ OriginReach GPrime 32 p ∧
      ∀ q, OriginReach GPrime 32 q → normSq q ≤ normSq p := by
  have no := Replay32.no_crossing result
  exact ⟨component_count (by decide) no count, farthest (by decide) no at_tip cap⟩

/-! ## Who counts a prime?

The closed squares used for connectivity overlap. For counting only,
exclude the top and right edge. This convention agrees with dividing
each integer coordinate by the tile side and rounding down.
-/

namespace Census

variable (a : Annulus)

def Owns (t : a.Tile) (p : Point) : Prop :=
  t.col * a.S ≤ p.1.toNat ∧ p.1.toNat < (t.col + 1) * a.S ∧
  t.row * a.S ≤ p.2.toNat ∧ p.2.toNat < (t.row + 1) * a.S

private theorem cell {i x : Nat} :
    i * a.S ≤ x ∧ x < (i + 1) * a.S ↔ i = x / a.S := by
  rw [← Nat.le_div_iff_mul_le a.side, ← Nat.div_lt_iff_lt_mul a.side]
  omega

theorem owns_iff {t : a.Tile} {p : Point} :
    Owns a t p ↔ t.col = p.1.toNat / a.S ∧ t.row = p.2.toNat / a.S := by
  rw [Owns, ← and_assoc, cell, cell]

theorem owner_exists {p : Point} (hp : a.graph.point p) : ∃ t, Owns a t p := by
  let t : a.Tile := ⟨p.1.toNat / a.S, p.2.toNat / a.S, _, _, Grid.ring_in_octant hp,
    Grid.band_of_div a.side _, Grid.band_of_div a.side _⟩
  exact ⟨t, (owns_iff a).mpr ⟨rfl, rfl⟩⟩

theorem owner_unique {p : Point} {t u : a.Tile} (ht : Owns a t p) (hu : Owns a u p) :
    t = u := by
  obtain ⟨x, y⟩ := (owns_iff a).mp ht
  obtain ⟨v, w⟩ := (owns_iff a).mp hu
  exact Grid.Job.ext (x.trans v.symm) (y.trans w.symm)

theorem proper {t : a.Tile} {p : Point} (h : Owns a t p) : a.graph.proper t p :=
  ⟨⟨h.1, Nat.le_of_lt h.2.1⟩, h.2.2.1, Nat.le_of_lt h.2.2.2⟩

theorem covers_jump {t : a.Tile} {p q : Point} (h : Owns a t p) (e : a.graph.edge p q) :
    a.graph.halo t q :=
  a.valid.jump _ _ _ (proper a h) e

/-- The whole inner collar belongs to the first tile. This includes
    axis points and any local group with no ports. -/
theorem inner_owner {t : Replay32.shell.Tile} (h : Replay32.shell.inner p)
    (owned : Owns Replay32.shell t p) : t.col = 0 ∧ t.row = 0 := by
  have high : p.2 < 107 := prefix_height ⟨h.1.1, collar_iff.mp h.2⟩
  have oct := h.1.1.2
  obtain ⟨x, y⟩ := (owns_iff Replay32.shell).mp owned
  change t.col = p.1.toNat / 256 at x
  change t.row = p.2.toNat / 256 at y
  omega

/-! ## The two coordinate bytes in a local maximum

A nonzero key carries one squared norm and two offsets in its tile.
The integer identities below concern the format, independently of
which device or program produced the keys.
-/

def packed (t : a.Tile) (p : Point) : Nat :=
  ((normSq p).toNat <<< 16) ||| ((p.1.toNat - t.col * 256) <<< 8) |||
    (p.2.toNat - t.row * 256)

private theorem packed_eq {t : a.Tile} {p : Point}
    (side : a.S = 256) (owned : Owns a t p) :
    packed a t p = (normSq p).toNat * 65536 +
      (p.1.toNat - t.col * 256) * 256 + (p.2.toNat - t.row * 256) := by
  unfold Owns at owned
  simp only [side] at owned
  have lo : p.2.toNat - t.row * 256 < 2 ^ 8 := by omega
  have mid : ((p.1.toNat - t.col * 256) <<< 8) + (p.2.toNat - t.row * 256) < 2 ^ 16 := by
    rw [Nat.shiftLeft_eq]
    omega
  rw [packed, Nat.or_assoc, ← Nat.shiftLeft_add_eq_or_of_lt lo,
    ← Nat.shiftLeft_add_eq_or_of_lt mid, Nat.shiftLeft_eq, Nat.shiftLeft_eq, Nat.add_assoc]

theorem unpack {t : a.Tile} {p : Point} (side : a.S = 256) (bound : a.R ≤ 2823061)
    (hp : a.graph.point p) (owned : Owns a t p) :
    0 < packed a t p ∧ packed a t p < 2 ^ 64 ∧
      ((packed a t p / 65536 : Nat) : Int) = normSq p ∧
      ((t.col * 256 + packed a t p / 256 % 256 : Nat) : Int) = p.1 ∧
      ((t.row * 256 + packed a t p % 256 : Nat) : Int) = p.2 := by
  rw [packed_eq a side owned]
  unfold Owns at owned
  simp only [side] at owned
  change Ring (Oct GPrime) a.r a.R p at hp
  have hi := Int.le_trans hp.2.2
    (sq_mono (Int.natCast_nonneg _) (Int.ofNat_le.mpr bound))
  have lo := prime_norm_lower hp.1.1
  have oct := hp.1.2
  omega

/-- For folded Gaussian primes, equal norms imply the very same point.
    The two offset bytes cannot change the winner. -/
theorem packed_le {t u : a.Tile} {p q : Point} (side : a.S = 256)
    (hp : a.graph.point p) (hq : a.graph.point q)
    (x : Owns a t p) (y : Owns a u q) :
    packed a t p ≤ packed a u q ↔ normSq p ≤ normSq q := by
  by_cases same : normSq p = normSq q
  · have eq := norm_unique hp.1 hq.1 same
    subst q
    rw [owner_unique a x y]
    simp
  rw [packed_eq a side x, packed_eq a side y]
  unfold Owns at x y
  simp only [side] at x y
  have := normSq_nonneg p
  have := normSq_nonneg q
  omega

/-! ## Which tile groups must contribute?

A group with a port is selected when its port can reach an inner mark
in the stitched reports. A group without ports is isolated in its tile.
It must still be selected if it has its own inner mark. Ignoring this
second case would preserve the crossing verdict but could lose points.
-/

variable (A : a.Reports)

noncomputable def label (t : a.Tile) (p : Point) : Nat :=
  A.dense a.inner a.outer t (Local.rootAt a.graph a.K a.C A.bits t p)

abbrev Key := a.Tile × Nat

def Contains (k : Key a) (p : Point) : Prop :=
  a.graph.point p ∧ Owns a k.1 p ∧ label a A k.1 p = k.2

theorem disjoint {x y : Key a} {p : Point} (hx : Contains a A x p) (hy : Contains a A y p) :
    x = y := by
  have same := owner_unique a hx.2.1 hy.2.1
  apply Prod.ext same
  rw [← hx.2.2, ← hy.2.2, same]

def Selected (k : Key a) : Prop :=
  let wire := A.densify a.inner a.outer a.valid
  0 < k.2 ∧ (A.markBit a.inner a.outer a.inner k.1 (k.2 - 1) = true ∨
    ∃ u v : a.graph.Port, u.tile = k.1 ∧ wire.name u = k.2 ∧
      Reach wire.link u v ∧ wire.flag a.inner v)

private theorem root_link {p q : Point} {t : a.Tile}
    (hp : a.graph.point p ∧ a.graph.halo t p) (hq : a.graph.point q ∧ a.graph.halo t q) :
    Local.rootAt a.graph a.K a.C A.bits t p = Local.rootAt a.graph a.K a.C A.bits t q ↔
    Reach (a.graph.induced (a.graph.halo t)) p q := by
  rw [Local.clip a.graph (K := a.K) rfl]
  exact Local.labels_iff ((A.bits t).scan_pass a.bound) (A.bits t).index_inj hp hq

private theorem label_link {p q : Point} {t : a.Tile}
    (hp : a.graph.point p ∧ a.graph.halo t p) (hq : a.graph.point q ∧ a.graph.halo t q)
    (pos : 0 < label a A t p) (he : label a A t p = label a A t q) :
    Reach (a.graph.induced (a.graph.halo t)) p q := by
  have keep (z : Point) (h : 0 < label a A t z) :
      A.retained a.inner a.outer t (Local.rootAt a.graph a.K a.C A.bits t z) :=
    Classical.byContradiction fun bad =>
      Nat.ne_of_gt h ((A.omitted_iff a.inner a.outer t _).mpr bad)
  exact (root_link a A hp hq).mp
    (A.dense_inj a.inner a.outer (keep p pos) (keep q (he ▸ pos)) he)

private theorem port_name {p : Point} {u : a.graph.Port} (h : a.graph.group u p) :
    (A.densify a.inner a.outer a.valid).name u = label a A u.tile p := by
  have raw := (Local.halo_label a.graph a.valid rfl a.bound u (A.bits u.tile)
    (A.member u) (a.graph.group_valid a.valid h)).mpr h
  exact congrArg (A.dense a.inner a.outer u.tile) raw


/-- Exact reports suffice to select every source-reachable prime,
    including primes assigned to a group with no face contact. -/
theorem selected_iff {p : Point} {t : a.Tile} (pt : a.graph.point p)
    (owned : Owns a t p) :
    Selected a A (t, label a A t p) ↔ Arrived (Oct GPrime) a.K a.r a.R p := by
  let wire := A.densify a.inner a.outer a.valid
  have halo := a.valid.inside t p (proper a owned)
  have psite : a.graph.point p ∧ a.graph.halo t p := ⟨pt, halo⟩
  change 0 < label a A t p ∧
    (A.markBit a.inner a.outer a.inner t (label a A t p - 1) = true ∨
    ∃ u v : a.graph.Port, u.tile = t ∧ wire.name u = label a A t p ∧
      Reach wire.link u v ∧ wire.flag a.inner v) ↔ _
  rw [wire.link_eq a.valid rfl a.bound, wire.flag_eq a.valid rfl a.bound,
    A.markBit_iff]
  constructor
  · rintro ⟨pos, hit | visits⟩
    · obtain ⟨q, listed, inner, same⟩ := hit
      rw [Nat.sub_add_cancel pos] at same
      have localPath := label_link a A psite (((A.bits t).sites_mem q).mp listed) pos same.symm
      exact ⟨pt, q, inner, (a.graph.global_walk localPath).symm a.valid.symm⟩
    · obtain ⟨u, v, rfl, same, path, q, inner, hq⟩ := visits
      have sample := a.graph.group_mem (A.member u)
      have step := label_link a A psite (a.graph.group_valid a.valid sample) pos same.symm
      have hp : a.graph.group u p :=
        ⟨_, A.member u, step.symm (a.graph.induced_symm a.valid _)⟩
      exact ⟨pt, q, inner, (a.graph.descend a.valid hp hq path).symm a.valid.symm⟩
  · rintro ⟨_, q, inner, path⟩
    have back : Reach a.graph.edge p q := path.symm a.valid.symm
    by_cases missing : a.graph.Portless t p
    · obtain ⟨inside, localPath⟩ := a.graph.portless_closed a.valid pt halo missing back
      have qsite : a.graph.point q ∧ a.graph.halo t q := ⟨inner.1, a.valid.inside _ _ inside⟩
      have listed := ((A.bits t).sites_mem q).mpr qsite
      have same := (root_link a A psite qsite).mpr localPath
      have keep : A.retained a.inner a.outer t (Local.rootAt a.graph a.K a.C A.bits t p) :=
        ⟨q, listed, same.symm, .inl inner⟩
      have pos : 0 < label a A t p := by
        rw [label, A.dense_rank a.inner a.outer keep]
        omega
      refine ⟨pos, .inl ⟨q, listed, inner, ?_⟩⟩
      rw [Nat.sub_add_cancel pos]
      exact congrArg (A.dense a.inner a.outer t) same.symm
    · obtain ⟨u, rfl, hu⟩ := Classical.byContradiction missing
      obtain ⟨v, hv, way⟩ := a.graph.lift a.valid hu back
      rw [← port_name a A hu]
      exact ⟨(A.label_bounds a.inner a.outer a.valid u).1,
        .inr ⟨u, v, rfl, rfl, way, q, inner, hv⟩⟩

theorem omitted_unreachable {t : a.Tile} {p : Point} (pt : a.graph.point p)
    (owned : Owns a t p) (zero : label a A t p = 0) :
    ¬ Arrived (Oct GPrime) a.K a.r a.R p := by
  intro path
  exact Nat.ne_of_gt ((selected_iff a A pt owned).mpr path).1 zero

/-- For a capacity-valid tile the selected point has a one-based
    name and the companion array index is between 0 and 127. -/
theorem index_bounds {t : a.Tile} {p : Point} (owned : Owns a t p)
    (fits : (A.rootMask a.inner a.outer t).count true ≤ 128)
    (path : Arrived (Oct GPrime) a.K a.r a.R p) :
    0 < label a A t p ∧ label a A t p - 1 < 128 := by
  have pos : 0 < label a A t p := ((selected_iff a A path.1 owned).mpr path).1
  have keep : A.retained a.inner a.outer t (Local.rootAt a.graph a.K a.C A.bits t p) :=
    Classical.byContradiction fun bad =>
      Nat.ne_of_gt pos ((A.omitted_iff a.inner a.outer t _).mpr bad)
  have upper := ((A.dense_range a.inner a.outer t (label a A t p)).mp ⟨_, keep, rfl⟩).2
  exact ⟨pos, by omega⟩

/-! ## Summing the groups

The following two numbers are sufficient. Empty groups contribute
zero to both. A singleton in a halo may contribute zero if another
tile owns its only prime.
-/

structure Totals where
  count : Nat
  peak : Nat

def empty : Totals := ⟨0, 0⟩

def merge (x y : Totals) : Totals := ⟨x.count + y.count, max x.peak y.peak⟩

def Measures (P : Point → Prop) (v : Totals) : Prop :=
  Counts P v.count ∧ (∀ p, P p → normSq p ≤ v.peak) ∧
    (v.peak = 0 ∨ ∃ p, P p ∧ normSq p = v.peak)

theorem merge_correct {x y : Totals} {P Q : Point → Prop}
    (separate : ∀ p, P p → Q p → False) (left : Measures P x) (right : Measures Q y) :
    Measures (fun p => P p ∨ Q p) (merge x y) := by
  obtain ⟨⟨us, nu, hu, lu⟩, up, top⟩ := left
  obtain ⟨⟨vs, nv, hv, lv⟩, uq, second⟩ := right
  refine ⟨⟨us ++ vs, List.nodup_append.mpr ⟨nu, nv, ?_⟩, ?_, ?_⟩, ?_, ?_⟩
  · rintro u h v k rfl
    exact separate _ ((hu _).mp h) ((hv _).mp k)
  · intro p
    rw [List.mem_append, hu, hv]
  · rw [List.length_append, lu, lv]
    rfl
  · rintro p (hp | hq)
    · exact Int.le_trans (up p hp) (Int.ofNat_le.mpr (Nat.le_max_left _ _))
    · exact Int.le_trans (uq p hq) (Int.ofNat_le.mpr (Nat.le_max_right _ _))
  · change max x.peak y.peak = 0 ∨ ∃ p, _ ∧ normSq p = ((max x.peak y.peak : Nat) : Int)
    by_cases le : x.peak ≤ y.peak
    · rw [Nat.max_eq_right le]
      exact second.imp_right fun ⟨p, hp, h⟩ => ⟨p, .inr hp, h⟩
    · rw [Nat.max_eq_left (Nat.le_of_not_ge le)]
      exact top.imp_right fun ⟨p, hp, h⟩ => ⟨p, .inl hp, h⟩

structure Item where
  key : Key a
  value : Totals

def sum (xs : List (Item a)) : Totals := xs.foldr (fun row v => merge row.value v) empty

def covers (xs : List (Item a)) (p : Point) : Prop :=
  ∃ row ∈ xs, Contains a A row.key p

/-- Every local total includes the owned points of its group once.
    The groups may arrive in any order. -/
theorem sum_correct (xs : List (Item a)) (nd : (xs.map Item.key).Nodup)
    (localCounts : ∀ row ∈ xs, Measures (Contains a A row.key) row.value) :
    Measures (covers a A xs) (sum a xs) := by
  induction xs with
  | nil =>
    have none : covers a A [] = fun _ => False := by funext p; simp [covers]
    rw [none]
    exact ⟨⟨[], by simp, by simp, rfl⟩, fun _ h => h.elim, .inl rfl⟩
  | cons x xs ih =>
    rw [List.map_cons, List.nodup_cons] at nd
    have regions : covers a A (x :: xs) = fun p => Contains a A x.key p ∨ covers a A xs p := by
      funext p
      simp [covers]
    rw [regions]
    apply merge_correct _ (localCounts _ List.mem_cons_self)
      (ih nd.2 fun row h => localCounts row (List.mem_cons_of_mem _ h))
    rintro p here ⟨y, mem, there⟩
    exact nd.1 (List.mem_map.mpr ⟨y, mem, disjoint a A there here⟩)

/-- An exact inventory of the contributing groups. An empty group may
    be skipped. Duplicate tile and label pairs are forbidden. -/
structure Exact (xs : List (Item a)) : Prop where
  distinct : (xs.map Item.key).Nodup
  sound : ∀ row ∈ xs, Selected a A row.key
  complete : ∀ k, Selected a A k → (∃ p, Contains a A k p) → k ∈ xs.map Item.key
  localCounts : ∀ row ∈ xs, Measures (Contains a A row.key) row.value

theorem exact_sum {xs : List (Item a)} (good : Exact a A xs) :
    Measures (Arrived (Oct GPrime) a.K a.r a.R) (sum a xs) := by
  have same : Arrived (Oct GPrime) a.K a.r a.R = covers a A xs := by
    funext p
    apply propext
    constructor
    · intro path
      obtain ⟨t, own⟩ := owner_exists a path.1
      have listed := good.complete _ ((selected_iff a A path.1 own).mpr path)
        ⟨p, path.1, own, rfl⟩
      obtain ⟨x, hx, eq⟩ := List.mem_map.mp listed
      exact ⟨x, hx, eq.symm ▸ (show Contains a A (t, label a A t p) p from
        ⟨path.1, own, rfl⟩)⟩
    · rintro ⟨x, hx, hp, own, he⟩
      apply (selected_iff a A hp own).mp
      rw [he]
      exact good.sound _ hx
  rw [same]
  exact sum_correct a A xs good.distinct good.localCounts

/-- Start with a table of all local summaries. Keep a row when its
    group carries an inner mark or it can reach one by the ports. -/
noncomputable def contributing (rows : List (Item a)) : List (Item a) := by
  classical
  exact rows.filter fun row => decide (Selected a A row.key)

/-- A sufficient condition stated entirely on the input table. It
    does not require identifying any global component in advance. -/
theorem exact_of_table {rows : List (Item a)}
    (distinct : (rows.map Item.key).Nodup)
    (fits : ∀ t, (A.rootMask a.inner a.outer t).count true ≤ 128)
    (slots : ∀ t j, j < 128 → (t, j + 1) ∈ rows.map Item.key)
    (truth : ∀ row ∈ rows, Measures (Contains a A row.key) row.value) :
    Exact a A (contributing a A rows) := by
  classical
  unfold contributing
  refine ⟨List.Nodup.sublist (List.Sublist.map _ List.filter_sublist) distinct, ?_, ?_, ?_⟩
  · exact fun _ h => of_decide_eq_true (List.mem_filter.mp h).2
  · rintro ⟨t, l⟩ selected ⟨p, pt, owned, eq⟩
    change label a A t p = l at eq
    subst l
    have path := (selected_iff a A pt owned).mp selected
    obtain ⟨pos, bound⟩ := index_bounds a A owned (fits t) path
    have slot := slots t _ bound
    rw [Nat.sub_add_cancel pos] at slot
    obtain ⟨row, mem, same⟩ := List.mem_map.mp slot
    refine List.mem_map.mpr ⟨row, List.mem_filter.mpr ⟨mem, ?_⟩, same⟩
    exact decide_eq_true (same.symm ▸ selected)
  · exact fun row h => truth row (List.mem_filter.mp h).1

/-! ## Grouping by components -/

theorem merge_assoc (x y z : Totals) :
    merge (merge x y) z = merge x (merge y z) := by
  simp [merge, Nat.add_assoc, Nat.max_assoc]

theorem sum_append (xs ys : List (Item a)) :
    sum a (xs ++ ys) = merge (sum a xs) (sum a ys) := by
  induction xs with
  | nil =>
    change sum a ys = merge empty (sum a ys)
    simp [merge, empty]
  | cons x xs ih =>
    change merge x.value (sum a (xs ++ ys)) = merge (merge x.value (sum a xs)) (sum a ys)
    rw [ih, merge_assoc]

def total (groups : List (List (Item a))) : Totals :=
  (groups.map (sum a)).foldr merge empty

/-- The grouping can be by final component, in order of retirement, or by
    any other partition. Only the flattened inventory matters. -/
theorem grouped_eq (groups : List (List (Item a))) :
    total a groups = sum a groups.flatten := by
  induction groups with
  | nil => rfl
  | cons xs gs ih =>
    change merge (sum a xs) (total a gs) = sum a (xs :: gs).flatten
    rw [List.flatten_cons, sum_append, ih]

theorem grouped {groups : List (List (Item a))} (good : Exact a A groups.flatten) :
    Measures (Arrived (Oct GPrime) a.K a.r a.R) (total a groups) := by
  rw [grouped_eq]
  exact exact_sum a A good

private theorem source_nonempty (hR : 107 ≤ R) : ∃ z, Source R z := by
  obtain ⟨xs, _, mem, len⟩ := collar_count hR
  have inner := (mem (xs[0]'(by omega))).mp (List.getElem_mem _)
  exact ⟨_, inner.1, _, inner, .refl⟩

variable {reports : Replay32.shell.Reports}
  {groups : List (List (Item Replay32.shell))}

/-- If a complete scan is negative and the selected summaries are exact,
    the total supplies both the octant count (after adding 634) and the
    squared norm of a farthest point of the full origin component. -/
theorem weighted_replay (result : Replay32.Negative)
    (good : Exact Replay32.shell reports groups.flatten) :
    Counts Component (634 + (total Replay32.shell groups).count) ∧
      ∃ p, Component p ∧ normSq p = (total Replay32.shell groups).peak ∧
        ∀ q, OriginReach GPrime 32 q → normSq q ≤ normSq p := by
  obtain ⟨count, cap, hit⟩ := grouped Replay32.shell reports good
  have no := Replay32.no_crossing result
  refine ⟨component_count (by decide) no count, ?_⟩
  rcases hit with zero | ⟨p, reached, norm⟩
  · obtain ⟨q, hq⟩ := source_nonempty (R := 2823061) (by decide)
    have := cap q hq
    have := prime_norm_lower hq.1.1.1
    omega
  · have c := source_reached reached
    have same : fold p = p := norm_unique ⟨(gprime_fold _).mpr c.1.1, fold_octant p⟩ c.1
      (normSq_fold p)
    refine ⟨p, c, norm, (farthest (by decide) no (same.symm ▸ reached) ?_).2⟩
    rw [norm]
    exact cap

/-- A candidate prime of the reported norm is determined up to the
    symmetries of the square. No path to that candidate is assumed. -/
theorem weighted_tip (result : Replay32.Negative)
    (good : Exact Replay32.shell reports groups.flatten)
    (prime : GPrime p) (norm : normSq p = (total Replay32.shell groups).peak) :
    OriginReach GPrime 32 p ∧ ∀ q, OriginReach GPrime 32 q → normSq q ≤ normSq p := by
  obtain ⟨_, z, hz, high, bound⟩ := weighted_replay result good
  have same : fold p = z := norm_unique ⟨(gprime_fold _).mpr prime, fold_octant p⟩ hz.1
    (by rw [normSq_fold, norm, high])
  exact ⟨origin_unfold (same.symm ▸ hz.2), by rw [norm, ← high]; exact bound⟩

end Census

end TileOp.Source32
