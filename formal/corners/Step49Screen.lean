import Step49

/-!
# One walk per pixel

Take the compulsory vertical jump as the join. For columns, start
at U and work back to P. For rows, start at V and work forward to
Q. At each fork take the next sites in the order on the sheet.
Thus two columns with the same landing just before U sit together.

Each half includes both its ends. Column x followed by row y is a
list of 50 points, starting with P and ending with Q. A single edge
joins the lists. Number columns and rows from zero.
-/

namespace TileOp.Step49.Screen
open Radial
set_option Elab.async false
set_option maxRecDepth 8192
set_option maxHeartbeats 2000000

variable {p q z : Point} {i : Nat} {xs ys : List Point}

def previous (i : Nat) (p : Point) :=
  (sheets.road i).filter fun q => decide (Near q p)

/-- Choose the last jump first, but keep the resulting lists in walking order. -/
def inward : Nat → Point → List (List Point)
  | 0,p => [[p]]
  | i+1,p => (previous i p).flatMap fun q => (inward i q).map fun a => a ++ [p]

def columns := inward 29 U
def rows := (routes sheets 19 30 V).map fun b => V :: b

private theorem atU : U ∈ sheets.road 29 := by decide +kernel
private theorem atV : V ∈ sheets.road 30 := by decide +kernel
private theorem link : Edge Allowed 40 U V := complete.edge atU (by decide) atV (by decide)

private theorem ends (h : xs ∈ inward i p) :
    ∃ zs, xs = zs ++ [p] ∧ zs.length = i := by
  induction i generalizing p xs with
  | zero =>
    rw [inward, List.mem_singleton] at h
    exact ⟨[],h,rfl⟩
  | succ i ih =>
    rw [inward, List.mem_flatMap] at h
    obtain ⟨q,_,sub⟩ := h
    obtain ⟨zs,part,rfl⟩ := List.mem_map.mp sub
    obtain ⟨ts,rfl,len⟩ := ih part
    exact ⟨_,rfl,by simp [len]⟩

private theorem size (h : xs ∈ inward i p) : xs.length = i+1 := by
  obtain ⟨zs,rfl,len⟩ := ends h
  simp [len]

private theorem different (bound : i ≤ 29) (p : Point) : (inward i p).Nodup := by
  induction i generalizing p with
  | zero => simp [inward]
  | succ i ih =>
    rw [inward]
    apply List.pairwise_flatMap.mpr
    refine ⟨?_,?_⟩
    · intro q _
      apply List.pairwise_map.mpr
      apply (ih (by omega) q).imp_of_mem
      intro x y hx hy ne eq
      exact ne (List.append_inj_left eq ((size hx).trans (size hy).symm))
    · have nd : (previous i p).Nodup :=
        List.Pairwise.filter _ (complete.distinct i (by omega))
      apply nd.imp
      intro a b ne x hx y hy eq
      obtain ⟨u,hu,rfl⟩ := List.mem_map.mp hx
      obtain ⟨v,hv,rfl⟩ := List.mem_map.mp hy
      have same := List.append_inj_left eq ((size hu).trans (size hv).symm)
      obtain ⟨s,rfl,hs⟩ := ends hu
      obtain ⟨t,rfl,ht⟩ := ends hv
      exact ne (List.cons.inj (List.append_inj_right same (hs.trans ht.symm))).1

/-- Count the columns without materializing them. -/
def arrivals : Nat → Point → Nat
  | 0,_ => 1
  | i+1,p => ((previous i p).map (arrivals i)).sum

private theorem counted (i : Nat) (p : Point) : (inward i p).length = arrivals i p := by
  induction i generalizing p with
  | zero => rfl
  | succ i ih =>
    rw [inward, List.length_flatMap, arrivals]
    apply congrArg List.sum
    apply List.map_congr_left
    intro q _
    rw [List.length_map, ih]

theorem width : columns.length = 640 := (counted 29 U).trans (by decide +kernel)

