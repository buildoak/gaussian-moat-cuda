import Bend34Parts
import Bend42Parts

/-!
# Moving the ends of the detour

I have moved the start of the walk back to A, and the finish on to B.
Put Z back first. From A it takes 34 jumps to get to B. I allow you
to leave the ring altogether in trying to do better. At jump 15 you
must be at Z and there are 48 ways to get there. After a compulsory
jump to Q there are 1,616 ways to finish.

Now erase Z. Every shortest walk uses U to V on jump 17. There are
20 ways in and 160 ways out. For each of the two questions all the
shortest walks fit inside our two columns. A useful check on the
accounting is D. Exactly 768 of the old shortest walks visit it.
All 3,200 of the new ones do.

The two sets of sheets use the same proof as Step49. The statements
below give the two problems independently of the choice of sheets,
the names in the generator and any restriction to a strip.
-/

namespace TileOp.Counter
open Radial
set_option Elab.async false
set_option maxRecDepth 8192
set_option maxHeartbeats 2000000

def A : Point := (444,60010405)
def B : Point := (442,60010533)
def Z : Point := (450,60010451)
def D : Point := (455,60010478)
def U : Point := (497,60010428)
def V : Point := (497,60010432)

def allowed (erase : Bool) (p : Point) := GPrime p ∧ ¬ (erase = true ∧ p = Z)

/-- A walk in the whole plane with the landing of each jump recorded. -/
inductive ToB (erase : Bool) : Point → List Point → Prop
  | stop : allowed erase B → ToB erase B []
  | jump {p q xs} : Edge (allowed erase) 40 p q → ToB erase q xs → ToB erase p (q::xs)

variable {p q : Point} {xs ys : List Point} {n : Nat} {e : Bool}

theorem old : ToB false p xs ↔ Bend34.Goes p xs := by
  constructor <;> intro path
  · induction path with
    | stop legal => exact .stop legal
    | jump edge _ ih => exact .jump edge ih
  · induction path with
    | stop legal => exact .stop legal
    | jump edge _ ih => exact .jump edge ih

theorem new : ToB true p xs ↔ Bend42.Goes p xs := by
  constructor <;> intro path
  · induction path with
    | stop legal => exact .stop legal
    | jump edge _ ih => exact .jump edge ih
  · induction path with
    | stop legal => exact .stop legal
    | jump edge _ ih => exact .jump edge ih

private theorem fromChecked (path : Walk.Checked 40 60000000 60032768 p n xs q)
    (stop : q = B) (ok : ∀ z ∈ p :: xs, ¬ (e = true ∧ z = Z)) : ToB e p xs := by
  induction path with
  | stop here =>
    subst_vars
    exact .stop ⟨here.1.1, ok _ List.mem_cons_self⟩
  | jump edge _ ih =>
    have later := fun z hz => ok z (List.mem_cons_of_mem _ hz)
    exact .jump ⟨⟨edge.1.1.1,ok _ List.mem_cons_self⟩,
      ⟨edge.2.1.1.1,later _ List.mem_cons_self⟩,edge.2.2⟩ (ih stop later)

theorem withZ (path : ToB false A xs) : 34 ≤ xs.length := Bend34.lower (old.mp path)

theorem withoutZ (path : ToB true A xs) : 42 ≤ xs.length := Bend42.lower (new.mp path)

theorem at15 (path : ToB false A xs) (budget : xs.length ≤ 34) :
    (A::xs)[15]? = some Z ∧ (A::xs)[16]? = some (449,60010454) :=
  Bend34.required (old.mp path) budget

theorem at17 (path : ToB true A xs) (budget : xs.length ≤ 42) :
    (A::xs)[16]? = some U ∧ (A::xs)[17]? = some V :=
  Bend42.required (new.mp path) budget

theorem land34 (path : ToB false A xs) (budget : xs.length ≤ 34) :
    Walk.Checked 40 60000000 60032768 A 34 xs B ∧ ∀ z ∈ A::xs, z.1 ≤ 459 := by
  obtain ⟨road, bound⟩ := Bend34.strip (old.mp path) budget
  exact ⟨road, fun z hz => (bound z hz).2⟩

