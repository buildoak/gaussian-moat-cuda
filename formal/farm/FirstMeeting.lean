import Farm

/-!
# Three changes of halo on the two farms in Figure 17

The start belongs only to T. The finish belongs only to U. A walk
connects them in the union. There is no point where a walk confined
to T from the start can meet a walk confined to U from the finish.

Assign each jump to either halo containing it. For *every* assignment
of *every* walk the changes include T to U at port 12, U to T at
port 6 and T to U at port 5, in that order. Other changes and returns
are allowed. The same argument works for any two exclusive endpoints in these
local components.
-/

namespace TileOp.Farm.FirstMeeting
open Radial
set_option Elab.async false
set_option maxHeartbeats 1200000
set_option maxRecDepth 8192

def start : Point := (19999993,70207192)
def finish : Point := (20000008,70207013)
def twelve : Point := (19999997,70207188)
def six : Point := (20000003,70207078)
def five : Point := (20000005,70207014)

variable {p q : Point} {a b : Bool} {r s : Nat}

/-- In the union, the abscissa alone settles membership in either halo. -/
private theorem sides (h : pair p) :
    (inside p ↔ p.1.toNat ≤ 20000006) ∧ (East.inside p ↔ 19999994 ≤ p.1.toNat) := by
  have site : shell.graph.point p := h.elim And.left And.left
  have bounds : Grid.Halo 256 shell.C 78124 274246 p.1.toNat p.2.toNat ∨
      Grid.Halo 256 shell.C 78125 274246 p.1.toNat p.2.toNat :=
    h.imp And.right And.right
  change ((shell.graph.point p ∧ Grid.Halo 256 shell.C 78124 274246 p.1.toNat p.2.toNat) ↔ _) ∧
    ((shell.graph.point p ∧ Grid.Halo 256 shell.C 78125 274246 p.1.toNat p.2.toNat) ↔ _)
  simp only [margin, Grid.Halo, Grid.WideBand, site, true_and] at bounds ⊢
  omega

def group25 (x : Point) := ∃ i, i < 2506 ∧ point i = x ∧ root i = 877
def group22 (x : Point) := ∃ i, i < 2540 ∧ East.point i = x ∧ East.root i = 301

theorem selected : group25 start ∧ group22 finish :=
  ⟨⟨2070,by decide,by decide +kernel,by decide +kernel⟩,
   ⟨372,by decide,by decide +kernel,by decide +kernel⟩⟩

theorem endpoints :
    inside start ∧ ¬ East.inside start ∧ East.inside finish ∧ ¬ inside finish ∧
    start.1 < 19999994 ∧ 20000006 < finish.1 ∧
    root 2070 = 877 ∧ label 2070 = 25 ∧ East.root 372 = 301 ∧ East.label 372 = 22 := by
  have l : inside start := (sites _).mpr ⟨2070,by decide,by decide +kernel⟩
  have u : East.inside finish := (East.sites _).mpr ⟨372,by decide,by decide +kernel⟩
  refine ⟨l,fun h => ?_,u,fun h => ?_,by decide +kernel⟩
  · exact (by decide : ¬ 19999994 ≤ start.1.toNat) ((sides (.inl l)).2.mp h)
  · exact (by decide : ¬ finish.1.toNat ≤ 20000006) ((sides (.inr u)).1.mp h)

private theorem overlap : strip .right p ↔ inside p ∧ East.inside p := by
  constructor
  · intro h
    have t := (Grid.shared_strip facing).mp h.2
    exact ⟨⟨h.1,t.1⟩,⟨h.1,t.2⟩⟩
  · rintro ⟨l,u⟩
    exact ⟨l.1,(Grid.shared_strip facing).mpr ⟨l.2,u.2⟩⟩

