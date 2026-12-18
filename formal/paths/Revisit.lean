import TileOp.Walk
import TileOp.Theorem

/-!
# Why seven different primes can give a walk on six

Read the positions from left to right. At a prime p, skip to its
last occurrence before taking the next jump. Only a return to p
allows us to skip a part of the walk.

The list xs contains the landings, so the starting prime p is
separate. Shorten p xs ys d means we have taken d jumps out of
the walk starting at p and are left with the list of landings ys.
-/

namespace TileOp.Revisit
open Radial Walk

set_option Elab.async false

inductive Shorten : Point → List Point → List Point → Nat → Prop where
  | done (p) : Shorten p [] [] 0
  | move {p q xs ys d} (last : p ∉ q :: xs) (next : Shorten q xs ys d) :
      Shorten p (q :: xs) (q :: ys) d
  | loop {p xs ys d} (inside : List Point) (next : Shorten p xs ys d) :
      Shorten p (inside ++ p :: xs) ys (inside.length + 1 + d)

variable {p q r : Point} {xs ys : List Point} {d n : Nat} {K i o : Int}

/-- One may skip to any later visit. We cannot leave until we are at
the last one. The procedure terminates even if we always skip to the
very next visit. -/
theorem possible (p : Point) (xs : List Point) : ∃ ys d, Shorten p xs ys d := by
  match xs with
  | [] => exact ⟨[], 0, .done p⟩
  | q :: tail =>
    by_cases h : p ∈ q :: tail
    · obtain ⟨a, b, hab⟩ := List.mem_iff_append.mp h
      have less : b.length < (q :: tail).length := by
        rw [hab, List.length_append, List.length_cons]
        omega
      obtain ⟨zs, e, step⟩ := possible p b
      rw [hab]
      exact ⟨zs, _, .loop a step⟩
    · obtain ⟨zs, e, step⟩ := possible q tail
      exact ⟨q :: zs, e, .move h step⟩
termination_by xs.length

theorem account (cut : Shorten p xs ys d) :
    xs.length = ys.length + d ∧
    (∀ z, z ∈ p :: ys → z ∈ p :: xs) ∧ (p :: ys).Nodup := by
  induction cut with
  | done => simp
  | @move a b us vs g last _ ih =>
    obtain ⟨lengths, subset, simple⟩ := ih
    refine ⟨by simp only [List.length_cons]; omega, ?_, ?_⟩
    · intro z hz
      rcases List.mem_cons.mp hz with rfl | later
      · exact .head _
      · exact .tail _ (subset z later)
    · exact List.nodup_cons.mpr ⟨fun f => last (subset a f), simple⟩
  | @loop a us vs g inside _ ih =>
    obtain ⟨lengths, subset, simple⟩ := ih
    refine ⟨by rw [List.length_append, List.length_cons]; omega, ?_, simple⟩
    intro z hz
    exact .tail _ (List.mem_append.mpr (.inr (subset z hz)))

/-- Peel the jumps off up to and including the arrival at p. -/
private theorem arrive (before : List Point)
    (walk : Checked K i o q n (before ++ p :: xs) r) :
    Checked K i o p xs.length xs r := by
  induction before generalizing q n with
  | nil =>
    cases walk with
    | jump _ rest => rw [rest.count]; exact rest
  | cons a as ih =>
    rw [List.cons_append] at walk
    cases walk with
    | jump _ rest => exact ih rest

/-- The original checks suffice for the shorter walk. Even the two
endpoints stay the same. We may use the original collar tests. -/
theorem preserve (cut : Shorten p xs ys d) (walk : Checked K i o p n xs r) :
    Checked K i o p ys.length ys r ∧ n = ys.length + d := by
  refine ⟨?_, walk.count.symm.trans (account cut).1⟩
  induction cut generalizing n with
  | done => rw [walk.count]; exact walk
  | move _ _ ih =>
    cases walk with
    | jump edge rest => exact .jump edge (ih rest)
  | loop inside _ ih => exact ih (arrive inside walk)

