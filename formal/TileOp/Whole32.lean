import TileOp.Source32

/-!
# Checking the K = 32 component in one disk

Start at 1+i, keep every prime in the closed octant out to radius
2,823,061, and count the entire component in one pass. This route to
the answer needs neither an inner boundary nor a negative shell report.

There are two checks on the vertices. The first identifies them by
exact division. The second works even for a superset of the primes,
provided it has the right number of distinct points. The ordinary
prime counts in that comparison are inputs.

We prove implications about the mathematical sieve and weighted graph.
A machine run must still implement them and supply the measurements.
-/

namespace TileOp.Whole32

open Radial OctantCount Overgraph
open Source32.Census (Totals Measures merge empty merge_correct)

abbrev Whole := Disk 7969673409721

variable {p q : Point} {R n d : Nat}

/-! ## Closed integer columns -/

def Window (R : Nat) (p : Point) :=
  0 ≤ p.1 ∧ p.1 ≤ p.2 ∧ normSq p ≤ ((R * R : Nat) : Int)

def stop (R : Nat) := Grid.floorRoot (R * R / 2) + 1

def height (R x : Nat) := Grid.floorRoot (R * R - x * x) - x + 1

/-- Column x runs from x up to its last legal y, both inclusive. -/
theorem column_iff (R x y : Nat) :
    Window R (x, y) ↔ x < stop R ∧ x ≤ y ∧ y < x + height R x := by
  have stop_iff : x < stop R ↔ x*x ≤ R*R / 2 := by
    rw [stop, Nat.lt_succ_iff, Grid.le_floorRoot]
  have high := Grid.le_floorRoot (a := y) (n := R * R - x * x)
  have xx := Grid.le_floorRoot (a := x) (n := R * R - x * x)
  have eq : normSq (x,y) = ((x*x + y*y : Nat) : Int) := by
    simp [normSq, Int.pow_succ]
  rw [Window, eq, stop_iff, height]
  simp only [Int.ofNat_le]
  constructor
  · rintro ⟨_, xy, low⟩
    have := Nat.mul_le_mul xy xy
    omega
  · omega

theorem last_column : stop 2823061 = 1996206 := by
  have root : Grid.floorRoot (2823061 * 2823061 / 2) = 1996205 :=
    Annulus.margin_eq (by decide) (by decide)
  rw [stop, root]

theorem in_range (w : Window R p) : p.1.toNat ≤ p.2.toNat ∧ p.2.toNat ≤ R := by
  have cap := w.2.2
  have x0 := w.1
  have xy := w.2.1
  refine ⟨by omega, ?_⟩
  apply Nat.le_of_not_gt
  intro outside
  have large := sq_strict (Int.natCast_nonneg R) (show (R : Int) < p.2 by omega)
  have sq : (R : Int)^2 = ((R * R : Nat) : Int) := by simp [Int.pow_succ]
  have := sq_nonneg p.1
  unfold normSq at cap
  omega

/-! ## Bounds for the integer totals

Use the entire enclosing rectangle. This also covers a strip before
it has rejected any composite points. The optional checksum computed
modulo 2⁶⁴ is separate from the exact sums bounded here.
-/

private theorem subset_size {xs ys : List Nat} (nd : xs.Nodup) (sub : xs ⊆ ys) :
    xs.length ≤ ys.length := by
  induction xs generalizing ys with
  | nil => simp
  | cons x xs ih =>
    obtain ⟨absent, tail⟩ := List.nodup_cons.mp nd
    have hit := sub List.mem_cons_self
    have rest : xs ⊆ ys.erase x := by
      intro y hy
      have ne : y ≠ x := fun eq => absent (eq ▸ hy)
      exact (List.mem_erase_of_ne ne).mpr (sub (List.mem_cons_of_mem _ hy))
    have := ih tail rest
    rw [List.length_erase_of_mem hit] at this
    have : 0 < ys.length := List.length_pos_of_mem hit
    rw [List.length_cons]
    omega

private theorem rectangle {p : Point} (hp : Window 2823061 p) :
    p.1.toNat < 1996206 ∧ p.2.toNat ≤ 2823061 := by
  have pair : Window 2823061 (p.1.toNat, p.2.toNat) := by
    rw [Int.toNat_of_nonneg hp.1, Int.toNat_of_nonneg (Int.le_trans hp.1 hp.2.1)]
    exact hp
  have col := ((column_iff _ _ _).mp pair).1
  rw [last_column] at col
  exact ⟨col, (in_range hp).2⟩

theorem site_bound {xs : List Point} (nd : xs.Nodup)
    (inside : ∀ p ∈ xs, Window 2823061 p) : xs.length ≤ 5635413302772 := by
  let code := fun p : Point => p.1.toNat * 2823062 + p.2.toNat
  have unique : (xs.map code).Nodup := by
    rw [List.Nodup, List.pairwise_map]
    apply List.Pairwise.imp_of_mem _ nd
    intro p q hp hq ne eq
    have a := inside p hp
    have b := inside q hq
    have := (rectangle a).2
    have := (rectangle b).2
    have := a.1
    have := a.2.1
    have := b.1
    have := b.2.1
    unfold code at eq
    exact ne (Prod.ext (by omega) (by omega))
  have sub : xs.map code ⊆ List.range 5635413302772 := by
    intro i hi
    obtain ⟨p, hp, rfl⟩ := List.mem_map.mp hi
    have := rectangle (inside p hp)
    unfold code
    exact List.mem_range.mpr (by omega)
  simpa only [List.length_map, List.length_range] using subset_size unique sub

