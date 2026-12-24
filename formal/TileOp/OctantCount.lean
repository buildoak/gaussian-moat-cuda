import TileOp.Gaussian
import TileOp.PrimeCertificate

/-!
# Distinct Gaussian prime counts in a closed octant

An ordinary prime p gives one point in the octant. Its squared norm is p
for 2 and the split primes, and p² for the inert primes. We derive existence
and uniqueness here, then count distinct points independently of tiles.
The K32 application checks two individual primes and the gap between a
stopping cut and its next point. Large prime counts are left unevaluated.
-/

namespace TileOp.OctantCount

open Radial GaussianInt

variable {p a b x : Nat} {z w : Point}

/-! ## The two-squares statement for primes -/

private theorem square_not_prime (n : Nat) : ¬ IsPrime (n * n) := by
  intro hp
  have hn := hp.1
  have hd := hp.2 n (Nat.dvd_mul_right n n)
  by_cases hl : n ≤ 1
  · have := Nat.mul_self_le_mul_self hl
    omega
  · have := Nat.mul_le_mul_left n (show 2 ≤ n by omega)
    omega

/-- Real p is reducible for p = 2 and p ≡ 1 mod 4. The two Gaussian
    factors have norms greater than 1 with product p². -/
theorem split_exists (hp : IsPrime p) (hs : p = 2 ∨ p % 4 = 1) :
    ∃ z, Oct GPrime z ∧ normSq z = p := by
  let t : Point := (p, 0)
  have h2 := hp.1
  have hn : normSq t = ((p * p : Nat) : Int) := by
    rw [Int.natCast_mul]
    dsimp [normSq, t]
    grind
  have hbig : 1 < normSq t := by
    have := Nat.mul_self_le_mul_self h2
    omega
  have irr : ¬ Irreducible t := by
    intro h
    have axis : Axis t p := .inl ⟨rfl, by simp [t]⟩
    have := ((on_axis axis).mp h.prime).2
    omega
  have factor : ∃ z w, t = mul z w ∧ ¬ IsUnit z ∧ ¬ IsUnit w := by
    apply Classical.byContradiction
    intro h
    apply irr
    refine ⟨?_, ?_, ?_⟩
    · intro he
      rw [he] at hbig
      exact absurd hbig (by decide)
    · rw [isUnit_iff]
      omega
    · intro z w he
      by_cases hu : IsUnit z
      · exact .inl hu
      · exact .inr (Classical.byContradiction (fun hw => h ⟨z, w, he, hu, hw⟩))
  obtain ⟨z, w, he, hz, hw⟩ := factor
  rw [he, normSq_mul] at hn hbig
  rw [isUnit_iff] at hz hw
  have pos (k l : Int) (hk : 0 ≤ k) (hk1 : k ≠ 1) (h : 1 < k * l) : 1 < k.toNat := by
    by_cases h0 : k = 0
    · simp [h0] at h
    · omega
  have hzn := pos _ _ (normSq_nonneg z) hz hbig
  rw [Int.mul_comm] at hbig
  have hwn := pos _ _ (normSq_nonneg w) hw hbig
  have eq : (normSq z).toNat * (normSq w).toNat = p * p := by
    rw [← Int.toNat_mul (normSq_nonneg z) (normSq_nonneg w), hn, Int.toNat_natCast]
  have hnz := prime_square_factor hp hzn hwn eq
  have hpr : GPrime z := (gprime_iff_prime z).mpr (prime_of_prime_norm (hnz.symm ▸ hp))
  exact ⟨fold z, ⟨(gprime_fold z).mpr hpr, fold_octant z⟩, by rw [normSq_fold]; omega⟩

