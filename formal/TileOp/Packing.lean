import TileOp.Examples

/-!
# When does a whole family of reports fit?

Divide each halo bitmap into a square array of disjoint cells. Choose
the cell width so any two sites in one cell are within one jump. Two
different groups cannot occupy the same cell. The same argument within
one face bounds its port count, even though a cell can meet several faces.

This elementary bound works for the small examples in this paper. It
leaves the production-size capacity checks in place.
-/

namespace TileOp.Annulus

open Radial

/-- At most d cells along each axis, w lattice sites on a side.
    The last row and column of cells may be incomplete. -/
structure Cover (a : Annulus) where
  w : Nat
  d : Nat
  positive : 0 < w
  fits : a.pitch ≤ d * w
  close : 2 * ((w : Int) - 1) ^ 2 ≤ a.K

namespace Cover

variable {a : Annulus} (c : Cover a)

def cell (t : a.Tile) (p : Point) : Nat :=
  (p.1 - (a.base t).1).toNat / c.w + c.d * ((p.2 - (a.base t).2).toNat / c.w)

private theorem coordinate {x y : Int} (lo : x ≤ y) (hi : y < x + a.pitch) :
    (y-x).toNat / c.w < c.d := by
  apply (Nat.div_lt_iff_lt_mul c.positive).mpr
  have enough := c.fits
  omega

theorem cell_bound {t : a.Tile} {p : Point}
    (hp : Local.Bitmap.inBox (a.base t) a.pitch p) : c.cell t p < c.d * c.d := by
  have hx := c.coordinate hp.1 hp.2.1
  have hy := c.coordinate hp.2.2.1 hp.2.2.2
  unfold cell
  exact Nat.lt_of_lt_of_le (Nat.add_lt_add_right hx _)
    (by rw [Nat.add_comm, ← Nat.mul_succ]; exact Nat.mul_le_mul_left _ hy)

private theorem difference {x y b : Int} (hx : b ≤ x) (hy : b ≤ y)
    (eq : (x-b).toNat / c.w = (y-b).toNat / c.w) :
    -((c.w : Int)-1) ≤ x-y ∧ x-y ≤ (c.w : Int)-1 := by
  have h₁ := Nat.div_add_mod (x-b).toNat c.w
  have h₂ := Nat.div_add_mod (y-b).toNat c.w
  rw [eq] at h₁
  have r₁ := Nat.mod_lt (x-b).toNat c.positive
  have r₂ := Nat.mod_lt (y-b).toNat c.positive
  omega

theorem nearby {t : a.Tile} {p q : Point}
    (hp : Local.Bitmap.inBox (a.base t) a.pitch p)
    (hq : Local.Bitmap.inBox (a.base t) a.pitch q)
    (same : c.cell t p = c.cell t q) : distSq p q ≤ a.K := by
  have hp₁ := c.coordinate hp.1 hp.2.1
  have hq₁ := c.coordinate hq.1 hq.2.1
  have hd : 0 < c.d := Nat.lt_of_le_of_lt (Nat.zero_le _) hp₁
  unfold cell at same
  have x := congrArg (fun n => n % c.d) same
  have y := congrArg (fun n => n / c.d) same
  simp only [Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt hp₁, Nat.mod_eq_of_lt hq₁] at x
  simp only [Nat.add_mul_div_left _ _ hd, Nat.div_eq_of_lt hp₁, Nat.div_eq_of_lt hq₁,
    Nat.zero_add] at y
  exact Int.le_trans (distSq_of_box (c.difference hp.1 hq.1 x)
    (c.difference hp.2.2.1 hq.2.2.1 y)) c.close

/-- An injection into the first m natural numbers can have at most m
    arguments. Remove one used value and close up the gap. -/
private theorem tally {n m : Nat} (f : Fin n → Nat) (small : ∀ i, f i < m)
    (inj : ∀ i j, f i = f j → i = j) : n ≤ m := by
  induction n generalizing m with
  | zero => exact Nat.zero_le _
  | succ n ih =>
    let g := fun i : Fin n => if f i.succ < f 0 then f i.succ else f i.succ - 1
    have fresh (i : Fin n) : f i.succ ≠ f 0 :=
      fun e => Fin.succ_ne_zero i (inj i.succ 0 e)
    have range (i : Fin n) : g i < m - 1 := by
      have := small i.succ
      have := small 0
      have := fresh i
      unfold g
      split <;> omega
    have unique (i j : Fin n) (h : g i = g j) : i = j := by
      have ei := fresh i
      have ej := fresh j
      apply Fin.succ_inj.mp
      apply inj
      unfold g at h
      split at h <;> split at h <;> omega
    have := ih g range unique
    have := small 0
    omega