theorem land42 (path : ToB true A xs) (budget : xs.length ≤ 42) :
    Walk.Checked 40 60000000 60032768 A 42 xs B ∧ ∀ z ∈ A::xs, z.1 ≤ 497 ∧ z ≠ Z := by
  obtain ⟨road, bound⟩ := Bend42.strip (new.mp path) budget
  exact ⟨road, fun z hz => ⟨(bound z hz).2, fun eq => (bound z hz).1 ⟨rfl,eq⟩⟩⟩

/-- Count walks by landing lists. For the number of sites include A as well. -/
def Count {α : Type} (count : Nat) (pred : α → Prop) :=
  ∃ rs : List α, rs.Nodup ∧ rs.length = count ∧ ∀ x, x ∈ rs ↔ pred x

theorem total34 : Count 77568 (fun xs => ToB false A xs ∧ xs.length = 34) := by
  simp only [Count,old]
  exact Bend34.number

theorem total42 : Count 3200 (fun xs => ToB true A xs ∧ xs.length = 42) := by
  simp only [Count,new]
  exact Bend42.number

theorem sites34 :
    Count 73 (fun z => ∃ xs, ToB false A xs ∧ xs.length = 34 ∧ z ∈ A::xs) := by
  simp only [Count,old]
  exact Bend34.sites

theorem sites42 :
    Count 58 (fun z => ∃ xs, ToB true A xs ∧ xs.length = 42 ∧ z ∈ A::xs) := by
  simp only [Count,new]
  exact Bend42.sites

/-- Divide the list of all points, including A, at the compulsory jump.
    The first list includes the takeoff and the second begins at the landing. -/
def Split (erase : Bool) (budget step before after : Nat) :=
  ∃ left right : List (List Point),
    left.Nodup ∧ left.length = before ∧ right.Nodup ∧ right.length = after ∧
    (∀ points : List Point, (∃ xs, points = A::xs ∧ ToB erase A xs ∧ xs.length = budget) →
      points.take step ∈ left ∧ points.drop step ∈ right) ∧
    (∀ l ∈ left, ∀ r ∈ right,
      l.length = step ∧ ∃ xs, l ++ r = A::xs ∧ ToB erase A xs ∧ xs.length = budget)

theorem byZ : Split false 34 16 48 1616 := by
  simp only [Split,old]
  exact ⟨Bend34.Parts.columns,Bend34.Parts.rows,Bend34.Parts.distinct.1,Bend34.Parts.width,
    Bend34.Parts.distinct.2,Bend34.Parts.height,fun _ => Bend34.Parts.cut,
    fun _ l _ r => ⟨Bend34.Parts.size l, Bend34.Parts.combine l r⟩⟩

theorem byUV : Split true 42 17 20 160 := by
  simp only [Split,new]
  exact ⟨Bend42.Parts.columns,Bend42.Parts.rows,Bend42.Parts.distinct.1,Bend42.Parts.width,
    Bend42.Parts.distinct.2,Bend42.Parts.height,fun _ => Bend42.Parts.cut,
    fun _ l _ r => ⟨Bend42.Parts.size l, Bend42.Parts.combine l r⟩⟩

/-! ## Check the two-column question separately -/

theorem same34 : (ToB false A xs ∧ xs.length = 34) ↔
    Walk.Checked 40 60000000 60032768 A 34 xs B ∧ ∀ z ∈ A::xs, z.1 ≤ 518 := by
  constructor
  · rintro ⟨path,len⟩
    obtain ⟨road, bound⟩ := land34 path (Nat.le_of_eq len)
    exact ⟨road, fun z hz => Int.le_trans (bound z hz) (by decide)⟩
  · rintro ⟨road,_⟩
    exact ⟨fromChecked road rfl (by simp),road.count⟩

theorem same42 : (ToB true A xs ∧ xs.length = 42) ↔
    Walk.Checked 40 60000000 60032768 A 42 xs B ∧ ∀ z ∈ A::xs, z.1 ≤ 518 ∧ z ≠ Z := by
  constructor
  · rintro ⟨path,len⟩
    obtain ⟨road, bound⟩ := land42 path (Nat.le_of_eq len)
    exact ⟨road, fun z hz => ⟨Int.le_trans (bound z hz).1 (by decide),(bound z hz).2⟩⟩
  · rintro ⟨road,bound⟩
    exact ⟨fromChecked road rfl (fun z hz h => (bound z hz).2 h.2),road.count⟩