private theorem population {n m r : Nat} {site : Nat → Point} {group slot : Nat → Nat}
    {other : Point → Prop}
    (distinct : ∀ i j, i < j → j < n → site i ≠ site j)
    (boundary : ∀ i, i < n → (other (site i) ↔ slot i ≠ 0))
    (size : ((List.range n).filter fun i => decide (group i = r ∧ slot i = 0)).length = m) :
    HasSize (fun p => (∃ i, i < n ∧ site i = p ∧ group i = r) ∧ ¬ other p) m := by
  let ids := (List.range n).filter fun i => decide (group i = r ∧ slot i = 0)
  refine ⟨ids.map site,?_,?_,(List.length_map _).trans size⟩
  · apply List.pairwise_map.mpr
    apply List.pairwise_filter.mpr
    apply List.Pairwise.imp_of_mem _ List.pairwise_lt_range
    intro i j _ hj lt _ _
    exact distinct i j lt (List.mem_range.mp hj)
  · intro p
    simp only [ids,List.mem_map,List.mem_filter,List.mem_range,decide_eq_true_eq]
    constructor
    · rintro ⟨i,⟨hi,ri,zero⟩,rfl⟩
      exact ⟨⟨i,hi,rfl,ri⟩,fun h => (boundary i hi).mp h zero⟩
    · rintro ⟨⟨i,hi,rfl,ri⟩,outside⟩
      have zero : slot i = 0 := by
        by_cases e : slot i = 0
        · exact e
        · exact (outside ((boundary i hi).mpr e)).elim
      exact ⟨i,⟨hi,ri,zero⟩,rfl⟩

set_option maxHeartbeats 5000000 in
/-- There are 948 × 7 = 6636 ordered choices of exclusive endpoints.
    Both counts are of distinct points. -/
theorem populations :
    HasSize (fun p => group25 p ∧ ¬ East.inside p) 948 ∧
    HasSize (fun p => group22 p ∧ ¬ inside p) 7 := by
  constructor
  · apply population (n := 2506) (r := 877) (site := point) (group := root)
      (slot := port .right) (other := East.inside)
    · intro i j lt hj eq
      have := ordered i j lt hj
      simp only [point,x,y,Prod.mk.injEq] at eq
      omega
    · intro i hi
      rw [← (members sites .right i hi).1,overlap]
      exact ⟨fun u => ⟨(sites _).mpr ⟨i,hi,rfl⟩,u⟩,And.right⟩
    · decide +kernel
  · apply population (n := 2540) (r := 301) (site := East.point) (group := East.root)
      (slot := East.port .left) (other := inside)
    · intro i j lt hj eq
      have := East.ordered i j lt hj
      simp only [East.point,East.x,East.y,Prod.mk.injEq] at eq
      omega
    · intro i hi
      rw [← (East.members East.sites .left i hi).1,← same_strip,overlap]
      exact ⟨fun l => ⟨l,(East.sites _).mpr ⟨i,hi,rfl⟩⟩,And.left⟩
    · decide +kernel

/-! ## A walk of 51 jumps

The two middle lists give the successive landings by local site number.
The first and last jumps go directly between an exclusive point and the strip. -/

def acrossU : List Point :=
  [2051,2085,2035,1982,1921,1912,1872,1854,1810,1756,
   1702,1661,1608,1581,1523,1480,1452,1404,1361,1304,
   1265,1216,1199,1145,1138,1086,1057,1005,1011,1009].map East.point

def acrossT : List Point :=
  [976,938,880,843,823,768,711,677,623,595,
   574,517,483,450,429,421,422,399,400].map point

def Walk (V : Point → Prop) (goal : Point) : Point → List Point → Prop
  | x, [] => x = goal
  | x, y::ys => Edge V 36 x y ∧ Walk V goal y ys

private def check (atSite : Nat → Point) (limit : Nat) (goal : Point) :
    Nat → List Nat → Bool
  | i, [] => decide (atSite i = goal)
  | i, j::js => decide (i < limit ∧ j < limit ∧ atSite i ≠ atSite j ∧
      distSq (atSite i) (atSite j) ≤ 36) && check atSite limit goal j js

private theorem sound {V : Point → Prop} {atSite : Nat → Point} {limit : Nat}
    (ok : ∀ i, i < limit → V (atSite i)) (i : Nat) (js : List Nat)
    (test : check atSite limit q i js = true) :
    Walk V q (atSite i) (js.map atSite) := by
  induction js generalizing i with
  | nil =>
    rw [check,decide_eq_true_eq] at test
    exact test
  | cons j js ih =>
    rw [check, Bool.and_eq_true, decide_eq_true_eq] at test
    exact ⟨⟨ok i test.1.1,ok j test.1.2.1,test.1.2.2⟩,ih j test.2⟩

