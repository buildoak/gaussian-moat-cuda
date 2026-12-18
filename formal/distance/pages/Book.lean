import Cover
import Defence
import Gradient

/-!
# Put the two drawings on top of each other

Colour every prime on the larger drawing. We are allowed to colour
some composites as well. For the first experiment take the same
colours on just the old land. That saves a second round of division.

Write prices on both drawings. The same point can have two quite
different prices. At any possible start the price must be zero.
At any possible finish it must be at least the proposed bound.
-/

namespace TileOp.Distance.Paper
open Radial Walk Walk.Splice Enclosure Enclosure.Price

set_option Elab.async false

/-- One height and one price per entry, 27 bits and 14 bits. -/
def decode : Nat → Nat → List (Nat × Nat)
  | 0, _ => []
  | n+1, w =>
    (w % 134217728, w / 134217728 % 16384) :: decode n (w / 2199023255552)

/-- Blocks keep the divisor numerals short. We use a single stream of
    divisors in each column, passing from one interval to the next. -/
def factors : Nat → Nat → List Nat
  | 0, _ => []
  | n+1, w => w % 134217728 :: factors n (w / 134217728)

abbrev Drawing := Nat → Spans

private def marks (b : Rates) (x : Nat) : Spans := (b x).map fun e => (e.1,e.1)

private def prices (b : Rates) (x goal : Nat) : Bool :=
  (b x).all fun e =>
    let n := x*x + e.1*e.1
    (Nat.blt (80000006^2) n || Nat.beq e.2 0) &&
      (Nat.blt n (80015781^2) || Nat.ble goal e.2)

private def Listed (b : Rates) (x y : Nat) : Prop := ∃ a, (y,a) ∈ b x

private def pulled (col : Spans) (s t : List (Nat × Nat)) : Bool :=
  (s.map Prod.fst) == ((t.filter fun e => containsY col e.1).map Prod.fst)

private theorem take_back {f g : Rates} {x y : Nat} {s : Spans}
    (matchup : pulled s (f x) (g x) = true) (inside : Mem s (y : Int))
    (h : Listed g x y) : Listed f x y := by
  obtain ⟨b,m⟩ := h
  have kept : y ∈ (f x).map Prod.fst := by
    rw [beq_iff_eq.mp matchup]
    exact List.mem_map.mpr ⟨(y,b),List.mem_filter.mpr ⟨m,containsY_of_mem inside⟩,rfl⟩
  obtain ⟨⟨v,a⟩,mem,eq⟩ := List.mem_map.mp kept
  change v = y at eq
  exact ⟨a,eq ▸ mem⟩

def test (s t : Drawing) (f g : Rates) (x : Nat) (ds : List Nat) : Bool :=
  defend x ⟨marks g x,t x⟩ ds &&
    pulled (s x) (f x) (g x) &&
    prices f x 10332 && prices g x 9756 && agrees f x && agrees g x

structure Page (s t : Drawing) (f g : Rates) (x : Nat) : Prop where
  keep : ∀ y : Nat, Mem (t x) y → GPrime (x,y) → Listed g x y
  reuse : ∀ y : Nat, Mem (s x) y → Listed g x y → Listed f x y
  first : prices f x 10332 = true
  second : prices g x 9756 = true
  left : agrees f x = true
  right : agrees g x = true

variable {s t : Drawing} {f g : Rates} {x lo mid hi : Nat}

theorem fill (ds : List Nat) (ok : test s t f g x ds = true) : Page s t f g x := by
  simp only [test,Bool.and_eq_true] at ok
  obtain ⟨⟨⟨⟨⟨check,old⟩,first⟩,second⟩,left⟩,right⟩ := ok
  refine ⟨?_,fun _ => take_back old,first,second,left,right⟩
  intro y inside prime
  obtain ⟨i,mi,a,b⟩ := defend_sound check _ inside prime
  obtain ⟨⟨v,c⟩,mem,rfl⟩ := List.mem_map.mp mi
  dsimp only at a b
  have eq : v = y := by omega
  exact ⟨c,eq ▸ mem⟩

def Block (s t : Drawing) (f g : Rates) (lo hi : Nat) :=
  ∀ x, lo ≤ x → x < hi → Page s t f g x

