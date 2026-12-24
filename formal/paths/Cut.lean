import TileOp.Barrier
import TileOp.PrimeCertificate

/-!
# Can the walk reach the first prime in §2.3?

The jump crosses the line x = 4 000 000. Both ends belong to a component
of six Gaussian primes. We can settle reachability by inspecting just the
lattice points within one step of those six, independently of any bound
on walks from the origin.
-/

namespace TileOp.Cut
open Radial
set_option maxRecDepth 4096

def P : Point := (3999999, 3999964)
def Q : Point := (4000001, 3999964)
def hub : Point := (4000000, 3999959)

def sites : List Point :=
  [P, Q, hub, (3999999, 3999956), (4000000, 3999957), (4000004, 3999961)]

/-! ## Certificates for the six squared norms -/

private def p2 := Lucas.certify 2 1 [] rfl
private def p3 := Lucas.certify 3 2 [p2] rfl
private def p5 := Lucas.certify 5 2 [p2, p2] rfl
private def p7 := Lucas.certify 7 3 [p2, p3] rfl
private def p11 := Lucas.certify 11 2 [p2, p5] rfl
private def p13 := Lucas.certify 13 2 [p2, p2, p3] rfl
private def p17 := Lucas.certify 17 3 [p2, p2, p2, p2] rfl
private def p19 := Lucas.certify 19 2 [p2, p3, p3] rfl
private def p23 := Lucas.certify 23 5 [p2, p11] rfl
private def p37 := Lucas.certify 37 2 [p2, p2, p3, p3] rfl
private def p41 := Lucas.certify 41 6 [p2, p2, p2, p5] rfl
private def p43 := Lucas.certify 43 3 [p2, p3, p7] rfl
private def p47 := Lucas.certify 47 5 [p2, p23] rfl
private def p53 := Lucas.certify 53 2 [p2, p2, p13] rfl
private def p61 := Lucas.certify 61 2 [p2, p2, p3, p5] rfl
private def p71 := Lucas.certify 71 7 [p2, p5, p7] rfl
private def p83 := Lucas.certify 83 2 [p2, p41] rfl
private def p101 := Lucas.certify 101 2 [p2, p2, p5, p5] rfl
private def p127 := Lucas.certify 127 3 [p2, p3, p3, p7] rfl
private def p139 := Lucas.certify 139 2 [p2, p3, p23] rfl
private def p191 := Lucas.certify 191 19 [p2, p5, p19] rfl
private def p397 := Lucas.certify 397 5 [p2, p2, p3, p3, p11] rfl
private def p421 := Lucas.certify 421 2 [p2, p2, p3, p5, p7] rfl
private def p487 := Lucas.certify 487 3 [p2, p3, p3, p3, p3, p3] rfl
private def p491 := Lucas.certify 491 2 [p2, p5, p7, p7] rfl
private def p569 := Lucas.certify 569 3 [p2, p2, p2, p71] rfl
private def p941 := Lucas.certify 941 2 [p2, p2, p5, p47] rfl
private def p1289 := Lucas.certify 1289 6 [p2, p2, p2, p7, p23] rfl
private def p1481 := Lucas.certify 1481 3 [p2, p2, p2, p5, p37] rfl
private def p2383 := Lucas.certify 2383 5 [p2, p3, p397] rfl
private def p3529 := Lucas.certify 3529 17 [p2, p2, p2, p3, p3, p7, p7] rfl
private def p4241 := Lucas.certify 4241 3 [p2, p2, p2, p2, p5, p53] rfl
private def p7529 := Lucas.certify 7529 3 [p2, p2, p2, p941] rfl
private def p9533 := Lucas.certify 9533 2 [p2, p2, p2383] rfl
private def p13421 := Lucas.certify 13421 10 [p2, p2, p5, p11, p61] rfl
private def p53849 := Lucas.certify 53849 3 [p2, p2, p2, p53, p127] rfl
private def p211741 := Lucas.certify 211741 2 [p2, p2, p3, p5, p3529] rfl
private def p402631 := Lucas.certify 402631 3 [p2, p3, p5, p13421] rfl
private def p1889081 := Lucas.certify 1889081 3 [p2, p2, p2, p5, p83, p569] rfl
private def p9768043 := Lucas.certify 9768043 2 [p2, p3, p3, p421, p1289] rfl
private def p10941781 := Lucas.certify 10941781 2 [p2, p2, p3, p5, p43, p4241] rfl
private def p37140569 := Lucas.certify 37140569 3 [p2, p2, p2, p487, p9533] rfl
private def p900282917 := Lucas.certify 900282917 2 [p2, p2, p13, p43, p402631] rfl
private def p1116061663 := Lucas.certify 1116061663 3 [p2, p3, p17, p10941781] rfl
private def p39215323531 := Lucas.certify 39215323531 12
    [p2, p3, p3, p3, p5, p101, p191, p7529] rfl
