import TileOp.PrimeCertificate

/-!
# Three visits to the shared strip

The two side-seven squares start at (8596,8659) and (8603,8659).
Enlarge each by three, including the boundary. Keep these two surveys
fixed as K varies. A walk in their union first works at K = 10.
A single meeting between a walk in A and a walk in B costs K = 16.
-/

namespace TileOp.SmallMeeting
open Radial Lucas

set_option Elab.async false

def u : Point := (8599,8656)
def w : Point := (8608,8667)

def survey (lo hi : Int) (p : Point) : Prop :=
  lo ≤ p.1 ∧ p.1 ≤ hi ∧ 8656 ≤ p.2 ∧ p.2 ≤ 8669 ∧ Oct GPrime p

def A := survey 8593 8606
def B := survey 8600 8613
/-- Union of the two surveys. -/
def both (p : Point) := A p ∨ B p
def strip (p : Point) := A p ∧ B p

/-- One change of survey, at a single shared prime. -/
def OneMeeting (K : Int) : Prop :=
  ∃ v, Reach (Edge A K) u v ∧ Reach (Edge B K) v w

/-! ## The complete inventory -/

def dots : List Point :=
  [(8594,8659), (8594,8661), (8594,8665), (8594,8669), (8596,8665),
   (8597,8668), (8599,8656), (8599,8666), (8600,8657), (8600,8663),
   (8600,8669), (8602,8663), (8602,8667), (8603,8658), (8603,8668),
   (8605,8664), (8605,8668), (8606,8659), (8607,8662), (8608,8657),
   (8608,8667), (8610,8657), (8610,8663)]

