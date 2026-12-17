import TileOp.Retirement
import TileOp.Source34

/-!
# Reading a component census in columns

Use the 256-byte reports for connections and starting marks. A key is
a tile and a one-based label. A portless group can carry a mark. It has
no bridge to any other key, so it retires in its own column.

The companion table supplies a count and a maximum per key. The final
theorems assume accepted mathematical packets and faithful local weights.
They do not assume a global choice of contributing rows, their sum, an
independent negative result or a route to the candidate endpoint.
-/

namespace TileOp.Streaming

open Radial Local Source32.Census Retirement

variable (a : Annulus) (w : a.Tile → Packet.Wire)

/-! ## The inputs to one column -/

def matched (x y : Key a) : Prop :=
  Packet.join Grid.Opposite Annulus.face w x.1 x.2 y.1 y.2

def source (x : Key a) : Prop :=
  0 < x.2 ∧ x.2 ≤ 128 ∧ Packet.bit (w x.1) 196 (x.2 - 1) = true

/-- Include portless labels and keep a right port only when there is
    a tile at the same row in the next column. A matching port on
    that tile is unnecessary. Unused indices have no mark or edge. -/
def schedule : Frontier.Schedule (matched a w) where
  col x := x.1.col
  right x := (∃ t : a.Tile, x.1.col + 1 = t.col ∧ x.1.row = t.row) ∧
    Packet.touches Annulus.face (w x.1) (fun f => f = Grid.Face.right) x.2
  symm := by
    rintro x y ⟨f,g,k,opp,hx,hy⟩
    exact ⟨g,f,k,Grid.opposite_symm opp,hy,hx⟩
  adjacent := by
    rintro x y ⟨f,g,k,opp,hx,_⟩ lt
    obtain ⟨next,side⟩ := Grid.opposite_adjacent opp lt
    refine ⟨next,⟨y.1,next,?_⟩,f,k,side,hx⟩
    rw [side] at opp
    cases g <;> simp [Grid.Opposite] at opp
    exact opp.2

theorem endCol (x : Key a) : (schedule a w).col x < a.columns :=
  Grid.Job.col_lt a.radii a.side x.1

theorem finished (x : Key a) : ¬ Frontier.live (schedule a w) a.columns x := by
  rintro ⟨atEnd,⟨t,next,_⟩,_⟩
  exact Nat.ne_of_lt (Grid.Job.col_lt a.radii a.side t) (next.symm.trans atEnd)

/-- A source label can have a weight and no port at all. -/
theorem portless (x : Key a) (seed : source a w x)
    (none : ¬ Packet.occurs Annulus.face (w x.1) x.2) :
    via (schedule a w) (source a w) x.1.col
      (closes (schedule a w) (source a w) x.1.col) x := by
  apply isolated (s := schedule a w) seed
  · rintro _ ⟨f,_,k,_,here,_⟩
    exact none ⟨f,k,here⟩
  · rintro ⟨_,f,k,_,here⟩
    exact none ⟨f,k,here⟩

/-- The emitted bytes match the mathematical packets and every status
    is clean, including the bounds on the 192 slots and 128 labels. -/
structure ReportsOK (A : a.Reports) : Prop where
  copy : ∃ prior, w = A.emit a.inner a.outer a.valid Annulus.face prior
  clean : ∀ t, Packet.accepted (w t)

/-- A companion row measures owned points in a single local group.
    There is a row for every slot, including the empty ones. -/
structure Table (A : a.Reports) (rows : List (Item a)) : Prop where
  distinct : (rows.map Item.key).Nodup
  slots : ∀ t j, j < 128 → (t,j+1) ∈ rows.map Item.key
  localCounts : ∀ row ∈ rows, Measures (Contains a A row.key) row.value

variable {a w} {A : a.Reports} {rows : List (Item a)} {prior : a.Tile → Prop}

