import TileOp.Packing

/-! # A crossing entirely beyond the origin component

Use K = 4. The finite certificate below works in the canonical octant.
Read the list from the end. Every point after 1+i must be prime and have
an earlier neighbour. Conversely every legal step from any listed point
must end at another listed point. Both checks are kernel reductions.
-/

namespace TileOp.Annulus.Four
open Radial

def sites : List Point :=
  [(17, 42), (13, 38), (17, 40), (16, 39), (15, 38), (17, 38), (18, 37), (19, 36), (18, 35),
   (16, 35), (15, 34), (16, 31), (16, 29), (25, 28), (15, 32), (15, 28), (25, 26), (13, 32),
   (20, 27), (13, 28), (22, 27), (24, 25), (21, 26), (13, 30), (22, 25), (10, 31), (11, 30),
   (22, 23), (10, 29), (19, 24), (20, 23), (16, 25), (10, 27), (9, 26), (18, 23), (14, 25),
   (11, 26), (17, 22), (12, 25), (17, 18), (2, 17), (1, 16), (1, 14), (2, 13), (15, 22),
   (12, 23), (16, 19), (2, 15), (13, 22), (14, 19), (4, 15), (13, 20), (5, 16), (10, 21),
   (11, 20), (7, 20), (6, 19), (5, 18), (10, 19), (12, 17), (7, 18), (10, 17), (8, 17), (9, 16),
   (11, 14), (12, 13), (9, 14), (10, 13), (8, 13), (7, 12), (9, 10), (6, 11), (7, 10), (0, 11),
   (4, 11), (7, 8), (1, 10), (3, 10), (4, 9), (5, 8), (3, 8), (5, 6), (2, 7), (0, 7), (4, 5),
   (1, 6), (2, 5), (1, 4), (2, 3), (0, 3), (1, 2), (1, 1)]

private def decidePrime (p : Point) : Decidable (Oct GPrime p) := by
  letI := trialPrime
  unfold Oct GPrime Gaussian
  infer_instance

private def prime (p : Point) : Bool := @decide (Oct GPrime p) (decidePrime p)

private theorem prime_iff (p : Point) : prime p = true ↔ Oct GPrime p := by
  unfold prime
  rw [@decide_eq_true_eq _ (decidePrime p)]

private def rooted : List Point → Bool
  | [] => true
  | p :: xs => prime p && (p == (1, 1) || xs.any (fun q => decide (distSq q p ≤ 4))) && rooted xs

private def safe (q : Point) : Bool := !prime q || sites.contains q

private def stays (p : Point) : Bool :=
  (Local.stencil 4 2).all fun d =>
    safe (Local.move p d) && safe (Local.move p (-d.1, -d.2))

theorem size : sites.length = 92 ∧ sites.Nodup := by decide +kernel

private theorem connected : rooted sites = true := by decide +kernel

private theorem closed : sites.all stays = true := by decide +kernel

private theorem radius : sites.all (fun p => decide (normSq p ≤ 2053)) = true := by decide +kernel

private theorem from_seed {xs : List Point} (ok : rooted xs = true) {p : Point}
    (hp : p ∈ xs) : Oct GPrime p ∧ SeedReach (Oct GPrime) 4 p := by
  induction xs generalizing p with
  | nil => contradiction
  | cons q xs ih =>
    simp only [rooted, Bool.and_eq_true, prime_iff, Bool.or_eq_true, beq_iff_eq,
      List.any_eq_true, decide_eq_true_eq] at ok
    rcases List.mem_cons.mp hp with eq | tail
    · subst p
      refine ⟨ok.1.1, ?_⟩
      rcases ok.1.2 with start | ⟨u, hu, step⟩
      · rw [start]
        exact .refl
      · obtain ⟨prime_u, walk⟩ := ih ok.2 hu
        by_cases same : u = q
        · exact same ▸ walk
        · exact walk.step ⟨prime_u, ok.1.1, same, step⟩
    · exact ih ok.2 tail

private theorem within {q : Point} (hq : Oct GPrime q) (ok : safe q = true) : q ∈ sites := by
  simpa [safe, (prime_iff q).mpr hq] using ok

private theorem backward (p q : Point) :
    Local.move p (-(Local.offset q p).1, -(Local.offset q p).2) = q := by
  apply Prod.ext <;> simp only [Local.move, Local.offset] <;> omega

private theorem next_site {p q : Point} (hp : p ∈ sites) (edge : Edge (Oct GPrime) 4 p q) :
    q ∈ sites := by
  have checks := List.all_eq_true.mp closed p hp
  unfold stays at checks
  apply within edge.2.1
  have d : Local.norm (Local.offset p q) ≤ 4 := by
    rw [Local.offset_norm]
    exact edge.2.2.2
  rcases (Local.stencil_iff (C := 2) (K := 4) (by decide) p q).mpr
      ⟨edge.2.2.1, d⟩ with forward | reverse
  · have h := (Bool.and_eq_true _ _ |>.mp (List.all_eq_true.mp checks _ forward)).1
    rwa [Local.move_offset] at h
  · have h := (Bool.and_eq_true _ _ |>.mp (List.all_eq_true.mp checks _ reverse)).2
    rwa [backward] at h