private theorem sum_bound (xs : List Point) (f : Point → Nat) (n : Nat)
    (le : ∀ p ∈ xs, f p ≤ n) : (xs.map f).sum ≤ xs.length * n := by
  induction xs with
  | nil => simp
  | cons p xs ih =>
    have := le p List.mem_cons_self
    have := ih fun q h => le q (List.mem_cons_of_mem _ h)
    rw [List.map_cons, List.sum_cons, List.length_cons, Nat.succ_mul]
    omega

/-- Even allowing 256 strips, the partition numerator and coordinate
    sums fit in 64 bits. The full sum of squared norms uses at most
    86 of the 128 bits provided for it. -/
theorem ranges {xs : List Point} (nd : xs.Nodup)
    (inside : ∀ p ∈ xs, Window 2823061 p) :
    xs.length * 256 + 255 < 2^64 ∧
    (xs.map fun p => p.1.toNat).sum < 2^64 ∧
    (xs.map fun p => p.2.toNat).sum < 2^64 ∧
    (xs.map fun p => (normSq p).toNat).sum < 2^86 := by
  have := site_bound nd inside
  have := sum_bound xs (fun p => p.1.toNat) 2823061 fun p h =>
    Nat.le_trans (in_range (inside p h)).1 (in_range (inside p h)).2
  have := sum_bound xs (fun p => p.2.toNat) 2823061 fun p h => (in_range (inside p h)).2
  have := sum_bound xs (fun p => (normSq p).toNat) 7969673409721 fun p h => by
    have := (inside p h).2.2
    change (normSq p).toNat ≤ 7969673409721
    omega
  omega

/-! ## The ordinary factor table

At n the earlier sweeps have already marked the multiples of each
previous prime d, starting at d². If no sweep hit n, write n itself.
If one did, keep the factor that marked it.
-/

structure Table (R : Nat) (f : Nat → Nat) : Prop where
  unmarked : ∀ n, 2 ≤ n → n ≤ R →
    (f n = n ↔ ∀ d, 2 ≤ d → d*d ≤ n → f d = d → ¬ d ∣ n)
  marked : ∀ n, 2 ≤ n → n ≤ R → f n ≠ n →
    2 ≤ f n ∧ f n * f n ≤ n ∧ f (f n) = f n ∧ f n ∣ n

private theorem prime_factor {m : Nat} (lo : 2 ≤ m) : ∃ d, IsPrime d ∧ d ∣ m := by
  induction m using Nat.strongRecOn with
  | ind m ih =>
    apply Classical.byContradiction
    intro none
    refine none ⟨m, prime_by_divisors lo ?_, Nat.dvd_refl _⟩
    intro d div
    have := Nat.pos_of_dvd_of_pos div (by omega)
    by_cases one : d.val = 1
    · exact one
    obtain ⟨p, prime, dv⟩ := ih d.val d.isLt (by omega)
    exact False.elim (none ⟨p, prime, Nat.dvd_trans dv div⟩)

private theorem prime_iff_clear (lo : 2 ≤ n) :
    IsPrime n ↔ ∀ d, IsPrime d → d*d ≤ n → ¬ d ∣ n := by
  constructor
  · intro prime d pd small dv
    have := pd.1
    have := Nat.mul_le_mul_right d pd.1
    have := prime.2 d dv
    omega
  · intro clear
    apply (trial_iff n).mp
    refine ⟨lo, ?_⟩
    intro d hd div
    obtain ⟨q, pq, dq⟩ := prime_factor hd
    have := Nat.le_of_dvd (by omega) dq
    exact clear q pq (Grid.le_floorRoot.mp (by omega)) (Nat.dvd_trans dq div)

variable {f root : Nat → Nat}

theorem Table.lookup (table : Table R f) (lo : 2 ≤ n) (hi : n ≤ R) :
    f n = n ↔ IsPrime n := by
  induction n using Nat.strongRecOn with
  | ind n ih =>
    rw [table.unmarked n lo hi, prime_iff_clear lo]
    have earlier {d : Nat} (hd : 2 ≤ d) (small : d*d ≤ n) : f d = d ↔ IsPrime d := by
      have := Nat.mul_le_mul_right d hd
      exact ih d (by omega) hd (by omega)
    exact ⟨fun h d pd sm => h d pd.1 sm ((earlier pd.1 sm).mpr pd),
      fun h d hd sm eq => h d ((earlier hd sm).mp eq) sm⟩

theorem Table.divisor (table : Table R f) (lo : 2 ≤ n) (hi : n ≤ R) :
    IsPrime (f n) ∧ f n ∣ n := by
  by_cases same : f n = n
  · rw [same]
    exact ⟨(table.lookup lo hi).mp same, Nat.dvd_refl _⟩
  obtain ⟨large, _, prime, dv⟩ := table.marked n lo hi same
  have := Nat.le_of_dvd (by omega) dv
  exact ⟨(table.lookup large (by omega)).mp prime, dv⟩

/-- The inert-prime loop divides out all copies of f m before
    asking the factor table about the remaining cofactor. -/
inductive Factors (f : Nat → Nat) : Nat → List Nat → Prop
  | done : Factors f 1 []
  | step {m q e : Nat} {ds : List Nat} : 2 ≤ m → m = f m ^ (e+1) * q → ¬ f m ∣ q →
      Factors f q ds → Factors f m (f m :: ds)

private theorem divides_product {a b : Nat} (prime : IsPrime d) :
    d ∣ a * b ↔ d ∣ a ∨ d ∣ b := by
  rw [← Int.ofNat_dvd, Int.natCast_mul, Sieve.prime_dvd_mul prime, Int.ofNat_dvd, Int.ofNat_dvd]

