import TileOp.Bands

/-!
# The origin is allowed as the initial position, but is not a prime

The origin can be inside an unusually wide guard even when it cannot
reach the new band. May we leave it out of the handoff? First compute
all connections and marks in the old disk, including the origin.
Then suppress its record. The old equivalence classes already contain
every connection that could have used it.
-/

namespace TileOp.Bands
open Radial Frontier

def away (h : Handoff) : Handoff where
  contact p := h.contact p ∧ ¬ zero p
  same p q := h.same p q ∧ ¬ zero p ∧ ¬ zero q
  bit p := h.bit p ∧ ¬ zero p

variable {P : Point → Prop} {K N M W : Int} {p q : Point}

private theorem fresh (hn : 0 ≤ N) (hp : band P N M p) : ¬ zero p := by
  rintro rfl
  exact Int.not_lt_of_ge hn hp.2

private theorem band_without (P : Point → Prop) (hn : 0 ≤ N) :
    band (world P) N M = band P N M := by
  funext x
  apply propext
  constructor
  · intro h
    exact ⟨⟨h.1.1.resolve_left (fresh hn h),h.1.2⟩,h.2⟩
  · intro h
    exact ⟨⟨.inr h.1.1,h.1.2⟩,h.2⟩

private theorem active_away (h : Handoff) (hn : 0 ≤ N) :
    active (away h) (band P N M) p ↔ active h (band P N M) p ∧ ¬ zero p := by
  constructor
  · rintro (old|new)
    · exact ⟨.inl old.1,old.2⟩
    · exact ⟨.inr new,fresh hn new⟩
  · rintro ⟨old|new,ne⟩
    · exact .inl ⟨old,ne⟩
    · exact .inr new

private theorem link_away (h : Handoff) (hn : 0 ≤ N) :
    link (away h) (band P N M) K p q ↔ link h (band P N M) K p q ∧ ¬ zero p ∧ ¬ zero q := by
  constructor
  · rintro (s|⟨⟨a,b,d⟩,one⟩)
    · exact ⟨.inl s.1,s.2⟩
    · have x := (active_away h hn).mp a
      have y := (active_away h hn).mp b
      exact ⟨.inr ⟨⟨x.1,y.1,d⟩,one⟩,x.2,y.2⟩
  · rintro ⟨s|⟨⟨a,b,d⟩,one⟩,x,y⟩
    · exact .inl ⟨s,x,y⟩
    · exact .inr ⟨⟨(active_away h hn).mpr ⟨a,x⟩,(active_away h hn).mpr ⟨b,y⟩,d⟩,one⟩

/-- Use a one-step extension at the origin rather than putting it in
    the new handoff. Two consecutive old links compose to one. -/
private theorem pass {big small : Point → Point → Prop} {Q : Point → Prop}
    (keep : ∀ x y, big x y → ¬ zero x → ¬ zero y → small x y)
    (splice : ∀ x y z, big x y → zero y → big y z → big x z)
    (beginning : ∀ x, ¬ zero x → (p = x ∨ zero p ∧ big p x) → Q x)
    (next : ∀ x y, Q x → small x y → Q y)
    (path : Reach big p q) (endpt : ¬ zero q) : Q q := by
  have aux : ∀ x, ¬ zero x → (q = x ∨ zero q ∧ big q x) → Q x := by
    clear endpt
    induction path with
    | refl => exact beginning
    | @step a b _ e ih =>
      intro x hx tail
      have link : big a x := by
        rcases tail with rfl|t
        · exact e
        · exact splice _ _ _ e t.1 t.2
      by_cases o : zero a
      · exact ih x hx (.inr ⟨o,link⟩)
      · exact next a x (ih a o (.inl rfl)) (keep a x link o hx)
  exact aux _ endpt (.inl rfl)

private theorem old_only (hn : 0 ≤ N) (hk : K ≤ N)
    (e : link (source P K W N) (band P N M) K p q)
    (touch : zero p ∨ zero q) : (source P K W N).same p q := by
  rcases e with old|⟨jump,one⟩
  · exact old
  · have le := Int.le_trans jump.2.2.2 hk
    rcases touch with rfl|rfl
    · have h := one.resolve_left (fun a => fresh hn a rfl)
      rw [distSq_symm] at le
      have : normSq q ≤ N := by simpa [distSq,normSq] using le
      exact (Int.not_lt_of_ge this h.2).elim
    · have h := one.resolve_right (fun a => fresh hn a rfl)
      have : normSq p ≤ N := by simpa [distSq,normSq] using le
      exact (Int.not_lt_of_ge this h.2).elim

