import TileOp.Four
import TileOp.Background

/-!
# What did we throw away? (§7.4)

Take radii 46 and 58 in §1.5. Remove one possible landing,
(19,46). This changes the shortest crossing. It changes none of the
component names, ordered contacts, incidences or collar marks used for
the reports. The modified graph has one fewer vertex.
The geometry and the primality test stay the same.
-/

namespace TileOp.Annulus.Pin

open Radial Background.BFS
set_option maxRecDepth 8192
set_option Elab.async false

def pin : Point := (19,46)

def sites : List Point :=
  [(34,35),(29,36),(35,36),(28,37),(30,37),(32,37),(34,39),(23,40),(29,40),(33,40),
   (37,40),(39,40),(26,41),(34,41),(23,42),(25,42),(22,43),(28,43),(30,43),(15,44),
   (19,44),(21,44),(29,44),(31,44),(14,45),(16,45),(32,45),(34,45),(5,46),(11,46),
   (15,46),(19,46),(21,46),(25,46),(29,46),(0,47),(2,47),(8,47),(10,47),(20,47),
   (22,47),(30,47),(13,48),(17,48),(23,48),(4,49),(6,49),(16,49),(20,49),(30,49),
   (7,50),(11,50),(17,50),(19,50),(27,50),(4,51),(14,51),(16,51),(20,51),(3,52),
   (5,52),(7,52),(25,52),(10,53),(12,53),(20,53),(1,54),(11,54),(4,55),(6,55),
   (8,55),(12,55),(14,55),(1,56),(9,56),(11,56),(15,56),(2,57),(8,57)]

private theorem complete :
    ∀ x y : Fin 59, x.val ≤ y.val → 46^2 ≤ x.val^2 + y.val^2 →
      x.val^2 + y.val^2 ≤ 58^2 → GPrime (x.val,y.val) → ((x.val,y.val) : Point) ∈ sites := by
  decide +kernel

theorem sites_iff (p : Point) : p ∈ sites ↔ Four.shell.graph.point p := by
  constructor
  · have checked : ∀ q ∈ sites, Ring (Oct GPrime) 46 58 q := by
      unfold Ring Oct
      decide +kernel
    exact checked p
  · rintro ⟨⟨prime,xlo,xy⟩,lo,hi⟩
    change 46^2 ≤ normSq p at lo
    change normSq p ≤ 58^2 at hi
    have x := abs_bound_of_sq_le (v := 58) (u := p.1) (by decide)
      (by unfold normSq at hi; have := sq_nonneg p.2; omega)
    have y := abs_bound_of_sq_le (v := 58) (u := p.2) (by decide)
      (by unfold normSq at hi; have := sq_nonneg p.1; omega)
    have q : ((p.1.toNat,p.2.toNat) : Point) = p :=
      Prod.ext (by simp; omega) (by simp; omega)
    have eq : normSq p = ((p.1.toNat^2 + p.2.toNat^2 : Nat) : Int) := by
      conv => lhs; rw [← q]
      simp [normSq]
    have result := complete ⟨p.1.toNat,by omega⟩ ⟨p.2.toNat,by omega⟩
      (by simp; omega) (by simp; omega) (by simp; omega)
    simp only [q] at result
    exact result prime

def board (covered : Bool) := if covered then sites.filter (· != pin) else sites

theorem uncovered (p : Point) : p ∈ board false ↔ Four.shell.graph.point p := sites_iff p

theorem covered (p : Point) : p ∈ board true ↔ p ∈ sites ∧ p ≠ pin := by
  simp [board]

theorem inventory : sites.Nodup ∧ sites.length = 79 ∧ (board true).length = 78 ∧
    pin ∈ sites ∧ normSq pin = 2477 := by decide +kernel

def inner (p : Point) := SqrtSumLE (normSq p) (46^2) 4
def outer (p : Point) := SqrtSumLE (58^2) (normSq p) 4

theorem collars (p : Point) :
    (p ∈ sites ∧ inner p ↔ Four.shell.inner p) ∧
    (p ∈ sites ∧ outer p ↔ Four.shell.outer p) := by
  rw [sites_iff]
  exact ⟨Iff.rfl,Iff.rfl⟩