private theorem divides_power {q e : Nat} (pd : IsPrime d) (pq : IsPrime q) :
    d ∣ q ^ (e+1) ↔ d = q := by
  have once : d ∣ q ↔ d = q :=
    ⟨fun h => (pq.2 d h).resolve_left (by have := pd.1; omega), fun h => h ▸ Nat.dvd_refl _⟩
  induction e with
  | zero => simpa using once
  | succ e ih =>
    rw [Nat.pow_succ, divides_product pd]
    exact (or_congr ih once).trans (by simp)

theorem Factors.exact {ds : List Nat} (trace : Factors f n ds) (table : Table R f)
    (hi : n ≤ R) : ds.Nodup ∧ ∀ d, d ∈ ds ↔ IsPrime d ∧ d ∣ n := by
  induction trace with
  | done =>
    refine ⟨by simp, fun d => ?_⟩
    simp only [List.not_mem_nil, false_iff]
    rintro ⟨pd, dv⟩
    have := pd.1
    have := Nat.eq_one_of_dvd_one dv
    omega
  | @step m q e ds lo split removed _ ih =>
    have dv : q ∣ m := by rw [split]; exact Nat.dvd_mul_left _ _
    have prime := (table.divisor lo hi).1
    obtain ⟨nd, mem⟩ := ih (Nat.le_trans (Nat.le_of_dvd (by omega) dv) hi)
    refine ⟨List.nodup_cons.mpr ⟨fun h => removed ((mem _).mp h).2, nd⟩, ?_⟩
    intro d
    rw [List.mem_cons, mem]
    constructor
    · rintro (rfl | ⟨pd, div⟩)
      · exact table.divisor lo hi
      · exact ⟨pd, Nat.dvd_trans div dv⟩
    · rintro ⟨pd, divides⟩
      rw [split, divides_product pd, divides_power pd prime] at divides
      exact divides.imp_right (fun h => ⟨pd, h⟩)

/-! ## Above the factor table

For the stride-two positions in each column, `Overgraph.odd_iff`
describes the opposite-parity list and `Overgraph.strike_iff` describes
the exact offsets in a residue class. Here we identify which residue
classes must be removed.
-/

/-- A root can be found in any way. Check the last multiplication. -/
def Roots (R : Nat) (root : Nat → Nat) : Prop :=
  ∀ d, IsPrime d → d ≤ R → d % 4 = 1 → root d * root d % d = d - 1

private theorem valid_root (roots : Roots R root) (pd : IsPrime d)
    (le : d ≤ R) (one : d % 4 = 1) : (d : Int) ∣ (root d : Int)^2 + 1 := by
  have dv : d ∣ root d * root d + 1 := by
    apply Nat.dvd_of_mod_eq_zero
    rw [← Nat.mod_add_mod, roots d pd le one, Nat.sub_add_cancel (by have := pd.1; omega),
      Nat.mod_self]
  rw [← Int.ofNat_dvd, Int.natCast_add, Int.natCast_mul, Int.natCast_one] at dv
  simpa [Int.pow_succ] using dv

/-- In this range every struck prime divisor is proper. Conversely,
    a composite has a prime divisor at most R. Parity handles 2 and
    the two residue rules handle every odd prime through R. -/
theorem masks_exact (roots : Roots R root) (radius : 2 ≤ R)
    (lo : R < (normSq p).toNat) (hi : (normSq p).toNat ≤ R * R) :
    (p.1 % 2 ≠ p.2 % 2 ∧ Masks (fun d => root d) R R p) ↔
      IsPrime (normSq p).toNat := by
  have exactMask := masks_iff (root := fun d => root d) (r := R) (limit := R) (u := p)
    (fun d h => valid_root roots h.1 (Nat.le_trans h.2.2 (Nat.min_le_left _ _)))
  have even : 2 ∣ (normSq p).toNat ↔ p.1 % 2 = p.2 % 2 := by
    rw [← Int.ofNat_dvd, Int.toNat_of_nonneg (normSq_nonneg p)]
    exact Sieve.parity_rule _ _
  have sq : ((R : Int)^2).toNat = R * R := by
    rw [show (R : Int)^2 = ((R * R : Nat) : Int) by simp [Int.pow_succ]]
    omega
  have larger := Nat.mul_le_mul_right R radius
  rw [exactMask, ne_eq, ← even]
  constructor
  · rintro ⟨odd, clear⟩
    apply (prime_iff_clear (by omega)).mpr
    intro d pd small div
    have le := Grid.le_of_square_le (Nat.le_trans small hi)
    have parity : d % 2 = 1 := by
      by_cases yes : d % 2 = 1
      · exact yes
      · exact False.elim (odd (Nat.dvd_trans (Nat.dvd_of_mod_eq_zero (by omega)) div))
    exact clear d ⟨pd, parity, by rw [sq]; omega⟩ div
  · intro prime
    constructor
    · intro div
      have := prime.2 2 div
      omega
    · rintro d ⟨pd, _, le⟩ div
      have := pd.1
      have := prime.2 d div
      omega

/-- The three branches of the column sieve. The point (1,1) is
    tested in the small disk, before the parity restriction. -/
def Keep (R : Nat) (f root : Nat → Nat) (p : Point) : Prop :=
  if p.1 = 0 then
    p.2.toNat % 4 = 3 ∧ f p.2.toNat = p.2.toNat
  else if (normSq p).toNat ≤ R then
    f (normSq p).toNat = (normSq p).toNat
  else
    p.1 % 2 ≠ p.2 % 2 ∧ Masks (fun d => root d) R R p

