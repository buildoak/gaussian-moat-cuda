import TileOp.Overgraph
import TileOp.WalkSeparation
import TileOp.WalkDistinct

/-!
# A crossing in an isolated component

Both walks from the inner radius 66,869,528 start at the same prime.
To separate them from the origin it suffices to stop just that one
prime from reaching 1+i. There are two ways to do this.

* Bound its component in a rectangle containing every local prime,
  leaving six full columns or rows of clearance on the exposed sides.
* Give a set containing the starting prime and excluding 1+i. Check
  that no possible jump across the boundary joins two primes.

The replay in verification/island uses the second argument. Its premise
is `Outline.Checked` below. Decoding the intervals and running the full
check are separate from the proof of what a successful check means.
Neither argument assumes a bound on the farthest point reachable from
the origin.
-/

namespace TileOp.Island

open Radial

def seed : Point := (40589,66869520)

variable {p q : Point} {r R : Int} {n : Nat} {xs : List Point}

/-! ## The first point of both walks -/

private theorem p2 : IsPrime 2 :=
  Lucas.check_sound 2 1 [] (by decide +kernel)
private theorem p3 : IsPrime 3 :=
  Lucas.check_sound 3 2 [⟨2,p2⟩] (by decide +kernel)
private theorem p5 : IsPrime 5 :=
  Lucas.check_sound 5 2 [⟨2,p2⟩,⟨2,p2⟩] (by decide +kernel)
private theorem p7 : IsPrime 7 :=
  Lucas.check_sound 7 3 [⟨2,p2⟩,⟨3,p3⟩] (by decide +kernel)
private theorem p673 : IsPrime 673 :=
  Lucas.check_sound 673 5 [⟨2,p2⟩,⟨2,p2⟩,⟨2,p2⟩,⟨2,p2⟩,⟨2,p2⟩,⟨3,p3⟩,⟨7,p7⟩] (by decide +kernel)
private theorem p13 : IsPrime 13 :=
  Lucas.check_sound 13 2 [⟨2,p2⟩,⟨2,p2⟩,⟨3,p3⟩] (by decide +kernel)
private theorem p53 : IsPrime 53 :=
  Lucas.check_sound 53 2 [⟨2,p2⟩,⟨2,p2⟩,⟨13,p13⟩] (by decide +kernel)
private theorem p743 : IsPrime 743 :=
  Lucas.check_sound 743 5 [⟨2,p2⟩,⟨7,p7⟩,⟨53,p53⟩] (by decide +kernel)
private theorem p71 : IsPrime 71 :=
  Lucas.check_sound 71 7 [⟨2,p2⟩,⟨5,p5⟩,⟨7,p7⟩] (by decide +kernel)
private theorem p853 : IsPrime 853 :=
  Lucas.check_sound 853 2 [⟨2,p2⟩,⟨2,p2⟩,⟨3,p3⟩,⟨71,p71⟩] (by decide +kernel)
private theorem p44357 : IsPrime 44357 :=
  Lucas.check_sound 44357 2 [⟨2,p2⟩,⟨2,p2⟩,⟨13,p13⟩,⟨853,p853⟩] (by decide +kernel)
private theorem p221802299231 : IsPrime 221802299231 :=
  Lucas.check_sound 221802299231 7
    [⟨2,p2⟩,⟨5,p5⟩,⟨673,p673⟩,⟨743,p743⟩,⟨44357,p44357⟩] (by decide +kernel)
private theorem p12420928756937 : IsPrime 12420928756937 :=
  Lucas.check_sound 12420928756937 3
    [⟨2,p2⟩,⟨2,p2⟩,⟨2,p2⟩,⟨7,p7⟩,⟨221802299231,p221802299231⟩] (by decide +kernel)
private theorem p4471534352497321 : IsPrime 4471534352497321 :=
  Lucas.check_sound 4471534352497321 11
    [⟨2,p2⟩,⟨2,p2⟩,⟨2,p2⟩,⟨3,p3⟩,⟨3,p3⟩,⟨5,p5⟩,⟨12420928756937,p12420928756937⟩] (by decide +kernel)

theorem seed_prime : Oct GPrime seed :=
  ⟨.inl ⟨by decide,by decide,p4471534352497321⟩,by decide,by decide⟩

