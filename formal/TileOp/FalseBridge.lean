import TileOp.CudaMontgomery

/-!
# One composite joins two isolated Gaussian primes

P and Q are Gaussian primes. Neither has another Gaussian prime within
one jump at K = 40. Yet each can jump to Z, whose composite norm survives
the sieve and the first strong probable-prime round. In the graph after
that round the component consists of exactly P, Z and Q.

For the second round we check the unsigned hash and the arithmetic at
base 491. Identifying the table used for a particular run requires the
entry at slot 70807. The rest of the table is irrelevant to the
rejection at Z. This example concerns a local change in connectivity.
-/

namespace TileOp.FalseBridge
open Radial Lucas

def P : Point := (175926685,836802526)
def Z : Point := (175926686,836802521)
def Q : Point := (175926691,836802520)

abbrev inner : Int := 855000001
abbrev outer : Int := 855262145
abbrev n : Nat := 731188657998898037
abbrev d : Nat := 182797164499724509

def Trio (p : Point) := p = P ∨ p = Z ∨ p = Q

instance (p : Point) : Decidable (Trio p) := by unfold Trio; infer_instance

variable {p q : Point} {f : Nat → Int}

theorem distances : distSq P Z = 26 ∧ distSq Z Q = 26 ∧ distSq P Q = 72 := by decide

theorem norms :
    normSq P = 731188666015069901 ∧ normSq Z = n ∧ normSq Q = 731188658084559881 := by
  decide

theorem geometry (h : Trio p) :
    0 < p.1 ∧ p.1 < p.2 ∧ inner^2 ≤ normSq p ∧ normSq p ≤ outer^2 ∧
    normSq p % 4 = 1 ∧ Sieve.Fits p := by
  unfold Sieve.Fits
  rcases h with rfl | rfl | rfl <;> decide

theorem neither_collar (h : Trio p) :
    ¬ SqrtSumLE (normSq p) (inner^2) 40 ∧ ¬ SqrtSumLE (outer^2) (normSq p) 40 := by
  rcases h with rfl | rfl | rfl <;> decide

/-! ## Certify both endpoint norms and both factors of the middle norm -/

set_option maxRecDepth 4096

private def p2 := certify 2 1 [] rfl
private def p3 := certify 3 2 [p2] rfl
private def p5 := certify 5 2 [p2, p2] rfl
private def p7 := certify 7 3 [p2, p3] rfl
private def p11 := certify 11 2 [p2, p5] rfl
private def p13 := certify 13 2 [p2, p2, p3] rfl
private def p23 := certify 23 5 [p2, p11] rfl
private def p31 := certify 31 3 [p2, p3, p5] rfl
private def p41 := certify 41 6 [p2, p2, p2, p5] rfl
private def p53 := certify 53 2 [p2, p2, p13] rfl
private def p97 := certify 97 5 [p2, p2, p2, p2, p2, p3] rfl
private def p127 := certify 127 3 [p2, p3, p3, p7] rfl
private def p131 := certify 131 2 [p2, p5, p13] rfl
private def p197 := certify 197 2 [p2, p2, p7, p7] rfl
private def p337 := certify 337 10 [p2, p2, p2, p2, p3, p7] rfl
private def p1489 := certify 1489 14 [p2, p2, p2, p2, p3, p31] rfl
private def p2269 := certify 2269 2 [p2, p2, p3, p3, p3, p3, p7] rfl
private def p7621 := certify 7621 2 [p2, p2, p3, p5, p127] rfl
private def p27581 := certify 27581 2 [p2, p2, p5, p7, p197] rfl
private def p55163 := certify 55163 2 [p2, p27581] rfl
private def p91453 := certify 91453 6 [p2, p2, p3, p7621] rfl
private def p192571 := certify 192571 3 [p2, p3, p5, p7, p7, p131] rfl
private def p9046733 := certify 9046733 3 [p2, p2, p41, p55163] rfl
private def p27668863 := certify 27668863 3 [p2, p3, p3, p13, p23, p53, p97] rfl
private def p166013179 := certify 166013179 14 [p2, p3, p27668863] rfl
private def p80823503689 := certify 80823503689 13 [p2, p2, p2, p3, p41, p1489, p55163] rfl
private def p1972453914257 := certify 1972453914257 3 [p2, p2, p2, p2, p7, p91453, p192571] rfl
private def p8056287550513 := certify 8056287550513 7
    [p2, p2, p2, p2, p3, p3, p337, p166013179] rfl
