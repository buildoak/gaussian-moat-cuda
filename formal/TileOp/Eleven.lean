import TileOp.FromOne
import TileOp.CudaMontgomery

/-!
# Why did two searches take us to the same wrong dot?

Take the proposed landing (410,819). Its squared norm is
(4^11 + 1)/5. The congruence which fooled the cheap test is
shared by every (4^p + 1)/5 for prime p > 5. These are the strong pseudoprimes of
Crandall and Pomerance, Prime Numbers, second edition,
Theorem 3.5.10. See also doi:10.1007/0-387-28979-8.
-/

namespace TileOp.Eleven
open Radial

set_option Elab.async false
set_option maxRecDepth 4096

private theorem times_two (n : Nat) (size : 2 ≤ n) :
    (n-1)^2 % n = 1 := by
  have eq : (n-1)^2 = 1 + (n-2)*n := by
    obtain ⟨k,h⟩ := Nat.exists_eq_add_of_le size
    rw [h,show 2+k-1 = k+1 by omega,show 2+k-2 = k by omega]
    grind
  rw [eq,Nat.add_mul_mod_self_right,Nat.mod_eq_of_lt (by omega)]

private theorem square_test {n p d r : Nat} (big : 1 < n) (eq : 4^p+1 = 5*n)
    (exp : d = p*(2*r+1)) :
    2^d % n * (2^d % n) % n = n-1 := by
  have step : 4^p % n = n-1 := by
    rw [show 4^p = n-1 + 4*n by omega,Nat.add_mul_mod_self_right,Nat.mod_eq_of_lt (by omega)]
  have twice : (4^p)^2 % n = 1 := by
    rw [Nat.pow_mod,step,times_two _ big]
  rw [← Nat.mul_mod,← Nat.pow_two,← Nat.pow_mul,Nat.mul_comm d,
      Nat.pow_mul,show (2:Nat)^2 = 4 by decide,exp,Nat.pow_mul,Nat.pow_succ,
      Nat.pow_mul,Nat.mul_mod,Nat.pow_mod ((4^p)^2),twice,Nat.one_pow,Nat.mod_eq_of_lt big,Nat.one_mul,
      Nat.mod_mod,step]

private theorem automatic {n p d r : Nat} (big : 1 < n) (eq : 4^p+1 = 5*n)
    (exp : d = p*(2*r+1)) : StrongTest.passes n 2 d 2 :=
  .inr (.inr (.inr (.inl (square_test big eq exp))))

/-- The power of two in the predecessor is exactly four. -/
private theorem exponent {p : Nat} (hp : IsPrime p) (large : 5 < p) (odd : p%2=1) :
    ∃ d, 4^(p-1) = 5*d+1 ∧ d%2 = 1 ∧ p ∣ d := by
  have reduce : 4^(p-1)%5=1 := by
    rw [show p-1 = 2*(p/2) by omega, Nat.pow_mul, Nat.pow_mod,
        show (4:Nat)^2%5 = 1 by decide, Nat.one_pow]
  obtain ⟨d,hd⟩ := Nat.dvd_sub_mod (n:=5) (4^(p-1))
  have ev : 4^(p-1) = 4^(p-2)*4 := by rw [← Nat.pow_succ,show (p-2).succ = p-1 by omega]
  have full : 4^(p-1) = 5*d+1 := by omega
  refine ⟨d,full,by omega,?_⟩
  have fermat := Overgraph.fermat (a:=4) hp
    (fun h => by have := Nat.le_of_dvd (by decide : 0 < 4) h; omega)
  have mul := Nat.dvd_sub_mod (n:=p) (4^(p-1))
  rw [fermat,full,Nat.add_sub_cancel,← Int.ofNat_dvd,Int.natCast_mul,
    Sieve.prime_dvd_mul hp,Int.ofNat_dvd,Int.ofNat_dvd] at mul
  exact mul.resolve_left fun h => by have := Nat.le_of_dvd (by decide : 0 < 5) h; omega

private theorem split {a b n : Nat} (left : 5 < a) (right : 5 < b)
    (prod : a*b = 5*n) : ¬ IsPrime n := by
  intro prime
  have divides : n ∣ a*b := by rw [prod,Nat.mul_comm]; exact Nat.dvd_mul_right _ _
  rw [← Int.ofNat_dvd,Int.natCast_mul,Sieve.prime_dvd_mul prime,
      Int.ofNat_dvd,Int.ofNat_dvd] at divides
  rcases divides with h | h
  · have := Nat.le_of_dvd (by omega : 0 < a) h
    have step := Nat.mul_lt_mul_of_pos_left right (by omega : 0 < a)
    omega
  · have := Nat.le_of_dvd (by omega : 0 < b) h
    have step := Nat.mul_lt_mul_of_pos_right left (by omega : 0 < b)
    omega

