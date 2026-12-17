import TileOp.Source34
import TileOp.Walk

/-!
# Checking the numbering of a whole face

At side 256 and margin 5 the face has 267 positions along it
and 11 positions across it. The candidate list groups indices
into ports. We check all 2,937 lattice sites, connectivity in each
group, separation of every two groups, and the order of their
first members in the survey coordinates. The same list then works
for the two opposing faces.
-/

namespace TileOp.TwoFarm.Strip
open Radial OctantCount Lucas
open Source34 (shell)
set_option Elab.async false

abbrev Rows := List (List Nat)

def members (atSite : Nat → Point) (xs : List Nat) (p : Point) :=
  p ∈ xs.map atSite

def entries (atSite : Nat → Point) (gs : Rows) : List (Point → Prop) :=
  gs.map (members atSite)

def key (tile : shell.Tile) (face : Grid.Face) :=
  Survey.relative (Annulus.axes face) (shell.reference tile face)

def StripPrime (tile : shell.Tile) (face : Grid.Face) (p : Point) : Prop :=
  shell.graph.point p ∧ shell.graph.strip tile face p

variable {f : Nat → Point} {i j n d : Nat} {is js : List Nat} {p q : Point}
  {gs : Rows} {cs : List Prime} {t u : shell.Tile} {a b : Grid.Face}

/-! ## Every site, including the missing ones -/

def primes (f : Nat → Point) : List Nat → List Prime → Bool
  | [],[] => true
  | i::is,c::cs => decide (i < 2937) && Walk.site 101 24289458 (f i) c && primes f is cs
  | _,_ => false

private theorem primes_sound (ok : primes f is cs = true) (hi : i ∈ is) :
    i < 2937 ∧ shell.graph.point (f i) := by
  induction is generalizing cs with
  | nil => contradiction
  | cons j js ih =>
    cases cs with
    | nil => contradiction
    | cons c cs =>
      rw [primes,Bool.and_eq_true,Bool.and_eq_true,decide_eq_true_eq] at ok
      rcases List.mem_cons.mp hi with rfl|later
      · exact ⟨ok.1.1,Walk.site_sound ok.1.2⟩
      · exact ih ok.2 later

private def test (f : Nat → Point) (is : List Nat) (i d : Nat) : Bool :=
  let p := f i
  let n := (normSq p).toNat
  if d = 0 then decide (i ∈ is)
  else if d = 1 then decide (24289458^2 < normSq p)
  else decide (p.1 ≠ 0 ∧ p.2 ≠ 0 ∧ 1 < d ∧ d < n ∧ n % d = 0)

private theorem test_sound (ok : test f is i d = true) (hp : shell.graph.point (f i)) :
    i ∈ is := by
  dsimp only [test] at ok
  split at ok
  · exact of_decide_eq_true ok
  split at ok
  · exact False.elim (Int.not_lt_of_ge hp.2.2 (of_decide_eq_true ok))
  · obtain ⟨x,y,lo,hi,dvd⟩ := of_decide_eq_true ok
    rcases hp.1.1 with ⟨_,_,prime⟩|⟨axis,_⟩|⟨axis,_⟩
    · exact False.elim ((prime.2 _ (Nat.dvd_of_mod_eq_zero dvd)).elim
        (Nat.ne_of_gt lo) (Nat.ne_of_lt hi))
    · exact False.elim (x axis)
    · exact False.elim (y axis)

private def batch (f : Nat → Point) (is : List Nat) : Nat → Nat → Nat → Bool
  | 0,_,_ => true
  | n+1,i,w => test f is i (w % 33554432) && batch f is n (i+1) (w / 33554432)

private theorem batch_sound {w : Nat} (ok : batch f is n i w = true)
    (lo : i ≤ j) (hi : j < i+n) (hp : shell.graph.point (f j)) : j ∈ is := by
  induction n generalizing i w with
  | zero => omega
  | succ n ih =>
    rw [batch,Bool.and_eq_true] at ok
    rcases Nat.eq_or_lt_of_le lo with rfl|lt
    · exact test_sound ok.1 hp
    · exact ih ok.2 lt (by omega)

