import TileOp.Source32

/-!
# The 59 entries form one local group

Keep the inner collar for K = 32 fixed. Vary only the squared distance
allowed on an edge. In angular order all 59 points form a walk at 26.
The cut between columns 27 and 32 proves that 26 is sharp.

At the actual threshold 32 the whole walk lies in the first proper
tile. The last proof concerns the local report before stitching.
-/

namespace TileOp.Collar32

open Radial Source32

/-- The folded primes of the fixed strip. -/
def Strip (p : Point) : Prop := Oct GPrime p ∧ 10201 ≤ normSq p ∧ normSq p ≤ 11375

def axisSide : List Point :=
  [(0,103), (2,103), (5,106), (5,102), (7,102), (9,106), (10,103),
   (10,101), (11,104), (12,103), (16,101), (17,100), (19,104), (20,101),
   (21,104), (22,103), (23,100), (26,99), (27,100), (27,98)]

def diagonalSide : List Point :=
  [(32,97), (34,99), (37,100), (37,98), (36,95), (38,97), (39,94),
   (42,97), (42,95), (43,92), (45,94), (48,95), (50,93), (49,90),
   (50,91), (52,93), (53,92), (53,90), (54,91), (52,87), (54,89),
   (56,89), (57,88), (58,85), (58,83), (61,86), (62,85), (62,83),
   (64,85), (63,80), (64,81), (65,82), (64,79), (67,82), (66,79),
   (67,80), (69,80), (72,77), (72,73)]

def path : List Point := axisSide ++ diagonalSide

variable {p q : Point} {K R : Int}

theorem strip_iff (h : 107 ≤ R) :
    Strip p ↔ Inner (Oct GPrime) 32 101 R p := by
  rw [Strip, Inner, Ring, collar_iff]
  have hi := sq_mono (by decide : (0 : Int) ≤ 107) h
  constructor
  · rintro ⟨hp, l, u⟩
    exact ⟨⟨hp, l, by omega⟩, u⟩
  · exact fun ⟨⟨hp, l, _⟩, u⟩ => ⟨hp, l, u⟩

private instance (z : Point) : Decidable (Strip z) := by
  letI := Annulus.trialPrime
  unfold Strip Oct GPrime Gaussian
  infer_instance

private theorem valid : ∀ z ∈ path, Strip z := by decide +kernel

theorem path_data : path.length = 59 ∧ path.Nodup ∧
    (path.zip path.tail).length = 58 ∧
    ∀ e ∈ path.zip path.tail,
      e.1.1 * e.2.2 < e.2.1 * e.1.2 ∧ distSq e.1 e.2 ≤ 26 := by decide +kernel

/-- Both longest jumps have squared length 26. Only the first crosses the cut. -/
theorem long_steps :
    path.head? = some (0,103) ∧ path.getLast? = some (72,73) ∧
    (path.zip path.tail).filter (fun e => distSq e.1 e.2 == 26) =
      [((27,98),(32,97)), ((64,85),(63,80))] := by decide +kernel

private theorem exhaust {xs ys : List Point} (nd : xs.Nodup) (sub : xs ⊆ ys)
    (size : xs.length = ys.length) : ys ⊆ xs := by
  induction xs generalizing ys with
  | nil =>
    have := List.eq_nil_of_length_eq_zero size.symm
    exact this ▸ List.Subset.refl _
  | cons x xs ih =>
    obtain ⟨absent, tail⟩ := List.nodup_cons.mp nd
    have mem : x ∈ ys := sub List.mem_cons_self
    have rest : xs ⊆ ys.erase x := by
      intro z hz
      have ne : z ≠ x := fun e => absent (e ▸ hz)
      exact (List.mem_erase_of_ne ne).mpr (sub (List.mem_cons_of_mem _ hz))
    have len : xs.length = (ys.erase x).length := by
      rw [List.length_erase_of_mem mem, ← size]
      simp
    intro z hz
    have := (List.perm_cons_erase mem).mem_iff.mp hz
    exact List.mem_cons.mpr ((List.mem_cons.mp this).imp_right (fun h => ih tail rest len h))

