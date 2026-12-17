import TileOp.Barrier
import TileOp.Boundary

/-!
# The graph arguments behind the earlier searches

Sections 2.1–2.4 use three different reasons for forgetting data. In a
breadth-first search the next step cannot return to an old level. In a
radial sweep a retired point has no edge to a later arrival. In a sorted
edge scan a rejected edge has a replacement walk of no larger jump size.

The statements below concern these mathematical reductions. Historical
measurements, implementations and geometric triangulation are separate.
-/

namespace TileOp.Background

open TileOp.Radial

variable {α : Type} {e : α → α → Prop} {s x y : α}

/-! ## A finished component (§2.1) -/

/-- A search is complete once its reached set contains the source and
    is closed under every permitted step. -/
theorem exhausted {seen : α → Prop} (start : seen s)
    (sound : ∀ x, seen x → Reach e s x)
    (closed : ∀ x y, seen x → e x y → seen y) (v : α) :
    seen v ↔ Reach e s v := by
  refine ⟨sound v, ?_⟩
  intro path
  induction path with
  | refl => exact start
  | step _ edge ih => exact closed _ _ ih edge

/-- Edges of an induced subgraph. -/
def inside (e : α → α → Prop) (P : α → Prop) (x y : α) : Prop :=
  e x y ∧ P x ∧ P y

/-- A finite cutoff suffices if no edge leaves the component that was
    found inside it. Omitted edges elsewhere are harmless. -/
theorem cutoff {P : α → Prop} (hs : P s)
    (safe : ∀ x y, Reach (inside e P) s x → e x y → P y) (v : α) :
    Reach (inside e P) s v ↔ Reach e s v := by
  refine exhausted (seen := Reach (inside e P) s) .refl
    (fun _ path => path.mono fun _ _ h => h.1) ?_ v
  intro x y path edge
  have hx : P x := by
    cases path with
    | refl => exact hs
    | step _ h => exact h.2.2
  exact path.step ⟨edge, hx, safe x y path edge⟩

/-- On the last entry into a region the walk must have landed at one
    of the presumed starting vertices. Earlier visits may have ended
    with a return into the unsearched interior. -/
theorem last_entry {region starts : α → Prop} (outside : ¬ region s)
    (arrivals : ∀ x y, e x y → ¬ region x → region y → starts y)
    (path : Reach e s y) (finish : region y) :
    ∃ a, starts a ∧ Reach (inside e region) a y := by
  induction path with
  | refl => exact False.elim (outside finish)
  | @step x y _ edge ih =>
    by_cases hx : region x
    · obtain ⟨a, ha, tail⟩ := ih hx
      exact ⟨a, ha, tail.step ⟨edge, hx, finish⟩⟩
    · exact ⟨y, arrivals x y edge hx finish, .refl⟩

/-- A negative distant-start search excludes the target from the true
    source component. We need no path from the source to each start. -/
theorem distant_bound {region starts target : α → Prop} (outside : ¬ region s)
    (arrivals : ∀ x y, e x y → ¬ region x → region y → starts y)
    (beyond : ∀ y, target y → region y)
    (blocked : ¬ Crossing (inside e region) starts target)
    (path : Reach e s y) : ¬ target y := by
  intro hit
  obtain ⟨a, ha, tail⟩ := last_entry outside arrivals path (beyond _ hit)
  exact blocked ⟨a, y, ha, hit, tail⟩

private theorem maximum (f : α → Int) (s : α) (xs : List α) :
    ∃ p, (p = s ∨ p ∈ xs) ∧ ∀ q, q = s ∨ q ∈ xs → f q ≤ f p := by
  induction xs with
  | nil => exact ⟨s, .inl rfl, by simp⟩
  | cons a xs ih =>
    obtain ⟨p, hp, top⟩ := ih
    by_cases h : f a ≤ f p
    · refine ⟨p, hp.imp_right (List.Mem.tail _), ?_⟩
      intro q hq
      rcases hq with hs | mem
      · exact top q (.inl hs)
      rcases List.mem_cons.mp mem with rfl | old
      · exact h
      · exact top q (.inr old)
    · refine ⟨a, .inr List.mem_cons_self, ?_⟩
      intro q hq
      rcases hq with hs | mem
      · exact Int.le_trans (top q (.inl hs)) (by omega)
      rcases List.mem_cons.mp mem with rfl | old
      · exact Int.le_refl _
      · exact Int.le_trans (top q (.inr old)) (by omega)

/-- The farthest reached point realizes an exact maximum. Take f = normSq
    in the lattice graph. -/
theorem farthest (f : α → Int) {xs : List α} (complete : ∀ v, v ∈ xs ↔ Reach e s v) :
    ∃ p, Reach e s p ∧ ∀ q, Reach e s q → f q ≤ f p := by
  obtain ⟨p, hp, top⟩ := maximum f s xs
  refine ⟨p, ?_, fun q hq => top q (.inr ((complete q).mpr hq))⟩
  rcases hp with rfl | hp
  · exact .refl
  · exact (complete p).mp hp

/-- Finiteness means there is a finite list covering all members. -/
def Finite (P : α → Prop) : Prop := ∃ xs : List α, ∀ x, P x → x ∈ xs

theorem Finite.enumerate {P : α → Prop} (h : Finite P) :
    ∃ xs : List α, ∀ x, x ∈ xs ↔ P x := by
  classical
  obtain ⟨xs, cover⟩ := h
  refine ⟨xs.filter (fun x => decide (P x)), ?_⟩
  intro x
  rw [List.mem_filter, decide_eq_true_eq]
  exact ⟨And.right, fun h => ⟨cover x h, h⟩⟩

private theorem Finite.union {P : α → Prop} {q : α → α → Prop} (h : Finite P)
    (each : ∀ x, P x → Finite (q x)) :
    Finite (fun y => ∃ x, P x ∧ q x y) := by
  obtain ⟨xs, cover⟩ := h
  have lists (x : α) : ∃ ys : List α, ∀ y, P x → q x y → y ∈ ys := by
    by_cases hx : P x
    · obtain ⟨ys, allY⟩ := each x hx
      exact ⟨ys, fun y _ => allY y⟩
    · exact ⟨[], fun _ haveX => False.elim (hx haveX)⟩
  refine ⟨xs.flatMap (fun x => Classical.choose (lists x)), ?_⟩
  rintro y ⟨x, hx, hy⟩
  exact List.mem_flatMap.mpr ⟨x, cover x hx, Classical.choose_spec (lists x) y hx hy⟩

def LocallyFinite (e : α → α → Prop) : Prop := ∀ x, Finite (e x)

/-! ## Two-level breadth-first search (§2.2) -/

namespace BFS

/-- A walk of exactly n jumps. -/
inductive Walk (e : α → α → Prop) (s : α) : Nat → α → Prop
  | zero : Walk e s 0 s
  | step {n : Nat} {x y : α} : Walk e s n x → e x y → Walk e s (n + 1) y

/-- Level n contains precisely the vertices of minimum walk length n. -/
def Level (e : α → α → Prop) (s : α) (n : Nat) (v : α) : Prop :=
  Walk e s n v ∧ ∀ m, Walk e s m v → n ≤ m

variable {n m : Nat}

theorem Walk.reach (h : Walk e s n x) : Reach e s x := by
  induction h with
  | zero => exact .refl
  | step _ edge ih => exact ih.step edge

theorem shortest (w : Walk e s n x) : ∃ m, m ≤ n ∧ Level e s m x := by
  induction n using Nat.strongRecOn with
  | ind n ih =>
    by_cases h : ∃ m, m < n ∧ Walk e s m x
    · obtain ⟨m, lt, prev⟩ := h
      obtain ⟨k, le, exactLevel⟩ := ih m lt prev
      exact ⟨k, by omega, exactLevel⟩
    · exact ⟨n, Nat.le_refl _, w, fun m p => Nat.le_of_not_gt fun lt => h ⟨m, lt, p⟩⟩

theorem levels_cover : Reach e s x ↔ ∃ n, Level e s n x := by
  constructor
  · intro path
    induction path with
    | refl => exact ⟨0, .zero, fun _ _ => Nat.zero_le _⟩
    | step _ edge ih =>
      obtain ⟨_, level⟩ := ih
      obtain ⟨n, _, shortestPath⟩ := shortest (.step level.1 edge)
      exact ⟨n, shortestPath⟩
  · rintro ⟨_, h⟩
    exact h.1.reach

theorem unique (a : Level e s n x) (b : Level e s m x) : n = m :=
  Nat.le_antisymm (a.2 _ b.1) (b.2 _ a.1)

theorem zero_iff : Level e s 0 x ↔ x = s := by
  constructor
  · rintro ⟨w, _⟩
    cases w
    rfl
  · rintro rfl
    exact ⟨.zero, fun _ _ => Nat.zero_le _⟩

