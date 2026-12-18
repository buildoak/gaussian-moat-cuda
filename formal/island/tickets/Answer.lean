import Land
import Crossing
import Short

/-!
# From the original starting prime, where must I spend the ticket?

This file needs three things. Use Land from the check of the large
drawing, Crossing from the walk to P and Short from the small example.
We use only one column of the drawing in addition to its closure.
-/

namespace TileOp.Island.Ticket
open Radial Enclosure Shore

set_option Elab.async false

theorem column :
    (picture 78934).inside =
      [(66849126,66850813),(66850869,66850904),(66850940,66853342),
       (66853539,66888366),(66888898,66901632),(66904641,66904959),
       (66904973,66907498)] := by
  decide +kernel

theorem departure : Green picture P :=
  ⟨78919,rfl,(66888840,66888840),by decide +kernel,by decide,by decide⟩

theorem off_sheet :
    ¬ Mem (picture 78934).outside R.2 ∧ ¬ Mem (picture 78934).outside S.2 := by
  have cells : (picture 78934).outside =
      [(66849115,66850820),(66850853,66850910),(66850934,66853352),
       (66853533,66888379),(66888860,66888875),(66888888,66901638),
       (66904631,66907506)] := by decide +kernel
  rw [cells]
  simp [Mem]

theorem outside_green : ¬ Green picture R := by
  rintro ⟨x,h,m⟩
  change (78934 : Int) = ↑x at h
  have : x = 78934 := by omega
  subst x
  rw [column] at m
  simp [Mem] at m

/-- We are allowed to unfold the plane and to leave the annulus. -/
theorem cannot (h : Free seed R) : False := by
  have folded := folded_path h
  rw [show fold R = R by decide] at folded
  exact outside_green (fence.contains folded)

theorem here : Free seed P := PaperRoute.route.in_plane

theorem ticket {p q : Point} : One seed p q Q ↔ p = P ∧ q = Q :=
  unique here cannot

theorem extra {p q : Point} :
    Two seed p q ↔ (p = P ∧ q = Q) ∨ (p = R ∧ q = Q') ∨ (p = S ∧ q = Q') :=
  three here

/-- Omit the long approach to P. Even if I let you start there,
    you cannot use the other two entrances with just one ticket. -/
theorem from_P {p q : Point} : One P p q Q ↔ p = P ∧ q = Q :=
  unique .refl (fun h => cannot (here.trans h))

end TileOp.Island.Ticket