/-- Unreachable points may take the highest level. The certificate
    only requires that a jump raise the level by at most one. -/
def level (b : Bool) (p : Point) : Nat :=
  if p ∈ [(5,46),(0,47),(2,47),(11,46),(8,47),(15,44),(14,45),(16,45),
          (19,44),(23,40),(23,42),(29,36),(28,37),(30,37)] then 0 else
  if p ∈ [(10,47),(15,46),(21,44),(19,46),(22,43),(25,42),(32,37)] then 1 else
  if p ∈ [(21,46),(26,41)] then 2 else
  if p = (20,47) then (if b then 3 else 2) else
  if p = (22,47) then 3 else
  if p = (23,48) then 4 else
  if p = (20,49) then (if b then 4 else 3) else
  if p ∈ [(19,50),(20,51)] then (if b then 5 else 4) else
  if b then 6 else 5

def limit (b : Bool) := if b then 6 else 5

private theorem certificate :
    ∀ b : Bool,
    (∀ x ∈ board b, SqrtSumLE (normSq x) (46^2) 4 → level b x = 0) ∧
    (∀ y ∈ board b, SqrtSumLE (58^2) (normSq y) 4 → level b y = limit b) ∧
    (∀ x ∈ board b, ∀ y ∈ board b, distSq x y ≤ 4 → level b y ≤ level b x + 1) := by
  decide +kernel

def route (b : Bool) (n : Nat) : Prop :=
  ∃ x y, x ∈ board b ∧ y ∈ board b ∧ inner x ∧ outer y ∧
    Walk (Edge (· ∈ board b) 4) x n y

theorem minimum {b : Bool} {n : Nat} (walk : route b n) : limit b ≤ n := by
  obtain ⟨x,y,xm,ym,start,stop,path⟩ := walk
  obtain ⟨first,last,edge⟩ := certificate b
  rw [← last y ym stop]
  clear ym stop
  induction path with
  | zero => exact Nat.le_of_eq (first x xm start)
  | step _ e ih => exact Nat.le_trans (edge _ e.1 _ e.2.1 e.2.2.2) (Nat.succ_le_succ ih)

theorem five : route false 5 := by
  refine ⟨(19,44),(20,53), by decide +kernel, by decide +kernel,
    by unfold inner; decide,by unfold outer; decide,?_⟩
  apply Walk.step (x := (20,51))
  · apply Walk.step (x := (20,49))
    · apply Walk.step (x := (20,47))
      · apply Walk.step (x := pin)
        · exact Walk.step .zero (by unfold Edge; decide +kernel)
        · unfold Edge; decide +kernel
      · unfold Edge; decide +kernel
    · unfold Edge; decide +kernel
  · unfold Edge; decide +kernel

theorem six : route true 6 := by
  refine ⟨(19,44),(20,53), by decide +kernel, by decide +kernel,
    by unfold inner; decide,by unfold outer; decide,?_⟩
  apply Walk.step (x := (20,51))
  · apply Walk.step (x := (20,49))
    · apply Walk.step (x := (20,47))
      · apply Walk.step (x := (21,46))
        · apply Walk.step (x := (21,44))
          · exact Walk.step .zero (by unfold Edge; decide +kernel)
          · unfold Edge; decide +kernel
        · unfold Edge; decide +kernel
      · unfold Edge; decide +kernel
    · unfold Edge; decide +kernel
  · unfold Edge; decide +kernel

/-! ## What happens in each survey and strip? -/

def start : Point := (19,44)
def turn : Point := (21,44)
def bend : Point := (21,46)
def finish : Point := (20,47)

abbrev Region := Point → Prop

/-- Whenever the excluded site lies in the region, so do all four points of the detour. -/
def Room (U : Region) := U pin → U start ∧ U turn ∧ U bend ∧ U finish

def halo (i j : Nat) (p : Point) :=
  Grid.Halo 5 2 i j p.1.toNat p.2.toNat

