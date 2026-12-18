import Change

/-!
# When can I get back to my old walk?

Count jumps from A. Point 22 on an old route is an option if
a new route can get there on jump 30, then keep the rest of
the old walk exactly. The eight-jump difference comes from
the two total lengths.

This file checks all points from A through B, proves sufficiency
of the local test, and counts old walks by the earliest reunion.
An old walk contributes one vote, however many repairs it has.
-/

namespace TileOp.Corridor.Exchange
open Radial
set_option Elab.async false
set_option maxRecDepth 8192
set_option maxHeartbeats 2000000

variable {i j n : Nat} {p z : Point} {xs : List Point}

/-- Stand on the old road. If the new road passes here eight jumps
    later, we have found our first chance to get back. -/
private def seek : Nat → List Point → Nat
  | _, [] => 35
  | i, z::zs => if z ∈ Bend42.sheets.road (i+8) then i else seek (i+1) zs

private theorem no_later (here : xs[n]? = some z) (new : z ∈ Bend42.sheets.road (i+n+8)) :
    seek i xs ≤ i+n := by
  induction n generalizing i xs with
  | zero =>
    cases xs with
    | nil => contradiction
    | cons p xs =>
      have eq : p = z := Option.some.inj here
      subst p
      simp [seek,new]
  | succ n ih =>
    cases xs with
    | nil => contradiction
    | cons p xs =>
      rw [seek]
      split
      · omega
      · rw [show i+n.succ = i+1+n by omega] at new ⊢
        exact ih here new

private theorem found (eq : seek i xs = j) (le : j ≤ 34) :
    ∃ n z, i+n = j ∧ xs[n]? = some z ∧ z ∈ Bend42.sheets.road (j+8) := by
  induction xs generalizing i with
  | nil => rw [seek] at eq; omega
  | cons p xs ih =>
    rw [seek] at eq
    split at eq
    · subst j
      exact ⟨0,p,rfl,rfl,by assumption⟩
    · obtain ⟨n,z,t,hp,use⟩ := ih eq
      exact ⟨n+1,z,by omega,hp,use⟩

/-!
At each old point p, mark the number of suffixes whose first
reunion from here on comes at j. When a reunion is possible
right here, put all the suffixes at i. Otherwise add the marks
of the possible next landings. Only 73 old points need marks.

The following formulas compress the proposed marks. We shall check
the addition at every point. In particular no divisibility, rounding
or symmetry assumption is required.
-/

private def share (j : Nat) :=
  if j = 22 then 1 else if j = 23 then 4 else if j = 33 ∨ j = 34 then 48 else 0

private def mark (j i : Nat) (p : Point) : Nat :=
  let w := Bend34.sheets.ways i p
  if p ∈ Bend42.sheets.road (i+8) then if j = i then w else 0
  else if i ≤ 20 then share j * (w / 101)
  else if i = 21 ∧ p.1 = 449 then if j = 22 then 4 else if j = 23 then 8 else 0
  else if i = 21 ∧ p.1 = 445 then if j = 23 then 8 else if j = 33 ∨ j = 34 then 96 else 0
  else if i = 22 ∧ p.1 ≠ 444 then if j = 23 then w else 0
  else if i = 33 then if j = 34 then w else 0
  else if j = 33 ∨ j = 34 then w / 2 else 0

private theorem addition :
    ∀ j ∈ [22,23,33,34], ∀ i : Fin 34, ∀ p ∈ Bend34.sheets.road i.val,
      p ∉ Bend42.sheets.road (i.val+8) →
      mark j i.val p =
        ((Bend34.choices Bend34.sheets i.val p).map (mark j (i.val+1))).sum := by
  decide +kernel

