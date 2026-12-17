import TileOp.WalkSplice
import TileOp.Overgraph

/-!
# How do we know a shorter walk would not fit? (Appendix D.4)

Give an integer to each possible landing. Start at zero, increase by
at most one per jump, and insist that every finish has at least the
claimed value. We can verify those local conditions without trusting
how the numbers were found.

A positive code is one more than the integer on a site. Zero means
"leave this site out". Inside a clipped halo we require a reason for
each omission. Some composite sites may keep a positive code.
-/

namespace TileOp.Distance
open Radial Walk Walk.Splice

abbrev r : Int := 80000000
abbrev R : Int := 80015787

/-- The first coordinate is separate. Every subsequent landing contributes
    one jump, even when the walk visits a prime for the second time. -/
def CrossingIn (tiles : List Tile) (n : Nat) : Prop :=
  ∃ p q xs, Checked 36 r R p n xs q ∧ Covered tiles (p :: xs) ∧
    SqrtSumLE (normSq p) (r^2) 36 ∧ SqrtSumLE (R^2) (normSq q) 36

def Minimum (tiles : List Tile) (goal : Nat) : Prop :=
  CrossingIn tiles goal ∧ ∀ n, CrossingIn tiles n → goal ≤ n

/-! ## Two ways to refuse a site -/

/-- A convenient product for finding a small common divisor.
    Its factorization has no role in the proof. -/
def trial : Nat := 2*3*5*7*13*17*29*37*41*53*61*73

/-- A proper divisor or a failed Fermat congruence. The congruence
    uses the exact repeated-squaring routine for natural numbers. -/
def composite (n : Nat) : Bool :=
  (decide (trial < n) && decide (Nat.gcd n trial ≠ 1)) ||
  (decide (2 < n ∧ n < 2^64) && decide (Lucas.residue 64 n 2 (n-1) ≠ 1))

theorem composite_sound {n : Nat} (ok : composite n = true) : ¬ IsPrime n := by
  intro hp
  simp only [composite, Bool.or_eq_true, Bool.and_eq_true, decide_eq_true_eq] at ok
  rcases ok with ⟨large,common⟩ | ⟨⟨large,bound⟩,failed⟩
  · have le := Nat.le_of_dvd (by decide : 0 < trial) (Nat.gcd_dvd_right n trial)
    exact common ((hp.2 _ (Nat.gcd_dvd_left n trial)).resolve_right (by omega))
  · have unit : ¬ n ∣ 2 := fun dvd => (Nat.not_le.mpr large) (Nat.le_of_dvd (by decide) dvd)
    exact failed (Overgraph.fermat_residue hp unit (by omega))

/-- The axis requires a different primality test. Here we simply
    disallow all omissions on either axis. -/
def omitted (p : Point) : Bool :=
  decide (p.1 ≠ 0 ∧ p.2 ≠ 0) && composite (normSq p).toNat

theorem omitted_sound {p : Point} (ok : omitted p = true) : ¬ GPrime p := by
  simp only [omitted, Bool.and_eq_true, decide_eq_true_eq] at ok
  obtain ⟨⟨x, y⟩, bad⟩ := ok
  rintro (prime | axis | axis)
  · exact composite_sound bad prime.2.2
  · exact x axis.1
  · exact y axis.1

/-! ## One test for all possible jumps, including those between tiles -/

def offsets : List Point :=
  ((List.range 13).flatMap fun (i : Nat) =>
    (List.range 13).map fun (j : Nat) => ((i : Int) - 6, (j : Int) - 6)).filter
    fun d => decide (normSq d ≤ 36)

theorem all_jumps {p q : Point} (near : distSq p q ≤ 36) :
    (q.1 - p.1, q.2 - p.2) ∈ offsets := by
  rw [distSq_symm] at near
  unfold distSq at near
  have x := abs_bound_of_sq_le (v := 6) (u := q.1 - p.1) (by decide)
    (by have := sq_nonneg (q.2 - p.2); omega)
  have y := abs_bound_of_sq_le (v := 6) (u := q.2 - p.2) (by decide)
    (by have := sq_nonneg (q.1 - p.1); omega)
  refine List.mem_filter.mpr ⟨?_, decide_eq_true near⟩
  apply List.mem_flatMap.mpr
  refine ⟨(q.1 - p.1 + 6).toNat, List.mem_range.mpr (by omega), ?_⟩
  apply List.mem_map.mpr
  exact ⟨(q.2 - p.2 + 6).toNat, List.mem_range.mpr (by omega), Prod.ext (by simp; omega)
    (by simp; omega)⟩

