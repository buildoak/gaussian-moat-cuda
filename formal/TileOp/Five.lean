import TileOp.FromOne

/-!
# Why four consecutive best steps are impossible

With jumps of length at most six, how many are needed to get to
(33129139,58086090)? Measure height by x + 3 y, as in FromOne.
A prime of height above seven can never be on a line whose height
is divisible by five. Out of every four steps above seven at least
one must give up two units of height.

No path, boundary file or upper bound on the component is an input.
-/

namespace TileOp.FromOne.Five
open Radial

set_option Elab.async false

variable {p q : Point} {n : Nat}

def height (p : Point) : Int := p.1 + 3 * p.2

theorem residues (hp : GPrime p) (large : 7 < height p) :
    height p % 2 = 1 ∧ height p % 5 ≠ 0 := by
  rcases hp with ⟨_, _, prime⟩ | ⟨hx, prime, hy⟩ | ⟨hy, prime, hx⟩
  · have product : normSq p = height p * (p.1 - 3*p.2) + 10*p.2^2 := by
      unfold height normSq
      grind
    have big : 5 < normSq p := by
      have id : height p ^ 2 + (3*p.1 - p.2)^2 = 10 * normSq p := by
        unfold height normSq
        grind
      have := sq_nonneg (3*p.1 - p.2)
      have := sq_mono (by decide : (0:Int) ≤ 8) (show 8 ≤ height p by omega)
      omega
    have avoid (d : Nat) (hd : d = 2 ∨ d = 5) (h : height p % d = 0) : False := by
      obtain ⟨k,hk⟩ := Int.dvd_of_emod_eq_zero h
      have dvd : (d : Int) ∣ normSq p := by
        rw [product,hk]
        rcases hd with rfl | rfl
        · exact ⟨k*(p.1 - 3*p.2) + 5*p.2^2,by grind⟩
        · exact ⟨k*(p.1 - 3*p.2) + 2*p.2^2,by grind⟩
      have hdvd : d ∣ (normSq p).toNat := by
        rcases hd with rfl | rfl <;> omega
      have := prime.2 d hdvd
      omega
    have two : height p % 2 ≠ 0 := avoid 2 (by decide)
    have five : height p % 5 ≠ 0 := avoid 5 (by decide)
    omega
  · unfold height at *
    have f := prime.2 5
    omega
  · unfold height at *
    have f := prime.2 5
    omega

/-- On the allowed lines the extra term takes the values 0, 2, 4, 6.
    It drops by two on each gain of eighteen. -/
def score (p : Point) := 4 * height p + (height p + 3) % 10

theorem bonus (hp : GPrime p) (a : 7 < height p) : (height p + 3) % 10 ≤ 6 := by
  obtain ⟨u,v⟩ := residues hp a
  have h : (height p + 3) % 10 ≠ 8 := by
    intro eq
    apply v
    have : height p = 10*((height p+3)/10) + 5 := by omega
    have hd : 5 ∣ height p := ⟨2*((height p+3)/10) + 1,by omega⟩
    exact Int.emod_eq_zero_of_dvd hd
  omega

theorem increase (step : Edge GPrime 36 p q)
    (a : 7 < height p) (b : 7 < height q) : score q ≤ score p + 70 := by
  obtain ⟨u,v⟩ := residues step.1 a
  obtain ⟨s,t⟩ := residues step.2.1 b
  have h : height q ≤ height p + 18 := jump36 step.2.2.2
  have small := bonus step.2.1 b
  unfold score
  by_cases eq : height q = height p + 18
  · have ev : (height q + 3) % 10 + 2 = (height p + 3) % 10 := by
      rcases Int.lt_trichotomy ((height q+3)/10) ((height p+3)/10+2) with l | l | l <;> omega
    omega
  · have : height q ≤ height p + 16 := by omega
    omega

theorem blocks (a b c d : Point) (e : Point)
    (w : Edge GPrime 36 a b) (x : Edge GPrime 36 b c)
    (y : Edge GPrime 36 c d) (z : Edge GPrime 36 d e)
    (ha : 7 < height a) (hb : 7 < height b) (hc : 7 < height c)
    (hd : 7 < height d) (he : 7 < height e) :
    height e ≤ height a + 70 := by
  have h₁ := increase w ha hb
  have h₂ := increase x hb hc
  have h₃ := increase y hc hd
  have h₄ := increase z hd he
  have start := bonus w.1 ha
  have last := bonus z.2.1 he
  have := (residues w.1 ha).1
  have := (residues z.2.1 he).1
  unfold score at *
  omega

