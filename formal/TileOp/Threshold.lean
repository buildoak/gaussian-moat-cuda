import TileOp.Folding

/-!
# Which jumps can change a component?

For an odd squared length d above 1, the two endpoints have different
norm parity. Start at the even one, an associate of 1+i. A short move
to a prime of norm 2 or 5 brings the other endpoint strictly closer.

This argument uses the full Gaussian-prime graph. A restricted region
can exclude the intermediate prime. Moreover, changing the jump bound
moves the radial collars even if the graph in a shell stays unchanged.
-/

namespace TileOp.Threshold
open TileOp.Radial

variable {p q : Point} {d L K : Int}

def Exceptional (p : Point) : Prop := p.1.natAbs = 1 ∧ p.2.natAbs = 1

private theorem sq_parity (x : Int) : x ^ 2 % 2 = x % 2 := by
  rw [show x ^ 2 = x * x by grind, Int.mul_emod]
  rcases (show x % 2 = 0 ∨ x % 2 = 1 by omega) with h | h <;> rw [h] <;> decide

private theorem sq_abs (x : Int) : x ^ 2 = (x.natAbs : Int) ^ 2 := by
  rcases Int.natAbs_eq x with h | h <;> grind

private theorem exceptional_or_odd (hp : GPrime p) :
    Exceptional p ∨ (p.1 + p.2) % 2 = 1 := by
  rcases hp with ⟨hx, hy, prime⟩ | ⟨hx, _, hy⟩ | ⟨hy, _, hx⟩
  · by_cases odd : (p.1 + p.2) % 2 = 1
    · exact .inr odd
    left
    have hmod : (normSq p).toNat % 2 = 0 := by
      have h₁ := sq_parity p.1
      have h₂ := sq_parity p.2
      have lo := normSq_nonneg p
      unfold normSq at *
      omega
    have htwo : normSq p = 2 := by
      have h := prime.2 2 (Nat.dvd_of_mod_eq_zero hmod)
      omega
    have ha := sq_nonneg p.1
    have hb := sq_nonneg p.2
    unfold normSq at htwo
    have small (x : Int) (hx : x ≠ 0) (hs : x ^ 2 ≤ 2) : x.natAbs = 1 := by
      by_cases h : 2 ≤ (x.natAbs : Int)
      · have big := sq_mono (by decide : (0 : Int) ≤ 2) h
        rw [sq_abs x] at hs
        omega
      · omega
    exact ⟨small _ hx (by omega), small _ hy (by omega)⟩
  · right
    omega
  · right
    omega

/-- Every jump of odd squared length has an endpoint of norm two. -/
theorem odd_endpoint (hp : GPrime p) (hq : GPrime q) (odd : distSq p q % 2 = 1) :
    Exceptional p ∨ Exceptional q := by
  rcases exceptional_or_odd hp with h | h
  · exact .inl h
  rcases exceptional_or_odd hq with h' | h'
  · exact .inr h'
  have hx := sq_parity (p.1 - q.1)
  have hy := sq_parity (p.2 - q.2)
  unfold distSq at odd
  omega

private theorem nearby_prime
    (h : (p.1.natAbs = 1 ∨ p.1.natAbs = 2) ∧ p.2.natAbs = 1 ∨
         p.1.natAbs = 1 ∧ (p.2.natAbs = 1 ∨ p.2.natAbs = 2)) : GPrime p := by
  apply (gprime_fold _).mp
  rw [fold_formula]
  rcases h with ⟨hx|hx, hy⟩ | ⟨hx, hy|hy⟩ <;> rw [hx, hy]
  · exact prime_one_add_i
  · exact prime_one_add_two_i
  · exact prime_one_add_i
  · exact prime_one_add_two_i

/-- Change only a coordinate in which the jump has magnitude at least 2.
    From +1, go to +2 for a positive displacement and −1 for a negative
    displacement. Reflect this rule when starting from −1. -/
private theorem shift {x y : Int} (hx : x.natAbs = 1) (hd : 2 ≤ (x-y).natAbs) :
    ∃ z : Int, (z.natAbs = 1 ∨ z.natAbs = 2) ∧ (x-z).natAbs ≤ 2 ∧
      (z-y).natAbs < (x-y).natAbs := by
  rcases (show x = 1 ∨ x = -1 by omega) with hx' | hx'
  · by_cases h : x ≤ y
    · exact ⟨2, by omega⟩
    · exact ⟨-1, by omega⟩
  · by_cases h : x ≤ y
    · exact ⟨1, by omega⟩
    · exact ⟨-2, by omega⟩