theorem seed_position :
    normSq seed = 4471534352497321 ∧
    normSq seed - 66869528^2 = 577554537 ∧
    (66869528+6)^2 - normSq seed = 224879835 ∧
    SqrtSumLE (normSq seed) (66869528^2) 36 := by decide

/-! ## A closed set of folded primes -/

structure Cut (C : Point → Prop) : Prop where
  inside : C seed
  outside : ¬ C (1,1)
  closed : ∀ p q, C p → Edge (Oct GPrime) 36 p q → C q

variable {C : Point → Prop}

theorem Cut.contains (cut : Cut C) (path : Reach (Edge (Oct GPrime) 36) seed p) : C p := by
  induction path with
  | refl => exact cut.inside
  | step _ jump ih => exact cut.closed _ _ ih jump

/-- A hypothetical path from 1+i folds to a path in the octant.
    Reverse it to contradict closure at the first exit from C. -/
theorem Cut.no_seed (cut : Cut C) : ¬ SeedReach GPrime 36 seed := by
  intro path
  have h := seed_fold path
  rw [show fold seed = seed by decide] at h
  exact cut.outside (cut.contains (h.symm (edge_symm _ _)))

theorem Cut.no_origin (cut : Cut C) : ¬ OriginReach GPrime 36 seed :=
  fun path => cut.no_seed ((origin_iff_seed (by decide) (by decide)).mp path)

/-- The same exclusion holds on the entire genuine component. -/
theorem Cut.separated (cut : Cut C) (path : Reach (Edge GPrime 36) seed p) :
    ¬ OriginReach GPrime 36 p ∧ ¬ SeedReach GPrime 36 p := by
  have prime : GPrime p := by
    cases path with
    | refl => exact seed_prime.1
    | step _ e => exact e.2.1
  have no : ¬ SeedReach GPrime 36 p := fun h =>
    cut.no_seed (Reach.trans h (path.symm (edge_symm _ _)))
  exact ⟨fun h => no ((origin_iff_seed (by decide) (prime_nonzero prime)).mp h),no⟩

theorem Cut.walk (cut : Cut C) (route : Walk.Checked 36 r R seed n xs q) :
    Walk.Detached 36 seed xs :=
  route.of_one_unreachable (by decide) List.mem_cons_self cut.no_seed

/-- All rotations and reflections of every listed site are excluded too. -/
theorem Cut.walk_orbit (cut : Cut C) (route : Walk.Checked 36 r R seed n xs q) :
    ∀ z ∈ seed :: xs, ∀ u, fold u = z → ¬ OriginReach GPrime 36 u ∧ ¬ SeedReach GPrime 36 u := by
  intro z hz u eq
  have prime : GPrime u := (gprime_fold u).mp (eq.symm ▸ (route.member hz).1.1)
  have no : ¬ SeedReach GPrime 36 u := by
    intro path
    have folded := seed_of_octant (seed_fold path)
    rw [eq] at folded
    exact (cut.walk route z hz).2 folded
  exact ⟨fun h => no ((origin_iff_seed (by decide) (prime_nonzero prime)).mp h),no⟩

/-! ## An alternative via a rectangle

Only the processed prefix is needed. Its last column is 107,871.
The seed component may touch x = 0. Folding removes the possibility
of a first step to a negative x coordinate.
-/

def Box (p : Point) : Prop :=
  0 ≤ p.1 ∧ p.1 ≤ 107871 ∧ 66760000 ≤ p.2 ∧ p.2 ≤ 67040000

def Retained (p : Point) := Box p ∧ Overgraph.Kept 66760000 p

def Component (p : Point) := Reach (Edge Retained 36) seed p

def Bounds (p : Point) : Prop :=
  p.1 ≤ 107864 ∧ 66845892 ≤ p.2 ∧ p.2 ≤ 66960014

/-- The only measurement premise here. It asks for three inequalities
    on the connected component in the finite enlarged graph. -/
def Extrema : Prop := ∀ p, Component p → Bounds p