private def p731188658084559881 := certify 731188658084559881 3
    [p2, p2, p2, p5, p2269, p8056287550513] rfl
private def p731188666015069901 := certify 731188666015069901 2
    [p2, p2, p5, p5, p11, p337, p1972453914257] rfl

theorem prime_P : GPrime P := .inl ⟨by decide,by decide,p731188666015069901.certified⟩

theorem prime_Q : GPrime Q := .inl ⟨by decide,by decide,p731188658084559881.certified⟩

theorem factorization : n = 9046733 * 80823503689 ∧ IsPrime 9046733 ∧ IsPrime 80823503689 :=
  ⟨by decide,p9046733.certified,p80823503689.certified⟩

theorem composite : ¬ IsPrime n := by
  intro prime
  have h := prime.2 9046733 (by decide)
  exact (by decide : ¬ (9046733 = 1 ∨ 9046733 = n)) h

theorem not_prime_Z : ¬ GPrime Z := by
  rintro (⟨_,_,h⟩ | ⟨h,_⟩ | ⟨h,_⟩)
  · exact composite h
  · contradiction
  · contradiction

/-- Neither prime factor is within the trial-division range. -/
theorem screened : Sieve.Screened n := by
  intro a prime small divides
  rw [factorization.1,← Int.ofNat_dvd,Int.natCast_mul,Sieve.prime_dvd_mul prime,
    Int.ofNat_dvd,Int.ofNat_dvd] at divides
  have lo := prime.1
  rcases divides with h | h
  · have := factorization.2.1.2 a h
    omega
  · have := factorization.2.2.2 a h
    omega

theorem sieve_Z (valid : Sieve.ValidRoots f) : Sieve.Candidate f Z :=
  (Sieve.off_axis_iff valid (by decide)).mpr screened

theorem domain : Sieve.TestDomain n :=
  (Sieve.off_axis_input Sieve.valid_findRoot (by decide : 100 ≤ inner)
    (by decide : inner^2 ≤ normSq Z) (geometry (p := Z) (by decide)).2.2.2.2.2
    (by decide) (sieve_Z Sieve.valid_findRoot)).2.2

theorem hash :
    CudaMontgomery.hash (UInt64.ofNat n) = 0x2dc7aa5f6a851497 ∧
    CudaMontgomery.index (UInt64.ofNat n) = 70807 := by decide +kernel

theorem split : n-1 = d*2^2 ∧ d%2 = 1 := by decide

theorem device_split :
    CudaMontgomery.count (UInt64.ofNat n) = 2 ∧
    CudaMontgomery.exponent (UInt64.ofNat n) = d :=
  (CudaMontgomery.split_eq domain split.1 split.2).2

/-! ## The two rounds

Start with the residue at the odd exponent d. One squaring reaches
the other possible −1 in a strong test. Squaring once more gives the
Fermat residue at n−1.
-/

def Chain (base x y z : Nat) : Prop :=
  base^d % n = x ∧ x*x % n = y ∧ y*y % n = z

theorem base_two : Chain 2 44833307403772364 (n-1) 1 := by
  unfold Chain
  rw [← residue_eq 64 n 2 d (by decide)]
  decide +kernel

theorem base_491 : Chain 491 99513505495078874 116491595214908711 248853044482974190 := by
  unfold Chain
  rw [← residue_eq 64 n 491 d (by decide)]
  decide +kernel

theorem passes_two : StrongTest.passes n 2 d 2 := by
  simp only [StrongTest.passes,StrongTest.hasMinusOne,base_two.1]
  decide

theorem fails_491 : ¬ StrongTest.passes n 491 d 2 := by
  simp only [StrongTest.passes,StrongTest.hasMinusOne,base_491.1]
  decide