private theorem tally (full : Bend34.Sound Bend34.sheets)
    (hj : j ∈ [22,23,33,34]) (hp : p ∈ Bend34.sheets.road i) (eq : i+n = 34) :
    ((Bend34.routes Bend34.sheets n i p).filter
      (fun xs => decide (seek i (p :: xs) = j))).length = mark j i p := by
  induction n generalizing i p with
  | zero =>
    rw [Nat.add_zero] at eq
    subst i
    rw [full.last,List.mem_singleton] at hp
    subst p
    have here : Bend34.Q ∈ Bend42.sheets.road (34+8) := by decide +kernel
    by_cases a : j = 34
    · subst j
      simp [mark,seek,here,Bend34.routes,full.unit]
    · simp [mark,seek,here,Bend34.routes,a,Ne.symm a]
  | succ n ih =>
    by_cases here : p ∈ Bend42.sheets.road (i+8)
    · by_cases a : j = i
      · subst j
        rw [List.filter_eq_self.mpr (by simp [seek,here]), full.counts hp eq]
        simp [mark,here]
      · rw [List.filter_eq_nil_iff.mpr (by simp [seek,here,Ne.symm a])]
        simp [mark,here,a]
    · have add := addition j hj ⟨i,by omega⟩ p hp here
      rw [add,Bend34.routes,List.filter_flatMap,List.length_flatMap]
      apply congrArg List.sum
      apply List.map_congr_left
      intro q hq
      rw [List.filter_map,List.length_map]
      rw [Bend34.choices,List.mem_filter] at hq
      simpa only [Function.comp_def,seek,if_neg here] using ih hq.1 (by omega)

/-- Exact counts by first possible reunion, for the A to B leg. -/
private theorem count_leg (full : Bend34.Sound Bend34.sheets) (hj : j ∈ [22,23,33,34]) :
    Inventory (fun xs => (Bend34.Goes A xs ∧ xs.length = 34) ∧ seek 0 (A::xs) = j)
      (share j * 768) := by
  have start : A ∈ Bend34.sheets.road 0 := full.source
  let ways := Bend34.routes Bend34.sheets 34 0 A
  refine ⟨ways.filter (fun xs => decide (seek 0 (A::xs) = j)),
    (full.nodup (by decide : 0+34 = 34) A).sublist List.filter_sublist,?_,?_⟩
  · have amount : Bend34.sheets.ways 0 A / 101 = 768 := by decide +kernel
    have ne : A ∉ Bend42.sheets.road (0+8) := by decide +kernel
    refine (tally full hj start rfl).trans ?_
    simp [mark,ne,amount]
  · intro xs
    rw [List.mem_filter,decide_eq_true_eq]
    exact and_congr_left' (full.listed start rfl)

/-- Once on both roads, every remaining step of the old road is
    available on the new one. This check examines just the edges. -/
private theorem follows :
    ∀ i : Fin 34, ∀ p ∈ Bend34.sheets.road i.val, p ∈ Bend42.sheets.road (i.val+8) →
      ∀ q ∈ Bend34.choices Bend34.sheets i.val p,
        q ∈ Bend42.sheets.road (i.val+1+8) := by
  decide +kernel

private theorem same_tail (a : p ∈ Bend34.sheets.road i) (b : p ∈ Bend42.sheets.road (i+8))
    (eq : i+n = 34) (route : xs ∈ Bend34.routes Bend34.sheets n i p) :
    xs ∈ Bend42.routes Bend42.sheets n (i+8) p := by
  induction n generalizing i p xs with
  | zero => exact route
  | succ n ih =>
    rw [Bend34.routes,List.mem_flatMap] at route
    obtain ⟨q,hq,m⟩ := route
    have next := follows ⟨i,by omega⟩ p a b q hq
    obtain ⟨ys,tail,rfl⟩ := List.mem_map.mp m
    rw [Bend34.choices,List.mem_filter,decide_eq_true_eq] at hq
    have use := ih hq.1 next (by omega) tail
    rw [Bend42.routes,List.mem_flatMap]
    rw [show i+8+1 = i+1+8 by omega]
    refine ⟨q,?_,List.mem_map.mpr ⟨ys,use,rfl⟩⟩
    rw [Bend42.choices,List.mem_filter,decide_eq_true_eq,show i+8+1 = i+1+8 by omega]
    exact ⟨next,hq.2⟩

/-- Work backwards on the new road to find an approach to p.
    All points from p onwards stay exactly as they were. -/
private theorem supply (full : Bend42.Sound Bend42.sheets)
    (hp : p ∈ Bend42.sheets.road i) (eq : i + xs.length = 42) (tail : Bend42.Goes p xs) :
    ∃ ys, (Bend42.Goes A ys ∧ ys.length = 42) ∧ (A::ys).drop i = p :: xs := by
  induction i generalizing p xs with
  | zero =>
    rw [full.first,List.mem_singleton] at hp
    subst p
    exact ⟨_,⟨tail,by omega⟩,rfl⟩
  | succ i ih =>
    obtain ⟨q,hq,near⟩ := full.prior _ (by omega) _ hp
    obtain ⟨ys,h,rest⟩ := ih (xs:=p::xs) hq (by rw [List.length_cons]; omega)
      (.jump (full.edge hq (by omega) hp near) tail)
    exact ⟨ys,h,by rw [← List.drop_drop,rest]; rfl⟩

