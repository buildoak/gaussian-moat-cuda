import TileOp.Folding

/-!
# From a negative annulus to the strict origin bound

The prefix invariant below is the first-hit / last-entry argument in §4.7.
At each step, either the current point is below the inner circle or the
annulus contains a walk from the inner collar to that point. The second
alternative starts over whenever a route returns from below the inner circle.
No assumption of outward movement is needed.
-/

namespace TileOp.Radial

variable {K ri ro : Int} {P : Point → Prop} {p q : Point}

/-- The origin itself is allowed as a vertex of the global graph. -/
def OriginReach (P : Point → Prop) (K : Int) (p : Point) : Prop :=
  Reach (Edge (fun z => z = (0, 0) ∨ P z) K) (0, 0) p

/-- The comparison at an exact sum of two integer lengths. -/
theorem sqrtSumLE_add (a b : Int) :
    SqrtSumLE ((a + b) ^ 2) (a ^ 2) (b ^ 2) :=
  Or.inr (Int.le_of_eq (by grind))

theorem sqrtSumLE_radii (hk : 0 ≤ K) (hi : 0 < ri) (hio : ri < ro) :
    SqrtSumLE (ro ^ 2) (ri ^ 2) K ↔ (ro - ri) ^ 2 ≤ K := by
  constructor
  · intro h
    have hw := (sqrtSumLE_iff_weighted (sq_nonneg ri) hk).mp h
      (ro - ri) ri (by omega) hi
    apply Int.le_of_mul_le_mul_left _ (Int.mul_pos hi (show 0 < ro by omega))
    have id : ri * ro * (ro - ri) ^ 2 - ri * ro * K =
        (ro - ri) * ri * ro ^ 2 -
          (ro - ri + ri) * ((ro - ri) * ri ^ 2 + ri * K) := by grind
    omega
  · intro h
    have h1 := sqrtSumLE_add ri (ro - ri)
    rw [show ri + (ro - ri) = ro by omega] at h1
    exact h1.mono (sq_nonneg _) (sq_nonneg _) (Int.le_refl _) (Int.le_refl _) h

theorem disjoint_collars (hk : 0 ≤ K) (hi : 0 < ri) (hio : ri < ro)
    (hw : 4 * K < (ro - ri) ^ 2) (hp : Inner P K ri ro p) :
    ¬ Outer P K ri ro p := by
  intro h
  have hgap := collar_gap hk hi hio hp h
  rw [show distSq p p = 0 by simp [distSq]] at hgap
  rcases hgap with hle | hle
  · omega
  · have hb := abs_bound_of_sq_le (u := (ro - ri) ^ 2 - 0 - 4 * K)
      (v := 0) (by decide) (by simpa using hle)
    omega

/-- The negated comparison is exactly ‖p‖ < ro − √K, including when K is
    not a square. In particular equality with that threshold is excluded. -/
private def SafePrefix (P : Point → Prop) (K ri ro : Int) (p : Point) : Prop :=
  (¬ SqrtSumLE (ro ^ 2) (normSq p) K) ∧
  (normSq p < ri ^ 2 ∨
    (Ring P ri ro p ∧ ∃ x, Inner P K ri ro x ∧ Reach (Edge (Ring P ri ro) K) x p))

private theorem below_inner (hk : 0 ≤ K) (hi : 0 < ri) (hio : ri < ro)
    (hw : 4 * K < (ro - ri) ^ 2) (hp : normSq p < ri ^ 2) :
    SafePrefix P K ri ro p := by
  refine ⟨?_, Or.inl hp⟩
  intro h
  have hgap := (sqrtSumLE_radii hk hi hio).mp
    (h.mono (normSq_nonneg _) hk (Int.le_refl _) (Int.le_of_lt hp) (Int.le_refl _))
  omega

/-- A jump starting strictly below the outer collar cannot land even on
    the outer circle. This uses the exact closed jump condition. -/
theorem landing_before_outer (h : ¬ SqrtSumLE (ro ^ 2) (normSq p) K)
    (hj : distSq p q ≤ K) : normSq q < ro ^ 2 := by
  apply Int.lt_of_not_ge
  intro hle
  exact h ((triangle p q).mono (normSq_nonneg _) (distSq_nonneg _ _)
    hle (Int.le_refl _) hj)