/-- Only one word of the supplied table matters for this norm. -/
theorem selected {table : CudaMontgomery.Table} (slot : table 70807 = 491) :
    CudaMontgomery.selected table n = 491 := by
  rw [CudaMontgomery.selected,hash.2,slot]
  rfl

theorem rejected {table : CudaMontgomery.Table} (slot : table 70807 = 491) :
    ¬ CudaMontgomery.pair table n := by
  rw [CudaMontgomery.pair_eq _ domain,StrongTest.pair_iff split.1 split.2,selected slot]
  exact fun h => fails_491 h.2

theorem device_rounds :
    CudaMontgomery.round (UInt64.ofNat n) 2 d 2 ∧
    ¬ CudaMontgomery.round (UInt64.ofNat n) 491 d 2 := by
  have dom := (CudaMontgomery.device_domain domain).2
  rw [CudaMontgomery.round_eq dom,CudaMontgomery.round_eq dom,
    StrongTest.round_iff (by decide),StrongTest.round_iff (by decide)]
  exact ⟨passes_two,fails_491⟩

/-- Stop after the strong test at base 2. -/
def First (m : Nat) : Prop :=
  ∃ e k : Nat, m-1 = e*2^k ∧ e%2 = 1 ∧ StrongTest.passes m 2 e k

theorem first_Z : First n := ⟨d,2,split.1,split.2,passes_two⟩

theorem prime_first {m : Nat} (hp : IsPrime m) : First m := by
  obtain ⟨e,k,eq,odd⟩ := StrongTest.parts (n := m-1) (by have := hp.1; omega)
  exact ⟨e,k,eq,odd,StrongTest.prime_passes hp (by decide) eq⟩

/-- A successful strong round at base 2 implies the ordinary Fermat
    equality here. This lets one local enumeration exclude every other
    neighbor for the prime graph and for both strong tests. -/
private theorem square_chain {m x k : Nat} (large : 2 < m)
    (h : x = 1 ∨ StrongTest.hasMinusOne m x k) : x^(2^k) % m = 1 := by
  induction k generalizing x with
  | zero =>
    rw [StrongTest.hasMinusOne] at h
    obtain rfl := h.resolve_right id
    simp [Nat.mod_eq_of_lt (by omega : 1 < m)]
  | succ k ih =>
    have next : x*x % m = 1 ∨ StrongTest.hasMinusOne m (x*x % m) k := by
      rw [StrongTest.hasMinusOne] at h
      rcases h with rfl | rfl | more
      · exact .inl (by simpa using Nat.mod_eq_of_lt (by omega : 1 < m))
      · left
        have eq : (m-1)*(m-1) = 1 + (m-2)*m := by
          obtain ⟨a,rfl⟩ : ∃ a, m = a+2 := ⟨m-2,by omega⟩
          simp only [Nat.add_sub_cancel,Nat.succ_sub_one]
          grind
        rw [eq,Nat.add_mul_mod_self_right,Nat.mod_eq_of_lt (by omega)]
      · exact .inr more
    have done := ih next
    rw [← Nat.pow_mod,← Nat.pow_two,← Nat.pow_mul,Nat.mul_comm 2,← Nat.pow_succ] at done
    exact done

theorem first_fermat {m : Nat} (large : 2 < m) (h : First m) : Overgraph.Fermat m := by
  obtain ⟨e,k,splitAt,_,test⟩ := h
  have ok := square_chain large (test.resolve_left (by omega))
  rw [← Nat.pow_mod,← Nat.pow_mul,← splitAt] at ok
  exact ok

/-- The single round really is the first half of the unsigned-word
    model. Repeating that same round would give the same answer. -/
theorem first_word {m : Nat} (domain : Sieve.TestDomain m) :
    First m ↔ CudaMontgomery.round (UInt64.ofNat m) 2
      (CudaMontgomery.exponent (UInt64.ofNat m)) (CudaMontgomery.count (UInt64.ofNat m)) := by
  have same : First m ↔ CudaMontgomery.pair (fun _ => 2) m := by
    rw [CudaMontgomery.pair_eq _ domain]
    constructor
    · rintro ⟨e,k,eq,odd,ok⟩
      exact ⟨e,k,eq,odd,ok,ok⟩
    · rintro ⟨e,k,eq,odd,ok,_⟩
      exact ⟨e,k,eq,odd,ok⟩
  rw [same]
  exact and_self_iff

