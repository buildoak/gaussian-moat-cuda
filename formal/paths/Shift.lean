import TileOp.Boundary
import TileOp.PrimeCertificate

namespace TileOp.Rejected
open Lucas Radial Boundary
set_option maxRecDepth 4096

theorem p2 : IsPrime 2 := check_sound 2 1 [] rfl
theorem p3 : IsPrime 3 := check_sound 3 2 [⟨2, p2⟩] rfl
theorem p5 : IsPrime 5 := check_sound 5 2 [⟨2, p2⟩, ⟨2, p2⟩] rfl
theorem p7 : IsPrime 7 := check_sound 7 3 [⟨2, p2⟩, ⟨3, p3⟩] rfl
theorem p11 : IsPrime 11 := check_sound 11 2 [⟨2, p2⟩, ⟨5, p5⟩] rfl
theorem p13 : IsPrime 13 := check_sound 13 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩] rfl
theorem p29 : IsPrime 29 := check_sound 29 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨7, p7⟩] rfl
theorem p53 : IsPrime 53 := check_sound 53 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨13, p13⟩] rfl
theorem p59 : IsPrime 59 := check_sound 59 2 [⟨2, p2⟩, ⟨29, p29⟩] rfl
theorem p241 : IsPrime 241 := check_sound 241 7
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨5, p5⟩] rfl
theorem p701 : IsPrime 701 := check_sound 701 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨5, p5⟩, ⟨5, p5⟩, ⟨7, p7⟩] rfl
theorem p482483 : IsPrime 482483 := check_sound 482483 5
    [⟨2, p2⟩, ⟨7, p7⟩,
     ⟨11, p11⟩, ⟨13, p13⟩,
     ⟨241, p241⟩] rfl
theorem p964967 : IsPrime 964967 := check_sound 964967 5 [⟨2, p2⟩, ⟨482483, p482483⟩] rfl
theorem p3343771 : IsPrime 3343771 := check_sound 3343771 7
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨5, p5⟩,
     ⟨53, p53⟩, ⟨701, p701⟩] rfl
theorem p46318417 : IsPrime 46318417 := check_sound 46318417 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨964967, p964967⟩] rfl
theorem p394564979 : IsPrime 394564979 := check_sound 394564979 2
    [⟨2, p2⟩, ⟨59, p59⟩,
     ⟨3343771, p3343771⟩] rfl
theorem p463184171 : IsPrime 463184171 := check_sound 463184171 2
    [⟨2, p2⟩, ⟨5, p5⟩,
     ⟨46318417, p46318417⟩] rfl
theorem p731025010814989637 : IsPrime 731025010814989637 := check_sound 731025010814989637 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨394564979, p394564979⟩, ⟨463184171, p463184171⟩] rfl

/-- The 15 May scan timed out. There was an independent reason to reject it. -/
def point : Point := (494469694, 697513249)

theorem norm_prime : GPrime point :=
  .inl ⟨by decide, by decide, p731025010814989637⟩

theorem failed_inner : InnerBand 40 855000000 (normSq point) :=
  ⟨by decide, by decide, by decide⟩

theorem one_unit :
    ¬ Clean 40 855000000 855262144 ∧ Clean 40 855000001 855262145 :=
  ⟨fun h => h point norm_prime (.inl failed_inner), k40_clean⟩

/-- Moving both circles one unit changes the test. The point remains eligible to
    start a walk under either set of radii. -/
theorem same_start :
    Inner (Oct GPrime) 40 855000000 855262144 point ∧
    Inner (Oct GPrime) 40 855000001 855262145 point := by
  have hp : Oct GPrime point := ⟨norm_prime, by decide, by decide⟩
  exact ⟨⟨⟨hp, by decide, by decide⟩, by decide⟩,
    ⟨⟨hp, by decide, by decide⟩, by decide⟩⟩

def inward (r : Int) : List Point :=
  (moves 6 40).filter fun v => decide (normSq (move point v) < r ^ 2)

theorem inward_iff (r : Int) (v : Point) :
    v ∈ inward r ↔ normSq v ≤ 40 ∧ normSq (move point v) < r ^ 2 := by
  unfold inward
  rw [List.mem_filter, decide_eq_true_eq, mem_moves_iff (by decide)]

theorem five_landings :
    inward 855000000 = [] ∧
    inward 855000001 = [(-5, -3), (-4, -4), (-3, -5), (-2, -6), (-1, -6)] := by
  decide +kernel

private theorem reject {p : Point} {d : Nat}
    (ha : p.1 ≠ 0) (hb : p.2 ≠ 0)
    (small : d ≠ 1) (large : d ≠ (normSq p).toNat)
    (hd : d ∣ (normSq p).toNat) : ¬ GPrime p := by
  rintro (⟨_, _, hp⟩ | ⟨h, _⟩ | ⟨h, _⟩)
  · exact (hp.2 d hd).elim small large
  · exact ha h
  · exact hb h

/-- The five possible lattice landings have composite norms. This prime in
    the inner collar still has no single jump to a prime inside the circle. -/
theorem no_prime_step (v : Point) (h : normSq v ≤ 40)
    (hi : normSq (move point v) < 855000001 ^ 2) : ¬ GPrime (move point v) := by
  have hv := (inward_iff 855000001 v).mpr ⟨h, hi⟩
  rw [five_landings.2] at hv
  simp only [List.mem_cons, List.not_mem_nil, or_false] at hv
  rcases hv with rfl | rfl | rfl | rfl | rfl
  · apply reject (d := 229) <;> decide
  · apply reject (d := 3) <;> decide
  · apply reject (d := 2141) <;> decide
  · apply reject (d := 509) <;> decide
  · apply reject (d := 2) <;> decide

end TileOp.Rejected
