import TileOp.Retreat
import TileOp.NoMiss

/-!
# From 1 + i to a proposed endpoint

One byte per jump, after decompression. The check below reads the
entire sequence from the start. It uses no information about how the
search chose a move. The last landing must be the given endpoint.

The implication is for any sequence of bytes. The arithmetic primality
tests on the actual landings and the execution of the check on a file
remain separate work. The lower bounds need neither of those inputs.
-/

namespace TileOp.FromOne
open Radial Detour

set_option Elab.async false

abbrev Byte := Fin 256

def tip36 : Point := (33129139, 58086090)

/-! ## The proposed 250th jump on a discarded route

This site can be reached in a legal displacement. Every divisor in the
quick trial list misses it, and the strong test at base two accepts it.
The proper divisor 409 suffices to throw away the proposal.
-/

theorem rejected250 :
    distSq (42,1115) (45,1118) = 18 ∧
    normSq (45,1118) = 1251949 ∧ 1251949 = (409:Nat)*3061 ∧
    (List.range 314).all (fun i => decide (i ≤ 1 ∨ 1251949 % i ≠ 0)) = true ∧
    1251949 - 1 = (312987:Nat)*2^2 ∧
    2^312987 % 1251949 = (755566:Nat) ∧
    755566^2 % 1251949 = (1251948:Nat) ∧
    StrongTest.passes 1251949 2 312987 2 ∧ ¬ GPrime (45,1118) := by
  have h : 2^312987 % 1251949 = (755566:Nat) := by
    rw [← Lucas.residue_eq 20 1251949 2 312987 (by decide)]
    decide +kernel
  refine ⟨by decide, by decide, by decide, by decide +kernel, by decide, h, by decide, ?_, ?_⟩
  · simp only [StrongTest.passes,StrongTest.hasMinusOne,h]
    decide
  · rintro (⟨_,_,p⟩ | ⟨eq,_⟩ | ⟨eq,_⟩)
    · have bad := p.2 409 (by decide)
      exact (by decide : ¬ (409 = 1 ∨ 409 = (1251949:Nat))) bad
    · exact (by decide : (45:Int) ≠ 0) eq
    · exact (by decide : (1118:Int) ≠ 0) eq

/-- For this particular landing the longer residue sieve marks the site. -/
theorem marked250 :
    IsPrime 409 ∧ 409 % 4 = 1 ∧ 409 ≤ (10000:Nat) ∧
    143^2 + 1 = (50:Nat)*409 ∧ 143*45 = (1118:Nat) + 13*409 ∧
    1118 % 409 = ((143:Nat)*45) % 409 :=
  ⟨Boundary.prime_by_trial (m := 21) (by decide) (by decide) (by decide +kernel),
    by decide⟩

theorem endpoints :
    normSq E = 589977476476321 ∧ normSq tip36 = 4471533702369421 ∧
    24289451^2 < normSq E ∧ normSq E ≤ 24289452^2 ∧
    66869527^2 < normSq tip36 ∧ normSq tip36 ≤ 66869528^2 := by decide

/-! ## From one byte to one jump -/

def delta (m : Nat) (j : Byte) : Point :=
  (Int.ofNat (j.val / (2*m+1)) - m, Int.ofNat (j.val % (2*m+1)) - m)

def add (p d : Point) : Point := (p.1+d.1,p.2+d.2)

theorem jump_size (p d : Point) : distSq p (add p d) = normSq d := by
  unfold distSq normSq add
  dsimp
  grind

private theorem jump_ne {p d : Point} (pos : 0 < normSq d) : p ≠ add p d := by
  intro eq
  have h := jump_size p d
  rw [← eq] at h
  simp [distSq] at h
  omega

/-- Even a byte outside the nominal square is decoded by the formula.
    For both formats the jump test rejects it. -/
def check (K : Int) (m : Nat) (target : Point) : Point → List Byte → Bool
  | p,[] => decide (p = target)
  | p,j::js =>
      let d := delta m j
      let q := add p d
      decide (0 < normSq d ∧ normSq d ≤ K ∧ 0 ≤ q.1 ∧ q.1 ≤ q.2 ∧
              normSq q ≤ normSq target) && check K m target q js