/-- The independent count closes the enumeration. -/
theorem mem_path : p ∈ path ↔ Strip p := by
  obtain ⟨xs, _, mem, size⟩ := collar_count (R := 107) (by decide)
  have both (z : Point) : z ∈ xs ↔ Strip z :=
    (mem z).trans (strip_iff (by decide)).symm
  have sub : path ⊆ xs := fun {z} hz => (both z).mpr (valid z hz)
  exact ⟨valid p, fun hp => exhaust path_data.2.1 sub (path_data.1.trans size.symm)
    ((both p).mpr hp)⟩

/-- There are no sites in columns 28 to 31. -/
theorem cut_data :
    axisSide.length = 20 ∧ diagonalSide.length = 39 ∧
    (∀ a ∈ axisSide, a.1 ≤ 27 ∧ (a.1 = 27 → a = (27,98) ∨ a = (27,100))) ∧
    (∀ b ∈ diagonalSide, 32 ≤ b.1 ∧ (b.1 = 32 → b = (32,97))) := by decide +kernel

theorem sides (h : Strip p) :
    (p ∈ axisSide ↔ p.1 ≤ 27) ∧ (p ∈ diagonalSide ↔ ¬ p.1 ≤ 27) := by
  have split := List.mem_append.mp (mem_path.mpr h)
  have l : p ∈ axisSide → p.1 ≤ 27 := fun a => (cut_data.2.2.1 p a).1
  have r : p ∈ diagonalSide → ¬ p.1 ≤ 27 := fun b => by
    have := (cut_data.2.2.2 p b).1
    omega
  exact ⟨⟨l, fun le => split.resolve_right (fun b => r b le)⟩,
    ⟨r, fun gt => split.resolve_left (fun a => gt (l a))⟩⟩

/-- Across the gap only one edge fits even at 26. -/
theorem cut_edge (a : p ∈ axisSide) (b : q ∈ diagonalSide) :
    distSq p q ≤ 26 ↔ p = (27,98) ∧ q = (32,97) := by
  obtain ⟨left, atLeft⟩ := cut_data.2.2.1 p a
  obtain ⟨right, atRight⟩ := cut_data.2.2.2 q b
  constructor
  · intro d
    have := (bounds_of_distSq (C := 5) (by decide) (by decide) d).1
    obtain rfl := atRight (by omega)
    rcases atLeft (by simp at this; omega) with rfl | rfl
    · exact ⟨rfl, rfl⟩
    · exact False.elim ((by decide : ¬ distSq (27,100) (32,97) ≤ 26) d)
  · rintro ⟨rfl, rfl⟩
    decide

private theorem stays (lt : K < 26) (walk : Reach (Edge Strip K) p q) :
    p.1 ≤ 27 ↔ q.1 ≤ 27 := by
  have no {a b : Point} (e : Edge Strip K a b) (l : a.1 ≤ 27) (r : ¬ b.1 ≤ 27) :
      False := by
    have eq := (cut_edge ((sides e.1).1.mpr l) ((sides e.2.1).2.mpr r)).mp
      (Int.le_trans e.2.2.2 (Int.le_of_lt lt))
    have d := e.2.2.2
    rw [eq.1, eq.2, show distSq (27,98) (32,97) = 26 by decide] at d
    omega
  induction walk with
  | refl => rfl
  | step _ e ih =>
    exact ih.trans ⟨fun l => Classical.byContradiction (no e l),
      fun r => Classical.byContradiction (no (edge_symm Strip K _ _ e) r)⟩

private theorem follow {xs : List Point} {x z : Point}
    (steps : ∀ e ∈ (x :: xs).zip xs, Reach (Edge Strip K) e.1 e.2)
    (mem : z ∈ x :: xs) : Reach (Edge Strip K) x z := by
  induction xs generalizing x with
  | nil =>
    obtain rfl := List.mem_singleton.mp mem
    exact .refl
  | cons y ys ih =>
    rcases List.mem_cons.mp mem with rfl | rest
    · exact .refl
    · rw [List.zip_cons_cons] at steps
      exact (steps _ List.mem_cons_self).trans
        (ih (fun _ h => steps _ (List.mem_cons_of_mem _ h)) rest)

private theorem join {xs : List Point}
    (steps : ∀ e ∈ xs.zip xs.tail, Reach (Edge Strip K) e.1 e.2)
    (a : p ∈ xs) (b : q ∈ xs) : Reach (Edge Strip K) p q := by
  cases xs with
  | nil => contradiction
  | cons x xs =>
    exact ((follow steps a).symm (edge_symm Strip K)).trans (follow steps b)