theorem predecessor (h : Level e s (n + 1) y) : ∃ x, Level e s n x ∧ e x y := by
  obtain ⟨w, least⟩ := h
  cases w with
  | step prev edge =>
    exact ⟨_, ⟨prev, fun _ p => Nat.le_of_succ_le_succ (least _ (.step p edge))⟩, edge⟩

/-- Symmetry prevents a jump back to a level that was discarded. -/
theorem consecutive (symm : ∀ a b, e a b → e b a)
    (hx : Level e s n x) (hy : Level e s m y) (edge : e x y) :
    n ≤ m + 1 ∧ m ≤ n + 1 :=
  ⟨hx.2 _ (.step hy.1 (symm _ _ edge)), hy.2 _ (.step hx.1 edge)⟩

/-- There is no previous level when n = 0. -/
def previous (e : α → α → Prop) (s : α) (n : Nat) (x : α) : Prop :=
  ∃ m, m + 1 = n ∧ Level e s m x

def next (e : α → α → Prop) (old current : α → Prop) (y : α) : Prop :=
  (∃ x, current x ∧ e x y) ∧ ¬ old y ∧ ¬ current y

theorem recurrence (symm : ∀ a b, e a b → e b a) :
    Level e s (n + 1) y ↔ next e (previous e s n) (Level e s n) y := by
  constructor
  · intro h
    refine ⟨predecessor h, ?_, ?_⟩
    · rintro ⟨m, hm, old⟩
      have := unique h old
      omega
    · intro current
      have := unique h current
      omega
  · rintro ⟨⟨x, hx, edge⟩, old, current⟩
    obtain ⟨m, _, hy⟩ := shortest (.step hx.1 edge)
    have gap := consecutive symm hx hy edge
    have ne : m ≠ n := fun same => current (same ▸ hy)
    have prev : m + 1 ≠ n := fun same => old ⟨m, same, hy⟩
    exact (show m = n + 1 by omega) ▸ hy

/-- This computation keeps only the two latest sets. -/
def run (e : α → α → Prop) (s : α) : Nat → (α → Prop) × (α → Prop)
  | 0 => (fun _ => False, fun x => x = s)
  | n + 1 =>
    let b := run e s n
    (b.2, next e b.1 b.2)

theorem run_exact (symm : ∀ a b, e a b → e b a) (s : α) (n : Nat) :
    (run e s n).1 = previous e s n ∧ (run e s n).2 = Level e s n := by
  induction n with
  | zero =>
    refine ⟨?_, ?_⟩
    · funext x
      simp [run, previous]
    · funext x
      exact propext zero_iff.symm
  | succ n ih =>
    simp only [run, ih.1, ih.2]
    refine ⟨?_, ?_⟩
    · funext x
      simp [previous]
    · funext x
      exact propext (recurrence symm).symm

/-- An empty next level rules out every longer shortest route. -/
theorem exhausted_at (stop : ∀ v, ¬ Level e s (n + 1) v) (v : α) :
    Reach e s v ↔ ∃ m, m ≤ n ∧ Level e s m v := by
  constructor
  · intro path
    induction path with
    | refl => exact ⟨0, Nat.zero_le _, zero_iff.mpr rfl⟩
    | @step x y _ edge ih =>
      obtain ⟨m, le, hx⟩ := ih
      obtain ⟨k, hk, hy⟩ := shortest (.step hx.1 edge)
      have ne : k ≠ n + 1 := fun eq => stop y (eq ▸ hy)
      exact ⟨k, by omega, hy⟩
  · rintro ⟨_, _, h⟩
    exact h.1.reach

/-- A finite number of levels uses only finitely many vertices in a
    locally finite graph. -/
theorem finite_levels (lf : LocallyFinite e) (s : α) (n : Nat) :
    Finite (fun v => ∃ m, m ≤ n ∧ Level e s m v) := by
  induction n with
  | zero =>
    refine ⟨[s], ?_⟩
    rintro v ⟨m, le, h⟩
    have : m = 0 := by omega
    subst m
    exact List.mem_singleton.mpr (zero_iff.mp h)
  | succ n ih =>
    obtain ⟨ys, nextY⟩ := ih.union (q := e) (fun x _ => lf x)
    obtain ⟨xs, prior⟩ := ih
    refine ⟨xs ++ ys, ?_⟩
    rintro v ⟨m, le, h⟩
    apply List.mem_append.mpr
    by_cases done : m ≤ n
    · exact .inl (prior v ⟨m, done, h⟩)
    · have : m = n + 1 := by omega
      subst m
      obtain ⟨x, hx, edge⟩ := predecessor h
      exact .inr (nextY v ⟨x, ⟨n, Nat.le_refl _, hx⟩, edge⟩)

theorem stops_iff_finite (symm : ∀ a b, e a b → e b a) (lf : LocallyFinite e) (s : α) :
    (∃ n, ∀ v, ¬ (run e s (n + 1)).2 v) ↔ Finite (Reach e s) := by
  simp only [(run_exact symm s _).2]
  constructor
  · rintro ⟨n, stop⟩
    obtain ⟨xs, mem⟩ := finite_levels lf s n
    exact ⟨xs, fun v path => mem v ((exhausted_at stop v).mp path)⟩
  · intro finite
    obtain ⟨xs, exactList⟩ := finite.enumerate
    have bound (ys : List α) (inside : ∀ y, y ∈ ys → Reach e s y) :
        ∃ n, ∀ y, y ∈ ys → ∀ m, Level e s m y → m ≤ n := by
      induction ys with
      | nil => exact ⟨0, fun _ mem => by cases mem⟩
      | cons y ys ih =>
        obtain ⟨k, hy⟩ := levels_cover.mp (inside y List.mem_cons_self)
        obtain ⟨j, rest⟩ := ih fun z hz => inside z (List.Mem.tail _ hz)
        refine ⟨max k j, ?_⟩
        intro z mem m hz
        rcases List.mem_cons.mp mem with rfl | old
        · have := unique hz hy
          omega
        · have := rest z old m hz
          omega
    obtain ⟨n, all⟩ := bound xs fun x => (exactList x).mp
    exact ⟨n, fun v h => Nat.not_succ_le_self n (all v ((exactList v).mpr h.1.reach) _ h)⟩

/-! ## A simple infinite path (§1.3)

Keep just the edges increasing the shortest-path level by one. They still
reach every reachable vertex. In this graph, a vertex with infinitely
many descendants has a child with infinitely many descendants.
-/

def forward (e : α → α → Prop) (s x y : α) : Prop :=
  e x y ∧ ∃ n, Level e s n x ∧ Level e s (n + 1) y

theorem forward_iff (v : α) : Reach (forward e s) s v ↔ Reach e s v := by
  refine ⟨fun path => path.mono fun _ _ h => h.1, ?_⟩
  intro path
  obtain ⟨n, level⟩ := levels_cover.mp path
  clear path
  induction n generalizing v with
  | zero =>
    rw [zero_iff.mp level]
    exact .refl
  | succ n ih =>
    obtain ⟨u, hu, edge⟩ := predecessor level
    exact (ih u hu).step ⟨edge, n, hu, level⟩

private theorem first_step (path : Reach e s x) :
    x = s ∨ ∃ y, e s y ∧ Reach e y x := by
  induction path with
  | refl => exact .inl rfl
  | step _ edge ih =>
    right
    rcases ih with rfl | ⟨y, h, p⟩
    · exact ⟨_, edge, .refl⟩
    · exact ⟨y, h, p.step edge⟩

private theorem infinite_child (lf : LocallyFinite e) (large : ¬ Finite (Reach e x)) :
    ∃ y, e x y ∧ ¬ Finite (Reach e y) := by
  apply Classical.byContradiction
  intro none
  have small (y : α) (edge : e x y) : Finite (Reach e y) :=
    Classical.byContradiction fun h => none ⟨y, edge, h⟩
  obtain ⟨xs, cover⟩ := (lf x).union small
  apply large
  refine ⟨x :: xs, ?_⟩
  intro y path
  exact List.mem_cons.mpr ((first_step path).imp_right (cover y))