theorem height : rows.length = 480 := by
  rw [rows, List.length_map, complete.counts atV (by decide)]
  decide +kernel

/-- Read the bands at jumps 28 and 31 in screen order. -/
theorem bands :
    ((previous 28 U).map (arrivals 28)) = [384,256] ∧
    ((choices sheets 30 V).map (sheets.ways 31)) = [240,144,96] := by
  decide +kernel

theorem distinct : columns.Nodup ∧ rows.Nodup :=
  ⟨different (by decide) U, List.pairwise_map.mpr
    ((complete.nodup (i := 30) (k := 19) (by decide) V).imp
      (fun ne e => ne (List.cons.inj e).2))⟩

private theorem extend (hp : p ∈ sheets.road i) (bound : i ≤ 29)
    (h : xs ∈ inward i p) (tail : Goes p ys) : ∃ zs, xs ++ ys = P :: zs ∧ Goes P zs := by
  induction i generalizing p xs ys with
  | zero =>
    rw [complete.first, List.mem_singleton] at hp
    rw [inward, List.mem_singleton] at h
    subst p xs
    exact ⟨_,rfl,tail⟩
  | succ i ih =>
    rw [inward, List.mem_flatMap] at h
    obtain ⟨q,hq,mem⟩ := h
    rw [previous, List.mem_filter, decide_eq_true_eq] at hq
    obtain ⟨zs,part,rfl⟩ := List.mem_map.mp mem
    rw [List.append_assoc]
    exact ih hq.1 (by omega) part (.jump (complete.edge hq.1 (by omega) hp hq.2) tail)

def Fastest (r : List Point) := ∃ zs, r = P :: zs ∧ Goes P zs ∧ zs.length = 49

theorem combine (left : xs ∈ columns) (right : ys ∈ rows) : Fastest (xs ++ ys) := by
  obtain ⟨b,hb,rfl⟩ := List.mem_map.mp right
  obtain ⟨tail,len⟩ := (complete.listed atV (by decide : 30 + 19 = 49)).mp hb
  obtain ⟨zs,write,path⟩ := extend atU (by decide) left (.jump link tail)
  refine ⟨zs,write,path,?_⟩
  have count := congrArg List.length write
  rw [List.length_append, size left, List.length_cons, List.length_cons, len] at count
  omega

/-! ## Every shortest walk can be cut this way -/

private theorem step (path : Goes p xs) (here : (p::xs)[i]? = some q)
    (next : (p::xs)[i+1]? = some z) : Near q z := by
  induction i generalizing p xs with
  | zero =>
    simp only [List.getElem?_cons_zero, Option.some.injEq] at here
    subst q
    cases path with
    | stop => simp at next
    | jump edge _ =>
      simp only [List.getElem?_cons_succ, List.getElem?_cons_zero, Option.some.injEq] at next
      subst z
      exact edge.2.2
  | succ i ih =>
    cases path with
    | stop => simp at here
    | jump _ tail => exact ih tail here next

private theorem after (path : Goes p xs) (here : (p::xs)[i]? = some q) :
    Goes q (xs.drop i) := by
  induction i generalizing p xs with
  | zero =>
    simp only [List.getElem?_cons_zero, Option.some.injEq] at here
    exact here ▸ path
  | succ i ih =>
    cases path with
    | stop => simp at here
    | jump _ tail => exact ih tail here

private theorem take (h : xs[i]? = some p) : xs.take (i+1) = xs.take i ++ [p] := by
  induction i generalizing xs with
  | zero =>
    cases xs with
    | nil => contradiction
    | cons x xs =>
      simp only [List.getElem?_cons_zero, Option.some.injEq] at h
      subst p
      rfl
  | succ i ih =>
    cases xs with
    | nil => contradiction
    | cons x xs => exact congrArg (List.cons x) (ih (xs := xs) h)