/- Lucas certificates for the 23 norms and their dependencies. -/
private def p2 := certify 2 1 [] (by decide +kernel)
private def p3 := certify 3 2 [p2] (by decide +kernel)
private def p5 := certify 5 2 [p2,p2] (by decide +kernel)
private def p7 := certify 7 3 [p2,p3] (by decide +kernel)
private def p11 := certify 11 2 [p2,p5] (by decide +kernel)
private def p13 := certify 13 2 [p2,p2,p3] (by decide +kernel)
private def p17 := certify 17 3 [p2,p2,p2,p2] (by decide +kernel)
private def p19 := certify 19 2 [p2,p3,p3] (by decide +kernel)
private def p23 := certify 23 5 [p2,p11] (by decide +kernel)
private def p29 := certify 29 2 [p2,p2,p7] (by decide +kernel)
private def p31 := certify 31 3 [p2,p3,p5] (by decide +kernel)
private def p37 := certify 37 2 [p2,p2,p3,p3] (by decide +kernel)
private def p41 := certify 41 6 [p2,p2,p2,p5] (by decide +kernel)
private def p53 := certify 53 2 [p2,p2,p13] (by decide +kernel)
private def p59 := certify 59 2 [p2,p29] (by decide +kernel)
private def p61 := certify 61 2 [p2,p2,p3,p5] (by decide +kernel)
private def p71 := certify 71 7 [p2,p5,p7] (by decide +kernel)
private def p73 := certify 73 5 [p2,p2,p2,p3,p3] (by decide +kernel)
private def p79 := certify 79 3 [p2,p3,p13] (by decide +kernel)
private def p89 := certify 89 3 [p2,p2,p2,p11] (by decide +kernel)
private def p101 := certify 101 2 [p2,p2,p5,p5] (by decide +kernel)
private def p103 := certify 103 5 [p2,p3,p17] (by decide +kernel)
private def p107 := certify 107 2 [p2,p53] (by decide +kernel)
private def p109 := certify 109 6 [p2,p2,p3,p3,p3] (by decide +kernel)
private def p113 := certify 113 3 [p2,p2,p2,p2,p7] (by decide +kernel)
private def p131 := certify 131 2 [p2,p5,p13] (by decide +kernel)
private def p151 := certify 151 6 [p2,p3,p5,p5] (by decide +kernel)
private def p157 := certify 157 5 [p2,p2,p3,p13] (by decide +kernel)
private def p179 := certify 179 2 [p2,p89] (by decide +kernel)
private def p293 := certify 293 2 [p2,p2,p73] (by decide +kernel)
private def p353 := certify 353 3 [p2,p2,p2,p2,p2,p11] (by decide +kernel)
private def p359 := certify 359 7 [p2,p179] (by decide +kernel)
private def p373 := certify 373 2 [p2,p2,p3,p31] (by decide +kernel)
private def p397 := certify 397 5 [p2,p2,p3,p3,p11] (by decide +kernel)
private def p401 := certify 401 3 [p2,p2,p2,p2,p5,p5] (by decide +kernel)
private def p409 := certify 409 21 [p2,p2,p2,p3,p17] (by decide +kernel)
private def p421 := certify 421 2 [p2,p2,p3,p5,p7] (by decide +kernel)
private def p433 := certify 433 5 [p2,p2,p2,p2,p3,p3,p3] (by decide +kernel)
private def p541 := certify 541 2 [p2,p2,p3,p3,p3,p5] (by decide +kernel)
private def p587 := certify 587 2 [p2,p293] (by decide +kernel)
private def p593 := certify 593 3 [p2,p2,p2,p2,p37] (by decide +kernel)
private def p733 := certify 733 6 [p2,p2,p3,p61] (by decide +kernel)
private def p821 := certify 821 2 [p2,p2,p5,p41] (by decide +kernel)
private def p907 := certify 907 2 [p2,p3,p151] (by decide +kernel)
private def p1009 := certify 1009 11 [p2,p2,p2,p2,p3,p3,p7] (by decide +kernel)
private def p1049 := certify 1049 3 [p2,p2,p2,p131] (by decide +kernel)
private def p1511 := certify 1511 11 [p2,p5,p151] (by decide +kernel)
private def p2089 := certify 2089 7 [p2,p2,p2,p3,p3,p29] (by decide +kernel)
private def p3023 := certify 3023 5 [p2,p1511] (by decide +kernel)
private def p3931 := certify 3931 2 [p2,p3,p5,p131] (by decide +kernel)
private def p4721 := certify 4721 6 [p2,p2,p2,p2,p5,p59] (by decide +kernel)
private def p4909 := certify 4909 6 [p2,p2,p3,p409] (by decide +kernel)
private def p5443 := certify 5443 2 [p2,p3,p907] (by decide +kernel)
private def p6373 := certify 6373 2 [p2,p2,p3,p3,p3,p59] (by decide +kernel)
private def p7481 := certify 7481 6 [p2,p2,p2,p5,p11,p17] (by decide +kernel)
private def p14779 := certify 14779 3 [p2,p3,p3,p821] (by decide +kernel)
private def p18461 := certify 18461 2 [p2,p2,p5,p13,p71] (by decide +kernel)
private def p39139 := certify 39139 7 [p2,p3,p11,p593] (by decide +kernel)
private def p42101 := certify 42101 2 [p2,p2,p5,p5,p421] (by decide +kernel)
private def p50833 := certify 50833 7 [p2,p2,p2,p2,p3,p3,p353] (by decide +kernel)
private def p63743 := certify 63743 5 [p2,p7,p29,p157] (by decide +kernel)
private def p69857 := certify 69857 3 [p2,p2,p2,p2,p2,p37,p59] (by decide +kernel)
private def p72649 := certify 72649 7 [p2,p2,p2,p3,p3,p1009] (by decide +kernel)
private def p84299 := certify 84299 2 [p2,p113,p373] (by decide +kernel)
private def p140207 := certify 140207 5 [p2,p11,p6373] (by decide +kernel)
private def p168599 := certify 168599 7 [p2,p84299] (by decide +kernel)
private def p262399 := certify 262399 11 [p2,p3,p101,p433] (by decide +kernel)
private def p286753 := certify 286753 5 [p2,p2,p2,p2,p2,p3,p29,p103] (by decide +kernel)
private def p590753 := certify 590753 3 [p2,p2,p2,p2,p2,p18461] (by decide +kernel)
private def p591161 := certify 591161 3 [p2,p2,p2,p5,p14779] (by decide +kernel)
private def p1617773 := certify 1617773 2 [p2,p2,p13,p53,p587] (by decide +kernel)
private def p3105041 := certify 3105041 6 [p2,p2,p2,p2,p5,p37,p1049] (by decide +kernel)
private def p37252099 := certify 37252099 3 [p2,p3,p3,p13,p397,p401] (by decide +kernel)
private def p37260493 := certify 37260493 2 [p2,p2,p3,p3105041] (by decide +kernel)
private def p148835117 := certify 148835117 2 [p2,p2,p23,p1617773] (by decide +kernel)
private def p148869137 := certify 148869137 3 [p2,p2,p2,p2,p13,p17,p42101] (by decide +kernel)
private def p148869757 := certify 148869757 2 [p2,p2,p3,p3,p7,p590753] (by decide +kernel)
private def p148903649 := certify 148903649 3 [p2,p2,p2,p2,p2,p73,p63743] (by decide +kernel)
private def p148939061 := certify 148939061 2 [p2,p2,p5,p37,p41,p4909] (by decide +kernel)
private def p148972573 := certify 148972573 2 [p2,p2,p3,p3,p7,p591161] (by decide +kernel)
private def p148973441 := certify 148973441 6 [p2,p2,p2,p2,p2,p2,p2,p5,p7,p11,p3023] (by decide +kernel)
private def p149007569 := certify 149007569 3 [p2,p2,p2,p2,p29,p59,p5443] (by decide +kernel)
private def p149008397 := certify 149008397 2 [p2,p2,p37252099] (by decide +kernel)
private def p149041313 := certify 149041313 3 [p2,p2,p2,p2,p2,p7,p17,p39139] (by decide +kernel)
private def p149041517 := certify 149041517 2 [p2,p2,p13,p17,p168599] (by decide +kernel)
private def p149041973 := certify 149041973 2 [p2,p2,p37260493] (by decide +kernel)
private def p149042357 := certify 149042357 2 [p2,p2,p733,p50833] (by decide +kernel)
private def p149042633 := certify 149042633 3 [p2,p2,p2,p71,p262399] (by decide +kernel)
private def p149075749 := certify 149075749 14 [p2,p2,p3,p3,p3,p19,p72649] (by decide +kernel)
private def p149110693 := certify 149110693 2 [p2,p2,p3,p29,p109,p3931] (by decide +kernel)
private def p149110921 := certify 149110921 17 [p2,p2,p2,p3,p3,p5,p7,p7,p79,p107] (by decide +kernel)
private def p149111293 := certify 149111293 6 [p2,p2,p3,p11,p151,p7481] (by decide +kernel)
private def p149111561 := certify 149111561 15 [p2,p2,p2,p5,p13,p286753] (by decide +kernel)
private def p149145833 := certify 149145833 3 [p2,p2,p2,p11,p359,p4721] (by decide +kernel)
private def p149179669 := certify 149179669 2 [p2,p2,p3,p11,p541,p2089] (by decide +kernel)
private def p149180249 := certify 149180249 12 [p2,p2,p2,p7,p19,p140207] (by decide +kernel)
private def p149214553 := certify 149214553 5 [p2,p2,p2,p3,p89,p69857] (by decide +kernel)