theorem route :
    names .right 12 twelve ∧ names .right 6 six ∧ names .right 5 five ∧
    Edge inside 36 start twelve ∧
    Walk East.inside six twelve acrossU ∧ acrossU.length = 30 ∧
    Walk inside five six acrossT ∧ acrossT.length = 19 ∧
    Edge East.inside 36 five finish := by
  refine ⟨⟨2030,by decide,by decide +kernel,by decide +kernel⟩,
          ⟨999,by decide,by decide +kernel,by decide +kernel⟩,
          ⟨400,by decide,by decide +kernel,by decide +kernel⟩,
          ⟨endpoints.1,(sites _).mpr ⟨2030,by decide,by decide +kernel⟩,by decide⟩,
          ?_,by decide,?_,by decide,
          ⟨(East.sites _).mpr ⟨383,by decide,by decide +kernel⟩,endpoints.2.2.1,by decide⟩⟩
  · rw [show twelve = East.point 2034 by decide +kernel]
    unfold acrossU
    apply sound (limit := 2540) (fun i hi => (East.sites _).mpr ⟨i,hi,rfl⟩)
    decide +kernel
  · rw [show six = point 999 by decide +kernel]
    unfold acrossT
    apply sound (limit := 2506) (fun i hi => (sites _).mpr ⟨i,hi,rfl⟩)
    decide +kernel

private theorem joined {V : Point → Prop} {xs : List Point} (h : Walk V q p xs) :
    Reach (Edge V 36) p q := by
  induction xs generalizing p with
  | nil =>
    change p = q at h
    subst q
    exact .refl
  | cons x xs ih =>
    rw [Walk] at h
    exact (Reach.single h.1).trans (ih h.2)

theorem connected : Reach (Edge pair 36) start finish := by
  obtain ⟨_,_,_,firstJump,u,_,t,_,lastJump⟩ := route
  have left (x y : Point) (e : Edge inside 36 x y) : Edge pair 36 x y :=
    ⟨.inl e.1,.inl e.2.1,e.2.2⟩
  have right (x y : Point) (e : Edge East.inside 36 x y) : Edge pair 36 x y :=
    ⟨.inr e.1,.inr e.2.1,e.2.2⟩
  exact (((Reach.single (left _ _ firstJump)).trans ((joined u).mono right)).trans
    ((joined t).mono left)).step (right _ _ lastJump)

/-! ## Give each local component a number

In T give root 877 level 0 and root 5 level 2. In U give roots
1561, 65 and 301 levels 0, 2 and 3 respectively. Everything else has
level 1. The two farmers agree except at the three indicated ports.
The level stays constant along a walk in a single halo.
-/

/-- False selects T and true selects U. -/
def halo (useU : Bool) : Point → Prop := if useU then East.inside else inside

private def westLevel (i : Nat) := if i = 877 then 0 else if i = 5 then 2 else 1
private def eastLevel (i : Nat) :=
  if i = 1561 then 0 else if i = 65 then 2 else if i = 301 then 3 else 1

private def Mark : Bool → Point → Nat → Prop
  | false, x, n => ∃ i, i < 2506 ∧ point i = x ∧ westLevel (root i) = n
  | true, x, n => ∃ i, i < 2540 ∧ East.point i = x ∧ eastLevel (East.root i) = n

private theorem level (h : halo b p) : ∃ r, Mark b p r := by
  cases b
  · obtain ⟨i,hi,rfl⟩ := (sites p).mp h
    exact ⟨_,i,hi,rfl,rfl⟩
  · obtain ⟨i,hi,rfl⟩ := (East.sites p).mp h
    exact ⟨_,i,hi,rfl,rfl⟩

private theorem member (h : Mark b p r) : halo b p := by
  cases b
  · obtain ⟨i,hi,rfl,_⟩ := h
    exact (sites _).mpr ⟨i,hi,rfl⟩
  · obtain ⟨i,hi,rfl,_⟩ := h
    exact (East.sites _).mpr ⟨i,hi,rfl⟩