def landings (m : Nat) : Point → List Byte → List Point
  | _,[] => []
  | p,j::js =>
      let q := add p (delta m j)
      q :: landings m q js

/-- The ordinary primality tests at landings. In the octant, x = 0
    is the only axis case apart from the origin itself. -/
def primeTest (p : Point) : Prop :=
  if p.1 = 0 then p.2.toNat % 4 = 3 ∧ IsPrime p.2.toNat
  else IsPrime (normSq p).toNat

def disk (target p : Point) : Prop := Oct GPrime p ∧ normSq p ≤ normSq target

variable {K R : Int} {m n : Nat} {target p q : Point} {js : List Byte} {xs : List Point}

/-- The encoder uses x for the quotient and y for the remainder. Every legal jump fits in a
    byte, and decoding that byte lands at the intended point. -/
def pack (m : Nat) (p q : Point) : Nat :=
  (q.1-p.1+m).toNat * (2*m+1) + (q.2-p.2+m).toNat

theorem encode34 (close : distSq p q ≤ 34) :
    ∃ j : Byte, j.val = pack 5 p q ∧ add p (delta 5 j) = q := by
  have bounds := bounds_of_distSq (C := 5) (by decide) (by decide) close
  refine ⟨⟨pack 5 p q,by simp [pack]; omega⟩,rfl,?_⟩
  apply Prod.ext <;> simp [add,delta,pack] <;> omega

theorem encode36 (close : distSq p q ≤ 36) :
    ∃ j : Byte, j.val = pack 6 p q ∧ add p (delta 6 j) = q := by
  have bounds := bounds_of_distSq (C := 6) (by decide) (by decide) close
  refine ⟨⟨pack 6 p q,by simp [pack]; omega⟩,rfl,?_⟩
  apply Prod.ext <;> simp [add,delta,pack] <;> omega

private theorem landing (hx : 0 ≤ p.1) (hy : p.1 ≤ p.2)
    (h : primeTest p) : Oct GPrime p := by
  refine ⟨?_,hx,hy⟩
  unfold primeTest at h
  split at h
  · rename_i eq
    have abs : p.2.natAbs = p.2.toNat := by omega
    exact .inr (.inl ⟨eq,abs.symm ▸ h.2,by rw [abs]; exact h.1⟩)
  · exact .inl ⟨by omega,by omega,h⟩

private theorem ring (limit : normSq target ≤ R^2) (here : disk target p) :
    Ring (Oct GPrime) 0 R p :=
  ⟨here.1,by simpa using normSq_nonneg p, Int.le_trans here.2 limit⟩

private theorem follow (limit : normSq target ≤ R^2) (here : disk target p)
    (ok : check K m target p js = true)
    (primes : ∀ z ∈ landings m p js, primeTest z) :
    Walk.Checked K 0 R p js.length (landings m p js) target ∧
    Reach (Edge (disk target) K) p target := by
  induction js generalizing p with
  | nil =>
    obtain rfl := of_decide_eq_true ok
    exact ⟨.stop (ring limit here),.refl⟩
  | cons j js ih =>
    simp only [check,Bool.and_eq_true,decide_eq_true_eq] at ok
    obtain ⟨⟨pos,short,hx,hy,bound⟩,tail⟩ := ok
    rw [landings,List.forall_mem_cons] at primes
    have next : disk target (add p (delta m j)) := ⟨landing hx hy primes.1,bound⟩
    obtain ⟨checked,path⟩ := ih next tail primes.2
    have ne : p ≠ add p (delta m j) := jump_ne pos
    have dist : distSq p (add p (delta m j)) ≤ K := by rw [jump_size]; exact short
    exact ⟨.jump ⟨ring limit here,ring limit next,ne,dist⟩ checked,
           (Reach.single ⟨here,next,ne,dist⟩).trans path⟩

/-- The exact disk bound is retained in addition to the enclosing
    integer radius used by Walk.Checked. -/