private theorem units {u : Point} (h : normSq u = 1) :
    u = (1, 0) ∨ u = (-1, 0) ∨ u = (0, 1) ∨ u = (0, -1) := by
  obtain ⟨a, b⟩ := u
  change a ^ 2 + b ^ 2 = 1 at h
  have split (v : Int) (hv : v ^ 2 ≤ 1) : v = 1 ∨ v = 0 ∨ v = -1 := by
    have := abs_bound_of_sq_le (v := 1) (by decide) hv
    omega
  have := sq_nonneg a
  have := sq_nonneg b
  rcases split a (by omega) with rfl | rfl | rfl <;>
    rcases split b (by omega) with rfl | rfl | rfl <;>
    first | decide | exact absurd h (by decide)

private theorem fold_mul_unit (z u : Point) (h : normSq u = 1) :
    fold (mul z u) = fold z := by
  rcases units h with rfl | rfl | rfl | rfl <;>
    simp [fold_formula, mul, Int.min_comm, Int.max_comm]

private theorem fold_equal (hd : Divides z w) (he : normSq z = normSq w)
    (hz : 0 < normSq z) : fold w = fold z := by
  obtain ⟨u, rfl⟩ := hd
  rw [normSq_mul] at he
  have hu : normSq u = 1 :=
    Int.eq_of_mul_eq_mul_left (Int.ne_of_gt hz) (by rw [Int.mul_one, ← he])
  exact fold_mul_unit z u hu

/-- A prime of norm p divides w · conj(w) = p. Dividing either factor
    determines the same folded point. -/
theorem prime_norm_unique (hp : IsPrime (normSq z).toNat) (he : normSq z = normSq w) :
    fold w = fold z := by
  have hz : 0 < normSq z := by have := hp.1; omega
  have hd : Divides z (mul w (conj w)) := ⟨conj z, by rw [mul_conj, mul_conj, he]⟩
  rcases (prime_of_prime_norm hp).2.2 _ _ hd with h | h
  · exact fold_equal h he hz
  · have hn : normSq (conj w) = normSq w := by dsimp [normSq, conj]; grind
    have hf : fold (conj w) = fold w := by simp [fold_formula, conj]
    rw [← hf]
    exact fold_equal h (he.trans hn.symm) hz

private theorem folded (hz : Oct GPrime z) : fold z = z := by
  obtain ⟨_, ha, hb⟩ := hz
  rw [fold_formula, Int.natAbs_of_nonneg ha, Int.natAbs_of_nonneg (Int.le_trans ha hb)]
  simp [Int.min_eq_left hb, Int.max_eq_right hb]

theorem axis_or_prime_norm (hz : Oct GPrime z) :
    (∃ p : Nat, IsPrime p ∧ p % 4 = 3 ∧ z = (0, (p : Int))) ∨ IsPrime (normSq z).toNat := by
  obtain ⟨h, ha, hb⟩ := hz
  rcases h with ⟨_, _, hp⟩ | ⟨hz, hp, h3⟩ | ⟨hz, hp, _⟩
  · exact .inr hp
  · exact .inl ⟨z.2.natAbs, hp, h3, Prod.ext hz (by dsimp; omega)⟩
  · have := hp.1
    omega

theorem axis_sq (p : Nat) : normSq (0, p) = ((p * p : Nat) : Int) := by
  rw [Int.natCast_mul]
  dsimp [normSq]
  grind

/-- The squared norm identifies each Gaussian prime in the closed octant. -/
theorem norm_unique (hz : Oct GPrime z) (hw : Oct GPrime w) (he : normSq z = normSq w) :
    z = w := by
  by_cases hp : IsPrime (normSq z).toNat
  · rw [← folded hz, ← folded hw]
    exact (prime_norm_unique hp he).symm
  have hq : ¬IsPrime (normSq w).toNat := by rw [← he]; exact hp
  obtain ⟨p, _, _, rfl⟩ := (axis_or_prime_norm hz).resolve_right hp
  obtain ⟨q, _, _, rfl⟩ := (axis_or_prime_norm hw).resolve_right hq
  rw [axis_sq, axis_sq, Int.ofNat_inj] at he
  rw [Nat.mul_self_inj.mp he]