theorem keep_iff (radius : 2 ≤ R) (table : Table R f) (roots : Roots R root)
    (w : Window R p) : Keep R f root p ↔ GPrime p := by
  have x0 := w.1
  have xy := w.2.1
  unfold Keep
  split
  next axis =>
    have abs : p.2.toNat = p.2.natAbs := by omega
    constructor
    · rintro ⟨three, eq⟩
      have prime := (table.lookup (by omega) (in_range w).2).mp eq
      exact .inr (.inl ⟨axis, abs ▸ prime, abs ▸ three⟩)
    · rintro (⟨ne, _⟩ | ⟨_, prime, three⟩ | ⟨_, _, three⟩)
      · contradiction
      · rw [← abs] at prime three
        exact ⟨three, (table.lookup prime.1 (in_range w).2).mpr prime⟩
      · rw [axis] at three
        contradiction
  next off =>
    have pos : p.2 ≠ 0 := by omega
    have small : 2 ≤ (normSq p).toNat := by
      have := sq_mono (by decide : (0 : Int) ≤ 1) (show 1 ≤ p.1 by omega)
      have := sq_mono (by decide : (0 : Int) ≤ 1) (show 1 ≤ p.2 by omega)
      unfold normSq
      omega
    have prime : GPrime p ↔ IsPrime (normSq p).toNat := by simp [GPrime, Gaussian, off, pos]
    rw [prime]
    split
    · exact table.lookup small (by assumption)
    · exact masks_exact roots radius (by omega) (by have := w.2.2; omega)

def Output (R : Nat) (f root : Nat → Nat) (p : Point) := Window R p ∧ Keep R f root p

theorem sieve (radius : 2 ≤ R) (table : Table R f) (roots : Roots R root) :
    Output R f root = Disk (R * R) := by
  funext p
  apply propext
  constructor
  · rintro ⟨w, kept⟩
    exact ⟨⟨(keep_iff radius table roots w).mp kept, w.1, w.2.1⟩, w.2.2⟩
  · rintro ⟨⟨prime, x0, xy⟩, hi⟩
    have w : Window R p := ⟨x0, xy, hi⟩
    exact ⟨w, (keep_iff radius table roots w).mpr prime⟩

/-! ## The independent population check -/

variable {V : Point → Prop}

/-- A list of candidates can contain no extra point if it contains
    all of a counted set and the two totals agree. -/
theorem exact_of_count {P : Point → Prop} (cover : ∀ p, P p → V p)
    (actual : Counts P n) (candidates : Counts V n) : V = P := by
  classical
  obtain ⟨xs, nd, mem, len⟩ := candidates
  have filtered : (xs.filter fun p => decide (P p)).length = xs.length := by
    rw [len]
    apply actual.length (List.Pairwise.filter _ nd)
    intro p
    rw [List.mem_filter, mem, decide_eq_true_eq]
    exact ⟨And.right, fun hp => ⟨cover p hp, hp⟩⟩
  have all := List.length_filter_eq_length_iff.mp filtered
  funext p
  exact propext ⟨fun h => of_decide_eq_true (all _ ((mem _).mpr h)), cover p⟩

theorem population (top : pi 1 7969673409721 = 138994558173)
    (axis : pi 3 2823061 = 102566) : Counts Whole 138994660740 :=
  Replay32.upper_count top axis ▸ disk_count 7969673409721

theorem exact_of_population (top : pi 1 7969673409721 = 138994558173)
    (axis : pi 3 2823061 = 102566) (cover : ∀ p, Whole p → V p)
    (candidates : Counts V 138994660740) : V = Whole :=
  exact_of_count cover (population top axis) candidates

/-! ## Sum of squared norms

Counting the vertices gives every point weight one. Keep the same
bijection but give each point weight x² + y². An off-axis prime of
odd norm contributes one ordinary prime. An axis prime contributes
the square of its ordinary prime coordinate.
-/

private theorem sum_append (xs ys : List Nat) : (xs ++ ys).sum = xs.sum + ys.sum := by
  induction xs with
  | nil => simp
  | cons x xs ih => simp [ih, Nat.add_assoc]

private theorem sum_perm {xs ys : List Nat} (perm : xs.Perm ys) : xs.sum = ys.sum := by
  induction perm with
  | nil => rfl
  | cons _ _ ih => simp [ih]
  | swap => simp only [List.sum_cons]; omega
  | trans _ _ ih₁ ih₂ => exact ih₁.trans ih₂

private theorem same_sum {xs ys : List Nat} (x : xs.Nodup) (y : ys.Nodup)
    (same : ∀ n, n ∈ xs ↔ n ∈ ys) : xs.sum = ys.sum := by
  induction xs generalizing ys with
  | nil =>
    cases ys with
    | nil => rfl
    | cons n ys => have := same n; simp at this
  | cons n xs ih =>
    have here := (same n).mp List.mem_cons_self
    obtain ⟨absent, nd⟩ := List.nodup_cons.mp x
    rw [sum_perm (List.perm_cons_erase here), List.sum_cons, List.sum_cons]
    apply congrArg (n + ·)
    apply ih nd (y.erase _)
    intro m
    rw [y.mem_erase_iff, ← same, List.mem_cons]
    by_cases eq : m = n
    · subst m
      simp [absent]
    · simp [eq]