def clipped (p : Point) : Bool :=
  decide (0 ≤ p.1 ∧ p.1 ≤ p.2 ∧ r^2 ≤ normSq p ∧ normSq p ≤ R^2)

/-- Each lookup is global. We can inspect a neighbour even if it
    belongs to a different tile, or to no tile in the list. -/
def site (f : Point → Nat) (goal : Nat) (p : Point) : Bool :=
  if clipped p then
    let c := f p
    if c = 0 then omitted p
    else
      decide ((normSq p ≤ (r+6)^2 → c = 1) ∧ ((R-6)^2 ≤ normSq p → goal < c)) &&
      offsets.all fun d => decide (f (p.1 + d.1, p.2 + d.2) ≤ c + 1)
  else true

/-- A side of 256 has 257 lattice points. Add six on each side. -/
def tile (f : Point → Nat) (goal : Nat) (t : Tile) : Bool :=
  (List.range 269).all fun i => (List.range 269).all fun j =>
    site f goal ((t.1 : Int)*256 - 6 + i, (t.2 : Int)*256 - 6 + j)

def check (tiles : List Tile) (goal : Nat) (f : Point → Nat) : Bool :=
  tiles.all (tile f goal)

variable {p q : Point} {tiles : List Tile} {n goal : Nat} {xs : List Point} {f : Point → Nat}

/-- We can test a selected tile first when trying to refute a certificate. -/
theorem repeat_tile {t : Tile} (mem : t ∈ tiles) :
    check (t :: tiles) goal f = check tiles goal f := by
  apply Bool.eq_iff_iff.mpr
  simp only [check, List.all_cons, Bool.and_eq_true]
  exact ⟨fun h => h.2, fun h => ⟨List.all_eq_true.mp h _ mem, h⟩⟩

structure Conditions (f : Point → Nat) (goal : Nat) (p : Point) : Prop where
  kept : 0 < f p
  start : SqrtSumLE (normSq p) (r^2) 36 → f p = 1
  finish : SqrtSumLE (R^2) (normSq p) 36 → goal < f p
  slope : ∀ q : Point, distSq p q ≤ 36 → f q ≤ f p + 1

theorem site_sound (ok : site f goal p = true) (prime : Ring (Oct GPrime) r R p) :
    Conditions f goal p := by
  have clip : clipped p = true :=
    decide_eq_true ⟨prime.1.2.1, prime.1.2.2, prime.2⟩
  have present : f p ≠ 0 := by
    intro empty
    apply omitted_sound _ prime.1.1
    simpa only [site, clip, if_true, empty] using ok
  simp only [site, clip, if_true, if_neg present, Bool.and_eq_true, decide_eq_true_eq] at ok
  obtain ⟨⟨start,finish⟩,jumps⟩ := ok
  refine ⟨Nat.pos_of_ne_zero present, fun h => start ((Overgraph.inner36 (by decide)).mp h),
    fun h => finish ((Overgraph.outer36 (by decide)).mp h), ?_⟩
  intro q near
  have bound := of_decide_eq_true (List.all_eq_true.mp jumps _ (all_jumps near))
  simpa only [show p.1+(q.1-p.1)=q.1 by omega, show p.2+(q.2-p.2)=q.2 by omega] using bound