/-! ## The list of squared norms -/

/-- Trial division specifies π here. This deliberately simple finite
    definition does not prescribe a practical algorithm for large cutoffs. -/
def ordinary (n : Nat) : Bool :=
  decide (2 ≤ n ∧ ∀ d : Fin n, d.val ∣ n → d.val = 1)

theorem ordinary_spec (n : Nat) : ordinary n = true ↔ IsPrime n := by
  rw [ordinary, decide_eq_true_eq]
  constructor
  · exact fun ⟨h, c⟩ => prime_by_divisors h c
  · intro hp
    refine ⟨hp.1, ?_⟩
    intro d hd
    exact (hp.2 _ hd).resolve_right (Nat.ne_of_lt d.isLt)

def progression (j x : Nat) : List Nat :=
  (List.range (x + 1)).filter fun p => ordinary p && decide (p % 4 = j)

/-- πⱼ(x) counts ordinary primes at most x in residue class j modulo 4. -/
def pi (j x : Nat) : Nat := (progression j x).length

theorem mem_progression {j : Nat} :
    p ∈ progression j x ↔ p ≤ x ∧ IsPrime p ∧ p % 4 = j := by
  simp only [progression, List.mem_filter, List.mem_range, Nat.lt_succ_iff,
    Bool.and_eq_true, ordinary_spec, decide_eq_true_eq]

theorem progression_nodup (j x : Nat) : (progression j x).Nodup :=
  List.nodup_range.sublist List.filter_sublist

private def primeNorms (x : Nat) : List Nat :=
  (if 2 ≤ x then [2] else []) ++ progression 1 x

private theorem mem_primeNorms :
    p ∈ primeNorms x ↔ p ≤ x ∧ IsPrime p ∧ (p = 2 ∨ p % 4 = 1) := by
  have h2 : IsPrime 2 := prime_by_divisors (by decide) (by decide)
  unfold primeNorms
  split <;> simp only [List.mem_append, List.mem_singleton, List.not_mem_nil, mem_progression] <;>
    grind

/-- All possible squared norms, split into the norm 2, split primes,
    and squares of inert primes. Order is immaterial. -/
def norms (x : Nat) : List Nat :=
  primeNorms x ++ (progression 3 (Grid.floorRoot x)).map fun p => p * p

theorem norms_nodup (x : Nat) : (norms x).Nodup := by
  rw [norms, List.nodup_append]
  refine ⟨?_, ?_, ?_⟩
  · unfold primeNorms
    split
    · rw [List.singleton_append, List.nodup_cons]
      exact ⟨fun h => absurd (mem_progression.mp h).2.2 (by decide), progression_nodup _ _⟩
    · simpa using progression_nodup 1 x
  · unfold List.Nodup
    rw [List.pairwise_map]
    exact List.Pairwise.imp (fun h e => h (Nat.mul_self_inj.mp e)) (progression_nodup _ _)
  · intro n hn m hm eq
    obtain ⟨p, _, rfl⟩ := List.mem_map.mp hm
    have hp := (mem_primeNorms.mp hn).2.1
    rw [eq] at hp
    exact square_not_prime p hp

/-- Completeness uses the two-squares statement, including p = 2, and
    the axis classification. The closed circle counts points on its rim. -/
theorem mem_norms :
    p ∈ norms x ↔ p ≤ x ∧ ∃ z, Oct GPrime z ∧ normSq z = p := by
  rw [norms, List.mem_append, mem_primeNorms, List.mem_map]
  constructor
  · rintro (⟨h, hp, hs⟩ | ⟨q, hq, rfl⟩)
    · exact ⟨h, split_exists hp hs⟩
    · obtain ⟨hle, hq, h3⟩ := mem_progression.mp hq
      refine ⟨Grid.le_floorRoot.mp hle, (0, q), ⟨?_, by simp⟩, axis_sq q⟩
      exact .inr (.inl ⟨rfl, by simpa using hq, by simpa using h3⟩)
  · rintro ⟨hle, z, hz, he⟩
    rcases axis_or_prime_norm hz with ⟨q, hq, h3, rfl⟩ | hp
    · rw [axis_sq, Int.ofNat_inj] at he
      subst p
      exact .inr ⟨q, mem_progression.mpr ⟨Grid.le_floorRoot.mpr hle, hq, h3⟩, rfl⟩
    · rw [he, Int.toNat_natCast] at hp
      have possible := Boundary.gprime_norm hz.1
      exact .inl ⟨hle, hp, by omega⟩

