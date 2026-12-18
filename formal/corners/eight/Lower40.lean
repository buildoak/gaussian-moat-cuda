import Book40

/-!
# How far can one jump take us up the price list?

A mark in an actual row is enough. We need no assumption that every
mark is prime or that its price came from a shortest path search.
-/

namespace TileOp.Corridor
open Radial Walk
set_option Elab.async false

private theorem divides {n d : Nat} (h : factor n d = true) : ¬ IsPrime n := by
  simp only [factor,Bool.and_eq_true,Nat.ble_eq,Nat.beq_eq] at h
  intro yes
  exact (yes.2 d (Nat.dvd_of_mod_eq_zero h.2)).elim
    (Nat.ne_of_gt h.1.1) (Nat.ne_of_lt h.1.2)

/-- Off the axis a proper divisor of the norm suffices. On the axis
    we need either a bad residue or a proper divisor of the height. -/
private theorem reject {x y d : Nat} (pos : 0 < y) (h : blank x y d = true) :
    ¬ GPrime (x,y) := by
  simp only [blank,Nat.beq_eq] at h
  rintro (⟨hx,_,prime⟩ | ⟨axis,prime,m⟩ | ⟨axis,_⟩)
  · change (x : Int) ≠ 0 at hx
    rw [if_neg (by omega : x ≠ 0)] at h
    have eq : (normSq (x,y)).toNat = x*x + y*y := by
      simp only [normSq, ← Int.natCast_pow, ← Int.natCast_add, Int.toNat_natCast, Nat.pow_two]
    rw [eq] at prime
    exact divides h prime
  · change (x : Int) = 0 at axis
    change IsPrime y at prime
    change y % 4 = 3 at m
    rw [if_pos (by omega : x = 0),m] at h
    exact divides h prime
  · change (y : Int) = 0 at axis
    omega

private theorem scan_sound {y x a n : Nat} {r : Row} {ds : List Nat}
    (ok : scan y n a r ds = true) (pos : 0 < y) (stop : a+n ≤ 519)
    (lo : a ≤ x) (hi : x < a+n) (prime : GPrime (x,y)) : ∃ c, (x,c) ∈ r := by
  induction n generalizing a r ds with
  | zero => omega
  | succ n ih =>
    rw [scan.eq_def] at ok
    dsimp only at ok
    split at ok
    · rename_i eq
      rw [Nat.beq_eq] at eq
      cases r with
      | nil =>
        change 519 = a at eq
        omega
      | cons p rest =>
        rcases p with ⟨u,c⟩
        change u = a at eq
        by_cases here : a = x
        · exact ⟨c,by rw [eq,here]; exact List.mem_cons_self⟩
        · obtain ⟨k,h⟩ := ih ok (by omega) (by omega) (by omega)
          exact ⟨k,List.mem_cons_of_mem _ h⟩
    · cases ds with
      | nil => contradiction
      | cons d rest =>
        change (blank a y d && scan y n (a+1) r rest) = true at ok
        rw [Bool.and_eq_true] at ok
        have : x ≠ a := fun eq => reject pos ok.1 (eq ▸ prime)
        exact ih ok.2 (by omega) (by omega) (by omega)

/-- The labels on different drawings may disagree, even at a mark
    they have in common. Only its presence needs to survive. -/
private theorem transfer {s r : Row} {x c : Nat}
    (same : s.map Prod.fst = r.map Prod.fst) (mem : (x,c) ∈ r) :
    ∃ a, (x,a) ∈ s := by
  have m : x ∈ s.map Prod.fst := same ▸ List.mem_map.mpr ⟨(x,c),mem,rfl⟩
  obtain ⟨⟨a,b⟩,h,e⟩ := List.mem_map.mp m
  change a = x at e
  exact ⟨b,e ▸ h⟩

private structure Page (f : Rates) (cap : Int) (erase : Bool) (cost t : Nat) : Prop where
  complete : ∀ x, x < width t → (dot x t).1 ≤ cap →
    (erase = true → dot x t ≠ (450,60010451)) → GPrime (dot x t) → ∃ a, (x,a) ∈ f t
  ends : prices (f t) t cost = true
  near : agrees f t = true