theorem sum_of_disk {xs : List Point} (nd : xs.Nodup) (all : ∀ p, p ∈ xs ↔ Disk n p) :
    (xs.map fun p => (normSq p).toNat).sum = (norms n).sum := by
  have unique : (xs.map fun p => (normSq p).toNat).Nodup := by
    rw [List.Nodup, List.pairwise_map]
    apply List.Pairwise.imp_of_mem _ nd
    intro p q hp hq ne equal
    have := normSq_nonneg p
    have := normSq_nonneg q
    exact ne (norm_unique ((all p).mp hp).1 ((all q).mp hq).1 (by omega))
  apply same_sum unique (norms_nodup n)
  intro m
  rw [List.mem_map, mem_norms]
  constructor
  · rintro ⟨p, h, rfl⟩
    obtain ⟨hp, hi⟩ := (all p).mp h
    exact ⟨by omega, p, hp, (Int.toNat_of_nonneg (normSq_nonneg p)).symm⟩
  · rintro ⟨lo, p, hp, eq⟩
    exact ⟨p, (all p).mpr ⟨hp, by omega⟩, by omega⟩

/-- Any complete, duplicate-free enumeration of a closed disk obeys
    this identity. The independent arithmetic need only evaluate the
    two sums on the right. -/
theorem norm_sum {xs : List Point} (radius : 2 ≤ R) (nd : xs.Nodup)
    (all : ∀ p, p ∈ xs ↔ Disk (R * R) p) :
    (xs.map fun p => (normSq p).toNat).sum =
      2 + ((progression 3 R).map fun d => d * d).sum + (progression 1 (R * R)).sum := by
  have root : Grid.floorRoot (R * R) = R :=
    Nat.le_antisymm (Grid.le_of_square_le (Grid.floorRoot_spec _).1)
      (Grid.le_floorRoot.mpr (Nat.le_refl _))
  have lo : 2 ≤ R * R := by have := Nat.mul_le_mul radius radius; omega
  rw [sum_of_disk nd all]
  change (((if 2 ≤ R * R then [2] else []) ++ progression 1 (R * R)) ++
    ((progression 3 (Grid.floorRoot (R * R))).map fun d => d * d)).sum = _
  rw [root, if_pos lo, sum_append, sum_append, List.sum_cons, List.sum_nil]
  omega

/-- Numerical comparison for the full radius, conditional on two
    ordinary-prime sums. The first is the axis contribution. -/
theorem checksum {xs : List Point}
    (axis : ((progression 3 2823061).map fun d => d * d).sum = 258648791262404182)
    (split : (progression 1 7969673409721).sum = 543839588600290423970229)
    (nd : xs.Nodup) (all : ∀ p, p ∈ xs ↔ Whole p) :
    (xs.map fun p => (normSq p).toNat).sum = 543839847249081686374413 := by
  have h := norm_sum (R := 2823061) (by decide) nd all
  rw [show (2823061 : Nat) * 2823061 = 7969673409721 by decide, axis, split] at h
  exact h

private theorem filter_sum (xs : List Point) (keep : Point → Bool)
    (pos : ∀ p ∈ xs, 0 < normSq p) :
    let full := (xs.map fun p => (normSq p).toNat).sum
    let part := ((xs.filter keep).map fun p => (normSq p).toNat).sum
    part ≤ full ∧ (part = full → ∀ p ∈ xs, keep p = true) := by
  induction xs with
  | nil => simp
  | cons x xs ih =>
    obtain ⟨le, eq⟩ := ih fun p h => pos p (List.mem_cons_of_mem _ h)
    have positive := pos x List.mem_cons_self
    dsimp only
    cases test : keep x with
    | false =>
      simp only [List.filter_cons, test, Bool.false_eq_true, ↓reduceIte, List.map_cons,
        List.sum_cons]
      exact ⟨by omega, fun same => by omega⟩
    | true =>
      simp only [List.filter_cons, test, ↓reduceIte, List.map_cons, List.sum_cons]
      refine ⟨by omega, ?_⟩
      intro same p h
      rcases List.mem_cons.mp h with rfl | mem
      · exact test
      · exact eq (by omega) p mem

/-- Matching the independent sum would also rule out every extra
    candidate, provided none can be zero and no prime was omitted. -/
theorem exact_of_checksum {xs : List Point}
    (axis : ((progression 3 2823061).map fun d => d * d).sum = 258648791262404182)
    (split : (progression 1 7969673409721).sum = 543839588600290423970229)
    (nd : xs.Nodup) (pos : ∀ p ∈ xs, 0 < normSq p) (cover : ∀ p, Whole p → p ∈ xs)
    (observed : (xs.map fun p => (normSq p).toNat).sum = 543839847249081686374413) :
    ∀ p, p ∈ xs ↔ Whole p := by
  classical
  let keep := fun p => decide (Whole p)
  have mem : ∀ p, p ∈ xs.filter keep ↔ Whole p := by
    intro p
    rw [List.mem_filter, show keep p = true ↔ Whole p by simp [keep]]
    exact ⟨And.right, fun h => ⟨cover p h, h⟩⟩
  have sum := checksum axis split (nd.sublist List.filter_sublist) mem
  have full := (filter_sum xs keep pos).2 (sum.trans observed.symm)
  exact fun p => ⟨fun h => of_decide_eq_true (full p h), cover p⟩

/-! ## Which component starts at zero?

The auxiliary origin is excluded from both population counts. Its
six possible first landings are all in the component of 1+i. A single
seed therefore suffices, including for paths which return to zero.
-/

def near : List Point := [(0,3), (1,1), (1,2), (1,4), (2,3), (2,5)]

