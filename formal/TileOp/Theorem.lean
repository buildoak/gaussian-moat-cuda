import TileOp.Barrier
import TileOp.Local
import TileOp.Sieve
import TileOp.Towers

/-!
# The finite TileOp theorem

The data in §§3–4 determine a finite grid of jobs and a family of local
reports. We feed their tile-qualified names and face slots to the frontier.
The answer is compared with the *full* annulus, using the integer criterion
for Gaussian primes in `Radial.GPrime`.

Here arithmetic is exact and the local reports are mathematical objects.
A statement about a recorded run still needs evidence that the execution
gave the indicated result under this contract.
-/

namespace TileOp

/-! ## Relabelling a column scan -/

private theorem crossing_image {X Y : Type} {e : X → X → Prop} {d : Y → Y → Prop}
    {i o : X → Prop} {j u : Y → Prop} (f : X → Y) (onto : ∀ y, ∃ x, f x = y)
    (edge : ∀ a b, e a b ↔ d (f a) (f b))
    (inner : ∀ a, i a ↔ j (f a)) (outer : ∀ a, o a ↔ u (f a)) :
    Crossing e i o ↔ Crossing d j u := by
  constructor
  · rintro ⟨x, y, hx, hy, path⟩
    exact ⟨f x, f y, (inner x).mp hx, (outer y).mp hy,
      path.map f (fun a b h => Reach.single ((edge a b).mp h))⟩
  · have lift {x : X} {b : Y} (path : Reach d (f x) b) :
        ∃ y, f y = b ∧ Reach e x y := by
      induction path with
      | refl => exact ⟨x, rfl, .refl⟩
      | @step a b _ h ih =>
        obtain ⟨z, rfl, prior⟩ := ih
        obtain ⟨y, rfl⟩ := onto b
        exact ⟨y, rfl, prior.step ((edge z y).mpr h)⟩
    rintro ⟨a, b, ha, hb, path⟩
    obtain ⟨x, rfl⟩ := onto a
    obtain ⟨y, rfl, walk⟩ := lift path
    exact ⟨x, y, (inner x).mpr ha, (outer y).mpr hb, walk⟩

/-- A change of names preserving the column, edges and both marks preserves
    the latch at *every* stopping column. Both schedules must independently
    satisfy the interface condition. -/
theorem Frontier.relabel {X Y : Type} {e : X → X → Prop} {d : Y → Y → Prop}
    (s : Schedule e) (t : Schedule d) (i o : X → Prop) (j u : Y → Prop)
    (f : X → Y) (onto : ∀ y, ∃ x, f x = y) (col : ∀ x, s.col x = t.col (f x))
    (edge : ∀ a b, e a b ↔ d (f a) (f b))
    (inner : ∀ a, i a ↔ j (f a)) (outer : ∀ a, o a ↔ u (f a)) (n : Nat) :
    (run s i o n).span ↔ (run t j u n).span := by
  rw [(invariant s i o n).span, (invariant t j u n).span]
  apply crossing_image f onto
  · intro a b
    rw [edges, edges, col a, col b, edge a b]
  · intro a
    rw [seen, seen, col a, inner a]
  · intro a
    rw [seen, seen, col a, outer a]

/-- Restrict the prefix graph to vertices of the consumed columns.
    This form lets a certificate for a positive prefix leave the suffix
    wholly unchecked, even if a later report would overflow. -/
