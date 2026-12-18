import Inventory
import Lower40

/-!
# What stayed the same when we erased Z?

Count every crossing of least length in the two columns, even if
we use different starts or finishes. Split at the two compulsory
stops A and B. Once we know where these cuts fall, the two outside
pieces are interchangeable. It is enough to count the possibilities
in the middle.
-/

namespace TileOp.Corridor.Exchange
open Radial Walk
set_option Elab.async false

def A : Point := (444,60010405)
def B : Point := (442,60010533)
def Z : Point := (450,60010451)
def D : Point := (455,60010478)

/-- As in Walk.Checked the departure is separate from the landings. -/
def Part (erase : Bool) (p : Point) (cost : Nat) (xs : List Point) (q : Point) :=
  Checked 40 60000000 60032768 p cost xs q ∧
  ∀ z ∈ p :: xs, z.1 ≤ 518 ∧ (erase = true → z ≠ Z)

/-- For the total number we distinguish **all** points, including
    the initial one. We identify two crossings just when their lists agree. -/
def Crossing (erase : Bool) (cost : Nat) (ps : List Point) : Prop :=
  ∃ p xs q, ps = p :: xs ∧ Part erase p cost xs q ∧
    SqrtSumLE (normSq p) (60000000^2) 40 ∧ SqrtSumLE (60032768^2) (normSq q) 40

def Outside (erase : Bool) (r : List Point × List Point) : Prop :=
  ∃ p xs q, r.1 = p :: xs ∧ Part erase p 2666 xs A ∧ Part erase B 5715 r.2 q ∧
    SqrtSumLE (normSq p) (60000000^2) 40 ∧ SqrtSumLE (60032768^2) (normSq q) 40

def Middle (erase : Bool) (n : Nat) (xs : List Point) := Part erase A n xs B

def put (r : List Point × List Point) (ys : List Point) := r.1 ++ (ys ++ r.2)

variable {e : Bool} {p q z : Point} {xs ys : List Point}
variable {i n m : Nat} {r : List Point × List Point}

theorem append (left : Part e p n xs z) (right : Part e z m ys q) :
    Part e p (n+m) (xs ++ ys) q := by
  refine ⟨left.1.append right.1,?_⟩
  intro w hw
  rw [← List.cons_append] at hw
  rcases List.mem_append.mp hw with a|b
  · exact left.2 w a
  · exact right.2 w (List.mem_cons_of_mem _ b)

private theorem restore (h : Part true p n xs q) : Part e p n xs q :=
  ⟨h.1,fun z m => ⟨(h.2 z m).1,fun _ => (h.2 z m).2 rfl⟩⟩

private theorem remove (h : Part e p n xs q) (away : Z ∉ p :: xs) :
    Part true p n xs q := by
  refine ⟨h.1,?_⟩
  intro z m
  exact ⟨(h.2 z m).1,fun _ eq => away (eq ▸ m)⟩

private theorem put_ok (sides : Outside e r) (mid : Middle e n ys) :
    Crossing e (2666+n+5715) (put r ys) := by
  obtain ⟨u,us,v,first,left,right,a,b⟩ := sides
  refine ⟨_,_,_,?_,append (append left mid) right,a,b⟩
  rw [put,first,List.cons_append,List.append_assoc]

/-- Keep both lists of landings and split exactly at the specified stop. -/
theorem cut (path : Part e p n xs q) (encounter : (p :: xs)[i]? = some z) :
    Part e p i (xs.take i) z ∧ Part e z (n-i) (xs.drop i) q := by
  obtain ⟨walk,keep⟩ := path
  induction i generalizing p n xs with
  | zero =>
    have eq : p = z := Option.some.inj encounter
    subst z
    exact ⟨⟨.stop walk.first, fun w m => keep _ (List.mem_cons.mpr (.inl (by simpa using m)))⟩,walk,keep⟩
  | succ i ih =>
    cases walk with
    | stop => simp at encounter
    | jump edge tail =>
      obtain ⟨left,right⟩ := ih (by simpa only [List.getElem?_cons_succ] using encounter)
        tail (fun w m => keep w (List.mem_cons_of_mem _ m))
      rw [Nat.add_sub_add_right,List.drop_succ_cons]
      refine ⟨⟨.jump edge left.1,?_⟩,right⟩
      exact fun w m => keep w (List.cons_subset_cons _ (List.take_subset _ _) m)

/-- Cutting out a loop would produce a strictly shorter walk.
    The assertion concerns any path with these endpoints. -/