theorem coverage (box : Box p) (prime : Oct GPrime p) : Retained p := by
  have lo := sq_mono (by decide : (0:Int) ≤ 66760000) box.2.2.1
  have high := sq_mono (Int.le_trans (by decide) box.2.2.1) box.2.2.2
  have x := sq_mono box.1 box.2.1
  have y := sq_nonneg p.1
  have ring : Ring (Oct GPrime) 66760000 70000000 p :=
    ⟨prime,by unfold normSq; omega,by unfold normSq; omega⟩
  exact ⟨box,(Overgraph.coverage (by decide) p ring).1⟩

theorem retained_seed : Retained seed := coverage (by unfold Box; decide) seed_prime

theorem listed (path : Component p) : Retained p := by
  cases path with
  | refl => exact retained_seed
  | step _ e => exact e.2.1

/-- These are distances to the last included row or column. Reaching
    an excluded coordinate would require one further unit. -/
theorem margins :
    (107871 : Int)-107864 = 7 ∧ (66845892 : Int)-66760000 = 85892 ∧
    (67040000 : Int)-66960014 = 79986 := by decide

theorem no_exit (bounds : Bounds p) (octant : 0 ≤ q.1)
    (jump : distSq p q ≤ 36) : Box q := by
  have := bounds_of_distSq (C := 6) (by decide) (by decide) jump
  unfold Box Bounds at *
  omega

theorem rectangle (report : Extrema) : Cut Component := by
  refine ⟨.refl,fun h => ?_,?_⟩
  · have lo := (report _ h).2.1
    contradiction
  · intro p q prior e
    have box := no_exit (report _ prior) e.2.1.2.1 e.2.2.2
    exact prior.step ⟨listed prior,coverage box e.2.1,e.2.2⟩

theorem no_seed (report : Extrema) : ¬ SeedReach GPrime 36 seed := (rectangle report).no_seed

theorem no_origin (report : Extrema) : ¬ OriginReach GPrime 36 seed := (rectangle report).no_origin

theorem walk (report : Extrema) (route : Walk.Checked 36 r R seed n xs q) :
    Walk.Detached 36 seed xs := (rectangle report).walk route

theorem walk_orbit (report : Extrema) (route : Walk.Checked 36 r R seed n xs q) :
    ∀ z ∈ seed :: xs, ∀ u, fold u = z → ¬ OriginReach GPrime 36 u ∧ ¬ SeedReach GPrime 36 u :=
  (rectangle report).walk_orbit route

theorem edge32768 (report : Extrema)
    (route : Walk.Checked 36 66869528 66902296 seed 42907 xs (836,66902291)) :
    Crosses GPrime 36 66869528 66902296 ∧ Walk.Detached 36 seed xs :=
  ⟨route.crossing seed_position.2.2.2 (by decide),walk report route⟩

theorem edge65536 (report : Extrema)
    (route : Walk.Checked 36 66869528 66935064 seed 62635 xs (4747,66935058)) :
    Crosses GPrime 36 66869528 66935064 ∧ Walk.Detached 36 seed xs :=
  ⟨route.crossing seed_position.2.2.2 (by decide),walk report route⟩

/-! ## The component is finite even before folding -/

private theorem folded_step (jump : Edge GPrime 36 p q) :
    Reach (Edge (Oct GPrime) 36) (fold p) (fold q) := by
  by_cases same : fold p = fold q
  · rw [same]
    exact .refl
  exact Reach.single ⟨⟨(gprime_fold _).mpr jump.1,fold_octant _⟩,
    ⟨(gprime_fold _).mpr jump.2.1,fold_octant _⟩,same,
    Int.le_trans (fold_nonexpansive _ _) jump.2.2.2⟩

theorem folded_path (path : Reach (Edge GPrime 36) seed p) :
    Reach (Edge (Oct GPrime) 36) seed (fold p) := by
  have folded := path.map fold (fun _ _ e => folded_step e)
  rwa [show fold seed = seed by decide] at folded

theorem folded_bounds (report : Extrema) (path : Reach (Edge GPrime 36) seed p) :
    Bounds (fold p) :=
  report _ ((rectangle report).contains (folded_path path))