/-- The actual 58 steps, with both endpoints certified in the strip. -/
theorem path_edges : ∀ e ∈ path.zip path.tail, Edge Strip 26 e.1 e.2 := by
  rintro ⟨x, y⟩ h
  obtain ⟨a, b⟩ := List.of_mem_zip h
  obtain ⟨lt, d⟩ := path_data.2.2.2 _ h
  refine ⟨valid x a, valid y (List.mem_of_mem_tail b), ?_, d⟩
  change x.1 * y.2 < y.1 * x.2 at lt
  intro eq
  change x = y at eq
  rw [eq] at lt
  exact Int.lt_irrefl _ lt

theorem connected (hk : 26 ≤ K) (a : Strip p) (b : Strip q) :
    Reach (Edge Strip K) p q := by
  have steps : ∀ e ∈ path.zip path.tail, Reach (Edge Strip 26) e.1 e.2 :=
    fun e h => Reach.single (path_edges e h)
  exact (join steps (mem_path.mpr a) (mem_path.mpr b)).mono fun _ _ e =>
    ⟨e.1, e.2.1, e.2.2.1, Int.le_trans e.2.2.2 hk⟩

theorem threshold :
    (∀ x y, Strip x → Strip y → Reach (Edge Strip K) x y) ↔ 26 ≤ K := by
  constructor
  · intro all
    apply Int.le_of_not_gt
    intro lt
    have cross := all (27,98) (32,97) (valid _ (by decide)) (valid _ (by decide))
    exact (by decide : ¬ ((27 : Int) ≤ 27 ↔ (32 : Int) ≤ 27)) (stays lt cross)
  · exact fun hk _ _ => connected hk

/-- The other jump of squared length 26 has a short detour through
    (65,82). The two new squared lengths are 10 and 8. -/
private theorem bypass : Reach (Edge Strip 20) (64,85) (63,80) := by
  have a := valid (64,85) (by decide)
  have b := valid (65,82) (by decide)
  have c := valid (63,80) (by decide)
  exact (Reach.single ⟨a, b, by decide, by decide⟩).step ⟨b, c, by decide, by decide⟩

private def Short (xs : List Point) : Prop :=
  ∀ e ∈ xs.zip xs.tail, e.1 ≠ e.2 ∧
    (distSq e.1 e.2 ≤ 20 ∨ e.1 = (64,85) ∧ e.2 = (63,80))

private theorem within_side {xs : List Point} (sub : xs ⊆ path) (ok : Short xs)
    (a : p ∈ xs) (b : q ∈ xs) : Reach (Edge Strip 20) p q := by
  apply join _ a b
  rintro ⟨x, y⟩ h
  obtain ⟨hx, hy⟩ := List.of_mem_zip h
  rcases ok _ h with ⟨ne, d | e⟩
  · exact Reach.single ⟨valid x (sub hx), valid y (sub (List.mem_of_mem_tail hy)), ne, d⟩
  · change x = (64,85) ∧ y = (63,80) at e
    rw [show (x, y) = ((64,85), (63,80)) from Prod.ext e.1 e.2]
    exact bypass

/-- At squared thresholds from 20 through 25 the two sides are
    precisely the two components, of sizes 20 and 39. -/
theorem components (lo : 20 ≤ K) (hi : K < 26) (a : Strip p) (b : Strip q) :
    Reach (Edge Strip K) p q ↔ (p.1 ≤ 27 ↔ q.1 ≤ 27) := by
  refine ⟨stays hi, ?_⟩
  intro same
  have route : Reach (Edge Strip 20) p q := by
    by_cases le : p.1 ≤ 27
    · exact within_side (fun {_} h => List.mem_append_left diagonalSide h)
        (by unfold Short; decide +kernel) ((sides a).1.mpr le) ((sides b).1.mpr (same.mp le))
    · exact within_side (fun {_} h => List.mem_append_right axisSide h)
        (by unfold Short; decide +kernel) ((sides a).2.mpr le)
        ((sides b).2.mpr (mt same.mpr le))
  exact route.mono fun _ _ e => ⟨e.1, e.2.1, e.2.2.1, Int.le_trans e.2.2.2 lo⟩

/-! ## The first tile of the K = 32 replay -/

open Replay32 Source32.Census

/-- The first proper tile starts at the origin. The prime on the axis
    witnesses that the tile is active in this annulus. -/