private theorem simple (walk : Part e p n xs q)
    (best : ∀ {m : Nat} {ys : List Point}, Part e p m ys q → n ≤ m) :
    (p :: xs).Nodup := by
  obtain ⟨path,keep⟩ := walk
  induction path with
  | stop => simp
  | @jump p u q n xs edge tail ih =>
    have rest : Part e u n xs q :=
      ⟨tail,fun w m => keep w (List.mem_cons_of_mem _ m)⟩
    refine List.nodup_cons.mpr ⟨?_,ih ?_ rest.2⟩
    · intro mem
      obtain ⟨i,stop⟩ := List.mem_iff_getElem?.mp mem
      have := best (cut rest stop).2
      omega
    · intro m ys shorter
      apply Nat.le_of_succ_le_succ
      apply best (ys:=u::ys)
      refine ⟨.jump edge shorter.1,?_⟩
      intro w mw
      rcases List.mem_cons.mp mw with rfl|h
      · exact keep _ List.mem_cons_self
      · exact shorter.2 _ h

private theorem distinct (bound : Lower 518 e n) (trip : Crossing e n xs) :
    xs.Nodup := by
  obtain ⟨p,ys,q,rfl,path,a,b⟩ := trip
  exact simple path fun {_ _} short => bound short.1 short.2 a b

private theorem split (check : Forced e (2666+n+5715) (2666+n))
    (trip : Crossing e (2666+n+5715) xs) :
    ∃ u v, Outside e u ∧ Middle e n v ∧ put u v = xs := by
  obtain ⟨p,ps,q,rfl,path,a,b⟩ := trip
  obtain ⟨one,two⟩ := check path.1 path.2 a b
  rw [List.head?_drop] at one two
  obtain ⟨left,rest⟩ := cut (i:=2666) (z:=A) path one
  rw [show 2666+n+5715-2666 = n+5715 by omega] at rest
  have meet : (A :: ps.drop 2666)[n]? = some B := by
    have h : (p::ps).drop 2666 = A :: ps.drop 2666 := by
      obtain ⟨small,atA⟩ := List.getElem?_eq_some_iff.mp one
      rw [List.drop_eq_getElem_cons small,atA,List.drop_succ_cons]
      rfl
    rw [← h,List.getElem?_drop]
    exact two
  obtain ⟨mid,right⟩ := cut rest meet
  rw [show n+5715-n = 5715 by omega] at right
  refine ⟨(p::ps.take 2666, (ps.drop 2666).drop n),_,⟨_,_,_,rfl,left,right,a,b⟩,mid,?_⟩
  simp only [put,List.cons_append,List.take_append_drop]

theorem outside_lengths (sides : Outside e r) :
    r.1.length = 2667 ∧ r.2.length = 5715 := by
  obtain ⟨_,_,_,first,left,right,_,_⟩ := sides
  rw [first]
  exact ⟨congrArg Nat.succ left.1.count,right.1.count⟩

theorem recover {u : List Point × List Point} {vs : List Point}
    (s : Outside true r) (m : Middle e n ys) (t : Outside true u) (k : Middle e n vs)
    (eq : put r ys = put u vs) : r = u ∧ ys = vs := by
  obtain ⟨a,b⟩ := List.append_inj eq ((outside_lengths s).1.trans (outside_lengths t).1.symm)
  obtain ⟨c,d⟩ := List.append_inj b (m.1.count.trans k.1.count.symm)
  exact ⟨Prod.ext a d,c⟩

/-- If a path through both columns is shortest, a point we know
    it uses in the middle cannot occur in the two outer pieces. -/
private theorem only_once (bound : Lower 518 e (2666+n+5715))
    (sides : Outside e r) (mid : Middle e n ys) (hit : z ∈ ys) :
    z ∉ r.1 ∧ z ∉ r.2 := by
  have whole := distinct bound (put_ok sides mid)
  obtain ⟨_,after,disjoint⟩ := List.nodup_append.mp whole
  exact ⟨fun mem => disjoint z mem z (List.mem_append_left _ hit) rfl,
    fun mem => (List.nodup_append.mp after).2.2 z hit z mem rfl⟩

private theorem allow (sides : Outside true r) : Outside e r := by
  obtain ⟨_,_,_,first,left,right,a,b⟩ := sides
  exact ⟨_,_,_,first,restore left,restore right,a,b⟩

/-- A middle of length 34 must visit Z. Otherwise we could use
    these 34 jumps even when Z was erased. -/
theorem needs_Z (side : ∃ u, Outside true u) (bound : Lower 518 true 8423)
    (mid : Middle false 34 ys) : Z ∈ ys := by
  obtain ⟨u,ends⟩ := side
  apply Classical.byContradiction
  intro miss
  have clean : Middle true 34 ys := remove mid (by
    rw [List.mem_cons]
    exact fun h => h.elim (by decide : Z ≠ A) miss)
  obtain ⟨_,_,_,_,road,a,b⟩ := put_ok ends clean
  have : 8423 ≤ 8415 := bound road.1 road.2 a b
  omega

