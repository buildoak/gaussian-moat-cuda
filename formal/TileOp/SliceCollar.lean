import TileOp.Slice63
import TileOp.CollarTransfer

/-!
# Moving the collar in slice 063

Keep the x cut from Slice63 on both sides of the comparison. The
positive certificate must respect the same cut. The edge calculation
in MovingCollar works without an upper bound, even in the full plane.
The endpoint set and the largest attainable radius below are local.
-/

namespace TileOp.Slice63.Moving
open Radial Overgraph LastFour OneJump LastMetre LastThree MovingCollar

set_option Elab.async false

def Route (n : Nat) (xs : List Point) := MovingCollar.Route n xs ∧ Stays xs

def Bound := Upper Prime 40 inner wide (normSq T)

def End (K r R : Int) (z : Point) :=
  Arrived Prime K r R z ∧ SqrtSumLE (R^2) (normSq z) K

variable {r R K : Int} {p q : Point} {n : Nat} {xs : List Point}

private theorem prime (z : Point) (h : Prime z) : GPrime z := h.1.1

private theorem room : CollarTransfer.Room (normSq T) := ⟨by decide,by decide⟩

theorem of_wide (bound : Wide (normSq T)) : Bound := fun _ => Slice63.upper bound

theorem of_mask (bound : Slice63.Residual (normSq D)) : Bound :=
  of_wide (unmasked bound (by decide))

theorem transfer (bound : Bound) (hr : Shift r) (hk : Range K)
    (arrival : Arrived Prime K r R q) : normSq q < inner^2 ∨ Slice63.Reached q :=
  CollarTransfer.transfer prime bound room hr hk arrival

theorem upper (bound : Bound) (hr : Shift r) (hk : Range K) :
    Upper Prime K r R (normSq T) :=
  CollarTransfer.upper prime bound room hr hk

theorem reached (route : Route n xs) : Slice63.Reached T :=
  Slice63.reached_of_walk route.1 (stays_cons.mpr ⟨by decide,route.2⟩) (by decide) (by decide)

theorem phase_upper (bound : Slice63.Residual (normSq D)) (hr : Shift r) (hk : Range K)
    (last : End K r far q) : Phase K q := by
  have high : normSq V < normSq q := by
    apply Int.lt_of_not_ge
    intro le
    exact (by decide : ¬ SqrtSumLE (far^2) (normSq V) 49)
      (last.2.mono (normSq_nonneg _) (Int.le_trans (by decide) hk.1)
        (Int.le_refl _) le hk.2)
  have old : Slice63.Reached q := (transfer (of_mask bound) hr hk last.1).resolve_left
    (Int.not_lt.mpr (Int.le_trans (by decide) (Int.le_of_lt high)))
  have listed : Listed q := by
    apply Classical.byContradiction
    intro other
    exact (Int.not_le.mpr high) (Int.le_trans (Slice63.unlisted bound old other) (Int.le_of_lt below_V))
  rcases listed with rfl | rfl | rfl
  · exact .inl ⟨(finish_T hk).mp last.2, rfl⟩
  · exact .inr ⟨(finish_U hk).mp last.2, rfl⟩
  · exact False.elim (Int.lt_irrefl _ high)

theorem arrived (walk : Walk.Checked 40 inner 855184848 start n xs q) (stays : Stays xs)
    (hr : Shift r) (hk : Range K) (outer : 855184848 ≤ R) :
    Arrived Prime K r R q := by
  have path := moved walk hr hk outer
  obtain ⟨a,b,seen⟩ := checked path (stays_cons.mpr ⟨by decide,stays⟩)
  exact ⟨b,start,⟨a,start_fits hr hk⟩,seen⟩

/-- The prefix to P is already in the slice. All the new sites have
    their own coordinate checks. -/
theorem turn (route : Route n xs) :
    ∃ i ys, Walk.Checked 40 inner 855184848 start i ys U ∧ Stays ys ∧
      ∀ z ∈ start :: ys, ¬ Inside z := by
  obtain ⟨j,prefixSites,_,eq,prefixWalk,clean⟩ :=
    first_entry route.1 (by decide) (by decide)
  have first : Stays prefixSites := (stays_append.mp (eq ▸ route.2)).1
  refine ⟨_,_,(prefixWalk.append from_P).append to_U,
    stays_append.mpr ⟨stays_append.mpr ⟨first,back_stays⟩,U_stays⟩,?_⟩
  intro z h
  rw [← List.cons_append,← List.cons_append,List.mem_append,List.mem_append] at h
  exact h.elim (fun earlier => earlier.elim (clean z) (back_out z)) (viaU_out z)