theorem readback (hr : a.K ≤ (a.r : Int) ^ 2) (copy : w = a.packets A prior)
    (clean : ∀ t, Packet.accepted (w t)) : ReportsOK a w A := by
  refine ⟨⟨prior,copy.trans ?_⟩,clean⟩
  exact a.emit_congr A prior (fun _ hp => (inner_iff_test hp a.jump hr).symm)
    (fun _ hp => (outer_iff_test hp a.jump hr).symm)

theorem read_words (hr : a.K ≤ (a.r : Int) ^ 2)
    (fits : Sieve.Supported a.R a.S a.C) (hk : a.K ≤ 40)
    (copy : w = A.emit a.wordInner a.wordOuter a.valid Annulus.face prior)
    (clean : ∀ t, Packet.accepted (w t)) : ReportsOK a w A :=
  readback hr (copy.trans (a.word_packets A prior fits hk)) clean

theorem capacity (ok : ReportsOK a w A) (t : a.Tile) :
    (A.rootMask a.inner a.outer t).count true ≤ 128 := by
  obtain ⟨⟨prior,rfl⟩,clean⟩ := ok
  exact ((A.accepted_iff a.inner a.outer a.valid Annulus.face prior t).mp (clean t)).2.2

private theorem slot (ok : ReportsOK a w A) (t : a.Tile) (f : Grid.Face) (k l : Nat) :
    Packet.slot Annulus.face (w t) f k l ↔
      (A.densify a.inner a.outer a.valid).row t f k l := by
  obtain ⟨⟨prior,rfl⟩,clean⟩ := ok
  exact A.emit_slot_at a.inner a.outer a.valid Annulus.face prior rfl
    Annulus.all_faces t (clean t) f k l

/-- Read the inner mark for every key. An index zero must never
    masquerade as the first label, since natural subtraction saturates. -/
theorem seed_iff (ok : ReportsOK a w A) (x : Key a) :
    source a w x ↔ 0 < x.2 ∧ A.markBit a.inner a.outer a.inner x.1 (x.2-1) = true := by
  have bound := capacity ok x.1
  obtain ⟨⟨prior,rfl⟩,clean⟩ := ok
  unfold source
  by_cases usable : x.2 ≤ 128
  · rw [A.emit_valid a.inner a.outer a.valid Annulus.face prior x.1 (clean x.1),
      Packet.inner_at _ (show x.2 - 1 < 128 by omega),and_iff_right usable]
    rfl
  · rw [A.markBit_unused a.inner a.outer a.inner x.1 _ (by omega)]
    simp [usable]

noncomputable def key (A : a.Reports) (p : a.graph.Port) : Key a :=
  (p.tile,(A.densify a.inner a.outer a.valid).name p)

private theorem bridge (ok : ReportsOK a w A) {x y : Key a} :
    matched a w x y ↔ ∃ p q : a.graph.Port, key A p = x ∧ key A q = y ∧
      Grid.Opposite p.tile p.face q.tile q.face ∧ A.slot p = A.slot q := by
  simp only [matched,Packet.join,slot ok]
  constructor
  · rintro ⟨f,g,k,opp,⟨p,pt,pf,rfl,pn⟩,⟨q,qt,qf,eq,qn⟩⟩
    refine ⟨p,q,Prod.ext pt pn,Prod.ext qt qn,?_,eq.symm⟩
    rwa [pt,pf,qt,qf]
  · rintro ⟨p,q,rfl,rfl,opp,eq⟩
    exact ⟨p.face,q.face,A.slot p,opp,
      ⟨p,rfl,rfl,rfl,rfl⟩,⟨q,rfl,rfl,eq.symm,rfl⟩⟩

private theorem connected {p q : a.graph.Port} (h : key A p = key A q) :
    Reach (A.densify a.inner a.outer a.valid).link p q := by
  let wire := A.densify a.inner a.outer a.valid
  by_cases same : wire.address p = wire.address q
  · rw [wire.address_inj same]
    exact .refl
  · exact Reach.single (.inl ⟨same,congrArg Prod.fst h,congrArg Prod.snd h⟩)