private theorem finite_box {P : Point → Prop} {M : Int}
    (inside : ∀ p, P p → -M ≤ p.1 ∧ p.1 ≤ M ∧ -M ≤ p.2 ∧ p.2 ≤ M) :
    ∃ pts : List Point, ∀ p, p ∈ pts ↔ P p := by
  classical
  let coords := (List.range (2*M+1).toNat).map fun i : Nat => (i:Int)-M
  have mem (x : Int) (lo : -M ≤ x) (hi : x ≤ M) : x ∈ coords := by
    exact List.mem_map.mpr ⟨(x+M).toNat,List.mem_range.mpr (by omega),by omega⟩
  let square := coords.flatMap fun x => coords.map fun y => (x,y)
  refine ⟨square.filter fun p => decide (P p),fun p => ?_⟩
  rw [List.mem_filter,decide_eq_true_eq]
  refine ⟨And.right,fun h => ⟨?_,h⟩⟩
  obtain ⟨a,b,c,d⟩ := inside _ h
  exact List.mem_flatMap.mpr ⟨p.1,mem _ a b,List.mem_map.mpr ⟨p.2,mem _ c d,rfl⟩⟩

/-- The second coordinate after folding is the maximum absolute
    coordinate. Bounding it proves finiteness in the full plane. -/
theorem Cut.finite (cut : Cut C) (M : Int) (limit : ∀ p, C p → p.2 ≤ M) :
    ∃ pts : List Point, ∀ p, p ∈ pts ↔ Reach (Edge GPrime 36) seed p := by
  apply finite_box (M := M)
  intro p path
  have high := limit _ (cut.contains (folded_path path))
  rw [fold_formula] at high
  dsimp at high
  omega

/-- This list is an existence proof. It makes no assertion about the
    number of genuine primes among the scan's retained sites. -/
theorem finite_component (report : Extrema) :
    ∃ pts : List Point, ∀ p, p ∈ pts ↔ Reach (Edge GPrime 36) seed p :=
  (rectangle report).finite 66960014 fun _ h => (report _ h).2.2

/-! ## The published boundary certificate

Each column is a union of half-open integer intervals. It does not
matter how they were found. We do not assume a simple polygon, a
particular orientation, or even connectedness of the set they define.
-/

namespace Outline

abbrev Columns := Int → List (Int × Int)

def Inside (columns : Columns) (p : Point) : Prop :=
  ∃ i ∈ columns p.1, i.1 ≤ p.2 ∧ p.2 < i.2

def Supported (p : Point) : Prop :=
  0 ≤ p.1 ∧ p.1 ≤ 500000 ∧ 66000000 ≤ p.2 ∧ p.2 < 67500000

def Nearby (p : Point) : Prop :=
  0 ≤ p.1 ∧ p.1 ≤ 500006 ∧ 65999994 ≤ p.2 ∧ p.2 < 67500006

variable {columns : Columns}

/-- Testing all odd integers includes composite divisors. Each is
    harmless because it is strictly between 1 and the input. -/
def trial (n cap : Nat) : Bool :=
  (List.range (cap+1)).all fun d => decide (3 ≤ d → d%2 = 1 → ¬ d ∣ n)

theorem trial_iff (n cap : Nat) :
    trial n cap = true ↔ ∀ d, 3 ≤ d → d ≤ cap → d%2 = 1 → ¬ d ∣ n := by
  simp only [trial,List.all_eq_true,List.mem_range,decide_eq_true_eq]
  exact ⟨fun h d lo hi => h d (by omega) lo,fun h d hi lo => h d lo (by omega)⟩

private theorem trial_prime {n cap : Nat} (prime : IsPrime n) (lt : cap < n) :
    trial n cap = true := by
  apply (trial_iff _ _).mpr
  intro d lo hi _ h
  have := prime.2 d h
  omega

/-- Independent of the rectangle sieve. Trial division tests the axis
    coordinate itself. Everywhere else use parity, all odd divisors
    through 79 and one base-2 Fermat test. -/
def probe (p : Point) : Bool :=
  if p.1 = 0 then
    let y := p.2.toNat
    decide (y%4 = 3) && trial y (Grid.floorRoot y)
  else
    let n := (normSq p).toNat
    decide (n%2 ≠ 0) && trial n 79 && decide (Lucas.residue 64 n 2 (n-1) = 1)