private theorem sameLevel (x : Mark b p r) (y : Mark b q s)
    (h : Reach (Edge (halo b) 36) p q) : r = s := by
  cases b
  · obtain ⟨i,hi,rfl,rfl⟩ := x
    obtain ⟨j,hj,rfl,rfl⟩ := y
    exact congrArg westLevel ((roots sites ordered i j hi hj).mp h)
  · obtain ⟨i,hi,rfl,rfl⟩ := x
    obtain ⟨j,hj,rfl,rfl⟩ := y
    exact congrArg eastLevel ((East.roots East.sites East.ordered i j hi hj).mp h)

private theorem carry (x : Mark b p r) (h : Reach (Edge (halo b) 36) p q) :
    Mark b q r := by
  have endSite : halo b q := by
    cases h with
    | refl => exact member x
    | step _ e => exact e.2.1
  obtain ⟨s,y⟩ := level endSite
  exact (sameLevel x y h).symm ▸ y

private theorem initial (g : group25 p) : Mark false p 0 := by
  obtain ⟨i,hi,eq,e⟩ := g
  exact ⟨i,hi,eq,congrArg westLevel e⟩

private theorem finalLevel (g : group22 p) : Mark true p 3 := by
  obtain ⟨i,hi,eq,e⟩ := g
  exact ⟨i,hi,eq,congrArg eastLevel e⟩

/-! ## At which sites can the level increase? -/

private def owner (n : Nat) := n % 2 == 1
private def gate (n : Nat) := if n = 0 then 12 else if n = 1 then 6 else 5

private def Rule (a b : Bool) (r s k : Nat) : Prop :=
  r < s → s = r+1 ∧ a = owner r ∧ b = owner (r+1) ∧ k = gate r

private def Agrees (u v k : Nat) : Prop :=
  Rule false true u v k ∧ Rule true false v u k

private theorem sixteen {k : Nat} (lo : 1 ≤ k) (hi : k ≤ 16) :
    Agrees (westLevel (root (rep .right k))) (eastLevel (East.root (East.rep .left k))) k := by
  have h : ∀ i : Fin 16, Agrees (westLevel (root (rep .right (i.val+1))))
      (eastLevel (East.root (East.rep .left (i.val+1)))) (i.val+1) := by
    unfold Agrees Rule
    decide +kernel
  simpa only [Nat.sub_add_cancel lo] using h ⟨k-1,by omega⟩

/-- Transfer the check on the sixteen representatives to every shared
    prime. The two site indices at the same point can be different. -/
private theorem shared (x : Mark false p r) (y : Mark true p s) :
    ∃ k, names .right k p ∧ Agrees r s k := by
  have onStrip : strip .right p := overlap.mpr ⟨member x,member y⟩
  obtain ⟨i,hi,rfl,rfl⟩ := x
  obtain ⟨j,hj,eq,rfl⟩ := y
  let k := port .right i
  have lo : 1 ≤ k := Nat.one_le_iff_ne_zero.mpr ((members sites .right i hi).1.mp onStrip)
  have hi16 : k ≤ 16 := (members sites .right i hi).2
  have here : names .right k (point i) := ⟨i,hi,rfl,rfl⟩
  have there := (matching k lo hi16 _).mp here
  have l := ((names_iff .right k _ lo hi16).mp here).2
  have u := ((East.names_iff .left k _ lo hi16).mp there).2
  have tRoot : root i = root (rep .right k) := by
    apply (roots sites ordered i _ hi (first .right k lo hi16).1).mp
    exact l.mono fun _ _ e =>
      ⟨⟨e.1.1,shell.valid.strip_inside _ _ _ e.1.2⟩,
       ⟨e.2.1.1,shell.valid.strip_inside _ _ _ e.2.1.2⟩,e.2.2⟩
  have uRoot : East.root j = East.root (East.rep .left k) := by
    apply (East.roots East.sites East.ordered j _ hj (East.first .left k lo hi16).1).mp
    rw [eq]
    exact u.mono fun _ _ e =>
      ⟨⟨e.1.1,East.shell.valid.strip_inside _ _ _ e.1.2⟩,
       ⟨e.2.1.1,East.shell.valid.strip_inside _ _ _ e.2.1.2⟩,e.2.2⟩
  refine ⟨k,here,?_⟩
  rw [tRoot,uRoot]
  exact sixteen lo hi16