private theorem old_leg : Middle false 34 xs ↔ Bend34.Goes A xs ∧ xs.length = 34 := by
  have h : (Counter.ToB false Counter.A xs ∧ xs.length = 34) ↔ Middle false 34 xs := by
    rw [Counter.same34]
    simp [Middle,Part,Counter.A,Counter.B,A,B]
  rw [Counter.old] at h
  exact h.symm

private theorem new_leg : Middle true 42 xs ↔ Bend42.Goes A xs ∧ xs.length = 42 := by
  have h : (Counter.ToB true Counter.A xs ∧ xs.length = 42) ↔ Middle true 42 xs := by
    rw [Counter.same42]
    simp [Middle,Part,Counter.A,Counter.B,Counter.Z,A,B,Z]
  rw [Counter.new] at h
  exact h.symm

variable {r : List Point × List Point} {e : Bool} {q : Point}

/-- Can I walk the remainder of *this particular* old walk?
    Count i from A to B, inclusive. Both tails include the point of reunion. -/
def Rejoin (i : Nat) (ps : List Point) : Prop :=
  i ≤ 34 ∧ ∃ qs, Crossing true 8423 qs ∧ ps.drop (2666+i) = qs.drop (2674+i)

def First (i : Nat) (ps : List Point) : Prop :=
  Crossing false 8415 ps ∧ Rejoin i ps ∧ ∀ j < i, ¬ Rejoin j ps

private theorem arrival (path : Walk.Checked 40 60000000 60032768 p n xs q) :
    (p::xs).drop n = [q] := by
  induction path with
  | stop => rfl
  | jump _ _ ih => exact ih

private theorem rest (ends : Outside true r) (mid : Middle e n xs) (hj : j ≤ n) :
    (put r xs).drop (2666+j) = (A::xs).drop j ++ r.2 := by
  obtain ⟨u,us,_,left,approach,_⟩ := ends
  have enough : 2666 ≤ (u::us).length := by rw [List.length_cons,approach.1.count]; decide
  rw [← List.drop_drop,put,left,List.drop_append_of_le_length enough,arrival approach.1,
    show [A] ++ (xs ++ r.2) = (A::xs) ++ r.2 by rfl,
    List.drop_append_of_le_length (by rw [List.length_cons,mid.1.count]; omega)]

private theorem spot (ends : Outside true r) (mid : Middle e n xs) (hj : j ≤ n) :
    ((put r xs).drop (2666+j)).head? = (A::xs)[j]? := by
  have lt : j < (A::xs).length := by rw [List.length_cons,mid.1.count]; omega
  rw [rest ends mid hj,← List.drop_append_of_le_length (Nat.le_of_lt lt),
    List.head?_drop,List.getElem?_append_left lt]

private theorem bounded (mid : Middle false 34 xs) : seek 0 (A::xs) ≤ 34 := by
  have last : (A::xs)[34]? = some B := by rw [← List.head?_drop,arrival mid.1]; rfl
  exact no_later last (by decide +kernel)

set_option synthInstance.maxSize 4096 in
/-- Cross from a point which the new road misses to one it hits.
    Only four primes can occur at the end of such an edge. -/
private theorem entries :
    ∀ i : Fin 34, ∀ p ∈ Bend34.sheets.road i.val, p ∉ Bend42.sheets.road (i.val+8) →
      ∀ q ∈ Bend34.choices Bend34.sheets i.val p, q ∈ Bend42.sheets.road (i.val+1+8) →
        (i.val+1 = 22 ∧ q = D) ∨ (i.val+1 = 23 ∧ q = (452,60010483)) ∨
        (i.val+1 = 33 ∧ q = (444,60010529)) ∨ (i.val+1 = 34 ∧ q = B) := by
  decide +kernel