/-- 89 words of 33 witnesses, each 25 bits, low bits first.
    Zero means listed, one outside the ring, any larger number
    must be a proper divisor. -/
def sweep (f : Nat → Point) (is : List Nat) : Nat → List Nat → Bool
  | i,[] => i == 2937
  | i,w::ws => batch f is 33 i w && sweep f is (i+33) ws

private theorem sweep_sound {ws : List Nat} (ok : sweep f is i ws = true)
    (lo : i ≤ j) (hi : j < 2937) (hp : shell.graph.point (f j)) : j ∈ is := by
  induction ws generalizing i with
  | nil =>
    rw [sweep,beq_iff_eq] at ok
    omega
  | cons w ws ih =>
    rw [sweep,Bool.and_eq_true] at ok
    by_cases hit : j < i+33
    · exact batch_sound ok.1 lo hit hp
    · exact ih ok.2 (by omega)

def Exact (f : Nat → Point) (gs : Rows) (t : shell.Tile) (a : Grid.Face) :=
  ∀ p, p ∈ gs.flatten.map f ↔ StripPrime t a p

theorem coverage {ws : List Nat}
    (box : ∀ p, shell.graph.strip t a p ↔ ∃ i, i < 2937 ∧ f i = p)
    (listed : primes f gs.flatten cs = true) (tested : sweep f gs.flatten 0 ws = true) :
    Exact f gs t a := by
  intro p
  rw [List.mem_map]
  constructor
  · rintro ⟨i,mem,rfl⟩
    have ⟨lo,site⟩ := primes_sound listed mem
    exact ⟨site,(box _).mpr ⟨_,lo,rfl⟩⟩
  · rintro ⟨hp,onFace⟩
    obtain ⟨i,lo,rfl⟩ := (box _).mp onFace
    exact ⟨_,sweep_sound tested (Nat.zero_le _) lo hp,rfl⟩

theorem count (ok : Exact f gs t a) (inj : ∀ i j, f i = f j → i = j)
    (distinct : gs.flatten.Nodup) (size : gs.flatten.length = n) :
    Counts (StripPrime t a) n := by
  refine ⟨_,?_,ok,by rw [List.length_map,size]⟩
  exact List.pairwise_map.mpr (distinct.imp (fun ne eq => ne (inj _ _ eq)))

/-! ## One component per row -/

private def grow (f : Nat → Point) : List Nat → List Nat → Bool
  | _,[] => true
  | seen,i::is =>
    (seen.any fun j => decide (f j ≠ f i ∧ distSq (f j) (f i) ≤ 34)) &&
      grow f (i::seen) is

def linked (f : Nat → Point) : List Nat → Bool
  | [] => false
  | i::is => grow f [i] is

private theorem grow_sound (ok : grow f js is = true)
    (earlier : ∀ j ∈ js, StripPrime t a (f j) ∧
      Reach (shell.graph.induced (shell.graph.strip t a)) p (f j))
    (valid : ∀ i ∈ is, StripPrime t a (f i)) (mem : i ∈ is) :
    Reach (shell.graph.induced (shell.graph.strip t a)) p (f i) := by
  induction is generalizing js with
  | nil => contradiction
  | cons z zs ih =>
    rw [grow,Bool.and_eq_true,List.any_eq_true] at ok
    obtain ⟨⟨j,hj,jump⟩,next⟩ := ok
    have start := earlier j hj
    have finish := valid z List.mem_cons_self
    have path := start.2.step (c := f z)
      ⟨start.1.2,finish.2,start.1.1,finish.1,of_decide_eq_true jump⟩
    rcases List.mem_cons.mp mem with rfl|later
    · exact path
    · apply ih next _ (fun k hk => valid k (List.mem_cons_of_mem _ hk)) later
      intro k hk
      rcases List.mem_cons.mp hk with rfl|old
      · exact ⟨finish,path⟩
      · exact earlier k old