theorem near_iff (p : Point) : Disk 32 p ↔ p ∈ near := by
  have six : Counts (Disk 32) 6 := by
    have h : G 32 = 6 := by
      have root : Grid.floorRoot 32 = 5 := Annulus.margin_eq (by decide) (by decide)
      rw [G, root]
      decide +kernel
    exact h ▸ disk_count 32
  have counted : Counts (fun p => p ∈ near) 6 := ⟨near, by decide, fun _ => Iff.rfl, rfl⟩
  have keep : ∀ p ∈ near, Disk 32 p := by
    letI := Annulus.trialPrime
    unfold Disk Oct GPrime Gaussian
    decide
  rw [exact_of_count keep counted six]

def nearBit (p : Point) : Nat := 1 <<< (6*p.1.toNat + p.2.toNat)

theorem near_mask :
    nearBit (1,1) = 128 ∧ (near.map nearBit).Nodup ∧
    (∀ p ∈ near, 6*p.1.toNat + p.2.toNat < 32) ∧
    near.foldr (fun p bits => nearBit p ||| bits) 0 = 165256 := by decide

theorem seed : Whole (1,1) :=
  ⟨⟨prime_one_add_i, by decide⟩, by decide⟩

theorem direct (h : Disk 32 p) : SeedReach Whole 32 p := by
  by_cases same : p = (1,1)
  · rw [same]
    exact .refl
  have short : ∀ q ∈ near, distSq (1,1) q ≤ 32 := by decide
  exact Reach.single ⟨seed, ⟨h.1, by have := h.2; omega⟩, Ne.symm same,
    short p ((near_iff p).mp h)⟩

theorem in_disk (path : SeedReach Whole 32 p) : Whole p := by
  cases path with
  | refl => exact seed
  | step _ e => exact e.2.1

/-- The first squared norm in the outer collar. -/
theorem trigger :
    7969673409721 + 32 - Grid.floorRoot (128 * 7969673409721) = 7969641470464 := by
  have root : Grid.floorRoot (128 * 7969673409721) = 31939289 :=
    Annulus.margin_eq (by decide) (by decide)
  rw [root]

def Clear := ∀ p, SeedReach Whole 32 p → normSq p < 7969641470464

/-- Induct on a path in the infinite octant. Before its first exit
    from the disk the previous point would have to reach the collar. -/
theorem confined (clear : Clear) (path : SeedReach (Oct GPrime) 32 p) :
    SeedReach Whole 32 p := by
  induction path with
  | refl => exact .refl
  | @step x y _ edge ih =>
    have before : ¬ SqrtSumLE (2823061^2) (normSq x) 32 :=
      fun hit => Int.not_le.mpr (clear _ ih) ((Replay32.outer_iff (normSq_nonneg _)).mp hit)
    have low := landing_before_outer before edge.2.2.2
    exact ih.step ⟨in_disk ih, ⟨edge.2.1, by omega⟩, edge.2.2⟩

/-- Exact comparison point by point, in any orientation. -/
theorem origin_iff (clear : Clear) (ne : p ≠ (0,0)) :
    OriginReach GPrime 32 p ↔ SeedReach Whole 32 (fold p) := by
  rw [origin_iff_octant_seed (by decide) ne]
  exact ⟨confined clear, fun path => path.mono fun _ _ e => ⟨e.1.1, e.2.1.1, e.2.2⟩⟩

theorem component (clear : Clear) : SeedReach Whole 32 = Source32.Component := by
  funext p
  apply propext
  constructor
  · intro path
    refine ⟨(in_disk path).1, origin_of_seed (by decide) ?_⟩
    exact path.mono fun _ _ e => ⟨e.1.1.1, e.2.1.1.1, e.2.2⟩
  · rintro ⟨hp, path⟩
    have same : fold p = p := norm_unique ⟨(gprime_fold _).mpr hp.1, fold_octant p⟩ hp
      (normSq_fold p)
    exact same ▸ (origin_iff clear (prime_nonzero hp.1)).mp path

/-! ## Five columns suffice on each side of a seam

We reuse the slab construction for arbitrary disjoint strips. It
allows a margin of six, which we tighten to five here. Only edges
whose endpoints actually lie in different strips need to be joined.
-/

theorem jump (p q : Point) :
    let dx := (p.1 - q.1).natAbs
    let dy := (p.2 - q.2).natAbs
    distSq p q ≤ 32 ↔ dx ≤ 5 ∧ dy ≤ Grid.floorRoot (32 - dx*dx) := by
  let x := (p.1 - q.1).natAbs
  let y := (p.2 - q.2).natAbs
  have eq : distSq p q = ((x*x+y*y : Nat) : Int) := by
    unfold distSq x y
    rw [Int.natCast_add, Int.natAbs_mul_self, Int.natAbs_mul_self]
    grind
  change distSq p q ≤ 32 ↔ x ≤ 5 ∧ y ≤ Grid.floorRoot (32-x*x)
  rw [eq, Grid.le_floorRoot]
  constructor
  · intro e
    have dx : x ≤ 5 := by
      apply Nat.le_of_not_gt
      intro bad
      have := Nat.mul_le_mul (show 6 ≤ x by omega) bad
      omega
    exact ⟨dx, by omega⟩
  · rintro ⟨dx, dy⟩
    have := Nat.mul_le_mul dx dx
    omega

variable (s : Slabs V 32)

def Across (p q : Point) : Prop :=
  Edge V 32 p q ∧ s.index q = s.index p + 1 ∧
    s.start (s.index q) - 5 ≤ p.1 ∧ q.1 < s.start (s.index q) + 5