theorem probe_domain (h : Nearby p) :
    79 < (normSq p).toNat ∧ (normSq p).toNat < 2^54 := by
  obtain ⟨x0,xhi,ylo,yhi⟩ := h
  have := sq_mono x0 xhi
  have := sq_mono (by decide : (0:Int) ≤ 65999994) ylo
  have := sq_mono (by omega : 0 ≤ p.2) (Int.le_of_lt yhi)
  have := sq_nonneg p.1
  unfold normSq
  omega

theorem probe_keeps (h : Nearby p) (prime : Oct GPrime p) : probe p = true := by
  obtain ⟨lo,hi⟩ := probe_domain h
  obtain ⟨_,_,ylo,_⟩ := h
  rcases prime.1 with ⟨off,_,pn⟩ | ⟨axis,pn,three⟩ | ⟨zero,_,_⟩
  · have unit : ¬ (normSq p).toNat ∣ 2 :=
      fun d => by have := Nat.le_of_dvd (by decide : 0 < 2) d; omega
    have odd : (normSq p).toNat % 2 ≠ 0 :=
      fun eq => by have := pn.2 2 (Nat.dvd_of_mod_eq_zero eq); omega
    have one := (Overgraph.fermat_test _ (by omega)).mpr (Overgraph.fermat pn unit)
    simp [probe,off,odd,trial_prime pn lo,one]
  · have eq : p.2.toNat = p.2.natAbs := by omega
    rw [← eq] at pn three
    have small : Grid.floorRoot p.2.toNat < p.2.toNat := by
      apply Nat.lt_of_not_ge
      intro large
      have := Grid.le_floorRoot.mp large
      have := Nat.mul_le_mul_right p.2.toNat pn.1
      omega
    simp [probe,axis,three,trial_prime pn small]
  · omega

/-- For a horizontal offset dx the vertical reach is exactly
    6, 5, 5, 5, 4, 3 or 0. Shrink a target interval by this amount
    at each end. A center in what remains cannot jump out of it. -/
def Safe (columns : Columns) (p : Point) (x : Int) : Prop :=
  let d : Int := Overgraph.vertical 36 (x-p.1).natAbs
  ∃ i ∈ columns x, i.1+d ≤ p.2 ∧ p.2 < i.2-d

/-- The union, over all thirteen offsets that stay at nonnegative x,
    of the inside sites missing from the shrunken target intervals. -/
def Band (columns : Columns) (p : Point) : Prop :=
  Inside columns p ∧ ∃ dx : Int, -6 ≤ dx ∧ dx ≤ 6 ∧ 0 ≤ p.1+dx ∧
    ¬ Safe columns p (p.1+dx)

theorem in_band (src : Inside columns p) (dst : ¬ Inside columns q)
    (x0 : 0 ≤ q.1) (jump : distSq p q ≤ 36) : Band columns p := by
  have ht := (Overgraph.jump_iff (k := 36) (.inl rfl) q p).mp (by
    rw [distSq_symm]
    exact jump)
  refine ⟨src,q.1-p.1,by omega,by omega,by omega,?_⟩
  rw [show p.1+(q.1-p.1) = q.1 by omega]
  rintro ⟨i,mem,lo,hi⟩
  exact dst ⟨i,mem,by omega,by omega⟩

/-- Target interval subtraction for a single source interval [y,stop).
    The caller can skip any expired intervals. Empty runs emit no sites.
    The visited flag in the checker only suppresses repeated tests. -/
def runs (d y stop : Int) : List (Int × Int) → List (Int × Int)
  | [] => [(y,stop)]
  | (lo,hi) :: rest =>
    let a := lo+d
    let b := hi-d
    if b ≤ y then runs d y stop rest
    else if stop ≤ a then [(y,stop)]
    else if b ≤ a then runs d y stop rest
    else (y,a) :: runs d (max y b) stop rest

/-- Every source ordinate outside all shrunken target intervals is
    visited. Extra visits are harmless. No ordering hypothesis is
    needed for this direction. -/