private theorem prime_of_mem (ok : Exact f gs t a) (row : is ∈ gs) (mem : members f is p) :
    StripPrime t a p := by
  apply (ok p).mp
  obtain ⟨i,hi,rfl⟩ := List.mem_map.mp mem
  exact List.mem_map.mpr ⟨i,List.mem_flatten.mpr ⟨_,row,hi⟩,rfl⟩

private theorem row_of_prime (ok : Exact f gs t a) (site : StripPrime t a p) :
    ∃ is ∈ gs, members f is p := by
  obtain ⟨i,hi,rfl⟩ := List.mem_map.mp ((ok p).mpr site)
  obtain ⟨is,row,mem⟩ := List.mem_flatten.mp hi
  exact ⟨_,row,List.mem_map.mpr ⟨_,mem,rfl⟩⟩

private theorem connects (ok : Exact f gs t a) (row : is ∈ gs) (built : linked f is = true) :
    ∃ x, members f is x ∧ ∀ q, members f is q →
      Reach (shell.graph.induced (shell.graph.strip t a)) x q := by
  cases is with
  | nil => contradiction
  | cons z zs =>
    have start : members f (z::zs) (f z) := List.mem_map.mpr ⟨_,List.mem_cons_self,rfl⟩
    refine ⟨_,start,?_⟩
    intro q mem
    obtain ⟨i,hi,rfl⟩ := List.mem_map.mp mem
    rcases List.mem_cons.mp hi with rfl|later
    · exact .refl
    · rw [linked] at built
      apply grow_sound built _ _ later
      · intro j hj
        rw [List.mem_singleton] at hj
        subst j
        exact ⟨prime_of_mem ok row start,.refl⟩
      · intro j hj
        exact prime_of_mem ok row (List.mem_map.mpr ⟨j,List.mem_cons_of_mem _ hj,rfl⟩)

/-- An earlier row is separated by more than one jump. At least one
    of its members also precedes every member of the later row. -/
def Ahead (f h : Nat → Point) (is js : List Nat) : Prop :=
  (∀ i ∈ is, ∀ j ∈ js, 34 < distSq (f i) (f j)) ∧
  (∃ i ∈ is, ∀ j ∈ js, Survey.lex (h i) (h j))

instance (f h : Nat → Point) (is js : List Nat) : Decidable (Ahead f h is js) := by
  unfold Ahead Survey.lex
  infer_instance

private theorem excludes {h : Nat → Point} (sep : Ahead f h is js)
    (hp : members f is p) (hq : members f js q) : 34 < distSq p q := by
  obtain ⟨i,hi,rfl⟩ := List.mem_map.mp hp
  obtain ⟨j,hj,rfl⟩ := List.mem_map.mp hq
  exact sep.1 i hi j hj

private theorem one_row {h : Nat → Point} (sep : gs.Pairwise (Ahead f h))
    (first : is ∈ gs) (second : js ∈ gs)
    (hp : members f is p) (hq : members f js q) (near : distSq p q ≤ 34) : is = js := by
  induction gs with
  | nil => contradiction
  | cons z zs ih =>
    rw [List.pairwise_cons] at sep
    rcases List.mem_cons.mp first with rfl|m <;>
      rcases List.mem_cons.mp second with rfl|n
    · rfl
    · exact False.elim (Int.not_lt_of_ge near (excludes (sep.1 _ n) hp hq))
    · rw [distSq_symm] at near
      exact False.elim (Int.not_lt_of_ge near (excludes (sep.1 _ m) hq hp))
    · exact ih sep.2 m n