private def p31999640001937 := Lucas.certify 31999640001937 5
    [p2, p2, p2, p2, p3, p139, p491, p9768043] rfl
private def p31999656001849 := Lucas.certify 31999656001849 19
    [p2, p2, p2, p3, p1481, p900282917] rfl
private def p31999672001681 := Lucas.certify 31999672001681 3
    [p2, p2, p2, p2, p5, p211741, p1889081] rfl
private def p31999704001297 := Lucas.certify 31999704001297 5
    [p2, p2, p2, p2, p3, p17, p39215323531] rfl
private def p31999720001297 := Lucas.certify 31999720001297 3
    [p2, p2, p2, p2, p53849, p37140569] rfl
private def p31999720001537 := Lucas.certify 31999720001537 3
    [p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p7, p1116061663] rfl

theorem prime (z : Point) (hz : z ∈ sites) : GPrime z := by
  simp only [sites, List.mem_cons, List.not_mem_nil, or_false] at hz
  rcases hz with rfl | rfl | rfl | rfl | rfl | rfl <;> refine .inl ⟨by decide, by decide, ?_⟩
  · exact p31999704001297.certified
  · exact p31999720001297.certified
  · exact p31999672001681.certified
  · exact p31999640001937.certified
  · exact p31999656001849.certified
  · exact p31999720001537.certified

/-- The horizontal step crosses the cut strictly between its endpoints. -/
theorem jump :
    Edge GPrime 26 P Q ∧ distSq P Q = 4 ∧ P.1 < 4000000 ∧ 4000000 < Q.1 ∧
    P.2 = Q.2 ∧ 0 < P.2 ∧ P.2 < 4000000 :=
  ⟨⟨prime P (by decide), prime Q (by decide), by decide, by decide⟩, by decide⟩

theorem beyond :
    5586757 ^ 2 < normSq P ∧ 5586757 ^ 2 < normSq Q ∧
    5650000 ^ 2 < normSq P ∧ 5650000 ^ 2 < normSq Q := by decide

/-- Each of the other five primes is one step from the same prime on the cut. -/
theorem from_hub (z : Point) (hz : z ∈ sites) : Reach (Edge GPrime 26) hub z := by
  by_cases same : hub = z
  · exact same ▸ Reach.refl
  have near : ∀ p ∈ sites, distSq hub p ≤ 26 := by decide
  exact .single ⟨prime hub (by decide), prime z hz, same, near z hz⟩

/-! ## Every possible landing outside the six -/

private def box : List Point :=
  (List.range 16).flatMap fun (i : Nat) =>
    (List.range 19).map fun (j : Nat) => (3999994 + (i : Int), 3999951 + (j : Int))

def fringe : List Point :=
  box.filter fun z => decide (z ∉ sites ∧ ∃ p ∈ sites, distSq p z ≤ 26)

/-- The box covers the whole one-step neighbourhood, including jumps
    of squared length exactly 26 in every direction. -/