private def norms : List Prime :=
  [p148835117, p148869757, p148939061, p149008397, p148973441, p149042633,
   p148869137, p149042357, p148903649, p149007569, p149111561, p149041973,
   p149111293, p148972573, p149145833, p149110921, p149180249, p149041517,
   p149110693, p149041313, p149214553, p149075749, p149179669]

/- A proper common divisor proves each omitted norm composite.
   The factors in this product need no primality proof. -/
private def trial : Nat :=
  2*3*5*7*11*13*17*29*37*41*61*73*89*97*109*137*157*173*197*241*313*
  593*821*853*1061*1181*1297*1693*1801*1873*6217*6961*7001*11633*11981

private theorem omitted :
    ∀ i ∈ List.range 21, ∀ j ∈ List.range 14,
      let p : Point := (8593 + i,8656 + j)
      let n := (normSq p).toNat
      p ∈ dots ∨ (Nat.gcd n trial ≠ 1 ∧ Nat.gcd n trial ≠ n) := by
  decide +kernel

private theorem positive :
    ∀ p ∈ dots, 8593 ≤ p.1 ∧ p.1 ≤ 8613 ∧ 8656 ≤ p.2 ∧ p.2 ≤ 8669 ∧
      ∃ q ∈ norms, (normSq p).toNat = q.value := by
  decide +kernel