theorem checked_site (ok : check tiles goal f = true) (prime : Ring (Oct GPrime) r R p)
    (cover : ∃ t ∈ tiles, Grid.Halo 256 6 t.1 t.2 p.1.toNat p.2.toNat) :
    Conditions f goal p := by
  obtain ⟨t, member,halo⟩ := cover
  have x := prime.1.2.1
  have y := prime.1.2.2
  unfold Grid.Halo Grid.WideBand at halo
  let i := (p.1 + 6 - (t.1 : Int) * 256).toNat
  let j := (p.2 + 6 - (t.2 : Int) * 256).toNat
  have ix : i ∈ List.range 269 := List.mem_range.mpr (by unfold i; omega)
  have iy : j ∈ List.range 269 := List.mem_range.mpr (by unfold j; omega)
  have xy : (((t.1 : Int)*256 - 6 + i, (t.2 : Int)*256 - 6 + j) : Point) = p :=
    Prod.ext (by dsimp [i]; omega) (by dsimp [j]; omega)
  have square := List.all_eq_true.mp ok t member
  have h := List.all_eq_true.mp (List.all_eq_true.mp square i ix) j iy
  rw [xy] at h
  exact site_sound h prime

/-! ## The distance argument -/

theorem along (ok : check tiles goal f = true) (walk : Checked 36 r R p n xs q)
    (within : Covered tiles (p :: xs)) :
    Conditions f goal p ∧ Conditions f goal q ∧ f q ≤ f p + n := by
  induction walk with
  | stop prime =>
    have here := checked_site ok prime (within _ List.mem_cons_self)
    exact ⟨here, here, Nat.le_refl _⟩
  | @jump p u q n xs edge rest ih =>
    have here := checked_site ok edge.1 (within _ List.mem_cons_self)
    obtain ⟨_, last, upper⟩ := ih (fun z hz => within z (List.mem_cons_of_mem _ hz))
    have := here.slope _ edge.2.2.2
    exact ⟨here, last, by omega⟩

/-- For any proposed labels and any finite tile list, a successful check
    rules out every shorter crossing of the clipped union. The starts and
    finishes may vary. There is no hypothesis about a search algorithm. -/
theorem sound (ok : check tiles goal f = true) (walk : CrossingIn tiles n) : goal ≤ n := by
  obtain ⟨p, q, xs, route, covered, first, last⟩ := walk
  obtain ⟨a,b,le⟩ := along ok route covered
  have := a.start first
  have := b.finish last
  omega

/-- Any exhibited crossing invalidates every attempt to prove a strictly
    larger lower bound, independently of the numbers supplied. -/
theorem too_far (walk : CrossingIn tiles n) (large : n < goal) (f : Point → Nat) :
    check tiles goal f = false :=
  Bool.eq_false_iff.mpr fun ok => Nat.not_le.mpr large (sound ok walk)

theorem minimum (ok : check tiles goal f = true) (route : CrossingIn tiles goal) :
    Minimum tiles goal :=
  ⟨route, fun _ walk => sound ok walk⟩

/-- Any faster walk after adding a tile has to use at least one point
    outside all the old halos. Even its two endpoints may be different. -/
theorem outside_needed {t : Tile} (ok : check tiles goal f = true)
    (route : Checked 36 r R p n xs q) (within : Covered (t :: tiles) (p :: xs))
    (first : SqrtSumLE (normSq p) (r^2) 36) (last : SqrtSumLE (R^2) (normSq q) 36)
    (faster : n < goal) :
    ∃ z ∈ p :: xs, contains t z = true ∧ ∀ u ∈ tiles, contains u z = false := by
  apply Classical.byContradiction
  intro none
  apply Nat.not_le.mpr faster
  apply sound ok
  refine ⟨p,q,xs,route,?_,first,last⟩
  intro z hz
  obtain ⟨u, hu, halo⟩ := within z hz
  rcases List.mem_cons.mp hu with rfl | old
  · apply Classical.byContradiction
    intro no
    apply none
    refine ⟨z, hz, contains_iff.mpr halo, ?_⟩
    intro v hv
    apply Bool.eq_false_iff.mpr
    exact fun h => no ⟨v,hv,contains_iff.mp h⟩
  exact ⟨u,old,halo⟩

/-! ## What the labels tell us between two meetings -/

variable {x y : Point} {i j : Nat}

/-- If the two end labels differ by exactly the length of this walk,
    every single step must increase the label by one. -/