private theorem extend (ok : ReportsOK a w A) {x y : Key a} (step : matched a w x y)
    (fromX : Selected a A x) : Selected a A y := by
  let wire := A.densify a.inner a.outer a.valid
  obtain ⟨p,q,rfl,rfl,opp,eq⟩ := (bridge ok).mp step
  have enter : Reach wire.link q p := Reach.single (.inr ⟨Grid.opposite_symm opp,eq.symm⟩)
  refine ⟨(A.label_bounds a.inner a.outer a.valid q).1,.inr ?_⟩
  rcases fromX.2 with bit | ⟨u,v,t,l,path,flag⟩
  · exact ⟨q,p,rfl,rfl,enter,(A.markBit_port a.inner a.outer a.valid a.inner p).mp bit⟩
  · have same : key A p = key A u := Prod.ext t.symm l.symm
    exact ⟨q,v,rfl,rfl,(enter.trans (connected same)).trans path,flag⟩

/-- A group is reached in the packed column graph exactly when it is
    selected in the mathematical census. No separation between the
    particular group and the inner mark is required. -/
theorem selected (ok : ReportsOK a w A) (x : Key a) :
    Frontier.marked (matched a w) (source a w) x ↔ Selected a A x := by
  constructor
  · rintro ⟨y,seed,path⟩
    induction path with
    | refl =>
      obtain ⟨pos,bit⟩ := (seed_iff ok _).mp seed
      exact ⟨pos,.inl bit⟩
    | step _ e ih => exact extend ok e ih
  · rintro ⟨pos,bit | ⟨p,q,t,l,path,flag⟩⟩
    · exact ⟨x,(seed_iff ok _).mpr ⟨pos,bit⟩,.refl⟩
    · have mark : source a w (key A q) :=
        (seed_iff ok _).mpr ⟨(A.label_bounds a.inner a.outer a.valid q).1,
          (A.markBit_port a.inner a.outer a.valid a.inner q).mpr flag⟩
      have h : Reach (matched a w) (key A p) (key A q) := by
        apply path.map (key A)
        rintro u v (⟨_,tile,name⟩ | ⟨opp,eq⟩)
        · rw [show key A u = key A v from Prod.ext tile name]
          exact .refl
        · exact Reach.single ((bridge ok).mpr ⟨u,v,rfl,rfl,opp,eq⟩)
      refine ⟨key A q,mark,?_⟩
      rw [← show key A p = x from Prod.ext t l]
      exact h.symm (schedule a w).symm

/-! ## What leaves the last column? -/

def pays (w : a.Tile → Packet.Wire) (i : Nat) (x : Key a) : Prop :=
  via (schedule a w) (source a w) i (closes (schedule a w) (source a w) i) x

/-- Every selected key retires in exactly one column. No other key
    contributes, even if it occurs at several face slots. -/
theorem selected_once (ok : ReportsOK a w A) (x : Key a) :
    Selected a A x ↔ ∃ i, i < a.columns ∧ pays (a := a) w i x ∧
      ∀ j, pays (a := a) w j x → j = i := by
  rw [← selected ok,← terminal (endCol a w) (finished a w),paid_iff]
  exact ⟨fun ⟨i,lt,p⟩ => ⟨i,lt,p,fun _ q => once q p⟩,
    fun ⟨i,lt,p,_⟩ => ⟨i,lt,p⟩⟩

def credited (a : Annulus) (w : a.Tile → Packet.Wire) (A : a.Reports)
    (rows : List (Item a)) (i : Nat) (p : Point) : Prop :=
  ∃ k ∈ rows.map Item.key, Contains a A k p ∧ pays (a := a) w i k

