import Best

/-!
# Which landing could we have left out?

Number the start zero. To erase a landing, the two dots on either
side of it must be distinct and at most six units apart. Neither
endpoint can be erased. A walk of 1,426 jumps therefore gives 1,425
pairs to check. Only one pair passes.
-/

namespace TileOp.Enclosure.Price
open Radial FromRim FromRim.Wide

set_option Elab.async false
set_option maxRecDepth 8192
set_option maxHeartbeats 8000000

/-- The next landing has number i. Its predecessor is p. -/
private def choices (i : Nat) (p : Point) : List Point → List Nat
  | [] | [_] => []
  | q :: r :: xs =>
    let rest := choices (i+1) q (r :: xs)
    if p ≠ r ∧ distSq p r ≤ 36 then i :: rest else rest

private theorem later {i j : Nat} {p : Point} {xs : List Point}
    (h : j ∈ choices i p xs) : i ≤ j := by
  induction xs generalizing i p with
  | nil => simp [choices] at h
  | cons q xs ih =>
    cases xs with
    | nil => simp [choices] at h
    | cons r ys =>
      rw [choices] at h
      split at h
      · rcases List.mem_cons.mp h with eq|later
        · exact Nat.le_of_eq eq.symm
        · exact Nat.le_trans (Nat.le_succ _) (ih later)
      · exact Nat.le_trans (Nat.le_succ _) (ih h)

private theorem erasing {p q : Point} {n j : Nat} {xs : List Point} {r R : Int}
    (h : Walk.Checked 36 r R p n xs q) (inside : j+1 < n) (i : Nat) :
    Walk.Checked 36 r R p (n-1) (xs.eraseIdx j) q ↔ i+j ∈ choices i p xs := by
  induction h generalizing i j with
  | stop => omega
  | @jump p u q n xs edge tail ih =>
    cases xs with
    | nil =>
      have eq : 0 = n := tail.count
      omega
    | cons v ys =>
      rw [choices]
      cases j with
      | zero =>
        rw [List.eraseIdx_cons_zero,Nat.add_sub_cancel]
        have no : i ∉ choices (i+1) u (v :: ys) := fun m =>
          Nat.not_succ_le_self i (later m)
        split
        · rename_i jump
          refine ⟨fun _ => .head _,fun _ => ?_⟩
          cases tail with
          | jump _ rest => exact .jump ⟨edge.1,rest.first,jump⟩ rest
        · rename_i fail
          refine ⟨fun shorter => False.elim ?_,fun m => False.elim (no m)⟩
          cases shorter with
          | jump first _ => exact fail first.2.2
      | succ j =>
        have now := ih (j:=j) (by omega) (i+1)
        have diff : i+j.succ ≠ i := by omega
        have same : i+j.succ = (i+1)+j := by omega
        rw [List.eraseIdx_cons_succ]
        suffices Walk.Checked 36 r R p (n+1-1) (u :: (v :: ys).eraseIdx j) q ↔
            Walk.Checked 36 r R u (n-1) ((v :: ys).eraseIdx j) q by
          rw [this, now]
          split
          · rw [List.mem_cons,or_iff_right diff,same]
          · rw [same]
        cases n with
        | zero => omega
        | succ n =>
          constructor
          · intro reduced
            cases reduced with
            | jump _ t => exact t
          · intro reduced
            exact .jump edge reduced

private theorem one_choice :
    choices 1 runner (approach ++ middle :: journey) = [116] := by decide +kernel

theorem only_116 (i : Nat) (lo : 1 ≤ i) (hi : i < 1426) :
    Walk.Checked 36 66294129 66297531 runner 1425
      ((approach ++ middle :: journey).eraseIdx (i-1)) peak ↔ i = 116 := by
  have h := erasing (j:=i-1) whole (by omega) 1
  rw [one_choice,List.mem_singleton,show 1+(i-1) = i by omega] at h
  exact h

theorem shorter :
    Walk.Checked 36 66294129 66297531 runner 1425
      (approach.take 115 ++ middle :: journey) peak := by
  have h := (only_116 116 (by decide) (by decide)).mpr rfl
  have ok : 116 - 1 < approach.length := by rw [lead.count]; decide
  rw [List.eraseIdx_append_of_lt_length ok,List.eraseIdx_eq_take_drop_succ,
      List.drop_eq_nil_of_le (by rw [lead.count]; decide), List.append_nil] at h
  exact h