theorem dots_iff (p : Point) : p ∈ dots ↔ both p := by
  have bounds : both p ↔
      8593 ≤ p.1 ∧ p.1 ≤ 8613 ∧ 8656 ≤ p.2 ∧ p.2 ≤ 8669 ∧ Oct GPrime p := by
    unfold both A B survey
    grind
  rw [bounds]
  constructor
  · intro hp
    obtain ⟨a,b,c,d,q,_,eq⟩ := positive p hp
    refine ⟨a,b,c,d,Or.inl ⟨by omega,by omega,?_⟩,by omega,by omega⟩
    rw [eq]
    exact q.certified
  · rintro ⟨a,b,c,d,hp,_,_⟩
    have hh := omitted (p.1 - 8593).toNat (List.mem_range.mpr (by omega))
                       (p.2 - 8656).toNat (List.mem_range.mpr (by omega))
    have he : ((8593 + ((p.1 - 8593).toNat : Int),8656 + ((p.2 - 8656).toNat : Int)) : Point) =
        p := Prod.ext (by dsimp; omega) (by dsimp; omega)
    dsimp only at hh
    rw [he] at hh
    rcases hh with h | ⟨hn,hm⟩
    · exact h
    rcases hp with ⟨_,_,prime⟩ | ⟨zero,_⟩ | ⟨zero,_⟩
    · exact False.elim (hm ((prime.2 _ (Nat.gcd_dvd_left _ trial)).resolve_left hn))
    · omega
    · omega

def leftDots := dots.filter fun p => decide (p.1 ≤ 8606)
def rightDots := dots.filter fun p => decide (8600 ≤ p.1)
def shared := dots.filter fun p => decide (8600 ≤ p.1 ∧ p.1 ≤ 8606)

theorem inventory :
    dots.Nodup ∧ dots.length = 23 ∧ leftDots.length = 18 ∧
    rightDots.length = 15 ∧ shared.length = 10 ∧
    ∀ p ∈ dots, 12000^2 ≤ normSq p ∧ normSq p ≤ 12500^2 := by
  decide +kernel

theorem left_iff (p : Point) : p ∈ leftDots ↔ A p := by
  simp only [leftDots, List.mem_filter, decide_eq_true_eq, dots_iff, both, A, B, survey]
  grind

theorem right_iff (p : Point) : p ∈ rightDots ↔ B p := by
  simp only [rightDots, List.mem_filter, decide_eq_true_eq, dots_iff, both, A, B, survey]
  grind

theorem shared_iff (p : Point) : p ∈ shared ↔ strip p := by
  simp only [strip, ← left_iff, ← right_iff, shared, leftDots, rightDots, List.mem_filter,
    decide_eq_true_eq]
  grind

/-! ## Two walks

The list after a starting point records the successive landings,
including the last one. -/

def Walk (V : Point → Prop) (K : Int) : Point → List Point → Point → Prop
  | p, [], q => V p ∧ p = q
  | p, r::rs, q => Edge V K p r ∧ Walk V K r rs q