theorem across_iff : Across s p q ↔ s.Right p q := by
  constructor
  · rintro ⟨e, next, a, b⟩
    rw [next] at a
    exact ⟨e, next, by omega, by omega⟩
  · rintro ⟨e, next, _, _⟩
    have jumpBound := ((jump p q).mp e.2.2.2).1
    have left := (s.contains p e.1).2
    have right := (s.contains q e.2.1).1
    rw [← next] at left
    exact ⟨e, next, by omega, by omega⟩

theorem seam (e : Edge V 32 p q) :
    s.Within p q ∨ Across s p q ∨ Across s q p := by
  rw [across_iff, across_iff]
  exact s.edge_cases e

private theorem increasing (h : Across s p q) : p.1 < q.1 := by
  have left := (s.contains p h.1.1).2
  have right := (s.contains q h.1.2.1).1
  rw [← h.2.1] at left
  omega

private theorem same_column (e : Edge V 32 p q) (same : p.1 = q.1) : s.Within p q := by
  rcases seam s e with h | h | h
  · exact h
  · have := increasing s h; omega
  · have := increasing s h; omega

/-- In one column only immediate predecessors need to be joined.
    A longer vertical edge can still be counted for diagnostics. -/
def Consecutive (p q : Point) : Prop :=
  ¬ ∃ z, V z ∧ z.1 = p.1 ∧ min p.2 q.2 < z.2 ∧ z.2 < max p.2 q.2

def RunEdge (p q : Point) : Prop :=
  s.Within p q ∧ (p.1 ≠ q.1 ∨ Consecutive (V := V) p q)

private theorem vertical_edge {u v : Point} (a : V u) (b : V v)
    (same : u.1 = v.1) (positive : 0 < (u.2 - v.2).natAbs)
    (short : (u.2 - v.2).natAbs ≤ 5) : s.Within u v := by
  apply same_column s _ same
  refine ⟨a, b, ?_, (jump _ _).mpr ?_⟩
  · rintro rfl
    omega
  · rw [same, Int.sub_self, Grid.le_floorRoot]
    have := Nat.mul_le_mul short short
    simp
    omega

theorem run_edge (e : s.Within p q) : Reach (RunEdge s) p q := by
  generalize h : (p.2 - q.2).natAbs = n
  induction n using Nat.strongRecOn generalizing p q with
  | ind n ih =>
    by_cases same : p.1 = q.1
    case neg => exact Reach.single ⟨e, .inl same⟩
    by_cases gap : Consecutive (V := V) p q
    · exact Reach.single ⟨e, .inr gap⟩
    obtain ⟨z, valid, col, low, hi⟩ := Classical.byContradiction gap
    have short := (bounds_of_distSq (C := 5) (by decide) (by decide) e.1.2.2.2).2
    have a := vertical_edge s e.1.1 valid col.symm (by omega) (by omega)
    have b := vertical_edge s valid e.1.2.1 (col.trans same) (by omega) (by omega)
    exact (ih _ (by omega) a rfl).trans (ih _ (by omega) b rfl)

theorem run_iff : Reach (RunEdge s) p q ↔ Reach s.Within p q := by
  refine ⟨fun path => path.mono fun _ _ e => e.1, ?_⟩
  intro path
  induction path with
  | refl => exact .refl
  | step _ e ih => exact ih.trans (run_edge s e)

def Segment (a b : Int) (p : Point) : Prop := V p ∧ a ≤ p.1 ∧ p.1 < b

/-- The sweep may forget a component when it touches neither open
    face. At an exterior cut one can extend the interval by five
    empty columns. The statement also applies during a strip scan. -/
theorem retire {a b : Int}
    (closed : ∀ z, Reach (Edge (Segment (V := V) a b) 32) p z →
      a + 5 ≤ z.1 ∧ z.1 + 5 < b) :
    Reach (Edge (Segment (V := V) a b) 32) p q ↔ Reach (Edge V 32) p q := by
  refine ⟨fun path => path.mono fun _ _ e => ⟨e.1.1, e.2.1.1, e.2.2⟩, ?_⟩
  intro path
  induction path with
  | refl => exact .refl
  | step _ e ih =>
    have := closed _ ih
    have := ((jump _ _).mp e.2.2.2).1
    exact ih.step ⟨⟨e.1, by omega, by omega⟩, ⟨e.2.1, by omega, by omega⟩, e.2.2⟩

/-! ## Weighted strip components

Label each component inside its strip, and include the strip in the
label. Across a seam the only permitted links come from actual jumps.
This lets us pass from points to labels and back in both directions.
-/

variable {α : Type} (key : Point → α)

def Labels : Prop :=
  ∀ p q, V p → V q → (Reach (RunEdge s) p q ↔ key p = key q)

def Link (u v : α) : Prop :=
  ∃ p q, key p = u ∧ key q = v ∧ (Across s p q ∨ Across s q p)

theorem key_iff (labels : Labels s key) (start : V (1,1)) :
    SeedReach V 32 p ↔ V p ∧ Reach (Link s key) (key (1,1)) (key p) := by
  have exactKey : s.Exact key := by
    intro a b ha hb
    rw [← run_iff]
    exact labels a b ha hb
  have eq : Link s key = s.Join key := by
    funext a b
    simp only [Link, Slabs.Join, across_iff]
  rw [eq]
  constructor
  · intro path
    refine ⟨?_, s.project (s.merges exactKey) path⟩
    cases path with
    | refl => exact start
    | step _ e => exact e.2.1
  · exact fun ⟨hp, path⟩ => s.lift exactKey start hp path