variable (A : a.Reports)

private theorem port_eq {p q : a.graph.Port} (tile : p.tile = q.tile)
    (side : p.face = q.face) (near : distSq (A.sample p) (A.sample q) ≤ a.K) :
    p = q := by
  have hp := A.member p
  have hq := A.member q
  have same : p.members (A.sample q) := by
    rw [a.graph.members_eq a.valid hp]
    by_cases eq : A.sample p = A.sample q
    · rw [eq]
      exact .refl
    have vp := a.graph.member_valid a.valid hp
    have vq := a.graph.member_valid a.valid hq
    rw [← tile, ← side] at vq
    exact Reach.single ⟨vp.2, vq.2, vp.1, vq.1, eq, near⟩
  have sets := a.graph.members_eq a.valid same
  rw [tile, side, ← a.graph.members_eq a.valid hq] at sets
  cases p
  cases q
  simp only at tile side sets
  cases tile
  cases side
  cases sets
  rfl

theorem ports_per_face (t : a.Tile) (f : Grid.Face) :
    (A.entries t f).length ≤ c.d * c.d := by
  let N := (A.entries t f).length
  have entry (k : Fin N) :
      ∃ p : a.graph.Port, p.tile = t ∧ p.face = f ∧ A.slot p = k.val := by
    obtain ⟨_, p, ht, hf, hk, _⟩ :=
      (A.row_count a.valid rfl t f k.val).mpr k.isLt
    exact ⟨p, ht, hf, hk⟩
  let port := fun k => Classical.choose (entry k)
  have addr (k : Fin N) : (port k).tile = t ∧ (port k).face = f ∧
      A.slot (port k) = k.val := Classical.choose_spec (entry k)
  let site := fun k => A.sample (port k)
  have inside (k : Fin N) : Local.Bitmap.inBox (a.base t) a.pitch (site k) := by
    have v := a.graph.member_valid a.valid (A.member (port k))
    have halo := a.valid.strip_inside _ _ _ v.2
    rw [(addr k).1] at halo
    exact a.in_bitmap t (site k) v.1 halo
  apply tally (fun k => c.cell t (site k))
  · intro k
    exact c.cell_bound (inside k)
  · intro i j eq
    have same := port_eq A ((addr i).1.trans (addr j).1.symm)
      ((addr i).2.1.trans (addr j).2.1.symm) (c.nearby (inside i) (inside j) eq)
    exact Fin.ext ((addr i).2.2.symm.trans ((congrArg A.slot same).trans (addr j).2.2))

/-- Distinct retained labels require distinct cells. A group retained
    solely for its collar mark counts here too. -/
theorem groups (I O : Point → Prop) (t : a.Tile) :
    (A.rootMask I O t).count true ≤ c.d * c.d := by
  let n := (A.rootMask I O t).count true
  let id := fun p => A.dense I O t (Local.rootAt a.graph a.K a.C A.bits t p)
  have witness (i : Fin n) : ∃ p ∈ (A.bits t).sites, id p = i.val + 1 := by
    obtain ⟨j, ⟨p, hp, root, _⟩, label⟩ :=
      (A.dense_range I O t (i.val + 1)).mpr ⟨Nat.succ_pos _,i.isLt⟩
    exact ⟨p,hp,(congrArg (A.dense I O t) root).trans label⟩
  let site := fun i => Classical.choose (witness i)
  have spec (i : Fin n) : site i ∈ (A.bits t).sites ∧ id (site i) = i.val + 1 :=
    Classical.choose_spec (witness i)
  have valid (i : Fin n) := ((A.bits t).sites_mem _).mp (spec i).1
  have inside (i : Fin n) := a.in_bitmap t (site i) (valid i).1 (valid i).2
  apply tally (fun i => c.cell t (site i))
  · exact fun i => c.cell_bound (inside i)
  · intro i j eq
    have joined : Reach (Edge (fun z => a.graph.point z ∧ a.graph.halo t z) a.K)
        (site i) (site j) := by
      by_cases same : site i = site j
      · rw [same]
        exact .refl
      exact Reach.single ⟨valid i,valid j,same,c.nearby (inside i) (inside j) eq⟩
    have roots := (Local.labels_iff ((A.bits t).scan_pass a.bound)
      (A.bits t).index_inj (valid i) (valid j)).mpr joined
    have labels : id (site i) = id (site j) := congrArg (A.dense I O t) roots
    rw [(spec i).2, (spec j).2] at labels
    exact Fin.ext (Nat.succ.inj labels)