/-! ## Check all possible neighbors, including those of Z

There are 256 sites in the union of the three closed disks. A jump
changes each coordinate by at most six. The centers span six units
in each coordinate, so a 19 by 19 square suffices in the full plane.
-/

private def point (i : Nat) : Point :=
  (175926679 + ((i%19 : Nat) : Int),836802514 + ((i/19 : Nat) : Int))

def sites : List Point :=
  ((List.range 361).map point).filter fun z =>
    decide (distSq P z ≤ 40 ∨ distSq Z z ≤ 40 ∨ distSq Q z ≤ 40)

private theorem centers (h : Trio p) :
    175926685 ≤ p.1 ∧ p.1 ≤ 175926691 ∧ 836802520 ≤ p.2 ∧ p.2 ≤ 836802526 := by
  rcases h with rfl | rfl | rfl <;> decide

theorem mem_sites : q ∈ sites ↔ ∃ p, Trio p ∧ distSq p q ≤ 40 := by
  rw [sites,List.mem_filter,decide_eq_true_eq]
  constructor
  · rintro ⟨_,h | h | h⟩
    · exact ⟨P,by decide,h⟩
    · exact ⟨Z,by decide,h⟩
    · exact ⟨Q,by decide,h⟩
  · rintro ⟨p,h,distance⟩
    have := centers h
    have := bounds_of_distSq (C := 6) (by decide) (by decide) distance
    let x := (q.1 - 175926679).toNat
    let y := (q.2 - 836802514).toNat
    have hx : x < 19 := by unfold x; omega
    have hy : y < 19 := by unfold y; omega
    constructor
    · refine List.mem_map.mpr ⟨x + 19*y,List.mem_range.mpr (by omega),?_⟩
      unfold point x y
      apply Prod.ext <;> dsimp <;> omega
    · rcases h with rfl | rfl | rfl <;> simp [distance]

theorem distinct : sites.Nodup := by
  unfold sites List.Nodup
  apply List.Pairwise.filter
  apply List.pairwise_map.mpr
  apply List.pairwise_lt_range.imp
  intro i j lt eq
  have hx := congrArg Prod.fst eq
  have hy := congrArg Prod.snd eq
  simp only [point] at hx hy
  omega

theorem size : sites.length = 256 ∧
    (sites.filter fun z => decide (distSq P z ≤ 40 ∨ distSq Q z ≤ 40)).length = 229 := by
  decide +kernel

private theorem bounds (mem : p ∈ sites) :
    1 < p.1 ∧ p.1 < p.2 ∧ 2 < (normSq p).toNat ∧ (normSq p).toNat < 2^64 := by
  obtain ⟨z,h,distance⟩ := mem_sites.mp mem
  have := centers h
  have := bounds_of_distSq (C := 6) (by decide) (by decide) distance
  have low : 175926679^2 + 836802514^2 ≤ normSq p :=
    Int.add_le_add (sq_mono (by decide) (by omega)) (sq_mono (by decide) (by omega))
  have high : normSq p ≤ 175926697^2 + 836802532^2 :=
    Int.add_le_add (sq_mono (by omega) (by omega)) (sq_mono (by omega) (by omega))
  omega

def fermatTest (z : Point) : Bool :=
  let m := (normSq z).toNat
  decide (residue 64 m 2 (m-1) = 1)

/- Work in groups of 64 sites to keep the kernel's memory use small. -/
private theorem block1 : ((sites.take 128).take 64).filter fermatTest = [] := by decide +kernel
private theorem block2 : ((sites.take 128).drop 64).filter fermatTest = [Q,Z] := by decide +kernel
private theorem block3 : ((sites.drop 128).take 64).filter fermatTest = [P] := by decide +kernel
private theorem block4 : ((sites.drop 128).drop 64).filter fermatTest = [] := by decide +kernel