theorem sound (lo : 2 ≤ normSq target) (hi : normSq target ≤ R^2)
    (ok : check K m target (1,1) js = true)
    (primes : ∀ z ∈ landings m (1,1) js, primeTest z) :
    Walk.Checked K 0 R (1,1) js.length (landings m (1,1) js) target ∧
    Reach (Edge (disk target) K) (1,1) target ∧
    Reach (Edge GPrime K) (1,1) target := by
  have start : disk target (1,1) := ⟨⟨prime_one_add_i,by decide⟩,lo⟩
  obtain ⟨route,path⟩ := follow hi start ok primes
  exact ⟨route,path,path.mono fun _ _ edge => ⟨edge.1.1.1,edge.2.1.1.1,edge.2.2⟩⟩

/-! ## What can any route possibly do?

These walks live in the entire Gaussian-prime graph. They may have
repeated vertices, leave the disk, or leave the octant. -/

inductive Steps (K : Int) : Nat → Point → Prop
  | start : Steps K 0 (1,1)
  | jump {n p q} : Steps K n p → Edge GPrime K p q → Steps K (n+1) q

theorem reachable_iff : Reach (Edge GPrime K) (1,1) p ↔ ∃ n, Steps K n p := by
  constructor
  · intro path
    induction path with
    | refl => exact ⟨0,.start⟩
    | step _ edge ih =>
      obtain ⟨n,prior⟩ := ih
      exact ⟨n+1,prior.jump edge⟩
  · rintro ⟨n,walk⟩
    induction walk with
    | start => exact .refl
    | jump _ edge ih => exact ih.step edge

private theorem extend (walk : Walk.Checked K 0 R p n xs q)
    (prior : Steps K m p) : Steps K (m+n) q := by
  induction walk generalizing m with
  | stop => exact prior
  | jump e _ ih =>
    have more := ih (prior.jump ⟨e.1.1.1,e.2.1.1.1,e.2.2⟩)
    rw [Nat.succ_add] at more
    exact more

theorem steps (walk : Walk.Checked K 0 R (1,1) n xs q) : Steps K n q := by
  simpa using extend walk .start

theorem north (walk : Steps 34 n p) : p.2 ≤ 1 + 5*(n : Int) := by
  induction walk with
  | start => decide
  | jump _ edge ih =>
    have bound := (bounds_of_distSq (C := 5) (by decide) (by decide) edge.2.2.2).2
    omega

/-- The elementary estimate ignores the last few jumps. -/
theorem elementary34 (walk : Steps 34 n E) : 4804600 ≤ n := by
  have h := north walk
  dsimp [E] at h
  omega

/-- The lowest point in the last layer of the checked ball about E. -/
theorem rim_height : (∀ p ∈ front 43, 24022932 ≤ p.2) ∧
    (∃ p ∈ front 43, p.2 = 24022932) := by decide +kernel

private theorem to_layer {i : Nat} (walk : Steps 34 n p)
    (le : i ≤ 43) (mem : p ∈ front i) : 4804630 ≤ n+i := by
  induction walk generalizing i with
  | start =>
    have far : ∀ i : Fin 44, ((1,1) : Point) ∉ front i.val := by decide +kernel
    exact False.elim (far ⟨i,by omega⟩ mem)
  | @jump n p q prior edge ih =>
    by_cases last : i = 43
    · subst i
      have low := rim_height.1 q mem
      have high := north (prior.jump edge)
      omega
    have prev := (neighbours (by omega) mem (edge_symm _ _ _ _ edge)).1
    rcases prev with h | h | h
    · have := ih (by omega) h
      omega
    · have := ih le h
      omega
    · have := ih (by omega) h
      omega

/-- Read the walk backwards from E until its first exit to layer 43.
    No particular entrance point or shortest suffix is assumed. -/
theorem lower34 (walk : Steps 34 n E) : 4804630 ≤ n :=
  to_layer (i := 0) walk (by decide) (by decide)

/-- On the radius-six disk, (x + 3y)^2 ≤ 360. The projection
    x + 3y is integral, attaining 18 at both (0,6) and (3,5). -/