private theorem increase (x : Mark a p r) (y : Mark b p s) (lt : r < s) :
    s = r+1 ∧ a = owner r ∧ b = owner (r+1) ∧ names .right (gate r) p := by
  have useRule {k : Nat} (name : names .right k p) (h : Rule a b r s k) :
      s = r+1 ∧ a = owner r ∧ b = owner (r+1) ∧ names .right (gate r) p := by
    obtain ⟨one,old,new,eq⟩ := h lt
    exact ⟨one,old,new,eq ▸ name⟩
  cases a <;> cases b
  · exact (Nat.ne_of_lt lt (sameLevel x y .refl)).elim
  · obtain ⟨k,name,ok⟩ := shared x y
    exact useRule name ok.1
  · obtain ⟨k,name,ok⟩ := shared y x
    exact useRule name ok.2
  · exact (Nat.ne_of_lt lt (sameLevel x y .refl)).elim

/-- The meeting point ranges over the entire lattice. The endpoints here
    may be any members of the indicated local components. -/
theorem between_groups (x : group25 p) (y : group22 q) :
    Reach (Edge pair 36) p q ∧
    ¬ ∃ z, Reach (Edge inside 36) p z ∧ Reach (Edge East.inside 36) z q := by
  constructor
  · obtain ⟨i,hi,rfl,ri⟩ := x
    obtain ⟨j,hj,rfl,rj⟩ := y
    obtain ⟨a,ha,ea,ra⟩ := selected.1
    obtain ⟨b,hb,eb,rb⟩ := selected.2
    have l := (roots sites ordered i a hi ha).mpr (ri.trans ra.symm)
    have u := (East.roots East.sites East.ordered b j hb hj).mpr (rb.trans rj.symm)
    rw [ea] at l
    rw [eb] at u
    have toStart : Reach (Edge pair 36) (point i) start :=
      l.mono fun _ _ e => ⟨.inl e.1,.inl e.2.1,e.2.2⟩
    exact (toStart.trans connected).trans
      (u.mono fun _ _ e => ⟨.inr e.1,.inr e.2.1,e.2.2⟩)
  · rintro ⟨z,l,u⟩
    have low := carry (initial x) l
    have high := carry (finalLevel y) (u.symm (edge_symm _ _))
    exact (by decide : (3 : Nat) ≠ 0+1) (increase low high (by decide)).1

/-- Even if they both set off, the farmers cannot meet. -/
theorem no_meeting :
    ¬ ∃ p, Reach (Edge inside 36) start p ∧ Reach (Edge East.inside 36) finish p := by
  rintro ⟨p,l,u⟩
  exact (between_groups selected.1 selected.2).2 ⟨p,l,u.symm (edge_symm _ _)⟩

/-! ## Every walk, with any choice of halo for a jump in the overlap -/

variable {w : Nat → Point} {f : Nat → Bool} {n : Nat}

/-- A choice for each jump. Only indices below n matter. -/
def Assignment (w : Nat → Point) (n : Nat) (f : Nat → Bool) : Prop :=
  ∀ i, i < n → Edge (halo (f i)) 36 (w i) (w (i+1))

theorem assignable (walk : ∀ i, i < n → Edge pair 36 (w i) (w (i+1))) :
    ∃ f, Assignment w n f := by
  refine ⟨fun i => decide (20000006 < (w i).1.toNat ∨ 20000006 < (w (i+1)).1.toNat),?_⟩
  intro i hi
  have e := walk i hi
  have near := (bounds_of_distSq (C := 6) (by decide) (by decide) e.2.2.2).1
  unfold halo
  split
  · rename_i right
    rw [decide_eq_true_eq] at right
    exact ⟨(sides e.1).2.mpr (by omega),(sides e.2.1).2.mpr (by omega),e.2.2⟩
  · rename_i left
    rw [decide_eq_true_eq] at left
    exact ⟨(sides e.1).1.mpr (by omega),(sides e.2.1).1.mpr (by omega),e.2.2⟩

