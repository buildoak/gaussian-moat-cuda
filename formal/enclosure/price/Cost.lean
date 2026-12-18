import Result
import Erase
import Prices

/-!
# The price at a prime

The conclusion applies even if we let a contestant jump anywhere in
the plane after taking delivery of the impala. We never have to prove
that a label is a distance. We test one inequality on a single jump.
A walk attaining the resulting bound establishes equality.
-/
namespace TileOp.Enclosure.Price
open Radial FromRim FromRim.Wide

set_option Elab.async false
set_option maxRecDepth 16384
set_option maxHeartbeats 12000000

/-- Start on a prime. The only restrictions on subsequent jumps are
    the two endpoints and the distance. -/
inductive Trip : Point → Nat → Point → Prop
  | stay {p} (g : GPrime p) : Trip p 0 p
  | jump {p q z n} (e : Edge GPrime 36 p q) (rest : Trip q n z) : Trip p (n+1) z

variable {p q z : Point} {n a b : Nat} {xs : List Point} {r R : Int}

theorem unrestricted (h : Walk.Checked 36 r R p n xs q) : Trip p n q := by
  induction h with
  | stop h => exact .stay h.1.1
  | jump e _ ih => exact .jump ⟨e.1.1.1,e.2.1.1.1,e.2.2⟩ ih

private theorem change {f : Book} (ok : ∀ x, Filled f x)
    (one : Ink f p a) (two : Ink f q b) (d : distSq p q ≤ 36) : a ≤ b+1 := by
  obtain ⟨x,y,rfl,first⟩ := one
  obtain ⟨u,v,rfl,last⟩ := two
  exact adjacent (ok (min x u)).pair first last d

/-- Pay at most one unit on each jump. -/
theorem charge {f : Book} (ok : ∀ x, Filled f x) (walk : Trip p n z)
    (start : Green atlas p) (bill : Ink f p a) :
    ∃ b, Ink f z b ∧ a ≤ n+b := by
  induction walk generalizing a with
  | stay gp => exact ⟨a,bill,by omega⟩
  | @jump p q z n e _ ih =>
    have next := stays verified.good start e.2.1 e.2.2.2
    obtain ⟨b,v⟩ := on_page ok next e.2.1
    have first := change ok bill v e.2.2.2
    obtain ⟨c,w,last⟩ := ih next v
    exact ⟨c,w,by omega⟩

def StartPrice (p : Point) (a : Nat) : Prop :=
  1310 < a ∨ p = middle ∧ a = 1309 ∨ p ∈ launches ∧ a = 1310

private def quoted (p : Point) : Bool :=
  p == start || p == Below.second ||
    (prices p.1.toNat).any fun e =>
      decide (p = ((p.1.toNat : Int),(e.1 : Int)) ∧
        (1310 < e.2 ∨ p = middle ∧ e.2 = 1309 ∨ p ∈ launches ∧ e.2 = 1310))

private theorem quotes : candidates.all quoted = true := by decide +kernel

theorem quote (atStart : Other p) : ∃ a, Ink prices p a ∧ StartPrice p a := by
  have mem := (candidate_iff p).mpr ⟨atStart.1,atStart.2.1⟩
  have fact := List.all_eq_true.mp quotes p mem
  simp only [quoted,Bool.or_eq_true,beq_iff_eq,List.any_eq_true,decide_eq_true_eq] at fact
  rcases fact with (a|b)|⟨r,m,e,g⟩
  · exact False.elim (atStart.2.2.1 a)
  · exact False.elim (atStart.2.2.2 b)
  · exact ⟨r.2,⟨p.1.toNat,r.1,e,m⟩,g⟩

theorem price_of_runner : Ink prices runner 1425 :=
  ⟨39409466,53308589,rfl,by decide +kernel⟩

/-- All the expensive verification of the numbers appears here as a single
    explicit premise. AllPages proves this premise, column by column. -/
theorem costs (ok : ∀ x, Filled prices x) (first : Other p)
    (walk : Trip p n z) (last : (66297530 : Int)^2 ≤ normSq z) :
    ∃ a b, StartPrice p a ∧ EndPrice z b ∧ a ≤ n+b ∧ (p = runner → 1425 ≤ n+b) := by
  have green := enter verified first.1 first.2.1 first.2.2.1 first.2.2.2
  obtain ⟨a,h,lower⟩ := quote first
  obtain ⟨b,m,le⟩ := charge ok walk green h
  have fin := at_end ok m last
  refine ⟨a,b,lower,fin,le,?_⟩
  rintro rfl
  obtain ⟨c,u,lc⟩ := charge ok walk green price_of_runner
  have h' := at_end ok u last
  have a' : peak ≠ early := by decide
  have b' : third ≠ early := by decide
  rcases fin with ⟨e,rfl⟩|⟨e,rfl⟩ <;>
    rcases h' with ⟨g,rfl⟩|⟨g,rfl⟩
  · exact lc
  · subst z
    exact False.elim (e.elim (Ne.symm a') (Ne.symm b'))
  · subst z
    exact False.elim (g.elim (Ne.symm a') (Ne.symm b'))
  · exact lc

end TileOp.Enclosure.Price
