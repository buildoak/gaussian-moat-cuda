import Layers

/-!
Checking proposed layers. All possible destinations are tested, including
even norms. Most can be ruled out by a divisor. The others must pass a
membership check. Only the short lists require prime certificates, except for X when allowed.
A common two-colouring keeps the fronts apart except at M.
-/

namespace TileOp.Bypass
open Radial Lucas

def deltas : List Point :=
  (Local.box 6).filter fun d => decide (d ≠ (0, 0) ∧ Local.norm d ≤ 36)

theorem deltas_len : deltas.length = 112 := by decide +kernel

variable {p q : Point} {i k : Nat}

private theorem offset_mem (near : Near p q) : Local.offset p q ∈ deltas := by
  have b := bounds_of_distSq (p := q) (q := p) (K := 36) (C := 6)
    (by decide) (by decide) (by rw [distSq_symm]; exact near.2)
  rw [deltas, List.mem_filter, decide_eq_true_eq, Local.offset_norm]
  refine ⟨?_, ?_, near.2⟩
  · rw [Local.box, List.mem_flatMap]
    exact ⟨_, (Local.axis_mem _ _).mpr b.1,
      List.mem_map.mpr ⟨_, (Local.axis_mem _ _).mpr b.2, rfl⟩⟩
  · intro same
    have x := congrArg Prod.fst same
    have y := congrArg Prod.snd same
    dsimp [Local.offset] at x y
    exact near.1 (Prod.ext (by omega) (by omega))

def proper (q : Point) (d : Nat) : Bool :=
  let n := (normSq q).toNat
  decide (q.1 ≠ 0 ∧ q.2 ≠ 0 ∧ 1 < d ∧ d < n ∧ d ∣ n)

theorem reject {d : Nat} (ok : proper q d = true) : ¬ GPrime q := by
  obtain ⟨x, y, lo, hi, div⟩ := of_decide_eq_true ok
  rintro (⟨_, _, prime⟩ | ⟨axis, _⟩ | ⟨axis, _⟩)
  · exact (prime.2 d div).elim (Nat.ne_of_gt lo) (Nat.ne_of_lt hi)
  · exact x axis
  · exact y axis

private def exception (extra : Bool) (p : Point) : Bool :=
  extra && decide (p = X)

private theorem from_exception {extra : Bool} (ok : exception extra p = true) :
    vertices extra p := by
  obtain ⟨hx, hp⟩ := (Bool.and_eq_true _ _).mp ok
  subst extra
  exact Or.inr (of_decide_eq_true hp)

private theorem from_prime (extra : Bool) (hp : GPrime p) : vertices extra p := by
  cases extra with
  | false => exact hp
  | true => exact Or.inl hp

private theorem reject_other {extra : Bool} {d : Nat}
    (ok : (proper q d && !exception extra q) = true) : ¬ vertices extra q := by
  obtain ⟨a, b⟩ := (Bool.and_eq_true _ _).mp ok
  cases extra with
  | false => exact reject a
  | true =>
    rintro (prime | rfl)
    · exact reject a prime
    · contradiction

variable {extra : Bool} {mid : Point}

/-- Same encoding as TileOp.Detour. A four-bit 15 introduces a 25-bit
    divisor. Zero requests a test of the destination instead. -/
private def read (v : Nat) : Nat :=
  if v % 16 = 15 then (v / 16) % 33554432 else v % 16

private def rest (v : Nat) : Nat :=
  if v % 16 = 15 then v / 536870912 else v / 16

def test (extra : Bool) (p : Point) (f : Point → Bool) : List Point → Nat → Bool
  | [], _ => true
  | d :: ds, v =>
    let q := Local.move p d
    (if read v = 0 then f q else proper q (read v) && !exception extra q) &&
      test extra p f ds (rest v)

private theorem test_sound {ds : List Point} {v : Nat} {f : Point → Bool}
    (ok : test extra p f ds v = true) (member : vertices extra q) (atStep : Local.offset p q ∈ ds) :
    f q = true := by
  induction ds generalizing v with
  | nil => contradiction
  | cons d ds ih =>
    rw [test, Bool.and_eq_true] at ok
    rcases List.mem_cons.mp atStep with rfl | later
    · have here := ok.1
      rw [Local.move_offset] at here
      split at here
      · exact here
      · exact False.elim (reject_other here member)
    · exact ih ok.2 later

