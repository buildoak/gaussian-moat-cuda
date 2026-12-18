import Step49Walk
import TileOp.Local

/-!
# Checking the sheets

Try all 128 displacements, including those that change colour on
a chessboard. Reject an off-axis landing with a proper divisor of
its norm. Zero in place of a divisor requests the sheet test or
exclusion of the one missing prime. Each divisor gets 26 bits.
Only the entries on the short lists take a Lucas certificate.
-/

namespace TileOp.Step49
open Radial Lucas

variable {L : Sheets} {p q : Point} {i k : Nat}

def offsets : List Point :=
  (Local.box 6).filter fun d => decide (d ≠ (0,0) ∧ Local.norm d ≤ 40)

theorem how_many : offsets.length = 128 := by decide +kernel

private theorem covered (near : Near p q) : Local.offset p q ∈ offsets := by
  have b := bounds_of_distSq (p := q) (q := p) (K := 40) (C := 6)
    (by decide) (by decide) (by rw [distSq_symm]; exact near.2)
  rw [offsets, List.mem_filter, decide_eq_true_eq, Local.offset_norm]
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

private theorem composite {d : Nat} (ok : proper q d = true) : ¬ GPrime q := by
  obtain ⟨x,y,lo,hi,div⟩ := of_decide_eq_true ok
  rintro (⟨_,_,prime⟩ | ⟨axis,_⟩ | ⟨axis,_⟩)
  · exact (prime.2 d div).elim (Nat.ne_of_gt lo) (Nat.ne_of_lt hi)
  · exact x axis
  · exact y axis

def test (L : Sheets) (i : Nat) (p : Point) : List Point → Nat → Bool
  | [], v => decide (v = 0)
  | d::ds, v =>
    let q := Local.move p d
    (if v % 67108864 = 0 then decide (q = Z ∨ Next L i p q)
     else proper q (v % 67108864)) && test L i p ds (v / 67108864)

private theorem tested {ds : List Point} {v : Nat} (ok : test L i p ds v = true)
    (edge : Edge Allowed 40 p q) (atStep : Local.offset p q ∈ ds) : Next L i p q := by
  induction ds generalizing v with
  | nil => contradiction
  | cons d ds ih =>
    rw [test, Bool.and_eq_true] at ok
    rcases List.mem_cons.mp atStep with rfl | later
    · have here := ok.1
      rw [Local.move_offset] at here
      split at here
      · exact (of_decide_eq_true here).resolve_left edge.2.1.2
      · exact False.elim (composite here edge.2.1.1)
    · exact ih ok.2 later

def tests (L : Sheets) (i : Nat) : List Point → List Nat → Bool
  | [], [] => true
  | p::ps, v::vs => test L i p offsets v && tests L i ps vs
  | _, _ => false

def Checked (L : Sheets) (i : Nat) (ps : List Point) :=
  ∀ p ∈ ps, ∀ q, Edge Allowed 40 p q → Next L i p q

theorem check {ps : List Point} (vs : List Nat) (ok : tests L i ps vs = true) :
    Checked L i ps := by
  intro p hp q e
  induction ps generalizing vs with
  | nil => contradiction
  | cons a ps ih =>
    cases vs with
    | nil => contradiction
    | cons v vs =>
      rw [tests, Bool.and_eq_true] at ok
      rcases List.mem_cons.mp hp with rfl | later
      · exact tested ok.1 e (covered e.2.2)
      · exact ih _ ok.2 later

theorem join {ps qs : List Point} (left : Checked L i ps) (right : Checked L i qs) :
    Checked L i (ps ++ qs) := by
  intro p hp
  exact (List.mem_append.mp hp).elim (left p) (right p)

def Done (L : Sheets) (k : Nat) := ∀ i, i < k → Checked L i (L.front i)

theorem zero (L : Sheets) : Done L 0 := fun _ h => by omega

theorem extend (before : Done L k) (here : Checked L k (L.front k)) : Done L (k+1) := by
  intro i hi
  rcases Nat.eq_or_lt_of_le (Nat.le_of_lt_succ hi) with rfl | lt
  · exact here
  · exact before i lt

def certifyList : List Point → List Prime → Bool
  | [], [] => true
  | p::ps, c::cs => Walk.site 60000000 60032768 p c && decide (p ≠ Z ∧ p.1 ≤ 497) &&
    certifyList ps cs
  | _, _ => false

private theorem certified {ps : List Point} {cs : List Prime}
    (ok : certifyList ps cs = true) (hp : p ∈ ps) : Small p := by
  induction ps generalizing cs with
  | nil => contradiction
  | cons a ps ih =>
    cases cs with
    | nil => contradiction
    | cons c cs =>
      rw [certifyList, Bool.and_eq_true, Bool.and_eq_true] at ok
      rcases List.mem_cons.mp hp with rfl | later
      · exact ⟨Walk.site_sound ok.1.1, of_decide_eq_true ok.1.2⟩
      · exact ih ok.2 later

def lookup (p : Point) : List (Point × Nat) → Nat
  | [] => 0
  | (q,n)::xs => if p = q then n else lookup p xs

def book (front : Nat → List Point) (weights : Nat → List (Point × Nat)) : Sheets where
  front := front
  road := fun i => (weights i).map Prod.fst
  ways := fun i p => lookup p (weights i)

def rules (L : Sheets) (i : Nat) : Bool :=
  decide (L.road i).Nodup &&
  (L.road i).all (fun p => decide (p ∈ L.front i ∧ 0 < L.ways i p)) &&
  (decide (i = 49) ||
   (decide (Q ∉ L.front i) &&
    (L.road (i+1)).all (fun q => (L.road i).any fun p => decide (Near p q)) &&
    (L.road i).all (fun p =>
      decide (L.ways i p = ((choices L i p).map (L.ways (i+1))).sum))))

theorem sound (full : Done L 49) (cs : List Prime) (ok : certifyList (stops L) cs = true)
    (each : (List.range 50).all (rules L) = true)
    (head : L.road 0 = [P]) (tail : L.road 49 = [Q]) (last : L.ways 49 Q = 1) :
    Sound L := by
  simp only [rules, List.all_eq_true, List.mem_range, Bool.and_eq_true,
    Bool.or_eq_true, List.any_eq_true, decide_eq_true_eq] at each
  have next := fun (i : Nat) (hi : i < 49) =>
    (each i (by omega)).2.resolve_left (by omega)
  refine ⟨full, fun i hi => (next i hi).1.1, ?_, ?_, ?_, fun i hi => (next i hi).1.2, ?_,
    fun i hi => (next i hi).2, head, tail, last⟩
  · exact fun i hi p hp => ((each i (by omega)).1.2 p hp).1
  · intro i hi p hp
    exact certified ok (List.mem_flatMap.mpr ⟨i,List.mem_range.mpr (by omega),hp⟩)
  · exact fun i hi => (each i (by omega)).1.1
  · exact fun i hi p hp => ((each i (by omega)).1.2 p hp).2

end TileOp.Step49