private theorem read_row {f g h : Rates} {t : Nat} {ds : List Nat}
    (ok : test f g h t ds = true) :
    Page f 450 false 8426 t ∧ Page g 518 false 8415 t ∧ Page h 518 true 8423 t ∧
      checkpoints (g t) t 2700 = true ∧ checkpoints (h t) t 2708 = true := by
  simp only [test,Bool.and_eq_true,beq_iff_eq] at ok
  obtain ⟨⟨⟨⟨⟨⟨⟨⟨⟨⟨all,oneRow⟩,twoRows⟩,pf⟩,pg⟩,ph⟩,af⟩,ag⟩,ah⟩,cg⟩,ch⟩ := ok
  have keep {x : Nat} (bound : x < width t) (prime : GPrime (dot x t)) : ∃ a, (x,a) ∈ g t := by
    have prim : GPrime (x,(↑(60000000+t : Nat) : Int)) := by
      simpa only [dot,Int.natCast_add] using prime
    exact scan_sound all (by omega) (by unfold width; split <;> decide)
      (Nat.zero_le _) (by omega) prim
  refine ⟨⟨?_,pf,af⟩,⟨fun _ w _ _ => keep w,pg,ag⟩,⟨?_,ph,ah⟩,cg,ch⟩
  · intro x w cap _ prime
    obtain ⟨c,m⟩ := keep w prime
    simp only [dot] at cap
    exact transfer (c:=c) oneRow (List.mem_filter.mpr ⟨m,Nat.ble_eq.mpr (by dsimp; omega)⟩)
  · intro x w _ allowed prime
    obtain ⟨c,m⟩ := keep w prime
    apply transfer (c:=c) twoRows
    unfold erasedRow
    split
    · rename_i hr
      rw [Nat.beq_eq] at hr
      have off : x ≠ 450 := by
        intro e
        apply allowed rfl
        rw [hr,e]
        rfl
      exact List.mem_filter.mpr ⟨m,by rw [Bool.not_eq_true',← Bool.not_eq_true,Nat.beq_eq]; exact off⟩
    · exact m

/-- At the top level only the axis reaches the circle. At one unit
    below the bottom even x = 518 cannot reach it. -/
private theorem locate {p : Point} (hp : Ring (Oct GPrime) 60000000 60032768 p)
    (cap : p.1 ≤ 518) : ∃ x t : Nat, p = dot x t ∧ t < 32769 ∧ x < width t := by
  obtain ⟨⟨_,pos,oct⟩,lo,hi⟩ := hp
  unfold normSq at lo hi
  have left := sq_nonneg p.1
  have right := sq_mono pos cap
  have bottom : 60000000 ≤ p.2 := by
    apply Int.le_of_not_gt
    intro bad
    have := sq_mono (Int.le_trans pos oct) (show p.2 ≤ 59999999 by omega)
    omega
  have top := (abs_bound_of_sq_le (v:=60032768) (u:=p.2) (by decide) (by omega)).2
  refine ⟨p.1.toNat,(p.2-60000000).toNat,Prod.ext ?_ ?_,by omega,?_⟩
  · dsimp [dot]
    omega
  · dsimp [dot]
    omega
  · unfold width
    split
    · rename_i eq
      rw [Nat.beq_eq] at eq
      have edge : p.2 = 60032768 := by omega
      rw [edge] at hi
      have zero := abs_bound_of_sq_le (v:=0) (u:=p.1) (by decide) (by omega)
      omega
    · omega

private theorem start {x t : Nat} (near : SqrtSumLE (normSq (dot x t)) (60000000^2) 40) :
    t ≤ 6 := by
  apply Nat.le_of_not_gt
  intro beyond
  have gap : (60000007 : Int)^2 ≤ normSq (dot x t) := by
    have lo := sq_mono (show (0 : Int) ≤ 60000007 by decide)
      (show (60000007 : Int) ≤ 60000000+t by omega)
    have := sq_nonneg (x : Int)
    dsimp [dot,normSq]
    omega
  exact (by decide : ¬ SqrtSumLE (60000007^2) (60000000^2) 40)
    (near.mono (by decide) (by decide) gap (Int.le_refl _) (Int.le_refl _))

private theorem finish {x t : Nat} (cap : (dot x t).1 ≤ 518)
    (near : SqrtSumLE (60032768^2) (normSq (dot x t)) 40) : 32762 ≤ t := by
  apply Nat.le_of_not_gt
  intro below
  have gap : normSq (dot x t) ≤ (518 : Int)^2 + 60032761^2 := by
    dsimp [dot] at cap
    exact Int.add_le_add (sq_mono (Int.natCast_nonneg _) cap)
      (sq_mono (x:=60000000+(t : Int)) (by omega) (by omega))
  exact (by decide : ¬ SqrtSumLE (60032768^2) (518^2 + 60032761^2) 40)
    (near.mono (normSq_nonneg _) (by decide) (Int.le_refl _) gap (Int.le_refl _))

/-- A price written beside a particular prime. -/
def Mark (f : Rates) (p : Point) (a : Nat) : Prop :=
  ∃ x t : Nat, p = dot x t ∧ t < 32769 ∧ (x,a) ∈ f t

private structure Valid (f : Rates) (cap : Int) (erase : Bool) (n : Nat) : Prop where
  stop : cap ≤ 518
  read : ∀ t, t < 32769 → Page f cap erase n t

variable {f g h : Rates} {cap : Int} {erase : Bool} {n m a b : Nat}
  {p q : Point} {xs : List Point}

private theorem Valid.mark (ok : Valid f cap erase n)
    (hp : Ring (Oct GPrime) 60000000 60032768 p)
    (inStrip : p.1 ≤ cap ∧ (erase = true → p ≠ (450,60010451))) : ∃ a, Mark f p a := by
  obtain ⟨x,t,rfl,hi,w⟩ := locate hp (Int.le_trans inStrip.1 ok.stop)
  obtain ⟨a,m⟩ := (ok.read t hi).complete x w inStrip.1 inStrip.2 hp.1.1
  exact ⟨a,x,t,rfl,hi,m⟩

private theorem Valid.depart (ok : Valid f cap erase n) (mark : Mark f p a)
    (first : SqrtSumLE (normSq p) (60000000^2) 40) : a = 0 := by
  obtain ⟨x,t,rfl,hi,m⟩ := mark
  have prices_ok := (ok.read t hi).ends
  simp only [prices,Bool.and_eq_true,Bool.or_eq_true,Nat.blt_eq] at prices_ok
  have chk := prices_ok.1.resolve_left (Nat.not_lt.mpr (start first))
  exact Nat.beq_eq.mp (List.all_eq_true.mp chk _ m)

private theorem Valid.arrive (ok : Valid f cap erase n) (mark : Mark f q b)
    (bound : q.1 ≤ cap) (last : SqrtSumLE (60032768^2) (normSq q) 40) : 2*n ≤ b := by
  obtain ⟨x,t,rfl,hi,m⟩ := mark
  have prices_ok := (ok.read t hi).ends
  simp only [prices,Bool.and_eq_true,Bool.or_eq_true,Nat.blt_eq] at prices_ok
  have stop := finish (Int.le_trans bound ok.stop) last
  have chk := prices_ok.2.resolve_left (Nat.not_lt.mpr stop)
  exact Nat.ble_eq.mp (List.all_eq_true.mp chk _ m)

private theorem Valid.step (ok : Valid f cap erase n)
    (pa : Mark f p a) (qb : Mark f q b) (jump : distSq p q ≤ 40) : b ≤ a+2 := by
  obtain ⟨x,t,rfl,hi,m⟩ := pa
  obtain ⟨u,v,rfl,hv,k⟩ := qb
  exact adjacent (ok.read t hi).near (ok.read v hv).near m k jump

/-- Suppose we have m jumps left. We can afford at most a + 2m at the
    finish. If this is exactly the price we need, no jump can save even
    one unit. This argument does not assume we followed a search tree. -/
private theorem Valid.budget (ok : Valid f cap erase n)
    (path : Checked 40 60000000 60032768 p m xs q)
    (within : ∀ z ∈ p :: xs, z.1 ≤ cap ∧ (erase = true → z ≠ (450,60010451)))
    (last : SqrtSumLE (60032768^2) (normSq q) 40) (mark : Mark f p a) :
    2*n ≤ a+2*m ∧
    (2*n = a+2*m → ∀ i, i ≤ m →
      ∃ z, ((p::xs).drop i).head? = some z ∧ Mark f z (a+2*i)) := by
  induction path generalizing a with
  | stop =>
    refine ⟨by simpa using ok.arrive mark (within _ List.mem_cons_self).1 last, ?_⟩
    intro _ i le
    rw [Nat.eq_zero_of_le_zero le]
    exact ⟨_,rfl,by simpa using mark⟩
  | @jump p u q m xs edge rest ih =>
    have kept := fun z hz => within z (List.mem_cons_of_mem _ hz)
    obtain ⟨b,next⟩ := ok.mark rest.first (kept _ List.mem_cons_self)
    have step := ok.step mark next edge.2.2.2
    obtain ⟨bound,tight⟩ := ih kept last next
    refine ⟨by omega,?_⟩
    intro eq i small
    cases i with
    | zero => exact ⟨_,rfl,by simpa using mark⟩
    | succ i =>
      rw [show a + 2*i.succ = b + 2*i by omega]
      exact tight (by omega) i (by omega)

def Priced (f : Rates) (cap : Int) (erase : Bool) (n : Nat) : Prop :=
  ∀ {p q : Point} {xs : List Point}, Checked 40 60000000 60032768 p n xs q →
    (∀ z ∈ p :: xs, z.1 ≤ cap ∧ (erase = true → z ≠ (450,60010451))) →
    SqrtSumLE (normSq p) (60000000^2) 40 → SqrtSumLE (60032768^2) (normSq q) 40 →
    ∀ i, i ≤ n → ∃ z, ((p::xs).drop i).head? = some z ∧ Mark f z (2*i)

private theorem Valid.bounds (ok : Valid f cap erase n) :
    Lower cap erase n ∧ Priced f cap erase n := by
  constructor
  · intro p q m xs path within first last
    obtain ⟨a,mark⟩ := ok.mark path.first (within _ List.mem_cons_self)
    have := ok.depart mark first
    have bound := (ok.budget path within last mark).1
    omega
  · intro p q xs path within first last
    obtain ⟨a,mark⟩ := ok.mark path.first (within _ List.mem_cons_self)
    have zero := ok.depart mark first
    subst a
    simpa only [Nat.zero_add] using (ok.budget path within last mark).2 (Nat.zero_add _).symm

private theorem three (ok : Block f g h 0 32769) :
    Valid f 450 false 8426 ∧ Valid g 518 false 8415 ∧ Valid h 518 true 8423 := by
  have row := fun t hi => read_row (ok t (Nat.zero_le _) hi).choose_spec
  exact ⟨⟨by decide,fun t hi => (row t hi).1⟩, ⟨by decide,fun t hi => (row t hi).2.1⟩,
    ⟨by decide,fun t hi => (row t hi).2.2.1⟩⟩

theorem lower (ok : Block f g h 0 32769) :
    Lower 450 false 8426 ∧ Lower 518 false 8415 ∧ Lower 518 true 8423 :=
  let ⟨a,b,c⟩ := three ok
  ⟨a.bounds.1,b.bounds.1,c.bounds.1⟩

theorem priced (ok : Block f g h 0 32769) :
    Priced f 450 false 8426 ∧ Priced g 518 false 8415 ∧ Priced h 518 true 8423 :=
  let ⟨a,b,c⟩ := three ok
  ⟨a.bounds.2,b.bounds.2,c.bounds.2⟩

def Forced (erase : Bool) (n k : Nat) : Prop :=
  ∀ {p q : Point} {xs : List Point}, Checked 40 60000000 60032768 p n xs q →
    (∀ z ∈ p :: xs, z.1 ≤ 518 ∧ (erase = true → z ≠ (450,60010451))) →
    SqrtSumLE (normSq p) (60000000^2) 40 → SqrtSumLE (60032768^2) (normSq q) 40 →
    ((p::xs).drop 2666).head? = some (444,60010405) ∧
      ((p::xs).drop k).head? = some (442,60010533)

private theorem inspect {k x t : Nat} {r : Row}
    (check : checkpoints r t k = true) (mem : (x,a) ∈ r) :
    (a = 5332 → x = 444 ∧ t = 10405) ∧ (a = 2*k → x = 442 ∧ t = 10533) := by
  unfold checkpoints at check
  have h := List.all_eq_true.mp check _ mem
  simp only [Bool.and_eq_true,Bool.or_eq_true,Bool.not_eq_true',← Bool.not_eq_true,Nat.beq_eq] at h
  exact ⟨fun e => h.1.resolve_left (fun no => no e),
         fun e => h.2.resolve_left (fun no => no e)⟩

private theorem via {k : Nat} (table : Priced f 518 erase n)
    (checks : ∀ t, t < 32769 → checkpoints (f t) t k = true)
    (oneStop : 2666 ≤ n) (twoStops : k ≤ n) : Forced erase n k := by
  intro p q xs path within first last
  have read := table path within first last
  constructor
  · obtain ⟨_,atA,x,t,rfl,hi,mem⟩ := read 2666 oneStop
    have here := (inspect (checks t hi) mem).1 rfl
    rw [atA,here.1,here.2]
    rfl
  · obtain ⟨_,atB,x,t,rfl,hi,mem⟩ := read k twoStops
    have here := (inspect (checks t hi) mem).2 rfl
    rw [atB,here.1,here.2]
    rfl

/-- The same two compulsory stops, even if a rival changes both
    endpoints. With Z erased the second stop comes eight jumps later. -/
theorem forced (ok : Block f g h 0 32769) :
    Forced false 8415 2700 ∧ Forced true 8423 2708 := by
  have each := fun t hi => (read_row (ok t (Nat.zero_le _) hi).choose_spec).2.2.2
  exact ⟨via (priced ok).2.1 (fun t hi => (each t hi).1) (by decide) (by decide),
    via (priced ok).2.2 (fun t hi => (each t hi).2) (by decide) (by decide)⟩

end TileOp.Corridor