def certified (extra : Bool) : List Point → List Prime → Bool
  | [], cs => cs.isEmpty
  | p :: ps, cs =>
    if exception extra p then certified extra ps cs
    else
      match cs with
      | [] => false
      | c :: tail =>
        decide (p.1 ≠ 0 ∧ p.2 ≠ 0 ∧ c.value = (normSq p).toNat) && certified extra ps tail

private theorem certified_sound {ps : List Point} {cs : List Prime}
    (ok : certified extra ps cs = true) (hp : p ∈ ps) : vertices extra p := by
  induction ps generalizing cs with
  | nil => contradiction
  | cons x xs ih =>
    rw [certified.eq_def] at ok
    dsimp only at ok
    split at ok
    · rcases List.mem_cons.mp hp with rfl | later
      · exact from_exception (by assumption)
      · exact ih ok later
    · cases cs with
      | nil => contradiction
      | cons c cs =>
        simp only [Bool.and_eq_true, decide_eq_true_eq] at ok
        rcases List.mem_cons.mp hp with rfl | later
        · obtain ⟨⟨a, b, eq⟩, _⟩ := ok
          exact from_prime extra (Or.inl ⟨a, b, eq ▸ c.certified⟩)
        · exact ih ok.2 later

/-- A neighbour of p must be prime. This definition allows p itself
    to be composite, which is essential for the question about X. -/
def Neighbour (p q : Point) := GPrime q ∧ Near p q

theorem neighbours (p : Point) (ps : List Point) (cs : List Prime) (v : Nat)
    (ok : test false p (fun q => decide (q ∈ ps)) deltas v = true)
    (present : certified false ps cs = true)
    (near : ps.all (fun q => decide (Near p q)) = true) :
    ∀ q, Neighbour p q ↔ q ∈ ps := by
  intro q
  exact ⟨fun h => of_decide_eq_true (test_sound ok h.1 (offset_mem h.2)),
    fun mem => ⟨certified_sound present mem, of_decide_eq_true (List.all_eq_true.mp near q mem)⟩⟩

variable {L R : Plan extra mid} {c : Point → Bool} {b : Bool} {d e : Nat}

def check (L : Plan extra mid) (i : Nat) : List Point → List Nat → Bool
  | [], [] => true
  | p :: ps, v :: vs =>
    test extra p (fun q => decide (Next L i p q)) deltas v && check L i ps vs
  | _, _ => false

private theorem check_sound {ps : List Point} {vs : List Nat}
    (ok : check L i ps vs = true) (hp : p ∈ ps) (edge : Edge (vertices extra) 36 p q) :
    Next L i p q := by
  induction ps generalizing vs with
  | nil => contradiction
  | cons x xs ih =>
    cases vs with
    | nil => contradiction
    | cons v vs =>
      rw [check, Bool.and_eq_true] at ok
      rcases List.mem_cons.mp hp with rfl | later
      · exact of_decide_eq_true (test_sound ok.1 edge.2.1 (offset_mem edge.2.2))
      · exact ih ok.2 later

structure Cell (L : Plan extra mid) (c : Point → Bool) (b : Bool) (i : Nat) : Prop where
  shade : ∀ p ∈ L.front i, p = mid ∨ c p = b
  within : ∀ p ∈ L.road i, p ∈ L.front i
  admissible : ∀ p ∈ L.road i, vertices extra p
  distinct : (L.road i).Nodup

structure Row (L : Plan extra mid) (c : Point → Bool) (b : Bool) (i : Nat) : Prop extends Cell L c b i where
  step : ∀ p ∈ L.front i, ∀ q, Edge (vertices extra) 36 p q → Next L i p q
  early : mid ∉ L.front i
  count : ∀ p ∈ L.road i, L.weight i p = tally p (L.weight (i + 1)) (L.road (i + 1))