theorem survivors : sites.filter fermatTest = [Q,Z,P] := by
  have partition (k : Nat) (s : List Point) :
      s.filter fermatTest = (s.take k).filter fermatTest ++ (s.drop k).filter fermatTest := by
    rw [← List.filter_append,List.take_append_drop]
  rw [partition 128 sites,partition 64 (sites.take 128),partition 64 (sites.drop 128),
    block1,block2,block3,block4]
  rfl

theorem fermat_iff (mem : p ∈ sites) : Overgraph.Fermat (normSq p).toNat ↔ Trio p := by
  have h : p ∈ sites.filter fermatTest ↔ Trio p := by
    rw [survivors]
    simp only [List.mem_cons,List.not_mem_nil,or_false,Trio]
    grind
  rw [List.mem_filter,and_iff_right mem,fermatTest,decide_eq_true_eq,
    Overgraph.fermat_test _ (bounds mem).2.2.2] at h
  exact h

/-! ## Compare the site predicates on the same neighborhood -/

def Endpoint (z : Point) := z = P ∨ z = Q

def OneRound (roots : Nat → Int) := Sieve.Accepted roots First inner outer

def Both (roots : Nat → Int) (table : CudaMontgomery.Table) :=
  Sieve.Accepted roots (CudaMontgomery.pair table) inner outer

abbrev Retained := Ring (Overgraph.Kept inner) inner outer

variable {table : CudaMontgomery.Table} {test : Nat → Prop}

private theorem member (h : Trio p) : p ∈ sites :=
  mem_sites.mpr ⟨p,h,by simp [distSq]⟩

private theorem endpoint_prime (h : Endpoint p) : GPrime p := by
  rcases h with rfl | rfl
  · exact prime_P
  · exact prime_Q

private theorem endpoint_trio (h : Endpoint p) : Trio p := by
  rcases h with rfl | rfl <;> decide

private theorem endpoints (h : Trio p) (no : p ≠ Z) : Endpoint p := by
  rcases h with rfl | rfl | rfl
  · exact .inl rfl
  · contradiction
  · exact .inr rfl

/-- A statement about the full plane. No annular or octant restriction
    is used to exclude a prime neighbor. -/
theorem prime_iff (mem : p ∈ sites) : GPrime p ↔ Endpoint p := by
  refine ⟨fun hp => endpoints ((fermat_iff mem).mp ?_) (fun eq => not_prime_Z (eq ▸ hp)),
    endpoint_prime⟩
  obtain ⟨x,y,large,_⟩ := bounds mem
  rcases hp with ⟨_,_,prime⟩ | ⟨zero,_⟩ | ⟨zero,_⟩
  · exact Overgraph.fermat prime (fun h => Nat.not_le.mpr large (Nat.le_of_dvd (by decide) h))
  · omega
  · omega

private theorem clipped (h : Endpoint p) : Ring (Oct GPrime) inner outer p := by
  obtain ⟨x,y,lo,hi,_⟩ := geometry (endpoint_trio h)
  exact ⟨⟨endpoint_prime h,by omega,by omega⟩,lo,hi⟩

private theorem candidate (valid : Sieve.ValidRoots f) (h : Trio p) : Sieve.Candidate f p := by
  by_cases eq : p = Z
  · exact eq ▸ sieve_Z valid
  exact Sieve.prime_survives valid (by decide) (clipped (endpoints h eq))

private theorem accepts (valid : Sieve.ValidRoots f) (h : Trio p)
    (ok : test (normSq p).toNat) : Sieve.Accepted f test inner outer p := by
  obtain ⟨x,y,lo,hi,one,_⟩ := geometry h
  exact ⟨candidate valid h,by omega,by omega,lo,hi,.inr ⟨by omega,.inr ⟨one,ok⟩⟩⟩

private theorem tested (mem : p ∈ sites) (h : Sieve.Accepted f test inner outer p) :
    test (normSq p).toNat := by
  have ⟨x,_,large,_⟩ := bounds mem
  rcases h.2.2.2.2.2 with ⟨zero,_⟩ | ⟨_,small | ⟨_,ok⟩⟩
  · omega
  · omega
  · exact ok