/-- Existence does not rely on any simplicity of the individual pieces. -/
theorem erase (walk : Checked K i o p n xs r) :
    ∃ ys d, Shorten p xs ys d ∧ Checked K i o p ys.length ys r ∧
      (p :: ys).Nodup ∧ n = ys.length + d := by
  obtain ⟨zs, e, h⟩ := possible p xs
  obtain ⟨ok, size⟩ := preserve h walk
  exact ⟨zs, e, h, ok, (account h).2.2, size⟩

/-! ## Where shall we cut?

Suppose we visit a whole block twice, in the same order.
After position j in the first block, resume immediately after
position j in the second one. The two copies agree even if they
contain repeated primes themselves. -/

def splice (before block after : List Point) (j : Nat) : List Point :=
  (before ++ block.take (j + 1)) ++ (block.drop (j + 1) ++ after)

theorem same_road (before block between after : List Point) (j : Nat) :
    splice before block after j = before ++ block ++ after ∧
    (before ++ block ++ between ++ block ++ after).length =
      (splice before block after j).length + block.length + between.length := by
  have h : splice before block after j = before ++ block ++ after := by
    unfold splice
    rw [List.append_assoc, ← List.append_assoc (block.take _) (block.drop _),
        List.take_append_drop, List.append_assoc]
  refine ⟨h, ?_⟩
  rw [h]
  simp only [List.length_append]
  omega

/-- The block length and the separation of its two starts come from the
    separate calculation on pieces 059 and 060. -/
theorem places (before block between after : List Point)
    (size : block.length = 10896) (middle : between.length = 439939) :
    (List.range block.length).length = 10896 ∧
    ∀ j ∈ List.range block.length,
      splice before block after j = before ++ block ++ after ∧
      (before ++ block ++ between ++ block ++ after).length =
        (splice before block after j).length + 450835 := by
  refine ⟨by rw [List.length_range, size], ?_⟩
  intro j _
  obtain ⟨h, len⟩ := same_road before block between after j
  exact ⟨h, by omega⟩

/- Return to the ring from 46 to 58 in the introduction. After reaching
(20,47), visit (21,46) and come straight back before continuing. -/
def eight : List Point :=
  [(19,44), (19,46), (20,47), (21,46), (20,47), (20,49), (20,51), (20,53)]

def seven : List Point :=
  [(19,44), (19,46), (20,47), (21,46), (20,49), (20,51), (20,53)]

def six : List Point :=
  [(19,44), (19,46), (20,47), (20,49), (20,51), (20,53)]

local instance (n : Nat) : Decidable (IsPrime n) := Annulus.trialPrime n

theorem original : Checked 4 46 58 (19,44) 7 eight.tail (20,53) := by
  exact of_check _ _ _ _ _ eight.tail
    [⟨2297, by decide +kernel⟩, ⟨2477, by decide +kernel⟩,
     ⟨2609, by decide +kernel⟩, ⟨2557, by decide +kernel⟩,
     ⟨2609, by decide +kernel⟩, ⟨2801, by decide +kernel⟩,
     ⟨3001, by decide +kernel⟩, ⟨3209, by decide +kernel⟩] rfl

theorem visits : eight.length = 8 ∧ seven.length = 7 ∧ seven.Nodup ∧
    (∀ z, z ∈ eight ↔ z ∈ seven) := by
  refine ⟨rfl, rfl, by decide, ?_⟩
  intro z
  simp only [eight, seven, List.mem_cons, List.not_mem_nil, or_false]
  grind

theorem mistake : distSq (21,46) (20,49) = 10 ∧
    ¬ Checked 4 46 58 (19,44) 6 seven.tail (20,53) := by
  refine ⟨by decide, ?_⟩
  intro h
  cases h with
  | jump _ s =>
    cases s with
    | jump _ t =>
      cases t with
      | jump _ u =>
        cases u with
        | jump edge _ =>
          exact (by decide : ¬ distSq (21,46) (20,49) ≤ 4) edge.2.2.2

