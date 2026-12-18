import TileOp.OctantCount

/-!
# How many dots does one integer buy us?

To find all representations of `n` we are free to start with one
factorisation into ordinary primes. A suggested split of each prime
need only satisfy its norm equation. Keep the first Gaussian factor
fixed. For every subsequent one use it and its conjugate. Fold into
the canonical octant only at the end.

We prove completeness even if some ordinary factors are repeated.
To count, we check separately that the resulting list has no repetitions.
-/

namespace TileOp.Landings
open Radial GaussianInt

local infixl:70 " ⋆ " => GaussianInt.mul

private theorem assoc (a b c : Point) : (a ⋆ b) ⋆ c = a ⋆ (b ⋆ c) := by
  apply Prod.ext <;> dsimp [mul] <;> grind

private theorem reflect (a b : Point) : conj (a ⋆ b) = conj a ⋆ conj b := by
  apply Prod.ext <;> dsimp [mul, conj] <;> grind

private theorem norm_conj (a : Point) : normSq (conj a) = normSq a := by
  dsimp [normSq, conj]
  grind

private theorem same (p u : Point) (h : normSq u = 1) :
    fold (p ⋆ u) = fold p := by
  obtain ⟨x,y⟩ := u
  change x^2 + y^2 = 1 at h
  have small (v : Int) (e : v^2 ≤ 1) : v = 1 ∨ v = -1 ∨ v = 0 := by
    have := abs_bound_of_sq_le (v := 1) (by decide) e
    omega
  have := sq_nonneg x
  have := sq_nonneg y
  rcases small x (by omega) with rfl | rfl | rfl <;>
    rcases small y (by omega) with rfl | rfl | rfl <;>
    first | exact absurd h (by decide) | simp [fold_formula, mul, Int.min_comm, Int.max_comm]

/-- One division. Even if `m` is composite we know where to look for
    a factor of norm `normSq a`. One of `w` and its conjugate will do. -/
theorem peel {a w : Point} {m : Int} (hp : IsPrime (normSq a).toNat)
    (h : normSq w = normSq a * m) :
    ∃ z, normSq z = m ∧ (w = a ⋆ z ∨ conj w = a ⋆ z) := by
  have hd : Divides a (w ⋆ conj w) :=
    ⟨conj a ⋆ (m,0), by rw [← assoc, mul_conj, mul_conj, h]; simp [mul]⟩
  have nonzero : normSq a ≠ 0 := by have := hp.1; omega
  rcases (prime_of_prime_norm hp).2.2 _ _ hd with ⟨z,hz⟩ | ⟨z,hz⟩
  · refine ⟨z,?_,.inl hz⟩
    apply Int.eq_of_mul_eq_mul_left nonzero
    rw [← normSq_mul, ← hz, h]
  · refine ⟨z,?_,.inr hz⟩
    apply Int.eq_of_mul_eq_mul_left nonzero
    rw [← normSq_mul, ← hz, norm_conj, h]

def value : List Point → Int
  | [] => 1
  | a :: as => normSq a * value as

def products : List Point → List Point
  | [] => [(1,0)]
  | a :: as => (products as).flatMap fun b => [a ⋆ b, conj a ⋆ b]

private theorem value_product {as : List Point} {z : Point} (hz : z ∈ products as) :
    normSq z = value as := by
  induction as generalizing z with
  | nil => simp [products] at hz; rw [hz]; rfl
  | cons a as ih =>
    simp only [products, List.mem_flatMap, List.mem_cons, List.not_mem_nil, or_false] at hz
    obtain ⟨p, h, rfl | rfl⟩ := hz <;> simp only [value, normSq_mul, norm_conj, ih h]

/-- Except for multiplication by a unit this already gives the whole
    list, before folding the plane. -/