def strip (i j : Nat) (f : Grid.Face) (p : Point) :=
  Grid.Strip 5 2 i j f p.1.toNat p.2.toNat

theorem seen (i j : Nat) : halo i j pin ↔
    (i = 3 ∨ i = 4) ∧ (j = 8 ∨ j = 9) := by
  simp only [halo,pin,Grid.Halo,Grid.WideBand]
  omega

theorem halo_room (i j : Nat) : Room (halo i j) := by
  intro h
  obtain ⟨hi,hj⟩ := (seen _ _).mp h
  rcases hi with rfl|rfl <;> rcases hj with rfl|rfl <;>
    unfold halo Grid.Halo Grid.WideBand <;> decide

theorem strip_room (i j : Nat) (f : Grid.Face) : Room (strip i j f) := by
  intro h
  obtain ⟨hi,hj⟩ := (seen i j).mp h.1
  rcases hi with rfl|rfl <;> rcases hj with rfl|rfl <;> cases f <;>
    revert h <;> simp only [strip,Grid.Strip,Grid.Halo,Grid.WideBand,Grid.Near] <;> decide

def member (U : Region) (b : Bool) (p : Point) := p ∈ board b ∧ U p
def linked (U : Region) (b : Bool) := Reach (Edge (member U b) 4)

variable {U : Region} {x y : Point}

theorem keep (h : member U true x) : member U false x := ⟨((covered x).mp h.1).1,h.2⟩

theorem without (h : member U false x) (ne : x ≠ pin) : member U true x :=
  ⟨(covered x).mpr ⟨h.1,ne⟩, h.2⟩

private theorem ready (room : Room U) (h : U pin) :
    member U true start ∧ member U true turn ∧ member U true bend ∧ member U true finish := by
  obtain ⟨a,b,c,d⟩ := room h
  exact ⟨⟨by decide +kernel,a⟩,⟨by decide +kernel,b⟩,⟨by decide +kernel,c⟩,⟨by decide +kernel,d⟩⟩

private theorem neighbours :
    ∀ p ∈ sites, pin ≠ p → distSq pin p ≤ 4 → p = start ∨ p = bend ∨ p = finish := by
  decide +kernel

private theorem bypass (room : Room U) (h : Edge (member U false) 4 pin y) :
    linked U true start y := by
  obtain ⟨a,b,c,d⟩ := ready room h.1.2
  have route : linked U true start bend := (Reach.single
    (show Edge (member U true) 4 start turn from ⟨a,b,by decide,by decide⟩)).step
      ⟨b,c,by decide,by decide⟩
  rcases neighbours y h.2.1.1 h.2.2.1 h.2.2.2 with rfl|rfl|rfl
  · exact .refl
  · exact route
  · exact route.step ⟨c,d,by decide,by decide⟩

def redirect (p : Point) := if p = pin then start else p

private theorem reroute (room : Room U) (a b : Point)
    (e : Edge (member U false) 4 a b) : linked U true (redirect a) (redirect b) := by
  by_cases ha : a = pin
  · subst a
    rw [redirect,if_pos rfl,redirect,if_neg (Ne.symm e.2.2.1)]
    exact bypass room e
  by_cases hb : b = pin
  · subst b
    rw [redirect,if_neg ha,redirect,if_pos rfl]
    exact (bypass room (edge_symm _ _ _ _ e)).symm (edge_symm _ _)
  rw [redirect,if_neg ha,redirect,if_neg hb]
  exact Reach.single ⟨without e.1 ha,without e.2.1 hb,e.2.2⟩

theorem connected (room : Room U) (a : member U true x) (b : member U true y) :
    linked U false x y ↔ linked U true x y := by
  constructor
  · intro h
    have g := h.map redirect (reroute room)
    rw [redirect,if_neg ((covered x).mp a.1).2,redirect,if_neg ((covered y).mp b.1).2] at g
    exact g
  · intro h
    exact h.mono (fun _ _ e => ⟨keep e.1,keep e.2.1,e.2.2⟩)