theorem keep (side : ∃ u, Outside true u)
    (old : Lower 518 false 8415) (gone : Lower 518 true 8423)
    (ends : Outside false r) (mid : Middle false 34 ys) : Outside true r := by
  obtain ⟨before,after⟩ := only_once old ends mid (needs_Z side gone mid)
  obtain ⟨_,_,_,first,left,right,a,b⟩ := ends
  rw [first] at before
  refine ⟨_,_,_,first,remove left before,remove right ?_,a,b⟩
  rw [List.mem_cons]
  exact fun h => h.elim (by decide : Z ≠ B) after

/-- Any outside in the picture without Z goes with every valid
    middle in either picture. Conversely each crossing of the
    required length has just one such decomposition. -/
theorem all_parts (check : Forced e (2666+n+5715) (2666+n))
    (safe : ∀ {u v}, Outside e u → Middle e n v → Outside true u) (ps : List Point) :
    Crossing e (2666+n+5715) ps ↔
      ∃ u v, Outside true u ∧ Middle e n v ∧ put u v = ps := by
  constructor
  · intro h
    obtain ⟨u,v,sides,mid,rfl⟩ := split check h
    exact ⟨u,v,safe sides mid,mid,rfl⟩
  · rintro ⟨u,v,sides,mid,rfl⟩
    exact put_ok (allow sides) mid

/-! All outside pieces have fixed lengths and use a finite rectangle
of sites. No exact enumeration of the sites, or of the walks, is
needed to show that their numbers are finite. -/

private def box (z : Point) := (0 ≤ z.1 ∧ z.1 < 519) ∧ (0 ≤ z.2 ∧ z.2 < 60032769)

private theorem interval (k : Nat) : Inventory (fun x : Int => 0 ≤ x ∧ x < ↑k) k := by
  refine ⟨(List.range k).map Int.ofNat,?_,by simp,?_⟩
  · exact List.pairwise_map.mpr (List.Pairwise.imp
      (fun ne eq => ne (Int.ofNat_inj.mp eq)) List.nodup_range)
  · intro x
    rw [List.mem_map]
    constructor
    · rintro ⟨i,m,rfl⟩
      have := List.mem_range.mp m
      change 0 ≤ (i : Int) ∧ (i : Int) < k
      omega
    · rintro ⟨a,b⟩
      exact ⟨x.toNat,List.mem_range.mpr (by omega),Int.toNat_of_nonneg a⟩

private theorem inside (h : Part e p n xs q) (m : z ∈ p :: xs) : box z := by
  have hp : Ring (Oct GPrime) 60000000 60032768 z := by
    obtain ⟨i,s⟩ := List.mem_iff_getElem?.mp m
    exact (cut h s).1.1.last
  have a := hp.1.2.1
  have b := hp.1.2.2
  have c := (h.2 z m).1
  have d := bounds_of_distSq (C:=60032768) (K:=60032768^2) (p:=z) (q:=(0,0))
    (by decide) (by decide) (by simpa [distSq,normSq] using hp.2.2)
  dsimp at d
  unfold box
  omega

theorem finite_outside : ∃ k, Inventory (Outside true) k := by
  have whole : ∃ n, Inventory box n := ⟨_,(interval 519).pairs (interval 60032769)⟩
  obtain ⟨_,grid⟩ := whole
  apply ((grid.words 2667).pairs (grid.words 5715)).restrict
  intro u halves
  have len := outside_lengths halves
  obtain ⟨_,_,_,first,left,right,_,_⟩ := halves
  rw [first]
  exact ⟨⟨first ▸ len.1,fun _ m => inside left m⟩,
    ⟨len.2,fun _ m => inside right (List.mem_cons_of_mem _ m)⟩⟩

variable {f g h : Rates} {k : Nat}

/-- Any two valid ends go together, whether or not obtained
    from the same walk. The first list starts at the inner collar.
    The second begins one jump after B. -/
theorem decompose (ok : Block f g h 0 32769)
    (trip : ∃ ps, Crossing true 8423 ps) :
    (∃ u, Outside true u) ∧
    (∀ ps, Crossing false 8415 ps ↔
      ∃ u v, Outside true u ∧ Middle false 34 v ∧ put u v = ps) ∧
    (∀ ps, Crossing true 8423 ps ↔
      ∃ u v, Outside true u ∧ Middle true 42 v ∧ put u v = ps) := by
  have after := all_parts (n:=42) (forced ok).2 (fun s _ => s)
  obtain ⟨ps,valid⟩ := trip
  obtain ⟨u,_,sides,_⟩ := (after ps).mp valid
  have witness : ∃ u, Outside true u := ⟨u,sides⟩
  exact ⟨witness,all_parts (n:=34) (forced ok).1
    (fun s t => keep witness (lower ok).2.1 (lower ok).2.2 s t),after⟩