theorem all34 : ∃ rs : List (List Point), rs.Nodup ∧ rs.length = 77568 ∧
    ∀ xs, xs ∈ rs ↔ Walk.Checked 40 60000000 60032768 (444,60010405) 34 xs (442,60010533) ∧
      ∀ z ∈ (444,60010405)::xs, z.1 ≤ 518 := by
  obtain ⟨rs,nd,len,mem⟩ := total34
  exact ⟨rs,nd,len,fun x => (mem x).trans same34⟩

theorem all42 : ∃ rs : List (List Point), rs.Nodup ∧ rs.length = 3200 ∧
    ∀ xs, xs ∈ rs ↔ Walk.Checked 40 60000000 60032768 (444,60010405) 42 xs (442,60010533) ∧
      ∀ z ∈ (444,60010405)::xs, z.1 ≤ 518 ∧ z ≠ (450,60010451) := by
  obtain ⟨rs,nd,len,mem⟩ := total42
  exact ⟨rs,nd,len,fun x => (mem x).trans same42⟩

/-! ## Which of these go through D? -/

theorem at30 (path : ToB true A xs) (budget : xs.length ≤ 42) :
    (A::xs)[30]? = some D :=
  Bend42.known (new.mp path) budget (by decide) (by decide +kernel)

theorem all42D {xs : List Point}
    (path : Walk.Checked 40 60000000 60032768 (444,60010405) 42 xs (442,60010533))
    (ok : ∀ z ∈ (444,60010405)::xs, z.1 ≤ 518 ∧ z ≠ (450,60010451)) :
    ((444,60010405)::xs)[30]? = some (455,60010478) :=
  at30 (same42.mpr ⟨path,ok⟩).1 (Nat.le_of_eq path.count)

theorem at22 (path : ToB false A xs) (len : xs.length = 34) (here : D ∈ A::xs) :
    (A::xs)[22]? = some D := by
  obtain ⟨k,hk⟩ := List.mem_iff_getElem?.mp here
  have lt := (List.getElem?_eq_some_iff.mp hk).choose
  rw [List.length_cons,len] at lt
  have loc := Bend34.complete.position
    (Bend34.complete.within 0 (by decide) _ Bend34.complete.source)
    (old.mp path) (by omega) hk
  rw [Nat.zero_add] at loc
  have only : ∀ i : Fin 35, D ∈ Bend34.sheets.road i.val → i.val = 22 := by decide +kernel
  have h : k = 22 := only ⟨k,lt⟩ loc
  exact h ▸ hk

private def incoming := Bend34.Parts.inward 22 D
private def outgoing := Bend34.routes Bend34.sheets 12 22 D
private def joined := incoming.flatMap fun a => outgoing.map fun b => a ++ b

private theorem listed : D ∈ Bend34.sheets.road 22 := by decide +kernel

theorem pieces :
    incoming.Nodup ∧ incoming.length = 192 ∧ outgoing.Nodup ∧ outgoing.length = 4 := by
  refine ⟨Bend34.Parts.different (by decide) D,?_,
    Bend34.complete.nodup (by decide) D,?_⟩
  · rw [incoming,Bend34.Parts.counted]
    decide +kernel
  · rw [outgoing,Bend34.complete.counts listed (by decide)]
    decide +kernel

private theorem distinct : joined.Nodup := by
  apply List.pairwise_flatMap.mpr
  constructor
  · intro a _
    apply List.pairwise_map.mpr
    exact pieces.2.2.1.imp (fun ne eq => ne (List.append_inj_right eq rfl))
  · apply pieces.1.imp_of_mem
    intro a b ha hb ne x hx y hy eq
    obtain ⟨u,_,rfl⟩ := List.mem_map.mp hx
    obtain ⟨v,_,rfl⟩ := List.mem_map.mp hy
    exact ne (List.append_inj_left eq
      ((Bend34.Parts.size ha).trans (Bend34.Parts.size hb).symm))