private theorem which (mid : Middle false 34 xs) (eq : seek 0 (A::xs) = j) :
    (j = 22 ∧ (A::xs)[j]? = some D) ∨ (j = 23 ∧ (A::xs)[j]? = some (452,60010483)) ∨
    (j = 33 ∧ (A::xs)[j]? = some (444,60010529)) ∨ (j = 34 ∧ (A::xs)[j]? = some B) := by
  have hj : j ≤ 34 := eq ▸ bounded mid
  obtain ⟨k,z,t,here,hz⟩ := found eq hj
  rw [Nat.zero_add] at t
  subst t
  cases k with
  | zero =>
    have miss : A ∉ Bend42.sheets.road (0+8) := by decide +kernel
    exact False.elim (miss ((Option.some.inj here).symm ▸ hz))
  | succ k =>
    obtain ⟨path,len⟩ := old_leg.mp mid
    have lt : k < (A::xs).length := by rw [List.length_cons,len]; omega
    have prev := List.getElem?_eq_getElem lt
    have start := Bend34.complete.within 0 (by decide) _ Bend34.complete.source
    have p := Bend34.complete.position start path (by omega) prev
    have q := Bend34.complete.position start path (by omega) here
    rw [Nat.zero_add] at p q
    have miss : (A::xs)[k] ∉ Bend42.sheets.road (k+8) := by
      intro hit
      have := no_later (i:=0) prev (by rw [Nat.zero_add]; exact hit)
      omega
    have edge : z ∈ Bend34.choices Bend34.sheets k (A::xs)[k] :=
      List.mem_filter.mpr ⟨q,decide_eq_true (Bend34.Parts.step path prev here)⟩
    rw [here]
    simpa only [Option.some.injEq] using entries ⟨k,by omega⟩ _ p miss z edge hz

