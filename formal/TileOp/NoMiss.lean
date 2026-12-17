import TileOp.Overgraph
import TileOp.Theorem

/-!
# How much primality testing does a negative require?

For the two strong probable-prime tests of Appendix A.1 we need much
less than the assertion that their answers are always exact. No positive
base can make a genuine prime fail a round, provided that a positive
multiple of the modulus is handled as in the release device code.
False positives add sites to a fixed common graph. They cannot erase
a path that uses only primes.

The arguments use mathematical modular products. A claim about a run
still requires faithful modular arithmetic, valid sieve tables, consistent
site tests on shared strips, valid reports and complete composition.
-/

namespace TileOp.StrongTest
open Radial

variable {p n x b d s : Nat}

/-- Look for −1 in the first s residues starting with x. Consecutive
    residues are obtained by squaring. -/
def hasMinusOne (p x : Nat) : Nat → Prop
  | 0 => False
  | s + 1 => x = p - 1 ∨ hasMinusOne p (x * x % p) s

/-- The positive-base convention in miller_rabin_witness_mont_gpu.
    A base at least p with zero remainder is accepted immediately.
    Only a nonzero remainder enters the exponentiation in this case. -/
def passes (p b d s : Nat) : Prop :=
  (p ≤ b ∧ b % p = 0) ∨ b ^ d % p = 1 ∨ hasMinusOne p (b ^ d % p) s

/-- Modulo a prime the only square roots of one are 1 and −1. -/
theorem square_one (hp : IsPrime p) (hx : x < p) (one : x * x % p = 1) :
    x = 1 ∨ x = p - 1 := by
  have pos : 0 < x := by
    by_cases hz : x = 0
    · simp [hz] at one
    · omega
  have h := Nat.dvd_sub_mod (n := p) (x * x)
  have factor : (x - 1) * (x + 1) = x * x - 1 := by
    rw [Nat.sub_mul, Nat.one_mul, Nat.mul_add, Nat.mul_one]
    omega
  rw [one, ← factor, ← Int.ofNat_dvd, Int.natCast_mul, Sieve.prime_dvd_mul hp,
    Int.ofNat_dvd, Int.ofNat_dvd] at h
  rcases h with a | a
  · by_cases le : 1 < x
    · have := Nat.le_of_dvd (by omega) a
      omega
    · omega
  · have := Nat.le_of_dvd (by omega) a
    omega

/-- At the first 1 after a nontrivial chain, the preceding residue must
    have been −1. No condition on how the base was selected is used. -/
theorem chain (hp : IsPrime p) (hx : x < p) (one : x ^ (2 ^ s) % p = 1) :
    x = 1 ∨ hasMinusOne p x s := by
  induction s generalizing x with
  | zero =>
    simp only [Nat.pow_zero, Nat.pow_one, Nat.mod_eq_of_lt hx] at one
    exact .inl one
  | succ s ih =>
    have next : (x * x % p) ^ (2 ^ s) % p = 1 := by
      rw [← Nat.pow_mod, ← Nat.pow_two, ← Nat.pow_mul, Nat.mul_comm 2, ← Nat.pow_succ]
      exact one
    rcases ih (Nat.mod_lt _ (by have := hp.1; omega)) next with eq | rest
    · rcases square_one hp hx eq with a | a
      · exact .inl a
      · exact .inr (.inl a)
    · exact .inr (.inr rest)

/-- For any decomposition and any positive base, one round keeps p. -/
theorem prime_passes (hp : IsPrime p) (positive : 0 < b)
    (split : p - 1 = d * 2 ^ s) : passes p b d s := by
  by_cases div : p ∣ b
  · exact .inl ⟨Nat.le_of_dvd positive div, Nat.mod_eq_zero_of_dvd div⟩
  have e : (b ^ d % p) ^ (2 ^ s) % p = 1 := by
    rw [← Nat.pow_mod, ← Nat.pow_mul, ← split, Overgraph.fermat hp div]
  exact .inr (chain hp (Nat.mod_lt _ (by have := hp.1; omega)) e)

/-- A positive integer has an odd part. -/
theorem parts {n : Nat} (hn : 0 < n) : ∃ d s : Nat, n = d * 2 ^ s ∧ d % 2 = 1 := by
  by_cases odd : n % 2 = 1
  · exact ⟨n, 0, by simp, odd⟩
  obtain ⟨d,s,e,hd⟩ := parts (n := n / 2) (by omega)
  refine ⟨d, s + 1, ?_, hd⟩
  rw [Nat.pow_succ, ← Nat.mul_assoc, ← e]
  omega