private theorem tight (ok : check tiles goal f = true) (walk : Checked 36 r R p n xs q)
    (within : Covered tiles (p :: xs)) (equal : f q = f p + n)
    (atX : ((p :: xs).drop i).head? = some x) : f x = f p + i := by
  induction walk generalizing i with
  | @stop p _ =>
    cases i with
    | zero =>
      have : p = x := Option.some.inj atX
      rw [this, Nat.add_zero]
    | succ => simp at atX
  | @jump p u q n xs edge rest ih =>
    cases i with
    | zero =>
      have : p = x := Option.some.inj atX
      rw [this, Nat.add_zero]
    | succ i =>
      have cov : Covered tiles (u :: xs) := fun z hz => within z (List.mem_cons_of_mem _ hz)
      have here := checked_site ok edge.1 (within _ List.mem_cons_self)
      have := here.slope _ edge.2.2.2
      have := (along ok rest cov).2.2
      have next := ih (i := i) cov (by omega) atX
      omega

/-- The first landing is indexed by zero. For a walk attaining the
    bound, the code of the point at jump i must therefore be i+1. -/
theorem code_at (ok : check tiles n f = true) (walk : Checked 36 r R p n xs q)
    (within : Covered tiles (p :: xs))
    (first : SqrtSumLE (normSq p) (r^2) 36) (last : SqrtSumLE (R^2) (normSq q) 36)
    (atX : ((p :: xs).drop i).head? = some x) : f x = i + 1 := by
  obtain ⟨a,b,le⟩ := along ok walk within
  have := a.start first
  have := b.finish last
  have := tight ok walk within (by omega) atX
  omega

def Between (tiles : List Tile) (x y : Point) (n : Nat) : Prop :=
  ∃ xs, Checked 36 r R x n xs y ∧ Covered tiles (x :: xs)

private theorem to_point (walk : Checked 36 r R p n xs q)
    (within : Covered tiles (p :: xs)) (atX : ((p :: xs).drop i).head? = some x) :
    Between tiles p x i := by
  induction walk generalizing i with
  | @stop p prime =>
    cases i with
    | zero =>
      have : p = x := Option.some.inj atX
      exact this ▸ (show Between tiles p p 0 from ⟨[],.stop prime,within⟩)
    | succ => simp at atX
  | @jump p u q n xs edge rest ih =>
    cases i with
    | zero =>
      have : p = x := Option.some.inj atX
      subst x
      refine ⟨[],.stop edge.1,?_⟩
      intro z hz
      obtain rfl := List.mem_singleton.mp hz
      exact within _ List.mem_cons_self
    | succ i =>
      obtain ⟨ys, w, cov⟩ := ih (i := i) (fun z h => within _ (List.mem_cons_of_mem _ h)) atX
      refine ⟨u :: ys, .jump edge w, ?_⟩
      intro z hz
      rcases List.mem_cons.mp hz with rfl | tail
      · exact within _ List.mem_cons_self
      · exact cov z tail

private theorem segment (walk : Checked 36 r R p n xs q)
    (within : Covered tiles (p :: xs)) (order : i ≤ j)
    (atX : ((p :: xs).drop i).head? = some x) (atY : ((p :: xs).drop j).head? = some y) :
    Between tiles x y (j-i) := by
  induction walk generalizing i j with
  | @stop p prime =>
    cases i with
    | zero =>
      have : p = x := Option.some.inj atX
      subst x
      exact to_point (.stop prime) within atY
    | succ => simp at atX
  | @jump p u q n xs edge rest ih =>
    cases i with
    | zero =>
      have : p = x := Option.some.inj atX
      subst x
      exact to_point (.jump edge rest) within atY
    | succ i =>
      cases j with
      | zero => omega
      | succ j =>
        rw [Nat.succ_sub_succ_eq_sub]
        exact ih (i := i) (j := j) (fun z h => within _ (List.mem_cons_of_mem _ h))
          (by omega) atX atY

def Shortest (tiles : List Tile) (x y : Point) (d : Nat) : Prop :=
  Between tiles x y d ∧ ∀ k, Between tiles x y k → d ≤ k

/-- Pick any two ordered stops along an optimal crossing. The same
    certificate shows that the intervening walk is shortest. -/