theorem fringe_iff (z : Point) :
    z ∈ fringe ↔ z ∉ sites ∧ ∃ p ∈ sites, distSq p z ≤ 26 := by
  unfold fringe
  rw [List.mem_filter, decide_eq_true_eq]
  refine ⟨And.right, fun h => ⟨?_, h⟩⟩
  obtain ⟨p, hp, near⟩ := h.2
  have span : ∀ u ∈ sites, 3999999 ≤ u.1 ∧ u.1 ≤ 4000004 ∧
      3999956 ≤ u.2 ∧ u.2 ≤ 3999964 := by decide
  have := span p hp
  have delta := bounds_of_distSq (C := 5) (by decide) (by decide) near
  apply List.mem_flatMap.mpr
  refine ⟨(z.1 - 3999994).toNat, List.mem_range.mpr (by omega), ?_⟩
  apply List.mem_map.mpr
  refine ⟨(z.2 - 3999951).toNat, List.mem_range.mpr (by omega), ?_⟩
  apply Prod.ext <;> dsimp <;> omega

theorem counts :
    sites.Nodup ∧ sites.length = 6 ∧ fringe.Nodup ∧ fringe.length = 213 := by
  decide +kernel

/-- One proper divisor suffices for each norm. A single divisor can
    account for many landings. -/
private def divisors : List Nat :=
  [2, 3, 5, 7, 13, 17, 29, 37, 41, 53, 61, 73, 97, 101, 113, 193, 197, 233, 241, 277,
   337, 449, 461, 593, 617, 709, 797, 1217, 1693, 2713, 9041, 28901, 35593, 117797, 2285917]

theorem excluded (z : Point) (hz : z ∈ fringe) : z ≠ (0, 0) ∧ ¬ GPrime z := by
  have checked : ∀ q ∈ fringe, q.1 ≠ 0 ∧ q.2 ≠ 0 ∧
      ∃ d ∈ divisors, 1 < d ∧ d < (normSq q).toNat ∧ d ∣ (normSq q).toNat := by
    decide +kernel
  obtain ⟨x, y, d, _, lo, hi, divides⟩ := checked z hz
  refine ⟨fun eq => x (congrArg Prod.fst eq), ?_⟩
  rintro (⟨_, _, hp⟩ | ⟨hx, _⟩ | ⟨hy, _⟩)
  · exact (hp.2 d divides).elim (by omega) (by omega)
  · exact x hx
  · exact y hy

/-! ## The full plane -/

private theorem closed {p q : Point} (hp : p ∈ sites) (hq : q = (0, 0) ∨ GPrime q)
    (near : distSq p q ≤ 26) : q ∈ sites := by
  by_cases inside : q ∈ sites
  · exact inside
  obtain ⟨h0, hn⟩ := excluded q ((fringe_iff q).mpr ⟨inside, p, hp, near⟩)
  exact False.elim (hq.elim h0 hn)

/-- No restriction on the intermediate vertices beyond primality and the step limit. -/
theorem component (z : Point) : Reach (Edge GPrime 26) P z ↔ z ∈ sites := by
  constructor
  · intro walk
    induction walk with
    | refl => decide
    | step _ edge ih => exact closed ih (.inr edge.2.1) edge.2.2.2
  · intro hz
    exact ((from_hub P (by decide)).symm (edge_symm _ _)).trans (from_hub z hz)

/-- Even allowing the origin as an extra vertex, no step can enter the six. -/
theorem no_entry (z : Point) (path : OriginReach GPrime 26 z) : z ∉ sites := by
  induction path with
  | refl => decide
  | step _ edge ih =>
    intro inside
    exact ih (closed inside edge.1 ((edge_symm _ _ _ _ edge).2.2.2))

theorem unreachable : ¬ OriginReach GPrime 26 P ∧ ¬ OriginReach GPrime 26 Q :=
  ⟨fun h => no_entry P h (by decide), fun h => no_entry Q h (by decide)⟩

end TileOp.Cut