private theorem component {h : Nat → Point} (ok : Exact f gs t a)
    (row : is ∈ gs) (built : linked f is = true) (sep : gs.Pairwise (Ahead f h))
    (hp : members f is p) :
    members f is = Reach (shell.graph.induced (shell.graph.strip t a)) p := by
  funext q
  apply propext
  constructor
  · intro hq
    obtain ⟨_,_,path⟩ := connects ok row built
    exact ((path p hp).symm (shell.graph.induced_symm shell.valid _)).trans (path q hq)
  · intro path
    induction path with
    | refl => exact hp
    | step _ e ih =>
      obtain ⟨js,other,hq⟩ := row_of_prime ok ⟨e.2.2.2.1,e.2.1⟩
      rw [one_row sep row other ih hq e.2.2.2.2.2]
      exact hq

/-! ## Recover the ordered list on each face -/

abbrev Ordered (t : shell.Tile) (a : Grid.Face) (ls : List (Point → Prop)) :=
  shell.graph.Ordered t a (key t a) ls

theorem ordered (ok : Exact f gs t a)
    (built : ∀ is ∈ gs, linked f is = true)
    (sep : gs.Pairwise (Ahead f (key t a ∘ f))) : Ordered t a (entries f gs) := by
  constructor
  · intro pred
    rw [entries,List.mem_map]
    constructor
    · rintro ⟨is,row,rfl⟩
      obtain ⟨x,hx,_⟩ := connects ok row (built is row)
      have z := prime_of_mem ok row hx
      exact ⟨⟨t,a,_,x,z.1,z.2,component ok row (built is row) sep hx⟩,rfl,rfl,rfl⟩
    · rintro ⟨port,rfl,rfl,rfl⟩
      obtain ⟨x,hx,place,eq⟩ := port.component
      obtain ⟨is,row,m⟩ := row_of_prime ok ⟨hx,place⟩
      exact ⟨_,row,(component ok row (built is row) sep m).trans eq.symm⟩
  · rw [entries,List.pairwise_map]
    apply sep.imp
    intro is js h
    obtain ⟨i,hi,lt⟩ := h.2
    refine ⟨f i,List.mem_map.mpr ⟨_,hi,rfl⟩,?_⟩
    intro y hy
    obtain ⟨j,hj,rfl⟩ := List.mem_map.mp hy
    exact lt j hj

variable {ls : List (Point → Prop)}

theorem facing (opposite : shell.graph.opposite t a u b) (ok : Ordered t a ls) :
    Ordered u b ls := by
  constructor
  · intro pred
    rw [ok.1]
    constructor
    · rintro ⟨port,rfl,rfl,rfl⟩
      obtain ⟨q,qt,qf,eq,_⟩ := shell.graph.copy_port shell.valid port opposite
      exact ⟨_,qt,qf,eq.2.symm⟩
    · rintro ⟨port,rfl,rfl,rfl⟩
      obtain ⟨q,qt,qf,eq,_⟩ := shell.graph.copy_port shell.valid port
        (shell.valid.opposite_symm _ _ _ _ opposite)
      exact ⟨_,qt,qf,eq.2.symm⟩
  · obtain ⟨ax,ref⟩ := shell.aligned _ _ _ _ opposite
    have same : key t a = key u b := by unfold key; rw [ax,ref]
    rw [← same]
    exact ok.2

/-- Identify a port by any one of its members. Slot zero goes
    by the name "port one" in the paper. -/
theorem position {port : shell.graph.Port} {pred : Point → Prop}
    (ok : Ordered port.tile port.face ls) (h : ls[n]? = some pred)
    (hp : port.members p) (mem : pred p) : ls[n]? = some port.members := by
  obtain ⟨q,tile,face,rfl⟩ := (ok.1 pred).mp (List.mem_of_getElem? h)
  rw [h,shell.graph.members_eq shell.valid hp,shell.graph.members_eq shell.valid mem,tile,face]

end TileOp.TwoFarm.Strip