theorem shortest_segment (ok : check tiles n f = true) (walk : Checked 36 r R p n xs q)
    (within : Covered tiles (p :: xs))
    (first : SqrtSumLE (normSq p) (r^2) 36) (last : SqrtSumLE (R^2) (normSq q) 36)
    (order : i ≤ j) (atX : ((p :: xs).drop i).head? = some x)
    (atY : ((p :: xs).drop j).head? = some y) : Shortest tiles x y (j-i) := by
  refine ⟨segment walk within order atX atY, ?_⟩
  rintro k ⟨ys, other, covered⟩
  have := code_at ok walk within first last atX
  have := code_at ok walk within first last atY
  have := (along ok other covered).2.2
  omega

/-! ## The two walks of Appendix D.4 -/

abbrev extra : Tile := (26201, 311449)
abbrev start : Point := (6703874, 79718621)
abbrev finish : Point := (6707370, 79734161)

/-- Even the two extreme corners of the extra halo lie strictly between
    the collars. No primality test or distance computation enters here. -/
theorem extra_between
    (h : Grid.Halo 256 6 extra.1 extra.2 p.1.toNat p.2.toNat) :
    80012576^2 < normSq p ∧ normSq p < 80012866^2 := by
  unfold Grid.Halo Grid.WideBand extra at h
  have x : 6707450 ≤ p.1 ∧ p.1 ≤ 6707718 := by omega
  have y : 79730938 ≤ p.2 ∧ p.2 ≤ 79731206 := by omega
  unfold normSq
  exact ⟨Int.lt_of_lt_of_le (by decide)
      (Int.add_le_add (sq_mono (by decide) x.1) (sq_mono (by decide) y.1)),
    Int.lt_of_le_of_lt
      (Int.add_le_add (sq_mono (by omega) x.2) (sq_mono (by omega) y.2)) (by decide)⟩

/-- The set of available starts and the set of available finishes
    are both unchanged, even before we restrict to primes. -/
theorem same_collars
    (near : SqrtSumLE (normSq p) (r^2) 36 ∨ SqrtSumLE (R^2) (normSq p) 36) :
    Covered (extra :: tiles) [p] ↔ Covered tiles [p] := by
  rw [Overgraph.inner36 (by decide), Overgraph.outer36 (by decide)] at near
  unfold Covered
  simp only [List.mem_singleton, forall_eq]
  constructor
  · rintro ⟨t, mem, halo⟩
    rcases List.mem_cons.mp mem with rfl | old
    · have := extra_between halo
      have : (r + 6)^2 < 80012576^2 := by decide
      have : 80012866^2 < (R - 6)^2 := by decide
      omega
    exact ⟨t, old, halo⟩
  · rintro ⟨t, mem, halo⟩
    exact ⟨t, List.mem_cons_of_mem _ mem, halo⟩

/-- The closed halos used for the first walk, in grid order.
    The replay script compares this list with the indices recovered
    from the 190 visits in the saved chain. -/