theorem first_iff (valid : Sieve.ValidRoots f) (mem : p ∈ sites) :
    OneRound f p ↔ Trio p := by
  constructor
  · intro h
    exact (fermat_iff mem).mp (first_fermat (bounds mem).2.2.1 (tested mem h))
  · intro h
    refine accepts valid h ?_
    rcases h with rfl | rfl | rfl
    · exact prime_first p731188666015069901.certified
    · exact first_Z
    · exact prime_first p731188658084559881.certified

/-- The one-sided Fermat check also retains exactly these three sites. -/
theorem retained_iff (mem : p ∈ sites) : Retained p ↔ Trio p := by
  constructor
  · intro h
    have x := (bounds mem).1
    apply (fermat_iff mem).mp
    rcases h.1.1 with ⟨zero,_⟩ | rfl | ⟨_,_,_,_,test⟩
    · omega
    · contradiction
    · exact test
  · intro h
    by_cases eq : p = Z
    · subst p
      refine ⟨⟨.inr (.inr ⟨by decide,by decide,by decide,?_,first_fermat (by decide) first_Z⟩),
        by decide,by decide⟩,by decide,by decide⟩
      intro a ha
      have := ha.2.2
      exact screened a ha.1 (by omega)
    exact Overgraph.coverage (by decide) _ (clipped (endpoints h eq))

theorem reject_Z (slot : table 70807 = 491) : ¬ Both f table Z :=
  fun h => rejected slot (tested (member (by decide : Trio Z)) h)

theorem both_subset (valid : Sieve.ValidRoots f) (slot : table 70807 = 491)
    (mem : p ∈ sites) (h : Both f table p) : Endpoint p := by
  obtain ⟨z,near,distance⟩ := mem_sites.mp mem
  have := centers near
  have := bounds_of_distSq (C := 6) (by decide) (by decide) distance
  have fit : Sieve.Fits p := by unfold Sieve.Fits; omega
  have pair := (CudaMontgomery.accepted_eq table valid (by decide) fit).mp h
  obtain ⟨e,k,eq,odd,one,_⟩ := tested mem pair
  have first : First (normSq p).toNat := ⟨e,k,eq,odd,one⟩
  exact endpoints ((fermat_iff mem).mp (first_fermat (bounds mem).2.2.1 first))
    (fun eq => reject_Z slot (f := f) (eq ▸ h))

theorem both_iff (valid : Sieve.ValidRoots f) (slot : table 70807 = 491)
    (positive : ∀ i, 0 < (table i).toNat) (mem : p ∈ sites) :
    Both f table p ↔ Endpoint p := by
  refine ⟨both_subset valid slot mem,fun h => ?_⟩
  have t := endpoint_trio h
  obtain ⟨x,_,lo,_,_,fit⟩ := geometry t
  have dom := (Sieve.off_axis_input valid (by decide : 100 ≤ inner) lo fit
    (by omega) (candidate valid t)).2.2
  refine accepts valid t (CudaMontgomery.prime_passes _ positive dom ?_)
  rcases h with rfl | rfl
  · exact p731188666015069901.certified
  · exact p731188658084559881.certified

/-! ## The change in connectivity -/

variable {G : Point → Prop} {table : CudaMontgomery.Table}

/-- In the entire plane the only possible distinct Fermat neighbor of
    either endpoint at this jump length is Z. -/
theorem only_neighbor (start : Endpoint p) (ne : p ≠ q) (near : distSq p q ≤ 40) :
    Overgraph.Fermat (normSq q).toNat ↔ q = Z := by
  have mem := mem_sites.mpr ⟨p,endpoint_trio start,near⟩
  rw [fermat_iff mem]
  constructor
  · intro h
    revert ne near
    rcases start with rfl | rfl <;> rcases h with rfl | rfl | rfl <;> decide
  · rintro rfl
    decide