/-- All 92 sites are reachable, and the list is closed under octant edges. -/
theorem octant_iff (p : Point) : SeedReach (Oct GPrime) 4 p ↔ p ∈ sites := by
  constructor
  · intro walk
    induction walk with
    | refl => decide +kernel
    | step _ edge ih => exact next_site ih edge
  · exact fun h => (from_seed connected h).2

/-- Full-plane membership, with all signs and coordinate swaps. -/
theorem origin_iff (p : Point) :
    OriginReach GPrime 4 p ↔ p = (0, 0) ∨ fold p ∈ sites := by
  by_cases zero : p = (0, 0)
  · subst p
    exact ⟨fun _ => .inl rfl, fun _ => .refl⟩
  · rw [origin_iff_octant_seed (by decide) zero, octant_iff, or_iff_right zero]

theorem upper {p : Point} (h : OriginReach GPrime 4 p) : normSq p ≤ 2053 := by
  rcases (origin_iff p).mp h with eq | member
  · subst p
    decide
  · have bound := of_decide_eq_true (List.all_eq_true.mp radius _ member)
    rwa [normSq_fold] at bound

/-- The upper bound is attained. -/
theorem endpoint : OriginReach GPrime 4 (17, 42) ∧ normSq (17, 42) = 2053 := by
  rw [origin_iff]
  decide +kernel

/-- Width 12 exceeds 5√2 + 4. Both radii and the tile parameters satisfy
    the analytical assumptions, including the integer-mark guard. -/
def shell : Annulus :=
  ⟨4, 46, 58, 5, by decide, by decide, by decide,
    by change 2 * Grid.floorRoot 4 < 5
       rw [margin_eq (n := 4) (c := 2) (by decide) (by decide)]
       decide, by decide⟩

theorem column_count : shell.columns = 9 :=
  shell.columns_eq (m := 8) (by decide) (by decide)

theorem six_points :
    shell.Witness [(19, 44), (19, 46), (20, 47), (20, 49), (20, 51), (20, 53)] :=
  (shell.checkSmall_iff _).mp (by decide +kernel)

theorem outside {p : Point} (h : Ring GPrime 46 58 p) : ¬ OriginReach GPrime 4 p := by
  intro reach
  have lower : 2116 ≤ normSq p := h.2.1
  have higher := upper reach
  omega

/-- Even a valid spanning result can lie wholly outside the origin
    component. None of the primes of the full annulus is reachable. -/
theorem counterexample (B : shell.Reports) :
    (shell.scan B shell.columns).span ∧
    ∀ p, Ring GPrime 46 58 p → ¬ OriginReach GPrime 4 p :=
  ⟨(shell.scan_iff_witness B).mpr ⟨_, six_points⟩, fun _ => outside⟩

/-! ## Fitting the report

The ten-by-ten halo fits in 25 cells of two by two sites each.
Their squared diameter is two, below the jump limit four. The general
cell count bounds the ports on each face and all retained groups.
-/

private def cover : shell.Cover where
  w := 2
  d := 5
  positive := by decide
  fits := by
    have h : shell.C = 2 := margin_eq (by decide) (by decide)
    unfold Annulus.pitch
    rw [h]
    decide
  close := by decide

theorem ports_per_face (t : shell.Tile) (f : Grid.Face) :
    (shell.ideal.entries t f).length ≤ 25 :=
  cover.ports_per_face shell.ideal t f

theorem capacities (t : shell.Tile) :
    shell.ideal.capacities shell.innerTest shell.outerTest face t :=
  cover.capacities shell.ideal (by decide) _ _ t

/-- The packed computation for this shell uses exact mathematical input.
    The inner radius 46 lies below the large-radius sieve guard. The two
    machine-word collar tests are valid here. -/
theorem packed_span :
    (shell.decoded
      (shell.ideal.emit shell.wordInner shell.wordOuter shell.valid face (fun _ => True))
      9).span := by
  have fits : Sieve.Supported shell.R shell.S shell.C := by
    have h : shell.C = 2 := margin_eq (by decide) (by decide)
    rw [h]
    unfold Sieve.Supported
    decide
  rw [← column_count]
  exact (shell.word_complete shell.ideal (fun _ => True) fits (by decide) (by decide)
    (fun t => ⟨True.intro, capacities t⟩)).mpr (shell.witness_crossing six_points)

end TileOp.Annulus.Four