theorem one (p : Page s t f g x) : Block s t f g x (x+1) := by
  intro u a b
  exact (show x = u by omega) ▸ p

theorem join (l : Block s t f g lo mid) (r : Block s t f g mid hi) :
    Block s t f g lo hi := by
  intro u a b
  by_cases cut : u < mid
  · exact l _ a cut
  · exact r _ (by omega) b

theorem empty (a : t x = []) (b : f x = []) (c : g x = []) : Page s t f g x := by
  constructor
  · simp [a,Mem]
  · simp [Listed,c]
  · simp [prices,b]
  · simp [prices,c]
  · simp [agrees,b]
  · simp [agrees,c]

/-! A route is allowed to use a point more than once. Each step is
    charged by looking at both ends on the same drawing. -/
structure Valid (tiles : List Tile) (b : Rates) (n : Nat) : Prop where
  complete : ∀ u ∈ tiles, ∀ x y : Nat, Grid.Halo 256 6 u.1 u.2 x y →
    GPrime (x,y) → Listed b x y
  boundary : ∀ x, prices b x n = true
  near : ∀ x, agrees b x = true

def At (b : Rates) (p : Point) (a : Nat) : Prop :=
  ∃ x y : Nat, p = ((x : Int), (y : Int)) ∧ (y,a) ∈ b x

variable {tiles : List Tile} {n m : Nat} {p q : Point} {xs : List Point} {l h : Int}

private theorem Valid.label (ok : Valid tiles f n) (hp : Ring (Oct GPrime) l h p)
    (atp : ∃ u ∈ tiles, Grid.Halo 256 6 u.1 u.2 p.1.toNat p.2.toNat) :
    ∃ a, At f p a := by
  obtain ⟨u,mem,h⟩ := atp
  have e : p = ((p.1.toNat : Int), (p.2.toNat : Int)) :=
    Prod.ext (Int.toNat_of_nonneg hp.1.2.1).symm
      (Int.toNat_of_nonneg (Int.le_trans hp.1.2.1 hp.1.2.2)).symm
  obtain ⟨a,price⟩ := ok.complete _ mem _ _ h (e ▸ hp.1.1)
  exact ⟨a,_,_,e,price⟩

private theorem Valid.walk (ok : Valid tiles f n)
    (path : Checked 36 l h p m xs q) (within : Covered tiles (p :: xs)) :
    ∃ a b, At f p a ∧ At f q b ∧ b ≤ a+m := by
  induction path with
  | stop hp =>
    obtain ⟨a,v⟩ := ok.label hp (within _ List.mem_cons_self)
    exact ⟨a,a,v,v,Nat.le_refl _⟩
  | @jump p u q m xs edge _ ih =>
    obtain ⟨a,first⟩ := ok.label edge.1 (within _ List.mem_cons_self)
    obtain ⟨b,c,next,last,le⟩ := ih (fun z h => within _ (List.mem_cons_of_mem _ h))
    refine ⟨a,c,first,last,?_⟩
    obtain ⟨x,y,rfl,pa⟩ := first
    obtain ⟨v,w,rfl,pb⟩ := next
    have h := adjacent (ok.near _) pb pa (by rw [distSq_symm]; exact edge.2.2.2)
    omega

private theorem Valid.ends (ok : Valid tiles f n) {a : Nat} (mark : At f p a) :
    (SqrtSumLE (normSq p) (r^2) 36 → a = 0) ∧
    (SqrtSumLE (R^2) (normSq p) 36 → n ≤ a) := by
  obtain ⟨x,y,rfl,mem⟩ := mark
  have h := List.all_eq_true.mp (ok.boundary x) (y,a) mem
  simp only [Bool.and_eq_true,Bool.or_eq_true,Nat.blt_eq,Nat.beq_eq,Nat.ble_eq] at h
  rw [Overgraph.inner36 (by decide),Overgraph.outer36 (by decide)]
  have norm : normSq (x,y) = ((x*x+y*y : Nat) : Int) := by
    simp [normSq,Int.pow_succ]
  rw [norm]
  change (((x*x+y*y : Nat) : Int) ≤ 6400000960000036 → a = 0) ∧
    (6402525209039961 ≤ ((x*x+y*y : Nat) : Int) → n ≤ a)
  omega