def archived : List Tile :=
  [(26183, 311404), (26183, 311407), (26183, 311408), (26183, 311409), (26183, 311410),
   (26184, 311403), (26184, 311404), (26184, 311405), (26184, 311406), (26184, 311407),
   (26184, 311410), (26185, 311402), (26185, 311403), (26185, 311409), (26185, 311410),
   (26185, 311430), (26185, 311431), (26186, 311400), (26186, 311401), (26186, 311402),
   (26186, 311409), (26186, 311410), (26186, 311422), (26186, 311423), (26186, 311430),
   (26186, 311431), (26187, 311400), (26187, 311401), (26187, 311402), (26187, 311410),
   (26187, 311421), (26187, 311422), (26187, 311423), (26187, 311424), (26187, 311425),
   (26187, 311429), (26187, 311430), (26187, 311431), (26187, 311432), (26188, 311410),
   (26188, 311418), (26188, 311419), (26188, 311421), (26188, 311424), (26188, 311425),
   (26188, 311426), (26188, 311427), (26188, 311428), (26188, 311429), (26188, 311431),
   (26188, 311432), (26188, 311433), (26188, 311434), (26189, 311409), (26189, 311410),
   (26189, 311412), (26189, 311414), (26189, 311415), (26189, 311416), (26189, 311417),
   (26189, 311418), (26189, 311419), (26189, 311420), (26189, 311421), (26189, 311424),
   (26189, 311425), (26189, 311427), (26189, 311428), (26189, 311429), (26189, 311432),
   (26189, 311433), (26189, 311434), (26190, 311409), (26190, 311410), (26190, 311411),
   (26190, 311412), (26190, 311413), (26190, 311414), (26190, 311420), (26190, 311421),
   (26190, 311424), (26190, 311425), (26190, 311433), (26190, 311434), (26190, 311435),
   (26191, 311413), (26191, 311435), (26191, 311436), (26192, 311436), (26192, 311437),
   (26192, 311438), (26193, 311437), (26193, 311438), (26193, 311439), (26193, 311440),
   (26194, 311440), (26195, 311440), (26196, 311440), (26197, 311439), (26197, 311440),
   (26197, 311441), (26197, 311442), (26197, 311443), (26198, 311439), (26198, 311440),
   (26198, 311441), (26198, 311442), (26198, 311443), (26198, 311446), (26198, 311447),
   (26198, 311448), (26198, 311449), (26198, 311453), (26198, 311454), (26198, 311455),
   (26198, 311457), (26198, 311459), (26199, 311439), (26199, 311440), (26199, 311441),
   (26199, 311443), (26199, 311446), (26199, 311448), (26199, 311449), (26199, 311450),
   (26199, 311451), (26199, 311452), (26199, 311453), (26199, 311455), (26199, 311456),
   (26199, 311457), (26199, 311458), (26199, 311459), (26199, 311460), (26200, 311442),
   (26200, 311443), (26200, 311446), (26200, 311447), (26200, 311448), (26200, 311449),
   (26200, 311450), (26200, 311451), (26200, 311452), (26200, 311453), (26200, 311459),
   (26200, 311460), (26200, 311461), (26201, 311442), (26201, 311443), (26201, 311444),
   (26201, 311445), (26201, 311448), (26202, 311444), (26202, 311445), (26202, 311446),
   (26202, 311447), (26202, 311448)]

theorem tile_counts :
    archived.length = 157 ∧ archived.Nodup ∧
    (extra :: archived).length = 158 ∧ extra ∉ archived := by decide +kernel

/-- The control runs put the tile containing the intended error first. -/
theorem control_tiles :
    (26186,311400) ∈ archived ∧ (26201,311448) ∈ archived ∧ (26200,311461) ∈ archived :=
  by decide +kernel

/-- The first four arguments are supplied by `old_walk`, `route`,
    `old_covered` and `extra` of the generated splice proof.
    The last two are the checks performed by the distance program. -/
theorem both {old changed : List Point} {g : Point → Nat}
    (first : Checked 36 r R start 10332 old finish)
    (second : Checked 36 r R start 9756 changed finish)
    (inside : Covered tiles (start :: old))
    (added : OneMore tiles extra (start :: changed) 43)
    (one : check tiles 10332 f = true) (two : check (extra :: tiles) 9756 g = true) :
    Minimum tiles 10332 ∧ Minimum (extra :: tiles) 9756 :=
  ⟨minimum one ⟨start,finish,old,first,inside,by decide,by decide⟩,
   minimum two ⟨start,finish,changed,second,added.all,by decide,by decide⟩⟩

/-- X to Y needs exactly 753 jumps in the first union, and exactly 177
    in the second. There is no restriction on intermediate stops beyond
    the same jump, primality, annular and halo requirements. -/
theorem meetings {old changed : List Point} {g : Point → Nat}
    (exchange : Replacement 36 r R start x y finish 8154 753 177 1425 old changed)
    (inside : Covered tiles (start :: old))
    (added : OneMore tiles extra (start :: changed) 43)
    (one : check tiles 10332 f = true) (two : check (extra :: tiles) 9756 g = true) :
    Shortest tiles x y 753 ∧ Shortest (extra :: tiles) x y 177 :=
  ⟨shortest_segment one exchange.old inside (by decide) (by decide)
     (by decide : 8154 ≤ 8154 + 753) exchange.oldX exchange.oldY,
   shortest_segment two exchange.new added.all (by decide) (by decide)
     (by decide : 8154 ≤ 8154 + 177) exchange.newX exchange.newY⟩

end TileOp.Distance