theorem point_unique {i j : Nat} {p : Point}
    (hi : credited a w A rows i p) (hj : credited a w A rows j p) : i = j := by
  obtain ⟨_,_,here,pay⟩ := hi
  obtain ⟨_,_,there,again⟩ := hj
  rw [disjoint a A there here] at again
  exact once pay again

/-- Once at the level of a single prime. Its halo occurrences may
    straddle several tiles. The owned row is the only one that counts. -/
theorem point_once (ok : ReportsOK a w A) (table : Table a A rows) (p : Point) :
    Overgraph.Arrived (Oct GPrime) a.K a.r a.R p ↔
      ∃ i, i < a.columns ∧ credited a w A rows i p ∧
        ∀ j, credited a w A rows j p → j = i := by
  constructor
  · intro path
    obtain ⟨t,own⟩ := owner_exists a path.1
    obtain ⟨pos,bound⟩ := index_bounds a A own (capacity ok t) path
    have mem := table.slots t _ bound
    rw [Nat.sub_add_cancel pos] at mem
    have here : Contains a A (t,label a A t p) p := ⟨path.1,own,rfl⟩
    obtain ⟨i,lt,pay,_⟩ := (selected_once ok _).mp ((selected_iff a A path.1 own).mpr path)
    have hi : credited a w A rows i p := ⟨_,mem,here,pay⟩
    exact ⟨i,lt,hi,fun _ hj => point_unique hj hi⟩
  · rintro ⟨i,lt,⟨k,_,⟨hp,own,he⟩,hi⟩,_⟩
    apply (selected_iff a A hp own).mp
    rw [he]
    exact (selected_once ok _).mpr ⟨i,lt,hi,fun _ hj => once hj hi⟩

abbrev Valid (w : a.Tile → Packet.Wire) (reps : Nat → List (Key a)) :=
  ∀ n, Roots (schedule a w) (source a w) n (reps n)

/-- A representative list exists at each stage. Only the current
    right positions and their equivalence matter. -/
theorem representatives (ok : ReportsOK a w A) (table : Table a A rows) :
    ∃ reps, Valid (a := a) w reps := by
  have one (n : Nat) : ∃ xs, Roots (schedule a w) (source a w) n xs := by
    apply roots_exist _ _ _ (rows.map Item.key)
    rintro x ⟨_,_,f,k,_,right⟩
    obtain ⟨p,t,_,_,l⟩ := (slot ok x.1 f k x.2).mp right
    have limits := A.label_bounds a.inner a.outer a.valid p
    have hi := Nat.le_trans limits.2 (capacity ok p.tile)
    have lo := limits.1
    rw [l] at hi lo
    have mem := table.slots x.1 (x.2-1) (by omega)
    rwa [Nat.sub_add_cancel lo] at mem
  exact ⟨fun n => Classical.choose (one n),fun n => Classical.choose_spec (one n)⟩

variable {reps : Nat → List (Key a)}

noncomputable def result (a : Annulus) (w : a.Tile → Packet.Wire)
    (reps : Nat → List (Key a)) (rows : List (Item a)) : Totals :=
  let s := schedule a w
  (scan s (source a w) reps (column s rows) a.columns).2.settled

/-- Compare the streaming reduction with reading the complete table
    after solving the full graph. Neither the order of representatives
    nor the number of references to any one group affects the result. -/
theorem total_eq (ok : ReportsOK a w A) (roots : Valid (a := a) w reps)
    (rows : List (Item a)) :
    result a w reps rows = sum a (contributing a A rows) := by
  have eq : Frontier.marked (matched a w) (source a w) = Selected a A :=
    funext fun x => propext (selected ok x)
  rw [result,final_sum _ _ _ _ roots (endCol a w) (finished a w),eq]
  rfl

/-- The count and maximum refer to the owned points reachable from
    the inner collar. Overlapping halos cause no additional charges. -/