private theorem shift_sq {x y : Int} (hx : x.natAbs = 1) (hd : 2 ≤ (x-y).natAbs) :
    ∃ z : Int, (z.natAbs = 1 ∨ z.natAbs = 2) ∧ (x-z) ^ 2 ≤ 4 ∧
               (z-y) ^ 2 < (x-y) ^ 2 ∧ 4 ≤ (x-y) ^ 2 := by
  obtain ⟨z, ok, near, closer⟩ := shift hx hd
  refine ⟨z, ok, sq_le_of_abs_bound (v := 2) (by omega), ?_, ?_⟩
  · rw [sq_abs (z-y), sq_abs (x-y)]
    exact sq_strict (by omega) (by omega)
  · rw [sq_abs (x-y)]
    exact sq_mono (by decide : (0 : Int) ≤ 2) (by omega)

private theorem from_exceptional (he : Exceptional p)
    (odd : distSq p q % 2 = 1) (large : 1 < distSq p q) :
    ∃ r : Point, GPrime r ∧ distSq p r < distSq p q ∧ distSq r q < distSq p q := by
  have far : 2 ≤ (p.1-q.1).natAbs ∨ 2 ≤ (p.2-q.2).natAbs := by
    apply Decidable.byContradiction
    intro h
    have close := distSq_of_box (p := p) (q := q) (S := 1) (by omega) (by omega)
    omega
  have a := sq_nonneg (p.1 - q.1)
  have b := sq_nonneg (p.2 - q.2)
  unfold distSq at odd large
  rcases far with hx | hy
  · obtain ⟨u, hu, jump, closer, lower⟩ := shift_sq he.1 hx
    refine ⟨(u, p.2), nearby_prime (.inl ⟨hu, he.2⟩), ?_, ?_⟩
    · simp only [distSq, Int.sub_self]
      omega
    · unfold distSq
      dsimp
      omega
  · obtain ⟨v, hv, jump, closer, lower⟩ := shift_sq he.2 hy
    refine ⟨(p.1, v), nearby_prime (.inr ⟨he.1, hv⟩), ?_, ?_⟩
    · simp only [distSq, Int.sub_self]
      omega
    · unfold distSq
      dsimp
      omega

/-- An odd jump longer than one can be replaced by two strictly shorter
    jumps. This statement has no upper bound on the original distance. -/
theorem odd_detour (hp : GPrime p) (hq : GPrime q)
    (odd : distSq p q % 2 = 1) (large : 1 < distSq p q) :
    ∃ r, Edge GPrime (distSq p q - 1) p r ∧ Edge GPrime (distSq p q - 1) r q := by
  have split : ∃ r, GPrime r ∧ distSq p r < distSq p q ∧ distSq r q < distSq p q := by
    rcases odd_endpoint hp hq odd with h | h
    · exact from_exceptional h odd large
    · rw [distSq_symm] at odd large
      obtain ⟨r, hr, qr, rp⟩ := from_exceptional h odd large
      rw [distSq_symm q p, distSq_symm q r] at qr
      rw [distSq_symm q p, distSq_symm r p] at rp
      exact ⟨r, hr, rp, qr⟩
  obtain ⟨r, hr, pr, rq⟩ := split
  have ne₁ : p ≠ r := by intro same; rw [← same] at rq; omega
  have ne₂ : r ≠ q := by intro same; rw [same] at pr; omega
  exact ⟨r, ⟨hp, hr, ne₁, by omega⟩, ⟨hr, hq, ne₂, by omega⟩⟩

/-- Even squared lengths representable on the lattice. This is a necessary
    condition for a new component merge when the limit is already at least 1. -/
def EvenStep (d : Int) : Prop := d % 2 = 0 ∧ ∃ a b : Int, d = a ^ 2 + b ^ 2

private theorem reduce_edge (base : 1 ≤ L)
    (gap : ∀ d, L < d → d ≤ K → ¬ EvenStep d)
    (n : Nat) (jump : Edge GPrime K p q) (bound : distSq p q ≤ n) :
    Reach (Edge GPrime L) p q := by
  induction n generalizing p q with
  | zero =>
    exact Reach.single ⟨jump.1, jump.2.1, jump.2.2.1, by omega⟩
  | succ n ih =>
    obtain ⟨hp, hq, ne, hK⟩ := jump
    by_cases short : distSq p q ≤ L
    · exact Reach.single ⟨hp, hq, ne, short⟩
    have odd : distSq p q % 2 = 1 := by
      have notEven : distSq p q % 2 ≠ 0 :=
        fun e => gap _ (by omega) hK ⟨e, p.1 - q.1, p.2 - q.2, rfl⟩
      omega
    obtain ⟨r, ⟨_, hr, pr, a⟩, ⟨_, _, rq, b⟩⟩ := odd_detour hp hq odd (by omega)
    exact (ih (p := p) (q := r) ⟨hp, hr, pr, by omega⟩ (by omega)).trans
      (ih (p := r) (q := q) ⟨hr, hq, rq, by omega⟩ (by omega))

