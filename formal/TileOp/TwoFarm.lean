import TileOp.TwoFarmTrees

/-!
# What do the two farms tell us?

Start at E, the prime at (3587889,24023000). Use only primes in
the union of the two clipped halos. Exactly 1,317 primes can be
reached. The two farms own 1,308 of them. The nine exceptions
all belong to the farm just below the western one.

The two entries called 4 and 5 are different components of the
shared strip. Both lead to the same group on the right. The 249
primes owned by that group count once.

TwoFarmSites, TwoFarmEdges and TwoFarmTrees check the arithmetic
and the graph. The statements here use the survey, ownership and
counting definitions of the shell calculation. No global sweep or
hypothesis about the origin is involved.
-/

namespace TileOp.TwoFarm
open Radial OctantCount
open Source34 (shell)
open Source32.Census (Owns Measures)
set_option Elab.async false
set_option maxRecDepth 8192

variable {p : Point} {v : View} {t n m k : Nat}

private instance (t : shell.Tile) (p : Point) : Decidable (Owns shell t p) := by
  unfold Owns
  infer_instance

def Here (p : Point) := Owns shell left p ∨ Owns shell right p

private instance (p : Point) : Decidable (Here p) := by
  unfold Here
  infer_instance

def below : shell.Tile :=
  ⟨14014,93838,3587840,24022784,by unfold Grid.InOctant; decide,
    by unfold Grid.Band; decide,by unfold Grid.Band; decide⟩

private theorem totals :
    (points.filter fun p => decide (Here p)).length = 1308 ∧
    (points.filter fun p => decide (¬ Here p)).length = 9 ∧
    ∀ p ∈ points.filter (fun p => decide (¬ Here p)), Owns shell below p :=
  by decide +kernel

private theorem measured {P : Point → Prop} (h : Counts P n)
    (inside : ∀ z, P z → Joined z) (tip : P Detour.E) : Measures P ⟨n,589977476476321⟩ := by
  refine ⟨h,?_,.inr ⟨_,tip,rfl⟩⟩
  intro z hz
  change normSq z ≤ normSq Detour.E
  rcases peak (inside z hz) with rfl|lt
  · exact Int.le_refl _
  · exact Int.le_of_lt lt

/-- Distinct points in the two halos, and the portion we may count
    after applying the half-open convention. E wins either way. -/
theorem census :
    Measures Joined ⟨1317,589977476476321⟩ ∧
    Measures (fun p => Joined p ∧ Here p) ⟨1308,589977476476321⟩ ∧
    Counts (fun p => Joined p ∧ ¬ Here p) 9 ∧
    (∀ p, Joined p → ¬ Here p → Owns shell below p) := by
  have tip : Joined Detour.E := .refl
  refine ⟨measured ⟨points,distinct,fun _ => mem_points,?_⟩ (fun _ h => h) tip,
    measured ⟨_,List.filter_sublist.nodup distinct,?_,totals.1⟩ (fun _ h => h.1)
      ⟨tip,by decide⟩,
    ⟨_,List.filter_sublist.nodup distinct,?_,totals.2.1⟩,?_⟩
  · simp [points]
  · intro z
    rw [List.mem_filter,mem_points,decide_eq_true_eq]
  · intro z
    rw [List.mem_filter,mem_points,decide_eq_true_eq]
  · intro z hz outside
    apply totals.2.2 z
    rw [List.mem_filter,mem_points,decide_eq_true_eq]
    exact ⟨hz,outside⟩

/-! ## One port on each side of the fence -/

theorem opposite : shell.graph.opposite left .right right .left := ⟨rfl,rfl⟩

theorem shared :
    shell.graph.strip left .right = region .seam ∧
    shell.graph.strip right .left = region .seam := by
  constructor
  · exact funext fun p => propext (shell.valid.shared _ _ _ _ p opposite)
  · exact funext fun p => propext ((shell.valid.shared _ _ _ _ p
      (shell.valid.opposite_symm _ _ _ _ opposite)).trans and_comm)

structure Gate where
  i : Nat
  lt : i < 1317
  active : tag .seam i ≠ 0

namespace Gate
variable (g : Gate)