theorem runs_cover {d y stop z : Int} {target : List (Int × Int)}
    (lo : y ≤ z) (hi : z < stop)
    (hole : ¬ ∃ i ∈ target, i.1+d ≤ z ∧ z < i.2-d) :
    ∃ j ∈ runs d y stop target, j.1 ≤ z ∧ z < j.2 := by
  induction target generalizing y with
  | nil => exact ⟨(y,stop),List.mem_cons_self,lo,hi⟩
  | cons i rest ih =>
    obtain ⟨a,b⟩ := i
    have tail : ¬ ∃ i ∈ rest, i.1+d ≤ z ∧ z < i.2-d := by
      rintro ⟨i,mem,small,large⟩
      exact hole ⟨i,List.mem_cons_of_mem _ mem,small,large⟩
    rw [runs]
    split
    · exact ih lo tail
    split
    · exact ⟨(y,stop),List.mem_cons_self,lo,hi⟩
    split
    · exact ih lo tail
    by_cases first : z < a+d
    · exact ⟨(y,a+d),List.mem_cons_self,lo,first⟩
    have next : b-d ≤ z := by
      apply Int.le_of_not_gt
      intro hit
      exact hole ⟨(a,b),List.mem_cons_self,Int.le_of_not_gt first,hit⟩
    obtain ⟨j,mem,h⟩ := ih (Int.max_le.mpr ⟨lo,next⟩) tail
    exact ⟨j,List.mem_cons_of_mem _ mem,h⟩

def Visits (columns : Columns) (tested : Point → Prop) : Prop :=
  ∀ x dx : Int, 0 ≤ x → -6 ≤ dx → dx ≤ 6 → 0 ≤ x+dx →
    ∀ i ∈ columns x,
    ∀ j ∈ runs (Overgraph.vertical 36 dx.natAbs) i.1 i.2 (columns (x+dx)),
    ∀ y : Int, j.1 ≤ y → y < j.2 → tested (x,y)

theorem visits_band {tested : Point → Prop} (visits : Visits columns tested)
    (x0 : 0 ≤ p.1) (atRisk : Band columns p) : tested p := by
  obtain ⟨⟨i,mem,lo,hi⟩,dx,left,right,valid,out⟩ := atRisk
  unfold Safe at out
  rw [show p.1+dx-p.1 = dx by omega] at out
  obtain ⟨j,there,a,b⟩ := runs_cover lo hi out
  exact visits _ _ x0 left right valid i mem j there p.2 a b

def offsets := (Boundary.moves 6 36).filter fun v => decide (v ≠ (0,0))

theorem offset_list :
    offsets.length = 112 ∧ offsets.Nodup ∧
    ∀ v, v ∈ offsets ↔ normSq v ≤ 36 ∧ v ≠ (0,0) := by
  refine ⟨by decide +kernel,List.Pairwise.filter _ (Boundary.moves_nodup _ _),?_⟩
  intro v
  rw [offsets,List.mem_filter,decide_eq_true_eq,Boundary.mem_moves_iff (by decide)]

theorem displacement (ne : p ≠ q) (jump : distSq p q ≤ 36) :
    ∃ v ∈ offsets, Boundary.move p v = q := by
  let v := (q.1-p.1,q.2-p.2)
  have eq : Boundary.move p v = q := by
    apply Prod.ext <;> simp [Boundary.move,v] <;> omega
  have nz : v ≠ (0,0) := by
    intro zero
    rw [zero] at eq
    exact ne (by simpa [Boundary.move] using eq)
  rw [distSq_symm] at jump
  exact ⟨v,(offset_list.2.2 v).mpr ⟨jump,nz⟩,eq⟩

/-- These are the obligations for a decoded list of intervals. A full
    pass examines only the interior band and jumps from its survivors.
    No test is required at a negative first coordinate. -/
structure Checked (columns : Columns) : Prop where
  start : Inside columns seed
  support : ∀ p, Inside columns p → Supported p
  clear : ∀ p, Band columns p → probe p = true → ∀ v ∈ offsets,
    let q := Boundary.move p v
    0 ≤ q.1 → ¬ Inside columns q → probe q = false

/-- A checker that makes all the interval passes can use the set of
    distinct sites it actually tested, even when bands overlap. -/
theorem checked_of_visits {tested : Point → Prop} (start : Inside columns seed)
    (support : ∀ p, Inside columns p → Supported p)
    (visits : Visits columns tested)
    (clear : ∀ p, tested p → probe p = true → ∀ v ∈ offsets,
      let q := Boundary.move p v
      0 ≤ q.1 → ¬ Inside columns q → probe q = false) : Checked columns :=
  ⟨start,support,fun p h => clear p (visits_band visits (support _ h.1).1 h)⟩

