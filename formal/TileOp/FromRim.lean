import TileOp.FixedWidth
import TileOp.Tips

/-!
# Work inwards

Fix an outer circle. What is the least squared norm of a Gaussian
prime from which one can reach its outer collar or go farther?
We can bound this quantity from below by allowing extra vertices
and traversing the same graph in the opposite direction.

There is no bound on the number of jumps, no requirement of
outward progress and no restriction on the radius of intervening
landings in the first question.
-/

namespace TileOp.FromRim

open Radial Overgraph

set_option Elab.async false

variable {P : Point → Prop} {K a t r R M : Int}
variable {p q : Point} {xs : List Point} {n : Nat}

/-- Take the start at the distant end. -/
def Back (P : Point → Prop) (K a R : Int) (z : Point) : Prop :=
  Ring P a R z ∧ ∃ x, Outer P K a R x ∧ Reach (Edge (Ring P a R) K) x z

def Lower (P : Point → Prop) (K a R M : Int) : Prop :=
  ∀ z, Back P K a R z → M ≤ normSq z

/-- An upper estimate of a group's maximum may activate it too
    early. A lower estimate of its minimum may extend it too far
    inwards. Both errors are on the safe side. -/
theorem lower {α : Type} (grid : Slabs (Ring P a R) K)
    {key : Point → α} {low high : α → Int}
    (hk : 0 ≤ K) (out : K ≤ R^2) (merges : grid.Merges key)
    (bounds : ∀ z, Ring P a R z →
      low (key z) ≤ normSq z ∧ normSq z ≤ high (key z))
    (done : ∀ i j, outerLimit K R ≤ high i →
      Reach (grid.Join key) i j → M ≤ low j) :
    Lower P K a R M := by
  rintro z ⟨hz,x,hx,path⟩
  have start := Int.le_trans ((outer_limit hk out).mp hx.2) (bounds x hx.1).2
  exact Int.le_trans (done _ _ start (grid.project merges path)) (bounds z hz).1

/-- The point may be anywhere in the plane. -/
def Reaches (K R : Int) (p : Point) : Prop :=
  GPrime p ∧ ∃ q, SqrtSumLE (R^2) (normSq q) K ∧ Reach (Edge GPrime K) p q

theorem folded (path : Reach (Edge GPrime K) p q) :
    Reach (Edge (Oct GPrime) K) (fold p) (fold q) := by
  refine path.map fold ?_
  intro x y edge
  by_cases same : fold x = fold y
  · rw [same]
    exact .refl
  exact .single ⟨⟨(gprime_fold x).mpr edge.1,fold_octant x⟩,
    ⟨(gprime_fold y).mpr edge.2.1,fold_octant y⟩,same,
    Int.le_trans (fold_nonexpansive _ _) edge.2.2.2⟩

/-- A passage from outside the large disk to inside it supplies
    another outer mark. The minimum is too large for any marked
    path to step below the smaller circle. -/
theorem global (hk : 0 ≤ K) (out : K ≤ R^2) (ha : 1 ≤ a)
    (room : M ≤ outerLimit K R) (clear : innerLimit K a < M)
    (record : Lower (Kept a) K a R M) (path : Reaches K R p) :
    M ≤ normSq p := by
  obtain ⟨hp,q,high,walk⟩ := path
  have hq : GPrime q := by
    cases walk with
    | refl => exact hp
    | step _ e => exact e.2.1
  have room' : M ≤ R^2 :=
    Int.le_trans room ((outer_limit hk out).mp (Or.inl (by omega)))
  have bottom : a^2 < M :=
    Int.lt_of_le_of_lt ((inner_limit hk).mp (Or.inl (by omega))) clear
  have visit {z : Point} (h : Reach (Edge (Oct GPrime) K) (fold q) z) :
      R^2 < normSq z ∨ Back (Kept a) K a R z := by
    induction h with
    | refl =>
      by_cases past : R^2 < normSq (fold q)
      · exact .inl past
      have start : SqrtSumLE (R^2) (normSq (fold q)) K := by rwa [normSq_fold]
      have b := Int.le_trans room ((outer_limit hk out).mp start)
      have here := coverage ha _ (show Ring (Oct GPrime) a R (fold q) from
        ⟨⟨(gprime_fold _).mpr hq,fold_octant _⟩,by omega,by omega⟩)
      exact .inr ⟨here,_,⟨here,start⟩,.refl⟩
    | @step u v _ edge ih =>
      by_cases past : R^2 < normSq v
      · exact .inl past
      have before : M ≤ normSq u := ih.elim (fun h => by omega) (record u)
      have stay : a^2 ≤ normSq v := by
        apply Int.le_of_not_gt
        intro low
        have test := (triangle v u).mono (normSq_nonneg _) (distSq_nonneg _ _)
          (Int.le_refl _) (Int.le_of_lt low) (edge_symm _ _ _ _ edge).2.2.2
        exact Int.not_le.mpr (Int.lt_of_lt_of_le clear before) ((inner_limit hk).mp test)
      have here := coverage ha _ (show Ring (Oct GPrime) a R v from
        ⟨edge.2.1,stay,by omega⟩)
      right
      refine ⟨here,?_⟩
      rcases ih with beyond | ⟨was,x,marked,route⟩
      · exact ⟨v,outer_of_witness here beyond (edge_symm _ _ _ _ edge).2.2.2,.refl⟩
      · exact ⟨x,marked,route.step ⟨was,here,edge.2.2⟩⟩
  rw [← normSq_fold p]
  exact (visit ((folded walk).symm (edge_symm _ _))).elim
    (fun h => by omega) (record _)

