import Seven

namespace TileOp.Seven
open Radial Walk
set_option exponentiation.threshold 4096

/-- A marked position. We deliberately do not assume that the site is prime. -/
def Mark (sheet : Nat → Nat) (p : Point) (d : Nat) : Prop :=
  d < 7 ∧ ∃ x y : Nat, p = point x y ∧ 59091900 ≤ y ∧ y < 59097300 ∧
    x < 3000 ∧ (lane (sheet y) d).testBit x = true

private theorem tests {sheet : Nat → Nat} {y l k a d : Nat}
    (h : test sheet y l k a = true) (bound : d < 7) :
    valid y l (sheet y) d = true ∧
    inside (lane (arrival sheet y 6) d) (available (holes y k a) (sheet y) d) = true := by
  exact Bool.and_eq_true _ _ |>.mp (List.all_eq_true.mp h d (List.mem_range.mpr bound))

private theorem restrictions {y l m i d : Nat}
    (ok : valid y l m d = true) (hit : (lane m d).testBit i = true) :
    (59091906 ≤ y ∧ y < 59097294) ∧ (6 ≤ i ∧ i < 2994) ∧
    right (point i y) = east d ∧ (80000006 : Int)^2 < normSq (point i y) := by
  simp only [valid, Bool.or_eq_true, Bool.and_eq_true, decide_eq_true_eq] at ok
  rcases ok with z | ⟨⟨⟨yl,yh⟩,n⟩,low,high⟩
  · simp [z] at hit
  have top := carry high hit
  rw [Nat.testBit_two_pow_sub_one, decide_eq_true_eq] at top
  have bot := congrArg (fun r => Nat.testBit r i) low
  simp only [Nat.testBit_and, hit, Bool.true_and, Nat.testBit_two_pow_sub_one,
             Nat.zero_testBit, decide_eq_false_iff_not] at bot
  have il : l ≤ i := by have := Nat.le_max_left l (if east d then 1334 else 6); unfold lo at bot; omega
  have far : (80000006 : Int)^2 < normSq (point i y) := by
    have a : (80000006 : Nat)^2 < (53926200+i)^2 + y^2 :=
      Nat.lt_of_lt_of_le n (Nat.add_le_add_right
        (Nat.pow_le_pow_left (Nat.add_le_add_left il 53926200) 2) _)
    have b := Int.ofNat_lt.mpr a
    simp only [point, normSq]
    rw [Int.natCast_pow, Int.natCast_add, Int.natCast_pow, Int.natCast_pow] at b
    exact b
  refine ⟨⟨yl,yh⟩,?_,?_,far⟩
  · unfold hi at top
    unfold lo at bot
    split at top <;> rename_i e <;> simp [e] at bot <;> omega
  · unfold hi at top
    unfold lo at bot
    unfold right
    simp only [point]
    cases e : east d <;> simp [e] at bot top ⊢ <;> omega

variable {sheet : Nat → Nat}
def Atlas (f : Nat → Nat) : Prop := Zone f 59091900 5400

theorem beyond {d : Nat} {p : Point} (c : Atlas sheet) (h : Mark sheet p d) :
    (80000006 : Int)^2 < normSq p := by
  obtain ⟨i,x,y,rfl,lo',hi',_,hit⟩ := h
  obtain ⟨_,_,_,proof⟩ := c y lo' hi'
  exact (restrictions (tests proof i).1 hit).2.2.2

private theorem offsets (a b : Int) (edge : a^2 + b^2 ≤ 36) :
    a.natAbs ≤ 6 ∧ b.natAbs ≤ 6 ∧ a.natAbs ≤ reach b.natAbs := by
  have A := Int.natAbs_mul_self (a := a)
  have B := Int.natAbs_mul_self (a := b)
  have e : a.natAbs * a.natAbs + b.natAbs * b.natAbs ≤ 36 := by
    apply Int.ofNat_le.mp
    rw [Int.natCast_add, A, B]
    change a*a+b*b ≤ (36:Int)
    have ea : a^2 = a*a := by grind
    have eb : b^2 = b*b := by grind
    omega
  have f : a.natAbs < 7 := by
    apply Nat.lt_of_not_le
    intro h
    have := Nat.mul_self_le_mul_self h
    omega
  have g : b.natAbs < 7 := by
    apply Nat.lt_of_not_le
    intro h
    have := Nat.mul_self_le_mul_self h
    omega
  have chk : ∀ i j : Fin 7, i.val*i.val + j.val*j.val ≤ 36 → i.val ≤ reach j.val := by
    decide +kernel
  exact ⟨by omega,by omega,chk ⟨_,f⟩ ⟨_,g⟩ e⟩