private theorem drop (h : xs[i]? = some p) : xs.drop i = p :: xs.drop (i+1) := by
  induction i generalizing xs with
  | zero =>
    cases xs with
    | nil => contradiction
    | cons x xs =>
      simp only [List.getElem?_cons_zero, Option.some.injEq] at h
      subst p
      rfl
  | succ i ih =>
    cases xs with
    | nil => contradiction
    | cons x xs => exact ih (xs := xs) h

private theorem onList (path : Goes P xs) (len : xs.length = 49)
    (here : (P::xs)[i]? = some p) : (P::xs).take (i+1) ∈ inward i p := by
  induction i generalizing p with
  | zero =>
    simp only [List.getElem?_cons_zero, Option.some.injEq] at here
    subst p
    exact List.mem_singleton.mpr rfl
  | succ i ih =>
    have lt : i < (P::xs).length :=
      Nat.lt_of_succ_lt (List.getElem?_eq_some_iff.mp here).choose
    have prev := List.getElem?_eq_getElem lt
    have site := complete.position (complete.within 0 (by decide) _ complete.source)
      path (by omega) prev
    rw [Nat.zero_add] at site
    rw [inward, List.mem_flatMap, take here]
    exact ⟨_,List.mem_filter.mpr ⟨site, decide_eq_true (step path prev here)⟩,
      List.mem_map.mpr ⟨_,ih prev,rfl⟩⟩

theorem cut (h : Fastest xs) : xs.take 30 ∈ columns ∧ xs.drop 30 ∈ rows := by
  obtain ⟨zs,rfl,path,len⟩ := h
  obtain ⟨u,v⟩ := jump30 path (Nat.le_of_eq len)
  refine ⟨onList path len u,?_⟩
  rw [drop v]
  have suffix := after path v
  exact List.mem_map.mpr ⟨zs.drop 30,
    (complete.listed atV (by decide : 30+19 = 49)).mpr
      ⟨suffix,by rw [List.length_drop,len]⟩,rfl⟩

/-! ## Number the screen -/

private def pick {n : Nat} {α : Type} (l : List α) (len : l.length = n) (j : Fin n) :=
  l[j.val]'(by omega)

private theorem member {n : Nat} {α : Type} {l : List α}
    (len : l.length = n) (j : Fin n) : pick l len j ∈ l := List.getElem_mem _

private theorem find {n : Nat} {α : Type} {l : List α} {a : α}
    (len : l.length = n) (mem : a ∈ l) : ∃ j, pick l len j = a := by
  obtain ⟨k,h⟩ := List.mem_iff_getElem?.mp mem
  obtain ⟨lt,atK⟩ := List.getElem?_eq_some_iff.mp h
  exact ⟨⟨k,by omega⟩,atK⟩

private theorem index {n : Nat} {α : Type} {l : List α} {i j : Fin n}
    {len : l.length = n} (unique : l.Nodup) (eq : pick l len i = pick l len j) : i = j := by
  have hi : i.val < l.length := by omega
  have hj : j.val < l.length := by omega
  unfold pick at eq
  apply Fin.ext
  exact List.getElem?_inj hi unique (by rw [List.getElem?_eq_getElem hi,
    List.getElem?_eq_getElem hj,eq])

def pixel (x : Fin 640) (y : Fin 480) := pick columns width x ++ pick rows height y

theorem shows (x : Fin 640) (y : Fin 480) : Fastest (pixel x y) :=
  combine (member width x) (member height y)

theorem find_pixel (h : Fastest xs) : ∃ x y, pixel x y = xs := by
  obtain ⟨left,right⟩ := cut h
  obtain ⟨x,hx⟩ := find width left
  obtain ⟨y,hy⟩ := find height right
  exact ⟨x,y,by rw [pixel,hx,hy,List.take_append_drop]⟩

theorem unique {x x' : Fin 640} {y y' : Fin 480} (same : pixel x y = pixel x' y') :
    x = x' ∧ y = y' := by
  have len := (size (member width x)).trans (size (member width x')).symm
  exact ⟨index distinct.1 (List.append_inj_left same len),
         index distinct.2 (List.append_inj_right same len)⟩

end TileOp.Step49.Screen