private theorem chain (lf : LocallyFinite e) (large : ¬ Finite (Reach e s)) :
    ∃ f : Nat → α, f 0 = s ∧ ∀ n, e (f n) (f (n + 1)) := by
  let live := {x : α // ¬ Finite (Reach e x)}
  let advance : live → live := fun x =>
    ⟨Classical.choose (infinite_child lf x.property),
      (Classical.choose_spec (infinite_child lf x.property)).2⟩
  let nodes : Nat → live := fun n =>
    Nat.rec (motive := fun _ => live) ⟨s, large⟩ (fun _ x => advance x) n
  exact ⟨fun n => (nodes n).val, rfl, fun n =>
    (Classical.choose_spec (infinite_child lf (nodes n).property)).1⟩

/-- A direct finite-branching argument. The path is even shortest at every
    prefix, so no vertex can occur twice. -/
theorem geodesic (lf : LocallyFinite e) (large : ¬ Finite (Reach e s)) :
    ∃ f : Nat → α, f 0 = s ∧ (∀ n, e (f n) (f (n + 1))) ∧
      ∀ n, Level e s n (f n) := by
  have localF : LocallyFinite (forward e s) := by
    intro x
    obtain ⟨xs, cover⟩ := lf x
    exact ⟨xs, fun y edge => cover y edge.1⟩
  have big : ¬ Finite (Reach (forward e s) s) := by
    rintro ⟨xs, cover⟩
    exact large ⟨xs, fun y p => cover y ((forward_iff y).mpr p)⟩
  obtain ⟨f, first, step⟩ := chain localF big
  refine ⟨f, first, fun n => (step n).1, ?_⟩
  intro n
  induction n with
  | zero => exact zero_iff.mpr first
  | succ n ih =>
    obtain ⟨m, hx, hy⟩ := (step n).2
    exact (unique hx ih) ▸ hy

end BFS

/-- A one-way infinite walk with no repeated vertex. -/
def Ray (e : α → α → Prop) (f : Nat → α) : Prop :=
  (∀ n, e (f n) (f (n + 1))) ∧ ∀ i j, f i = f j → i = j

theorem ray_of_infinite (lf : LocallyFinite e) (large : ¬ Finite (Reach e s)) :
    ∃ f, f 0 = s ∧ Ray e f := by
  obtain ⟨f, first, edges, levels⟩ := BFS.geodesic lf large
  refine ⟨f, first, edges, ?_⟩
  intro i j eq
  exact BFS.unique (eq ▸ levels i : BFS.Level e s i (f j)) (levels j)

private theorem Ray.leaves {f : Nat → α} (ray : Ray e f) (xs : List α) :
    ∃ n, ∀ m, n ≤ m → f m ∉ xs := by
  induction xs with
  | nil => exact ⟨0, by simp⟩
  | cons x xs ih =>
    obtain ⟨n, past⟩ := ih
    by_cases visit : ∃ k, f k = x
    · obtain ⟨k, rfl⟩ := visit
      refine ⟨max n (k + 1), ?_⟩
      intro m hm mem
      rcases List.mem_cons.mp mem with eq | old
      · have := ray.2 m k eq
        omega
      · exact past m (by omega) old
    · refine ⟨n, ?_⟩
      intro m hm mem
      exact (List.mem_cons.mp mem).elim (fun h => visit ⟨m, h⟩) (past m hm)

theorem infinite_of_ray {f : Nat → α} (ray : Ray e f)
    {P : α → Prop} (inside : ∀ n, P (f n)) : ¬ Finite P := by
  rintro ⟨xs, cover⟩
  obtain ⟨n, past⟩ := ray.leaves xs
  exact past n (Nat.le_refl _) (cover _ (inside n))

/-! ## The two escape formulations (§1.3) -/

variable {P : Point → Prop} {K : Int}

/-- Integer radii suffice as tests for an unbounded subset of the lattice. -/
def Unbounded (P : Point → Prop) : Prop :=
  ∀ R : Int, 0 < R → ∃ p, P p ∧ R ^ 2 < normSq p

theorem unbounded_iff : Unbounded P ↔ ¬ Finite P := by
  constructor
  · rintro large ⟨xs, cover⟩
    obtain ⟨p, _, greatest⟩ := maximum normSq (0, 0) xs
    have lo := normSq_nonneg p
    obtain ⟨q, hq, far⟩ := large (normSq p + 1) (by omega)
    have bound := greatest q (.inr (cover _ hq))
    have sq : (normSq p + 1) ^ 2 = normSq p ^ 2 + 2 * normSq p + 1 := by grind
    have pos := sq_nonneg (normSq p)
    omega
  · intro large R hr
    apply Classical.byContradiction
    intro bounded
    have lim := (Grid.margin_spec (sq_nonneg R)).2
    apply large
    refine ⟨Boundary.moves (Grid.floorRoot (R ^ 2).toNat) (R ^ 2), ?_⟩
    intro p hp
    exact (Boundary.mem_moves_iff lim p).mpr (Int.le_of_not_gt fun gt => bounded ⟨p, hp, gt⟩)

/-- The displacement table bounds the degree at every vertex, independent
    of the prime test and of the distance from the origin. -/
theorem local_degree (P : Point → Prop) (hk : 0 ≤ K) : LocallyFinite (Edge P K) := by
  intro p
  let vs := Boundary.moves (Grid.floorRoot K.toNat) K
  refine ⟨vs.map (Boundary.move p), ?_⟩
  intro q edge
  refine List.mem_map.mpr ⟨(q.1 - p.1, q.2 - p.2), ?_, ?_⟩
  · exact (Boundary.mem_moves_iff (Grid.margin_spec hk).2 _).mpr
      (show distSq q p ≤ K by rw [distSq_symm]; exact edge.2.2.2)
  · apply Prod.ext <;> dsimp [Boundary.move] <;> omega

/-- Starting at the origin, discard the first vertex of the simple path.
    All subsequent points satisfy the original vertex predicate. -/
theorem ray_of_origin (hk : 0 ≤ K) (large : Unbounded (OriginReach P K)) :
    ∃ f, Ray (Edge P K) f := by
  obtain ⟨g, start, edges, nodup⟩ :=
    ray_of_infinite (local_degree (fun x => x = (0, 0) ∨ P x) hk) (unbounded_iff.mp large)
  have vertex (i : Nat) : P (g (i + 1)) := by
    apply (edges i).2.1.resolve_left
    intro h
    have := nodup (i + 1) 0 (h.trans start.symm)
    omega
  refine ⟨fun i => g (i + 1), ?_, ?_⟩
  · intro i
    exact ⟨vertex i, vertex (i + 1), (edges (i + 1)).2.2⟩
  · intro i j eq
    exact Nat.succ.inj (nodup _ _ eq)

/-- In the other direction the squared jump limit may have to grow to
    reach the first point. All subsequent jumps keep the old bound. -/
theorem origin_of_ray {f : Nat → Point} (ray : Ray (Edge P K) f) :
    Unbounded (OriginReach P (max K (normSq (f 0)))) := by
  apply unbounded_iff.mpr
  apply infinite_of_ray ray
  intro n
  induction n with
  | zero =>
    by_cases h : (0, 0) = f 0
    · rw [← h]
      exact .refl
    · refine Reach.single ⟨.inl rfl, .inr (ray.1 0).1, h, ?_⟩
      rw [distSq_symm]
      simpa [distSq, normSq] using Int.le_max_right K (normSq (f 0))
  | succ n ih =>
    obtain ⟨a, b, ne, step⟩ := ray.1 n
    exact ih.step ⟨.inr a, .inr b, ne, Int.le_trans step (Int.le_max_left _ _)⟩

/-- Equivalence of the two existence questions. The path on the right
    may start at any prime. Its starting point is existential. -/
theorem escape_iff_ray :
    (∃ K : Int, 0 < K ∧ Unbounded (OriginReach GPrime K)) ↔
    (∃ K : Int, 0 < K ∧ ∃ f, Ray (Edge GPrime K) f) := by
  constructor
  · rintro ⟨K, pos, large⟩
    exact ⟨K, pos, ray_of_origin (Int.le_of_lt pos) large⟩
  · rintro ⟨K, pos, f, ray⟩
    exact ⟨max K (normSq (f 0)), by omega, origin_of_ray ray⟩

/-- The universal moat statement in §1.3 is equivalent to the absence
    of a bounded-step infinite sequence of distinct Gaussian primes. -/
theorem all_moats_iff :
    (∀ K : Int, 0 < K → Finite (OriginReach GPrime K)) ↔
    ¬ ∃ K : Int, 0 < K ∧ ∃ f, Ray (Edge GPrime K) f := by
  rw [← escape_iff_ray]
  constructor
  · rintro small ⟨K, pos, large⟩
    exact unbounded_iff.mp large (small K pos)
  · intro trapped K pos
    exact Classical.byContradiction fun large => trapped ⟨K, pos, unbounded_iff.mpr large⟩

/-! ## What a component size bound implies

All theorems here are conditional. No size bound on Gaussian-prime
components is assumed by the rest of the development. A covering list
of length B allows duplicates, so the conclusion also holds if the list
enumerates the component exactly once.
-/

variable {B : Nat}

/-- Every component containing a vertex of P has at most B vertices. -/
def ComponentBound (P : Point → Prop) (K : Int) (B : Nat) : Prop :=
  ∀ p, P p → ∃ xs : List Point, xs.length ≤ B ∧ ∀ q, Reach (Edge P K) p q → q ∈ xs

/-- Each level along a shortest path uses a distinct vertex. Delete the
    final vertex from the covering list and induct on the prefix. -/
theorem BFS.level_length {n : Nat} (h : BFS.Level e s n x) {xs : List α}
    (cover : ∀ y m, m ≤ n → BFS.Level e s m y → y ∈ xs) :
    n + 1 ≤ xs.length := by
  classical
  induction n generalizing x xs with
  | zero => exact List.length_pos_of_mem (cover _ _ (Nat.le_refl _) h)
  | succ n ih =>
    obtain ⟨y, prev, _⟩ := BFS.predecessor h
    have shorter : n + 1 ≤ (xs.erase x).length := by
      apply ih prev
      intro z k le hz
      have ne : z ≠ x := by
        rintro rfl
        have := BFS.unique hz h
        omega
      exact (List.mem_erase_of_ne ne).mpr (cover z k (by omega) hz)
    rw [List.length_erase_of_mem (cover _ _ (Nat.le_refl _) h)] at shorter
    omega

/-- In units of the same √K, the exact square-root comparison adds
    coefficients. This includes zero coefficients and nonsquare K. -/
private theorem add_units {a b d : Int} (hk : 0 ≤ K) (ha : 0 ≤ a) (hb : 0 ≤ b)
    (h : SqrtSumLE d (a ^ 2 * K) (b ^ 2 * K)) :
    d ≤ (a + b) ^ 2 * K := by
  have pos := Int.mul_nonneg (Int.mul_nonneg (show 0 ≤ 2 * a by omega) hb) hk
  have eq : (a + b) ^ 2 * K = a ^ 2 * K + b ^ 2 * K + 2 * a * b * K := by grind
  rcases h with left | right
  · omega
  · rw [show 4 * (a ^ 2 * K) * (b ^ 2 * K) = (2 * a * b * K) ^ 2 by grind] at right
    have := (abs_bound_of_sq_le pos right).2
    omega

private theorem triangle_at (p q r : Point) :
    SqrtSumLE (distSq p r) (distSq p q) (distSq q r) := by
  let x := (p.1 - q.1, p.2 - q.2)
  let y := (p.1 - r.1, p.2 - r.2)
  have d : distSq x y = distSq q r := by
    simp only [distSq, x, y]
    grind
  rw [← d]
  exact triangle x y

theorem BFS.walk_distance {p q : Point} {n : Nat} (hk : 0 ≤ K)
    (path : BFS.Walk (Edge P K) p n q) :
    distSq p q ≤ (n : Int) ^ 2 * K := by
  induction path with
  | zero => simp [distSq]
  | @step n q r _ edge ih =>
    rw [Int.natCast_add, Int.natCast_one]
    apply add_units hk (Int.natCast_nonneg _) (by decide)
    exact (triangle_at p q r).mono (distSq_nonneg _ _) (distSq_nonneg _ _)
      (Int.le_refl _) ih (by simpa using edge.2.2.2)

/-- An annular crossing uses at most B−1 jumps between the collars and
    at most one jump length within each collar. Thus W ≤ (B+1)√K. -/
theorem crossing_width {ri ro : Int} (hk : 0 ≤ K) (hi : 0 < ri) (hio : ri < ro)
    (size : ComponentBound P K B) (cross : Crosses P K ri ro) :
    (ro - ri) ^ 2 ≤ ((B : Int) + 1) ^ 2 * K := by
  obtain ⟨p, q, hp, hq, path⟩ := cross
  have global : Reach (Edge P K) p q :=
    path.mono fun _ _ edge => ⟨edge.1.1, edge.2.1.1, edge.2.2⟩
  obtain ⟨n, level⟩ := BFS.levels_cover.mp global
  obtain ⟨xs, small, cover⟩ := size p hp.1.1
  have length := BFS.level_length level (xs := xs) (fun v _ _ h => cover v h.1.reach)
  have distance := BFS.walk_distance hk level.1
  have gap := (collar_gap hk hi hio hp hq).mono (distSq_nonneg _ _) (by omega)
    (Int.le_refl _) distance (show 4 * K ≤ 2 ^ 2 * K by grind)
  have width := add_units hk (Int.natCast_nonneg n) (by decide) gap
  exact Int.le_trans width (Int.mul_le_mul_of_nonneg_right
    (sq_mono (by omega) (by omega)) hk)

theorem no_cross_of_size {ri ro : Int} (hk : 0 ≤ K) (hi : 0 < ri) (hio : ri < ro)
    (size : ComponentBound GPrime K B)
    (wide : ((B : Int) + 1) ^ 2 * K < (ro - ri) ^ 2) :
    ¬ Crosses (Oct GPrime) K ri ro := by
  intro cross
  exact Int.not_le_of_gt wide (crossing_width hk hi hio size
    ((gaussian_crosses_iff_octant K ri ro).mpr cross))

/-- Adjoining zero preserves finiteness if every original component is
    finite. No uniform bound or assumption about connected first landings
    is needed. -/
theorem finite_after_adding_origin (hk : 0 ≤ K)
    (small : ∀ p, P p → Finite (Reach (Edge P K) p)) :
    Finite (OriginReach P K) := by
  apply Classical.byContradiction
  intro infinite
  obtain ⟨f, ray⟩ := ray_of_origin hk (unbounded_iff.mpr infinite)
  apply infinite_of_ray ray _ (small (f 0) (ray.1 0).1)
  intro n
  induction n with
  | zero => exact .refl
  | succ n ih => exact ih.step (ray.1 n)

/-- For Gaussian primes the sharper bound B+1 follows because every
    nonzero first landing belongs to the same prime component. Below
    squared jump 2 the origin is isolated. -/
theorem origin_size (size : ComponentBound GPrime K B) :
    ∃ xs : List Point, xs.length ≤ B + 1 ∧ ∀ p, p ∈ xs ↔ OriginReach GPrime K p := by
  classical
  obtain ⟨xs, bound, cover⟩ := size (1, 1) prime_one_add_i
  let ys : List Point := (0, 0) :: xs
  refine ⟨ys.filter (fun p => decide (OriginReach GPrime K p)), ?_, ?_⟩
  · apply Nat.le_trans (List.length_filter_le _ _)
    simpa [ys] using bound
  · intro p
    rw [List.mem_filter, decide_eq_true_eq]
    refine ⟨And.right, fun path => ⟨List.mem_cons.mpr ?_, path⟩⟩
    by_cases hk : 2 ≤ K
    · exact (seed_of_origin hk path).imp_right (cover p)
    · exact .inl (origin_zero_of_small_jump (by omega) path)

/-- At most B jumps from the origin, hence radius at most B√K. -/
theorem origin_radius {p : Point} (hk : 0 ≤ K) (size : ComponentBound GPrime K B)
    (path : OriginReach GPrime K p) : normSq p ≤ (B : Int) ^ 2 * K := by
  obtain ⟨xs, bound, cover⟩ := origin_size size
  obtain ⟨n, level⟩ := BFS.levels_cover.mp path
  have length := BFS.level_length level (xs := xs)
    (fun v _ _ h => (cover v).mpr h.1.reach)
  have d := BFS.walk_distance hk level.1
  rw [distSq_symm] at d
  have h : normSq p ≤ (n : Int) ^ 2 * K := by simpa [normSq, distSq] using d
  exact Int.le_trans h (Int.mul_le_mul_of_nonneg_right (sq_mono (by omega) (by omega)) hk)

/-! ## The moving radial band (§§2.3 and 7.3)

The sweep parameter t is a squared radius, so a cut can pass through
a lattice point even if its radius is irrational. Points on the cut
itself may arrive in either order.
-/

namespace Sweep

variable {t : Int} {p q u : Point}

structure Cut (P : Point → Prop) (t : Int) where
  seen : Point → Prop
  before : ∀ p, seen p → P p ∧ normSq p ≤ t
  after : ∀ p, P p → ¬ seen p → t ≤ normSq p

variable (c : Cut P t)

/-- A scanned point stays in memory when its radius plus √K reaches
    the current radius. Equality is included. -/
def band (K : Int) (p : Point) : Prop :=
  c.seen p ∧ SqrtSumLE t (normSq p) K

theorem attachment (hp : c.seen p) (hq : ¬ c.seen q) (jump : Edge P K p q) :
    band c K p :=
  ⟨hp, (triangle p q).mono (normSq_nonneg _) (distSq_nonneg _ _)
    (c.after _ jump.2.1 hq) (Int.le_refl _) jump.2.2.2⟩

/-- A point strictly behind the band cannot meet a later arrival. -/
theorem retired (old : ¬ SqrtSumLE t (normSq p) K) (later : t ≤ normSq q) :
    K < distSq p q := by
  apply Int.lt_of_not_ge
  intro near
  exact old ((triangle p q).mono (normSq_nonneg _) (distSq_nonneg _ _)
    later (Int.le_refl _) near)

/-- At an integer cut radius r, a guard of width ceil(√K) suffices for
    point contacts. The lower endpoint is clipped to zero. -/
theorem ceil_guard {r : Int} (hk : 0 ≤ K) (later : r ^ 2 ≤ normSq q)
    (near : distSq p q ≤ K) :
    (max 0 (r - (Grid.ceilRoot K.toNat : Int))) ^ 2 ≤ normSq p := by
  let w : Int := Grid.ceilRoot K.toNat
  have wn : 0 ≤ w := Int.natCast_nonneg _
  have enough : K ≤ w ^ 2 := by
    have c := Int.ofNat_le.mpr (Grid.ceilRoot_le.mp (Nat.le_refl (Grid.ceilRoot K.toNat)))
    rw [Int.toNat_of_nonneg hk, Int.natCast_mul] at c
    rw [show w ^ 2 = w * w by grind]
    exact c
  have gap := (triangle p q).mono (normSq_nonneg _) (distSq_nonneg _ _)
    later (Int.le_refl _) (Int.le_trans near enough)
  change (max 0 (r - w)) ^ 2 ≤ normSq p
  by_cases narrow : r ≤ w
  · rw [Int.max_eq_left (by omega)]
    simpa using normSq_nonneg p
  rw [Int.max_eq_right (by omega)]
  by_cases zero : w = 0
  · rw [zero] at gap ⊢
    simp only [Int.sub_zero]
    rcases gap with gap | gap
    · simpa using gap
    · have bound := abs_bound_of_sq_le (v := 0) (by decide) (by simpa using gap)
      omega
  have weights := (sqrtSumLE_iff_weighted (normSq_nonneg _) (sq_nonneg _)).mp
    gap w (r - w) (by omega) (by omega)
  apply Int.le_of_mul_le_mul_left _ (Int.mul_pos (by omega : 0 < w) (by omega : 0 < r))
  have diff : w * r * (r - w) ^ 2 - w * r * normSq p =
      w * (r - w) * r ^ 2 - (w + (r - w)) * (w * normSq p + (r - w) * w ^ 2) := by
    grind
  omega

/-- A component whose farthest point is more than √K behind the cut
    is final. There is no assumption that its walks move outwards. -/
theorem past_farthest {f : Int} (hk : 0 ≤ K) (hp : c.seen p)
    (bound : ∀ x, Reach (inside (Edge P K) c.seen) p x → normSq x ≤ f)
    (behind : ¬ SqrtSumLE t f K) (v : Point) :
    Reach (inside (Edge P K) c.seen) p v ↔ Reach (Edge P K) p v := by
  apply cutoff hp
  intro x y path edge
  apply Classical.byContradiction
  intro future
  have outside : ¬ SqrtSumLE t (normSq x) K := fun near =>
    behind (near.mono (normSq_nonneg _) hk (Int.le_refl _) (bound x path) (Int.le_refl _))
  exact Int.not_lt_of_ge edge.2.2.2 (retired outside (c.after y edge.2.1 future))

/-- Outward pointers are membership links. They need not be graph edges.
    Removing records behind the band preserves every lookup started in it. -/
theorem pointer_lookup {ptr : Point → Point → Prop} (hk : 0 ≤ K)
    (outward : ∀ x y, ptr x y → c.seen y ∧ normSq x ≤ normSq y)
    (hp : band c K p) (v : Point) :
    Reach (inside ptr (band c K)) p v ↔ Reach ptr p v := by
  apply cutoff hp
  intro x y path link
  have hx : band c K x := by
    cases path with
    | refl => exact hp
    | step _ last => exact last.2.2
  obtain ⟨hy, le⟩ := outward x y link
  exact ⟨hy, hx.2.mono (normSq_nonneg _) hk (Int.le_refl _) le (Int.le_refl _)⟩

/-- All unprocessed vertices and the scanned band are visible. -/
def visible (K : Int) (x : Point) : Prop := c.seen x → band c K x

/-- Replace the whole processed prefix by its component partition on the
    retained band. Keep all future edges, including cross-cut jumps. -/
def summary (K : Int) (x y : Point) : Prop :=
  (band c K x ∧ band c K y ∧ Reach (inside (Edge P K) c.seen) x y) ∨
  (Edge P K x y ∧ (¬ c.seen x ∨ ¬ c.seen y))

private theorem compress (start : visible c K p) (path : Reach (Edge P K) p q) :
    (¬ c.seen q ∧ Reach (summary c K) p q) ∨
    (c.seen q ∧ ∃ a, band c K a ∧ Reach (summary c K) p a ∧
      Reach (inside (Edge P K) c.seen) a q) := by
  induction path with
  | refl =>
    by_cases hp : c.seen p
    · exact .inr ⟨hp, p, start hp, .refl, .refl⟩
    · exact .inl ⟨hp, .refl⟩
  | @step x y _ edge ih =>
    rcases ih with ⟨future, path⟩ | ⟨seen, a, ha, head, tail⟩
    · have next := path.step (c := y) (Or.inr ⟨edge, Or.inl future⟩)
      by_cases hy : c.seen y
      · exact .inr ⟨hy, y, attachment c hy future (edge_symm _ _ _ _ edge), next, .refl⟩
      · exact .inl ⟨hy, next⟩
    · by_cases hy : c.seen y
      · exact .inr ⟨hy, a, ha, head, tail.step ⟨edge, seen, hy⟩⟩
      · have back : Reach (summary c K) p x :=
          head.step (.inl ⟨ha, attachment c seen hy edge, tail⟩)
        exact .inl ⟨hy, back.step (.inr ⟨edge, .inr hy⟩)⟩

/-- Excursions through the discarded interior may occur arbitrarily
    many times. Only the old partition on the band is needed. -/
theorem band_exact (start : visible c K p) (finish : visible c K q) :
    Reach (summary c K) p q ↔ Reach (Edge P K) p q := by
  constructor
  · intro path
    apply path.map id
    intro x y link
    rcases link with old | fresh
    · exact old.2.2.mono fun _ _ h => h.1
    · exact Reach.single fresh.1
  · intro path
    rcases compress c start path with ⟨_, h⟩ | ⟨seen, _, ha, head, tail⟩
    · exact h
    · exact head.step (.inl ⟨ha, finish seen, tail⟩)

end Sweep

/-! ## Threshold connectivity and Kruskal's scan (§2.4)

Each undirected edge is listed once in either orientation. Repetitions
are harmless. We use natural-number weights, for example exact squared
distances. No nonnegative square root has to be rounded to order them.
-/

namespace Kruskal

structure Link (α : Type) where
  a : α
  b : α
  w : Nat
  deriving DecidableEq

def Joins (u : Link α) (x y : α) : Prop :=
  (u.a = x ∧ u.b = y) ∨ (u.a = y ∧ u.b = x)

def graph (es : List (Link α)) (x y : α) : Prop :=
  ∃ u, u ∈ es ∧ Joins u x y

def threshold (es : List (Link α)) (k : Nat) (x y : α) : Prop :=
  ∃ u, u ∈ es ∧ u.w ≤ k ∧ Joins u x y

variable {u v : Link α} {es keep old todo pool : List (Link α)} {k : Nat}

private theorem graph_symm (es : List (Link α)) (a b : α) (h : graph es a b) :
    graph es b a := by
  obtain ⟨w, mem, joined⟩ := h
  exact ⟨w, mem, joined.symm⟩

private theorem threshold_symm (es : List (Link α)) (k : Nat)
    (a b : α) (h : threshold es k a b) : threshold es k b a := by
  obtain ⟨w, mem, le, joined⟩ := h
  exact ⟨w, mem, le, joined.symm⟩

private theorem oriented (symm : ∀ a b, e a b → e b a) (join : Joins u x y) :
    Reach e u.a u.b ↔ Reach e x y := by
  rcases join with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩
  · exact Iff.rfl
  · exact ⟨fun p => p.symm symm, fun p => p.symm symm⟩

private theorem graph_mono (sub : es ⊆ keep) (x y : α) (edge : graph es x y) :
    graph keep x y := by
  obtain ⟨w, mem, joined⟩ := edge
  exact ⟨w, sub mem, joined⟩

private theorem threshold_mono {j : Nat} (le : j ≤ k) (x y : α)
    (edge : threshold es j x y) : threshold es k x y := by
  obtain ⟨w, mem, short, joined⟩ := edge
  exact ⟨w, mem, Nat.le_trans short le, joined⟩

/-- A certificate for all jump limits at once. -/
structure Certificate (es keep : List (Link α)) : Prop where
  subset : keep ⊆ es
  replace : ∀ u, u ∈ es → Reach (threshold keep u.w) u.a u.b

theorem Certificate.exact (cert : Certificate es keep) (k : Nat) (x y : α) :
    Reach (threshold es k) x y ↔ Reach (threshold keep k) x y := by
  constructor
  · intro path
    apply path.map id
    rintro a b ⟨w, mem, le, join⟩
    exact (oriented (threshold_symm _ _) join).mp
      ((cert.replace w mem).mono (threshold_mono le))
  · intro path
    refine path.mono ?_
    rintro a b ⟨w, mem, le, join⟩
    exact ⟨w, cert.subset mem, le, join⟩

/-- Shorter replacement walks may themselves contain omitted edges.
    A strictly decreasing rank makes the recursion sound even for ties. -/
theorem descent (rank : Link α → Nat) (sub : keep ⊆ es)
    (reduce : ∀ u, u ∈ es → u ∉ keep →
      Reach (fun a b => ∃ v, v ∈ es ∧ rank v < rank u ∧ v.w ≤ u.w ∧ Joins v a b) u.a u.b) :
    Certificate es keep := by
  refine ⟨sub, ?_⟩
  have descend (n : Nat) (w : Link α) (r : rank w = n) (member : w ∈ es) :
      Reach (threshold keep w.w) w.a w.b := by
    induction n using Nat.strongRecOn generalizing w with
    | ind n ih =>
      by_cases h : w ∈ keep
      · exact Reach.single ⟨w, h, Nat.le_refl _, .inl ⟨rfl, rfl⟩⟩
      apply (reduce w member h).map id
      rintro a b ⟨v, mem, lower, le, join⟩
      exact (oriented (threshold_symm _ _) join).mp
        ((ih (rank v) (by omega) v rfl mem).mono (threshold_mono le))
  exact fun w mem => descend _ w rfl mem

/-- The first list is the forest already accepted, the second the input
    still to read, and the third the edges accepted from that input. -/
inductive Scan : List (Link α) → List (Link α) → List (Link α) → Prop
  | done (old) : Scan old [] []
  | accept {old todo out} (u : Link α)
      (new : ¬ Reach (graph old) u.a u.b)
      (next : Scan (u :: old) todo out) : Scan old (u :: todo) (u :: out)
  | reject {old todo out} (u : Link α)
      (known : Reach (graph old) u.a u.b)
      (next : Scan old todo out) : Scan old (u :: todo) out

theorem scan_exists (old todo : List (Link α)) : ∃ out, Scan old todo out := by
  induction todo generalizing old with
  | nil => exact ⟨[], .done old⟩
  | cons u todo ih =>
    by_cases known : Reach (graph old) u.a u.b
    · obtain ⟨out, next⟩ := ih old
      exact ⟨out, .reject u known next⟩
    · obtain ⟨out, next⟩ := ih (u :: old)
      exact ⟨u :: out, .accept u known next⟩

def Ordered (es : List (Link α)) : Prop := es.Pairwise (fun a b => a.w ≤ b.w)

/-- For every input edge, even a rejected one, there is a walk in the
    final forest of equally short or shorter edges. -/
theorem Scan.invariant (scan : Scan old todo keep) (sorted : Ordered todo)
    (earlier : ∀ u, u ∈ old → ∀ v, v ∈ todo → u.w ≤ v.w) :
    keep ⊆ todo ∧ ∀ u, u ∈ todo → Reach (threshold (old ++ keep) u.w) u.a u.b := by
  induction scan with
  | done => exact ⟨fun _ h => h, fun _ h => by cases h⟩
  | @reject old todo out u known _ ih =>
    obtain ⟨sub, paths⟩ := ih (List.pairwise_cons.mp sorted).2
      (fun a ha b hb => earlier a ha b (List.Mem.tail _ hb))
    refine ⟨List.subset_cons_of_subset _ sub, ?_⟩
    intro w mem
    rcases List.mem_cons.mp mem with rfl | later
    · refine known.mono ?_
      rintro x y ⟨v, hv, link⟩
      exact ⟨v, List.mem_append.mpr (.inl hv), earlier v hv _ List.mem_cons_self, link⟩
    · exact paths _ later
  | @accept old todo out u _ _ ih =>
    obtain ⟨first, rest⟩ := List.pairwise_cons.mp sorted
    have bound : ∀ a, a ∈ u :: old → ∀ b, b ∈ todo → a.w ≤ b.w := by
      intro a ha b hb
      rcases List.mem_cons.mp ha with rfl | past
      · exact first b hb
      · exact earlier a past b (List.Mem.tail _ hb)
    obtain ⟨sub, paths⟩ := ih rest bound
    refine ⟨List.cons_subset.mpr ⟨List.mem_cons_self, List.subset_cons_of_subset _ sub⟩, ?_⟩
    intro w mem
    rcases List.mem_cons.mp mem with rfl | later
    · exact Reach.single ⟨w, List.mem_append.mpr (.inr List.mem_cons_self),
        Nat.le_refl _, .inl ⟨rfl, rfl⟩⟩
    · refine (paths _ later).mono ?_
      rintro x y ⟨v, hv, le, link⟩
      refine ⟨v, ?_, le, link⟩
      simp only [List.mem_append, List.mem_cons] at hv ⊢
      exact hv.elim (fun h => h.elim (fun eq => .inr (.inl eq)) Or.inl)
        (fun mem => .inr (.inr mem))

theorem Scan.certificate (scan : Scan [] es keep) (sorted : Ordered es) :
    Certificate es keep := by
  obtain ⟨sub, replace⟩ := scan.invariant sorted (fun _ h => by cases h)
  exact ⟨sub, replace⟩

theorem Scan.threshold_iff (scan : Scan [] es keep) (sorted : Ordered es)
    (k : Nat) (x y : α) :
    Reach (threshold es k) x y ↔ Reach (threshold keep k) x y :=
  (scan.certificate sorted).exact k x y

/-- Keeping additional genuine edges cannot invalidate a certificate.
    This is the implication needed when a sparse geometric graph contains
    a minimum spanning tree. Containment itself is a geometric theorem. -/
theorem Certificate.enlarge (cert : Certificate es keep) {mid : List (Link α)}
    (included : keep ⊆ mid) (valid : mid ⊆ es) : Certificate es mid := by
  refine ⟨valid, ?_⟩
  intro u h
  refine (cert.replace u h).mono ?_
  rintro a b ⟨v, member, le, join⟩
  exact ⟨v, included member, le, join⟩

/-- An edge list on lattice points with exact squared lengths and all
    distinct pairs of vertices present. -/
structure Complete (P : Point → Prop) (es : List (Link Point)) : Prop where
  valid : ∀ u, u ∈ es → P u.a ∧ P u.b ∧ u.a ≠ u.b ∧ (u.w : Int) = distSq u.a u.b
  pairs : ∀ p q, P p → P q → p ≠ q → ∃ u, u ∈ es ∧ Joins u p q

theorem Complete.edge_iff {all : List (Link Point)} (full : Complete P all)
    (hk : 0 ≤ K) (p q : Point) :
    threshold all K.toNat p q ↔ Edge P K p q := by
  constructor
  · rintro ⟨u, mem, le, join⟩
    obtain ⟨ha, hb, ne, d⟩ := full.valid u mem
    have edge : Edge P K u.a u.b := ⟨ha, hb, ne, by omega⟩
    rcases join with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩
    · exact edge
    · exact edge_symm _ _ _ _ edge
  · rintro ⟨hp, hq, ne, close⟩
    obtain ⟨u, mem, join⟩ := full.pairs p q hp hq ne
    have d := (full.valid u mem).2.2.2
    refine ⟨u, mem, ?_, join⟩
    rcases join with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩
    · omega
    · rw [distSq_symm] at close
      omega

theorem Certificate.lattice_iff {all sparse : List (Link Point)}
    (cert : Certificate all sparse) (full : Complete P all)
    (hk : 0 ≤ K) (p q : Point) :
    Reach (Edge P K) p q ↔ Reach (threshold sparse K.toNat) p q := by
  rw [← cert.exact]
  exact ⟨fun path => path.mono fun a b => (full.edge_iff hk a b).mpr,
    fun path => path.mono fun a b => (full.edge_iff hk a b).mp⟩

/-! ### The exchange argument

For comparison with other spanning forests we need one exchange lemma.
Look at the *last* exit from the old component in a competing walk.
After inserting the proposed edge, that exit edge can be removed.
This proof allows the competing walk to repeat edges.
-/

variable [DecidableEq α]

private theorem survives (mem : u ∈ old ++ pool) (ne : u ≠ v) :
    u ∈ old ++ pool.erase v := by
  rw [List.mem_append] at mem ⊢
  exact mem.imp_right (List.mem_erase_of_ne ne).mpr

private theorem last_exit (path : Reach (graph (old ++ pool)) s x)
    (outside : ¬ Reach (graph old) s x) :
    ∃ v, v ∈ pool ∧ ∃ a b, Joins v a b ∧ Reach (graph old) s a ∧
      ¬ Reach (graph old) s b ∧ Reach (graph (old ++ pool.erase v)) b x := by
  induction path with
  | refl => exact False.elim (outside .refl)
  | @step y z _ edge ih =>
    obtain ⟨u, mem, join⟩ := edge
    by_cases hy : Reach (graph old) s y
    · have fresh : u ∈ pool := (List.mem_append.mp mem).resolve_left
        fun prior => outside (hy.step ⟨u, prior, join⟩)
      exact ⟨u, fresh, y, z, join, hy, outside, .refl⟩
    obtain ⟨v, hv, a, b, exit, ha, hb, tail⟩ := ih hy
    have ne : u ≠ v := by
      rintro rfl
      have touched : Reach (graph old) s u.a ∨ Reach (graph old) s u.b := by
        rcases exit with first | second
        · exact .inl (first.1.symm ▸ ha)
        · exact .inr (second.2.symm ▸ ha)
      rcases join with ⟨ay, bz⟩ | ⟨az, by'⟩
      · rw [ay, bz] at touched
        exact touched.elim hy outside
      · rw [az, by'] at touched
        exact touched.elim outside hy
    exact ⟨v, hv, a, b, exit, ha, hb, tail.step ⟨u, survives mem ne, join⟩⟩

private theorem exchange (new : ¬ Reach (graph old) u.a u.b)
    (path : Reach (graph (old ++ pool)) u.a u.b) :
    ∃ v, v ∈ pool ∧ ¬ Reach (graph old) v.a v.b ∧
      ∀ x y, Reach (graph (old ++ pool)) x y →
        Reach (graph ((u :: old) ++ pool.erase v)) x y := by
  obtain ⟨v, hv, a, b, join, ha, hb, tail⟩ := last_exit path new
  have separate : ¬ Reach (graph old) v.a v.b := fun p =>
    hb (ha.trans ((oriented (graph_symm _) join).mp p))
  let updated := (u :: old) ++ pool.erase v
  have sub : old ++ pool.erase v ⊆ updated := fun _ h => List.Mem.tail _ h
  have start : Reach (graph updated) u.a a :=
    ha.mono (graph_mono ((List.subset_append_left _ _).trans sub))
  have finish : Reach (graph updated) b u.b := tail.mono (graph_mono sub)
  have direct : graph updated u.a u.b := ⟨u, List.mem_cons_self, .inl ⟨rfl, rfl⟩⟩
  have bypass : Reach (graph updated) v.a v.b :=
    (oriented (graph_symm _) join).mpr
      (((start.symm (graph_symm _)).step direct).trans (finish.symm (graph_symm _)))
  refine ⟨v, hv, separate, ?_⟩
  intro x y p
  apply p.map id
  rintro i j ⟨w, mem, orientedEdge⟩
  by_cases h : w = v
  · subst w
    exact (oriented (graph_symm _) orientedEdge).mp bypass
  · exact Reach.single ⟨w, sub (survives mem h), orientedEdge⟩

/-- Match each selected edge to a separate occurrence of a competing
    edge at least as heavy. This works for every monotone rescaling of
    the weights, including ordering lengths by their squares. -/
inductive Matching : List (Link α) → List (Link α) → Prop
  | done (pool) : Matching [] pool
  | take {u v : Link α} {out pool}
      (member : v ∈ pool) (le : u.w ≤ v.w)
      (tail : Matching out (pool.erase v)) : Matching (u :: out) pool

/-- Spanning means that the subgraph connects both endpoints of every
    original edge. It allows disconnected input. -/
structure Spans (es pool : List (Link α)) : Prop where
  subset : pool ⊆ es
  connects : ∀ u, u ∈ es → Reach (graph pool) u.a u.b

omit [DecidableEq α] in
theorem Spans.reach_iff (spans : Spans es keep) (x y : α) :
    Reach (graph es) x y ↔ Reach (graph keep) x y := by
  refine ⟨?_, fun path => path.mono (graph_mono spans.subset)⟩
  intro path
  apply path.map id
  rintro a b ⟨u, mem, join⟩
  exact (oriented (graph_symm _) join).mp (spans.connects u mem)

omit [DecidableEq α] in
theorem Certificate.spans (cert : Certificate es keep) : Spans es keep := by
  refine ⟨cert.subset, ?_⟩
  intro w mem
  refine (cert.replace _ mem).mono ?_
  rintro x y ⟨v, hv, _, join⟩
  exact ⟨v, hv, join⟩

private theorem Scan.match (scan : Scan old todo keep) (sorted : Ordered todo)
    (cover : ∀ u, u ∈ todo → Reach (graph (old ++ pool)) u.a u.b)
    (pending : ∀ v, v ∈ pool → v ∈ todo ∨ Reach (graph old) v.a v.b) :
    Matching keep pool := by
  induction scan generalizing pool with
  | done => exact .done _
  | @reject old todo out u known _ ih =>
    refine ih (List.pairwise_cons.mp sorted).2
      (fun w hw => cover w (List.Mem.tail _ hw)) ?_
    intro v mem
    rcases pending v mem with ahead | prior
    · rcases List.mem_cons.mp ahead with rfl | later
      · exact .inr known
      · exact .inl later
    · exact .inr prior
  | @accept old todo out u new _ ih =>
    obtain ⟨v, hv, separate, replace⟩ := exchange new (cover u List.mem_cons_self)
    obtain ⟨first, rest⟩ := List.pairwise_cons.mp sorted
    have light : u.w ≤ v.w := by
      rcases List.mem_cons.mp ((pending v hv).resolve_right separate) with rfl | later
      · exact Nat.le_refl _
      · exact first v later
    refine .take hv light (ih rest ?_ ?_)
    · intro w hw
      exact replace _ _ (cover w (List.Mem.tail _ hw))
    · intro w hw
      rcases pending w (List.mem_of_mem_erase hw) with ahead | prior
      · rcases List.mem_cons.mp ahead with rfl | later
        · exact .inr (Reach.single ⟨w, List.mem_cons_self, .inl ⟨rfl, rfl⟩⟩)
        · exact .inl later
      · exact .inr (prior.mono (graph_mono fun _ h => List.Mem.tail _ h))

theorem Scan.dominates (scan : Scan [] es keep) (sorted : Ordered es)
    (spans : Spans es pool) : Matching keep pool :=
  scan.match sorted spans.connects (fun _ mem => .inl (spans.subset mem))

theorem Matching.length_le (m : Matching keep pool) : keep.length ≤ pool.length := by
  induction m with
  | done => exact Nat.zero_le _
  | take mem _ _ ih =>
    have := List.length_pos_of_mem mem
    rw [List.length_erase_of_mem mem] at ih
    rw [List.length_cons]
    omega

/-- In an undirected forest, removing any edge disconnects its endpoints. -/
def Forest (es : List (Link α)) : Prop :=
  ∀ u, u ∈ es → ¬ Reach (graph (es.erase u)) u.a u.b

private theorem Spans.remove (spans : Spans es keep) (u : Link α)
    (bypass : Reach (graph (keep.erase u)) u.a u.b) : Spans es (keep.erase u) := by
  refine ⟨fun _ h => spans.subset (List.mem_of_mem_erase h), ?_⟩
  intro w mem
  apply (spans.connects w mem).map id
  rintro a b ⟨v, hv, join⟩
  by_cases same : v = u
  · subst v
    exact (oriented (graph_symm _) join).mp bypass
  · exact Reach.single ⟨v, (List.mem_erase_of_ne same).mpr hv, join⟩

theorem Scan.forest (scan : Scan [] es keep) (sorted : Ordered es) : Forest keep := by
  intro u mem bypass
  have smaller := (scan.certificate sorted).spans.remove u bypass
  have le := (scan.dominates sorted smaller).length_le
  have := List.length_pos_of_mem mem
  rw [List.length_erase_of_mem mem] at le
  omega

/-! The weights used to order the edges need not be their additive
costs. In the plane, squared lengths order the edges, while the sum
usually uses lengths. We isolate the elementary laws of those costs so
the proof works for any such ordered sum. Natural-number costs give
one concrete instance without introducing real arithmetic.
-/

variable {β : Type} [Zero β] [Add β] [LE β]

/-- The order is reflexive and transitive. Edge costs are nonnegative,
    commute in a sum, and respect the ordering of the edge weights. -/
structure Costs (β : Type) [Zero β] [Add β] [LE β] where
  value : Nat → β
  refl : ∀ a : β, a ≤ a
  trans : ∀ {a b c : β}, a ≤ b → b ≤ c → a ≤ c
  nonnegative : ∀ n a, a ≤ value n + a
  swap : ∀ m n a, value m + (value n + a) = value n + (value m + a)
  monotone : ∀ {m n : Nat} {a b : β}, m ≤ n → a ≤ b → value m + a ≤ value n + b

/-- Replacing a heavier edge by a lighter one strictly improves the cost. -/
def Costs.Strict (price : Costs β) : Prop :=
  ∀ m n, m < n → ∀ a, ¬ price.value n + a ≤ price.value m + a

def Costs.natural : Costs Nat where
  value := id
  refl := Nat.le_refl
  trans := Nat.le_trans
  nonnegative _ _ := Nat.le_add_left _ _
  swap _ _ _ := by simp only [id]; omega
  monotone := Nat.add_le_add

omit [DecidableEq α] in
theorem Costs.natural_strict : Costs.natural.Strict := by
  intro a b lt x
  change ¬ b + x ≤ a + x
  omega

def cost (price : Costs β) (es : List (Link α)) : β :=
  (es.map fun v => price.value v.w).sum

variable {price : Costs β}

omit [DecidableEq α] in
private theorem cost_cons (price : Costs β) (u : Link α) (es : List (Link α)) :
    cost price (u :: es) = price.value u.w + cost price es := by
  simp [cost]

omit [DecidableEq α] in
private theorem cost_nonneg (price : Costs β) (es : List (Link α)) :
    0 ≤ cost price es := by
  induction es with
  | nil => exact price.refl _
  | cons u us ih =>
    rw [cost_cons]
    exact price.trans ih (price.nonnegative _ _)

omit [DecidableEq α] in
private theorem cost_perm (price : Costs β) (same : es.Perm keep) :
    cost price es = cost price keep := by
  induction same with
  | nil => rfl
  | cons _ _ ih => rw [cost_cons, cost_cons, ih]
  | swap => simp only [cost_cons]; exact price.swap _ _ _
  | trans _ _ a b => exact a.trans b

private theorem cost_erase (price : Costs β) (h : u ∈ es) :
    cost price es = price.value u.w + cost price (es.erase u) :=
  (cost_perm price (List.perm_cons_erase h)).trans (cost_cons _ _ _)

theorem Matching.cost_le (m : Matching keep pool) (price : Costs β) :
    cost price keep ≤ cost price pool := by
  induction m with
  | done => exact cost_nonneg _ _
  | take mem le _ ih =>
    rw [cost_cons, cost_erase price mem]
    exact price.monotone le ih

/-- Minimum among all spanning forests of the given graph. -/
structure MSF (price : Costs β) (es keep : List (Link α)) : Prop where
  spans : Spans es keep
  forest : Forest keep
  least : ∀ other, Spans es other → Forest other → cost price keep ≤ cost price other

theorem Scan.minimum (scan : Scan [] es keep) (sorted : Ordered es)
    (price : Costs β) : MSF price es keep where
  spans := (scan.certificate sorted).spans
  forest := scan.forest sorted
  least _ other _ := (scan.dominates sorted other).cost_le price

/-- Removing redundant edges never increases the cost. -/
private theorem trim (price : Costs β) (spans : Spans es pool) :
    ∃ tree, Spans es tree ∧ Forest tree ∧ cost price tree ≤ cost price pool := by
  have reduce (n : Nat) (xs : List (Link α)) (len : xs.length = n) (h : Spans es xs) :
      ∃ tree, Spans es tree ∧ Forest tree ∧ cost price tree ≤ cost price xs := by
    induction n using Nat.strongRecOn generalizing xs with
    | ind n ih =>
      by_cases cycle : ∃ u, u ∈ xs ∧ Reach (graph (xs.erase u)) u.a u.b
      · obtain ⟨u, mem, bypass⟩ := cycle
        have shorter : (xs.erase u).length < n := by
          have := List.length_pos_of_mem mem
          rw [List.length_erase_of_mem mem]
          omega
        obtain ⟨tree, covers, acyclic, price_le⟩ := ih _ shorter _ rfl (h.remove u bypass)
        refine ⟨tree, covers, acyclic, ?_⟩
        rw [cost_erase price mem]
        exact price.trans price_le (price.nonnegative _ _)
      · exact ⟨xs, h, fun u mem bypass => cycle ⟨u, mem, bypass⟩, price.refl _⟩
  exact reduce _ pool rfl spans

/-- The threshold property also holds for an arbitrary minimum spanning
    forest when the price strictly respects the order of the jump lengths.
    If a short edge had no short replacement, exchange it for a heavier
    edge in a competing walk, then remove any redundant edges. -/
theorem MSF.certificate (msf : MSF price es keep)
    (strict : price.Strict) : Certificate es keep := by
  refine ⟨msf.spans.subset, ?_⟩
  intro u mem
  let short := keep.filter (fun v => decide (v.w ≤ u.w))
  have member (v : Link α) : v ∈ short ↔ v ∈ keep ∧ v.w ≤ u.w := by
    simp [short]
  apply Classical.byContradiction
  intro missing
  have separate : ¬ Reach (graph short) u.a u.b := by
    intro path
    apply missing
    refine path.mono ?_
    rintro a b ⟨v, hv, join⟩
    exact ⟨v, ((member v).mp hv).1, ((member v).mp hv).2, join⟩
  have path := (msf.spans.connects u mem).mono
    (graph_mono (List.subset_append_right short keep))
  obtain ⟨v, hv, outside, swap⟩ := exchange separate path
  have heavy : u.w < v.w := Nat.lt_of_not_ge fun le =>
    outside (Reach.single ⟨v, (member v).mpr ⟨hv, le⟩, .inl ⟨rfl, rfl⟩⟩)
  have sub : (u :: short) ++ keep.erase v ⊆ u :: keep.erase v := by
    intro w hw
    rw [List.cons_append, List.mem_cons, List.mem_append] at hw
    rcases hw with first | nearby | rest
    · exact List.mem_cons.mpr (.inl first)
    · obtain ⟨present, le⟩ := (member _).mp nearby
      have ne : w ≠ v := by rintro rfl; omega
      exact List.Mem.tail _ ((List.mem_erase_of_ne ne).mpr present)
    · exact List.Mem.tail _ rest
  have alternative : Spans es (u :: keep.erase v) := by
    refine ⟨List.cons_subset.mpr ⟨mem,
      fun _ h => msf.spans.subset (List.mem_of_mem_erase h)⟩, ?_⟩
    intro w hw
    have pathW := (msf.spans.connects w hw).mono
      (graph_mono (List.subset_append_right short keep))
    exact (swap _ _ pathW).mono (graph_mono sub)
  obtain ⟨tree, spans, forest, le⟩ := trim price alternative
  have lower := price.trans (msf.least tree spans forest) le
  rw [cost_cons, cost_erase price hv] at lower
  exact strict _ _ heavy _ lower

theorem MSF.threshold_iff (msf : MSF price es keep)
    (strict : price.Strict) (k : Nat) (x y : α) :
    Reach (threshold es k) x y ↔ Reach (threshold keep k) x y :=
  (msf.certificate strict).exact k x y

end Kruskal

/-- A rectangular cutoff on the lattice (§2.4). -/
def box (lo hi p : Point) : Prop :=
  (lo.1 ≤ p.1 ∧ p.1 ≤ hi.1) ∧ (lo.2 ≤ p.2 ∧ p.2 ≤ hi.2)

/-- If the component in the closed box stays at least floor(√K) lattice
    units from every face, no jump can land at an omitted point. -/
theorem box_cutoff {lo hi p : Point} (hk : 0 ≤ K) (start : box lo hi p)
    (safe : ∀ q, Reach (inside (Edge P K) (box lo hi)) p q →
      let c := (Grid.floorRoot K.toNat : Int)
      box (lo.1 + c, lo.2 + c) (hi.1 - c, hi.2 - c) q) (v : Point) :
    Reach (inside (Edge P K) (box lo hi)) p v ↔ Reach (Edge P K) p v := by
  apply cutoff start
  intro x y path jump
  have margin := safe x path
  have bound := bounds_of_distSq (Int.natCast_nonneg _) (Grid.margin_spec hk).2 jump.2.2.2
  simp only [box] at margin ⊢
  omega

end TileOp.Background