/-- Check a jump from the point already in a labelled set. -/
theorem jump {p q : Point} {d : Nat}
    (c : Atlas sheet) (m : Mark sheet p d)
    (g : GPrime q) (e : distSq p q ≤ 36) (budget : d + cost p q < 7) :
    ∃ j, j ≤ d + cost p q ∧ Mark sheet q j := by
  obtain ⟨lim,x,y,rfl,hy,hy',_,h⟩ := m
  obtain ⟨_,_,_,s⟩ := c y hy hy'
  obtain ⟨⟨yl,yh⟩,⟨xl,xh⟩,direction,_⟩ := restrictions (tests s lim).1 h
  obtain ⟨a,b,w⟩ := offsets _ _ e
  simp only [point] at a b w
  have eq : q = point (q.1.toNat-53926200) q.2.toNat := by
    unfold point
    apply Prod.ext <;> dsimp <;> omega
  generalize eqx : q.1.toNat-53926200 = u at eq
  generalize eqy : q.2.toNat = v at eq
  subst q
  simp only [point] at a b w
  have uhi : u < 3000 := by omega
  have vl : 59091900 ≤ v := by omega
  have vh : v < 59097300 := by omega
  have step : (↑y - ↑v : Int).natAbs = (y-v)+(v-y) := by omega
  rw [step] at w
  rw [in_lane (by omega)] at h
  have hit : (lane (arrival sheet v 6) d).testBit u = true := by
    rw [in_lane uhi]
    apply arrivals (t := y) (by omega)
    exact wider h (by omega) (by omega)
  obtain ⟨l,k,t,s'⟩ := c v vl vh
  have dest := carry (tests s' lim).2 hit
  simp only [available, Nat.testBit_or, Bool.or_eq_true] at dest
  have here : ∀ i, i < 7 → (lane (sheet v) i).testBit u = true → Mark sheet (point u v) i :=
    fun i hi' mv => ⟨hi',u,v,rfl,vl,vh,uhi,mv⟩
  rcases dest with ((blocked | same) | prev) | next
  · exact False.elim (hole (by omega) blocked g)
  · exact ⟨d,Nat.le_add_right _ _,here _ lim same⟩
  · exact ⟨d-1,by omega,here _ (by omega) prev⟩
  · split at next
    next last =>
      rw [Nat.testBit_two_pow_sub_one, decide_eq_true_eq] at next
      have rr : right (point u v) = false := by simp [right,point]; omega
      rw [last] at direction budget
      unfold cost at budget
      rw [direction, rr] at budget
      exact False.elim (absurd budget (by decide))
    next notlast =>
      have i : d+1 < 7 := by omega
      have dir' := (restrictions (tests s' i).1 next).2.2.1
      have op : east d ≠ east (d+1) := by
        simp only [east, ne_eq, decide_eq_decide]
        omega
      refine ⟨d+1,?_,here _ i next⟩
      simp [cost,direction,dir',op]

/-- Work back along an arbitrary checked walk. -/
theorem follow {p q : Point} {ri ro : Int} {n : Nat} {xs : List Point}
    (c : Atlas sheet) (walk : Checked 36 ri ro p n xs q)
    {d : Nat} (mark : Mark sheet q d) (lt : d + changes p xs < 7) :
    ∃ i, i ≤ d + changes p xs ∧ Mark sheet p i := by
  induction walk with
  | stop =>
    rw [changes]
    exact ⟨d,by omega,mark⟩
  | @jump p s r h tail step _ ih =>
    rw [changes] at lt ⊢
    obtain ⟨i,b,m⟩ := ih mark (by omega)
    have e : distSq s p ≤ 36 := by
      have sym : distSq s p = distSq p s := by unfold distSq; grind
      rw [sym]
      exact step.2.2.2
    have eq : cost s p = cost p s := by simp only [cost, eq_comm]
    obtain ⟨j,bj,jm⟩ := jump c m step.1.1.1 e (by omega)
    exact ⟨j,by omega,jm⟩

/-- A start within six units of the inner circle lies in the initial disk. -/
theorem near {p : Point}
    (h : SqrtSumLE (normSq p) (80000000^2) 36) :
    normSq p ≤ 80000006^2 := by
  rcases h with h | h
  · omega
  · have u := abs_bound_of_sq_le (v := 960000000) (by decide) h
    omega

/-- This part of the argument is independent of the choice of outer circle. -/
theorem lower {p : Point} {ri ro : Int} {n : Nat} {xs : List Point}
    (c : Atlas sheet) (m : Mark sheet target 0)
    (start : normSq p ≤ 80000006^2) (walk : Checked 36 ri ro p n xs target) :
    7 ≤ changes p xs := by
  apply Nat.le_of_not_gt
  intro h
  obtain ⟨_,_,z⟩ := follow c walk m (by omega)
  have := beyond c z
  omega

private theorem lift_site {ri ro R : Int} {p : Point}
    (a : 0 ≤ ro) (b : ro ≤ R) (h : Ring (Oct GPrime) ri ro p) :
    Ring (Oct GPrime) ri R p :=
  ⟨h.1,h.2.1,Int.le_trans h.2.2 (sq_mono a b)⟩

theorem lift {p q : Point} {ri ro R : Int} {n : Nat} {xs : List Point}
    (a : 0 ≤ ro) (b : ro ≤ R) (walk : Checked 36 ri ro p n xs q) :
    Checked 36 ri R p n xs q := by
  induction walk with
  | stop h => exact .stop (lift_site a b h)
  | jump e _ ih =>
    exact .jump ⟨lift_site a b e.1, lift_site a b e.2.1, e.2.2⟩ ih

def ToTarget (p : Point) (n : Nat) (xs : List Point) : Prop :=
  Inner (Oct GPrime) 36 80000000 80015790 p ∧
  Checked 36 80000000 80015790 p n xs target

def Exact : Prop :=
  (∃ p xs, ToTarget p 2075 xs ∧ changes p xs = 7) ∧
  (∀ p n xs, ToTarget p n xs → 7 ≤ changes p xs)

theorem both {p : Point} {xs : List Point}
    (c : Atlas sheet) (m : Mark sheet target 0)
    (walk : Checked 36 80000000 80004131 p 2075 xs target)
    (first : SqrtSumLE (normSq p) (80000000^2) 36)
    (count : changes p xs = 7) : Exact := by
  have up := lift (R := 80015790) (by decide) (by decide) walk
  exact ⟨⟨p,xs,⟨⟨up.first,first⟩,up⟩,count⟩,
    fun _ _ _ h => lower c m (near h.1.2) h.2⟩

end TileOp.Seven