theorem composite {n p : Nat} (large : 5 < p) (odd : p%2 = 1)
    (eq : 4^p+1 = 5*n) : ¬ IsPrime n := by
  let b := 2^((p+1)/2)
  have room : b*2 ≤ 2^p := by
    unfold b
    rw [← Nat.pow_succ]
    apply Nat.pow_le_pow_right (by decide)
    omega
  have : 2^4 ≤ (2:Nat)^p := Nat.pow_le_pow_right (by decide) (by omega)
  have small : 16 ≤ (2:Nat)^p := this
  have bb : b*b = 2^p*2 := by
    unfold b
    rw [← Nat.pow_add,show (p+1)/2 + (p+1)/2 = p + 1 by omega,Nat.pow_succ]
  have aa : 4^p = (2:Nat)^p * 2^p := by
    rw [← Nat.pow_two,← Nat.pow_mul,Nat.mul_comm p,Nat.pow_mul]
  apply split (a:=2^p+1-b) (b:=2^p+1+b) (by omega) (by omega)
  have link : 2^p+1-b+b = 2^p+1 := by omega
  grind

theorem family {p : Nat} (hp : IsPrime p) (large : 5 < p) :
    ∃ n d : Nat, 4^p+1 = 5*n ∧ 1 < n ∧ ¬ IsPrime n ∧ n-1 = d*2^2 ∧ d%2 = 1 ∧
        StrongTest.passes n 2 d 2 := by
  have oddp : p%2 = 1 := by
    by_cases h : p%2 = 0
    · have := hp.2 2 (Nat.dvd_of_mod_eq_zero h)
      omega
    · omega
  obtain ⟨d,h,odd,mul⟩ := exponent hp large oddp
  let n := 4*d+1
  have big : 1 < n := by unfold n; omega
  have eq : 4^p+1 = 5*n := by
    have step := Nat.pow_succ 4 (p-1)
    rw [show (p-1).succ=p by omega,h] at step
    unfold n
    omega
  refine ⟨n,d,eq,big,composite large oddp eq,by unfold n; omega,odd,?_⟩
  obtain ⟨s,hs⟩ := mul
  have param : d = p*(2*(s/2)+1) := by
    by_cases he : s%2 = 0
    · have twice : d = p*(s/2)*2 := by
        rw [Nat.mul_assoc,show s/2*2 = s by omega,← hs]
      omega
    · rw [show 2*(s/2)+1 = s by omega,← hs]
  exact automatic big eq param

open Lucas

private theorem p2 : IsPrime 2 := check_sound 2 1 [] rfl
private theorem p3 : IsPrime 3 := check_sound 3 2 [⟨2, p2⟩] rfl
private theorem p17 : IsPrime 17 := check_sound 17 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩] rfl
private theorem p7 : IsPrime 7 := check_sound 7 3 [⟨2, p2⟩, ⟨3, p3⟩] rfl
private theorem p113 : IsPrime 113 := check_sound 113 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨7, p7⟩] rfl
private theorem p207469 : IsPrime 207469 := check_sound 207469 6 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨17, p17⟩,
     ⟨113, p113⟩] rfl
private theorem p829877 : IsPrime 829877 := check_sound 829877 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨207469, p207469⟩] rfl
private theorem p29 : IsPrime 29 := check_sound 29 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨7, p7⟩] rfl
private theorem p59 : IsPrime 59 := check_sound 59 2 [⟨2, p2⟩, ⟨29, p29⟩] rfl
private theorem p5 : IsPrime 5 := check_sound 5 2 [⟨2, p2⟩, ⟨2, p2⟩] rfl
private theorem p13 : IsPrime 13 := check_sound 13 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩] rfl
private theorem p1171 : IsPrime 1171 := check_sound 1171 2 [⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩,
     ⟨13, p13⟩] rfl
private theorem p829069 : IsPrime 829069 := check_sound 829069 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨59, p59⟩,
     ⟨1171, p1171⟩] rfl
private theorem p37 : IsPrime 37 := check_sound 37 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩] rfl
private theorem p11 : IsPrime 11 := check_sound 11 2 [⟨2, p2⟩, ⟨5, p5⟩] rfl
private theorem p19 : IsPrime 19 := check_sound 19 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩] rfl
private theorem p419 : IsPrime 419 := check_sound 419 2 [⟨2, p2⟩, ⟨11, p11⟩, ⟨19, p19⟩] rfl
private theorem p839 : IsPrime 839 := check_sound 839 11 [⟨2, p2⟩, ⟨419, p419⟩] rfl
private theorem p745033 : IsPrime 745033 := check_sound 745033 10 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨37, p37⟩,
     ⟨839, p839⟩] rfl