private theorem extend_prefix (hk : 0 ≤ K) (hi : 0 < ri) (hio : ri < ro)
    (hw : 4 * K < (ro - ri) ^ 2) (hn : ¬ Crosses P K ri ro)
    (h : SafePrefix P K ri ro p) (he : Edge (fun z => z = (0, 0) ∨ P z) K p q) :
    SafePrefix P K ri ro q := by
  by_cases hbelow : normSq q < ri ^ 2
  · exact below_inner hk hi hio hw hbelow
  have hq : Ring P ri ro q := by
    refine ⟨?_, by omega, Int.le_of_lt (landing_before_outer h.1 he.2.2.2)⟩
    rcases he.2.1 with eq | hq
    · rw [eq, show normSq (0, 0) = 0 by decide] at hbelow
      have hpos := sq_strict (Int.le_refl 0) hi
      omega
    · exact hq
  have joined : ∃ x, Inner P K ri ro x ∧ Reach (Edge (Ring P ri ro) K) x q := by
    rcases h.2 with hlow | ⟨hp, x, hx, hpath⟩
    · have hj := he.2.2.2
      rw [distSq_symm] at hj
      exact ⟨q, inner_of_witness hq hlow hj, .refl⟩
    · exact ⟨x, hx, hpath.step ⟨hp, hq, he.2.2⟩⟩
  refine ⟨?_, Or.inr ⟨hq, joined⟩⟩
  intro houter
  obtain ⟨x, hx, path⟩ := joined
  exact hn ⟨x, q, hx, ⟨hq, houter⟩, path⟩

/-- The barrier works from any point strictly inside the inner circle.
    The walk may even use the auxiliary vertex at the origin. -/
theorem strict_barrier_from (hk : 0 ≤ K) (hi : 0 < ri) (hio : ri < ro)
    (hw : 4 * K < (ro - ri) ^ 2) (hn : ¬ Crosses P K ri ro)
    (low : normSq p < ri ^ 2) (path : Reach (Edge (fun z => z = (0, 0) ∨ P z) K) p q) :
    ¬ SqrtSumLE (ro ^ 2) (normSq q) K := by
  have safe : SafePrefix P K ri ro q := by
    induction path with
    | refl => exact below_inner hk hi hio hw low
    | step _ he ih => exact extend_prefix hk hi hio hw hn ih he
  exact safe.1

/-- Lemma 13. Every vertex reached by a finite origin walk stays strictly
    below the outer collar of a non-crossing annulus. -/
theorem strict_barrier (hk : 0 ≤ K) (hi : 0 < ri) (hio : ri < ro)
    (hw : 4 * K < (ro - ri) ^ 2) (hn : ¬ Crosses P K ri ro)
    (hp : OriginReach P K p) : ¬ SqrtSumLE (ro ^ 2) (normSq p) K := by
  apply strict_barrier_from hk hi hio hw hn _ hp
  rw [show normSq (0, 0) = 0 by decide]
  exact sq_strict (Int.le_refl 0) hi

/-- Theorem 14, radial consequence of an exact octant negative. -/
theorem gaussian_barrier (hk : 0 ≤ K) (hi : 0 < ri) (hio : ri < ro)
    (hw : 4 * K < (ro - ri) ^ 2) (hn : ¬ Crosses (Oct GPrime) K ri ro)
    (hp : OriginReach GPrime K p) : ¬ SqrtSumLE (ro ^ 2) (normSq p) K :=
  strict_barrier hk hi hio hw (fun h => hn ((gaussian_crosses_iff_octant K ri ro).mp h)) hp

/-- For a square jump bound the strict comparison has an ordinary integer
    radius. A point on the exact radius would satisfy the closed test. -/
theorem below_square {j : Int} (h : ¬ SqrtSumLE (ro ^ 2) (normSq p) (j ^ 2)) :
    normSq p < (ro - j) ^ 2 := by
  apply Int.lt_of_not_ge
  intro hle
  have eq := sqrtSumLE_add (ro - j) j
  rw [show ro - j + j = ro by omega] at eq
  exact h (eq.mono (sq_nonneg _) (sq_nonneg _) (Int.le_refl _) hle (Int.le_refl _))

/-- Conditional application to the lower K36 annulus in §6.2.
    An exact graph negative is required. A sampled audit alone is insufficient. -/
theorem k36_bound (hn : ¬ Crosses (Oct GPrime) 36 72739560 72772328)
    (hp : OriginReach GPrime 36 p) : normSq p < 72772322 ^ 2 := by
  have h := gaussian_barrier (by decide) (by decide) (by decide) (by decide) hn hp
  exact below_square (ro := 72772328) (j := 6) h