def members (p : Point) := p ∈ block .seam (tag .seam g.i)

theorem start : g.members (point g.i) := mem_block.mpr ⟨_,g.lt,rfl,rfl⟩

theorem place : region .seam (point g.i) := (in_region g.lt).mp g.active

private theorem is_port {tile : shell.Tile} {f : Grid.Face}
    (eq : shell.graph.strip tile f = region .seam) :
    ∃ z, shell.graph.point z ∧ shell.graph.strip tile f z ∧
      g.members = Reach (shell.graph.induced (shell.graph.strip tile f)) z := by
  rw [eq]
  exact ⟨_,site g.lt,g.place,funext fun _ => propext (component g.lt g.active)⟩

def west : shell.graph.Port := ⟨left,.right,g.members,g.is_port shared.1⟩
def east : shell.graph.Port := ⟨right,.left,g.members,g.is_port shared.2⟩

theorem bridge : shell.graph.bridge g.west g.east := ⟨opposite,rfl⟩

theorem west_group : shell.graph.group g.west = fun p => p ∈ block .west 6 := by
  rw [shell.graph.group_eq shell.valid (p := g.west) g.start]
  have nz := (in_region (v := .west) g.lt).mpr g.place.1
  rw [← (labels g.lt).1 nz]
  exact funext fun _ => propext (component g.lt nz).symm

theorem east_group :
    shell.graph.group g.east = fun p => p ∈ block .east (tag .east g.i) := by
  rw [shell.graph.group_eq shell.valid (p := g.east) g.start]
  have nz := (in_region (v := .east) g.lt).mpr g.place.2
  exact funext fun _ => propext (component g.lt nz).symm

end Gate

def gate4 : Gate := ⟨838,by decide,by decide⟩
def gate5 : Gate := ⟨839,by decide,by decide⟩
def gate10 : Gate := ⟨832,by decide,by decide⟩
def gate11 : Gate := ⟨872,by decide,by decide⟩
def gate13 : Gate := ⟨826,by decide,by decide⟩

/-! ## The five entrances and the owner counts -/

def owned (u : shell.graph.Port) (p : Point) :=
  shell.graph.group u p ∧ Owns shell u.tile p

/-- Size of the full halo group, then count and peak of the owned part. -/
def Report (u : shell.graph.Port) (n m k : Nat) :=
  Counts (shell.graph.group u) n ∧ Measures (owned u) ⟨m,k⟩

private def mine (tile : shell.Tile) (v : View) (t : Nat) :=
  (block v t).filter fun p => decide (Owns shell tile p)

private def Row (tile : shell.Tile) (v : View) (t n m k : Nat) :=
  (block v t).length = n ∧ (mine tile v t).length = m ∧
  (∀ p ∈ mine tile v t, normSq p ≤ k) ∧ (∃ p ∈ mine tile v t, normSq p = k)

private instance (a : shell.Tile) (v : View) (t n m k : Nat) : Decidable (Row a v t n m k) := by
  unfold Row
  infer_instance

private theorem report {u : shell.graph.Port}
    (eq : shell.graph.group u = fun p => p ∈ block v t)
    (row : Row u.tile v t n m k) : Report u n m k := by
  have mem (p : Point) : p ∈ mine u.tile v t ↔ owned u p := by
    rw [mine,List.mem_filter,decide_eq_true_eq,owned,eq]
  obtain ⟨w,hw,peak⟩ := row.2.2.2
  refine ⟨⟨_,no_duplicates v t,?_,row.1⟩,
    ⟨_,List.filter_sublist.nodup (no_duplicates v t),mem,row.2.1⟩,
    fun p h => row.2.2.1 p ((mem p).mpr h),.inr ⟨w,(mem w).mp hw,peak⟩⟩
  rw [eq]
  exact fun _ => Iff.rfl

private theorem west6 : Row left .west 6 883 836 589977306758369 := by decide +kernel
private theorem east17 : Row right .east 17 260 249 589973021937137 := by decide +kernel
private theorem east25 : Row right .east 25 24 20 589973350141493 := by decide +kernel
private theorem east29 : Row right .east 29 26 23 589974539744129 := by decide +kernel
private theorem east28 : Row right .east 28 184 180 589977476476321 := by decide +kernel