def Group (V : Point → Prop) (a : α) (p : Point) : Prop := V p ∧ key p = a

def combine (weight : α → Totals) (ks : List α) : Totals :=
  ks.foldr (fun k acc => merge (weight k) acc) empty

private theorem selected_sum (weight : α → Totals) (ks : List α) (distinct : ks.Nodup)
    (truth : ∀ k ∈ ks, Measures (Group key V k) (weight k)) :
    Measures (fun p => V p ∧ key p ∈ ks) (combine weight ks) := by
  induction ks with
  | nil =>
    have none : (fun p => V p ∧ key p ∈ ([] : List α)) = fun _ => False := by
      funext p; simp
    rw [none]
    exact ⟨⟨[], by simp, by simp, rfl⟩, fun _ h => h.elim, .inl rfl⟩
  | cons k ks ih =>
    obtain ⟨absent, nd⟩ := List.nodup_cons.mp distinct
    have sets : (fun p => V p ∧ key p ∈ k :: ks) =
        fun p => Group key V k p ∨ (V p ∧ key p ∈ ks) := by
      funext p
      simp only [Group, List.mem_cons, and_or_left]
    rw [sets]
    apply merge_correct _ (truth k List.mem_cons_self)
      (ih nd fun i h => truth i (List.mem_cons_of_mem _ h))
    exact fun p h g => absent (h.2 ▸ g.2)

/-- Truthful local sizes and largest norms reduce by addition and max.
    Each label of the seed component must contribute exactly once.
    The order of the labels is arbitrary. -/
theorem measured (labels : Labels s key) (start : V (1,1))
    (weight : α → Totals) (ks : List α) (distinct : ks.Nodup)
    (selected : ∀ k, k ∈ ks ↔ Reach (Link s key) (key (1,1)) k)
    (truth : ∀ k ∈ ks, Measures (Group key V k) (weight k)) :
    Measures (SeedReach V 32) (combine weight ks) := by
  have same : SeedReach V 32 = fun p => V p ∧ key p ∈ ks := by
    funext p
    rw [selected]
    exact propext (key_iff s key labels start)
  rw [same]
  exact selected_sum key weight ks distinct truth

/-! ## Interpreting a completed measurement -/

variable {v : Totals}

/-- There is no central correction in a whole-disk count. If the
    reported component misses the outer collar, it is complete even
    in the unbounded graph. The maximum is attained in the octant
    and bounds every full-plane path from zero. -/
theorem result (vertices : V = Whole) (summary : Measures (SeedReach V 32) v)
    (below : v.peak < 7969641470464) :
    Counts Source32.Component v.count ∧
      ∃ p, Source32.Component p ∧ normSq p = v.peak ∧
        ∀ q, OriginReach GPrime 32 q → normSq q ≤ normSq p := by
  subst V
  obtain ⟨count, cap, peak⟩ := summary
  have clear : Clear := fun p h => by have := cap p h; omega
  rw [← component clear]
  refine ⟨count, ?_⟩
  rcases peak with empty | ⟨p, hp, high⟩
  · have := cap _ .refl
    have : normSq (1,1) = 2 := by decide
    omega
  refine ⟨p, hp, high, ?_⟩
  intro q hq
  by_cases zero : q = (0,0)
  · rw [zero]
    exact normSq_nonneg p
  rw [← normSq_fold q, high]
  exact cap _ ((origin_iff clear zero).mp hq)

/-- In particular, to check a proposed endpoint, one may supply its
    primality and the match of its squared norm with the measurement. -/
theorem tip (vertices : V = Whole) (summary : Measures (SeedReach V 32) v)
    (below : v.peak < 7969641470464) (prime : GPrime p) (high : normSq p = v.peak) :
    OriginReach GPrime 32 p ∧ ∀ q, OriginReach GPrime 32 q → normSq q ≤ normSq p := by
  obtain ⟨_, z, hz, top, bound⟩ := result vertices summary below
  have same : fold p = z := norm_unique ⟨(gprime_fold _).mpr prime, fold_octant p⟩ hz.1
    (by rw [normSq_fold, high, top])
  exact ⟨origin_unfold (same.symm ▸ hz.2), by rw [high, ← top]; exact bound⟩

/-- One application combining the exact factor-table sieve and strip
    reduction. Every input about the computation is explicit. This
    implication is independent of the two ordinary counts and sums. -/
theorem from_strips (table : Table 2823061 f) (roots : Roots 2823061 root)
    (strips : Slabs (Output 2823061 f root) 32)
    (labels : Labels strips key) (weight : α → Totals)
    (ks : List α) (distinct : ks.Nodup)
    (selected : ∀ k, k ∈ ks ↔ Reach (Link strips key) (key (1,1)) k)
    (truth : ∀ k ∈ ks, Measures (Group key (Output 2823061 f root) k) (weight k))
    (below : (combine weight ks).peak < 7969641470464)
    (prime : GPrime p) (high : normSq p = (combine weight ks).peak) :
    Counts Source32.Component (combine weight ks).count ∧
      OriginReach GPrime 32 p ∧ ∀ q, OriginReach GPrime 32 q → normSq q ≤ normSq p := by
  have vertices : Output 2823061 f root = Whole := sieve (by decide) table roots
  have start : Output 2823061 f root (1,1) := vertices.symm ▸ seed
  have summary := measured strips key labels start weight ks distinct selected truth
  exact ⟨(result vertices summary below).1, tip vertices summary below prime high⟩

end TileOp.Whole32
