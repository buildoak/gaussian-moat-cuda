import Effect

/-!
# The 205 pairs are still exactly the 205 pairs in the annulus

`PairsLost` allows walks in the entire plane. If we restrict the
two graphs to the octant annulus, could some *additional* pairs now
need the bad landings? Any component using a new dot is already so
far inside that it cannot tell we took the rest of the plane away.
-/

namespace TileOp.Landings
open Radial FalseBridge

def keepIn (g : Point → Prop) := Ring (Oct g) inner outer

private theorem compare (p : Point) :
    (∀ z, Reach (Edge wrong 40) p z → Boxes z) ∨
    (∀ z, Reach (Edge wrong 40) p z → wrong z → GPrime z) := by
  by_cases all : ∀ z, Reach (Edge wrong 40) p z → wrong z → GPrime z
  · exact .inr all
  left
  intro z h
  apply Classical.byContradiction
  intro no
  apply all
  intro w path extra
  apply Classical.byContradiction
  intro bad
  exact no (boxes extra bad ((path.symm (edge_symm _ _)).trans h))

private theorem clip {p q : Point} {g : Point → Prop}
    (sub : ∀ z, g z → wrong z) (safe : ∀ z, Reach (Edge wrong 40) p z → Boxes z)
    (path : Reach (Edge g 40) p q) :
    Reach (Edge (keepIn g) 40) p q := by
  have stays {z} (at_z : Reach (Edge g 40) p z) (pr : g z) : keepIn g z := by
    have here := safe z (at_z.mono fun x y e => ⟨sub x e.1,sub y e.2.1,e.2.2⟩)
    obtain ⟨hx,hy,lo,hi⟩ := away here
    change Ring (Oct g) 855000001 855262145 z
    exact ⟨⟨pr,by omega,by omega⟩,by omega,by omega⟩
  induction path with
  | refl => exact .refl
  | step first e ih => exact ih.step ⟨stays first e.1,stays (first.step e) e.2.1,e.2.2⟩

private theorem lift_path {p q : Point} {g : Point → Prop}
    (h : Reach (Edge (keepIn g) 40) p q) : Reach (Edge g 40) p q :=
  h.mono fun _ _ e => ⟨e.1.1.1,e.2.1.1.1,e.2.2⟩

private theorem avoid {p q : Point}
    (real : ∀ z, Reach (Edge wrong 40) p z → wrong z → GPrime z)
    (path : Reach (Edge (keepIn wrong) 40) p q) :
    Reach (Edge (keepIn GPrime) 40) p q := by
  have dot {z} (to_z : Reach (Edge (keepIn wrong) 40) p z) (m : keepIn wrong z) :
      keepIn GPrime z := ⟨⟨real z (lift_path to_z) m.1.1,m.1.2⟩,m.2⟩
  induction path with
  | refl => exact .refl
  | step first e ih => exact ih.step ⟨dot first e.1,dot (first.step e) e.2.1,e.2.2⟩

/-- Do the count in just the region searched by the two farms and
    their neighbours. All pairs are unordered pairs of *true* primes. -/
theorem clipped {p q : Point} :
    (keepIn GPrime p ∧ keepIn GPrime q ∧ Reach (Edge (keepIn wrong) 40) p q ∧
      ¬ Reach (Edge (keepIn GPrime) 40) p q) ↔
    (p,q) ∈ list ∨ (q,p) ∈ list := by
  constructor
  · rintro ⟨x,y,path,no⟩
    rcases compare p with safe | real
    · exact answer.mp ⟨x.1.1,y.1.1,lift_path path,fun go =>
        no (clip (fun _ m => .inl m) safe go)⟩
    · exact False.elim (no (avoid real path))
  · intro h
    have gain := answer.mpr h
    have both : keepIn GPrime p ∧ keepIn GPrime q := by
      rcases h with m | m
      · exact in_ring m
      · exact (in_ring m).symm
    have safe : ∀ z, Reach (Edge wrong 40) p z → Boxes z := by
      intro z path
      rcases origins gain with ⟨x,_⟩ | ⟨x,_⟩
      · exact boxes (.inr (.inl rfl)) not_prime_Z ((three.mpr x).trans path)
      · exact .inr (Twin.bounds (large.mp ((large.mpr x).trans path)))
    exact ⟨both.1,both.2,clip (fun _ h => h) safe gain.2.2.1,
      fun route => gain.2.2.2 (lift_path route)⟩

private theorem inside {p : Point} (h : Inner (Oct wrong) 40 inner outer p) :
    ∀ z, Reach (Edge wrong 40) p z → wrong z → GPrime z := by
  rcases compare p with stay | real
  · have b := stay p .refl
    have := away b
    have test := (no_mark b).1
    change ¬ (normSq p - 855000001^2 - 40)^2 ≤ 4 * 855000001^2 * 40 at test
    have hh : SqrtSumLE (normSq p) (855000001^2) 40 := h.2
    exact False.elim (test (hh.resolve_left (by omega)))
  · exact real

/-- From *any* place in the inner collar the same endpoints work.
    This is deliberately silent as to whether there is a crossing. -/
theorem same_walk {p q : Point} (start : Inner (Oct wrong) 40 inner outer p)
    (path : Reach (Edge (keepIn wrong) 40) p q) :
    Inner (Oct GPrime) 40 inner outer p ∧ Reach (Edge (keepIn GPrime) 40) p q :=
  ⟨⟨⟨⟨inside start p .refl start.1.1.1,start.1.1.2⟩,start.1.2⟩,start.2⟩,avoid (inside start) path⟩

theorem crossing :
    Crosses (Oct wrong) 40 inner outer ↔ Crosses (Oct GPrime) 40 inner outer := by
  constructor
  · rintro ⟨p,q,h,k,path⟩
    have real := inside h q (lift_path path) k.1.1.1
    have own := same_walk h path
    exact ⟨p,q,own.1,⟨⟨⟨real,k.1.1.2⟩,k.1.2⟩,k.2⟩,own.2⟩
  · rintro ⟨p,q,h,k,path⟩
    have le (z) (m : keepIn GPrime z) : keepIn wrong z :=
      ⟨⟨.inl m.1.1,m.1.2⟩,m.2⟩
    exact ⟨p,q,⟨le p h.1,h.2⟩,⟨le q k.1,k.2⟩,
      path.mono fun x y e => ⟨le x e.1,le y e.2.1,e.2.2⟩⟩

end TileOp.Landings
