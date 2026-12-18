import ThirtyPaths
import ThirtyCuts
import Farm

/-!
# Thirty dots on a fence

The rules. Erase any subset of the *original* sixth port. All other
Gaussian primes in the entire plane remain available. Keep the two
endpoints fixed. First ask whether the trip is still possible. Then
ask how long it takes and how many shortest walks there are.

`answer` is the existence test. `number` counts the walks. The extra
letter I in the latter is deliberate.
-/

namespace TileOp.Thirty
open Radial
set_option Elab.async false
set_option maxHeartbeats 3000000
set_option maxRecDepth 8192

/-- The list starts with A through I, so the letters in a footprint
    occur in alphabetical order, whatever the order of the jumps. -/
def footprint (xs : List Point) := six.filter fun p => decide (p ∈ xs)

def catalogue : List (List Point) :=
  List.replicate 24 [A,D] ++ List.replicate 24 [A,E] ++
  List.replicate 8 [A,B,D] ++ List.replicate 8 [A,B,E] ++
  List.replicate 8 [A,D,I] ++ List.replicate 8 [A,E,I] ++
  List.replicate 8 [B,C,F] ++ List.replicate 16 [B,C,G] ++ List.replicate 16 [B,C,H]

/-- Group the footprints in a proposed order. Anything left over comes
    along at the end, so this trick cannot drop a walk. -/
private def gather : List (List Point) → List (List Point) → List (List Point)
  | [],xs => xs
  | z::zs,xs => xs.filter (· == z) ++ gather zs (xs.filter fun x => !(x == z))

private theorem gather_perm (zs xs : List (List Point)) : xs.Perm (gather zs xs) := by
  induction zs generalizing xs with
  | nil => exact List.Perm.refl _
  | cons z zs ih =>
    rw [gather]
    exact (List.filter_append_perm (· == z) xs).symm.trans (List.Perm.append_left _ (ih _))

private def order := [[A,D],[A,E],[A,B,D],[A,B,E],[A,D,I],[A,E,I],[B,C,F],[B,C,G],[B,C,H]]

theorem footprints : (shortest.map footprint).Perm catalogue := by
  have h : gather order (shortest.map footprint) = catalogue := by decide +kernel
  rw [← h]
  exact gather_perm _ _

variable {ok : Point → Prop} {p : Point} {xs : List Point}

/-- Only the thirty original port members can be removed. -/
def Rules (ok : Point → Prop) := ∀ p, p ∉ six → ok p

private theorem outside (h : Rules ok) (g : ∀ p ∈ footprint xs, ok p) :
    ∀ p ∈ xs, ok p := by
  intro p hp
  by_cases v : p ∈ six
  · exact g p (List.mem_filter.mpr ⟨v,decide_eq_true hp⟩)
  · exact h p v

private theorem walk (g : Goes p xs) (s : ok p) (all : ∀ q ∈ xs, ok q) :
    Reach (Edge (Land ok) 36) p goal := by
  induction xs generalizing p with
  | nil =>
    change p = goal at g
    rw [g]
    exact .refl
  | cons q xs ih =>
    rw [Goes] at g
    have t := all q List.mem_cons_self
    have edge : Edge (Land ok) 36 p q := ⟨⟨g.1.1,s⟩,⟨g.1.2.1,t⟩,g.1.2.2⟩
    exact (Reach.single edge).trans
      (ih g.2 t (fun u hu => all u (List.mem_cons_of_mem _ hu)))

private theorem witness (v : Works ok) : ∃ w ∈ catalogue, ∀ p ∈ w, ok p := by
  rcases v with ⟨a,d|e⟩|⟨b,c,f|g|h⟩
  · exact ⟨[A,D],by decide +kernel,by simp [a,d]⟩
  · exact ⟨[A,E],by decide +kernel,by simp [a,e]⟩
  · exact ⟨[B,C,F],by decide +kernel,by simp [b,c,f]⟩
  · exact ⟨[B,C,G],by decide +kernel,by simp [b,c,g]⟩
  · exact ⟨[B,C,H],by decide +kernel,by simp [b,c,h]⟩

/-- Every successful choice still has a shortest walk of length 19. -/
theorem nineteen (h : Rules ok) :
    Via ok ↔ ∃ xs, Goes start xs ∧ xs.length = 19 ∧ ∀ p ∈ xs, ok p := by
  constructor
  · intro via
    obtain ⟨w,hw,all⟩ := witness (necessary via)
    obtain ⟨ys,mem,rfl⟩ := List.mem_map.mp (footprints.mem_iff.mpr hw)
    exact ⟨ys,(complete.mp mem).1,(complete.mp mem).2,outside h all⟩
  · rintro ⟨ys,g,_,all⟩
    exact walk g (h _ question.2.2.1) all

theorem answer (h : Rules ok) : Via ok ↔ Works ok := by
  refine ⟨necessary,?_⟩
  intro v
  obtain ⟨w,hw,all⟩ := witness v
  obtain ⟨ys,mem,rfl⟩ := List.mem_map.mp (footprints.mem_iff.mpr hw)
  exact walk (complete.mp mem).1 (h _ question.2.2.1) (outside h all)

/-! ## Count the surviving shortest walks -/

def walks (f : Point → Bool) :=
  shortest.filter fun ys => (footprint ys).all f

theorem walks_iff {f : Point → Bool} (h : Rules (fun q => f q = true)) :
    xs ∈ walks f ↔ Goes start xs ∧ xs.length = 19 ∧ ∀ q ∈ xs, f q = true := by
  rw [walks,List.mem_filter,complete,List.all_eq_true]
  constructor
  · rintro ⟨⟨g,n⟩,v⟩
    exact ⟨g,n,outside h v⟩
  · rintro ⟨g,n,v⟩
    exact ⟨⟨g,n⟩,fun q hq => v q (of_decide_eq_true (List.mem_filter.mp hq).2)⟩

theorem walks_distinct (f : Point → Bool) : (walks f).Nodup :=
  List.Pairwise.filter _ hundred_twenty.1

private theorem copies (f : Point → Bool) (n : Nat) (w : List Point) :
    ((List.replicate n w).filter (fun ps => ps.all f)).length = n * (w.all f).toNat := by
  rw [List.filter_replicate]
  cases w.all f <;> simp

private theorem product (x y : Bool) : (x && y).toNat = x.toNat * y.toNat := by
  cases x <;> cases y <;> rfl

theorem number (f : Point → Bool) :
    let n (p : Point) := (f p).toNat
    (walks f).length = 8 * (n A * (n D + n E) * (3 + n B + n I) +
                             n B * n C * (n F + 2 * n G + 2 * n H)) := by
  have h := (List.Perm.filter (fun w => w.all f) footprints).length_eq
  rw [List.filter_map,List.length_map] at h
  dsimp only
  change (shortest.filter ((fun w : List Point => w.all f) ∘ footprint)).length = _
  rw [h]
  simp only [catalogue,List.filter_append,List.length_append,copies,
    List.all_cons,List.all_nil,product,Bool.toNat_true]
  grind

end TileOp.Thirty