theorem jump36 (close : distSq p q ≤ 36) :
    q.1 + 3*q.2 ≤ p.1 + 3*p.2 + 18 := by
  let x := q.1 - p.1
  let y := q.2 - p.2
  have identity : (x + 3*y)^2 + (3*x-y)^2 = 10*distSq p q := by
    unfold x y distSq
    grind
  have nonneg := sq_nonneg (3*x-y)
  have cap : x + 3*y ≤ 18 := by
    apply Int.le_of_not_gt
    intro bigger
    have := sq_mono (by decide : (0 : Int) ≤ 19) (show 19 ≤ x + 3*y by omega)
    omega
  unfold x y at cap
  omega

theorem projection (walk : Steps 36 n p) :
    p.1 + 3*p.2 ≤ 4 + 18*(n : Int) := by
  induction walk with
  | start => decide
  | jump _ edge ih =>
    have := jump36 edge.2.2.2
    omega

theorem lower36 (walk : Steps 36 n tip36) : 11521523 ≤ n := by
  have h := projection walk
  dsimp [tip36] at h
  omega

/-! ## Applying the check at 34 and 36 -/

private theorem arrives (walk : Walk.Checked 34 0 R p n xs E) :
    Retreat.Arrives p xs := by
  induction xs generalizing p n with
  | nil =>
    cases walk
    exact rfl
  | cons q xs ih =>
    cases walk with
    | jump e rest => exact ⟨⟨e.1.1.1,e.2.1.1.1,e.2.2⟩,ih rest⟩

theorem route34 (ok : check 34 5 E (1,1) js = true)
    (primes : ∀ z ∈ landings 5 (1,1) js, primeTest z) :
    Walk.Checked 34 0 24289452 (1,1) js.length (landings 5 (1,1) js) E ∧
    Reach (Edge (disk E) 34) (1,1) E ∧ Reach (Edge GPrime 34) (1,1) E ∧
    4804630 ≤ js.length ∧ 10 ≤ Retreat.inward (1,1) (landings 5 (1,1) js) := by
  obtain ⟨route,path,plane⟩ := sound (R := 24289452) (by decide) (by decide) ok primes
  exact ⟨route,path,plane,lower34 (steps route),Retreat.ten (arrives route)⟩

theorem route36 (ok : check 36 6 tip36 (1,1) js = true)
    (primes : ∀ z ∈ landings 6 (1,1) js, primeTest z) :
    Walk.Checked 36 0 66869528 (1,1) js.length (landings 6 (1,1) js) tip36 ∧
    Reach (Edge (disk tip36) 36) (1,1) tip36 ∧ Reach (Edge GPrime 36) (1,1) tip36 ∧
    11521523 ≤ js.length := by
  obtain ⟨route,path,plane⟩ := sound (R := 66869528) (by decide) (by decide) ok primes
  exact ⟨route,path,plane,lower36 (steps route)⟩

end TileOp.FromOne

/-! ## One in eight

This smaller question concerns just the 720 shortest routes between
Z and E. Store a route from E to Z for the halo test and read it
backwards for the two inward-jump tests. -/

namespace TileOp.Detour.Retreat
open Radial

set_option Elab.async false
set_option maxRecDepth 4096

def joint := shortest.filter fun xs =>
  decide (inward Z (home xs) = 11 ∧ beyond xs = 12)

theorem joint_iff {xs : List Point} : xs ∈ joint ↔
    Goes E xs ∧ xs.length = 43 ∧ Fits 17 xs ∧
    inward Z (home xs) = 11 ∧ streak 0 Z (home xs) = 5 := by
  rw [joint,List.mem_filter,decide_eq_true_eq]
  constructor
  · rintro ⟨mem,bill,depth⟩
    obtain ⟨walk,len⟩ := complete.mp mem
    have fits := ((clearance mem).2.2 17).mpr (by omega)
    have ret : home xs ∈ returningWalks := List.mem_map.mpr ⟨xs,mem,rfl⟩
    exact ⟨walk,len,fits,bill,cheapest _ ret bill⟩
  · rintro ⟨walk,len,fits,bill,_⟩
    have mem := complete.mpr ⟨walk,len⟩
    obtain ⟨low,_,rule⟩ := clearance mem
    have := (rule 17).mp fits
    exact ⟨mem,bill,by omega⟩

theorem ninety : joint.Nodup ∧ joint.length = 90 :=
  ⟨count.1.filter _,by decide +kernel⟩

end TileOp.Detour.Retreat