/-- The first integer norm in the K40 outer collar. No floating-point
    approximation is used to decide either side of the adjacent pair. -/
theorem k40_outer_iff {n : Int} (h : 0 ≤ n) :
    SqrtSumLE (855262145 ^ 2) n 40 ↔ 731473325851695567 ≤ n := by
  have above : SqrtSumLE (855262145 ^ 2) 731473325851695567 40 := by
    unfold SqrtSumLE
    decide
  have below : ¬ SqrtSumLE (855262145 ^ 2) 731473325851695566 40 := by
    unfold SqrtSumLE
    decide
  constructor
  · intro hle
    apply Int.le_of_not_gt
    intro hgt
    exact below (hle.mono h (by decide) (Int.le_refl _) (by omega) (Int.le_refl _))
  · intro hle
    exact above.mono (by decide) (by decide) (Int.le_refl _) hle (Int.le_refl _)

/-- Conditional application to the full K40 annulus in §6.3.
    No historical detector verdict is assumed in this development. -/
theorem k40_bound (hn : ¬ Crosses (Oct GPrime) 40 855000001 855262145)
    (hp : OriginReach GPrime 40 p) : normSq p < 731473325851695567 := by
  have strict := gaussian_barrier (by decide) (by decide) (by decide) (by decide) hn hp
  apply Int.lt_of_not_ge
  exact fun h => strict ((k40_outer_iff (normSq_nonneg p)).mpr h)

private def coordinates (r : Int) : List Int :=
  (List.range (2 * r + 1).toNat).map (fun i : Nat => (i : Int) - r)

private theorem mem_coordinates {r x : Int} (h : -r ≤ x ∧ x ≤ r) :
    x ∈ coordinates r := by
  refine List.mem_map.mpr ⟨(x + r).toNat, List.mem_range.mpr ?_, ?_⟩ <;> omega

private def square (r : Int) : List Point :=
  (coordinates r).flatMap fun x => (coordinates r).map fun y => (x, y)

private theorem square_length (r : Int) : (square r).length = (2 * r + 1).toNat ^ 2 := by
  have len (xs ys : List Int) :
      (xs.flatMap fun x => ys.map fun y => (x, y)).length = xs.length * ys.length := by
    induction xs with
    | nil => simp
    | cons _ _ ih => simp [ih, Nat.succ_mul, Nat.add_comm]
  unfold square
  rw [len]
  simp [coordinates, Nat.pow_two]

private theorem mem_square {r : Int} (hr : 0 ≤ r) (h : normSq p < r ^ 2) :
    p ∈ square r := by
  have h₁ := sq_nonneg p.1
  have h₂ := sq_nonneg p.2
  unfold normSq at h
  have hx := abs_bound_of_sq_le (u := p.1) hr (by omega)
  have hy := abs_bound_of_sq_le (u := p.2) hr (by omega)
  exact List.mem_flatMap.mpr ⟨p.1, mem_coordinates hx,
    List.mem_map.mpr ⟨p.2, mem_coordinates hy, rfl⟩⟩

/-- Finiteness in (4.11), witnessed by a finite list containing exactly the
    reachable points. Classical filtering here proves existence only. -/
theorem finite_origin (hk : 0 ≤ K) (hi : 0 < ri) (hio : ri < ro)
    (hw : 4 * K < (ro - ri) ^ 2) (hn : ¬ Crosses P K ri ro) :
    ∃ xs : List Point, (∀ p, p ∈ xs ↔ OriginReach P K p) ∧
      xs.length ≤ (2 * ro + 1).toNat ^ 2 := by
  classical
  refine ⟨(square ro).filter (fun p => decide (OriginReach P K p)), ?_, ?_⟩
  · intro p
    rw [List.mem_filter, decide_eq_true_eq]
    refine ⟨And.right, fun hp => ⟨?_, hp⟩⟩
    have h := strict_barrier hk hi hio hw hn hp
    have hlow : normSq p + K < ro ^ 2 := Int.lt_of_not_ge (fun hle => h (Or.inl hle))
    exact mem_square (by omega) (by omega)
  · rw [← square_length]
    exact List.length_filter_le _ _

/-- The tile width assumption (4.1) implies the weaker width assumption
    needed to extract a crossing from an origin walk. -/
