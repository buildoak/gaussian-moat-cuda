import Routes

/-!
One side of the search has two lists per layer. `front` is allowed
to overestimate the reachable set. Every step from a listed point
must stay in the same layer or go to an adjacent layer. The meeting point
first occurs at depth d. A walk that reaches it in d jumps must
therefore advance at every step.

The shorter list `road` contains the meeting point at depth d and is
closed backwards under those advances. Only road points are counted.
Each must be a genuine vertex of the chosen graph. In the prime graph
that requires a primality proof. The enlarged graph also accepts X.
-/

namespace TileOp.Bypass
open Radial

/-- Both search sides agree by type on the graph and meeting point. -/
structure Plan (extra : Bool) (mid : Point) where
  front : Nat → List Point
  road : Nat → List Point
  weight : Nat → Point → Nat

variable {extra : Bool} {mid : Point}

def Next (L : Plan extra mid) (i : Nat) (p q : Point) : Prop :=
  (q ∈ L.front (i - 1) ∨ q ∈ L.front i ∨ q ∈ L.front (i + 1)) ∧
  (q ∈ L.road (i + 1) → p ∈ L.road i)

instance (L : Plan extra mid) (i : Nat) (p q : Point) : Decidable (Next L i p q) := by
  unfold Next
  infer_instance

abbrev Near (p q : Point) := p ≠ q ∧ distSq p q ≤ 36

def tally (p : Point) (w : Point → Nat) : List Point → Nat
  | [] => 0
  | q :: qs => if Near p q then w q + tally p w qs else tally p w qs

structure Sound (L : Plan extra mid) (d : Nat) : Prop where
  step : ∀ i, i < d → ∀ p ∈ L.front i, ∀ q, Edge (vertices extra) 36 p q → Next L i p q
  early : ∀ i, i < d → mid ∉ L.front i
  within : ∀ i, i ≤ d → ∀ p ∈ L.road i, p ∈ L.front i
  admissible : ∀ i, i ≤ d → ∀ p ∈ L.road i, vertices extra p
  distinct : ∀ i, i ≤ d → (L.road i).Nodup
  count : ∀ i, i < d → ∀ p ∈ L.road i, L.weight i p =
    tally p (L.weight (i + 1)) (L.road (i + 1))
  last : L.road d = [mid]
  unit : L.weight d mid = 1

variable {L R : Plan extra mid} {d e i k : Nat} {p q : Point} {xs : Route}

/-- Either the step costs progress or it lands in the next layer. -/
theorem Sound.arrives (h : Sound L d) (hp : p ∈ L.front i) (walk : Walk (vertices extra) p q xs)
    (budget : i + xs.length ≤ d) : ∃ j, j ≤ i + xs.length ∧ q ∈ L.front j := by
  induction walk generalizing i with
  | stop => exact ⟨i, Nat.le_refl _, hp⟩
  | jump edge _ ih =>
    rw [List.length_cons] at budget ⊢
    have next := (h.step i (by omega) _ hp _ edge).1
    rcases next with before | here | after
    · obtain ⟨j, bound, mem⟩ := ih before (by omega)
      exact ⟨j, by omega, mem⟩
    · obtain ⟨j, bound, mem⟩ := ih here (by omega)
      exact ⟨j, by omega, mem⟩
    · obtain ⟨j, bound, mem⟩ := ih after (by omega)
      exact ⟨j, by omega, mem⟩

theorem Sound.late (h : Sound L d) (hp : p ∈ L.front i) (walk : Walk (vertices extra) p mid xs) :
    d ≤ i + xs.length := by
  by_cases lt : i + xs.length < d
  · obtain ⟨j, bound, mem⟩ := h.arrives hp walk (by omega)
    exact False.elim (h.early _ (by omega) mem)
  · omega

theorem Sound.advance (h : Sound L d) (hp : p ∈ L.front i)
    (edge : Edge (vertices extra) 36 p q) (walk : Walk (vertices extra) q mid xs) (budget : i + xs.length + 1 ≤ d) :
    q ∈ L.front (i + 1) := by
  rcases (h.step i (by omega) _ hp _ edge).1 with before | here | after
  · have := h.late before walk
    omega
  · have := h.late here walk
    omega
  · exact after

theorem Sound.on_road (h : Sound L d) (hp : p ∈ L.front i)
    (walk : Walk (vertices extra) p mid xs) (budget : i + xs.length ≤ d) : p ∈ L.road i := by
  induction xs generalizing i p with
  | nil =>
    cases walk
    have : i = d := by
      have lo := h.late hp (.stop (p := mid) (by assumption))
      simp only [List.length_nil] at budget lo
      omega
    rw [this, h.last]
    simp
  | cons step xs ih =>
    cases walk with
    | jump edge tail =>
      rw [List.length_cons] at budget
      have next := h.advance hp edge tail (by omega)
      exact (h.step i (by omega) _ hp _ edge).2 (ih next tail (by omega))