theorem reports :
    (∀ g : Gate, Report g.west 883 836 589977306758369) ∧
    Report gate4.east 260 249 589973021937137 ∧
    Report gate5.east 260 249 589973021937137 ∧
    Report gate10.east 24 20 589973350141493 ∧
    Report gate11.east 26 23 589974539744129 ∧
    Report gate13.east 184 180 589977476476321 :=
  ⟨fun g => report g.west_group west6,report gate4.east_group east17,
    report gate5.east_group east17,report gate10.east_group east25,
    report gate11.east_group east29,report gate13.east_group east28⟩

private theorem size (g : Gate) (h : (block .seam (tag .seam g.i)).length = n) :
    Counts g.members n :=
  ⟨_,no_duplicates _ _,fun _ => Iff.rfl,h⟩

theorem entrances :
    Counts gate4.members 6 ∧ Counts gate5.members 23 ∧ Counts gate10.members 10 ∧
    Counts gate11.members 13 ∧ Counts gate13.members 8 :=
  ⟨size _ (by decide +kernel),size _ (by decide +kernel),size _ (by decide +kernel),
    size _ (by decide +kernel),size _ (by decide +kernel)⟩

theorem destinations :
    owned gate13.east Detour.E ∧ owned gate11.east Detour.Z := by
  unfold owned
  rw [Gate.east_group,Gate.east_group]
  exact ⟨⟨mem_block.mpr ⟨1154,by decide,rfl,rfl⟩,by decide⟩,
    ⟨mem_block.mpr ⟨856,by decide,rfl,rfl⟩,by decide⟩⟩

/-- Disjoint ports can refer to exactly the same owned set. -/
theorem twice :
    gate4.members (Detour.atE (-50) (-186)) ∧ gate5.members (Detour.atE (-50) (-170)) ∧
    (∀ p, gate4.members p → ¬ gate5.members p) ∧
    shell.graph.sameGroup gate4.west gate5.west ∧
    shell.graph.sameGroup gate4.east gate5.east ∧
    owned gate4.east = owned gate5.east ∧ Counts (owned gate4.east) 249 := by
  have eq : shell.graph.group gate4.east = shell.graph.group gate5.east := by
    rw [Gate.east_group,Gate.east_group]
    rfl
  refine ⟨gate4.start,gate5.start,?_,⟨rfl,gate4.west_group.trans gate5.west_group.symm⟩,
    ⟨rfl,eq⟩,?_,reports.2.1.2.1⟩
  · intro z a b
    exact (by decide : (4 : Nat) ≠ 5) (separate a b)
  · unfold owned
    rw [eq]
    rfl

/-! ## Which groups occur? -/

private theorem inside {v : View} {t : Nat} (nz : t ≠ 0) (mem : p ∈ block v t) :
    Joined p ∧ region v p := by
  refine ⟨block_joined mem,?_⟩
  obtain ⟨i,hi,rfl,e⟩ := mem_block.mp mem
  exact (in_region hi).mp (by rw [e]; exact nz)

theorem west_part :
    Joined p ∧ shell.graph.halo left p ↔ shell.graph.group gate4.west p := by
  rw [Gate.west_group]
  refine ⟨?_,inside (v := .west) (by decide)⟩
  rintro ⟨h,hp⟩
  obtain ⟨i,hi,rfl⟩ := joined_iff.mp h
  have nz := (in_region (v := .west) hi).mpr hp
  exact mem_block.mpr ⟨_,hi,rfl,(labels hi).1 nz⟩

theorem east_part :
    Joined p ∧ shell.graph.halo right p ↔
      shell.graph.group gate4.east p ∨ shell.graph.group gate10.east p ∨
      shell.graph.group gate11.east p ∨ shell.graph.group gate13.east p := by
  simp only [Gate.east_group]
  change _ ↔ p ∈ block .east 17 ∨ p ∈ block .east 25 ∨
    p ∈ block .east 29 ∨ p ∈ block .east 28
  constructor
  · rintro ⟨h,hp⟩
    obtain ⟨i,hi,rfl⟩ := joined_iff.mp h
    have nz := (in_region (v := .east) hi).mpr hp
    have mem (t : Nat) (e : tag .east i = t) := mem_block.mpr ⟨_,hi,rfl,e⟩
    rcases (labels hi).2.1 nz with e|e|e|e
    · exact .inl (mem _ e)
    · exact .inr (.inl (mem _ e))
    · exact .inr (.inr (.inl (mem _ e)))
    · exact .inr (.inr (.inr (mem _ e)))
  · rintro (h|h|h|h) <;> exact inside (by decide) h

