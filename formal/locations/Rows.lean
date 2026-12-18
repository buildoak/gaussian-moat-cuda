import Places
import Screen

/-!
# From the rows of the factor list to the sites of the annulus

The second number in an entry is the proposed multiplicity in one
octant. The proof supplies a list of *all* the sites counted, without
repetitions. It certifies a statement about the input list. Finding
the list in the first place is a separate question.
-/

namespace TileOp.Landings
open Radial OctantCount CudaMontgomery

abbrev Entry := Nat × Nat
def Site (n : Nat) (z : Point) := Oct (fun w => normSq w = n) z
def On (xs : List Entry) (z : Point) := ∃ e ∈ xs, Site e.1 z
def many (xs : List Entry) (k : Nat) := (xs.filter fun e => e.2 == k).length

structure Batch (t : Table) (lo hi : Nat) (xs : List Entry) (a b c : Nat) : Prop where
  interval : ∀ e ∈ xs, lo ≤ e.1 ∧ e.1 < hi
  distinct : (xs.map Prod.fst).Nodup
  sizes : xs.length = a+b+c ∧ many xs 0 = a ∧ many xs 2 = b ∧ many xs 4 = c
  cases : ∀ e ∈ xs, Tested t e.1 ∧ Counts (Site e.1) e.2
  inside : ∀ z, On xs z → 0 < z.1
  total : Counts (On xs) (b*2+c*4)

variable {t : Table} {lo mid hi n a b c d e f : Nat} {xs ys : List Entry}

/-- Join disjoint intervals. For a given site the norm tells us
    which of the two lists to use. -/
theorem add (l : Batch t lo mid xs a b c) (r : Batch t mid hi ys d e f)
    (range : lo ≤ mid ∧ mid ≤ hi) :
    Batch t lo hi (xs ++ ys) (a+d) (b+e) (c+f) := by
  constructor
  · intro p hp
    rcases List.mem_append.mp hp with hl | hr
    · have := l.interval p hl; omega
    · have := r.interval p hr; omega
  · rw [List.map_append]
    refine List.nodup_append.mpr ⟨l.distinct,r.distinct,?_⟩
    intro x hx y hy
    obtain ⟨p,hp,rfl⟩ := List.mem_map.mp hx
    obtain ⟨q,hq,rfl⟩ := List.mem_map.mp hy
    have := l.interval p hp
    have := r.interval q hq
    omega
  · have u := l.sizes
    have v := r.sizes
    simp only [many, List.filter_append, List.length_append] at u v ⊢
    omega
  · intro p hp
    rcases List.mem_append.mp hp with h | h
    · exact l.cases p h
    · exact r.cases p h
  · rintro z ⟨p,hp,g⟩
    rcases List.mem_append.mp hp with h | h
    · exact l.inside z ⟨p,h,g⟩
    · exact r.inside z ⟨p,h,g⟩
  · obtain ⟨u,nu,hu,su⟩ := l.total
    obtain ⟨v,nv,hv,sv⟩ := r.total
    refine ⟨u ++ v, List.nodup_append.mpr ⟨nu,nv,?_⟩, ?_, ?_⟩
    · intro x hx y hy same
      subst y
      obtain ⟨p,hp,eq,_⟩ := (hu x).mp hx
      obtain ⟨q,hq,eg,_⟩ := (hv x).mp hy
      change normSq x = p.1 at eq
      change normSq x = q.1 at eg
      have := l.interval p hp
      have := r.interval q hq
      omega
    · intro x
      rw [List.mem_append, hu, hv]
      simp only [On, List.mem_append, or_and_right, exists_or]
    · rw [List.length_append, su, sv]
      omega

private theorem unit_row {k : Nat}
    (test : Tested t n) (r : lo ≤ n ∧ n < hi)
    (size : [(n,k)].length = a+b+c ∧ many [(n,k)] 0 = a ∧
      many [(n,k)] 2 = b ∧ many [(n,k)] 4 = c ∧ k = b*2+c*4)
    (count : Counts (Site n) k) (off : ∀ z, Site n z → 0 < z.1) :
    Batch t lo hi [(n,k)] a b c := by
  obtain ⟨s0,s1,s2,s3,hk⟩ := size
  have same : On [(n,k)] = Site n := by funext p; simp [On]
  refine ⟨?_, by simp, ⟨s0,s1,s2,s3⟩,?_,?_,?_⟩
  · simpa using r
  · simpa using And.intro test count
  · rw [same]
    exact off
  · rw [same, ← hk]
    exact count

theorem missing (test : Tested t n) (r : lo ≤ n ∧ n < hi)
    (p : Nat) (hp : IsPrime p) (h : p%4 = 3 ∧ p ∣ n ∧ ¬ (p*p) ∣ n) :
    Batch t lo hi [(n,0)] 1 0 0 := by
  have outside : ∀ z, ¬ Site n z := fun z hz => none hp h.1 h.2.1 h.2.2 z hz.1
  exact unit_row test r (by simp [many]) ⟨[], .nil, by simp [outside], rfl⟩
    (fun z hz => False.elim (outside z hz))

theorem present (test : Tested t n) (r : lo ≤ n ∧ n < hi)
    (p : Point) (ps : List Point) (pr : ∀ z ∈ p :: ps, IsPrime (normSq z).toNat)
    (v : value (p::ps) = n)
    (clean : (places p ps).Nodup ∧ ∀ z ∈ places p ps, 0 < z.1)
    (size : (ps.length = 1 ∧ b = 1 ∧ c = 0) ∨ (ps.length = 2 ∧ b = 0 ∧ c = 1)) :
    Batch t lo hi [(n,b*2+c*4)] 0 b c := by
  have cover : ∀ z, z ∈ places p ps ↔ Site n z := by
    intro z
    rw [enumerate pr,v]
    rfl
  refine unit_row test r ?_ ⟨places p ps,clean.1,cover,?_⟩
    (fun z hz => clean.2 z ((cover z).mpr hz))
  · rcases size with ⟨_,rfl,rfl⟩ | ⟨_,rfl,rfl⟩ <;> simp [many]
  · rw [number]
    rcases size with ⟨u,rfl,rfl⟩ | ⟨u,rfl,rfl⟩ <;> rw [u] <;> decide

/-- All these erroneous dots survive the sieve and the first test,
    regardless of which valid roots the two farms used. -/
theorem Batch.effect {z : Point} {roots : Nat → Int}
    (q : Batch t lo hi xs a b c) (valid : Sieve.ValidRoots roots) (mem : On xs z) :
    ¬ GPrime z ∧ FalseBridge.OneRound roots z ∧ ¬ FalseBridge.Both roots t z ∧
    (FalseBridge.Both roots (plus t) z ↔ normSq z = FalseBridge.n) := by
  have x := q.inside z mem
  obtain ⟨j,hj,h,_,side⟩ := mem
  change normSq z = j.1 at h
  have result := at_site (q.cases j hj).1 valid h ⟨x,side⟩
  simpa only [h, Int.ofNat_inj] using result

end TileOp.Landings