/-- One common factor for both numbers of shortest crossings. -/
theorem factor (ok : Block f g h 0 32769)
    (trip : ∃ ps, Crossing true 8423 ps)
    (old : Inventory (Middle false 34) 77568) (gone : Inventory (Middle true 42) 3200) :
    ∃ k, 0 < k ∧ Inventory (Outside true) k ∧
      Inventory (Crossing false 8415) (k*77568) ∧ Inventory (Crossing true 8423) (k*3200) := by
  obtain ⟨⟨_,s⟩,before,after⟩ := decompose ok trip
  obtain ⟨k,c⟩ := finite_outside
  exact ⟨k,c.positive s,c,
    c.rectangle old put before (fun _ _ _ _ => recover),
    c.rectangle gone put after (fun _ _ _ _ => recover)⟩

theorem ratio (ok : Block f g h 0 32769)
    (trip : ∃ ps, Crossing true 8423 ps)
    (old : Inventory (Middle false 34) 77568) (gone : Inventory (Middle true 42) 3200) :
    ∃ a b, 0 < b ∧ Inventory (Crossing false 8415) a ∧ Inventory (Crossing true 8423) b ∧
      25*a = 606*b := by
  obtain ⟨k,pos,_,a,b⟩ := factor ok trip old gone
  exact ⟨_,_,by omega,a,b,by omega⟩

/-- A stop inside the middle, with its index on the complete walk. -/
theorem shift (sides : Outside true r)
    (whereabouts : (A :: ys)[i+1]? = some z) :
    (put r ys)[2666+(i+1)]? = some z := by
  rw [List.getElem?_cons_succ] at whereabouts
  have len := (outside_lengths sides).1
  have small := (List.getElem?_eq_some_iff.mp whereabouts).choose
  rw [put,List.getElem?_append_right (by omega),len,
    show 2666+(i+1)-2667 = i by omega,List.getElem?_append_left small]
  exact whereabouts

theorem in_middle (ok : Block f g h 0 32769)
    (through : Inventory (fun v => Middle false 34 v ∧ D ∈ v) 768)
    (ends : Outside true r) (hit : D ∈ put r ys) : D ∈ ys := by
  obtain ⟨vs,_,len,mem⟩ := through
  obtain ⟨v,hv⟩ := List.length_pos_iff_exists_mem.mp
    (show 0 < vs.length by rw [len]; decide)
  obtain ⟨other,uses⟩ := (mem _).mp hv
  obtain ⟨left,right⟩ := only_once (lower ok).2.1 (allow ends) other uses
  simpa [put,left,right] using hit

/-- Ask simply whether D occurs anywhere on a shortest walk. By
    putting one middle which uses D between arbitrary outside pieces,
    we learn that the outside pieces can never contain D. -/
theorem then_count (ok : Block f g h 0 32769)
    (trip : ∃ ps, Crossing true 8423 ps)
    (sides : Inventory (Outside true) k)
    (through : Inventory (fun v => Middle false 34 v ∧ D ∈ v) 768) :
    Inventory (fun ps => Crossing false 8415 ps ∧ D ∈ ps) (k*768) := by
  refine sides.rectangle through put ?_ ?_
  · have before := (decompose ok trip).2.1
    intro ps
    constructor
    · rintro ⟨path,hit⟩
      obtain ⟨u,v,ends,mid,rfl⟩ := (before ps).mp path
      exact ⟨_,_,ends,⟨mid,in_middle ok through ends hit⟩,rfl⟩
    · rintro ⟨u,v,ends,⟨mid,hit⟩,rfl⟩
      exact ⟨put_ok (allow ends) mid,List.mem_append_right _ (List.mem_append_left _ hit)⟩
  · exact fun _ _ _ _ s a t b => recover s a.1 t b.1

theorem one_in_101 (ok : Block f g h 0 32769)
    (trip : ∃ ps, Crossing true 8423 ps)
    (old : Inventory (Middle false 34) 77568)
    (through : Inventory (fun v => Middle false 34 v ∧ D ∈ v) 768) :
    ∃ n, 0 < n ∧ Inventory (fun ps => Crossing false 8415 ps ∧ D ∈ ps) n ∧
      Inventory (Crossing false 8415) (101*n) := by
  obtain ⟨⟨_,s⟩,before,_⟩ := decompose ok trip
  obtain ⟨k,c⟩ := finite_outside
  refine ⟨k*768,by have := c.positive s; omega,then_count ok trip c through,?_⟩
  rw [show 101*(k*768) = k*77568 by omega]
  exact c.rectangle old put before (fun _ _ _ _ => recover)

end TileOp.Corridor.Exchange