private noncomputable instance (s : List Point) (K : Int) (p : Point) (xs : List Point) (q : Point) :
    Decidable (Walk (fun x => x ∈ s) K p xs q) := by
  induction xs generalizing p with
  | nil => rw [Walk]; infer_instance
  | cons r rs ih =>
    rw [Walk, Edge]
    have := ih r
    infer_instance

variable {V : Point → Prop} {p q : Point} {K L : Int} {xs s c : List Point}

theorem Walk.reach (walk : Walk V K p xs q) : Reach (Edge V K) p q := by
  induction xs generalizing p with
  | nil =>
    rw [Walk] at walk
    rw [walk.2]
    exact .refl
  | cons r rs ih =>
    rw [Walk] at walk
    exact (Reach.single walk.1).trans (ih walk.2)

def viaThree : List Point :=
  [(8600,8657),(8603,8658),(8606,8659),(8607,8662),(8605,8664),
   (8602,8663),(8600,8663),(8599,8666),(8602,8667),(8605,8668),w]

def v : Point := (8600,8657)
def afterMeeting : List Point :=
  [(8603,8658),(8606,8659),(8607,8662),(8605,8664),(8605,8668),w]

theorem twelve_sites :
    Walk both 10 u viaThree w ∧ (u::viaThree).length = 12 ∧ (u::viaThree).Nodup := by
  rw [← funext (fun x => propext (dots_iff x))]
  decide +kernel

theorem eight_sites :
    Walk A 16 u [v] v ∧ Walk B 16 v afterMeeting w ∧
    (u::v::afterMeeting).length = 8 ∧ (u::v::afterMeeting).Nodup := by
  rw [← funext (fun x => propext (left_iff x)), ← funext (fun x => propext (right_iff x))]
  decide +kernel

/-! ## Three cuts

Below 10 the first two sites have no way out. Below 16 the component
of u on the left and that of w on the right cannot meet. -/

private abbrev Closed (s c : List Point) (L : Int) :=
  ∀ x ∈ c, ∀ y ∈ s, distSq x y ≤ L → y ∈ c

private theorem trapped (sites : ∀ x, x ∈ s ↔ V x) (cut : Closed s c L)
    (le : K ≤ L) (start : p ∈ c) (path : Reach (Edge V K) p q) : q ∈ c := by
  induction path with
  | refl => exact start
  | step _ edge ih =>
    exact cut _ ih _ ((sites _).mpr edge.2.1) (Int.le_trans edge.2.2.2 le)

private theorem raise (le : L ≤ K) (h : Reach (Edge V L) p q) : Reach (Edge V K) p q :=
  h.mono fun _ _ e => ⟨e.1,e.2.1,e.2.2.1,Int.le_trans e.2.2.2 le⟩

def port1 : List Point := [v,(8603,8658),(8606,8659)]
def port2 : List Point := [(8600,8663),(8602,8663),(8605,8664)]
def port3 : List Point := [(8600,8669),(8602,8667),(8603,8668),(8605,8668)]

theorem walk_iff (K : Int) : Reach (Edge both K) u w ↔ 10 ≤ K := by
  constructor
  · intro path
    apply Decidable.byContradiction
    intro low
    have cut : Closed dots [u,v] 9 := by decide +kernel
    have bad := trapped dots_iff cut (by omega : K ≤ 9) (by decide : u ∈ [u,v]) path
    exact (by decide : w ∉ [u,v]) bad
  · intro le
    exact raise le twelve_sites.1.reach