/-- All five listed groups contribute once. -/
theorem ownership :
    Joined p ∧ Here p ↔ owned gate4.west p ∨ owned gate4.east p ∨
      owned gate10.east p ∨ owned gate11.east p ∨ owned gate13.east p := by
  have halo {t : shell.Tile} (own : Owns shell t p) :=
    shell.valid.inside t p (Source32.Census.proper shell own)
  constructor
  · rintro ⟨h,w|e⟩
    · exact .inl ⟨west_part.mp ⟨h,halo w⟩,w⟩
    · rcases east_part.mp ⟨h,halo e⟩ with a|a|a|a
      · exact .inr (.inl ⟨a,e⟩)
      · exact .inr (.inr (.inl ⟨a,e⟩))
      · exact .inr (.inr (.inr (.inl ⟨a,e⟩)))
      · exact .inr (.inr (.inr (.inr ⟨a,e⟩)))
  · rintro (w|e|e|e|e)
    · exact ⟨(west_part.mpr w.1).1,.inl w.2⟩
    · exact ⟨(east_part.mpr (.inl e.1)).1,.inr e.2⟩
    · exact ⟨(east_part.mpr (.inr (.inl e.1))).1,.inr e.2⟩
    · exact ⟨(east_part.mpr (.inr (.inr (.inl e.1)))).1,.inr e.2⟩
    · exact ⟨(east_part.mpr (.inr (.inr (.inr e.1)))).1,.inr e.2⟩

theorem seam_part :
    Joined p ∧ region .seam p ↔ gate4.members p ∨ gate5.members p ∨ gate10.members p ∨
      gate11.members p ∨ gate13.members p := by
  change _ ↔ p ∈ block .seam 4 ∨ p ∈ block .seam 5 ∨ p ∈ block .seam 10 ∨
    p ∈ block .seam 11 ∨ p ∈ block .seam 13
  constructor
  · rintro ⟨h,hp⟩
    obtain ⟨i,hi,rfl⟩ := joined_iff.mp h
    have nz := (in_region hi).mpr hp
    have mem (t : Nat) (e : tag .seam i = t) := mem_block.mpr ⟨_,hi,rfl,e⟩
    rcases (labels hi).2.2 nz with e|e|e|e|e
    · exact .inl (mem _ e)
    · exact .inr (.inl (mem _ e))
    · exact .inr (.inr (.inl (mem _ e)))
    · exact .inr (.inr (.inr (.inl (mem _ e))))
    · exact .inr (.inr (.inr (.inr (mem _ e))))
  · rintro (h|h|h|h|h) <;> exact inside (by decide) h

/-- The count in one place. In the last line, every other prime
    in this component has smaller norm and E itself fails the
    outer test too. -/
theorem result :
    Counts Joined 1317 ∧
    Counts (fun p => Joined p ∧ Here p) 1308 ∧
    Counts (fun p => Joined p ∧ ¬ Here p) 9 ∧
    Counts (owned gate4.west) 836 ∧ Counts (owned gate4.east) 249 ∧
    Counts (owned gate10.east) 20 ∧ Counts (owned gate11.east) 23 ∧
    Counts (owned gate13.east) 180 ∧
    (∀ p, Joined p → (p = Detour.E ∨ normSq p < normSq Detour.E) ∧ ¬ shell.outer p) := by
  obtain ⟨w,a,_,b,c,d⟩ := reports
  exact ⟨census.1.1,census.2.1.1,census.2.2.1,(w gate4).2.1,a.2.1,b.2.1,c.2.1,d.2.1,
    fun _ h => ⟨peak h,unmarked h⟩⟩

end TileOp.TwoFarm