def cellOk (L : Plan extra mid) (c : Point → Bool) (b : Bool) (i : Nat) (cs : List Prime) : Bool :=
  (L.front i).all (fun p => decide (p = mid ∨ c p = b)) &&
  (L.road i).all (fun p => decide (p ∈ L.front i)) &&
  certified extra (L.road i) cs && decide (L.road i).Nodup

private theorem cell_sound {cs : List Prime} (ok : cellOk L c b i cs = true) :
    Cell L c b i := by
  simp only [cellOk, Bool.and_eq_true, List.all_eq_true, decide_eq_true_eq] at ok
  exact ⟨ok.1.1.1, ok.1.1.2, fun _ hp => certified_sound ok.1.2 hp, ok.2⟩

/-- Chunking only controls the memory used by a single kernel check. -/
def Covered (L : Plan extra mid) (i : Nat) (ps : List Point) :=
  ∀ p ∈ ps, ∀ q, Edge (vertices extra) 36 p q → Next L i p q

theorem cover {ps : List Point} (vs : List Nat) (ok : check L i ps vs = true) :
    Covered L i ps :=
  fun _ hp _ e => check_sound ok hp e

theorem combine {ps qs : List Point} (left : Covered L i ps) (right : Covered L i qs) :
    Covered L i (ps ++ qs) := by
  intro p hp
  exact (List.mem_append.mp hp).elim (left p) (right p)

def lookupWeight (p : Point) : List (Point × Nat) → Nat
  | [] => 0
  | (q, n) :: tail => if p = q then n else lookupWeight p tail

def rowOk (L : Plan extra mid) (c : Point → Bool) (b : Bool) (i : Nat) (cs : List Prime) : Bool :=
  cellOk L c b i cs && decide (mid ∉ L.front i) &&
  (L.road i).all (fun p => decide (L.weight i p = tally p (L.weight (i + 1)) (L.road (i + 1))))

def Partial (L : Plan extra mid) (c : Point → Bool) (b : Bool) (k : Nat) :=
  ∀ i, i < k → Row L c b i

theorem begin_check (L : Plan extra mid) (c : Point → Bool) (b : Bool) : Partial L c b 0 := by
  intro i hi
  omega

theorem extend (prior : Partial L c b k) (cs : List Prime)
    (pass : Covered L k (L.front k)) (ok : rowOk L c b k cs = true) : Partial L c b (k + 1) := by
  intro i hi
  rcases Nat.eq_or_lt_of_le (Nat.le_of_lt_succ hi) with rfl | lt
  · simp only [rowOk, Bool.and_eq_true, List.all_eq_true, decide_eq_true_eq] at ok
    exact ⟨cell_sound ok.1.1, pass, ok.1.2, ok.2⟩
  · exact prior i lt

structure Complete (L : Plan extra mid) (c : Point → Bool) (b : Bool) (d : Nat) : Prop where
  sound : Sound L d
  shade : ∀ i, i ≤ d → ∀ p ∈ L.front i, p = mid ∨ c p = b

theorem finish (prior : Partial L c b d) (cs : List Prime)
    (ok : cellOk L c b d cs = true) (last : L.road d = [mid]) (unit : L.weight d mid = 1) :
    Complete L c b d := by
  have cell : ∀ i, i ≤ d → Cell L c b i := by
    intro i hi
    rcases Nat.eq_or_lt_of_le hi with rfl | lt
    · exact cell_sound ok
    · exact (prior i lt).toCell
  exact ⟨⟨fun i lt => (prior i lt).step, fun i lt => (prior i lt).early,
    fun i hi => (cell i hi).within, fun i hi => (cell i hi).admissible,
    fun i hi => (cell i hi).distinct, fun i lt => (prior i lt).count,
    last, unit⟩, fun i hi => (cell i hi).shade⟩

theorem separated (l : Complete L c false d) (r : Complete R c true e) : MeetOnly L d R e := by
  intro p i j hi hj left right
  rcases l.shade _ hi _ left with eq | a
  · exact eq
  rcases r.shade _ hj _ right with eq | b
  · exact eq
  · exact False.elim (Bool.false_ne_true (a.symm.trans b))

end TileOp.Bypass