private theorem p3307 : IsPrime 3307 := check_sound 3307 2 [⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨19, p19⟩,
     ⟨29, p29⟩] rfl
private theorem p13229 : IsPrime 13229 := check_sound 13229 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3307, p3307⟩] rfl
private theorem p978947 : IsPrime 978947 := check_sound 978947 2 [⟨2, p2⟩, ⟨37, p37⟩, ⟨13229, p13229⟩] rfl
private theorem p1458695640503 : IsPrime 1458695640503 := check_sound 1458695640503 5 [⟨2, p2⟩, ⟨745033, p745033⟩, ⟨978947, p978947⟩] rfl
private theorem p455113039836937 : IsPrime 455113039836937 := check_sound 455113039836937 14 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨13, p13⟩,
     ⟨1458695640503, p1458695640503⟩] rfl
private theorem p31 : IsPrime 31 := check_sound 31 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨5, p5⟩] rfl
private theorem p7069 : IsPrime 7069 := check_sound 7069 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨19, p19⟩,
     ⟨31, p31⟩] rfl
private theorem p28277 : IsPrime 28277 := check_sound 28277 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨7069, p7069⟩] rfl
private theorem p8709317 : IsPrime 8709317 := check_sound 8709317 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨7, p7⟩,
     ⟨11, p11⟩,
     ⟨28277, p28277⟩] rfl
private theorem p52255897 : IsPrime 52255897 := check_sound 52255897 5 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨7, p7⟩,
     ⟨11, p11⟩,
     ⟨28277, p28277⟩] rfl
private theorem p397 : IsPrime 397 := check_sound 397 5 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨11, p11⟩] rfl
private theorem p2113 : IsPrime 2113 := check_sound 2113 5 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨11, p11⟩] rfl

/-- Check the primes in the three departures and the two
    factorisations directly from Lucas certificates. -/
theorem primes :
    GPrime (409,814) ∧ GPrime (410,813) ∧ GPrime (10618164,18503179) ∧
    IsPrime 397 ∧ IsPrime 2113 ∧ IsPrime 8709317 ∧ IsPrime 52255897 :=
  ⟨Or.inl ⟨by decide,by decide,p829877⟩, Or.inl ⟨by decide,by decide,p829069⟩,
   Or.inl ⟨by decide,by decide,p455113039836937⟩, p397,p2113,p8709317,p52255897⟩

theorem example178 :
    distSq (409,814) (410,819) = 26 ∧ distSq (410,813) (410,819) = 36 ∧
    410 + 2*819 = (2048:Nat) ∧ 2*410 = (819:Nat)+1 ∧
    normSq (410,819) = 838861 ∧ 838861 = (397:Nat)*2113 ∧
    4^11+1 = (5:Nat)*838861 ∧ 838861-1 = (209715:Nat)*2^2 ∧
    209715 = (11:Nat)*(2*9532+1) ∧
    (List.range 314).all (fun i => decide (i ≤ 1 ∨ 838861 % i ≠ 0)) = true ∧
    StrongTest.passes 838861 2 209715 2 ∧ ¬ GPrime (410,819) := by
  refine ⟨by decide,by decide,by decide,by decide,by decide,by decide,by decide,
    by decide,by decide,by decide +kernel,?_,?_⟩
  · exact automatic (p:=11) (r:=9532) (by decide) (by decide) (by decide)
  · rintro (⟨_,_,p⟩ | ⟨h,_⟩ | ⟨h,_⟩)
    · exact (by decide : ¬ (397 = 1 ∨ 397 = (838861:Nat))) (p.2 397 (by decide))
    · exact (by decide : (410:Int) ≠ 0) h
    · exact (by decide : (819:Int) ≠ 0) h

theorem residue178 : 2^209715 % 838861 = (2048:Nat) := by
  rw [← Lucas.residue_eq 18 838861 2 209715 (by decide)]
  decide +kernel

/-- At the second failure even the full list of small divisors
    would have been of no help. Here are the actual two tests. -/