theorem cut (checked : Checked columns) : Cut (Inside columns) := by
  refine ⟨checked.start,fun h => ?_,?_⟩
  · have lo := (checked.support _ h).2.2.1
    contradiction
  · intro p q inside edge
    apply Classical.byContradiction
    intro outside
    have x0 := edge.2.1.2.1
    have band := in_band inside outside x0 edge.2.2.2
    have src := checked.support p inside
    have := bounds_of_distSq (C := 6) (by decide) (by decide) edge.2.2.2
    have near : Nearby p ∧ Nearby q := by unfold Supported Nearby at *; omega
    obtain ⟨v,hv,rfl⟩ := displacement edge.2.2.1 edge.2.2.2
    have no := checked.clear p band (probe_keeps near.1 edge.1) v hv x0 outside
    exact Bool.false_ne_true (no.symm.trans (probe_keeps near.2 edge.2.1))

/-- The boundary check alone also proves finiteness of the full component. -/
theorem finite_component (checked : Checked columns) :
    ∃ pts : List Point, ∀ p, p ∈ pts ↔ Reach (Edge GPrime 36) seed p :=
  (cut checked).finite 67500000 fun _ h => Int.le_of_lt (checked.support _ h).2.2.2

end Outline

/-! ## A lower bound from the branch to the axis

The wider crossing visits (310,66903267). A further 91 jumps reach
the imaginary axis. Reflection in that axis fixes the landing point,
so it supplies a path into the reflected copy of the entire walk.
Only that axis point is counted once. This lower bound uses no cut.
-/

def mirror (p : Point) : Point := (-p.1,p.2)

theorem mirror_twice (p : Point) : mirror (mirror p) = p := by simp [mirror]

theorem mirror_prime (h : GPrime p) : GPrime (mirror p) := by
  apply (gprime_fold _).mp
  rw [show fold (mirror p) = fold p by simp [fold_formula,mirror]]
  exact (gprime_fold p).mpr h

theorem mirror_path (path : Reach (Edge GPrime 36) p q) :
    Reach (Edge GPrime 36) (mirror p) (mirror q) := by
  apply path.map
  intro a b e
  have ne : mirror a ≠ mirror b := fun eq =>
    e.2.2.1 (by simpa [mirror_twice] using congrArg mirror eq)
  have ds : distSq (mirror a) (mirror b) = distSq a b := by
    unfold distSq mirror
    dsimp
    grind
  exact Reach.single ⟨mirror_prime e.1,mirror_prime e.2.1,ne,ds.symm ▸ e.2.2.2⟩

private theorem last_mem (route : Walk.Checked 36 r R p n xs q) : q ∈ p :: xs := by
  induction route with
  | stop => exact List.mem_cons_self
  | jump _ _ ih => exact List.mem_cons_of_mem _ ih

private theorem mirror_unique (unique : xs.Nodup) : (xs.map mirror).Nodup := by
  unfold List.Nodup
  rw [List.pairwise_map]
  apply List.Pairwise.imp _ unique
  intro a b ne eq
  exact ne (by simpa [mirror_twice] using congrArg mirror eq)

/-- If a simple list of nonnegative-x sites in this component has just
    one point on the axis, it yields 2n−1 distinct sites in the full plane. -/