theorem bypass (route : Route n xs) (hr : Shift r) (hk : Range K) (big : 48 ≤ K) :
    ∃ i ys, Walk.Checked K r far start i ys U ∧ Stays ys ∧
      Inner Prime K r far start ∧ Outer Prime K r far U ∧
      ∀ z ∈ start :: ys, ¬ Inside z := by
  obtain ⟨i,ys,alt,stays,out⟩ := turn route
  have path := moved alt hr hk (R := far) (by decide)
  obtain ⟨a,b,_⟩ := checked path (stays_cons.mpr ⟨by decide,stays⟩)
  exact ⟨i,ys,path,stays,⟨a,start_fits hr hk⟩,⟨b,(finish_U hk).mpr big⟩,out⟩

theorem phase_lower (route : Route n xs) (hr : Shift r) (hk : Range K)
    (which : Phase K q) : End K r far q := by
  rcases which with ⟨big, rfl⟩ | ⟨big, rfl⟩
  · exact ⟨arrived route.1 route.2 hr hk (by decide), (finish_T hk).mpr big⟩
  · obtain ⟨_,_,path,stays,_⟩ := turn route
    exact ⟨arrived path stays hr hk (by decide), (finish_U hk).mpr big⟩

/-- No endpoint at 40 or 41, just T from 42 to 47, and exactly T
    and U at 48 and 49. The endpoint convention is slice 063. -/
theorem endpoints (bound : Slice63.Residual (normSq D)) (route : Route n xs)
    (hr : Shift r) (hk : Range K) : End K r far q ↔ Phase K q :=
  ⟨phase_upper bound hr hk, phase_lower route hr hk⟩

private theorem crosses_iff : Crosses Prime K r R ↔ ∃ z, End K r R z := by
  constructor
  · rintro ⟨x, y, a, b, path⟩
    exact ⟨y, ⟨b.1, x, a, path⟩, b.2⟩
  · rintro ⟨y, ⟨site, x, a, path⟩, b⟩
    exact ⟨x, y, a, ⟨site, b⟩, path⟩

theorem span (route : Route n xs) (hr : Shift r) (hk : Range K) :
    Crosses Prime K r (limit K) := by
  have h : 855184848 ≤ limit K := by unfold limit; split <;> decide
  refine crosses_iff.mpr ⟨T, arrived route.1 route.2 hr hk h, ?_⟩
  unfold limit
  split
  · exact (by decide : SqrtSumLE (855184848^2) (normSq T) 40).mono
      (normSq_nonneg _) (by decide) (Int.le_refl _) (Int.le_refl _) hk.1
  · exact (finish_T hk).mpr (by omega)

theorem no_larger (bound : Bound) (hr : Shift r) (hk : Range K)
    (cross : Crosses Prime K r R) : R ≤ limit K := by
  obtain ⟨z, reached, finish⟩ := crosses_iff.mp cross
  have small := upper bound hr hk z reached
  have low : 0 ≤ K := Int.le_trans (by decide) hk.1
  unfold limit
  split
  next l =>
    apply Int.le_of_not_gt
    intro over
    have high := sq_mono (by decide : 0 ≤ far) (show far ≤ R from over)
    exact (by decide : ¬ SqrtSumLE (far^2) (normSq T) 41)
      (finish.mono (normSq_nonneg _) low high small l)
  next =>
    apply Int.le_of_not_gt
    intro over
    have high := sq_mono (by decide : 0 ≤ far + 1) (show far + 1 ≤ R from over)
    exact (by decide : ¬ SqrtSumLE ((far + 1)^2) (normSq T) 49)
      (finish.mono (normSq_nonneg _) low high small hk.2)

/-- The ordinary, unmasked bound suffices for the maximum radius. -/
theorem maximum (bound : Bound) (route : Route n xs) (hr : Shift r) (hk : Range K) :
    Crosses Prime K r (limit K) ∧ ∀ R, Crosses Prime K r R → R ≤ limit K :=
  ⟨span route hr hk, fun _ => no_larger bound hr hk⟩

theorem far_iff (bound : Bound) (route : Route n xs) (hr : Shift r) (hk : Range K) :
    Crosses Prime K r far ↔ 42 ≤ K := by
  constructor
  · intro cross
    have le := no_larger bound hr hk cross
    unfold limit far at le
    split at le <;> omega
  · intro big
    exact crosses_iff.mpr ⟨T, phase_lower route hr hk (.inl ⟨big, rfl⟩)⟩