theorem back : Shorten (19,44) eight.tail six.tail 2 := by
  exact .move (by decide) (.move (by decide) (.loop [(21,46)]
    (.move (by decide) (.move (by decide) (.move (by decide) (.done _))))))

theorem six_positions :
    Checked 4 46 58 (19,44) 5 six.tail (20,53) ∧ six.Nodup ∧ Crosses GPrime 4 46 58 := by
  have h := (preserve back original).1
  exact ⟨h, (account back).2.2, h.crossing (by decide) (by decide)⟩

/-! ## Can we keep all seven primes?

Yes. We had a choice between crossing out visit 3 and crossing out
visit 5. Keep 5 this time. From 2 we can go straight to 4. This jump
did not occur in the original walk. -/

def otherSeven : List Point :=
  [(19,44), (19,46), (21,46), (20,47), (20,49), (20,51), (20,53)]

theorem first_out :
    Checked 4 46 58 (19,44) 6 otherSeven.tail (20,53) ∧ otherSeven.Nodup ∧
    (∀ z, z ∈ otherSeven ↔ z ∈ eight) := by
  refine ⟨?_, by decide, ?_⟩
  · cases original with
    | jump e t =>
      cases t with
      | jump _ u =>
        cases u with
        | jump f v =>
          exact .jump e (.jump ⟨e.2.1, f.2.1, by decide, by decide⟩ v)
  · intro z
    simp only [otherSeven, eight, List.mem_cons, List.not_mem_nil, or_false]
    grind

/-- Each switch keeps one of visits 2 through 7. The first position
    is separate, and the last is always in the list of landings. -/
def plan (a b c d e f : Bool) : List Point :=
  (if a then [(19,46)] else []) ++ (if b then [(20,47)] else []) ++
  (if c then [(21,46)] else []) ++ (if d then [(20,47)] else []) ++
  (if e then [(20,49)] else []) ++ (if f then [(20,51)] else []) ++ [(20,53)]

private def legal (p : Point) : List Point → Bool
  | [] => true
  | z :: zs => decide (p ≠ z ∧ distSq p z ≤ 4) && legal z zs

private theorem needed (walk : Checked 4 i o p n xs q) : legal p xs = true := by
  induction walk with
  | stop => rfl
  | jump edge _ ih =>
    exact Bool.and_eq_true_iff.mpr ⟨decide_eq_true edge.2.2, ih⟩

/-- All 64 settings. Keep visits 2, 6 and 7. If we go to 4, keep 5
    and do what we like with 3. Otherwise keep exactly one of 3 and 5.
    These are four choices of labels, but only three lists of points. -/
theorem all_choices (a b c d e f : Bool) :
    Checked 4 46 58 (19,44) (plan a b c d e f).length (plan a b c d e f) (20,53) ↔
      a = true ∧ e = true ∧ f = true ∧
        ((c = true ∧ d = true) ∨ (c = false ∧ b ≠ d)) := by
  constructor
  · intro w
    have h := needed w
    clear w
    revert h
    cases a <;> cases b <;> cases c <;> cases d <;> cases e <;> cases f <;> decide +kernel
  · rintro ⟨rfl, rfl, rfl, ⟨rfl, rfl⟩ | ⟨rfl, ne⟩⟩
    · cases b
      · exact first_out.1
      · exact original
    · cases b <;> cases d <;> first | contradiction | exact six_positions.1

#print axioms possible
#print axioms account
#print axioms preserve
#print axioms erase
#print axioms same_road
#print axioms places
#print axioms original
#print axioms visits
#print axioms mistake
#print axioms back
#print axioms six_positions
#print axioms first_out
#print axioms all_choices
end TileOp.Revisit