termination_by n

private theorem unique {d' s' : Nat} (e : d * 2 ^ s = d' * 2 ^ s')
    (odd : d % 2 = 1) (odd' : d' % 2 = 1) : d = d' ∧ s = s' := by
  induction s generalizing s' with
  | zero =>
    cases s' with
    | zero => simp at e; exact ⟨e,rfl⟩
    | succ j =>
      rw [Nat.pow_succ, ← Nat.mul_assoc] at e
      simp only [Nat.pow_zero, Nat.mul_one] at e
      omega
  | succ i ih =>
    rw [Nat.pow_succ, ← Nat.mul_assoc] at e
    cases s' with
    | zero =>
      simp only [Nat.pow_zero, Nat.mul_one] at e
      omega
    | succ j =>
      rw [Nat.pow_succ, ← Nat.mul_assoc] at e
      obtain ⟨a,b⟩ := ih (s' := j) (by omega)
      exact ⟨a,congrArg Nat.succ b⟩

/-- The first round uses base 2. For the second round the same function
    must be used everywhere. Its hash, period and table size are immaterial. -/
def pair (choose : Nat → Nat) (p : Nat) : Prop :=
  ∃ d s : Nat, p - 1 = d * 2 ^ s ∧ d % 2 = 1 ∧
    passes p 2 d s ∧ passes p (choose p) d s

variable {choose : Nat → Nat}

/-- The two-round predicate agrees with any correctly computed odd part
    and trailing-zero count, including on composite inputs. -/
theorem pair_iff (split : n - 1 = d * 2 ^ s) (odd : d % 2 = 1) :
    pair choose n ↔ passes n 2 d s ∧ passes n (choose n) d s := by
  constructor
  · rintro ⟨d',s',e,h,bases⟩
    obtain ⟨rfl,rfl⟩ := unique (split.symm.trans e) odd h
    exact bases
  · exact fun bases => ⟨d,s,split,odd,bases⟩

theorem keep_prime (positive : ∀ n, 0 < choose n) (hp : IsPrime p) : pair choose p := by
  obtain ⟨d,s,e,odd⟩ := parts (n := p - 1) (by have := hp.1; omega)
  exact ⟨d, s, e, odd, prime_passes hp (by decide) e, prime_passes hp (positive p) e⟩

/-- A literal zero is different from a positive multiple of the prime.
    The guard in the production round does not apply to a literal zero. -/
theorem zero_base : ¬ pair (fun _ => 0) 103 := by
  rw [pair_iff (d := 51) (s := 1) (by decide) (by decide)]
  simp [passes, hasMinusOne]

/-- Multiples need no correctness claim about the table of witnesses. -/
theorem positive_multiple (hp : IsPrime p) (m : Nat) :
    passes p ((m + 1) * p) d s := by
  have h := hp.1
  exact .inl ⟨by rw [Nat.succ_mul]; omega, Nat.mul_mod_left _ _⟩

end TileOp.StrongTest

namespace TileOp.StrongTest
open Radial

variable {p b d s : Nat}

/-- Read one as the first successful residue and −1 as the start or
    a later success. The s=0 case lies outside the production domain. -/
def round (p b d s : Nat) : Prop :=
  if p ≤ b ∧ b % p = 0 then True else
    let x := (b % p) ^ d % p
    x = 1 ∨ x = p - 1 ∨ hasMinusOne p (x * x % p) (s - 1)

/-- For a tested integer n the split obtained from its trailing zeroes
    has at least one squaring in the Fermat chain. Shifting right by s
    yields its odd part. -/
theorem split_shape (domain : Sieve.TestDomain p) (e : p - 1 = d * 2 ^ s) (hd : d % 2 = 1) :
    0 < s ∧ (p - 1) >>> s = d := by
  have odd := domain.2.2.1
  constructor
  · cases s with
    | zero => simp at e; omega
    | succ s => omega
  · rw [Nat.shiftRight_eq_div_pow, e, Nat.mul_div_cancel _ (Nat.pow_pos (by decide))]

theorem round_iff (hs : 0 < s) : round p b d s ↔ passes p b d s := by
  cases s with
  | zero => omega
  | succ n =>
    unfold round passes
    rw [← Nat.pow_mod]
    simp [hasMinusOne]
    grind

variable {choose : Nat → Nat}

/-- The mathematical decision at the two production bases. -/
theorem pair_rounds (domain : Sieve.TestDomain p) (e : p - 1 = d * 2 ^ s)
    (odd : d % 2 = 1) :
    pair choose p ↔ round p 2 d s ∧ round p (choose p) d s := by
  rw [pair_iff e odd, round_iff (split_shape domain e odd).1, round_iff (split_shape domain e odd).1]

/-- A valid list of sieve roots and a fixed rule for the second base.
    Positivity is the only assumption on that rule. -/
structure Screen where
  roots : Nat → Int
  choose : Nat → Nat
  validRoots : Sieve.ValidRoots roots
  positive : ∀ n, 0 < choose n

namespace Screen

variable (c : Screen)

/-- Only the ordinary primality subroutine changes, for either site type. -/
theorem accepts {r R : Int} {z : Point} (h : Sieve.Accepted c.roots IsPrime r R z) :
    Sieve.Accepted c.roots (pair c.choose) r R z := by
  obtain ⟨mask, x, y, lo, hi, test⟩ := h
  refine ⟨mask, x, y, lo, hi, ?_⟩
  rcases test with ⟨axis, three, clear, hp⟩ | ⟨off, two | ⟨one, hp⟩⟩
  · exact .inl ⟨axis, three, clear, keep_prime c.positive hp⟩
  · exact .inr ⟨off, .inl two⟩
  · exact .inr ⟨off, .inr ⟨one, keep_prime c.positive hp⟩⟩

/-- The direction of Sieve.tile_iff needed for a negative, with no
    correctness hypothesis for rejecting composites. -/
theorem tile {r R S C : Nat} (t : Grid.Job r R S) (fits : Sieve.Supported R S C)
    (hr : 100 ≤ r) {z : Point}
    (h : Grid.Halo S C t.col t.row z.1.toNat z.2.toNat ∧ Ring (Oct GPrime) r R z) :
    Sieve.SignedHalo t C z ∧ Sieve.Accepted c.roots (pair c.choose) r R z := by
  obtain ⟨signed, exactSite⟩ := (Sieve.tile_iff (w := z) (test := IsPrime)
    t fits hr c.validRoots (fun _ _ => Iff.rfl)).mpr h
  exact ⟨signed, c.accepts exactSite⟩

variable (a : Annulus)

abbrev sites := Sieve.Accepted c.roots (pair c.choose) a.r a.R
abbrev graph := Grid.octantSurvey (c.sites a) a.K a.r a.R a.S a.C
abbrev Reports := Local.Encoding (c.graph a) a.K a.C

theorem valid : (c.graph a).Valid :=
  Grid.octant_valid (c.sites a) a.radii a.spacing (Grid.margin_spec a.jump).2

/-- Different tiles agree on all common sites, even on false positives.
    This matters since the host identifies contacts by ordinal. -/
theorem same_sites (t : a.Tile) (z : Point) :
    a.screened c.roots (pair c.choose) t z ↔ (c.graph a).point z ∧ (c.graph a).halo t z := by
  constructor
  · rintro ⟨signed,ok⟩
    have x := ok.2.1
    have y := ok.2.2.1
    exact ⟨⟨⟨ok,x,y⟩,ok.2.2.2.1,ok.2.2.2.2.1⟩,
      (Sieve.signed_halo_iff t x (by omega)).mp signed⟩
  · rintro ⟨⟨⟨site,x,y⟩,_,_⟩,halo⟩
    exact ⟨(Sieve.signed_halo_iff t x (by omega)).mpr halo,site⟩

theorem keeps (domain : a.ArithmeticDomain) (z : Point) (hp : a.graph.point z) :
    (c.graph a).point z := by
  obtain ⟨t,h⟩ := a.valid.cover z hp
  have seen := c.tile t domain.fits domain.radius (z := z) ⟨a.valid.inside _ _ h, hp⟩
  exact ((c.same_sites a t z).mp seen).1

/-- For the complete negative implication it suffices to show that
    genuine prime paths still connect the original prime marks. We need
    word-comparison correctness only on the two prime witnesses. -/
theorem host (domain : a.ArithmeticDomain) (hk : a.K ≤ 40) (h : a.crossing) :
    Crossing (c.graph a).hostEdge ((c.graph a).hostMark a.wordInner)
      ((c.graph a).hostMark a.wordOuter) := by
  obtain ⟨p,q,hp,hq,walk⟩ := (gaussian_crosses_iff_octant a.K a.r a.R).mp h
  have enlarged : Crossing (c.graph a).edge a.inner a.outer :=
    ⟨p,q,hp,hq,walk.mono (fun x y e =>
        ⟨c.keeps a domain x e.1,c.keeps a domain y e.2.1,e.2.2⟩)⟩
  obtain ⟨x,y,⟨u,inner,mem⟩,⟨v,outer,mem'⟩,steps⟩ :=
    ((c.graph a).host_iff (c.valid a) (I := a.inner) (O := a.outer)
      (fun w mark => c.keeps a domain w mark.1)
      (fun w mark => c.keeps a domain w mark.1) a.separated).mp enlarged
  have lo := (inner_iff_test inner.1 a.jump domain.collar).mp inner
  have hi := (outer_iff_test outer.1 a.jump domain.collar).mp outer
  exact ⟨x,y,⟨u,(a.word_tests domain.fits hk inner.1).1.mpr lo,mem⟩,
    ⟨v,(a.word_tests domain.fits hk outer.1).2.mpr hi,mem'⟩,steps⟩

end Screen
end TileOp.StrongTest

namespace TileOp.StrongTest.Screen
open Radial

variable (c : Screen) (a : Annulus)

private theorem fits_bitmap (t : a.Tile) (p : Point) (point : (c.graph a).point p)
    (halo : (c.graph a).halo t p) : Local.Bitmap.inBox (a.base t) a.pitch p := by
  have hx : 0 ≤ p.1 := point.1.2.1
  have hy : p.1 ≤ p.2 := point.1.2.2
  change Grid.Halo a.S a.C t.col t.row p.1.toNat p.2.toNat at halo
  unfold Grid.Halo Grid.WideBand at halo
  rw [Nat.succ_mul, Nat.succ_mul] at halo
  simp only [Local.Bitmap.inBox, Annulus.base, Annulus.pitch]
  omega

/-- Existence of an encoding, independently of whether it fits the fixed
    buffers. Use the canonical row-major bitmaps and ordered contacts. -/
noncomputable def encoding : c.Reports a := by
  classical
  refine Local.canonicalEncoding (c.graph a) (c.valid a) rfl a.C
    (fun t => Local.Bitmap.ofSquare _ (a.base t) a.pitch (Nat.zero_lt_succ _)
      (fun p h => c.fits_bitmap a t p h.1 h.2))
    (fun t f => Local.Bitmap.ofSquare _ (a.base t) a.pitch (Nat.zero_lt_succ _)
      (fun p h => c.fits_bitmap a t p h.1 ((c.valid a).strip_inside t f p h.2)))
    (fun _ f => Annulus.axes f) a.reference ?_ (fun t f u g h => (a.aligned t f u g h).1)
  intro _ f p q eq
  cases f <;> simp [Annulus.axes, Prod.swap_inj] at eq <;> exact eq

/-- Both the full halo and all four strip bitmaps are built from the
    two-round point test. -/
theorem masks (t : a.Tile) :
    a.mask t (a.screened c.roots (pair c.choose) t) = ((c.encoding a).bits t).bits ∧
    ∀ f, a.mask t (fun p => a.screened c.roots (pair c.choose) t p ∧
      (c.graph a).strip t f p) = ((c.encoding a).strips t f).bits := by
  classical
  have same (P : Point → Prop) (d : DecidablePred P) :
      a.mask t P = @Local.Bitmap.mask P d (a.base t) a.pitch := by
    unfold Annulus.mask
    exact congrArg (fun e => @Local.Bitmap.mask P e (a.base t) a.pitch)
      (Subsingleton.elim _ _)
  have eq : a.screened c.roots (pair c.choose) t =
      (fun p => (c.graph a).point p ∧ (c.graph a).halo t p) := by
    funext p
    exact propext (c.same_sites a t p)
  rw [eq]
  refine ⟨same (fun p => (c.graph a).point p ∧ (c.graph a).halo t p) inferInstance, ?_⟩
  intro f
  have strip : (fun p => ((c.graph a).point p ∧ (c.graph a).halo t p) ∧
      (c.graph a).strip t f p) = (fun p => (c.graph a).point p ∧ (c.graph a).strip t f p) := by
    funext p
    exact propext ⟨fun h => ⟨h.1.1, h.2⟩,
      fun h => ⟨⟨h.1, (c.valid a).strip_inside t f p h.2⟩, h.2⟩⟩
  change a.mask t (fun p => ((c.graph a).point p ∧ (c.graph a).halo t p) ∧
    (c.graph a).strip t f p) = _
  rw [strip]
  exact same (fun p => (c.graph a).point p ∧ (c.graph a).strip t f p) inferInstance

variable (A : c.Reports a) (prior : a.Tile → Prop)

/-- The same 256-byte layout and two-limb word tests as in §A.4. -/
noncomputable def packets : a.Tile → Local.Packet.Wire :=
  A.emit a.wordInner a.wordOuter (c.valid a) Annulus.face prior

/-- Actual capacities are obligations for the enlarged graph. A negative
    obtained after overflow or a partial scan has no role here. -/
theorem complete (domain : a.ArithmeticDomain) (hk : a.K ≤ 40)
    (ok : ∀ t, Local.Packet.accepted (c.packets a A prior t))
    (cross : a.crossing) :
    (a.decoded (c.packets a A prior) a.columns).span := by
  classical
  let w := c.packets a A prior
  let B := A.densify a.wordInner a.wordOuter (c.valid a)
  let pick : (c.graph a).Host → B.Node :=
    fun u => Classical.choose (B.host_surj (c.valid a) rfl a.bound u)
  have selected (u) : B.host (pick u) = u :=
    Classical.choose_spec (B.host_surj (c.valid a) rfl a.bound u)
  have entry (z : B.Node) : Local.Packet.occurs Annulus.face (w z.tile) z.label :=
    (A.emit_node_at a.wordInner a.wordOuter (c.valid a) Annulus.face prior rfl
      Annulus.all_faces z.tile (ok z.tile) z.label).mpr ⟨z,rfl,rfl⟩
  let f : (c.graph a).Host → a.Entry w :=
    fun u => ⟨(pick u).tile,(pick u).label,entry (pick u)⟩
  have step (u v) (e : (c.graph a).hostEdge u v) : a.matched w (f u) (f v) := by
    apply (A.emit_edge_at a.wordInner a.wordOuter (c.valid a) Annulus.face prior rfl
      Annulus.all_faces (pick u) (pick v) (ok _) (ok _)).mpr
    apply (B.host_edge (c.valid a) rfl a.bound _ _).mpr
    rw [selected, selected]
    exact e
  obtain ⟨u,v,hi,ho,walk⟩ := c.host a domain hk cross
  unfold Annulus.decoded
  apply (Frontier.complete _ _ _ _ (fun z => Grid.Job.col_lt a.radii a.side z.tile)).mpr
  refine ⟨f u, f v, ?_, ?_, walk.map f (fun x y e => .single (step x y e))⟩
  · apply (A.emit_marks_at a.wordInner a.wordOuter (c.valid a) Annulus.face prior
      (pick u) (ok _)).1.mpr
    apply (B.host_mark (c.valid a) rfl a.bound _ _).mpr
    rw [selected]
    exact hi
  · apply (A.emit_marks_at a.wordInner a.wordOuter (c.valid a) Annulus.face prior
      (pick v) (ok _)).2.mpr
    apply (B.host_mark (c.valid a) rfl a.bound _ _).mpr
    rw [selected]
    exact ho

variable (w : a.Tile → Local.Packet.Wire)

/-- A negative on the actual reported bytes implies absence of a Gaussian
    crossing when those bytes are faithful to the common two-round test.
    We never need its converse or a list of all strong pseudoprimes. -/
theorem negative (domain : a.ArithmeticDomain) (hk : a.K ≤ 40)
    (copy : ∀ t, w t = c.packets a A prior t)
    (ok : ∀ t, Local.Packet.accepted (w t)) (no : ¬ (a.decoded w a.columns).span) :
    ¬ a.crossing := by
  rw [funext copy] at ok no
  exact fun path => no (c.complete a A prior domain hk ok path)

/-- The strict origin bound needs no assertion that the two-base table
    detects every composite. -/
theorem barrier (domain : a.ArithmeticDomain) (hk : a.K ≤ 40)
    (copy : ∀ t, w t = c.packets a A prior t)
    (ok : ∀ t, Local.Packet.accepted (w t)) (no : ¬ (a.decoded w a.columns).span)
    {z : Point} (h : OriginReach GPrime a.K z) :
    ¬ SqrtSumLE ((a.R : Int) ^ 2) (normSq z) a.K :=
  strict_barrier a.jump (Int.natCast_pos.mpr a.inner_pos) (Int.ofNat_lt.mpr a.radii)
    (width_for_barrier a.width) (c.negative a A prior w domain hk copy ok no) h

end TileOp.StrongTest.Screen