theorem Frontier.prefix_iff {X : Type} {e : X → X → Prop}
    (s : Schedule e) (i o : X → Prop) (n : Nat) :
    (run s i o n).span ↔
    Crossing (fun x y : {x // s.col x < n} => e x.val y.val)
      (fun x => i x.val) (fun x => o x.val) := by
  rw [(invariant s i o n).span]
  constructor
  · rintro ⟨x, y, ⟨hx, hi⟩, ⟨hy, ho⟩, path⟩
    refine ⟨⟨x, hx⟩, ⟨y, hy⟩, hi, ho, ?_⟩
    clear ho
    induction path with
    | refl => exact .refl
    | step _ edge ih => exact (ih edge.1).step edge.2.2
  · rintro ⟨x, y, hi, ho, path⟩
    exact ⟨x.val, y.val, ⟨x.property, hi⟩, ⟨y.property, ho⟩,
      path.map Subtype.val fun a b h => Reach.single ⟨a.property, b.property, h⟩⟩

open Radial

/-- Appendix C.1. Hold the inner radius and jump fixed. A walk reaching
    a farther outer collar must first reach the nearer one. -/
theorem Radial.crossing_narrow {P : Point → Prop} {K ri ro far : Int}
    (hk : 0 ≤ K) (hi : 0 < ri) (hio : ri < ro) (hw : K < (ro - ri) ^ 2)
    (larger : ro ≤ far) (wide : Crosses P K ri far) : Crosses P K ri ro := by
  by_cases yes : Crosses P K ri ro
  · exact yes
  obtain ⟨p, q, hp, hq, walk⟩ := wide
  have start : Inner P K ri ro p := by
    refine ⟨⟨hp.1.1, hp.1.2.1, ?_⟩, hp.2⟩
    apply Int.le_of_not_gt
    intro past
    exact Int.not_le.mpr hw ((sqrtSumLE_radii hk hi hio).mp
      (hp.2.mono (sq_nonneg _) hk (Int.le_of_lt past) (Int.le_refl _) (Int.le_refl _)))
  have keep : Ring P ri ro q ∧ Reach (Edge (Ring P ri ro) K) p q := by
    clear hq
    induction walk with
    | refl => exact ⟨start.1, .refl⟩
    | @step u v _ step ih =>
      have before : ¬ SqrtSumLE (ro ^ 2) (normSq u) K :=
        fun hit => yes ⟨p, u, start, ⟨ih.1, hit⟩, ih.2⟩
      have hv : Ring P ri ro v := ⟨step.2.1.1, step.2.1.2.1,
        Int.le_of_lt (landing_before_outer before step.2.2.2)⟩
      exact ⟨hv, ih.2.step ⟨ih.1, hv, step.2.2⟩⟩
  have hit := hq.2.mono (normSq_nonneg _) hk (sq_mono (by omega) larger)
    (Int.le_refl _) (Int.le_refl _)
  exact ⟨p, q, start, ⟨keep.1, hit⟩, keep.2⟩


/-- The two geometric conditions in (4.1), with the exact integer
    comparison for the width. Zero is also allowed as a squared jump. -/
structure Annulus where
  K : Int
  r : Nat
  R : Nat
  S : Nat
  jump : 0 ≤ K
  inner_pos : 0 < r
  radii : r < R
  spacing : 2 * Grid.floorRoot K.toNat < S
  width : ¬ SqrtSumLE (((R : Int) - r) ^ 2) (2 * (S : Int) ^ 2) (4 * K)

namespace Annulus
variable (a : Annulus)

def C := Grid.floorRoot a.K.toNat
def columns := Grid.columnCount a.R a.S
abbrev Tile := Grid.Job a.r a.R a.S
abbrev graph := Grid.octantSurvey GPrime a.K a.r a.R a.S a.C
abbrev Reports := Local.Encoding a.graph a.K a.C
def inner := Inner (Oct GPrime) a.K a.r a.R
def outer := Outer (Oct GPrime) a.K a.r a.R
def crossing := Crosses GPrime a.K a.r a.R

theorem side : 0 < a.S := Nat.lt_of_le_of_lt (Nat.zero_le _) a.spacing

theorem valid : a.graph.Valid :=
  Grid.octant_valid GPrime a.radii a.spacing (Grid.margin_spec a.jump).2

theorem separated : a.graph.Separated a.inner a.outer :=
  Grid.octant_separated GPrime a.jump a.inner_pos a.radii a.width

theorem bound : a.K < ((a.C : Int) + 1) * (a.C + 1) := by
  have h : a.K < ((a.C : Int) + 1) ^ 2 := (Grid.margin_spec a.jump).2
  simpa only [Int.pow_succ, Int.pow_zero, Int.one_mul] using h

/-- The full annulus, with all signs and both axis orders, is the
    reference question. This intermediate equality uses the octant. -/
theorem host_iff :
    Crossing a.graph.hostEdge (a.graph.hostMark a.inner) (a.graph.hostMark a.outer) ↔
    a.crossing :=
  (a.graph.host_iff a.valid (fun _ h => h.1) (fun _ h => h.1) a.separated).symm.trans
    (gaussian_crosses_iff_octant a.K a.r a.R).symm

/-! ## Building one family of exact reports

Use the square bitmap address from §3.2.2. A strip has the same address
space with another mask. We order the components by the two coordinates
of §3.2.3. This supplies an inhabitant of the abstract report contract
without a capacity limit or any assumption about a device.
-/

def base (t : a.Tile) : Point :=
  ((t.col * a.S : Nat) - (a.C : Int), (t.row * a.S : Nat) - (a.C : Int))

def pitch := a.S + 2 * a.C + 1

theorem in_bitmap (t : a.Tile) (p : Point) (point : a.graph.point p)
    (halo : a.graph.halo t p) : Local.Bitmap.inBox (a.base t) a.pitch p := by
  have hx : 0 ≤ p.1 := point.1.2.1
  have hy : p.1 ≤ p.2 := point.1.2.2
  change Grid.Halo a.S a.C t.col t.row p.1.toNat p.2.toNat at halo
  unfold Grid.Halo Grid.WideBand at halo
  rw [Nat.succ_mul, Nat.succ_mul] at halo
  simp only [Local.Bitmap.inBox, base, pitch]
  omega

def axes : Grid.Face → Point → Point
  | .bottom | .top => id
  | .left | .right => Prod.swap

def reference (t : a.Tile) : Grid.Face → Point
  | .bottom => (t.col * a.S, t.row * a.S)
  | .top => (t.col * a.S, (t.row + 1) * a.S)
  | .left => (t.row * a.S, t.col * a.S)
  | .right => (t.row * a.S, (t.col + 1) * a.S)

/-- Opposing faces use the same two axes and exactly the same reference
    point. In particular both lexicographic comparisons have the same sign. -/
theorem aligned (t : a.Tile) (f : Grid.Face) (u : a.Tile) (g : Grid.Face)
    (opp : a.graph.opposite t f u g) :
    axes f = axes g ∧ a.reference t f = a.reference u g := by
  change Grid.Opposite t f u g at opp
  cases f <;> cases g <;> simp [Grid.Opposite] at opp
  all_goals simp [axes, reference, ← opp.1, opp.2]

/-- An exact ideal family of reports. The predicate deciding which sites
    are prime can be classical. This construction is for existence. -/
private noncomputable def raw : a.Reports := by
  classical
  refine Local.canonicalEncoding a.graph a.valid rfl a.C
    (fun t => Local.Bitmap.ofSquare _ (a.base t) a.pitch (Nat.zero_lt_succ _)
      (fun p h => a.in_bitmap t p h.1 h.2))
    (fun t f => Local.Bitmap.ofSquare _ (a.base t) a.pitch (Nat.zero_lt_succ _)
      (fun p h => a.in_bitmap t p h.1 (a.valid.strip_inside t f p h.2)))
    (fun _ f => axes f) a.reference ?_ (fun t f u g h => (a.aligned t f u g h).1)
  intro _ f p q eq
  cases f <;> simp [axes, Prod.swap_inj] at eq <;> exact eq

/-- Pack the faces with one-based names in order of the first prime of
    each retained group, using both collars when deciding retention. -/
noncomputable def ideal : a.Reports := a.raw.densify a.inner a.outer a.valid

/-! ## From the prime sieve to the local bitmaps

The geometric proof allows small radii and arbitrary jump bounds. The
arithmetic sieve and the optimized marks have narrower domains. Here we
connect their exact outputs with the bitmaps used by the reference scan.
-/

structure ArithmeticDomain : Prop where
  radius : 100 ≤ a.r
  fits : Sieve.Supported a.R a.S a.C
  collar : a.K ≤ (a.r : Int) ^ 2

/-- The signed halo is tested before clipping. The candidate rules and
    the two primality branches are those of `Sieve.Accepted`. -/
def screened (roots : Nat → Int) (test : Nat → Prop) (t : a.Tile) (p : Point) : Prop :=
  Sieve.SignedHalo t a.C p ∧ Sieve.Accepted roots test a.r a.R p

noncomputable def mask (t : a.Tile) (occupied : Point → Prop) : List Bool := by
  classical
  exact Local.Bitmap.mask occupied (a.base t) a.pitch

private theorem same_mask (t : a.Tile) (P : Point → Prop) (d : DecidablePred P) :
    a.mask t P = @Local.Bitmap.mask P d (a.base t) a.pitch := by
  unfold mask
  exact congrArg (fun e => @Local.Bitmap.mask P e (a.base t) a.pitch)
    (Subsingleton.elim _ _)

/-- The sieve output reproduces each halo bitmap and all four independent
    strip masks, including all unoccupied positions. For an implementation
    the remaining primality obligation is `Sieve.CorrectOnDomain test`. -/
theorem screened_masks {roots : Nat → Int} {test : Nat → Prop} (hr : 100 ≤ a.r)
    (fits : Sieve.Supported a.R a.S a.C) (valid : Sieve.ValidRoots roots)
    (correct : Sieve.CorrectOnDomain test) (t : a.Tile) :
    a.mask t (a.screened roots test t) = (a.ideal.bits t).bits ∧
    ∀ f, a.mask t (fun p => a.screened roots test t p ∧ a.graph.strip t f p) =
      (a.ideal.strips t f).bits := by
  classical
  have eq : a.screened roots test t = (fun p => a.graph.point p ∧ a.graph.halo t p) := by
    funext p
    exact propext ((Sieve.tile_iff (w := p) t fits hr valid correct).trans and_comm)
  rw [eq]
  refine ⟨a.same_mask t (fun p => a.graph.point p ∧ a.graph.halo t p) inferInstance,
    fun f => ?_⟩
  have strip : (fun p => (a.graph.point p ∧ a.graph.halo t p) ∧ a.graph.strip t f p) =
      (fun p => a.graph.point p ∧ a.graph.strip t f p) := by
    funext p
    exact propext ⟨fun h => ⟨h.1.1, h.2⟩,
      fun h => ⟨⟨h.1, a.valid.strip_inside t f p h.2⟩, h.2⟩⟩
  change a.mask t (fun p => (a.graph.point p ∧ a.graph.halo t p) ∧ a.graph.strip t f p) = _
  rw [strip]
  exact a.same_mask t (fun p => a.graph.point p ∧ a.graph.strip t f p) inferInstance


/-! ## Composition by name and face slot -/

variable (A : a.Reports)

/-- A host vertex is a referenced pair (job, local name). Edges consult
    matching face slots. Only a reference on the right face stays live. -/
def schedule : Frontier.Schedule A.nodeEdge where
  col x := x.tile.col
  right := A.nodeRight (fun f => f = Grid.Face.right)
  symm := by
    rintro x y ⟨f, g, k, opp, hx, hy⟩
    exact ⟨g, f, k, Grid.opposite_symm opp, hy, hx⟩
  adjacent := by
    rintro x y ⟨f, g, k, opp, hx, _⟩ lt
    obtain ⟨next, side⟩ := Grid.opposite_adjacent opp lt
    exact ⟨next, f, k, side, hx⟩

/-- Every such vertex belongs to a job of the enumerated grid, with a
    valid ordinal in the column-major stream. -/
theorem scheduled (x : A.Node) :
    (a.schedule A).col x < a.columns ∧
    Grid.selects x.tile.row (Grid.rows a.r a.R a.S ((a.schedule A).col x)) = true ∧
    x.tile.number < Grid.jobCount a.r a.R a.S := by
  have h := Grid.scheduled_job a.radii a.side a.valid (A.host x)
  change (A.host x).tile.col < _ ∧ Grid.selects _ (Grid.rows _ _ _ (A.host x).tile.col) = true ∧ _ at h
  rw [A.host_tile x] at h
  exact h

/-- The ordered column updates of §4.5 written on the packed names. -/
def scan (n : Nat) : Frontier.State A.Node :=
  Frontier.run (a.schedule A) (A.nodeMark a.inner) (A.nodeMark a.outer) n

/-- Contraction, local renaming and ordinal matching are invisible even to
    a verdict read before the end of the grid. -/
theorem scan_iff (n : Nat) :
    (a.scan A n).span ↔
    (Frontier.run (Grid.hostSchedule a.valid)
      (a.graph.hostMark a.inner) (a.graph.hostMark a.outer) n).span := by
  exact Frontier.relabel (a.schedule A) (Grid.hostSchedule a.valid) _ _ _ _
    A.host (A.host_surj a.valid rfl a.bound)
    (fun x => congrArg Grid.Job.col (A.host_tile x).symm)
    (A.host_edge a.valid rfl a.bound)
    (A.host_mark a.valid rfl a.bound a.inner)
    (A.host_mark a.valid rfl a.bound a.outer) n

/-- Theorem 4.14, early exit. The unconsumed suffix has no bearing on
    this implication. There is no converse for a short prefix. -/
theorem positive {n : Nat} (h : (a.scan A n).span) : a.crossing :=
  a.host_iff.mp (Frontier.positive _ _ _ n ((a.scan_iff A n).mp h))

/-- Theorem 4.14, complete composition. Neither coverage, separation, nor
    any verdict about the global graph is a hypothesis. -/
theorem exact_verdict : (a.scan A a.columns).span ↔ a.crossing :=
  (a.scan_iff A a.columns).trans
    ((Frontier.complete _ _ _ _ (Grid.schedule_cover a.radii a.side a.valid)).trans a.host_iff)


/-- Theorem 4.14, strict confinement. In ordinary lengths the conclusion
    says that the point norm plus the jump length is strictly below R. -/
theorem barrier {p : Point} (hn : ¬ (a.scan A a.columns).span)
    (h : OriginReach GPrime a.K p) :
    ¬ SqrtSumLE ((a.R : Int) ^ 2) (normSq p) a.K :=
  strict_barrier a.jump (Int.natCast_pos.mpr a.inner_pos) (Int.ofNat_lt.mpr a.radii)
    (width_for_barrier a.width) (fun x => hn ((a.exact_verdict A).mpr x)) h

/-- Finiteness is witnessed by a list containing exactly the component.
    The bound counts the enclosing square. -/
theorem finite (hn : ¬ (a.scan A a.columns).span) :
    ∃ xs : List Point, (∀ p, p ∈ xs ↔ OriginReach GPrime a.K p) ∧
      xs.length ≤ (2 * a.R + 1) ^ 2 := by
  have h := finite_origin (P := GPrime) a.jump (Int.natCast_pos.mpr a.inner_pos)
    (Int.ofNat_lt.mpr a.radii) (width_for_barrier a.width)
    (fun x => hn ((a.exact_verdict A).mpr x))
  rwa [show (2 * (a.R : Int) + 1).toNat = 2 * a.R + 1 by omega] at h

/-! ## Integer marks, batches and observed verdicts -/

def innerTest (p : Point) : Prop :=
  (normSq p - (a.r : Int) ^ 2 - a.K) ^ 2 ≤ 4 * (a.r : Int) ^ 2 * a.K

def outerTest (p : Point) : Prop :=
  ((a.R : Int) ^ 2 - normSq p + a.K) ^ 2 ≤ 4 * (a.R : Int) ^ 2 * a.K

/-! ## The two 64-bit limbs in Appendix A.4

Model unsigned multiplication of the low word with its ordinary wrap,
the high product by division by 2^64, and signed absolute value by
bitwise complement followed by addition of one. This proves the word
arithmetic conditional on those machine operations having their stated
meaning.
-/

namespace Word

structure Limbs where
  hi : UInt64
  lo : UInt64

def halves (x : Nat) : Limbs := ⟨UInt64.ofNat (x / 2 ^ 64), UInt64.ofNat x⟩

def atMost (x y : Limbs) : Prop :=
  x.hi < y.hi ∨ (x.hi = y.hi ∧ x.lo ≤ y.lo)

theorem compare_iff {x y : Nat} (hx : x < 2 ^ 128) (hy : y < 2 ^ 128) :
    atMost (halves x) (halves y) ↔ x ≤ y := by
  have small (z : Nat) (hz : z < 2 ^ 128) : z / 2 ^ 64 < UInt64.size :=
    (Nat.div_lt_iff_lt_mul (by decide : 0 < 2 ^ 64)).mpr hz
  simp only [atMost, halves, UInt64.lt_iff_toNat_lt, ← UInt64.toNat_inj,
    UInt64.le_iff_toNat_le, UInt64.toNat_ofNat_of_lt' (small x hx),
    UInt64.toNat_ofNat_of_lt' (small y hy), UInt64.toNat_ofNat']
  have dx := Nat.div_add_mod x (2 ^ 64)
  have dy := Nat.div_add_mod y (2 ^ 64)
  have mx := Nat.mod_lt x (by decide : 0 < 2 ^ 64)
  have my := Nat.mod_lt y (by decide : 0 < 2 ^ 64)
  omega

def magnitude (d : Int64) : UInt64 :=
  if d.toInt < 0 then ~~~d.toUInt64 + 1 else d.toUInt64

theorem magnitude_eq {d : Int} (lo : -2 ^ 63 ≤ d) (hi : d < 2 ^ 63) :
    (magnitude (Int64.ofInt d)).toNat = d.natAbs := by
  have cast : (Int64.ofInt d).toUInt64.toNat = (d % ↑(2 ^ 64 : Nat)).toNat :=
    BitVec.toNat_ofInt (n := 64) d
  rw [magnitude, Int64.toInt_ofInt_of_le lo hi]
  split
  · rw [UInt64.toNat_add, UInt64.toNat_not, UInt64.toNat_one, cast]
    change (2 ^ 64 - 1 - (d % ↑(2 ^ 64 : Nat)).toNat + 1) % 2 ^ 64 = d.natAbs
    omega
  · rw [cast]
    omega

def square (d : Int64) : Limbs :=
  let x := magnitude d
  ⟨UInt64.ofNat (x.toNat * x.toNat / 2 ^ 64), x * x⟩

theorem square_eq {d : Int} (lo : -2 ^ 63 ≤ d) (hi : d < 2 ^ 63) :
    square (Int64.ofInt d) = halves (d ^ 2).toNat := by
  have nat : (d ^ 2).toNat = d.natAbs * d.natAbs := by
    have av := Int.natAbs_of_nonneg (sq_nonneg d)
    rw [Int.natAbs_pow, Nat.pow_two] at av
    omega
  simp only [square, halves, nat, magnitude_eq lo hi, Limbs.mk.injEq, true_and]
  rw [← UInt64.toNat_inj, UInt64.toNat_mul, magnitude_eq lo hi, UInt64.toNat_ofNat']

end Word

def delta (u : Nat) (p : Point) := normSq p - (u : Int) ^ 2 - a.K

def cutoff (u : Nat) := 2 * (u : Int) * (Grid.ceilRoot a.K.toNat : Int) + 1

def threshold (u : Nat) := 4 * (u : Int) ^ 2 * a.K

/-- Both signed subtractions are in range. Even before filtering, the
    squared difference fits an unsigned pair of words. The right-hand
    product also fits the signed 128-bit type used on the host. -/
structure WordBounds (u : Nat) (p : Point) : Prop where
  norm : normSq p < 2 ^ 63
  radius : (u : Int) ^ 2 < 2 ^ 63
  jump : a.K < 2 ^ 63
  first : -2 ^ 63 ≤ normSq p - (u : Int) ^ 2 ∧ normSq p - (u : Int) ^ 2 < 2 ^ 63
  signed : -2 ^ 63 ≤ a.delta u p ∧ a.delta u p < 2 ^ 63
  filter : 0 ≤ a.cutoff u ∧ a.cutoff u < 2 ^ 64
  left : a.delta u p ^ 2 < 2 ^ 128
  right : 0 ≤ a.threshold u ∧ a.threshold u < 2 ^ 127

theorem word_bounds (fits : Sieve.Supported a.R a.S a.C) (hk : a.K ≤ 40)
    {p : Point} (hp : a.graph.point p) {u : Nat} (hu : u ≤ a.R) : a.WordBounds u p := by
  have hr : (a.R : Int) ≤ 2147483647 := by
    unfold Sieve.Supported at fits
    have h := Nat.div_mul_le_self (2147483647 - a.C) a.S
    omega
  have ru := sq_mono (Int.natCast_nonneg u) (Int.ofNat_le.mpr hu)
  have rr := sq_mono (Int.natCast_nonneg a.R) hr
  have hn := normSq_nonneg p
  have hu0 := sq_nonneg (u : Int)
  have hpR : normSq p ≤ (a.R : Int) ^ 2 := hp.2.2
  have hk0 := a.jump
  have eps : -2 ^ 63 ≤ a.delta u p ∧ a.delta u p < 2 ^ 63 := by
    unfold delta
    omega
  refine ⟨by omega, by omega, by omega, by omega, eps, ?_, ?_, ?_⟩
  · have ceil : Grid.ceilRoot a.K.toNat ≤ 7 := Grid.ceilRoot_le.mpr (by omega)
    have le := Int.mul_le_mul_of_nonneg_left (Int.ofNat_le.mpr ceil)
      (show 0 ≤ 2 * (u : Int) by omega)
    have nn := Int.mul_nonneg (show 0 ≤ 2 * (u : Int) by omega)
      (Int.natCast_nonneg (Grid.ceilRoot a.K.toNat))
    unfold cutoff
    omega
  · have le : a.delta u p ^ 2 ≤ (2 ^ 63 : Int) ^ 2 := by
      by_cases pos : 0 ≤ a.delta u p
      · exact sq_mono pos (by omega)
      · rw [show a.delta u p ^ 2 = (-a.delta u p) ^ 2 by grind]
        exact sq_mono (by omega) (by omega)
    exact Int.lt_of_le_of_lt le (by omega)
  · have pos : 0 ≤ 4 * (u : Int) ^ 2 := by omega
    have le := Int.mul_le_mul_of_nonneg_left hk pos
    exact ⟨Int.mul_nonneg pos hk0, by unfold threshold; omega⟩

def wordCheck (u : Nat) (p : Point) : Prop :=
  let d := Int64.ofInt (normSq p) - Int64.ofInt ((u : Int) ^ 2) - Int64.ofInt a.K
  Word.magnitude d ≤ UInt64.ofNat (a.cutoff u).toNat ∧
    Word.atMost (Word.square d) (Word.halves (a.threshold u).toNat)

theorem wordCheck_iff {p : Point} {u : Nat} (b : a.WordBounds u p) :
    a.wordCheck u p ↔ a.delta u p ^ 2 ≤ a.threshold u := by
  have h := b.signed
  have f := b.filter
  have left := b.left
  have right := b.right
  have ceil : a.K ≤ (Grid.ceilRoot a.K.toNat : Int) ^ 2 := by
    have bound := Int.ofNat_le.mpr (Grid.ceilRoot_le.mp (Nat.le_refl (Grid.ceilRoot a.K.toNat)))
    rw [Int.toNat_of_nonneg a.jump, Int.natCast_mul] at bound
    simpa only [Int.pow_succ, Int.pow_zero, Int.one_mul] using bound
  have inRange : (a.cutoff u).toNat < UInt64.size := by
    change (a.cutoff u).toNat < 2 ^ 64
    omega
  have le : (a.delta u p ^ 2).toNat < 2 ^ 128 := by omega
  have re : (a.threshold u).toNat < 2 ^ 128 := by omega
  simp only [wordCheck, ← Int64.ofInt_sub]
  change Word.magnitude (Int64.ofInt (a.delta u p)) ≤ _ ∧
    Word.atMost (Word.square (Int64.ofInt (a.delta u p))) _ ↔ _
  rw [UInt64.le_iff_toNat_le, Word.magnitude_eq h.1 h.2, UInt64.toNat_ofNat_of_lt' inRange,
    Word.square_eq h.1 h.2, Word.compare_iff le re]
  constructor
  · intro ok
    omega
  · intro ok
    have filter := prefilter (Int.natCast_nonneg u)
      (Int.natCast_nonneg (Grid.ceilRoot a.K.toNat)) ceil ok
    change -a.cutoff u ≤ a.delta u p ∧ a.delta u p ≤ a.cutoff u at filter
    exact ⟨by omega, Int.toNat_le_toNat ok⟩

def wordInner (p : Point) : Prop := (a.r : Int) ^ 2 ≤ normSq p ∧ a.wordCheck a.r p

def wordOuter (p : Point) : Prop := normSq p ≤ (a.R : Int) ^ 2 ∧ a.wordCheck a.R p

theorem word_tests (fits : Sieve.Supported a.R a.S a.C) (hk : a.K ≤ 40)
    {p : Point} (hp : a.graph.point p) :
    (a.wordInner p ↔ a.innerTest p) ∧ (a.wordOuter p ↔ a.outerTest p) := by
  constructor
  · rw [wordInner, and_iff_right hp.2.1,
      a.wordCheck_iff (a.word_bounds fits hk hp (Nat.le_of_lt a.radii))]
    exact Iff.rfl
  · rw [wordOuter, and_iff_right hp.2.2,
      a.wordCheck_iff (a.word_bounds fits hk hp (Nat.le_refl _))]
    have neg : a.delta a.R p ^ 2 = ((a.R : Int) ^ 2 - normSq p + a.K) ^ 2 := by
      unfold delta
      grind
    rw [neg]
    exact Iff.rfl

private theorem marks_congr {i j : Point → Prop} (agree : ∀ p, a.graph.point p → (i p ↔ j p)) :
    A.nodeMark i = A.nodeMark j := by
  have eq : A.flag i = A.flag j := by
    funext p
    apply propext
    apply exists_congr
    intro z
    apply and_congr_right
    intro site
    rw [agree z (((A.bits p.tile).sites_mem z).mp site).1]
  unfold Local.Encoding.nodeMark
  rw [eq]

/-- Each element of a batch names a complete column. -/
def consume (i o : Point → Prop) (batches : List (List Nat)) : Frontier.State A.Node :=
  batches.foldl (fun q batch => batch.foldl
    (fun r k => Frontier.advance (a.schedule A) (A.nodeMark i) (A.nodeMark o) k r) q)
    Frontier.empty

/-- Regrouping columns and evaluating the two polynomial comparisons
    leaves the entire state unchanged. The radius guard belongs here. -/
theorem optimized {n : Nat} {batches : List (List Nat)}
    (hr : a.K ≤ (a.r : Int) ^ 2) (order : batches.flatten = List.range n) :
    a.consume A a.innerTest a.outerTest batches = a.scan A n := by
  have hi : A.nodeMark a.innerTest = A.nodeMark a.inner :=
    a.marks_congr A fun _ hp => (inner_iff_test hp a.jump hr).symm
  have ho : A.nodeMark a.outerTest = A.nodeMark a.outer :=
    a.marks_congr A fun _ hp => (outer_iff_test hp a.jump hr).symm
  unfold consume
  rw [hi, ho]
  exact Frontier.batching _ _ _ n batches order

/-- Meaning of an observed bit after n full columns, with true denoting a
    spanning verdict. The existential data are exact mathematical reports.
    Only the prefix enters the fold. A hardware execution must be related
    to this model separately, including its arithmetic and capacity checks. -/
def Reported (n : Nat) (value : Bool) : Prop :=
  ∃ (B : a.Reports) (batches : List (List Nat)),
    batches.flatten = List.range n ∧
    (value = true ↔ (a.consume B a.inner a.outer batches).span)

/-- It suffices to establish the recorded bit for the guarded integer tests
    on the correctly ordered batches. -/
theorem reported_of_optimized {n : Nat} {value : Bool} {batches : List (List Nat)}
    (hr : a.K ≤ (a.r : Int) ^ 2) (order : batches.flatten = List.range n)
    (bit : value = true ↔ (a.consume A a.innerTest a.outerTest batches).span) :
    a.Reported n value := by
  refine ⟨A, batches, order, ?_⟩
  rw [a.optimized A hr order] at bit
  unfold consume
  rw [Frontier.batching _ _ _ _ _ order]
  exact bit

/-- Names and batch sizes can be changed without changing an observed
    verdict. This also permits the ideal reports as a reference. -/
theorem reported_iff (n : Nat) (value : Bool) :
    a.Reported n value ↔ (value = true ↔ (a.scan A n).span) := by
  constructor
  · rintro ⟨B, batches, order, bit⟩
    unfold consume at bit
    rw [Frontier.batching _ _ _ _ _ order] at bit
    exact (bit.trans (a.scan_iff B n)).trans (a.scan_iff A n).symm
  · intro bit
    refine ⟨A, [List.range n], List.flatten_singleton, ?_⟩
    unfold consume
    rw [Frontier.batching _ _ _ _ _ List.flatten_singleton]
    exact bit

theorem reported_positive {n : Nat} (h : a.Reported n true) : a.crossing :=
  a.positive a.ideal (((a.reported_iff a.ideal n true).mp h).mp rfl)

/-- This is where complete consumption of the grid is needed. -/
theorem reported_complete (value : Bool) :
    a.Reported a.columns value ↔ (value = true ↔ a.crossing) := by
  rw [a.reported_iff a.ideal a.columns value, a.exact_verdict a.ideal]

theorem reported_negative (h : a.Reported a.columns false) :
    ¬ Crosses (Oct GPrime) a.K a.r a.R := by
  intro cross
  exact Bool.false_ne_true (((a.reported_complete false).mp h).mpr
    ((gaussian_crosses_iff_octant a.K a.r a.R).mpr cross))

/-- Appendix C.1 compares widths only at the same inner radius and jump.
    Translating both circles falls outside this implication. -/
theorem width_consistency (b : Annulus) {n : Nat} (jump : b.K = a.K) (inner : b.r = a.r)
    (larger : a.R ≤ b.R) (negative : a.Reported a.columns false) :
    ¬ b.Reported n true := by
  intro positive
  have wide : Crosses GPrime b.K b.r b.R := b.reported_positive positive
  rw [jump, inner] at wide
  have hw := width_for_barrier a.width
  have hk := a.jump
  have narrow := crossing_narrow hk (Int.natCast_pos.mpr a.inner_pos)
    (Int.ofNat_lt.mpr a.radii) (by omega) (Int.ofNat_le.mpr larger) wide
  exact a.reported_negative negative ((gaussian_crosses_iff_octant a.K a.r a.R).mp narrow)


/-! ## Reading the 256-byte records of Appendix A.4

The vertices and joins of the following frontier are determined by the
job addresses and their bytes alone. Only labels occurring in face slots
produce vertices. The two 16-byte masks start at offsets 196 and 212.
-/


def face : Nat → Grid.Face
  | 0 => .bottom
  | 1 => .top
  | 2 => .left
  | _ => .right

theorem all_faces (f : Grid.Face) : ∃ j, j < 4 ∧ face j = f := by
  cases f with
  | bottom => exact ⟨0, by decide, rfl⟩
  | top => exact ⟨1, by decide, rfl⟩
  | left => exact ⟨2, by decide, rfl⟩
  | right => exact ⟨3, by decide, rfl⟩

variable (w : a.Tile → Local.Packet.Wire)

structure Entry where
  tile : a.Tile
  label : Nat
  present : Local.Packet.occurs face (w tile) label

def matched (x y : a.Entry w) : Prop :=
  Local.Packet.join Grid.Opposite face w x.tile x.label y.tile y.label

def byteSchedule : Frontier.Schedule (a.matched w) where
  col x := x.tile.col
  right x := Local.Packet.touches face (w x.tile) (fun f => f = Grid.Face.right) x.label
  symm := by
    rintro x y ⟨f, g, k, opp, hx, hy⟩
    exact ⟨g, f, k, Grid.opposite_symm opp, hy, hx⟩
  adjacent := by
    rintro x y ⟨f, g, k, opp, hx, _⟩ lt
    obtain ⟨next, side⟩ := Grid.opposite_adjacent opp lt
    exact ⟨next, f, k, side, hx⟩

def decoded (n : Nat) : Frontier.State (a.Entry w) :=
  Frontier.run (a.byteSchedule w)
    (fun x => Local.Packet.bit (w x.tile) 196 (x.label - 1) = true)
    (fun x => Local.Packet.bit (w x.tile) 212 (x.label - 1) = true) n

variable (prior : a.Tile → Prop)

/-- Pack the integer marks in the prescribed order. The prior status
    records success of earlier stages, including their own capacities. -/
noncomputable def packets : a.Tile → Local.Packet.Wire :=
  A.emit a.innerTest a.outerTest a.valid face prior

noncomputable abbrev numbered := A.densify a.innerTest a.outerTest a.valid

theorem packet_accepted (t : a.Tile) :
    Local.Packet.accepted (a.packets A prior t) ↔
    prior t ∧ A.capacities a.innerTest a.outerTest face t :=
  A.accepted_iff a.innerTest a.outerTest a.valid face prior t

/-- Correct bytes and clean status are required only up to the column
    inspected. No future report enters the proof. In particular an
    overflow latch cannot serve as a positive witness. -/
theorem decoded_prefix {n : Nat} (hr : a.K ≤ (a.r : Int) ^ 2)
    (copy : ∀ t : a.Tile, t.col < n → w t = a.packets A prior t)
    (ok : ∀ t : a.Tile, t.col < n → Local.Packet.accepted (w t)) :
    (a.decoded w n).span ↔ (a.scan (a.numbered A) n).span := by
  let B := a.numbered A
  let X := {x : B.Node // x.tile.col < n}
  let Y := {y : a.Entry w // y.tile.col < n}
  have good (t : a.Tile) (seen : t.col < n) : Local.Packet.accepted (a.packets A prior t) :=
    copy t seen ▸ ok t seen
  have occurs (t : a.Tile) (seen : t.col < n) (l : Nat) :
      Local.Packet.occurs face (w t) l ↔ ∃ x : B.Node, x.tile = t ∧ x.label = l := by
    rw [copy t seen]
    exact A.emit_node_at a.innerTest a.outerTest a.valid face prior rfl all_faces t (good t seen) l
  let f : X → Y := fun x => ⟨⟨x.val.tile, x.val.label,
    (occurs x.val.tile x.property x.val.label).mpr ⟨x.val, rfl, rfl⟩⟩, x.property⟩
  have onto : ∀ y, ∃ x, f x = y := by
    rintro ⟨⟨t, l, present⟩, seen⟩
    obtain ⟨x, rfl, rfl⟩ := (occurs t seen l).mp present
    exact ⟨⟨x, seen⟩, rfl⟩
  have hi : B.nodeMark a.inner = B.nodeMark a.innerTest :=
    a.marks_congr B fun _ hp => inner_iff_test hp a.jump hr
  have ho : B.nodeMark a.outer = B.nodeMark a.outerTest :=
    a.marks_congr B fun _ hp => outer_iff_test hp a.jump hr
  unfold scan decoded
  rw [Frontier.prefix_iff, Frontier.prefix_iff, hi, ho]
  symm
  apply crossing_image f onto
  · intro x y
    change B.nodeEdge x.val y.val ↔ Local.Packet.join Grid.Opposite face w
      x.val.tile x.val.label y.val.tile y.val.label
    unfold Local.Packet.join
    rw [copy _ x.property, copy _ y.property]
    exact (A.emit_edge_at a.innerTest a.outerTest a.valid face prior rfl all_faces
      x.val y.val (good _ x.property) (good _ y.property)).symm
  · intro x
    change B.nodeMark a.innerTest x.val ↔
      Local.Packet.bit (w x.val.tile) 196 (x.val.label - 1) = true
    rw [copy _ x.property]
    exact (A.emit_marks_at a.innerTest a.outerTest a.valid face prior x.val
      (good _ x.property)).1.symm
  · intro x
    change B.nodeMark a.outerTest x.val ↔
      Local.Packet.bit (w x.val.tile) 212 (x.val.label - 1) = true
    rw [copy _ x.property]
    exact (A.emit_marks_at a.innerTest a.outerTest a.valid face prior x.val
      (good _ x.property)).2.symm

/-- A complete scan of the actual byte layout. The capacities are 192
    slots shared by all four faces and 128 retained groups per report. -/
theorem decoded_complete (hr : a.K ≤ (a.r : Int) ^ 2)
    (fits : ∀ t, prior t ∧ A.capacities a.innerTest a.outerTest face t) :
    (a.decoded (a.packets A prior) a.columns).span ↔ a.crossing :=
  (a.decoded_prefix A (a.packets A prior) prior hr (fun _ _ => rfl)
    (fun t _ => (a.packet_accepted A prior t).mpr (fits t))).trans
      (a.exact_verdict (a.numbered A))

theorem emit_congr {i o j k : Point → Prop}
    (hi : ∀ p, a.graph.point p → (i p ↔ j p))
    (ho : ∀ p, a.graph.point p → (o p ↔ k p)) :
    A.emit i o a.valid face prior = A.emit j k a.valid face prior := by
  have masks : A.rootMask i o = A.rootMask j k := by
    funext t
    unfold Local.Encoding.rootMask
    apply List.map_congr_left
    intro _ _
    apply Bool.eq_iff_iff.mpr
    simp only [List.any_eq_true, decide_eq_true_eq]
    apply exists_congr
    intro z
    apply and_congr_right
    intro member
    have point := (((A.bits t).sites_mem z).mp member).1
    rw [hi z point, ho z point]
  have dense : A.dense i o = A.dense j k := by
    funext t l
    unfold Local.Encoding.dense
    rw [masks]
  have names : A.densify i o a.valid = A.densify j k a.valid := by
    unfold Local.Encoding.densify
    congr 1
  have bits {u v : Point → Prop} (agree : ∀ p, a.graph.point p → (u p ↔ v p)) :
      A.markBit i o u = A.markBit j k v := by
    funext t l
    apply Bool.eq_iff_iff.mpr
    rw [A.markBit_iff, A.markBit_iff, dense]
    apply exists_congr
    intro z
    apply and_congr_right
    intro member
    rw [agree z (((A.bits t).sites_mem z).mp member).1]
  funext t
  have cap : prior t ∧ A.capacities i o face t ↔ prior t ∧ A.capacities j k face t := by
    unfold Local.Encoding.capacities
    rw [masks]
  unfold Local.Encoding.emit
  by_cases good : prior t ∧ A.capacities i o face t
  · rw [if_pos good, if_pos (cap.mp good)]
    simp only [Local.Encoding.fields, names, bits hi, bits ho]
  · rw [if_neg good, if_neg (fun h => good (cap.mpr h))]

/-- Even reserved slots, retained groups and failure decisions are
    unchanged when the word test replaces the two integer predicates. -/
theorem word_packets (fits : Sieve.Supported a.R a.S a.C) (hk : a.K ≤ 40) :
    A.emit a.wordInner a.wordOuter a.valid face prior = a.packets A prior :=
  a.emit_congr A prior (fun _ hp => (a.word_tests fits hk hp).1)
    (fun _ hp => (a.word_tests fits hk hp).2)

/-- The byte frontier with the two machine-word collar comparisons,
    assuming ordinary completion of each tile in the capacity bounds. -/
theorem word_complete (fits : Sieve.Supported a.R a.S a.C) (hk : a.K ≤ 40)
    (hr : a.K ≤ (a.r : Int) ^ 2)
    (ok : ∀ t, prior t ∧ A.capacities a.innerTest a.outerTest face t) :
    (a.decoded (A.emit a.wordInner a.wordOuter a.valid face prior) a.columns).span ↔
    a.crossing := by
  rw [a.word_packets A prior fits hk]
  exact a.decoded_complete A prior hr ok


/-- A way to discharge the reported-bit premise from a prefix of packets,
    their addresses, status bytes and the value of the decoded latch. -/
theorem reported_of_packets {n : Nat} {value : Bool} (hr : a.K ≤ (a.r : Int) ^ 2)
    (copy : ∀ t : a.Tile, t.col < n → w t = a.packets A prior t)
    (ok : ∀ t : a.Tile, t.col < n → Local.Packet.accepted (w t))
    (bit : value = true ↔ (a.decoded w n).span) :
    a.Reported n value :=
  (a.reported_iff (a.numbered A) n value).mpr
    (bit.trans (a.decoded_prefix A w prior hr copy ok))


/-! ## The positive evidence in Appendix C

Check coordinates from left to right. Consecutive equal points are accepted
and deleted when constructing a walk. The last test is the outer collar.
-/

def tailChecks (p : Point) : List Point → Prop
  | [] => a.outer p
  | q :: xs => a.graph.point q ∧ distSq p q ≤ a.K ∧ tailChecks q xs

def Witness : List Point → Prop
  | [] => False
  | p :: xs => a.inner p ∧ a.tailChecks p xs

private theorem suffix_walk {p : Point} {xs : List Point} (hp : a.graph.point p)
    (h : a.tailChecks p xs) :
    a.outer (xs.getLastD p) ∧ Reach a.graph.edge p (xs.getLastD p) := by
  induction xs generalizing p with
  | nil => exact ⟨h, .refl⟩
  | cons q xs ih =>
    obtain ⟨hq, step, good⟩ := h
    obtain ⟨last, walk⟩ := ih hq good
    rw [List.getLastD_cons]
    refine ⟨last, ?_⟩
    by_cases eq : p = q
    · rw [eq]
      exact walk
    · exact (Reach.single (e := a.graph.edge) ⟨hp, hq, eq, step⟩).trans walk

theorem witness_walk {p : Point} {xs : List Point} (h : a.Witness (p :: xs)) :
    Reach a.graph.edge p (xs.getLastD p) :=
  (a.suffix_walk h.1.1 h.2).2

theorem witness_crossing {xs : List Point} (h : a.Witness xs) : a.crossing := by
  cases xs with
  | nil => exact False.elim h
  | cons p xs =>
    obtain ⟨first, tail⟩ := h
    obtain ⟨last, walk⟩ := a.suffix_walk first.1 tail
    exact (gaussian_crosses_iff_octant a.K a.r a.R).mpr ⟨p, _, first, last, walk⟩

private theorem walk_suffix {q p : Point} (last : a.outer q)
    (path : Reach a.graph.edge q p) : ∃ xs, a.tailChecks p xs := by
  induction path with
  | refl => exact ⟨[], last⟩
  | @step u v _ step ih =>
    obtain ⟨xs, h⟩ := ih
    exact ⟨u :: xs, step.1, (a.valid.symm _ _ step).2.2.2, h⟩

/-- There is a coordinate witness exactly when the full annulus has a
    crossing. Neither implication starts a walk at the origin. -/
theorem witness_iff : (∃ xs, a.Witness xs) ↔ a.crossing := by
  refine ⟨fun ⟨_, h⟩ => a.witness_crossing h, ?_⟩
  intro h
  obtain ⟨p, q, first, last, walk⟩ := (gaussian_crosses_iff_octant a.K a.r a.R).mp h
  obtain ⟨xs, checks⟩ := a.walk_suffix last (walk.symm a.valid.symm)
  exact ⟨p :: xs, first, checks⟩

/-- Verified equivalence of the two kinds of complete positive evidence. -/
theorem scan_iff_witness :
    (a.scan A a.columns).span ↔ ∃ xs, a.Witness xs :=
  (a.exact_verdict A).trans a.witness_iff.symm

/-- One step of the Babylonian square-root method, starting at 32 and
    rounding to the next integer. It gives a strict bound on the smaller
    factor, convenient for the K = 4 example. -/
private def limit (n : Nat) := (32 + n / 32) / 2 + 1

private theorem limit_sq (n : Nat) : n < limit n * limit n := by
  have lo : (n : Int) < 64 * (limit n : Int) - 1024 := by unfold limit; omega
  have sq := sq_nonneg ((limit n : Int) - 32)
  have hi : 64 * (limit n : Int) - 1024 ≤ (limit n : Int) * (limit n : Int) := by
    have eq : ((limit n : Int) - 32) ^ 2 + (64 * (limit n : Int) - 1024) =
        (limit n : Int) * (limit n : Int) := by grind
    omega
  exact Int.ofNat_lt.mp (by rw [Int.natCast_mul]; exact Int.lt_of_lt_of_le lo hi)

/-- A trial-division decision procedure for the elementary prime criterion. -/
def trialPrime (n : Nat) : Decidable (IsPrime n) := by
  apply decidable_of_iff
    (2 ≤ n ∧ (List.range (limit n)).all (fun d => decide (d ∣ n → d = 1 ∨ d = n)) = true)
  simp only [List.all_eq_true, List.mem_range, decide_eq_true_eq]
  constructor
  · rintro ⟨hn, check⟩
    apply Boundary.prime_by_trial (m := min n (limit n)) hn
    · rw [Nat.min_def]
      split
      · simpa using Nat.mul_lt_mul_of_pos_right (show 1 < n by omega) (show 0 < n by omega)
      · exact limit_sq n
    · intro d hd div
      obtain ⟨lt, bound⟩ := Nat.lt_min.mp d.isLt
      have := check d.val bound div
      omega
  · exact fun h => ⟨h.1, fun d _ => h.2 d⟩

private def decideSite (p : Point) : Decidable (a.graph.point p) := by
  letI := trialPrime
  change Decidable (Ring (Oct GPrime) a.r a.R p)
  unfold Ring Oct GPrime Gaussian
  infer_instance

private def decideTail (p : Point) (xs : List Point) : Decidable (a.tailChecks p xs) :=
  match xs with
  | [] =>
    letI := a.decideSite p
    show Decidable (a.graph.point p ∧ SqrtSumLE ((a.R : Int) ^ 2) (normSq p) a.K) from
      inferInstance
  | q :: rest =>
    letI := a.decideSite q
    letI := decideTail q rest
    show Decidable (a.graph.point q ∧ distSq p q ≤ a.K ∧ a.tailChecks q rest) from
      inferInstance

private def decidePath : (xs : List Point) → Decidable (a.Witness xs)
  | [] => isFalse id
  | p :: xs =>
    letI := a.decideSite p
    letI := a.decideTail p xs
    show Decidable ((a.graph.point p ∧ SqrtSumLE (normSq p) ((a.r : Int) ^ 2) a.K) ∧
      a.tailChecks p xs) from inferInstance

/-- A deliberately small reference checker. Trial division is impractical
    for the large certificates. -/
def checkSmall (xs : List Point) : Bool := @decide (a.Witness xs) (a.decidePath xs)

theorem checkSmall_iff (xs : List Point) : a.checkSmall xs = true ↔ a.Witness xs := by
  unfold checkSmall
  rw [@decide_eq_true_eq _ (a.decidePath xs)]


/-! ## The example shells

The column counts are proved from consecutive integral bounds on the
diagonal. No evaluation of the job stream or its frontier is hidden here.
-/

theorem columns_eq {m : Nat}
    (lo : (m * a.S) * (m * a.S) ≤ a.R * a.R / 2)
    (hi : a.R * a.R / 2 < ((m + 1) * a.S) * ((m + 1) * a.S)) :
    a.columns = m + 1 := by
  have l := (Nat.le_div_iff_mul_le a.side).mpr (Grid.le_floorRoot.mpr lo)
  have u : ¬ m + 1 ≤ Grid.floorRoot (a.R * a.R / 2) / a.S := by
    rw [Nat.le_div_iff_mul_le a.side, Grid.le_floorRoot]
    exact Nat.not_le.mpr hi
  unfold columns Grid.columnCount
  omega

theorem margin_eq {n c : Nat} (lo : c * c ≤ n) (hi : n < (c + 1) * (c + 1)) :
    Grid.floorRoot n = c := by
  have l := Grid.le_floorRoot.mpr lo
  have u : ¬ c + 1 ≤ Grid.floorRoot n := fun h => Nat.not_le.mpr hi (Grid.le_floorRoot.mp h)
  omega

private theorem margin36 : Grid.floorRoot 36 = 6 := margin_eq (by decide) (by decide)
private theorem margin40 : Grid.floorRoot 40 = 6 := margin_eq (by decide) (by decide)

/-- The lower K36 shell of §6.2. -/
def lower36 : Annulus :=
  ⟨36, 72739560, 72772328, 256, by decide, by decide, by decide,
    by change 2 * Grid.floorRoot 36 < 256; rw [margin36]; decide, by decide⟩

/-- The selected K40 shell of §6.3. -/
def selected40 : Annulus :=
  ⟨40, 855000001, 855262145, 256, by decide, by decide, by decide,
    by change 2 * Grid.floorRoot 40 < 256; rw [margin40]; decide, by decide⟩

/-- The separate positive example of Appendix C.3. -/
def positive36 : Annulus :=
  ⟨36, 73339843, 73372611, 256, by decide, by decide, by decide,
    by change 2 * Grid.floorRoot 36 < 256; rw [margin36]; decide, by decide⟩

theorem lower36_arithmetic : lower36.ArithmeticDomain := by
  have h : lower36.C = 6 := margin36
  exact ⟨by decide, by rw [h]; unfold Sieve.Supported; decide, by decide⟩

theorem selected40_arithmetic : selected40.ArithmeticDomain := by
  have h : selected40.C = 6 := margin40
  exact ⟨by decide, by rw [h]; unfold Sieve.Supported; decide, by decide⟩

theorem positive36_arithmetic : positive36.ArithmeticDomain := by
  have h : positive36.C = 6 := margin36
  exact ⟨by decide, by rw [h]; unfold Sieve.Supported; decide, by decide⟩

theorem lower36_columns : lower36.columns = 201008 :=
  lower36.columns_eq (m := 201007) (by decide) (by decide)

theorem selected40_columns : selected40.columns = 2362351 :=
  selected40.columns_eq (m := 2362350) (by decide) (by decide)

theorem positive36_columns : positive36.columns = 202666 :=
  positive36.columns_eq (m := 202665) (by decide) (by decide)

/-- The two historical negative outcomes are premises, confined to their
    own geometries and the exact complete-column contract. -/
def Lower36Negative : Prop := lower36.Reported 201008 false
def Selected40Negative : Prop := selected40.Reported 2362351 false

theorem lower36_bound (result : Lower36Negative) {p : Point} (h : OriginReach GPrime 36 p) :
    normSq p < 72772322 ^ 2 := by
  have complete : lower36.Reported lower36.columns false := lower36_columns.symm ▸ result
  exact k36_bound (lower36.reported_negative complete) h

theorem selected40_bound (result : Selected40Negative) {p : Point} (h : OriginReach GPrime 40 p) :
    normSq p < 731473325851695567 := by
  have complete : selected40.Reported selected40.columns false := selected40_columns.symm ▸ result
  exact k40_bound (selected40.reported_negative complete) h

/-- The same bounds with the start changed to 1+i. -/
theorem lower36_seed (result : Lower36Negative) {p : Point} (h : SeedReach GPrime 36 p) :
    normSq p < 72772322 ^ 2 :=
  lower36_bound result (origin_of_seed (by decide) h)

theorem selected40_seed (result : Selected40Negative) {p : Point} (h : SeedReach GPrime 40 p) :
    normSq p < 731473325851695567 :=
  selected40_bound result (origin_of_seed (by decide) h)

/-- Check only the two radial comparisons quoted in Appendix C.3.
    The general witness theorem still requires every site and jump. -/
theorem positive36_endpoints :
    positive36.innerTest (38515728, 62412115) ∧
    positive36.outerTest (38544823, 62432650) := by
  unfold innerTest outerTest
  decide

theorem positive36_of_witness {xs : List Point} (h : positive36.Witness xs) :
    Crosses GPrime 36 73339843 73372611 := positive36.witness_crossing h

/-! ## A complete seven-point example

This smaller crossing has an axis prime, six diagonal steps and no external
inputs. The inner radius lies below the optimized-test guard, so we use
the radial definitions directly.
-/

def tiny : Annulus :=
  ⟨2, 1, 9, 3, by decide, by decide, by decide,
    by change 2 * Grid.floorRoot 2 < 3
       rw [margin_eq (n := 2) (c := 1) (by decide) (by decide)]
       decide, by decide⟩

theorem tiny_path :
    tiny.Witness [(1, 2), (0, 3), (1, 4), (2, 5), (1, 6), (2, 7), (3, 8)] :=
  (tiny.checkSmall_iff _).mp (by decide +kernel)

/-- The same explicit witness forces the complete packed-name frontier
    to latch, for every permitted choice of local names. -/
theorem tiny_span (B : tiny.Reports) : (tiny.scan B tiny.columns).span :=
  (tiny.scan_iff_witness B).mpr ⟨_, tiny_path⟩


end Annulus
end TileOp
