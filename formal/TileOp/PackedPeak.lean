import TileOp.Source32
import TileOp.LargeExamples

/-!
# The high 48 bits of a tile maximum at K = 34

A 256 by 256 tile needs one byte per coordinate. That leaves 48 bits
for a squared norm that can take 50 bits. Which two bits can we spare?

Outside the small central disk the low bits of every Gaussian prime's
squared norm are 01. This includes the axes. Drop those bits, keep the
two coordinate bytes, and use unsigned comparison. Zero still denotes
an empty group. At the proposed endpoint the sign bit is set.

This file proves the arithmetic of the format. It assumes no search
result and makes no assertion that a particular group was visited.
-/

namespace TileOp.PackedPeak

open Radial Source32.Census

/-! ## The word format

The word calculation only needs two byte bounds, a nonzero high field
and the residue class. No primality assumption enters this part.
-/

structure Valid (n a b : Nat) : Prop where
  lower : 4 ≤ n
  upper : n < 2^50
  bits : n%4 = 1
  x : a < 256
  y : b < 256

def encode (n a b : Nat) : UInt64 :=
  ((UInt64.ofNat n >>> 2) <<< 16) ||| (UInt64.ofNat a <<< 8) ||| UInt64.ofNat b

def decode (w : UInt64) : UInt64 :=
  if w = 0 then 0 else ((w >>> 16) <<< 2) ||| 1

def position (w : UInt64) : UInt32 := (w &&& 65535).toUInt32
def byteX (w : UInt64) : UInt32 := position w >>> 8
def byteY (w : UInt64) : UInt32 := position w &&& 255

variable {n a b m c d : Nat}