/-! ## Count routes by their first jump -/

private def Departure (extra : Bool) (mid p : Point) (k : Nat) (qs : List Point) (xs : Route) :=
  ∃ q ∈ qs, Near p q ∧ ∃ t, Fits (vertices extra) q mid k t ∧ (p, q) :: t = xs

private theorem departure_count (p : Point) (qs : List Point) (w : Point → Nat)
    (nd : qs.Nodup) (counts : ∀ q ∈ qs, Exactly (w q) (Fits (vertices extra) q mid k)) :
    Exactly (tally p w qs) (Departure extra mid p k qs) := by
  induction qs with
  | nil => exact Exactly.none (by simp [Departure])
  | cons q qs ih =>
    obtain ⟨absent, rest⟩ := List.nodup_cons.mp nd
    have others := ih rest (fun r hr => counts r (List.mem_cons_of_mem _ hr))
    rw [tally]
    by_cases near : Near p q
    · rw [if_pos near]
      have first := (counts q (by simp)).image (fun t => (p, q) :: t)
        (fun _ _ _ _ eq => (List.cons.inj eq).2)
      have dis : ∀ x, (∃ t, Fits (vertices extra) q mid k t ∧ (p, q) :: t = x) →
          ¬ Departure extra mid p k qs x := by
        rintro _ ⟨t, _, rfl⟩ ⟨r, hr, _, u, _, eq⟩
        have same : r = q := congrArg Prod.snd (List.cons.inj eq).1
        exact absent (same ▸ hr)
      apply (first.add others dis).congr
      intro x
      constructor
      · rintro (one | ⟨r, hr, a⟩)
        · exact ⟨q, by simp, near, one⟩
        · exact ⟨r, List.mem_cons_of_mem _ hr, a⟩
      · rintro ⟨r, hr, hn, a⟩
        rcases List.mem_cons.mp hr with rfl | tail
        · exact Or.inl a
        · exact Or.inr ⟨r, tail, hn, a⟩
    · rw [if_neg near]
      apply others.congr
      intro x
      constructor
      · rintro ⟨r, hr, a⟩
        exact ⟨r, List.mem_cons_of_mem _ hr, a⟩
      · rintro ⟨r, hr, hn, a⟩
        rcases List.mem_cons.mp hr with rfl | tail
        · exact False.elim (near hn)
        · exact ⟨r, tail, hn, a⟩

/-- The weight at a road point counts *all* continuations within the
    remaining budget, even though the recurrence uses only road points. -/
theorem Sound.exact (h : Sound L d) (hp : p ∈ L.road i) (budget : i + k = d) :
    Exactly (L.weight i p) (Fits (vertices extra) p mid k) := by
  induction k generalizing i p with
  | zero =>
    have eq : i = d := by omega
    subst i
    rw [h.last, List.mem_singleton] at hp
    subst p
    rw [h.unit]
    apply Exactly.one []
    intro x
    constructor
    · rintro rfl
      exact ⟨.stop (h.admissible d (Nat.le_refl _) _ (by rw [h.last]; simp)), rfl⟩
    · exact fun a => List.length_eq_zero_iff.mp a.2
  | succ k ih =>
    have now : i < d := by omega
    rw [h.count i now _ hp]
    apply (departure_count p (L.road (i + 1)) (L.weight (i + 1))
      (h.distinct (i + 1) (by omega)) (fun _ hq => ih hq (by omega))).congr
    intro xs
    constructor
    · rintro ⟨q, hq, near, t, ⟨walk, len⟩, rfl⟩
      exact ⟨.jump ⟨h.admissible i (by omega) _ hp, h.admissible _ (by omega) _ hq, near⟩ walk,
        congrArg Nat.succ len⟩
    · rintro ⟨walk, len⟩
      cases walk with
      | stop => contradiction
      | @jump _ q _ t edge tail =>
        rw [List.length_cons] at len
        have next := h.advance (h.within i (by omega) _ hp) edge tail (by omega)
        exact ⟨q, h.on_road next tail (by omega), edge.2.2, t, ⟨tail, by omega⟩, rfl⟩

/-! ## Meet in the middle -/

def MeetOnly (L : Plan extra mid) (d : Nat) (R : Plan extra mid) (e : Nat) :=
  ∀ p i j, i ≤ d → j ≤ e → p ∈ L.front i → p ∈ R.front j → p = mid