/-- Landings 115, 116 and 117. Number 116 was the join of the two searches. -/
theorem hinge :
    approach.drop 114 = [(39409735,53308694),common] ∧
    common = (39409739,53308690) ∧ middle = (39409741,53308694) ∧
    distSq (39409735,53308694) common = 32 ∧ distSq common middle = 20 ∧
    distSq (39409735,53308694) middle = 36 := by decide +kernel

/-- Of the 1,028 primes, these four can jump straight to landing 117. -/
def launches : List Point :=
  [(39409735,53308694),common,(39409740,53308691),(39409741,53308690)]

private theorem arrivals :
    (candidates.filter fun p => decide (p ≠ start ∧ p ≠ Below.second ∧
      p ≠ middle ∧ distSq p middle ≤ 36)) = launches := by decide +kernel

theorem launch_iff (p : Point) : p ∈ launches ↔ Other p ∧ Edge GPrime 36 p middle := by
  rw [← arrivals,List.mem_filter,candidate_iff,decide_eq_true_eq]
  constructor
  · rintro ⟨⟨site,prime⟩,a,b,c,d⟩
    exact ⟨⟨site,prime,a,b⟩,prime,three_starts.2.1.2.1,c,d⟩
  · rintro ⟨⟨site,prime,a,b⟩,_,_,c,d⟩
    exact ⟨⟨site,prime⟩,a,b,c,d⟩

private theorem room :
    ∀ p ∈ launches, 0 ≤ p.1 ∧ p.1 ≤ p.2 ∧ 66294373^2 ≤ normSq p ∧ normSq p ≤ 66294377^2 :=
  by decide +kernel

/-- The same last 1,309 jumps fit all three inner circles. -/
theorem finish {r R : Int} (lo : 66294371 ≤ r) (hi : r ≤ 66294373)
    (past : 66297531 ≤ R) :
    Walk.Checked 36 r R middle 1309 journey peak := by
  have lower := sq_mono (by omega : 0 ≤ r) (by omega : r ≤ 66294377)
  have upper := sq_mono (by decide) past
  have keep : ∀ p, Ring (Oct GPrime) 66294377 66297531 p → Ring (Oct GPrime) r R p :=
    fun _ site => ⟨site.1, Int.le_trans lower site.2.1, Int.le_trans site.2.2 upper⟩
  suffices ∀ {p n xs q}, Walk.Checked 36 66294377 66297531 p n xs q →
      Walk.Checked 36 r R p n xs q from this walk
  intro p n xs q h
  induction h with
  | stop site => exact .stop (keep _ site)
  | jump edge _ ih => exact .jump ⟨keep _ edge.1,ih.first,edge.2.2⟩ ih

/-- All four launches are in all three collars. -/
theorem four {p : Point} (m : p ∈ launches) {r R : Int}
    (lo : 66294371 ≤ r) (hi : r ≤ 66294373)
    (past : 66297531 ≤ R) (stop : R ≤ 66297536) :
    Other p ∧ Inner GPrime 36 r R p ∧ Outer GPrime 36 r R peak ∧
    Walk.Checked 36 r R p 1310 (middle :: journey) peak := by
  obtain ⟨other,edge⟩ := (launch_iff p).mp m
  obtain ⟨hx,hy,a,b⟩ := room p m
  have tail := finish lo hi past
  have first : Ring (Oct GPrime) r R p :=
    ⟨⟨edge.1,hx,hy⟩, Int.le_trans (sq_mono (by omega) hi) a,
      Int.le_trans b (sq_mono (by decide) (by omega))⟩
  refine ⟨other,⟨⟨edge.1,first.2⟩,?_⟩,⟨⟨tail.last.1.1,tail.last.2⟩,?_⟩,
    .jump ⟨first,tail.first,edge.2.2⟩ tail⟩
  · apply (Overgraph.inner36 (by omega : 0 ≤ r)).mpr
    exact Int.le_trans b (sq_mono (by decide) (by omega))
  · apply (Overgraph.outer36 (by omega : 6 ≤ R)).mpr
    exact Int.le_trans (sq_mono (by omega) (by omega : R - 6 ≤ 66297530))
      (by decide)

end TileOp.Enclosure.Price