def least (U : Region) (b : Bool) (key : Point → Point) (p : Point) :=
  member U b p ∧ ∀ z, member U b z → linked U b p z → ¬ Survey.lex (key z) (key p)

private theorem earlier {k : Point → Point} (h : Survey.lex (k start) (k pin))
    (g : Survey.lex (k pin) (k x)) : Survey.lex (k start) (k x) := by
  unfold Survey.lex at *
  omega

/-- The same point is the least member under either ordering used in a report. -/
theorem roots (room : Room U) {k : Point → Point} (prior : Survey.lex (k start) (k pin))
    (p : Point) : least U false k p ↔ least U true k p := by
  constructor
  · rintro ⟨a,minimal⟩
    have hp : member U true p := by
      apply without a
      rintro rfl
      have m := keep (ready room a.2).1
      exact minimal start m (Reach.single ⟨a,m,by decide,by decide⟩) prior
    exact ⟨hp, fun z hz h => minimal z (keep hz) ((connected room hp hz).mpr h)⟩
  · rintro ⟨a,minimal⟩
    refine ⟨keep a,?_⟩
    intro z hz h bad
    by_cases eq : z = pin
    · subst z
      have m := (ready room hz.2).1
      have path : linked U false p start := h.step ⟨hz,keep m,by decide,by decide⟩
      exact minimal start m ((connected room a m).mp path) (earlier prior bad)
    · have m := without hz eq
      exact minimal z m ((connected room a m).mp h) bad

/-- The names are the least coordinates, even though the reports can
    replace them by ranks. Entry f p q means that the port with least
    point p belongs to the halo group with least point q. -/
structure Information where
  names : Point → Prop
  contacts : Grid.Face → Point → Prop
  entry : Grid.Face → Point → Point → Prop
  innerMark : Point → Prop
  outerMark : Point → Prop

def name (i j : Nat) (b : Bool) := least (halo i j) b Prod.swap
def contact (i j : Nat) (b : Bool) (f : Grid.Face) := least (strip i j f) b (axes f)

def flagged (i j : Nat) (b : Bool) (mark : Point → Prop) (p : Point) :=
  name i j b p ∧ ∃ z, member (halo i j) b z ∧ mark z ∧ linked (halo i j) b p z

def entry (i j : Nat) (b : Bool) (f : Grid.Face) (p z : Point) :=
  contact i j b f p ∧ name i j b z ∧ linked (halo i j) b p z

def info (i j : Nat) (b : Bool) : Information :=
  ⟨name i j b,contact i j b,entry i j b,flagged i j b inner,flagged i j b outer⟩

theorem names (i j : Nat) : name i j false = name i j true :=
  funext fun p => propext (roots (halo_room i j) (by unfold Survey.lex; decide) p)

theorem contacts (i j : Nat) : contact i j false = contact i j true := by
  funext f p
  apply propext
  apply roots (strip_room i j f)
  cases f <;> unfold Survey.lex <;> decide

theorem entries (i j : Nat) : entry i j false = entry i j true := by
  funext f p z
  apply propext
  unfold entry
  rw [contacts,names]
  have fit (h : contact i j true f p) : member (halo i j) true p := ⟨h.1.1,h.1.2.1⟩
  exact ⟨fun h => ⟨h.1,h.2.1,(connected (halo_room i j) (fit h.1) h.2.1.1).mp h.2.2⟩,
         fun h => ⟨h.1,h.2.1,(connected (halo_room i j) (fit h.1) h.2.1.1).mpr h.2.2⟩⟩

theorem marks (i j : Nat) {mark : Point → Prop} (miss : ¬ mark pin) :
    flagged i j false mark = flagged i j true mark := by
  funext p
  apply propext
  unfold flagged
  rw [names]
  constructor
  · rintro ⟨root,z,hz,m,path⟩
    have far : z ≠ pin := fun eq => miss (eq ▸ m)
    have stays := without hz far
    exact ⟨root,z,stays,m,(connected (halo_room i j) root.1 stays).mp path⟩
  · rintro ⟨root,z,hz,m,path⟩
    exact ⟨root,z,keep hz,m,(connected (halo_room i j) root.1 hz).mpr path⟩