/-- Work backwards from a level above r. Each jump has a single level.
    At some step the incoming jump has level r and the next one r+1. -/
private theorem previous (beginning : group25 (w 0)) (onlyT : ¬ East.inside (w 0))
    (steps : Assignment w n f)
    (endMark : Mark (f n) (w n) s) (above : r < s) :
    ∃ i, i < n ∧ Mark (f i) (w i) r ∧
      f i = owner r ∧ f (i+1) = owner (r+1) ∧ names .right (gate r) (w (i+1)) := by
  induction n generalizing s with
  | zero =>
    cases h : f 0 <;> rw [h] at endMark
    · have := sameLevel (initial beginning) endMark .refl
      omega
    · exact (onlyT (member endMark)).elim
  | succ n ih =>
    have jump := steps n (Nat.lt_succ_self _)
    obtain ⟨k,low⟩ := level jump.1
    by_cases passed : r < k
    · obtain ⟨i,lt,rest⟩ := ih (fun j hj => steps j (by omega)) low passed
      exact ⟨i,by omega,rest⟩
    · obtain ⟨one,changes⟩ := increase (carry low (.single jump)) endMark (by omega)
      have : k = r := by omega
      subst k
      exact ⟨n,Nat.lt_succ_self _,low,changes⟩

/-- The change at w (i+1) lies between jumps i and i+1. All three changes
    are strictly internal. The walk may revisit any point or any port. -/
theorem forced (beginning : group25 (w 0)) (onlyT : ¬ East.inside (w 0))
    (ending : group22 (w n)) (onlyU : ¬ inside (w n))
    (steps : Assignment w n f) :
    ∃ i j k, i < j ∧ j < k ∧ k+1 < n ∧
      (f i = false ∧ f (i+1) = true ∧ names .right 12 (w (i+1))) ∧
      (f j = true ∧ f (j+1) = false ∧ names .right 6 (w (j+1))) ∧
      (f k = false ∧ f (k+1) = true ∧ names .right 5 (w (k+1))) := by
  cases n with
  | zero => exact (onlyT (member (finalLevel ending))).elim
  | succ n =>
    have jump := steps n (Nat.lt_succ_self _)
    have side : f n = true := by
      cases h : f n
      · rw [h] at jump
        exact (onlyU jump.2.1).elim
      · rfl
    have last : Mark (f n) (w n) 3 := by
      rw [side] at jump ⊢
      exact carry (finalLevel ending) (.single (edge_symm _ _ _ _ jump))
    obtain ⟨k,kn,atTwo,five⟩ :=
      previous beginning onlyT (n := n) (fun i hi => steps i (by omega)) last (by decide : 2 < 3)
    obtain ⟨j,jk,atOne,six⟩ :=
      previous beginning onlyT (n := k) (fun i hi => steps i (by omega)) atTwo (by decide : 1 < 2)
    obtain ⟨i,ij,_,twelve⟩ :=
      previous beginning onlyT (n := j) (fun i hi => steps i (by omega)) atOne (by decide : 0 < 1)
    exact ⟨i,j,k,ij,jk,by omega,twelve,six,five⟩

/-- The walk itself need not specify which halo contains each jump. -/
theorem visits (beginning : w 0 = start) (ending : w n = finish)
    (walk : ∀ i, i < n → Edge pair 36 (w i) (w (i+1))) :
    ∃ i j k, 0 < i ∧ i < j ∧ j < k ∧ k < n ∧
      names .right 12 (w i) ∧ names .right 6 (w j) ∧ names .right 5 (w k) := by
  obtain ⟨_,steps⟩ := assignable walk
  obtain ⟨i,j,k,ij,jk,kn,twelve,six,five⟩ := forced
    (by rw [beginning]; exact selected.1) (by rw [beginning]; exact endpoints.2.1)
    (by rw [ending]; exact selected.2) (by rw [ending]; exact endpoints.2.2.2.1) steps
  exact ⟨i+1,j+1,k+1,by omega,by omega,by omega,kn,twelve.2.2,six.2.2,five.2.2⟩

end TileOp.Farm.FirstMeeting