theorem choices {as : List Point} {z : Point}
    (pr : ∀ a ∈ as, IsPrime (normSq a).toNat) (h : normSq z = value as) :
    ∃ p ∈ products as, ∃ u, normSq u = 1 ∧ z = p ⋆ u := by
  induction as generalizing z with
  | nil => exact ⟨(1,0), List.mem_cons_self, z, h, by simp [mul]⟩
  | cons a as ih =>
    obtain ⟨t, ht, e⟩ := peel (m := value as) (pr a List.mem_cons_self) h
    have tail := fun (p : Point) (hp : p ∈ as) => pr p (List.mem_cons_of_mem a hp)
    rcases e with he | he
    · obtain ⟨b,hb,u,hu,et⟩ := ih tail ht
      exact ⟨a ⋆ b, List.mem_flatMap.mpr ⟨b, hb, List.mem_cons_self⟩, u, hu,
        by rw [he, et, assoc]⟩
    · have back : z = conj a ⋆ conj t := by
        rw [← reflect, ← he]
        simp [conj]
      obtain ⟨b,hb,u,hu,et⟩ := ih tail ((norm_conj t).trans ht)
      exact ⟨conj a ⋆ b, List.mem_flatMap.mpr ⟨b, hb, by simp⟩, u, hu,
        by rw [back, et, assoc]⟩

def places (a : Point) (as : List Point) : List Point :=
  (products as).map fun z => fold (a ⋆ z)

theorem enumerate {a : Point} {as : List Point} {w : Point}
    (pr : ∀ z ∈ a :: as, IsPrime (normSq z).toNat) :
    w ∈ places a as ↔ Oct (fun z => normSq z = value (a :: as)) w := by
  constructor
  · intro hw
    obtain ⟨z, hz, rfl⟩ := List.mem_map.mp hw
    exact ⟨by dsimp only; rw [normSq_fold, normSq_mul, value_product hz, value], fold_octant _⟩
  · rintro ⟨h, hx, hy⟩
    obtain ⟨t, ht, he⟩ := peel (a := a) (m := value as) (pr a List.mem_cons_self) h
    obtain ⟨z,hz,u,hu,eq⟩ := choices
      (fun p hp => pr p (List.mem_cons_of_mem _ hp)) ht
    refine List.mem_map.mpr ⟨z,hz,?_⟩
    have fixed : fold w = w := by
      rw [fold_formula, Int.natAbs_of_nonneg hx, Int.natAbs_of_nonneg (Int.le_trans hx hy)]
      simp [Int.min_eq_left hy, Int.max_eq_right hy]
    have tmp : fold (a ⋆ z) = fold (a ⋆ t) := by
      rw [eq, ← assoc, same _ _ hu]
    refine tmp.trans ?_
    rcases he with h1 | h1
    · rw [← h1, fixed]
    · rw [← h1, show fold (conj w) = fold w by simp [fold_formula, conj], fixed]

theorem number (a : Point) (as : List Point) :
    (places a as).length = 2^as.length := by
  rw [places, List.length_map]
  induction as with
  | nil => rfl
  | cons z zs ih =>
    have twice (l : List Point) :
        (l.flatMap fun b => [z ⋆ b, conj z ⋆ b]).length = l.length * 2 := by
      induction l <;> simp_all only [List.flatMap_nil, List.length_nil, Nat.zero_mul,
        List.flatMap_cons, List.length_append, List.length_cons] <;> omega
    rw [List.length_cons, Nat.pow_succ, products, twice, ih]

/-- One inert prime occurring to the first power excludes every
    possible lattice site, even on an axis. -/
theorem none {p n : Nat} (hp : IsPrime p) (inert : p % 4 = 3)
    (one : p ∣ n) (once : ¬ (p*p) ∣ n) (z : Point) : normSq z ≠ n := by
  intro h
  have hd : (p : Int) ∣ normSq z := by rw [h, Int.ofNat_dvd]; exact one
  obtain ⟨⟨x,hx⟩,⟨y,hy⟩⟩ := (Sieve.inert_rule hp inert z.1 z.2).mp hd
  apply once
  rw [← Int.ofNat_dvd, Int.natCast_mul, ← h]
  exact ⟨x^2+y^2, by rw [normSq, hx, hy]; grind⟩

end TileOp.Landings