theorem later (table : CudaMontgomery.Table)
    (cell : table ⟨36822, by decide⟩ = 75) :
    distSq (10618164,18503179) (10618165,18503182) = 10 ∧
    normSq (10618165,18503182) = 455113172092349 ∧
    455113172092349 = (8709317:Nat)*52255897 ∧
    455113172092349-1 = (113778293023087:Nat)*2^2 ∧ 113778293023087%2=(1:Nat) ∧
    StrongTest.passes 455113172092349 2 113778293023087 2 ∧
    ¬ StrongTest.passes 455113172092349 (CudaMontgomery.selected table 455113172092349)
        113778293023087 2 := by
  have atSlot : CudaMontgomery.index (UInt64.ofNat 455113172092349) = ⟨36822, by decide⟩ :=
    Fin.ext (by decide +kernel)
  have h : 2^113778293023087 % 455113172092349 = (421170925821152:Nat) := by
    rw [← Lucas.residue_eq 47 455113172092349 2 113778293023087 (by decide)]
    decide +kernel
  have k : 75^113778293023087 % 455113172092349 = (5423666138550:Nat) := by
    rw [← Lucas.residue_eq 47 455113172092349 75 113778293023087 (by decide)]
    decide +kernel
  unfold CudaMontgomery.selected
  rw [atSlot,cell]
  refine ⟨by decide,by decide,by decide,by decide,by decide,?_,?_⟩
  · simp only [StrongTest.passes,StrongTest.hasMinusOne,h]
    decide
  · change ¬ StrongTest.passes 455113172092349 75 113778293023087 2
    simp only [StrongTest.passes,StrongTest.hasMinusOne,k]
    decide

def common : List Point :=
  [(409,818),(410,818),(410,819),(411,818),(412,817),(412,818),(413,818)]

/-- No octant or primality restriction in the geometric calculation. -/
theorem seven (q : Point) :
    q ∈ common ↔ distSq q (410,813) ≤ 36 ∧ distSq q (409,814) ≤ 36 ∧
      distSq q (412,823) ≤ 36 := by
  have test : ∀ i j : Fin 13, let v : Point := (404+i.val,807+j.val)
    v ∈ common ↔ distSq v (410,813) ≤ 36 ∧ distSq v (409,814) ≤ 36 ∧
      distSq v (412,823) ≤ 36 := by decide +kernel
  constructor
  · intro h
    simp only [common,List.mem_cons,List.not_mem_nil,or_false] at h
    rcases h with rfl|rfl|rfl|rfl|rfl|rfl|rfl <;> decide
  · intro h
    obtain ⟨a,b⟩ := bounds_of_distSq (C:=6) (by decide) (by decide) h.1
    dsimp at a b
    let i : Fin 13 := ⟨(q.1-404).toNat,by omega⟩
    let j : Fin 13 := ⟨(q.2-807).toNat,by omega⟩
    have eq : ((404+i.val:Int),(807+j.val:Int)) = q := by
      apply Prod.ext <;> dsimp [i,j] <;> omega
    have t := test i j
    dsimp only at t
    rw [eq] at t
    exact t.mpr h

theorem repair (q : Point) : q ∈ common ∧ GPrime q ↔ q = (413,818) := by
  have bad (x y d : Nat) (h : 0 < x ∧ 0 < y)
      (div : d ∣ (normSq (x,y)).toNat)
      (size : 1 < d ∧ d < (normSq (x,y)).toNat) : ¬ GPrime (x,y) := by
    rintro (⟨_,_,pr⟩ | ⟨z,_⟩ | ⟨z,_⟩)
    · have := pr.2 d div
      omega
    · dsimp at z; omega
    · dsimp at z; omega
  constructor
  · rintro ⟨h,g⟩
    simp only [common,List.mem_cons,List.not_mem_nil,or_false] at h
    rcases h with rfl|rfl|rfl|rfl|rfl|rfl|rfl
    · exact False.elim (bad 409 818 5 (by decide) (by decide) (by decide) g)
    · exact False.elim (bad 410 818 2 (by decide) (by decide) (by decide) g)
    · exact False.elim (bad 410 819 397 (by decide) (by decide) (by decide) g)
    · exact False.elim (bad 411 818 5 (by decide) (by decide) (by decide) g)
    · exact False.elim (bad 412 817 17 (by decide) (by decide) (by decide) g)
    · exact False.elim (bad 412 818 2 (by decide) (by decide) (by decide) g)
    · rfl
  · rintro rfl
    have pr : IsPrime 839693 :=
      Boundary.prime_by_trial (m:=917) (by decide) (by decide) (by decide +kernel)
    exact ⟨by decide,Or.inl ⟨by decide,by decide,pr⟩⟩

theorem both :
    Edge GPrime 36 (410,813) (413,818) ∧ Edge GPrime 36 (409,814) (413,818) ∧
    Edge GPrime 36 (413,818) (412,823) := by
  have pr : IsPrime 847073 :=
    Boundary.prime_by_trial (m:=921) (by decide) (by decide) (by decide +kernel)
  have mid := ((repair _).mpr rfl).2
  exact ⟨⟨primes.2.1,mid,by decide,by decide⟩,⟨primes.1,mid,by decide,by decide⟩,
    ⟨mid,Or.inl ⟨by decide,by decide,pr⟩,by decide,by decide⟩⟩

end TileOp.Eleven