theorem double {axis : Point} (fixed : axis.1 = 0) (mem : axis ∈ xs)
    (unique : xs.Nodup) (only : ∀ z ∈ xs, z.1 = 0 → z = axis)
    (sites : ∀ z ∈ xs, Oct GPrime z ∧ Reach (Edge GPrime 36) seed z) :
    ∃ pts : List Point, pts.length = 2*xs.length-1 ∧ pts.Nodup ∧
      ∀ z ∈ pts, GPrime z ∧ Reach (Edge GPrime 36) seed z := by
  have onAxis : mirror axis = axis := Prod.ext (by simp [mirror,fixed]) rfl
  have first := (sites _ mem).2
  refine ⟨xs ++ (xs.erase axis).map mirror,?_,?_,?_⟩
  · have := List.length_pos_of_mem mem
    rw [List.length_append,List.length_map,List.length_erase_of_mem mem]
    omega
  · refine List.nodup_append.mpr ⟨unique,mirror_unique (unique.erase axis),?_⟩
    intro a ha b hb eq
    obtain ⟨z,hz,rfl⟩ := List.mem_map.mp hb
    have old := List.mem_of_mem_erase hz
    have positive := (sites z old).1.2.1
    have negative := (sites a ha).1.2.1
    rw [eq] at negative
    change 0 ≤ -z.1 at negative
    exact unique.not_mem_erase ((only z old (by omega)) ▸ hz)
  · intro z member
    rcases List.mem_append.mp member with original | copy
    · exact ⟨(sites z original).1.1,(sites z original).2⟩
    obtain ⟨u,hu,rfl⟩ := List.mem_map.mp copy
    obtain ⟨prime,reached⟩ := sites u (List.mem_of_mem_erase hu)
    have back := mirror_path ((first.symm (edge_symm _ _)).trans reached)
    rw [onAxis] at back
    exact ⟨mirror_prime prime.1,first.trans back⟩

variable {ys : List Point}

theorem reflection_count
    (route : Walk.Checked 36 66869528 66935064 seed 62635 xs (4747,66935058))
    (branch : Walk.Checked 36 66869528 66935064 (310,66903267) 91 ys (0,66903163))
    (junction : (310,66903267) ∈ seed :: xs)
    (unique : ((seed :: xs) ++ ys).Nodup)
    (only : ∀ z ∈ (seed :: xs) ++ ys, z.1 = 0 → z = (0,66903163)) :
    ∃ sites : List Point, sites.length = 125453 ∧ sites.Nodup ∧
      ∀ z ∈ sites, GPrime z ∧ Reach (Edge GPrime 36) seed z := by
  have axis : (0,66903163) ∈ (seed :: xs) ++ ys := by
    have h := List.mem_cons.mp (last_mem branch)
    exact List.mem_append.mpr (.inr (h.resolve_left (by decide)))
  have all : ∀ z ∈ (seed :: xs) ++ ys, Oct GPrime z ∧ Reach (Edge GPrime 36) seed z := by
    intro z hz
    rcases List.mem_append.mp hz with main | spur
    · exact ⟨(route.member main).1,route.connected main⟩
    have member := List.mem_cons_of_mem (310,66903267) spur
    exact ⟨(branch.member member).1,(route.connected junction).trans (branch.connected member)⟩
  have result := double (by decide) axis unique only all
  rw [List.length_append,List.length_cons,route.count,branch.count] at result
  exact result

private theorem covering (unique : xs.Nodup) (sub : xs ⊆ ys) : xs.length ≤ ys.length := by
  induction xs generalizing ys with
  | nil => exact Nat.zero_le _
  | cons p rest ih =>
    have hp := sub List.mem_cons_self
    obtain ⟨first,later⟩ := List.nodup_cons.mp unique
    have h : rest ⊆ ys.erase p := by
      intro z hz
      have ne : z ≠ p := fun eq => first (eq ▸ hz)
      exact (List.mem_erase_of_ne ne).mpr (sub (List.mem_cons_of_mem p hz))
    have length := ih later h
    rw [List.length_erase_of_mem hp] at length
    have := List.length_pos_of_mem hp
    rw [List.length_cons]
    omega

theorem reflection_lower
    (route : Walk.Checked 36 66869528 66935064 seed 62635 xs (4747,66935058))
    (branch : Walk.Checked 36 66869528 66935064 (310,66903267) 91 ys (0,66903163))
    (junction : (310,66903267) ∈ seed :: xs)
    (unique : ((seed :: xs) ++ ys).Nodup)
    (only : ∀ z ∈ (seed :: xs) ++ ys, z.1 = 0 → z = (0,66903163))
    {all : List Point} (covers : ∀ z, Reach (Edge GPrime 36) seed z → z ∈ all) :
    125453 ≤ all.length := by
  obtain ⟨pts,count,different,primes⟩ := reflection_count route branch junction unique only
  rw [← count]
  exact covering different fun z hz => covers z (primes z hz).2

end TileOp.Island