private theorem many : joined.length = 768 := by
  have count (as : List (List Point)) :
      (as.flatMap fun a => outgoing.map fun b => a ++ b).length = as.length * 4 := by
    induction as with
    | nil => rfl
    | cons a as ih =>
      rw [List.flatMap_cons,List.length_append,List.length_map,pieces.2.2.2,ih,List.length_cons]
      omega
  rw [joined,count,pieces.2.1]

private theorem useBoth (a : xs ∈ incoming) (b : ys ∈ outgoing) :
    ∃ zs, xs ++ ys = A::zs ∧ ToB false A zs ∧ zs.length = 34 ∧ D ∈ A::zs := by
  obtain ⟨tail,len⟩ := (Bend34.complete.listed listed (by decide : 22+12 = 34)).mp b
  obtain ⟨zs,write,path⟩ := Bend34.Parts.extend listed (by decide) a tail
  refine ⟨zs,write,old.mpr path,?_,?_⟩
  · have lengths := congrArg List.length write
    rw [List.length_append,Bend34.Parts.size a,len,List.length_cons] at lengths
    omega
  · change D ∈ Bend34.P::zs
    rw [← write]
    obtain ⟨ts,rfl,_⟩ := Bend34.Parts.ends a
    simp

private theorem used (a : xs ∈ joined) :
    ∃ zs, xs = A::zs ∧ ToB false A zs ∧ zs.length = 34 ∧ D ∈ A::zs := by
  obtain ⟨u,hu,sub⟩ := List.mem_flatMap.mp a
  obtain ⟨v,hv,rfl⟩ := List.mem_map.mp sub
  exact useBoth hu hv

private theorem occurs (path : ToB false A xs) (len : xs.length = 34) (here : D ∈ A::xs) :
    A :: xs ∈ joined := by
  have atD := at22 path len here
  have left := Bend34.Parts.onList (old.mp path) len atD
  have right := Bend34.Parts.after (old.mp path) atD
  have ok : xs.drop 22 ∈ outgoing :=
    (Bend34.complete.listed listed (by decide : 22+12 = 34)).mpr
      ⟨right,by rw [List.length_drop,len]⟩
  exact List.mem_flatMap.mpr ⟨_,left,List.mem_map.mpr
    ⟨xs.drop 22,ok,List.take_append_drop 23 (A::xs)⟩⟩

theorem viaD : Count 768 (fun xs => ToB false A xs ∧ xs.length = 34 ∧ D ∈ A::xs) := by
  refine ⟨joined.map List.tail,List.pairwise_map.mpr (distinct.imp_of_mem ?_),?_,?_⟩
  · intro a b ha hb ne eq
    obtain ⟨u,rfl,_⟩ := used ha
    obtain ⟨v,rfl,_⟩ := used hb
    exact ne (congrArg (List.cons A) eq)
  · rw [List.length_map,many]
  · intro x
    constructor
    · intro h
      obtain ⟨s,hs,rfl⟩ := List.mem_map.mp h
      obtain ⟨u,rfl,proof⟩ := used hs
      exact proof
    · rintro ⟨path,len,here⟩
      exact List.mem_map.mpr ⟨A::x,occurs path len here,rfl⟩

theorem all34D : ∃ rs : List (List Point), rs.Nodup ∧ rs.length = 768 ∧
    ∀ xs, xs ∈ rs ↔ Walk.Checked 40 60000000 60032768 (444,60010405) 34 xs (442,60010533) ∧
      (∀ z ∈ (444,60010405)::xs, z.1 ≤ 518) ∧ (455,60010478) ∈ (444,60010405)::xs := by
  obtain ⟨rs,nd,len,mem⟩ := viaD
  refine ⟨rs,nd,len,fun x => (mem x).trans ?_⟩
  constructor
  · rintro ⟨path,lenD,here⟩
    obtain ⟨walk,strip⟩ := same34.mp ⟨path,lenD⟩
    exact ⟨walk,strip,here⟩
  · rintro ⟨walk,strip,here⟩
    obtain ⟨path,lenD⟩ := same34.mpr ⟨walk,strip⟩
    exact ⟨path,lenD,here⟩

end TileOp.Counter