/-- Before the very first unit step all components are singletons. -/
theorem below_one (h : K < 1) (p q : Point) :
    Reach (Edge GPrime K) p q ↔ p = q := by
  constructor
  · intro path
    cases path with
    | refl => rfl
    | step _ jump =>
      obtain ⟨_, _, ne, bound⟩ := jump
      have box := bounds_of_distSq (C := 0) (by decide) (by omega) bound
      exact False.elim (ne (Prod.ext (by omega) (by omega)))
  · rintro rfl
    exact .refl

/-- If (L,K] contains no even sum of two squares and L ≥ 1, the component
    partitions at L and K coincide. The edge sets may differ. -/
theorem plateau (base : 1 ≤ L) (le : L ≤ K)
    (gap : ∀ d, L < d → d ≤ K → ¬ EvenStep d) (p q : Point) :
    Reach (Edge GPrime K) p q ↔ Reach (Edge GPrime L) p q := by
  constructor
  · intro path
    exact path.map id (fun x y jump =>
      reduce_edge base gap K.toNat jump (Int.le_trans jump.2.2.2 (by omega)))
  · intro path
    exact path.mono fun _ _ h => ⟨h.1, h.2.1, h.2.2.1, Int.le_trans h.2.2.2 le⟩

/-- Positive even sums of two squares through 49. -/
def candidates : List Int := [2, 4, 8, 10, 16, 18, 20, 26, 32, 34, 36, 40]

/-- Exhaust the 8 × 8 possibilities for the absolute displacements. -/
private theorem table : ∀ a b : Fin 8,
    let t := (a.val : Int) ^ 2 + (b.val : Int) ^ 2
    0 < t → t ≤ 49 → t % 2 = 0 → t ∈ candidates := by
  decide

/-- Exactly which even squared displacements are possible through 49.
    This does not assert that every such jump changes a component. -/
theorem even_steps_49 (pos : 0 < d) (hi : d ≤ 49) : EvenStep d ↔ d ∈ candidates := by
  constructor
  · rintro ⟨even, a, b, rfl⟩
    have ha := sq_nonneg a
    have hb := sq_nonneg b
    have xa := abs_bound_of_sq_le (u := a) (v := 7) (by decide) (by omega)
    have xb := abs_bound_of_sq_le (u := b) (v := 7) (by decide) (by omega)
    rw [sq_abs a, sq_abs b] at pos hi even ⊢
    exact table ⟨a.natAbs, by omega⟩ ⟨b.natAbs, by omega⟩ pos hi even
  · intro h
    simp [candidates] at h
    rcases h with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
    · exact ⟨by decide, 1, 1, by decide⟩
    · exact ⟨by decide, 0, 2, by decide⟩
    · exact ⟨by decide, 2, 2, by decide⟩
    · exact ⟨by decide, 1, 3, by decide⟩
    · exact ⟨by decide, 0, 4, by decide⟩
    · exact ⟨by decide, 3, 3, by decide⟩
    · exact ⟨by decide, 2, 4, by decide⟩
    · exact ⟨by decide, 1, 5, by decide⟩
    · exact ⟨by decide, 4, 4, by decide⟩
    · exact ⟨by decide, 3, 5, by decide⟩
    · exact ⟨by decide, 0, 6, by decide⟩
    · exact ⟨by decide, 2, 6, by decide⟩

private def lower (K : Int) : List Int → Int
  | [] => 1
  | a :: as => if a ≤ K then max a (lower K as) else lower K as

/-- For 1 ≤ K ≤ 49, the greatest candidate at most K, starting with 1. -/
def start49 (K : Int) : Int := lower K candidates

private theorem bounds (lo : 1 ≤ K) (steps : List Int) :
    1 ≤ lower K steps ∧ lower K steps ≤ K ∧
    (lower K steps = 1 ∨ lower K steps ∈ steps) ∧
    ∀ d, d ∈ steps → d ≤ K → d ≤ lower K steps := by
  induction steps with
  | nil => exact ⟨Int.le_refl _, lo, .inl rfl, fun _ mem => by cases mem⟩
  | cons a as ih =>
    obtain ⟨base, top, member, greatest⟩ := ih
    have old : lower K as = 1 ∨ lower K as ∈ a :: as :=
      member.imp_right (List.Mem.tail _)
    rw [lower]
    split
    · refine ⟨by omega, by omega, ?_, ?_⟩
      · rw [Int.max_def]
        split
        · exact old
        · exact .inr List.mem_cons_self
      · intro t mem le
        rcases List.mem_cons.mp mem with rfl | tail
        · omega
        · have ht := greatest _ tail le
          omega
    · refine ⟨base, top, old, ?_⟩
      intro t mem le
      rcases List.mem_cons.mp mem with rfl | tail
      · omega
      · exact greatest _ tail le