/-- The counting formula in the K32 comparison. x is a squared radius. -/
def G (x : Nat) : Nat :=
  (if 2 ≤ x then 1 else 0) + pi 1 x + pi 3 (Grid.floorRoot x)

theorem norms_length (x : Nat) : (norms x).length = G x := by
  simp only [norms, primeNorms, G, pi, List.length_append, List.length_map]
  split <;> rfl

/-! ## Distinct points rather than tile incidences -/

/-- The count is witnessed by a list without duplicates containing exactly
    the points of the stated region. -/
def Counts (P : Point → Prop) (n : Nat) : Prop :=
  ∃ zs : List Point, zs.Nodup ∧ (∀ z, z ∈ zs ↔ P z) ∧ zs.length = n

private theorem perm_of_nodup {zs ws : List Point} (hz : zs.Nodup) (hw : ws.Nodup)
    (he : ∀ z, z ∈ zs ↔ z ∈ ws) : zs.Perm ws := by
  induction zs generalizing ws with
  | nil =>
    cases ws with
    | nil => exact .nil
    | cons w ws => have := he w; simp at this
  | cons z zs ih =>
    have h := (he z).mp List.mem_cons_self
    obtain ⟨hn, hz⟩ := List.nodup_cons.mp hz
    apply List.Perm.trans _ (List.perm_cons_erase h).symm
    apply List.Perm.cons
    apply ih hz (hw.erase _)
    intro w
    rw [hw.mem_erase_iff, ← he, List.mem_cons]
    by_cases e : w = z
    · subst w
      simp [hn]
    · simp [e]