/-- None of the left shifts wraps. The three fields are disjoint. -/
theorem value (h : Valid n a b) :
    (encode n a b).toNat = n / 4 * 65536 + a * 256 + b := by
  obtain ⟨_,hi,_,hx,hy⟩ := h
  simp only [encode,UInt64.toNat_or,UInt64.toNat_shiftLeft,UInt64.toNat_shiftRight,
    UInt64.toNat_ofNat']
  change (((((n % 2^64) >>> 2) <<< 16) % 2^64 |||
    (((a % 2^64) <<< 8) % 2^64)) ||| b % 2^64) = _
  have top : ((n / 4) <<< 16) < 2^64 := by rw [Nat.shiftLeft_eq]; omega
  have mid : (a <<< 8) < 2^64 := by rw [Nat.shiftLeft_eq]; omega
  have low : (a <<< 8) + b < 2^16 := by rw [Nat.shiftLeft_eq]; omega
  rw [Nat.mod_eq_of_lt (show n < 2^64 by omega),
    Nat.mod_eq_of_lt (show a < 2^64 by omega),Nat.mod_eq_of_lt (show b < 2^64 by omega),
    Nat.shiftRight_eq_div_pow,show 2^2 = (4 : Nat) by decide,Nat.mod_eq_of_lt top,Nat.mod_eq_of_lt mid,
    Nat.or_assoc,← Nat.shiftLeft_add_eq_or_of_lt (show b < 2^8 from hy),
    ← Nat.shiftLeft_add_eq_or_of_lt low,Nat.shiftLeft_eq,Nat.shiftLeft_eq,Nat.add_assoc]

theorem positive (h : Valid n a b) : 0 < encode n a b := by
  rw [UInt64.lt_iff_toNat_lt,value h]
  have := h.lower
  change 0 < n / 4 * 65536 + a * 256 + b
  omega

theorem nonzero (h : Valid n a b) : encode n a b ≠ 0 := by
  have hp := positive h
  intro eq
  rw [eq] at hp
  contradiction

theorem position_eq (w : UInt64) : (position w).toNat = w.toNat % 65536 := by
  rw [position,UInt64.toNat_toUInt32,UInt64.toNat_and]
  change (w.toNat &&& (2^16-1)) % 2^32 = _
  rw [Nat.and_two_pow_sub_one_eq_mod]
  omega

theorem decode_eq {w : UInt64} (nz : w ≠ 0) :
    (decode w).toNat = w.toNat / 65536 * 4 + 1 := by
  rw [decode,if_neg nz,UInt64.toNat_or,UInt64.toNat_shiftLeft,UInt64.toNat_shiftRight,
    Nat.shiftRight_eq_div_pow]
  change (((w.toNat / 65536) <<< 2) % 2^64 ||| 1) = _
  have fit : ((w.toNat / 65536) <<< 2) < 2^64 := by
    rw [Nat.shiftLeft_eq]
    have : w.toNat < 2^64 := w.toNat_lt_size
    omega
  rw [Nat.mod_eq_of_lt fit,← Nat.shiftLeft_add_eq_or_of_lt (by decide : 1 < 2^2),
    Nat.shiftLeft_eq]

theorem unpack (h : Valid n a b) :
    (decode (encode n a b)).toNat = n ∧
    (byteX (encode n a b)).toNat = a ∧ (byteY (encode n a b)).toNat = b := by
  rw [decode_eq (nonzero h),byteX,byteY,UInt32.toNat_shiftRight,UInt32.toNat_and,
    position_eq,value h,Nat.shiftRight_eq_div_pow]
  have mask (v : Nat) : v &&& (255 : UInt32).toNat = v%256 :=
    Nat.and_two_pow_sub_one_eq_mod v 8
  rw [mask,show (8 : UInt32).toNat % 32 = 8 by decide]
  obtain ⟨_,_,bits,hx,hy⟩ := h
  omega

/-- Even for hypothetical ties, unsigned comparison uses n first,
    then the first coordinate byte, then the second. -/
theorem order (h : Valid n a b) (g : Valid m c d) :
    encode n a b ≤ encode m c d ↔
      n < m ∨ (n = m ∧ (a < c ∨ (a = c ∧ b ≤ d))) := by
  rw [UInt64.le_iff_toNat_le,value h,value g]
  obtain ⟨_,_,_,_,_⟩ := h
  obtain ⟨_,_,_,_,_⟩ := g
  omega

/-! ## Why every prime in the shell fits

The exception of norm two lies inside the starting disk. The axis
case uses the square of a rational prime congruent to 3 modulo 4.
-/

variable {p q : Point}

def Site (p : Point) : Prop := Ring (Oct GPrime) 101 24289458 p

theorem residue (hp : GPrime p) (lo : 101^2 ≤ normSq p) : normSq p % 4 = 1 := by
  have := Boundary.gprime_norm hp
  omega

theorem valid (hp : Site p) :
    Valid (normSq p).toNat (p.1.toNat % 256) (p.2.toNat % 256) := by
  have bits := residue hp.1.1 hp.2.1
  have lo := hp.2.1
  have hi := hp.2.2
  constructor <;> omega

theorem guard (hp : Site p) : (UInt64.ofNat (normSq p).toNat &&& 3) = 1 := by
  have h := valid hp
  have := h.upper
  apply UInt64.toNat.inj
  rw [UInt64.toNat_and,UInt64.toNat_ofNat',Nat.mod_eq_of_lt (by omega)]
  change ((normSq p).toNat &&& (2^2-1)) = 1
  rw [Nat.and_two_pow_sub_one_eq_mod]
  exact h.bits

def key (p : Point) : UInt64 :=
  encode (normSq p).toNat (p.1.toNat % 256) (p.2.toNat % 256)

theorem norm (hp : Site p) : ((decode (key p)).toNat : Int) = normSq p := by
  rw [key,(unpack (valid hp)).1,Int.toNat_of_nonneg (normSq_nonneg p)]

/-- Within the folded prime set, equal norms already force equal points. -/
theorem key_le (hp : Site p) (hq : Site q) :
    key p ≤ key q ↔ normSq p ≤ normSq q := by
  by_cases same : normSq p = normSq q
  · have := OctantCount.norm_unique hp.1 hq.1 same
    subst q
    simp
  rw [key,key,order (valid hp) (valid hq)]
  have := normSq_nonneg p
  have := normSq_nonneg q
  omega

theorem key_eq (hp : Site p) (hq : Site q) : key p = key q ↔ p = q := by
  refine ⟨fun eq => OctantCount.norm_unique hp.1 hq.1 ?_,congrArg key⟩
  rw [← norm hp,← norm hq,eq]

/-! ## Recover the global coordinates

Ownership is half-open for the census. Thus an offset is the remainder
on division by 256, even at a shared tile edge. The decoded coordinates
are reconstructed in unsigned 32-bit arithmetic.
-/

def restore (i j : Nat) (w : UInt64) : Point :=
  ((UInt32.ofNat i * 256 + byteX w).toNat,(UInt32.ofNat j * 256 + byteY w).toNat)

variable {s : Annulus} {t : s.Tile}

theorem site_of_annulus (inner : 101 ≤ s.r) (outer : s.R ≤ 24289458)
    (hp : s.graph.point p) : Site p :=
  ⟨hp.1,Int.le_trans (sq_mono (by decide) (Int.ofNat_le.mpr inner)) hp.2.1,
    Int.le_trans hp.2.2 (sq_mono (Int.natCast_nonneg _) (Int.ofNat_le.mpr outer))⟩

theorem owned_key (side : s.S = 256) (owned : Owns s t p) :
    key p = encode (normSq p).toNat (p.1.toNat - t.col*256) (p.2.toNat - t.row*256) := by
  obtain ⟨x,y⟩ := (owns_iff s).mp owned
  simp only [side] at x y
  rw [key,x,y]
  congr 1 <;> omega

private theorem coordinate {v : Int} {i : Nat} {u : UInt32}
    (low : 0 ≤ v) (high : v ≤ 24289458) (tile : i = v.toNat/256)
    (byte : u.toNat = v.toNat%256) :
    ((UInt32.ofNat i * 256 + u).toNat : Int) = v := by
  rw [UInt32.toNat_add,UInt32.toNat_mul,UInt32.toNat_ofNat',byte,
    show (256 : UInt32).toNat = 256 by decide]
  omega

theorem restore_owned (side : s.S = 256) (hp : Site p) (owned : Owns s t p) :
    restore t.col t.row (key p) = p := by
  obtain ⟨x,y⟩ := (owns_iff s).mp owned
  simp only [side] at x y
  have left := hp.1.2.1
  have right := hp.1.2.2
  have high : p.2 ≤ 24289458 := by
    have h := hp.2.2
    have := sq_nonneg p.1
    unfold normSq at h
    exact (abs_bound_of_sq_le (by decide : (0 : Int) ≤ 24289458)
      (by omega : p.2^2 ≤ 24289458^2)).2
  obtain ⟨_,a,b⟩ := unpack (valid hp)
  exact Prod.ext (coordinate left (by omega) x a) (coordinate (by omega) high y b)

/-! ## Taking a maximum

The next statements apply to every order of the list, including
repeated candidates. A nonempty group must supply a winning point.
-/

def maximum (xs : List Point) : UInt64 := xs.foldr (fun p w => max (key p) w) 0

private theorem max_le (u v w : UInt64) : max u v ≤ w ↔ u ≤ w ∧ v ≤ w := by
  change (if u ≤ v then v else u) ≤ w ↔ _
  split <;> simp only [UInt64.le_iff_toNat_le] at * <;> omega

theorem maximum_le (xs : List Point) (w : UInt64) :
    maximum xs ≤ w ↔ ∀ p ∈ xs, key p ≤ w := by
  induction xs with
  | nil => exact ⟨fun _ p hp => False.elim (List.not_mem_nil hp),fun _ => Nat.zero_le w.toNat⟩
  | cons p ps ih =>
    change max (key p) (maximum ps) ≤ w ↔ _
    rw [max_le,ih]
    simp

variable {xs : List Point}

theorem maximum_zero (ok : ∀ p ∈ xs, Site p) : maximum xs = 0 ↔ xs = [] := by
  constructor
  · intro zero
    cases xs with
    | nil => rfl
    | cons p ps =>
      have h := (maximum_le (p::ps) 0).mp (by rw [zero]; exact UInt64.le_refl _) p List.mem_cons_self
      exact False.elim ((UInt64.not_le.mpr (positive (valid (ok p List.mem_cons_self)))) h)
  · rintro rfl
    rfl

private theorem attained (xs : List Point) :
    maximum xs = 0 ∨ ∃ p ∈ xs, maximum xs = key p := by
  induction xs with
  | nil => exact .inl rfl
  | cons p ps ih =>
    have step : maximum (p::ps) = if key p ≤ maximum ps then maximum ps else key p := rfl
    rw [step]
    split
    · rcases ih with zero | ⟨z,hz,wins⟩
      · exact .inl zero
      · exact .inr ⟨z,List.mem_cons_of_mem _ hz,wins⟩
    · exact .inr ⟨p,List.mem_cons_self,rfl⟩

theorem winner (ok : ∀ p ∈ xs, Site p) (ne : xs ≠ []) :
    ∃ p ∈ xs, maximum xs = key p ∧ ∀ q ∈ xs, normSq q ≤ normSq p := by
  obtain ⟨p,hp,wins⟩ := (attained xs).resolve_left (fun h => ne ((maximum_zero ok).mp h))
  have bound := (maximum_le xs (key p)).mp (by rw [wins]; exact UInt64.le_refl _)
  exact ⟨p,hp,wins,fun q hq => (key_le (ok q hq) (ok p hp)).mp (bound q hq)⟩

/-- A single tile knows both indices. Its decoded peak is a member of
    the group, its norm is correct and no group member lies farther out. -/
theorem peak (side : s.S = 256) (ok : ∀ p ∈ xs, Site p ∧ Owns s t p) (ne : xs ≠ []) :
    let w := maximum xs
    let z := restore t.col t.row w
    w ≠ 0 ∧ z ∈ xs ∧ ((decode w).toNat : Int) = normSq z ∧
      ∀ q ∈ xs, normSq q ≤ normSq z := by
  obtain ⟨p,hp,eq,highest⟩ := winner (fun q h => (ok q h).1) ne
  obtain ⟨site,owned⟩ := ok p hp
  dsimp only
  rw [eq,restore_owned side site owned]
  exact ⟨nonzero (valid site),hp,norm site,highest⟩

/-! ## A concrete overflow and an unsigned comparison

The two inputs below test the arithmetic. There is no assumption
that the sites are connected or even belong to the same tile.
-/

def endpoint : Point := (3587889,24023000)
def control : Point := (0,5200567)

theorem endpoint_site : Site endpoint :=
  ⟨⟨(gprime_fold _).mpr LargeExamples.k34.1,by decide,by decide⟩,by decide,by decide⟩

private def p2 := Lucas.certify 2 1 [] rfl
private def p3 := Lucas.certify 3 2 [p2] rfl
private def p7 := Lucas.certify 7 3 [p2, p3] rfl
private def p19 := Lucas.certify 19 2 [p2, p3, p3] rfl
private def p5200567 := Lucas.certify 5200567 7 [p2, p3, p7, p7, p7, p7, p19, p19] rfl

theorem control_site : Site control :=
  ⟨⟨.inr (.inl ⟨rfl,p5200567.certified,by decide⟩),by decide,by decide⟩,by decide,by decide⟩

def oldKey (p : Point) : UInt64 :=
  (UInt64.ofNat (normSq p).toNat <<< 16) ||| (UInt64.ofNat (p.1.toNat%256) <<< 8) |||
    UInt64.ofNat (p.2.toNat%256)

theorem overflow :
    normSq endpoint = 589977476476321 ∧
    2^64 ≤ (normSq endpoint).toNat * 65536 ∧
    (oldKey endpoint >>> 16).toNat = 27027523055009 ∧
    ((oldKey endpoint >>> 16).toNat : Int) ≠ normSq endpoint := by decide +kernel

theorem endpoint_word :
    key endpoint = 0x8625357a4b6831d8 ∧
    byteX (key endpoint) = 49 ∧ byteY (key endpoint) = 216 ∧
    restore 14015 93839 (key endpoint) = endpoint ∧
    decode (key endpoint) = 589977476476321 := by decide +kernel

theorem comparison :
    normSq control = 27045897121489 ∧ normSq control < normSq endpoint ∧
    oldKey endpoint < oldKey control ∧
    (key endpoint).toInt64 < (key control).toInt64 ∧
    key control < key endpoint := by decide +kernel

end TileOp.PackedPeak