/-- The rule selects 1 or the last even sum of two squares at most K. -/
theorem start49_spec (lo : 1 ≤ K) (hi : K ≤ 49) :
    1 ≤ start49 K ∧ start49 K ≤ K ∧
    (start49 K = 1 ∨ EvenStep (start49 K)) ∧
    ∀ d, start49 K < d → d ≤ K → ¬ EvenStep d := by
  obtain ⟨base, le, member, greatest⟩ := bounds lo candidates
  unfold start49
  refine ⟨base, le, member.imp_right (even_steps_49 (by omega) (by omega)).mpr, ?_⟩
  intro t lower upper even
  have candidate := (even_steps_49 (by omega) (Int.le_trans upper hi)).mp even
  exact Int.not_lt_of_ge (greatest _ candidate upper) lower

/-- Exact reachability equivalence on all thirteen squared-step intervals,
    for the full Gaussian-prime graph. -/
theorem through_49 (lo : 1 ≤ K) (hi : K ≤ 49) (p q : Point) :
    Reach (Edge GPrime K) p q ↔ Reach (Edge GPrime (start49 K)) p q := by
  obtain ⟨base, le, _, gap⟩ := start49_spec lo hi
  exact plateau base le gap p q

/-- In particular, every reachable-set statement from 1+i transfers within
    an interval, without any assumption about its numerical endpoint. -/
theorem from_one_i (lo : 1 ≤ K) (hi : K ≤ 49) (q : Point) :
    Reach (Edge GPrime K) (1, 1) q ↔ Reach (Edge GPrime (start49 K)) (1, 1) q :=
  through_49 lo hi _ _

private theorem interval {U : Int} (low : 1 ≤ U) (high : U ≤ 49) (first : start49 U = L)
    (lo : L ≤ K) (hi : K ≤ U) (p q : Point) :
    Reach (Edge GPrime K) p q ↔ Reach (Edge GPrime L) p q := by
  obtain ⟨base, _, _, gap⟩ := start49_spec low high
  rw [first] at base gap
  exact plateau base lo (fun d gt le => gap d gt (Int.le_trans le hi)) p q

theorem k34 (lo : 34 ≤ K) (hi : K ≤ 35) (p q : Point) :
    Reach (Edge GPrime K) p q ↔ Reach (Edge GPrime 34) p q :=
  interval (by decide) (by decide) (by decide) lo hi p q

theorem k36 (lo : 36 ≤ K) (hi : K ≤ 39) (p q : Point) :
    Reach (Edge GPrime K) p q ↔ Reach (Edge GPrime 36) p q :=
  interval (by decide) (by decide) (by decide) lo hi p q

theorem k40 (lo : 40 ≤ K) (hi : K ≤ 49) (p q : Point) :
    Reach (Edge GPrime K) p q ↔ Reach (Edge GPrime 40) p q :=
  interval (by decide) (by decide) (by decide) lo hi p q

/-- Above the four primes of norm two, even the individual edges agree.
    The point predicate can also restrict the annulus to an octant.
    This says nothing about the K-dependent collar labels. -/
theorem ring_edge {P : Point → Prop} {ri ro : Int} (vertices : ∀ x, P x → GPrime x)
    (away : 2 < ri ^ 2) (le : L ≤ K) (gap : ∀ d, L < d → d ≤ K → ¬ EvenStep d)
    (p q : Point) :
    Edge (Ring P ri ro) K p q ↔ Edge (Ring P ri ro) L p q := by
  have ordinary (x : Point) (hx : Ring P ri ro x) : ¬ Exceptional x := by
    intro ex
    have h := hx.2.1
    unfold normSq at h
    rw [sq_abs x.1, sq_abs x.2, ex.1, ex.2] at h
    omega
  constructor
  · rintro ⟨hp, hq, ne, limit⟩
    refine ⟨hp, hq, ne, ?_⟩
    have even : distSq p q % 2 = 0 := by
      have h : distSq p q % 2 ≠ 1 := fun odd =>
        (odd_endpoint (vertices _ hp.1) (vertices _ hq.1) odd).elim
          (ordinary p hp) (ordinary q hq)
      omega
    have repr : EvenStep (distSq p q) := ⟨even, p.1-q.1, p.2-q.2, rfl⟩
    exact Int.le_of_not_gt fun gt => gap _ gt limit repr
  · rintro ⟨hp, hq, ne, limit⟩
    exact ⟨hp, hq, ne, Int.le_trans limit le⟩