theorem width_for_barrier {S : Int}
    (hw : ¬ SqrtSumLE ((ro - ri) ^ 2) (2 * S ^ 2) (4 * K)) :
    4 * K < (ro - ri) ^ 2 := by
  have hn := sq_nonneg S
  apply Int.lt_of_not_ge
  intro h
  exact hw (Or.inl (by omega))

/-- The origin component is finite whenever the exact octant graph
    has no collar crossing. -/
theorem gaussian_finite_origin (hk : 0 ≤ K) (hi : 0 < ri) (hio : ri < ro)
    (hw : 4 * K < (ro - ri) ^ 2) (hn : ¬ Crosses (Oct GPrime) K ri ro) :
    ∃ xs : List Point, (∀ p, p ∈ xs ↔ OriginReach GPrime K p) ∧
      xs.length ≤ (2 * ro + 1).toNat ^ 2 :=
  finite_origin hk hi hio hw (fun h => hn ((gaussian_crosses_iff_octant K ri ro).mp h))

/-! ## Starting at 0 and starting at 1+i

One calculation adjoins a starting vertex 0 to the Gaussian primes. Another
starts from 1+i in the prime graph itself. We compare the *sets* of reachable
points first, then their radii after octant folding. These lemmas do not turn
an arbitrary annular crossing into an origin-connected path.
-/

/-- A walk from 1+i in the induced prime graph, without the auxiliary origin. -/
def SeedReach (P : Point → Prop) (K : Int) (p : Point) : Prop :=
  Reach (Edge P K) (1, 1) p

private theorem join_short (hp : P p) (hq : P q) (h : distSq p q ≤ K) :
    Reach (Edge P K) p q := by
  by_cases he : p = q
  · rw [he]
    exact .refl
  · exact Reach.single ⟨hp, hq, he, h⟩

private theorem reached_vertex (hs : P (1, 1)) (hr : SeedReach P K p) : P p := by
  cases hr with
  | refl => exact hs
  | step _ he => exact he.2.1

/-- Each side of the square (±1,±1) can be crossed at K=2 by a detour
    through two primes of norm 5 and one axis prime. -/
private theorem sign_detour (hk : 2 ≤ K) (a b c d e : Point)
    (h : fold a = (1, 1) ∧ fold b = (1, 2) ∧ fold c = (0, 3) ∧
      fold d = (1, 2) ∧ fold e = (1, 1) ∧
      distSq a b ≤ 2 ∧ distSq b c ≤ 2 ∧ distSq c d ≤ 2 ∧ distSq d e ≤ 2) :
    Reach (Edge GPrime K) a e := by
  obtain ⟨ha, hb, hc, hd, he, hab, hbc, hcd, hde⟩ := h
  have pa := (gprime_fold a).mp (ha.symm ▸ prime_one_add_i)
  have pb := (gprime_fold b).mp (hb.symm ▸ prime_one_add_two_i)
  have pc := (gprime_fold c).mp (hc.symm ▸ prime_three_i)
  have pd := (gprime_fold d).mp (hd.symm ▸ prime_one_add_two_i)
  have pe := (gprime_fold e).mp (he.symm ▸ prime_one_add_i)
  exact (join_short pa pb (Int.le_trans hab hk)).trans <|
    (join_short pb pc (Int.le_trans hbc hk)).trans <|
    (join_short pc pd (Int.le_trans hcd hk)).trans
      (join_short pd pe (Int.le_trans hde hk))

private def signUnit (x : Int) : Int := if 0 ≤ x then 1 else -1

private def nearestSeed (p : Point) : Point := (signUnit p.1, signUnit p.2)

private theorem signed_reachable (hk : 2 ≤ K) (p : Point) :
    SeedReach GPrime K (nearestSeed p) := by
  have left := sign_detour hk (1, 1) (1, 2) (0, 3) (-1, 2) (-1, 1) (by decide)
  have down := sign_detour hk (1, 1) (2, 1) (3, 0) (2, -1) (1, -1) (by decide)
  have both := left.trans
    (sign_detour hk (-1, 1) (-2, 1) (-3, 0) (-2, -1) (-1, -1) (by decide))
  unfold nearestSeed signUnit
  split <;> split
  · exact .refl
  · exact down
  · exact left
  · exact both

private theorem signed_square (x : Int) :
    (signUnit x - x) ^ 2 = x ^ 2 + 1 - 2 * (x.natAbs : Int) := by
  unfold signUnit
  split
  · next h => rw [Int.natAbs_of_nonneg h]; grind
  · have neg : (x.natAbs : Int) = -x := by omega
    rw [neg]
    grind