private theorem switch (mid : Middle false 34 xs) (eq : seek 0 (A::xs) = j) :
    ∃ ys, Middle true 42 ys ∧ (A::xs).drop j = (A::ys).drop (j+8) := by
  have hj : j ≤ 34 := eq ▸ bounded mid
  obtain ⟨k,z,t,here,hz⟩ := found eq hj
  rw [Nat.zero_add] at t
  subst k
  obtain ⟨path,len⟩ := old_leg.mp mid
  have a := Bend34.complete.position (Bend34.complete.within 0 (by decide) _ Bend34.complete.source)
    path (by omega) here
  rw [Nat.zero_add] at a
  have steps : j + (xs.drop j).length = 34 := by rw [List.length_drop,len]; omega
  have tail := (Bend34.complete.listed a steps).mpr ⟨Bend34.Parts.after path here,rfl⟩
  have steps' : j+8 + (xs.drop j).length = 42 := by omega
  have walk := (Bend42.complete.listed hz steps').mp (same_tail a hz steps tail)
  obtain ⟨ys,valid,agree⟩ := supply Bend42.complete hz steps' walk.1
  exact ⟨ys,new_leg.mpr valid,by rw [Bend34.Parts.drop here,agree]; rfl⟩

variable {f g h : Rates}

/-- We really have to let go of the very first jump after A. -/
theorem departure {ys : List Point} (ok : Block f g h 0 32769)
    (old : Crossing false 8415 xs) (new : Crossing true 8423 ys) :
    xs[2667]? = some (438,60010405) ∧ ys[2667]? = some (443,60010408) := by
  obtain ⟨_,a,b⟩ := decompose ok ⟨ys,new⟩
  obtain ⟨r,v,sides,leg,rfl⟩ := (a xs).mp old
  obtain ⟨s,w,other,bend,rfl⟩ := (b ys).mp new
  obtain ⟨path,len⟩ := old_leg.mp leg
  obtain ⟨around,num⟩ := new_leg.mp bend
  exact ⟨shift (i:=0) sides (Bend34.known path (Nat.le_of_eq len) (by decide) (by decide +kernel)),
    shift (i:=0) other (Bend42.known around (Nat.le_of_eq num) (by decide) (by decide +kernel))⟩

private theorem possible (ok : Block f g h 0 32769)
    (trip : ∃ ps, Crossing true 8423 ps) (ends : Outside true r) (mid : Middle false 34 xs)
    (eq : seek 0 (A::xs) = j) :
    ∃ qs, Crossing true 8423 qs ∧ (put r xs).drop (2666+j) = qs.drop (2674+j) ∧
      (put r xs).take 2667 = qs.take 2667 := by
  have hj : j ≤ 34 := eq ▸ bounded mid
  obtain ⟨ys,leg,agree⟩ := switch mid eq
  refine ⟨_,((decompose ok trip).2.2 _).mpr ⟨r,ys,ends,leg,rfl⟩,?_,?_⟩
  · rw [show 2674+j = 2666+(j+8) by omega,rest ends mid hj,rest ends leg (by omega),agree]
  · rw [put,put,← (outside_lengths ends).1,List.take_left,List.take_left]

/-- Even a rival who changes the start cannot rejoin any sooner. -/
private theorem soonest (ok : Block f g h 0 32769)
    (ends : Outside true r) (mid : Middle false 34 xs)
    (meet : Rejoin j (put r xs)) : seek 0 (A::xs) ≤ j := by
  obtain ⟨hj,qs,path,agree⟩ := meet
  obtain ⟨s,ys,other,leg,rfl⟩ := ((decompose ok ⟨qs,path⟩).2.2 qs).mp path
  have same := congrArg List.head? agree
  rw [show 2674+j = 2666+(j+8) by omega,spot ends mid hj,spot other leg (by omega)] at same
  obtain ⟨new,len⟩ := new_leg.mp leg
  have lt : j+8 < (A::ys).length := by rw [List.length_cons,len]; omega
  have point := List.getElem?_eq_getElem lt
  have on := Bend42.complete.position (Bend42.complete.within 0 (by decide) _ Bend42.complete.source)
    new (by omega) point
  simpa only [Nat.zero_add] using no_later (i:=0) (same.trans point) (by rw [Nat.add_assoc]; exact on)

private theorem criterion (ok : Block f g h 0 32769)
    (trip : ∃ ps, Crossing true 8423 ps) (ends : Outside true r) (mid : Middle false 34 xs) :
    First j (put r xs) ↔ seek 0 (A::xs) = j := by
  obtain ⟨qs,path,agree,_⟩ := possible ok trip ends mid rfl
  constructor
  · rintro ⟨_,meet,never⟩
    exact Nat.le_antisymm (soonest ok ends mid meet)
      (Nat.le_of_not_lt (fun h => never _ h ⟨bounded mid,qs,path,agree⟩))
  · rintro rfl
    exact ⟨((decompose ok trip).2.1 _).mpr ⟨_,_,ends,mid,rfl⟩,⟨bounded mid,qs,path,agree⟩,
      fun _ hlt h => Nat.not_le_of_lt hlt (soonest ok ends mid h)⟩

theorem repair (ok : Block f g h 0 32769)
    (trip : ∃ ps, Crossing true 8423 ps) (road : Crossing false 8415 xs) :
    ∃ j, (j = 22 ∨ j = 23 ∨ j = 33 ∨ j = 34) ∧ First j xs ∧
      ∃ qs, Crossing true 8423 qs ∧ xs.drop (2666+j) = qs.drop (2674+j) ∧
        xs.take 2667 = qs.take 2667 := by
  obtain ⟨r,v,ends,mid,rfl⟩ := ((decompose ok trip).2.1 xs).mp road
  refine ⟨_,?_,(criterion ok trip ends mid).mpr rfl,possible ok trip ends mid rfl⟩
  have options := which mid rfl
  omega

theorem first_site (ok : Block f g h 0 32769)
    (trip : ∃ ps, Crossing true 8423 ps) (first : First j xs) :
    (j = 22 ∧ xs[2688]? = some D) ∨ (j = 23 ∧ xs[2689]? = some (452,60010483)) ∨
    (j = 33 ∧ xs[2699]? = some (444,60010529)) ∨ (j = 34 ∧ xs[2700]? = some B) := by
  obtain ⟨r,v,ends,mid,rfl⟩ := ((decompose ok trip).2.1 xs).mp first.1
  have entry := which mid ((criterion ok trip ends mid).mp first)
  have index := spot ends mid first.2.1.1
  rw [List.head?_drop] at index
  rcases entry with ⟨rfl,q⟩|⟨rfl,q⟩|⟨rfl,q⟩|⟨rfl,q⟩
  · exact .inl ⟨rfl,index.trans q⟩
  · exact .inr (.inl ⟨rfl,index.trans q⟩)
  · exact .inr (.inr (.inl ⟨rfl,index.trans q⟩))
  · exact .inr (.inr (.inr ⟨rfl,index.trans q⟩))

theorem earliest_D (ok : Block f g h 0 32769)
    (trip : ∃ ps, Crossing true 8423 ps) (road : Crossing false 8415 xs) :
    First 22 xs ↔ D ∈ xs := by
  have visit := (before ok trip road).2.2
  obtain ⟨r,v,ends,mid,rfl⟩ := ((decompose ok trip).2.1 xs).mp road
  rw [criterion ok trip ends mid]
  have index := spot (j:=22) ends mid (by decide)
  rw [List.head?_drop] at index
  constructor
  · intro eq
    rcases which mid eq with h|h|h|h
    · exact List.mem_iff_getElem?.mpr ⟨_,index.trans h.2⟩
    all_goals omega
  · intro h
    have lt := no_later (i:=0) (index.symm.trans (visit h)) (by decide +kernel)
    have options := which mid rfl
    omega

private theorem class_count (ok : Block f g h 0 32769)
    (trip : ∃ ps, Crossing true 8423 ps) (sides : Inventory (Outside true) n) (hj : j ∈ [22,23,33,34]) :
    Inventory (First j) (n * (share j * 768)) := by
  refine sides.rectangle (count_leg Bend34.complete hj) put ?_ ?_
  · intro ps
    constructor
    · intro h
      obtain ⟨r,v,ends,mid,rfl⟩ := ((decompose ok trip).2.1 ps).mp h.1
      exact ⟨_,_,ends,⟨old_leg.mp mid,(criterion ok trip ends mid).mp h⟩,rfl⟩
    · rintro ⟨u,v,ends,⟨leg,eq⟩,rfl⟩
      exact (criterion ok trip ends (old_leg.mpr leg)).mpr eq
  · exact fun _ _ _ _ s a t b => recover s (old_leg.mpr a.1) t (old_leg.mpr b.1)

/-- The distribution of the earliest possible reunion over all
    8,415-jump crossings, including every choice of start and finish. -/
theorem distribution (ok : Block f g h 0 32769)
    (trip : ∃ ps, Crossing true 8423 ps) :
    ∃ n, 0 < n ∧ Inventory (Crossing false 8415) (101*n) ∧
      Inventory (First 22) n ∧ Inventory (First 23) (4*n) ∧
      Inventory (First 33) (48*n) ∧ Inventory (First 34) (48*n) := by
  obtain ⟨⟨_,s⟩,old,_⟩ := decompose ok trip
  obtain ⟨k,c⟩ := finite_outside
  refine ⟨k*768,by have := c.positive s; omega,?_,?_,?_,?_,?_⟩
  · rw [show 101*(k*768) = k*77568 by omega]
    exact c.rectangle short put old (fun _ _ _ _ => recover)
  · exact class_count ok trip c (j:=22) (by decide)
  · rw [show 4*(k*768) = k*3072 by omega]
    exact class_count ok trip c (j:=23) (by decide)
  · rw [show 48*(k*768) = k*36864 by omega]
    exact class_count ok trip c (j:=33) (by decide)
  · rw [show 48*(k*768) = k*36864 by omega]
    exact class_count ok trip c (j:=34) (by decide)

private theorem fixed_count (ok : Block f g h 0 32769)
    (trip : ∃ ps, Crossing true 8423 ps) (ends : Outside true r) (hj : j ∈ [22,23,33,34]) :
    Inventory (fun v => Middle false 34 v ∧ First j (put r v)) (share j * 768) := by
  obtain ⟨rs,nd,len,mem⟩ := count_leg Bend34.complete hj
  refine ⟨rs,nd,len,fun v => (mem v).trans ?_⟩
  dsimp only
  rw [← old_leg]
  exact and_congr_right fun mid => (criterion ok trip ends mid).symm

/-- Fix any one beginning and ending. Try all 77,568 old middles.
    These are the counts a reader should get. -/
theorem given_ends (ok : Block f g h 0 32769)
    (trip : ∃ ps, Crossing true 8423 ps) (ends : Outside true r) :
    Inventory (fun v => Middle false 34 v ∧ First 22 (put r v)) 768 ∧
    Inventory (fun v => Middle false 34 v ∧ First 23 (put r v)) 3072 ∧
    Inventory (fun v => Middle false 34 v ∧ First 33 (put r v)) 36864 ∧
    Inventory (fun v => Middle false 34 v ∧ First 34 (put r v)) 36864 :=
  ⟨fixed_count ok trip ends (j:=22) (by decide),fixed_count ok trip ends (j:=23) (by decide),
   fixed_count ok trip ends (j:=33) (by decide),fixed_count ok trip ends (j:=34) (by decide)⟩

end TileOp.Corridor.Exchange