/-- The new edge at 41 changes adjacency inside the 40–49 interval.
    The route through 2+i uses squared steps 1 and 34. -/
theorem new_edge_41 :
    Edge GPrime 41 (1, 1) (5, 6) ∧ ¬ Edge GPrime 40 (1, 1) (5, 6) ∧
    Edge GPrime 1 (1, 1) (2, 1) ∧ Edge GPrime 34 (2, 1) (5, 6) := by
  have a : GPrime (2, 1) := (gprime_fold _).mp prime_one_add_two_i
  have b : GPrime (5, 6) :=
    .inl ⟨by decide, by decide, prime_by_divisors (n := 61) (by decide) (by decide)⟩
  exact ⟨⟨prime_one_add_i, b, by decide, by decide⟩,
    fun h => (by decide : ¬ distSq (1, 1) (5, 6) ≤ 40) h.2.2.2,
    ⟨prime_one_add_i, a, by decide, by decide⟩, ⟨a, b, by decide, by decide⟩⟩

/-- A restriction to just those two primes loses the detour. This gives
    a counterexample to applying the full-plane theorem to arbitrary
    induced subgraphs. -/
theorem restricted_pair :
    let P := fun x => GPrime x ∧ (x = (1, 1) ∨ x = (5, 6))
    Reach (Edge P 41) (1, 1) (5, 6) ∧ ¬ Reach (Edge P 40) (1, 1) (5, 6) := by
  intro P
  obtain ⟨⟨hp, hq, ne, le⟩, old, _⟩ := new_edge_41
  refine ⟨Reach.single ⟨⟨hp, .inl rfl⟩, ⟨hq, .inr rfl⟩, ne, le⟩, ?_⟩
  intro path
  cases path with
  | step _ jump =>
    obtain ⟨⟨_, rfl | rfl⟩, _, distinct, limit⟩ := jump
    · exact old ⟨hp, hq, ne, limit⟩
    · exact distinct rfl

/-- At 50 a new edge joins two primes of odd norm. Its endpoints were
    already connected at 40 via 5+6i. -/
theorem new_edge_50 :
    Edge GPrime 50 (3, 0) (8, 5) ∧ ¬ Edge GPrime 49 (3, 0) (8, 5) ∧
    normSq (3, 0) % 2 = 1 ∧ normSq (8, 5) % 2 = 1 ∧
    Reach (Edge GPrime 40) (3, 0) (8, 5) := by
  have a : GPrime (3, 0) := (gprime_fold _).mp prime_three_i
  have b : GPrime (8, 5) :=
    .inl ⟨by decide, by decide, prime_by_divisors (n := 89) (by decide) (by decide)⟩
  have c : GPrime (5, 6) := new_edge_41.1.2.1
  have first : Edge GPrime 40 (3, 0) (5, 6) := ⟨a, c, by decide, by decide⟩
  exact ⟨⟨a, b, by decide, by decide⟩,
    fun h => (by decide : ¬ distSq (3, 0) (8, 5) ≤ 49) h.2.2.2, by decide, by decide,
    (Reach.single first).step ⟨c, b, by decide, by decide⟩⟩

/-- In the annulus of radii 8 and 26, 19i is exactly seven units
    from the outer circle. Its collar label changes from 40 to 49
    while the entire induced edge relation stays the same. -/
theorem same_edges_different_collar :
    (∀ p q, Edge (Ring GPrime 8 26) 49 p q ↔ Edge (Ring GPrime 8 26) 40 p q) ∧
    Outer GPrime 49 8 26 (0, 19) ∧ ¬ Outer GPrime 40 8 26 (0, 19) := by
  have prime : GPrime (0, 19) :=
    .inr (.inl ⟨rfl, prime_by_divisors (n := 19) (by decide) (by decide), by decide⟩)
  refine ⟨?_, ⟨⟨prime, by decide, by decide⟩, by decide⟩, ?_⟩
  · obtain ⟨_, le, _, gap⟩ := start49_spec (K := 49) (by decide) (by decide)
    rw [show start49 49 = 40 by decide] at le gap
    exact ring_edge (fun _ h => h) (by decide) le gap
  · intro h
    exact (by decide : ¬ SqrtSumLE (26 ^ 2) (normSq (0, 19)) 40) h.2

end TileOp.Threshold