theorem slots (t : a.Tile) :
    Local.Packet.start (fun j => (A.entries t (face j)).length) 4 ≤ 4 * (c.d * c.d) := by
  have n0 := c.ports_per_face A t (face 0)
  have n1 := c.ports_per_face A t (face 1)
  have n2 := c.ports_per_face A t (face 2)
  have n3 := c.ports_per_face A t (face 3)
  simp only [Local.Packet.start]
  omega

theorem capacities (small : c.d * c.d ≤ 48) (I O : Point → Prop) (t : a.Tile) :
    A.capacities I O face t := by
  refine ⟨Nat.le_trans (c.slots A t) ?_, Nat.le_trans (c.groups A I O t) ?_⟩ <;> omega

end Cover
end TileOp.Annulus

namespace TileOp.Examples

open Annulus

/-! ## The 24-job shell in Figures 9 and 20

Here K = 36 and S = 16. The closed 29 × 29 halo fits in six cells of
width five along each axis. A cell has squared diameter at most 32.
Consequently 36 groups and 144 slots suffice, regardless of the
distribution of primes within an individual tile.
-/

def cover : shell.Cover where
  w := 5
  d := 6
  positive := by decide
  fits := by
    have h : shell.C = 6 := margin_eq (by decide) (by decide)
    unfold Annulus.pitch
    rw [h]
    decide
  close := by decide

theorem report_bounds (A : shell.Reports) (t : shell.Tile) :
    Local.Packet.start (fun j => (A.entries t (face j)).length) 4 ≤ 144 ∧
    (A.rootMask shell.innerTest shell.outerTest t).count true ≤ 36 :=
  ⟨cover.slots A t, cover.groups A _ _ t⟩

private theorem word_range : Sieve.Supported shell.R shell.S shell.C := by
  have h : shell.C = 6 := margin_eq (by decide) (by decide)
  rw [h]
  unfold Sieve.Supported
  decide

/-- Start with exact prime masks, including the small axis primes.
    The large-radius sieve is not used at radius 48. -/
noncomputable def wire : shell.Tile → Local.Packet.Wire :=
  shell.ideal.emit shell.wordInner shell.wordOuter shell.valid face (fun _ => True)

theorem accepted (t : shell.Tile) : Local.Packet.accepted (wire t) := by
  rw [wire, shell.word_packets _ _ word_range (by decide), shell.packet_accepted]
  exact ⟨True.intro, cover.capacities shell.ideal (by decide) _ _ t⟩

/-- The accepted packets have precisely the IDs 0 through 23, once each. -/
theorem packet_ids (k : Nat) :
    k < 24 ↔ ∃ t : shell.Tile, t.number = k ∧ Local.Packet.accepted (wire t) ∧
      ∀ u : shell.Tile, u.number = k → u = t := by
  have count : Grid.jobCount shell.r shell.R shell.S = 24 := jobs.1
  rw [← count, Grid.number_range shell.radii shell.side]
  constructor
  · rintro ⟨t,eq⟩
    exact ⟨t, eq, accepted t, fun _ same =>
      Grid.number_injective shell.radii shell.side (same.trans eq.symm)⟩
  · rintro ⟨t,eq,_⟩
    exact ⟨t,eq⟩

/-- The packed, decoded frontier has a positive verdict after five columns.
    The proof combines the path with the general equivalence and both
    capacity bounds. It does not evaluate a GPU implementation. -/
theorem packed_span : (shell.decoded wire 5).span := by
  have five : shell.columns = 5 := columns
  rw [← five]
  exact (shell.word_complete shell.ideal (fun _ => True) word_range (by decide) (by decide)
    (fun t => ⟨True.intro,cover.capacities shell.ideal (by decide) _ _ t⟩)).mpr
      (shell.witness_crossing route_valid)

end TileOp.Examples