theorem projected (walk : Steps 36 n p) : score p ≤ 28 + 70 * (n : Int) := by
  induction walk with
  | start => decide
  | @jump n p q _ edge ih =>
    by_cases b : 7 < height q
    · by_cases a : 7 < height p
      · have := increase edge a b
        omega
      · have h : height q ≤ height p + 18 := jump36 edge.2.2.2
        obtain ⟨odd,five⟩ := residues edge.2.1 b
        have small := bonus edge.2.1 b
        have bound : height q ≤ 23 := by
          have : height q ≠ 25 := by intro e; apply five; rw [e]; decide
          omega
        unfold score
        omega
    · unfold score
      omega

theorem lower (walk : Steps 36 n tip36) : 11850709 ≤ n := by
  have bound := projected walk
  rw [show score tip36 = 829549638 by decide] at bound
  omega

/-! One small question. At (1,4) ask for a height gain of
    seventy in four jumps and insist on ending at (5,26).
    No restriction on intermediate vertices is needed. -/

private instance (p : Point) : Decidable (GPrime p) := by
  letI := Annulus.trialPrime
  unfold GPrime Gaussian
  infer_instance

private instance (p q : Point) : Decidable (Edge GPrime 36 p q) := by
  unfold Edge
  infer_instance

def offsets : List Point := [(0,6),(3,5),(2,5),(1,5),(4,4)]

private theorem fast (step : Edge GPrime 36 p q) (gain : height p + 16 ≤ height q) :
    (q.1-p.1,q.2-p.2) ∈ offsets := by
  have table : ∀ i j : Fin 13, ((i.val:Int)-6)^2 + ((j.val:Int)-6)^2 ≤ 36 →
      16 ≤ (i.val:Int)-6 + 3*((j.val:Int)-6) →
      ((i.val:Int)-6,(j.val:Int)-6) ∈ offsets := by decide +kernel
  have d := step.2.2.2
  obtain ⟨x,y⟩ := bounds_of_distSq (C:=6) (by decide) (by decide) d
  let i : Fin 13 := ⟨(q.1-p.1+6).toNat,by omega⟩
  let j : Fin 13 := ⟨(q.2-p.2+6).toNat,by omega⟩
  have a : (i.val:Int)-6 = q.1-p.1 := by dsimp [i]; omega
  have b : (j.val:Int)-6 = q.2-p.2 := by dsimp [j]; omega
  specialize table i j
  rw [a,b] at table
  rw [distSq_symm] at d
  unfold height at gain
  exact table d (by omega)

def options (p : Point) : List Point :=
  (offsets.map (fun v => (p.1+v.1,p.2+v.2))).filter (fun q => decide (Edge GPrime 36 p q))

private theorem take (h : q ∈ options p) : Edge GPrime 36 p q :=
  of_decide_eq_true (List.mem_filter.mp h).2

private theorem put (h : Edge GPrime 36 p q) (g : height p + 16 ≤ height q) :
    q ∈ options p :=
  List.mem_filter.mpr ⟨List.mem_map.mpr
    ⟨_,fast h g,by apply Prod.ext <;> dsimp <;> omega⟩,decide_eq_true h⟩

def roads : List (Point × Point × Point) :=
  (options (1,4)).flatMap fun x =>
  (options x).flatMap fun y =>
  (options y).flatMap fun z =>
  if (5,26) ∈ options z then [(x,y,z)] else []

theorem all_roads (x y z : Point) :
    (x,y,z) ∈ roads ↔ Edge GPrime 36 (1,4) x ∧ Edge GPrime 36 x y ∧
       Edge GPrime 36 y z ∧ Edge GPrime 36 z (5,26) := by
  constructor
  · intro h
    obtain ⟨a,ha,r⟩ := List.mem_flatMap.mp h
    obtain ⟨b,hb,r⟩ := List.mem_flatMap.mp r
    obtain ⟨c,hc,r⟩ := List.mem_flatMap.mp r
    split at r
    · rename_i d
      cases List.mem_singleton.mp r
      exact ⟨take ha, take hb, take hc, take d⟩
    · contradiction
  · rintro ⟨a,b,c,d⟩
    have h₁ := jump36 a.2.2.2
    have h₂ := jump36 b.2.2.2
    have h₃ := jump36 c.2.2.2
    have h₄ := jump36 d.2.2.2
    dsimp at h₁ h₄
    refine List.mem_flatMap.mpr ⟨x,put a ?_,List.mem_flatMap.mpr
      ⟨y,put b ?_,List.mem_flatMap.mpr ⟨z,put c ?_,?_⟩⟩⟩
    · dsimp [height]; omega
    · dsimp [height]; omega
    · dsimp [height]; omega
    · rw [if_pos (put d (by dsimp [height]; omega))]
      exact List.mem_singleton_self _

set_option maxRecDepth 4096 in
theorem three_roads : roads =
    [((1,10),(1,16),(4,21)), ((1,10),(4,15),(4,21)), ((4,9),(4,15),(4,21))] := by
  decide +kernel

end TileOp.FromOne.Five