/-- Keep all of each halo. Give the impala every possible start
    through radius 80,000,006 and allow it to finish anywhere at or
    beyond radius 80,015,781. Even the radii bounding the walk
    itself can be chosen by the competitor. -/
def Lower (ts : List Tile) (goal : Nat) : Prop :=
  ∀ {l h : Int} {p q : Point} {m : Nat} {xs : List Point},
    Checked 36 l h p m xs q → Covered ts (p :: xs) →
    SqrtSumLE (normSq p) (r^2) 36 → SqrtSumLE (R^2) (normSq q) 36 → goal ≤ m

theorem Lower.cross (best : Lower tiles n) (m : Nat) (route : CrossingIn tiles m) : n ≤ m := by
  obtain ⟨_,_,_,steps,cover,first,last⟩ := route
  exact best steps cover first last

private theorem Valid.lower (ok : Valid tiles f n) : Lower tiles n := by
  intro _ _ _ _ _ _ steps cover first last
  obtain ⟨a,b,atA,atB,le⟩ := ok.walk steps cover
  have := (ok.ends atA).1 first
  have := (ok.ends atB).2 last
  omega

/-- At a position k on a walk of optimal length, the price k is on
    the page. We do not assume that a point has a unique entry. -/
private theorem Valid.rest (ok : Valid tiles f n) {i a : Nat} {z : Point}
    (path : Checked 36 l h p m xs q) (within : Covered tiles (p :: xs))
    (last : SqrtSumLE (R^2) (normSq q) 36)
    (stop : ((p :: xs).drop i).head? = some z)
    (current : At f p a) (tight : n = a+m) : At f z (a+i) := by
  induction i generalizing p m xs a with
  | zero =>
    have eq : p = z := Option.some.inj stop
    exact eq ▸ current
  | succ i ih =>
    cases path with
    | stop => simp at stop
    | @jump _ u _ m ys edge tail =>
      have cover : Covered tiles (u :: ys) := fun v hv => within v (List.mem_cons_of_mem _ hv)
      obtain ⟨b,c,next,cost,budget⟩ := ok.walk tail cover
      have lower := (ok.ends cost).2 last
      have upper : b ≤ a+1 := by
        obtain ⟨x,y,rfl,here⟩ := current
        obtain ⟨v,w,rfl,there⟩ := next
        exact adjacent (ok.near _) there here (by rw [distSq_symm]; exact edge.2.2.2)
      rw [show a+i.succ = b+i by omega]
      exact ih tail cover stop next (by omega)

/-- Every jump must spend its full allowance. Otherwise the remaining
    jumps cannot pay the required price at the finish. -/
theorem Valid.price_at (ok : Valid tiles f n) {i : Nat} {z : Point}
    (path : Checked 36 l h p n xs q) (within : Covered tiles (p :: xs))
    (first : SqrtSumLE (normSq p) (r^2) 36) (last : SqrtSumLE (R^2) (normSq q) 36)
    (stop : ((p :: xs).drop i).head? = some z) : At f z i := by
  obtain ⟨a,mark⟩ := ok.label path.first (within _ List.mem_cons_self)
  have zero := (ok.ends mark).1 first
  subst a
  simpa only [Nat.zero_add] using ok.rest path within last stop mark (Nat.zero_add n).symm

theorem validated (cover : admits s t = true) (all : ∀ x, Page s t f g x) :
    Valid archived f 10332 ∧ Valid (extra :: archived) g 9756 := by
  obtain ⟨a,b⟩ := covers cover
  constructor
  · refine ⟨?_,fun x => (all x).first,fun x => (all x).left⟩
    intro u mem x y halo prime
    have big := b u (List.mem_cons_of_mem _ mem)
    exact (all x).reuse y (fits_sound (a u mem) halo)
      ((all x).keep _ (fits_sound big halo) prime)
  · refine ⟨?_,fun x => (all x).second,fun x => (all x).right⟩
    intro u mem x y halo prime
    exact (all x).keep _ (fits_sound (b u mem) halo) prime

theorem both (cover : admits s t = true) (all : ∀ x, Page s t f g x) :
    Lower archived 10332 ∧ Lower (extra :: archived) 9756 :=
  let ⟨a,b⟩ := validated cover all
  ⟨a.lower,b.lower⟩

end TileOp.Distance.Paper