/-- Every nonzero first landing is at least as close to its signed
    copy of 1+i as it is to the origin. -/
private theorem nearest_le (hp : p ≠ (0, 0)) : distSq (nearestSeed p) p ≤ normSq p := by
  have nonzero : p.1 ≠ 0 ∨ p.2 ≠ 0 := by
    by_cases h : p.1 = 0
    · exact Or.inr fun eq => hp (Prod.ext h eq)
    · exact Or.inl h
  unfold distSq nearestSeed normSq
  dsimp
  rw [signed_square, signed_square]
  omega

private theorem distSq_zero (p : Point) : distSq (0, 0) p = normSq p := by
  unfold distSq normSq
  dsimp
  grind

theorem origin_of_seed (hk : 2 ≤ K) (hp : SeedReach GPrime K p) :
    OriginReach GPrime K p := by
  have start : Edge (fun z => z = (0, 0) ∨ GPrime z) K (0, 0) (1, 1) :=
    ⟨Or.inl rfl, Or.inr prime_one_add_i, by decide,
      Int.le_trans (by decide : distSq (0, 0) (1, 1) ≤ 2) hk⟩
  exact (Reach.single start).trans <|
    hp.mono fun _ _ he => ⟨Or.inr he.1, Or.inr he.2.1, he.2.2⟩

/-- Repeated visits to 0 do not merge different prime components. Restart
    at the last exit from 0, using the corresponding signed seed. -/
theorem seed_of_origin (hk : 2 ≤ K) (hp : OriginReach GPrime K p) :
    p = (0, 0) ∨ SeedReach GPrime K p := by
  induction hp with
  | refl => exact Or.inl rfl
  | @step u v _ he ih =>
    rcases he.2.1 with hv | hv
    · exact Or.inl hv
    · right
      rcases ih with hz | hu
      · have hstep := he.2.2.2
        rw [hz, distSq_zero] at hstep
        have hs := signed_reachable hk v
        exact hs.trans (join_short (reached_vertex prime_one_add_i hs) hv
          (Int.le_trans (nearest_le (prime_nonzero hv)) hstep))
      · exact hu.step ⟨reached_vertex prime_one_add_i hu, hv, he.2.2⟩

/-- Equality of the two full-plane reachable sets after removing 0.
    This compares mathematical starting conventions only. -/
theorem origin_iff_seed (hk : 2 ≤ K) (hne : p ≠ (0, 0)) :
    OriginReach GPrime K p ↔ SeedReach GPrime K p :=
  ⟨fun hp => (seed_of_origin hk hp).resolve_left hne, origin_of_seed hk⟩

theorem origin_zero_of_small_jump (hk : K < 2) (hp : OriginReach GPrime K p) :
    p = (0, 0) := by
  induction hp with
  | refl => rfl
  | step _ he ih =>
    rcases he.2.1 with hv | hv
    · exact hv
    · have hstep := he.2.2.2
      rw [ih, distSq_zero] at hstep
      have hmin := prime_norm_lower hv
      omega

/-- The threshold is sharp. Below K=2 the origin is isolated, while
    the zero-length prime walk from 1+i still reaches 1+i. -/
theorem start_threshold (K : Int) :
    (∀ p : Point, p ≠ (0, 0) → (OriginReach GPrime K p ↔ SeedReach GPrime K p)) ↔
    2 ≤ K := by
  constructor
  · intro heq
    have hs := (heq (1, 1) (by decide)).mpr Reach.refl
    apply Int.le_of_not_gt
    intro hk
    exact prime_nonzero prime_one_add_i (origin_zero_of_small_jump hk hs)
  · exact fun hk _ => origin_iff_seed hk

theorem seed_fold (hp : SeedReach GPrime K p) : SeedReach (Oct GPrime) K (fold p) := by
  have h : Reach (Edge (Oct GPrime) K) (fold (1, 1)) (fold p) :=
    hp.map fold fun u v he =>
      join_short ⟨(gprime_fold u).mpr he.1, fold_octant u⟩
        ⟨(gprime_fold v).mpr he.2.1, fold_octant v⟩
        (Int.le_trans (fold_nonexpansive u v) he.2.2.2)
  rw [show fold (1, 1) = (1, 1) by decide] at h
  exact h

theorem seed_of_octant (hp : SeedReach (Oct GPrime) K p) : SeedReach GPrime K p :=
  hp.mono fun _ _ he => ⟨he.1.1, he.2.1.1, he.2.2⟩