def first : shell.Tile :=
  ⟨0, 0, 0, 103, by unfold Grid.InOctant; decide,
    by unfold Grid.Band; decide, by unfold Grid.Band; decide⟩

theorem first_job : first.col = 0 ∧ first.row = 0 ∧ first.number = 0 := by
  refine ⟨rfl, rfl, ?_⟩
  unfold Grid.Job.number
  change 0 + (0 - _) = 0
  omega

theorem strip_shell : Strip p ↔ shell.inner p := strip_iff (R := 2823061) (by decide)

theorem owned (h : shell.inner p) : Owns shell first p := by
  obtain ⟨t, own⟩ := owner_exists shell h.1
  obtain ⟨x, y⟩ := inner_owner h own
  have same : t = first := Grid.Job.ext x y
  exact same ▸ own

private theorem site (h : shell.inner p) :
    shell.graph.point p ∧ shell.graph.halo first p :=
  ⟨h.1, shell.valid.inside _ _ (proper shell (owned h))⟩

/-- No second tile can acquire an inner mark through its halo. -/
theorem unique_halo {t : shell.Tile} (h : shell.inner p) (inside : shell.graph.halo t p) :
    t = first := by
  have ord := h.1.1.2
  have high := prefix_height ⟨h.1.1, collar_iff.mp h.2⟩
  change Grid.Halo 256 shell.C t.col t.row p.1.toNat p.2.toNat at inside
  have margin : shell.C = 5 := Annulus.margin_eq (by decide) (by decide)
  rw [margin] at inside
  unfold Grid.Halo Grid.WideBand at inside
  apply Grid.Job.ext
  · change t.col = 0
    omega
  · change t.row = 0
    omega

/-- The walk never leaves the proper tile. -/
theorem first_walk (a : shell.inner p) (b : shell.inner q) :
    Reach (shell.graph.induced (shell.graph.proper first)) p q := by
  have walk := connected (K := 32) (by decide) (strip_shell.mpr a) (strip_shell.mpr b)
  apply walk.mono
  intro x y e
  have l := strip_shell.mp e.1
  have r := strip_shell.mp e.2.1
  exact ⟨proper shell (owned l), proper shell (owned r), l.1, r.1, e.2.2⟩

variable (A : shell.Reports)

theorem same_label (a : shell.inner p) (b : shell.inner q) :
    label shell A first p = label shell A first q := by
  have walk : Reach (shell.graph.induced (shell.graph.halo first)) p q :=
    (first_walk a b).mono fun x y e =>
      ⟨shell.valid.inside _ x e.1, shell.valid.inside _ y e.2.1, e.2.2⟩
  rw [Local.clip shell.graph (K := shell.K) rfl] at walk
  have same := (Local.labels_iff ((A.bits first).scan_pass shell.bound)
    (A.bits first).index_inj (site a) (site b)).mpr walk
  exact congrArg (A.dense shell.inner shell.outer first) same

/-- Every valid family of local reports has just one inner bit, in
    tile (0,0). Its one-based label may depend on local numbering. -/
theorem one_label :
    ∃ n : Nat, 0 < n ∧
      (∀ p, shell.inner p → label shell A first p = n) ∧
      ∀ t j, A.markBit shell.inner shell.outer shell.inner t j = true ↔
        t = first ∧ j + 1 = n := by
  let z : Point := (0,103)
  have a : shell.inner z := strip_shell.mp (valid z (by decide))
  have listed := ((A.bits first).sites_mem z).mpr (site a)
  have keep : A.retained shell.inner shell.outer first
      (Local.rootAt shell.graph shell.K shell.C A.bits first z) :=
    ⟨z, listed, rfl, .inl a⟩
  refine ⟨label shell A first z, ?_, fun _ h => same_label A h a, ?_⟩
  · rw [label, A.dense_rank shell.inner shell.outer keep]
    omega
  · intro t j
    rw [A.markBit_iff]
    constructor
    · rintro ⟨x, seen, inner, eq⟩
      have atFirst := unique_halo inner (((A.bits t).sites_mem x).mp seen).2
      subst t
      exact ⟨rfl, eq.symm.trans (same_label A inner a)⟩
    · rintro ⟨rfl, eq⟩
      exact ⟨z, listed, a, eq.symm⟩

end TileOp.Collar32