private theorem no_neighbor (keep : ∀ z ∈ sites, G z → Endpoint z)
    (start : Endpoint p) : ¬ Edge G 40 p q := by
  intro e
  have mem := mem_sites.mpr ⟨p,endpoint_trio start,e.2.2.2⟩
  have final := keep q mem e.2.1
  have only := (only_neighbor start e.2.2.1 e.2.2.2).mp
    ((fermat_iff mem).mpr (endpoint_trio final))
  rw [only] at final
  exact (by unfold Endpoint; decide : ¬ Endpoint Z) final

/-- Neither endpoint has a Gaussian-prime neighbor, even outside the
    annulus or octant. -/
theorem isolated (start : Endpoint p) : ¬ Edge GPrime 40 p q :=
  no_neighbor (fun _ mem => (prime_iff mem).mp) start

theorem after_second (valid : Sieve.ValidRoots f) (slot : table 70807 = 491)
    (start : Endpoint p) : ¬ Edge (Both f table) 40 p q :=
  no_neighbor (fun _ mem => both_subset valid slot mem) start

private theorem singleton (no : ∀ z, ¬ Edge G 40 p z) :
    Reach (Edge G 40) p q ↔ q = p := by
  constructor
  · intro path
    induction path with
    | refl => rfl
    | step _ e ih =>
      rw [ih] at e
      exact False.elim (no _ e)
  · rintro rfl
    exact .refl

theorem true_component (start : Endpoint p) : Reach (Edge GPrime 40) p q ↔ q = p :=
  singleton fun _ => isolated start

/-- The component has exactly three vertices. Its only two undirected
    edges give the two-step route P → Z → Q. -/
def Bridge (g : Point → Prop) : Prop :=
  Edge g 40 P Z ∧ Edge g 40 Z Q ∧ ¬ Edge g 40 P Q ∧
  ∀ z, Reach (Edge g 40) P z ↔ Trio z

private theorem bridge (keep : ∀ z ∈ sites, G z ↔ Trio z) : Bridge G := by
  have yes {z : Point} (h : Trio z) := (keep z (member h)).mpr h
  have a : Edge G 40 P Z := ⟨yes (by decide),yes (by decide),by decide,by decide⟩
  have b : Edge G 40 Z Q := ⟨yes (by decide),yes (by decide),by decide,by decide⟩
  refine ⟨a,b,fun e => (by decide : ¬ distSq P Q ≤ 40) e.2.2.2,?_⟩
  intro z
  constructor
  · intro path
    induction path with
    | refl => decide
    | @step u v _ e ih =>
      exact (keep v (mem_sites.mpr ⟨u,ih,e.2.2.2⟩)).mp e.2.1
  · rintro (rfl | rfl | rfl)
    · exact .refl
    · exact Reach.single a
    · exact (Reach.single a).step b

theorem after_first (valid : Sieve.ValidRoots f) : Bridge (OneRound f) :=
  bridge fun _ mem => first_iff valid mem

theorem in_overgraph : Bridge Retained :=
  bridge fun _ mem => retained_iff mem

theorem false_bridge :
    Reach (Edge (OneRound Sieve.findRoot) 40) P Q ∧
    ¬ Reach (Edge GPrime 40) P Q := by
  refine ⟨((after_first Sieve.valid_findRoot).2.2.2 Q).mpr (by decide),?_⟩
  rw [true_component (.inl rfl)]
  decide

/-- The word at Z alone suffices to rule out every two-round path
    between the endpoints. -/
theorem disconnected (valid : Sieve.ValidRoots f) (slot : table 70807 = 491) :
    ¬ Reach (Edge (Both f table) 40) P Q := by
  rw [singleton (fun _ => after_second valid slot (.inl rfl))]
  decide

/-- With positive entries the two rounds retain both endpoints. -/
theorem restored (valid : Sieve.ValidRoots f) (slot : table 70807 = 491)
    (positive : ∀ i, 0 < (table i).toNat) :
    Both f table P ∧ Both f table Q ∧ ¬ Reach (Edge (Both f table) 40) P Q := by
  have yes {z : Point} (h : Endpoint z) :=
    (both_iff valid slot positive (member (endpoint_trio h))).mpr h
  exact ⟨yes (.inl rfl),yes (.inr rfl),disconnected valid slot⟩

end TileOp.FalseBridge