/-- Any other duplicate-free enumeration of the same points has this length. -/
theorem Counts.length {P : Point → Prop} (h : Counts P x)
    {ws : List Point} (hw : ws.Nodup) (he : ∀ z, z ∈ ws ↔ P z) : ws.length = x := by
  obtain ⟨zs, hz, hz', hl⟩ := h
  exact (perm_of_nodup hw hz (fun w => (he w).trans (hz' w).symm)).length_eq.trans hl

theorem Counts.unique {P : Point → Prop} (ha : Counts P a) (hb : Counts P b) : a = b := by
  obtain ⟨ws, hw, he, rfl⟩ := ha
  exact hb.length hw he

/-- Lift a list of different squared norms to the corresponding points.
    Uniqueness is what prevents omissions in the reverse implication. -/
private theorem lift_norms (ns : List Nat) (nd : ns.Nodup)
    (realized : ∀ n ∈ ns, ∃ z, Oct GPrime z ∧ normSq z = n) :
    Counts (fun z => Oct GPrime z ∧ (normSq z).toNat ∈ ns) ns.length := by
  induction ns with
  | nil => exact ⟨[], by simp⟩
  | cons n ns ih =>
    obtain ⟨hn, ht⟩ := List.nodup_cons.mp nd
    obtain ⟨w, hw, hnorm⟩ := realized n List.mem_cons_self
    obtain ⟨zs, hz, he, hl⟩ := ih ht (fun m h => realized m (List.mem_cons_of_mem _ h))
    refine ⟨w :: zs, ?_, ?_, by simp [hl]⟩
    · rw [List.nodup_cons]
      exact ⟨by simp [he, hnorm, hn], hz⟩
    · intro z
      simp only [List.mem_cons, he]
      constructor
      · rintro (rfl | ⟨ho, hm⟩)
        · exact ⟨hw, .inl (by omega)⟩
        · exact ⟨ho, .inr hm⟩
      · rintro ⟨ho, hm | hm⟩
        · have := normSq_nonneg z
          exact .inl (norm_unique ho hw (by omega))
        · exact .inr ⟨ho, hm⟩

def Disk (x : Nat) (z : Point) : Prop := Oct GPrime z ∧ normSq z ≤ x

/-- Exactly 1_{x ≥ 2} + π₁(x) + π₃(⌊√x⌋) distinct Gaussian primes in the
    closed octant have squared norm at most x. -/
theorem disk_count (x : Nat) : Counts (Disk x) (G x) := by
  have h := lift_norms (norms x) (norms_nodup x) (fun _ hn => (mem_norms.mp hn).2)
  obtain ⟨zs, hz, he, hl⟩ := h
  refine ⟨zs, hz, ?_, hl.trans (norms_length x)⟩
  intro z
  simp only [he, mem_norms]
  have := normSq_nonneg z
  constructor
  · rintro ⟨ho, hle, _⟩
    exact ⟨ho, by omega⟩
  · rintro ⟨ho, hle⟩
    exact ⟨ho, by omega, z, ho, by omega⟩

/-- Subtract precisely the points of norm strictly less than a. For
    a = 0 natural subtraction gives a − 1 = 0, which also counts no prime. -/
theorem interval_count (a b : Nat) (hab : a ≤ b) :
    Counts (fun z => Oct GPrime z ∧ (a : Int) ≤ normSq z ∧ normSq z ≤ b)
      (G b - G (a - 1)) := by
  obtain ⟨zs, hz, he, hl⟩ := disk_count b
  let inner (z : Point) := decide (normSq z < a)
  have small : (zs.filter inner).length = G (a - 1) := by
    apply (disk_count (a - 1)).length (hz.sublist List.filter_sublist)
    intro z
    rw [List.mem_filter, he, show inner z = true ↔ normSq z < a by simp [inner]]
    unfold Disk
    constructor
    · rintro ⟨⟨ho, _⟩, hlt⟩
      exact ⟨ho, by omega⟩
    · rintro ⟨ho, hle⟩
      have := Boundary.gprime_norm ho.1
      have := normSq_nonneg z
      exact ⟨⟨ho, by omega⟩, by omega⟩
  refine ⟨zs.filter (fun z => !inner z), hz.sublist List.filter_sublist, ?_, ?_⟩
  · intro z
    rw [List.mem_filter, he]
    simp only [Disk, inner]
    grind
  · have eq := (List.filter_append_perm inner zs).length_eq
    rw [List.length_append, small, hl] at eq
    omega

/-- Both radii are included, as in the campaign graph. -/
theorem annulus_count (a b : Nat) (hab : a ≤ b) :
    Counts (Ring (Oct GPrime) a b) (G (b ^ 2) - G (a ^ 2 - 1)) := by
  have hs : a ^ 2 ≤ b ^ 2 := by
    simpa [Nat.pow_succ] using Nat.mul_self_le_mul_self hab
  have h := interval_count _ _ hs
  simpa only [Int.natCast_pow, Ring] using h

/-! ## The K32 stopping rule

The reported farthest point is input. Lucas certificates check its norm
and that of the first later point past one jump of radial clearance.
No claim about the component of the origin is needed for this count.
-/

namespace K32

def endpoint : Point := (2106442, 1879505)
def nextPoint : Point := (966419, 2652490)

set_option maxRecDepth 4096

private def p2 := Lucas.certify 2 1 [] rfl
private def p3 := Lucas.certify 3 2 [p2] rfl
private def p7 := Lucas.certify 7 3 [p2, p3] rfl
private def p257 := Lucas.certify 257 3 [p2, p2, p2, p2, p2, p2, p2, p2] rfl
private def p13 := Lucas.certify 13 2 [p2, p2, p3] rfl
private def p17 := Lucas.certify 17 3 [p2, p2, p2, p2] rfl
private def p443 := Lucas.certify 443 2 [p2, p13, p17] rfl
private def p29 := Lucas.certify 29 2 [p2, p2, p7] rfl
private def p59 := Lucas.certify 59 2 [p2, p29] rfl
private def p827 := Lucas.certify 827 2 [p2, p7, p59] rfl
private def p5 := Lucas.certify 5 2 [p2, p2] rfl
private def p151 := Lucas.certify 151 6 [p2, p3, p5, p5] rfl
private def p1511 := Lucas.certify 1511 11 [p2, p5, p151] rfl
private def p3023 := Lucas.certify 3023 5 [p2, p1511] rfl
private def p7969636944389 := Lucas.certify 7969636944389 2 [p2, p2, p7, p257, p443, p827, p3023] rfl
private def p11 := Lucas.certify 11 2 [p2, p5] rfl
private def p449 := Lucas.certify 449 3 [p2, p2, p2, p2, p2, p2, p7] rfl
private def p71 := Lucas.certify 71 7 [p2, p5, p7] rfl
private def p491 := Lucas.certify 491 2 [p2, p5, p7, p7] rfl
private def p983 := Lucas.certify 983 5 [p2, p491] rfl
private def p279173 := Lucas.certify 279173 2 [p2, p2, p71, p983] rfl
private def p7969668883661 := Lucas.certify 7969668883661 2 [p2, p2, p5, p11, p17, p17, p449, p279173] rfl

theorem endpoint_norm : normSq endpoint = 7969636944389 := by decide

theorem endpoint_prime : GPrime endpoint :=
  .inl ⟨by decide, by decide, p7969636944389.certified⟩

theorem endpoint_fold : fold endpoint = (1879505, 2106442) := by decide

theorem next_norm : normSq nextPoint = 7969668883661 := by decide

theorem next_prime : Oct GPrime nextPoint :=
  ⟨.inl ⟨by decide, by decide, p7969668883661.certified⟩, by decide, by decide⟩

/-- This ceiling sets the smaller of the two outer radii in the timing table. -/
theorem endpoint_ceiling : Grid.ceilRoot (normSq endpoint).toNat = 2823055 := by
  rw [endpoint_norm]
  have lo : ¬Grid.ceilRoot 7969636944389 ≤ 2823054 := by
    rw [Grid.ceilRoot_le]
    decide
  have hi : Grid.ceilRoot 7969636944389 ≤ 2823055 := Grid.ceilRoot_le.mpr (by decide)
  change Grid.ceilRoot 7969636944389 = 2823055
  omega

/-- The square-root term in the stopping cut is ⌊√(128N)⌋. -/
theorem cutoff_term : Boundary.q 32 (normSq endpoint) = 31939216 :=
  Boundary.q_eq_of_squares (by decide) (by decide) (by decide)

theorem cutoff_sum :
    normSq endpoint + 32 + Boundary.q 32 (normSq endpoint) = 7969668883637 := by
  rw [cutoff_term, endpoint_norm]
  decide

/-- The exact integer cut L = ⌊(√N + √32)²⌋. The comparison includes equality. -/
theorem cutoff_iff (n : Int) :
    SqrtSumLE n (normSq endpoint) 32 ↔ n ≤ 7969668883637 := by
  rw [endpoint_norm, SqrtSumLE]
  let d := n - 7969636944389 - 32
  have low : (31939216 : Int) ^ 2 ≤ 4 * 7969636944389 * 32 := by decide
  have high : (4 : Int) * 7969636944389 * 32 < 31939217 ^ 2 := by decide
  constructor
  · rintro (h | h)
    · omega
    · apply Int.le_of_not_gt
      intro gt
      have := sq_mono (show (0 : Int) ≤ 31939217 by decide) (show 31939217 ≤ d by omega)
      change d ^ 2 ≤ 4 * 7969636944389 * 32 at h
      omega
  · intro h
    by_cases he : d ≤ 0
    · left
      omega
    · right
      exact Int.le_trans (sq_mono (x := d) (by omega) (by omega)) low

theorem next_outside : ¬SqrtSumLE (normSq nextPoint) (normSq endpoint) 32 := by
  rw [cutoff_iff, next_norm]
  decide

private theorem composite {d n : Nat} (hlo : 1 < d) (hhi : d < n) (hd : d ∣ n) :
    ¬ IsPrime n := by
  intro hp
  have := hp.2 d hd
  omega

/-- Only five intervening integers have residue 1 modulo 4. -/
private theorem no_prime {n : Nat} (h : n % 4 = 1)
    (lo : 7969668883637 < n) (hi : n < 7969668883661) : ¬ IsPrime n := by
  have cases : n = 7969668883641 ∨ n = 7969668883645 ∨ n = 7969668883649 ∨
      n = 7969668883653 ∨ n = 7969668883657 := by omega
  rcases cases with rfl | rfl | rfl | rfl | rfl
  · exact composite (d := 3) (by decide) (by decide) (by decide)
  · exact composite (d := 5) (by decide) (by decide) (by decide)
  · exact composite (d := 11) (by decide) (by decide) (by decide)
  · exact composite (d := 3) (by decide) (by decide) (by decide)
  · exact composite (d := 13) (by decide) (by decide) (by decide)

/-- The gap lies strictly between consecutive squares, excluding the axis. -/
private theorem no_square {p : Nat}
    (lo : 7969668883637 < p * p) (hi : p * p < 7969668883661) : False := by
  have h1 : 2823060 * 2823060 < 7969668883637 := by decide
  have h2 : 7969668883661 < 2823061 * 2823061 := by decide
  have := Nat.mul_self_lt_mul_self_iff.mp (Nat.lt_trans h1 lo)
  have := Nat.mul_self_lt_mul_self_iff.mp (Nat.lt_trans hi h2)
  omega

/-- Every point past the radial cut has at least the norm of nextPoint. -/
theorem first_after (hz : Oct GPrime z)
    (h : ¬SqrtSumLE (normSq z) (normSq endpoint) 32) : normSq nextPoint ≤ normSq z := by
  rw [cutoff_iff] at h
  rw [next_norm]
  apply Int.le_of_not_gt
  intro hi
  have possible := Boundary.gprime_norm hz.1
  rcases axis_or_prime_norm hz with ⟨p, _, _, rfl⟩ | hp
  · rw [axis_sq] at hi h
    exact no_square (p := p) (by omega) (by omega)
  · exact no_prime (by omega) (by omega) (by omega) hp

/-- The next generated point in this closed octant is unique. -/
theorem next_iff (z : Point) :
    (Oct GPrime z ∧ 7969668883638 ≤ normSq z ∧ normSq z ≤ 7969668883661) ↔ z = nextPoint := by
  constructor
  · rintro ⟨hz, lo, hi⟩
    have h := first_after hz (by rw [cutoff_iff]; omega)
    exact norm_unique hz next_prime (by rw [next_norm] at h ⊢; omega)
  · rintro rfl
    exact ⟨next_prime, by decide, by decide⟩

/-- The additional point changes the count by exactly one. This statement
    leaves the large value of G(L) to the independent numerical counters. -/
theorem increment : G 7969668883661 = G 7969668883637 + 1 := by
  have h := interval_count 7969668883638 7969668883661 (by decide)
  have e := h.length (ws := [nextPoint]) (by simp)
    (by intro z; rw [List.mem_singleton]; exact (next_iff z).symm)
  have step (m n : Nat) (he : [nextPoint].length = m - n) : m = n + 1 := by
    simp only [List.length_singleton] at he
    omega
  rw [show 7969668883638 - (1 : Nat) = 7969668883637 by decide] at e
  exact step _ _ e

end K32
end TileOp.OctantCount