/-- All the data used to form the report agree, at every address. -/
theorem same (i j : Nat) : info i j false = info i j true := by
  unfold info
  rw [names,contacts,entries,marks i j (mark := inner) (by unfold inner; decide),
    marks i j (mark := outer) (by unfold outer; decide)]

/-- Even allowing the reader to know the addresses and all the least
    coordinates, no function gives a shortest crossing length on both
    graphs. A reader who can inspect the sites again has more information. -/
theorem no_distance {α : Type} (send : Nat → Nat → Information → α)
    (read : (Nat → Nat → α) → Nat) :
    ¬ ∀ b, let n := read (fun i j => send i j (info i j b))
           route b n ∧ ∀ m, route b m → n ≤ m := by
  intro correct
  have atMost := (correct false).2 5 five
  have atLeast := minimum (correct true).1
  simp only [same] at atMost
  exact Nat.not_succ_le_self 5 (Nat.le_trans atLeast atMost)

/-! ## The 34 addresses -/

open Grid

private def interval : Nat → Nat × Nat
  | 0 => (9,11)
  | 1 | 2 | 3 => (8,11)
  | 4 => (7,10)
  | 5 => (6,10)
  | 6 | 7 => (6,9)
  | _ => (7,8)

private def touches (i j : Nat) : Prop :=
  ∃ x y : Fin 6, InOctant 46 58 (i*5+x.val) (j*5+y.val)

private theorem touch (i j : Nat) : touches i j ↔ Active 46 58 5 i j := by
  constructor
  · rintro ⟨x,y,h⟩
    exact ⟨_,_,h,by unfold Band; omega⟩
  · rintro ⟨a,b,inside,ha,hb⟩
    unfold Band at ha hb
    refine ⟨⟨a-i*5,by omega⟩,⟨b-j*5,by omega⟩,?_⟩
    simpa only [Nat.add_sub_of_le ha.1,Nat.add_sub_of_le hb.1] using inside

private theorem selected (i : Nat) (hi : i < 9) :
    rows 46 58 5 i = some (interval i) := by
  have inputs : ∀ k : Fin 9,
      let l := (interval k.val).1
      let h := (interval k.val).2
      0 < l ∧ touches k.val l ∧ touches k.val h ∧
      ¬ touches k.val (l-1) ∧ ¬ touches k.val (h+1) := by
    unfold touches InOctant
    decide +kernel
  have hit (j : Nat) := (exact_enumeration (r := 46) (R := 58) (S := 5) (i := i)
    (j := j) (by decide) (by decide)).trans (touch i j).symm
  obtain ⟨l,h,eq⟩ : ∃ l h, interval i = (l,h) := ⟨_,_,rfl⟩
  have tests := inputs ⟨i,hi⟩
  simp only [eq] at tests
  obtain ⟨pos, first, last, left, right⟩ := tests
  have a := (hit _).mpr first
  have b := (hit _).mpr last
  have c : ¬ selects (l-1) (rows 46 58 5 i) = true := fun e => left ((hit _).mp e)
  have d : ¬ selects (h+1) (rows 46 58 5 i) = true := fun e => right ((hit _).mp e)
  cases res : rows 46 58 5 i with
  | none => simp [res,selects] at a
  | some pair =>
    obtain ⟨x,y⟩ := pair
    simp only [res,selects,decide_eq_true_eq] at a b c d
    rw [eq,show x = l by omega,show y = h by omega]

theorem jobs : jobCount 46 58 5 = 34 ∧ jobCount 46 58 5 * 256 = 8704 := by
  have cols : columnCount 58 5 = 9 := Four.column_count
  have a (i : Nat) (hi : i < 9) := selected i hi
  simp only [jobCount,cols,firstId,height,
    a 0 (by decide),a 1 (by decide),a 2 (by decide),
    a 3 (by decide),a 4 (by decide),a 5 (by decide),
    a 6 (by decide),a 7 (by decide),a 8 (by decide)]
  decide +kernel

end TileOp.Annulus.Pin