/-- A common squared norm n allows direct comparison of radial extents.
    The left graph is the full plane with the origin adjoined. The right
    graph consists solely of primes in the canonical octant. -/
theorem origin_norm_iff_octant_seed (hk : 2 ≤ K) (n : Int) :
    (∃ p, p ≠ (0, 0) ∧ OriginReach GPrime K p ∧ normSq p = n) ↔
    (∃ p, SeedReach (Oct GPrime) K p ∧ normSq p = n) := by
  constructor
  · rintro ⟨p, hne, hp, hn⟩
    exact ⟨fold p, seed_fold ((origin_iff_seed hk hne).mp hp),
      (normSq_fold p).trans hn⟩
  · rintro ⟨p, hp, hn⟩
    have hs := seed_of_octant hp
    exact ⟨p, prime_nonzero (reached_vertex prime_one_add_i hs), origin_of_seed hk hs, hn⟩

/-- A signed coordinate permutation fixes the origin, preserves Gaussian
    primality and preserves each squared jump length. -/
private theorem origin_transform (f : Point → Point) (hz : f (0, 0) = (0, 0))
    (hf : ∀ u, fold (f u) = fold u) (hd : ∀ u v, distSq (f u) (f v) = distSq u v)
    (hp : OriginReach GPrime K p) : OriginReach GPrime K (f p) := by
  let V := fun u : Point => u = (0, 0) ∨ GPrime u
  have hv (u : Point) (hu : V u) : V (f u) := by
    rcases hu with h | h
    · exact Or.inl ((congrArg f h).trans hz)
    · right
      rw [← gprime_fold, hf]
      exact (gprime_fold u).mpr h
  have hr : Reach (Edge V K) (f (0, 0)) (f p) :=
    hp.map f fun u v he =>
      join_short (hv u he.1) (hv v he.2.1) (by rw [hd]; exact he.2.2.2)
  rw [hz] at hr
  exact hr

theorem origin_conjugate (hp : OriginReach GPrime K p) :
    OriginReach GPrime K (p.1, -p.2) :=
  origin_transform (fun u => (u.1, -u.2)) (by decide)
    (by intro u; simp [fold_formula, Int.natAbs_neg])
    (by intro u v; unfold distSq; dsimp; grind) hp

theorem origin_reflect_real (hp : OriginReach GPrime K p) :
    OriginReach GPrime K (-p.1, p.2) :=
  origin_transform (fun u => (-u.1, u.2)) (by decide)
    (by intro u; simp [fold_formula, Int.natAbs_neg])
    (by intro u v; unfold distSq; dsimp; grind) hp

theorem origin_swap (hp : OriginReach GPrime K p) :
    OriginReach GPrime K (p.2, p.1) :=
  origin_transform (fun u => (u.2, u.1)) (by decide)
    (by intro u; simp [fold_formula, Int.min_comm, Int.max_comm])
    (by intro u v; unfold distSq; dsimp; grind) hp

/-- Recover the original endpoint, including its coordinate order and signs.
    The symmetry is applied to the entire walk at once. -/
theorem origin_unfold (hp : OriginReach GPrime K (fold p)) : OriginReach GPrime K p := by
  have hpos : OriginReach GPrime K (p.1.natAbs, p.2.natAbs) := by
    rw [fold_formula, Int.min_def, Int.max_def] at hp
    split at hp
    · exact hp
    · exact origin_swap hp
  have hx : OriginReach GPrime K (p.1, p.2.natAbs) := by
    rcases Int.natAbs_eq p.1 with h | h
    · rw [h]
      exact hpos
    · rw [h]
      exact origin_reflect_real hpos
  change OriginReach GPrime K (p.1, p.2)
  rcases Int.natAbs_eq p.2 with h | h
  · rw [h]
    exact hx
  · rw [h]
    exact origin_conjugate hx

/-- Coordinate-level comparison with an octant computation seeded at 1+i.
    The endpoint may be presented in any of its reflected orientations. -/
theorem origin_iff_octant_seed (hk : 2 ≤ K) (hne : p ≠ (0, 0)) :
    OriginReach GPrime K p ↔ SeedReach (Oct GPrime) K (fold p) :=
  ⟨fun hp => seed_fold ((origin_iff_seed hk hne).mp hp),
   fun hs => origin_unfold (origin_of_seed hk (seed_of_octant hs))⟩

end TileOp.Radial