/-- The largest attainable integer width at the chosen inner radius. -/
theorem maximal_width (bound : Bound) (route : Route n xs) (hr : Shift r) (hk : Range K) :
    let w := (limit K - r).toNat
    Crosses Prime K r (r + w) ∧ ∀ u : Nat, Crosses Prime K r (r + u) → u ≤ w := by
  obtain ⟨attained, largest⟩ := maximum bound route hr hk
  have high := hr.2
  have l : r ≤ limit K := by unfold limit far; split <;> omega
  dsimp only
  constructor
  · rw [show r + ((limit K - r).toNat : Int) = limit K by omega]
    exact attained
  · intro u h
    have := largest _ h
    omega


/-! ## Which jump is compulsory? -/

theorem frozen {L : Int} (hr : Shift r) (hk : Range K) (hl : Range L) (R : Int) :
    Edge (Ring Prime r R) K = Edge (Ring Prime r R) L := by
  funext x y
  apply propext
  have h (z : Point) : Prime z → GPrime z := prime z
  exact (same_edges h hr hk R x y).trans (same_edges h hr hl R x y).symm

/-- Two actual pairs of primes in the annulus witness both ends
    of the interval, even without the long route or an upper bound. -/
theorem edge_tests (hr : Shift r) (K : Int) :
    (Edge (Ring Prime r far) K P A ↔ 40 ≤ K) ∧
    (Edge (Ring Prime r far) K Q C ↔ 50 ≤ K) := by
  have keep {z : Point} (pr : GPrime z) (oct : 0 ≤ z.1 ∧ z.1 ≤ z.2) (yes : left ≤ z.1) (lo : 855000000^2 ≤ normSq z)
      (hi : normSq z ≤ far^2) : Ring Prime r far z :=
    ⟨⟨⟨pr,oct⟩,yes⟩,Int.le_trans (sq_mono (Int.le_trans (by decide) hr.1) hr.2) lo,hi⟩
  rw [show (40 : Int) = distSq P A by decide, show (50 : Int) = distSq Q C by decide]
  exact ⟨⟨fun e => e.2.2.2, fun h => ⟨keep prime_P (by decide) (by decide) (by decide) (by decide),
    keep (prime_inside (by decide)) (by decide) (by decide) (by decide) (by decide), by decide, h⟩⟩,
    ⟨fun e => e.2.2.2, fun h => ⟨keep prime_Q (by decide) (by decide) (by decide) (by decide),
    keep (prime_inside (by decide)) (by decide) (by decide) (by decide) (by decide), by decide, h⟩⟩⟩

theorem plateau (hr : Shift r) :
    Edge (Ring Prime r far) K = Edge (Ring Prime r far) 40 ↔ Range K := by
  constructor
  · intro eq
    have bounds := edge_tests hr K
    rw [eq, (edge_tests hr 40).1, (edge_tests hr 40).2] at bounds
    unfold Range
    omega
  · intro hk
    exact frozen hr hk ⟨by decide, by decide⟩ far

private theorem single_finish (bound : Slice63.Residual (normSq D)) (hr : Shift r) (hk : Range K)
    (lt : K < 48) (a : Inner Prime K r far p) (b : Outer Prime K r far q)
    (path : Reach (Edge (Ring Prime r far) K) p q) : q = T := by
  rcases phase_upper bound hr hk (q := q) ⟨⟨b.1, p, a, path⟩, b.2⟩ with h | h
  · exact h.2
  · exact False.elim (Int.not_le.mpr lt h.1)

/-- Choose E to consist of the directed edges used on a particular
    octant walk. The upper bound alone forces the entry P → A. -/
theorem forced {E : Point → Point → Prop} (bound : Slice63.Residual (normSq D))
    (hr : Shift r) (hk : Range K) (lt : K < 48)
    (steps : ∀ u v, E u v → Edge (Ring Prime r far) K u v)
    (a : Inner Prime K r far p) (b : Outer Prime K r far q)
    (path : Reach E p q) : E P A := by
  have finish := single_finish bound hr hk lt a b (path.mono steps)
  apply LastFour.forced_entry hk.2 _ (not_in_inner (start_transfer hr hk a.2).2) path
  · rw [finish]
    decide
  · intro u v edge
    have h := steps u v edge
    exact ⟨h.1.1.1.1,h.2.1.1.1.1,h.2.2⟩

theorem checked_forced (bound : Slice63.Residual (normSq D))
    (hr : Shift r) (hk : Range K) (lt : K < 48)
    (a : Inner Prime K r far p) (b : Outer Prime K r far q)
    (path : Walk.Checked K r far p n xs q) (stays : Stays xs) : [P,A] <:+: p :: xs := by
  have finish := single_finish bound hr hk lt a b (checked path (stays_cons.mpr ⟨a.1.1.2,stays⟩)).2.2
  exact checked_entry hk.2 path (not_in_inner (start_transfer hr hk a.2).2)
    (by rw [finish]; decide)

end TileOp.Slice63.Moving