theorem meeting_iff (K : Int) : OneMeeting K ↔ 16 ≤ K := by
  constructor
  · rintro ⟨x,left,right⟩
    apply Decidable.byContradiction
    intro low
    have a : Closed leftDots (u::port1) 15 := by decide +kernel
    have b : Closed rightDots (w::port3) 15 := by decide +kernel
    have disjoint : ∀ z ∈ u::port1, z ∉ w::port3 := by decide +kernel
    have le : K ≤ 15 := by omega
    exact disjoint x (trapped left_iff a le (by decide : u ∈ u::port1) left)
      (trapped right_iff b le (by decide : w ∈ w::port3) (right.symm (edge_symm B K)))
  · intro le
    exact ⟨v,raise le eight_sites.1.reach,raise le eight_sites.2.1.reach⟩

theorem three_visits : Reach (Edge both 10) u w ∧ ¬OneMeeting 10 := by
  rw [walk_iff, meeting_iff]
  decide

/-! ## What the two local reports say at 10

Each block is listed in an order that makes its connectivity easy to
check. Every point except the last can jump to a later point. A cut
checks that there is no jump from a block to a different block. -/

def ports := [port1,port2,port3]

def leftGroups : List (List Point) :=
  [u::port1, [(8594,8659),(8594,8661)],
   [(8594,8669),(8594,8665),(8596,8665),(8597,8668),
    (8605,8664),(8602,8663),(8600,8663),(8599,8666)] ++ port3]

def rightGroups : List (List Point) :=
  [[(8610,8657),(8608,8657)] ++ port1 ++ [(8610,8663),(8607,8662)] ++ port2,
   w::port3]

def Components (V : Point → Prop) (groups : List (List Point)) : Prop :=
  groups.flatten.Nodup ∧ (∀ x, x ∈ groups.flatten ↔ V x) ∧
  ∀ c ∈ groups, c ≠ [] ∧ ∀ x ∈ c, ∀ y, Reach (Edge V 10) x y ↔ y ∈ c

private def tree : List Point → Bool
  | [] => true
  | x::xs => (decide (xs = []) || xs.any fun y => decide (x ≠ y ∧ distSq x y ≤ 10)) &&
              tree xs

