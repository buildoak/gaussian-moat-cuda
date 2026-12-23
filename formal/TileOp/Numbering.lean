import TileOp.Messages

/-!
# Number the partitions without making a list of them (§E.5)

Write 0 for the class containing the inner terminal and 1 for the class
containing the outer terminal. Use 2, 3, ... in order of first appearance.
The special answer "already connected" is kept outside this list.

With b classes in use and n+1 contacts left, every old choice heads a
block of ways n b strings. Making a new class gives the last block. It
contains ways n (b+1) strings. Subtract its starting position before
decoding the rest. No division into equal blocks is assumed there.
-/

namespace TileOp.Interface.Messages

def after (b x : Nat) := if x < b then b else b+1

def Ordered : Nat → List Nat → Prop
  | _, [] => True
  | b, x::xs => x ≤ b ∧ Ordered (after b x) xs

def rank : Nat → List Nat → Nat
  | _, [] => 0
  | b, x::xs => x * ways xs.length b + rank (after b x) xs

def recover : Nat → Nat → Nat → List Nat
  | 0, _, _ => []
  | n+1, b, k =>
    if k < b * ways n b then
      k / ways n b :: recover n b (k % ways n b)
    else
      b :: recover n (b+1) (k - b * ways n b)

theorem nonzero (n b : Nat) : 0 < ways n b := by
  induction n generalizing b with
  | zero => exact Nat.zero_lt_one
  | succ n ih =>
    rw [ways]
    have := ih (b+1)
    omega

private theorem block {b w x k : Nat} (small : x < b) (rest : k < w) :
    x*w + k < b*w := by
  have hi := Nat.mul_le_mul_right w (show x+1 ≤ b from small)
  rw [Nat.succ_mul] at hi
  omega

theorem fits {b : Nat} {xs : List Nat} (h : Ordered b xs) :
    rank b xs < ways xs.length b := by
  induction xs generalizing b with
  | nil => exact Nat.zero_lt_one
  | cons x xs ih =>
    rw [Ordered] at h
    rw [List.length_cons,ways,rank]
    have k := ih h.2
    by_cases e : x < b
    · rw [after, if_pos e] at k ⊢
      exact Nat.lt_of_lt_of_le (block e k) (Nat.le_add_right _ _)
    · have eq : x = b := by omega
      rw [after,if_neg e] at k ⊢
      rw [eq]
      exact Nat.add_lt_add_left k _

/-- Decoding recovers every list labelled in order of first appearance. -/
theorem read_rank {b : Nat} {xs : List Nat} (h : Ordered b xs) :
    recover xs.length b (rank b xs) = xs := by
  induction xs generalizing b with
  | nil => rfl
  | cons x xs ih =>
    rw [Ordered] at h
    rw [List.length_cons,rank,recover]
    have r := h.2
    by_cases e : x < b
    · rw [after,if_pos e] at r ⊢
      have k := fits r
      rw [if_pos (block e k), Nat.add_comm, Nat.add_mul_div_right _ _ (nonzero _ _),
          Nat.div_eq_of_lt k, Nat.zero_add, Nat.add_mul_mod_self_right,
          Nat.mod_eq_of_lt k, ih r]
    · have eq : x = b := by omega
      rw [after,if_neg e] at r ⊢
      rw [eq,if_neg (Nat.not_lt.mpr (Nat.le_add_right _ _)),Nat.add_sub_cancel_left,ih r]

/-- No unused message below the reserved positive answer. -/
theorem write_back (n b k : Nat) (lt : k < ways n b) :
    let xs := recover n b k
    Ordered b xs ∧ xs.length = n ∧ rank b xs = k := by
  induction n generalizing b k with
  | zero =>
    have zero : k = 0 := by change k < 1 at lt; omega
    exact ⟨trivial,rfl,zero.symm⟩
  | succ n ih =>
    rw [ways] at lt
    simp only [recover]
    split
    next less =>
      have old := (Nat.div_lt_iff_lt_mul (nonzero _ _)).mpr less
      obtain ⟨ok,size,back⟩ := ih b _ (Nat.mod_lt k (nonzero n b))
      simp only [Ordered,after,if_pos old,List.length_cons,rank,size,back]
      exact ⟨⟨Nat.le_of_lt old,ok⟩,trivial,by rw [Nat.mul_comm,Nat.add_comm,Nat.mod_add_div]⟩
    next fresh =>
      have hi : k-b*ways n b < ways n (b+1) := by omega
      obtain ⟨ok,size,back⟩ := ih _ _ hi
      simp only [Ordered, after,Nat.lt_irrefl,if_false,List.length_cons,rank,size,back]
      exact ⟨⟨Nat.le_refl _,ok⟩,trivial,by omega⟩

/-- Each list below starts at port 1. The terminals are separate and
    neither terminal meets either halo. -/
def west : List Nat := [2,3,4,5,2,2,6,7,8,9,10,9,11,12,13,14]
def east : List Nat := [2,3,4,5,6,7,7,7,7,8,9,7,10,7,11,12]

theorem pair :
    rank 2 west = 0x7fb9ed1d23 ∧ rank 2 east = 0x8b20bddc05 ∧
    recover 16 2 0x7fb9ed1d23 = west ∧ recover 16 2 0x8b20bddc05 = east := by
  decide +kernel

end TileOp.Interface.Messages