theorem via (l : Sound L d) (r : Sound R e) (meet : MeetOnly L d R e)
    (hp : p ∈ L.road 0) (hq : q ∈ R.road 0)
    (walk : Walk (vertices extra) p q xs) (budget : xs.length ≤ d + e) :
    ∃ a b, Fits (vertices extra) p mid d a ∧ Fits (vertices extra) q mid e b ∧ a ++ turn b = xs := by
  obtain ⟨z, a, b, left, right, rfl, len⟩ := walk.split (min d xs.length) (Nat.min_le_right _ _)
  rw [List.length_append] at budget len
  have back := right.turn
  have hl : 0 + a.length ≤ d := by omega
  have hr : 0 + (turn b).length ≤ e := by rw [turn_length]; omega
  have lp := l.within 0 (by omega) _ hp
  have rq := r.within 0 (by omega) _ hq
  obtain ⟨i, hi, pi⟩ := l.arrives lp left hl
  obtain ⟨j, hj, qj⟩ := r.arrives rq back hr
  have eq := meet z i j (by omega) (by omega) pi qj
  subst z
  have := l.late lp left
  have := r.late rq back
  exact ⟨a, turn b, ⟨left, by omega⟩, ⟨back, by omega⟩, by rw [turn_turn]⟩

/-- Every walk within the given budget must split into these exact
    lengths at the specified point, even if revisits are permitted. -/
def Forced (P : Point → Prop) (p q mid : Point) (d e : Nat) :=
  ∀ xs, Landings P p q xs → xs.length ≤ d + e →
    ∃ a b, Landings P p mid a ∧ Landings P mid q b ∧
      xs = a ++ b ∧ a.length = d ∧ b.length = e

theorem forced (l : Sound L d) (r : Sound R e) (meet : MeetOnly L d R e)
    (hp : p ∈ L.road 0) (hq : q ∈ R.road 0) : Forced (vertices extra) p q mid d e := by
  rintro _ ⟨w, hw, rfl⟩ budget
  rw [List.length_map] at budget
  obtain ⟨a, b, ha, hb, rfl⟩ := via l r meet hp hq hw budget
  exact ⟨_, _, ⟨a, ha.1, rfl⟩, ⟨turn b, hb.1.turn, rfl⟩, List.map_append,
    (List.length_map _).trans ha.2, by rw [List.length_map, turn_length, hb.2]⟩

/-- Exact distance and number of shortest walks, counted by landings. -/
def Answer (P : Point → Prop) (p q : Point) (distance number : Nat) :=
  (∀ xs, Landings P p q xs → distance ≤ xs.length) ∧
  (∃ xs, Landings P p q xs ∧ xs.length = distance) ∧
  Exactly number (fun xs => Landings P p q xs ∧ xs.length = distance)

theorem answer (l : Sound L d) (r : Sound R e) (meet : MeetOnly L d R e)
    (hp : p ∈ L.road 0) (hq : q ∈ R.road 0)
    (pos : 0 < L.weight 0 p * R.weight 0 q) :
    Answer (vertices extra) p q (d + e) (L.weight 0 p * R.weight 0 q) := by
  have left := l.exact hp (Nat.zero_add d)
  have right := r.exact hq (Nat.zero_add e)
  have counts : Exactly (L.weight 0 p * R.weight 0 q) (Fits (vertices extra) p q (d + e)) := by
    have inj : ∀ a b c t, Fits (vertices extra) p mid d a → Fits (vertices extra) p mid d c → Fits (vertices extra) q mid e b → Fits (vertices extra) q mid e t →
        a ++ turn b = c ++ turn t → a = c ∧ b = t := by
      intro a b c t ha hc _ _ eq
      have len := ha.2.trans hc.2.symm
      exact ⟨List.append_inj_left eq len,
        by simpa using congrArg turn (List.append_inj_right eq len)⟩
    apply (left.product right (fun a b => a ++ turn b) inj).congr
    intro ys
    constructor
    · rintro ⟨a, b, ha, hb, rfl⟩
      exact ⟨ha.1.append hb.1.turn, by rw [List.length_append, turn_length, ha.2, hb.2]⟩
    · intro fits
      exact via l r meet hp hq fits.1 (Nat.le_of_eq fits.2)
  have lands := count_landings counts
  refine ⟨?_, lands.exists_of_pos pos, lands⟩
  rintro _ ⟨steps, path, rfl⟩
  rw [List.length_map]
  by_cases short : steps.length ≤ d + e
  · obtain ⟨a, b, ha, hb, rfl⟩ := via l r meet hp hq path short
    rw [List.length_append, turn_length, ha.2, hb.2]
    exact Nat.le_refl _
  · omega

end TileOp.Bypass