private theorem joined (ok : tree c = true) (sub : ∀ x ∈ c, V x)
    (hp : p ∈ c) (hq : q ∈ c) : Reach (Edge V 10) p q := by
  induction c generalizing p q with
  | nil => simp at hp
  | cons a rest ih =>
    simp only [tree, Bool.and_eq_true, Bool.or_eq_true, List.any_eq_true, decide_eq_true_eq] at ok
    have tail : ∀ x ∈ rest, V x := fun x hx => sub x (List.mem_cons.mpr (.inr hx))
    have start : ∀ z ∈ rest, Reach (Edge V 10) a z := by
      intro z hz
      obtain ⟨r,hr,ne,d⟩ := ok.1.resolve_left (List.ne_nil_of_mem hz)
      have e : Edge V 10 a r := ⟨sub _ (by simp),tail r hr,ne,d⟩
      exact (Reach.single e).trans (ih ok.2 tail hr hz)
    rcases List.mem_cons.mp hp with hp' | hp' <;> rcases List.mem_cons.mp hq with hq' | hq'
    · rw [hp',hq']
      exact .refl
    · rw [hp']
      exact start _ hq'
    · rw [hq']
      exact (start _ hp').symm (edge_symm V 10)
    · exact ih ok.2 tail hp' hq'

private abbrev Valid (s : List Point) (groups : List (List Point)) : Prop :=
  groups.flatten.Nodup ∧ (∀ x ∈ groups.flatten, x ∈ s) ∧ (∀ x ∈ s, x ∈ groups.flatten) ∧
  ∀ c ∈ groups, c ≠ [] ∧ tree c = true ∧ Closed s c 10

private theorem verified {groups : List (List Point)} (sites : ∀ x, x ∈ s ↔ V x)
    (ok : Valid s groups) : Components V groups := by
  obtain ⟨nd,sub,cover,blocks⟩ := ok
  refine ⟨nd,fun x => Iff.trans ⟨sub x,cover x⟩ (sites x),?_⟩
  intro c hc
  obtain ⟨ne,connected,cut⟩ := blocks c hc
  refine ⟨ne,fun x hx y => ⟨trapped sites cut (Int.le_refl 10) hx,?_⟩⟩
  intro hy
  exact joined connected
    (fun z hz => (sites z).mp (sub _ (List.mem_flatten.mpr ⟨c,hc,hz⟩))) hx hy

theorem strip_components : Components strip ports :=
  verified shared_iff (by decide +kernel)

theorem left_components : Components A leftGroups :=
  verified left_iff (by decide +kernel)

theorem right_components : Components B rightGroups :=
  verified right_iff (by decide +kernel)

def report (c : List Point) : List Nat × Nat :=
  (((ports.zipIdx 1).filter fun z => z.1.any fun x => decide (x ∈ c)).map Prod.snd, c.length)

theorem reports :
    leftGroups.map report = [([1],4),([],2),([2,3],12)] ∧
    rightGroups.map report = [([1,2],10),([3],5)] := by
  decide +kernel

def label (p : Point) : Char :=
  if p ∈ port1 then '1' else if p ∈ port2 then '2' else if p ∈ port3 then '3'
  else if p ∈ leftDots then 'L' else if p ∈ rightDots then 'R' else '.'

theorem route_labels :
    (u::viaThree).map label = "L111R222L33R".toList ∧
    (u::v::afterMeeting).map label = "L111R23R".toList := by
  decide +kernel

/-! ## Why neither walk can be shorter at its jump bound

Give every dot a height. A single jump gains at most one unit.
Only these local inequalities and the endpoint heights matter. -/

private def height (hs : List Nat) (x : Point) : Nat :=
  (hs[dots.idxOf x]?).getD 0

private abbrev Levels (K : Int) (n : Nat) (h : Point → Nat) :=
  h u = 0 ∧ h w = n ∧
  ∀ x ∈ dots, ∀ y ∈ dots, distSq x y ≤ K → h y ≤ h x + 1

private theorem gain {h : Point → Nat} {n : Nat} (ok : Levels K n h)
    (sub : ∀ x, V x → both x) (walk : Walk V K p xs q) : h q ≤ h p + xs.length := by
  induction xs generalizing p with
  | nil =>
    rw [Walk] at walk
    simp [walk.2]
  | cons r rs ih =>
    rw [Walk, Edge] at walk
    obtain ⟨⟨a,b,_,d⟩,rest⟩ := walk
    have step := ok.2.2 p ((dots_iff p).mpr (sub _ a)) r ((dots_iff r).mpr (sub _ b)) d
    have tail := ih rest
    rw [List.length_cons]
    omega

private theorem levels10 :
    Levels 10 11 (height [0,0,10,10,9,9,0,8,1,7,9,6,9,2,10,5,10,3,4,4,11,5,5]) := by
  decide +kernel

private theorem levels16 :
    Levels 16 7 (height [12,11,10,10,9,9,0,8,1,7,8,6,7,2,7,5,6,3,4,4,7,5,5]) := by
  decide +kernel

theorem shortest_at_ten (walk : Walk both 10 u xs w) : 11 ≤ xs.length := by
  simpa only [levels10.1, levels10.2.1, Nat.zero_add] using gain levels10 (fun _ x => x) walk

theorem shortest_at_sixteen (walk : Walk both 16 u xs w) : 7 ≤ xs.length := by
  simpa only [levels16.1, levels16.2.1, Nat.zero_add] using gain levels16 (fun _ x => x) walk

theorem shortest_meeting {ys : List Point} (first : Walk A 16 u xs p)
    (second : Walk B 16 p ys w) : 7 ≤ xs.length + ys.length := by
  have a := gain levels16 (fun _ x => Or.inl x) first
  have b := gain levels16 (fun _ x => Or.inr x) second
  rw [levels16.1] at a
  rw [levels16.2.1] at b
  omega

end TileOp.SmallMeeting