/-- §7.3. The disk owns the cut, so even K = N is sufficient. The old
    bit at each retained prime has to be saved before suppressing zero. -/
theorem prime_only (P : Point → Prop) (hn : 0 ≤ N) (hk : K ≤ N)
    (le : N ≤ M) (width : 0 ≤ W) (wide : K ≤ W) :
    advance (away (source P K W N)) (band P N M) zero K W M =
      away (source P K W M) := by
  have big := stitch (world P) zero le width wide
  rw [band_without P hn] at big
  change advance (source P K W N) _ _ _ _ _ = source P K W M at big
  rw [← big]
  let h := source P K W N
  let B := band P N M
  let E := link h B K
  let D := link (away h) B K
  let F := flags h B zero
  let G := flags (away h) B zero
  let out := advance (away h) B zero K W M
  let other := away (advance h B zero K W M)
  have keep (x y) (e : E x y) (a : ¬ zero x) (b : ¬ zero y) : D x y :=
    (link_away h hn).mpr ⟨e,a,b⟩
  have lift (x y) (e : D x y) : E x y := ((link_away h hn).mp e).1
  have splice (x y z) (a : E x y) (o : zero y) (b : E y z) : E x z := by
    have l := old_only hn hk a (.inr o)
    have r := old_only hn hk b (.inl o)
    exact .inl ⟨l.1,r.2.1,l.2.2.trans r.2.2⟩
  have sites (x) : out.contact x ↔ other.contact x := by
    change active (away h) (band P N M) x ∧ guard W M x ↔
      (active h (band P N M) x ∧ guard W M x) ∧ ¬ zero x
    rw [active_away h hn]
    exact and_right_comm
  have marks (x) : out.bit x ↔ other.bit x := by
    constructor
    · rintro ⟨activeX,a,flag,path⟩
      have b := (sites x).mp activeX
      have f : F a := flag.imp_left fun t => t.1
      exact ⟨⟨b.1,a,f,Reach.mono path lift⟩,b.2⟩
    · rintro ⟨⟨activeX,a,flag,path⟩,nz⟩
      have root : h.bit a := flag.resolve_right fun r => fresh hn r.1 r.2
      refine ⟨(sites x).mpr ⟨activeX,nz⟩,?_⟩
      apply pass (Q := marked D G) keep splice _ _ path nz
      · intro b pos via
        have v : h.bit b := by
          rcases via with rfl|⟨o,e⟩
          · exact root
          · have old := old_only hn hk e (.inl o)
            obtain ⟨_,s,seed,r⟩ := root
            exact ⟨old.2.1,s,seed,r.trans old.2.2⟩
        exact ⟨b,.inl ⟨v,pos⟩,.refl⟩
      · rintro u v ⟨s,f,r⟩ e
        exact ⟨s,f,.step r e⟩
  have relation (x y) : out.same x y ↔ other.same x y := by
    constructor
    · rintro ⟨a,b,path⟩
      have i := (sites x).mp a
      have j := (sites y).mp b
      exact ⟨⟨i.1,j.1,path.mono lift⟩,i.2,j.2⟩
    · rintro ⟨⟨a,b,path⟩,nz,ny⟩
      refine ⟨(sites x).mpr ⟨a,nz⟩,(sites y).mpr ⟨b,ny⟩,?_⟩
      apply pass (Q := Reach D x) keep splice _ _ path ny
      · rintro u _ (rfl|e)
        · exact .refl
        · exact (nz e.1).elim
      · exact fun _ _ r e => .step r e
  change Handoff.mk out.contact out.same out.bit =
    Handoff.mk other.contact other.same other.bit
  exact congr (congr (congrArg Handoff.mk (funext fun x => propext (sites x)))
    (funext fun x => funext fun y => propext (relation x y)))
    (funext fun x => propext (marks x))

end TileOp.Bands
