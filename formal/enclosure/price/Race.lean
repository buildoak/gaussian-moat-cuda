import Cost
import Ends

/-!
# Winning a race or going the farthest

Same eligible starts, same jumps. It matters which question we ask.
The lower bounds still hold for a trip in the full plane. To attain
them we also keep the impala in the stated ring.
-/
namespace TileOp.Enclosure.Price
open Radial

set_option Elab.async false

def First (r : Int) (p : Point) :=
  Other p ∧ Inner GPrime 36 r 66297536 p

def Prize (r : Int) (p : Point) : Prop :=
  if r = 66294371 then p ∈ launches else p = middle

def fewest (r : Int) : Nat := if r = 66294371 then 1309 else 1308

/-- This time we want the impala to stay in the annulus. -/
def Realised (r : Int) (p : Point) (n : Nat) (q : Point) : Prop :=
  First r p ∧ Outer GPrime 36 r 66297536 q ∧
  ∃ xs, Walk.Checked 36 r 66297536 p n xs q

variable {p q : Point} {n a b : Nat} {r : Int}

private theorem exclude (m : First 66294371 p) : p ≠ middle := by
  have too_far := (Overgraph.inner36 (by decide : (0:Int) ≤ 66294371)).mp m.2.2
  intro eq
  rw [eq] at too_far
  exact (by decide : ¬ normSq middle ≤ ((66294371 : Int)+6)^2) too_far

private theorem starting (m : First r p) (cost : StartPrice p a) :
    fewest r + 1 ≤ a ∧ (a = fewest r + 1 → Prize r p) := by
  by_cases e : r = 66294371
  · subst r
    have d := exclude m
    simp only [fewest, Prize, if_true]
    rcases cost with gt|⟨eq,_⟩|⟨h,rfl⟩
    · omega
    · contradiction
    · exact ⟨by decide,fun _ => h⟩
  · simp only [fewest, Prize, if_neg e]
    rcases cost with gt|⟨h,rfl⟩|⟨_,rfl⟩
    · omega
    · exact ⟨by decide,fun _ => h⟩
    · omega

theorem one_of_three (ok : ∀ x, Filled prices x) (start : Other p)
    (walk : Trip p n q) (last : (66297530 : Int)^2 ≤ normSq q) :
    q = peak ∨ q = third ∨ q = early := by
  obtain ⟨_,_,_,(⟨e,_⟩|⟨e,_⟩),_⟩ := costs ok start walk last
  · exact e.elim Or.inl (fun h => .inr (.inl h))
  · exact .inr (.inr e)

theorem race (ok : ∀ x, Filled prices x) (m : First r p)
    (walk : Trip p n q) (last : (66297530 : Int)^2 ≤ normSq q) :
    fewest r ≤ n ∧ (n = fewest r → Prize r p ∧ q = early) ∧
    ((q = peak ∨ q = third) →
       fewest r + 1 ≤ n ∧ (n = fewest r + 1 → Prize r p)) := by
  obtain ⟨a,b,s,t,paid,_⟩ := costs ok m.1 walk last
  obtain ⟨low,eq⟩ := starting m s
  rcases t with ⟨_,rfl⟩|⟨e,rfl⟩
  · exact ⟨by omega,by omega,fun _ => ⟨by omega,fun d => eq (by omega)⟩⟩
  · subst q
    exact ⟨by omega,fun d => ⟨eq (by omega),rfl⟩,fun h =>
      False.elim ((by decide : ¬ (early = peak ∨ early = third)) h)⟩

theorem runner_bound (ok : ∀ x, Filled prices x)
    (walk : Trip runner n q) (last : (66297530 : Int)^2 ≤ normSq q) :
    1424 ≤ n ∧ (n = 1424 → q = early) ∧ (q = peak ∨ q = third → 1425 ≤ n) := by
  obtain ⟨_,b,_,t,_,pay⟩ := costs ok runner_up.1 walk last
  have h := pay rfl
  rcases t with ⟨_,rfl⟩|⟨e,rfl⟩
  · exact ⟨by omega,by omega,by omega⟩
  · subst q
    exact ⟨by omega,fun _ => rfl,fun v =>
      False.elim ((by decide : ¬ (early = peak ∨ early = third)) v)⟩

private theorem middle_fits (lo : 66294372 ≤ r) (hi : r ≤ 66294373) :
    First r middle := by
  have a := finish (by omega : 66294371 ≤ r) hi (by decide : (66297531:Int) ≤ 66297536)
  refine ⟨three_starts.2.1,⟨a.first.1.1,a.first.2⟩,?_⟩
  apply (Overgraph.inner36 (by omega : 0 ≤ r)).mpr
  exact Int.le_trans (by decide : normSq middle ≤ 66294378^2)
    (sq_mono (by decide) (by omega))

theorem win (lo : 66294371 ≤ r) (hi : r ≤ 66294373) (m : Prize r p) :
    Realised r p (fewest r) early ∧
    Realised r p (fewest r+1) peak ∧
    Realised r p (fewest r+1) third := by
  by_cases e : r = 66294371
  · rw [Prize,if_pos e] at m
    rw [fewest,if_pos e]
    obtain ⟨h,u,v,w⟩ := fast_four m lo hi
    obtain ⟨_,_,a,b⟩ := four m lo hi (by decide : (66297531:Int) ≤ 66297536) (by decide)
    obtain ⟨_,_,c,d⟩ := third_four m lo hi
    exact ⟨⟨⟨h,u⟩,v,_,w⟩,⟨⟨h,u⟩,a,_,b⟩,⟨⟨h,u⟩,c,_,d⟩⟩
  · rw [Prize,if_neg e] at m
    rw [fewest,if_neg e]
    subst p
    have s := middle_fits (by omega) hi
    have past : (66297531:Int) ≤ 66297536 := by decide
    have a := fast_finish lo hi past
    have b := finish lo hi past
    have c := third_finish lo hi past
    exact ⟨⟨s,⟨⟨a.last.1.1,a.last.2⟩,by decide⟩,_,a⟩,
      ⟨s,⟨⟨b.last.1.1,b.last.2⟩,by decide⟩,_,b⟩,
      ⟨s,⟨⟨c.last.1.1,c.last.2⟩,by decide⟩,_,c⟩⟩

end TileOp.Enclosure.Price