theorem census (ok : ReportsOK a w A) (table : Table a A rows)
    (roots : Valid (a := a) w reps) :
    Measures (Overgraph.Arrived (Oct GPrime) a.K a.r a.R) (result a w reps rows) := by
  rw [total_eq ok roots]
  exact exact_sum a A (exact_of_table a A table.distinct (capacity ok) table.slots table.localCounts)

/-! ## Two radii chosen for counting -/

open OctantCount

/-- At K = 32 even without naming a candidate, a measured maximum
    below the first integer in the outer collar implies a negative.
    A negative implies the same strict bound. -/
theorem criterion32 {v : Totals} (h : Measures (Source32.Source 2823061) v) :
    Replay32.Negative ↔ v.peak < 7969641470464 := by
  obtain ⟨_,upper,hit⟩ := h
  constructor
  · intro negative
    rcases hit with zero | ⟨p,hp,eq⟩
    · rw [zero]
      decide
    · have bound := Replay32.origin_bound negative (Source32.source_reached hp).2
      rw [eq] at bound
      exact Int.ofNat_lt.mp bound
  · intro small
    unfold Replay32.Negative
    rw [← Replay32.columns]
    apply (Replay32.shell.reported_complete false).mpr
    refine ⟨fun impossible => False.elim (Bool.false_ne_true impossible),?_⟩
    intro span
    obtain ⟨x,y,start,last,path⟩ := (gaussian_crosses_iff_octant _ _ _).mp span
    have maxY := upper y ⟨last.1,x,start,path⟩
    have minY := (Replay32.outer_iff (normSq_nonneg y)).mp last.2
    omega

/-- No global negative is assumed. This implication uses only the
    local reports and weights and the peak returned by the reduction. -/
theorem replay32 {w : Replay32.shell.Tile → Packet.Wire} {A : Replay32.shell.Reports}
    {rows : List (Item Replay32.shell)} {reps : Nat → List (Key Replay32.shell)}
    (ok : ReportsOK Replay32.shell w A) (table : Table Replay32.shell A rows)
    (roots : Valid (a := Replay32.shell) w reps)
    (peak : (result Replay32.shell w reps rows).peak = 7969636944389) :
    Replay32.Negative ∧
      Counts Source32.Component (634 + (result Replay32.shell w reps rows).count) ∧
      OriginReach GPrime 32 K32.endpoint ∧
      ∀ q, OriginReach GPrime 32 q → normSq q ≤ normSq K32.endpoint := by
  have h : Measures (Source32.Source 2823061) (result Replay32.shell w reps rows) :=
    census ok table roots
  have negative := (criterion32 h).mpr (by rw [peak]; decide)
  refine ⟨negative,Source32.replay negative h.1 ?_ ?_⟩
  · rcases h.2.2 with zero | ⟨p,hp,eq⟩
    · omega
    · have same : p = fold K32.endpoint :=
        norm_unique hp.1.1 ⟨(gprime_fold _).mpr K32.endpoint_prime,fold_octant _⟩
          (by rw [eq,peak,normSq_fold,K32.endpoint_norm]; decide)
      exact same ▸ hp
  · intro p hp
    have cap := h.2.1 p hp
    rw [peak] at cap
    rw [K32.endpoint_norm]
    exact cap

/-- The analogous statement at K = 34 also identifies every point of
    maximum norm up to symmetry. -/
theorem replay34 {w : Source34.shell.Tile → Packet.Wire} {A : Source34.shell.Reports}
    {rows : List (Item Source34.shell)} {reps : Nat → List (Key Source34.shell)}
    (ok : ReportsOK Source34.shell w A) (table : Table Source34.shell A rows)
    (roots : Valid (a := Source34.shell) w reps)
    (peak : (result Source34.shell w reps rows).peak = 589977476476321) :
    Source34.Result (result Source34.shell w reps rows).count := by
  rw [total_eq ok roots] at peak ⊢
  exact Source34.from_table table.distinct (capacity ok) table.slots table.localCounts peak

end TileOp.Streaming