/-- Equality is witnessed by a walk and determines the start up
    to octant symmetries. -/
theorem attaining (bound : ∀ z, Reaches K R z → normSq p ≤ normSq z)
    (route : Walk.Checked K t R p n xs q) (finish : SqrtSumLE (R^2) (normSq q) K) :
    Reaches K R p ∧ ∀ z, Reaches K R z → normSq p ≤ normSq z ∧
       (normSq z = normSq p → fold z = p) := by
  refine ⟨⟨route.first.1.1,q,finish,route.reach.mono (fun _ _ e =>
    ⟨e.1.1.1,e.2.1.1.1,e.2.2⟩)⟩,?_⟩
  intro z reach
  refine ⟨bound _ reach,?_⟩
  intro eq
  exact OctantCount.norm_unique ⟨(gprime_fold _).mpr reach.1,fold_octant _⟩
    route.first.1 ((normSq_fold z).trans eq)

/-- There is one sharp transition as the inner radius increases.
    The witness for t may dip below the new inner radius. Retain
    the suffix after its last such visit. -/
theorem first (ht : 0 < t) (hr : 0 < r) (gap : r+12 < R)
    (bound : ∀ z, Reaches 36 R z → M ≤ normSq z) (short : (t+5)^2 < M)
    (hit : Crosses GPrime 36 t R) :
    Crosses GPrime 36 r R ↔ t ≤ r := by
  constructor
  · rintro ⟨x,y,start,finish,path⟩
    have reached : Reaches 36 R x :=
      ⟨start.1.1,y,finish.2,path.mono (fun _ _ e => ⟨e.1.1,e.2.1.1,e.2.2⟩)⟩
    have hi := Int.le_trans (bound _ reached) ((inner36 (by omega)).mp start.2)
    apply Int.le_of_not_gt
    intro small
    exact Int.not_le.mpr short (Int.le_trans hi (sq_mono (by omega) (by omega)))
  · intro le
    exact crossing_subannulus (by decide) (by omega) le hr (by omega)
      (Int.lt_of_lt_of_le (by decide : (36:Int) < 13^2)
        (sq_mono (by decide) (by omega))) (Int.le_refl _) hit

/-- The specific run only needs a minimum and a walk. We do not
    need exact maxima for internal labels or a result about zero. -/
theorem threshold (record : Lower (Kept 66269534) 36 66269534 66869534 (normSq p))
    (clear : 4391651931811600 < normSq p) (room : normSq p ≤ 4471533774942784)
    (ht : 0 < t) (short : (t+5)^2 < normSq p)
    (route : Walk.Checked 36 t 66869534 p n xs q)
    (start : normSq p ≤ (t+6)^2) (finish : 4471533774942784 ≤ normSq q) :
    (Reaches 36 66869534 p ∧ ∀ z, Reaches 36 66869534 z →
      normSq p ≤ normSq z ∧ (normSq z = normSq p → fold z = p)) ∧
    (∀ r : Int, 0 < r → r+12 < 66869534 → (Crosses GPrime 36 r 66869534 ↔ t ≤ r)) := by
  have base := Tips.settings.2.2.2.2.2
  have bound : ∀ z, Reaches 36 66869534 z → normSq p ≤ normSq z :=
    fun _ => global (by decide) (by decide) (by decide) (by rwa [Tips.outer36])
      (by rwa [base]) record
  have last : SqrtSumLE (66869534^2) (normSq q) 36 := (outer36 (by decide)).mpr finish
  have hit := route.crossing ((inner36 (by omega)).mpr start) last
  exact ⟨attaining bound route last,fun _ hr gap => first ht hr gap bound short hit⟩

end TileOp.FromRim
