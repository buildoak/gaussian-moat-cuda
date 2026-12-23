import TileOp.Theorem
import TileOp.Background
import TileOp.Fifty

/-!
# Worked connectivity examples

A second way to check a small picture is to supply the components in order.
In each component start with its least point and append a point only after
a neighbour. A spanning tree proves the claimed connections. A scan of
pairs in different components proves that the tree missed no connection.
Neither step trusts a union–find trace.
-/

namespace TileOp.Worked

open Radial

abbrev Sites := List Point
abbrev Groups := List Sites
abbrev Test := Point → Point → Bool
abbrev Key := Point → Int × Int

def anchor (g : Sites) := g.headD (0,0)

def graph (sites : Sites) (adj : Test) (p q : Point) : Prop :=
  p ∈ sites ∧ q ∈ sites ∧ p ≠ q ∧ adj p q = true

def tree (adj : Test) (seen : Sites) : Sites → Bool
  | [] => true
  | p :: rest => (seen.any fun q => adj q p) && tree adj (p :: seen) rest

def rooted (adj : Test) : Sites → Bool
  | [] => false
  | p :: rest => tree adj [p] rest

def isolated (sites : Sites) (adj : Test) (g : Sites) : Bool :=
  let outside := sites.filter fun p => !g.contains p
  g.all fun p => outside.all fun q => !adj p q

private instance (a b : Point) : Decidable (Survey.lex a b) := by
  unfold Survey.lex
  infer_instance

def valid (sites : Sites) (adj : Test) (key : Key) (gs : Groups) : Bool :=
  decide (sites.Nodup ∧ sites.Perm gs.flatten) &&
  (gs.all fun g => rooted adj g && isolated sites adj g &&
    g.all (fun p => decide (¬ Survey.lex (key p) (key (anchor g))))) &&
  decide (gs.Pairwise fun g h => Survey.lex (key (anchor g)) (key (anchor h)))

/-- Every vertex occurs once. A block is exactly a component. Its first
    point and the block order use the lexicographic rule of §4.3. -/
structure Partition (sites : Sites) (e : Point → Point → Prop) (key : Key) (gs : Groups) : Prop where
  nodup : sites.Nodup
  covers : sites.Perm gs.flatten
  exact : ∀ g ∈ gs, ∀ x ∈ g, ∀ y, Reach e x y ↔ y ∈ g
  least : ∀ g ∈ gs, Survey.first key (· ∈ g) (anchor g)
  ordered : gs.Pairwise fun g h => Survey.before key (· ∈ g) (· ∈ h)

variable {sites seen rest g : Sites} {adj : Test} {key : Key} {gs : Groups}
  {p q x y : Point}

private theorem grows (ok : tree adj seen rest = true)
    (present : ∀ z ∈ rest, z ∈ sites)
    (prior : ∀ z ∈ seen, z ∈ sites ∧ Reach (graph sites adj) p z) :
    ∀ z ∈ rest, Reach (graph sites adj) p z := by
  induction rest generalizing seen with
  | nil => simp
  | cons r rs ih =>
    rw [tree, Bool.and_eq_true, List.any_eq_true] at ok
    obtain ⟨⟨q, hq, edge⟩, step⟩ := ok
    have hr := present r List.mem_cons_self
    obtain ⟨inSites, walk⟩ := prior q hq
    have path : Reach (graph sites adj) p r := by
      by_cases eq : q = r
      · exact eq ▸ walk
      · exact walk.step ⟨inSites, hr, eq, edge⟩
    rw [List.forall_mem_cons]
    refine ⟨path, ih step (fun z hz => present z (List.mem_cons_of_mem _ hz)) ?_⟩
    rw [List.forall_mem_cons]
    exact ⟨⟨hr, path⟩, prior⟩

private theorem rooted_sound (ok : rooted adj g = true) (present : ∀ z ∈ g, z ∈ sites) :
    anchor g ∈ g ∧ ∀ z ∈ g, Reach (graph sites adj) (anchor g) z := by
  cases g with
  | nil => contradiction
  | cons p ps =>
    have hp := present p List.mem_cons_self
    refine ⟨List.mem_cons_self, ?_⟩
    rw [List.forall_mem_cons]
    refine ⟨.refl, grows (seen := [p]) ok
      (fun z hz => present z (List.mem_cons_of_mem _ hz)) ?_⟩
    intro z hz
    obtain rfl := List.mem_singleton.mp hz
    exact ⟨hp, .refl⟩

private theorem stays (ok : isolated sites adj g = true)
    (hx : x ∈ g) (walk : Reach (graph sites adj) x y) : y ∈ g := by
  induction walk with
  | refl => exact hx
  | @step a b _ h ih =>
    by_cases hb : b ∈ g
    · exact hb
    · have outside : b ∈ sites.filter (fun p => !g.contains p) :=
        List.mem_filter.mpr ⟨h.2.1, by simp [hb]⟩
      have impossible := List.all_eq_true.mp (List.all_eq_true.mp ok a ih) b outside
      simp [h.2.2.2] at impossible

theorem certify (symm : ∀ a b, adj a b = adj b a)
    (ok : valid sites adj key gs = true) : Partition sites (graph sites adj) key gs := by
  simp only [valid, Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true] at ok
  obtain ⟨⟨⟨nodup, cover⟩, checks⟩, ord⟩ := ok
  have present (g : Sites) (hg : g ∈ gs) (z : Point) (hz : z ∈ g) : z ∈ sites :=
    cover.mem_iff.mpr (List.mem_flatten.mpr ⟨g, hg, hz⟩)
  have roots (g : Sites) (hg : g ∈ gs) := rooted_sound (checks g hg).1.1 (present g hg)
  have least (g : Sites) (hg : g ∈ gs) : Survey.first key (· ∈ g) (anchor g) :=
    ⟨(roots g hg).1, (checks g hg).2⟩
  refine ⟨nodup, cover, ?_, least, ?_⟩
  · intro g hg x hx y
    have paths := (roots g hg).2
    have rev (a b : Point) (h : graph sites adj a b) : graph sites adj b a :=
      ⟨h.2.1, h.1, Ne.symm h.2.2.1, (symm b a).trans h.2.2.2⟩
    exact ⟨stays (checks g hg).1.2 hx, fun hy => ((paths _ hx).symm rev).trans (paths _ hy)⟩
  · exact ord.imp_of_mem fun ha hb lt =>
      (Survey.before_first (least _ ha) (least _ hb)).mpr lt

def near (K : Int) (x y : Point) := decide (distSq x y ≤ K)

theorem certify_jumps {K : Int} (ok : valid sites (near K) key gs = true) :
    Partition sites (Edge (· ∈ sites) K) key gs := by
  have eq : graph sites (near K) = Edge (· ∈ sites) K := by
    funext x y
    simp [graph, near, Edge]
  exact eq ▸ certify (fun x y => by simp [near, distSq_symm x y]) ok

def horizontal (p : Point) : Point := p
def vertical (p : Point) : Point := (p.2, p.1)


/-! ## The two moving levels (§2.3)

Number the seven vertices s, a, b, c, d, e, f from zero.
The four columns are s, then a and b, then c and d, then e and f.
-/

namespace Levels
open Background.BFS

abbrev Vertex := Fin 7

def links : List (Vertex × Vertex) :=
  [(0,1),(0,2),(1,2),(1,3),(1,4),(2,4),(3,4),(3,5),(4,5),(4,6),(5,6)]

def linked (a b : Vertex) : Prop := (a,b) ∈ links ∨ (b,a) ∈ links

def layer (v : Vertex) := (v.val + 1) / 2

theorem frame {n : Nat} (nle : n ≤ 4) :
    run linked 0 n = ((fun v => layer v + 1 = n), (fun v => layer v = n)) := by
  induction n with
  | zero =>
    rw [run]
    refine Prod.ext (funext ?_) (funext ?_)
    · exact fun v => propext ⟨False.elim, fun h => by omega⟩
    · exact fun v => propext ((by decide +kernel : ∀ x : Vertex, x = 0 ↔ layer x = 0) v)
  | succ n ih =>
    rw [run, ih (by omega)]
    refine Prod.ext (funext ?_) (funext ?_)
    · exact fun v => propext (by simp)
    · have step : ∀ k : Fin 4, ∀ v : Vertex,
          next linked (fun x => layer x + 1 = k.val) (fun x => layer x = k.val) v ↔
            layer v = k.val + 1 := by
        unfold next linked
        decide +kernel
      exact fun v => propext (step ⟨n,nle⟩ v)

theorem distance (n : Nat) (v : Vertex) : Level linked 0 n v ↔ layer v = n := by
  have small : layer v ≤ 4 := by unfold layer; omega
  have symm (a b : Vertex) (edge : linked a b) : linked b a := Or.symm edge
  have level : Level linked 0 (layer v) v := by
    rw [← (run_exact symm 0 (layer v)).2, frame small]
  exact ⟨fun h => unique level h, fun eq => eq ▸ level⟩

theorem stop : (∀ v : Vertex, Reach linked 0 v) ∧ ∀ v : Vertex, ¬ (run linked 0 4).2 v := by
  refine ⟨fun v => ((distance (layer v) v).mpr rfl).1.reach, ?_⟩
  rw [frame (by decide)]
  exact fun v => by simp [layer]; omega

end Levels

/-! ## The five frames of the radial scan (§2.4)

These are synthetic points. Use rational coordinates on the specified
circles to make every radius exact. For t = m / 10⁶ the point on the
unit circle is (2t, 1 − t²) / (1 + t²). The integers m approximate the
half-angle tangents in the drawing. A common denominator clears every
fraction. The distance check has a full unit of slack on either side
of the cutoff, well above the plotting precision.
-/

namespace Band

def denominator (m : Int) := 1000000^2 + m^2

def scale : Int :=
  ([43661,131652,221695,393910,296213,26186].map denominator).foldl (· * ·) 1

def polar (r m : Int) : Point :=
  let q := r * (scale / denominator m)
  (q * 2 * 1000000 * m, q * (1000000^2 - m^2))

def u := polar 155 43661
def v := polar 155 131652
def w := polar 155 221695
def P := polar 170 43661
def B := polar 185 43661
def A := polar 190 221695
def C := polar 210 393910
def N := polar 218 296213
def Q := polar 245 26186
def T := polar 280 26186

def allSites := [u,v,w,P,B,A,C,N,Q,T]
def sq (r : Int) : Int := (r * scale)^2
def K := sq 45
def scanned (r : Int) := allSites.filter fun p => decide (normSq p ≤ sq r)
def live (r : Int) := (scanned r).filter fun p => decide (SqrtSumLE (sq r) (normSq p) K)

theorem radii :
    0 < scale ∧ allSites.map normSq = [155,155,155,170,185,190,210,218,245,280].map sq ∧
    ∀ p ∈ allSites, 0 ≤ p.1 ∧ p.1 ≤ p.2 := by decide +kernel

theorem slack : ∀ p ∈ allSites, ∀ q ∈ allSites,
    distSq p q < sq 44 ∨ sq 46 < distSq p q := by decide +kernel

/-- Order the components by decreasing radius of their representative. -/
def outward (p : Point) : Point := (-normSq p,0)
def first := [A,w,v,u,P,B]
def merged := [N,C] ++ first

def frames : List (Int × Groups) :=
  [(190,[first]), (210,[[C],first]), (218,[merged]), (245,[[Q],merged]),
    (280,[[T,Q],merged])]

theorem partitions {r : Int} {gs : Groups} (frame : (r,gs) ∈ frames) :
    Partition (scanned r) (Edge (· ∈ scanned r) K) outward gs := by
  have checked : ∀ f ∈ frames, valid (scanned f.1) (near K) outward f.2 = true := by
    decide +kernel
  exact certify_jumps (sites := scanned r) (key := outward) (K := K) (gs := gs)
    (checked (r,gs) frame)

theorem records :
    frames.map (fun f => live f.1) =
      [[u,v,w,P,B,A], [P,B,A,C], [B,A,C,N], [C,N,Q], [Q,T]] := by decide +kernel

/-- Parent links follow the insertion order. An arrow is present only
    if both endpoints have a record in the current moving band. -/
def arrows (r : Int) :=
  [(u,v),(v,w),(w,P),(P,B),(B,A),(A,N),(C,N),(Q,T)].filter fun (x,y) =>
    decide (x ∈ live r ∧ y ∈ live r)

def parent (r : Int) (p : Point) := ((arrows r).lookup p).getD p
def root (r : Int) (p : Point) := Nat.repeat (parent r) 6 p

theorem pointers :
    frames.map (fun f => arrows f.1) =
      [[(u,v),(v,w),(w,P),(P,B),(B,A)], [(P,B),(B,A)],
       [(B,A),(A,N),(C,N)], [(C,N)], [(Q,T)]] ∧
    ∀ f ∈ frames, ∀ p ∈ live f.1,
      parent f.1 p ∈ live f.1 ∧ normSq p ≤ normSq (parent f.1 p) := by
  decide +kernel

private theorem lookup :
    ∀ f ∈ frames, ∀ g ∈ f.2, ∀ p ∈ g, p ∈ live f.1 → root f.1 p = anchor g := by
  decide +kernel

theorem same_root {r : Int} {gs : Groups} (frame : (r,gs) ∈ frames)
    {p q : Point} (hp : p ∈ live r) (hq : q ∈ live r) :
    Reach (Edge (· ∈ scanned r) K) p q ↔ root r p = root r q := by
  have cert := partitions frame
  have hit {x : Point} (h : x ∈ live r) : ∃ g ∈ gs, x ∈ g := by
    exact List.mem_flatten.mp (cert.covers.mem_iff.mp (List.mem_filter.mp h).1)
  obtain ⟨g,hg,pg⟩ := hit hp
  have pr := lookup _ frame _ hg _ pg hp
  constructor
  · intro path
    have qg := (cert.exact g hg p pg q).mp path
    exact pr.trans (lookup _ frame _ hg _ qg hq).symm
  · intro eq
    obtain ⟨h,hh,qh⟩ := hit hq
    have same : anchor g = anchor h :=
      pr.symm.trans (eq.trans (lookup _ frame _ hh _ qh hq))
    have ga := (cert.least g hg).1
    have ha : anchor g ∈ h := same.symm ▸ (cert.least h hh).1
    exact ((cert.exact _ hg p pg _).mpr ga).trans ((cert.exact _ hh _ ha _).mpr qh)

/-- The stored pointer B → A represents a route through retired points.
    There is no such route using only the retained vertices. -/
theorem archived :
    parent 218 B = A ∧ K < distSq B A ∧
    Reach (Edge (· ∈ scanned 218) K) B A ∧ ¬ Reach (Edge (· ∈ live 218) K) B A := by
  refine ⟨by decide +kernel,by decide +kernel,?_,?_⟩
  · exact (same_root (gs := [merged]) (by decide +kernel) (by decide +kernel)
      (by decide +kernel)).mpr (by decide +kernel)
  · have isolated : ∀ x ∈ live 218, x ≠ B → K < distSq B x := by decide +kernel
    have stuck {x : Point} (walk : Reach (Edge (· ∈ live 218) K) B x) : B = x := by
      induction walk with
      | refl => rfl
      | step _ h ih =>
        rw [← ih] at h
        exact False.elim (Int.not_lt_of_ge h.2.2.2 (isolated _ h.2.1 (Ne.symm h.2.2.1)))
    exact fun walk => (by decide +kernel : B ≠ A) (stuck walk)

/-- From radius 280 onwards no future point can attach to the merged group. -/
theorem finished {p q : Point} (hp : p ∈ merged) (future : sq 280 ≤ normSq q) :
    K < distSq p q := by
  have old : ∀ a ∈ merged, ¬ SqrtSumLE (sq 280) (normSq a) K := by decide +kernel
  exact Background.Sweep.retired (old p hp) future

end Band

/-! ## The six-point tree (§2.5)

The six coordinates are Euclidean examples. No primality assumption
enters the graph. The sorted scan below reconstructs the chosen tree,
including the choice between edges of equal length.
-/

namespace Tree

open Background
open Background.Kruskal

def A : Point := (0,0)
def B : Point := (0,2)
def C : Point := (2,1)
def D : Point := (6,1)
def E : Point := (7,3)
def F : Point := (8,0)

def vertices := [A,B,C,D,E,F]
def link (x y : Point) : Link Point := ⟨x,y,(distSq x y).toNat⟩

def links :=
  [link A B, link A C, link B C, link D E, link D F, link E F, link C D, link C E,
   link A D, link B D, link C F, link B E, link A E, link A F, link B F]

def kept := [link A B, link A C, link D E, link D F, link C D]

theorem complete : Complete (· ∈ vertices) links where
  valid := by decide +kernel
  pairs := by
    change ∀ p q, p ∈ vertices → q ∈ vertices → p ≠ q → ∃ u ∈ links, Joins u p q
    have h : ∀ p ∈ vertices, ∀ q ∈ vertices, p ≠ q → ∃ u ∈ links, Joins u p q := by
      unfold Joins
      decide +kernel
    exact fun p q hp => h p hp q

theorem sorted : Ordered links := by unfold Ordered; decide +kernel

private theorem separated {old : List (Link Point)} {u : Link Point} (part : Sites)
    (diff : ¬ (u.a ∈ part ↔ u.b ∈ part))
    (cut : ∀ z ∈ old, z.a ∈ part ↔ z.b ∈ part) :
    ¬ Reach (Kruskal.graph old) u.a u.b := by
  have stays {x y : Point} (path : Reach (Kruskal.graph old) x y) :
      x ∈ part ↔ y ∈ part := by
    induction path with
    | refl => exact Iff.rfl
    | step _ h ih =>
      obtain ⟨z, hz, link⟩ := h
      rcases link with ⟨rfl,rfl⟩ | ⟨rfl,rfl⟩
      · exact ih.trans (cut _ hz)
      · exact ih.trans (cut _ hz).symm
  exact fun path => diff (stays path)

private theorem step {old : List (Link Point)} {p q : Point}
    (same : link p q ∈ old ∨ link q p ∈ old) : Reach (Kruskal.graph old) p q := by
  rcases same with yes | yes
  · exact Reach.single ⟨_, yes, .inl ⟨rfl,rfl⟩⟩
  · exact Reach.single ⟨_, yes, .inr ⟨rfl,rfl⟩⟩

private theorem via {old : List (Link Point)} {p q : Point} (r : Point)
    (first : link p r ∈ old ∨ link r p ∈ old)
    (last : link r q ∈ old ∨ link q r ∈ old) : Reach (Kruskal.graph old) p q :=
  (step first).trans (step last)

theorem scan : Scan [] links kept := by
  unfold links kept
  refine .accept _ (separated [B] (by decide) (by decide)) ?_
  refine .accept _ (separated [C] (by decide) (by decide)) ?_
  refine .reject _ (via A (by decide) (by decide)) ?_
  refine .accept _ (separated [E] (by decide) (by decide)) ?_
  refine .accept _ (separated [F] (by decide) (by decide)) ?_
  refine .reject _ (via D (by decide) (by decide)) ?_
  refine .accept _ (separated [A,B,C] (by decide) (by decide)) ?_
  have paths : ∀ p ∈ vertices, Reach (Kruskal.graph kept.reverse) A p := by
    have toD : Reach (Kruskal.graph kept.reverse) A D := via C (by decide) (by decide)
    simp only [vertices, List.forall_mem_cons, List.not_mem_nil, false_implies,
      implies_true, and_true]
    exact ⟨.refl, step (by decide), step (by decide), toD,
      toD.trans (step (by decide)), toD.trans (step (by decide))⟩
  have done (p q : Point) (hp : p ∈ vertices) (hq : q ∈ vertices) :
      Reach (Kruskal.graph kept.reverse) p q :=
    ((paths p hp).symm (by
      rintro x y ⟨u, hu, j⟩
      exact ⟨u, hu, j.symm⟩)).trans (paths q hq)
  repeat' first
    | exact .done _
    | refine .reject _ (done _ _ (by decide) (by decide)) ?_

/-- The same scan minimises every monotone nonnegative edge cost
    satisfying the hypotheses of the exchange argument. -/
theorem minimum {β : Type} [Zero β] [Add β] [LE β] (price : Costs β) :
    MSF price links kept := scan.minimum sorted price

theorem thresholds {K : Int} (hk : 0 ≤ K) (x y : Point) :
    Reach (Edge (· ∈ vertices) K) x y ↔ Reach (threshold kept K.toNat) x y :=
  (scan.certificate sorted).lattice_iff complete hk x y

theorem ten :
    Partition vertices (Edge (· ∈ vertices) 10) horizontal [[A,B,C],[D,E,F]] ∧
    Partition vertices (threshold kept 10) horizontal [[A,B,C],[D,E,F]] ∧
    (links.filter (fun t => decide (t.w ≤ 10))).length = 6 ∧
    (kept.filter (fun t => decide (t.w ≤ 10))).length = 4 ∧
    kept.filter (fun t => decide (10 < t.w)) = [link C D] ∧ distSq C D = 16 := by
  have original : Partition vertices (Edge (· ∈ vertices) 10) horizontal [[A,B,C],[D,E,F]] :=
    certify_jumps (by decide +kernel)
  refine ⟨original, ⟨original.nodup, original.covers, ?_, original.least, original.ordered⟩,
    by decide, by decide, by decide, by decide⟩
  intro g hg x hx y
  exact (thresholds (K := 10) (by decide) x y).symm.trans (original.exact g hg x hx y)

end Tree

/-! ## The 50-prime halo (§3.2 and Appendix A.4) -/

namespace Halo

open Fifty

/-- The halo starts at (2394,1000002). The row-major list has already
    been checked against all 37 × 37 primality and clipping decisions.
    The following indices specify candidate trees, with a root first. -/
def pick (ids : List Nat) : Sites :=
  ids.map fun i => points[i]?.getD (0,0)

def groups : Groups :=
  [pick [0,1,3,7,11,12,16,15,17,21,13,14,19,20,23,29,6,
     8,10,27,28,30,22,25,32,38,9,40,26,31,39,24,36,37,
     2,4,42,47,48,33,35,43,44,46,18,34,49,41,45],
   pick [5]]

def bottomPorts : Groups :=
  [pick [0,1,7,3,11],
   pick [5],
   pick [8,6,10,9,2,4]]

def topPorts : Groups :=
  [pick [41,34,45,24,25,36,37,38,29,32,30,40,27,28,47,48,42,
     39,26,31,46,43,44,33,35,49]]

def leftPorts : Groups :=
  [pick [0,1,3,7,11,12],
   pick [18,24,22,25,34,20,36,41,45]]

def rightPorts : Groups :=
  [pick [2,4,9,6,10,13,14],
   pick [26,28,31,33,35,27,39,43,44,40,42,46,48,49,47]]

def bottom := points.filter fun p => decide (p.2 ≤ 1000014)
def top := points.filter fun p => decide (1000026 ≤ p.2)
def left := points.filter fun p => decide (p.1 ≤ 2406)
def right := points.filter fun p => decide (2418 ≤ p.1)

def inside (p : Point) : Prop :=
  (2394 ≤ p.1 ∧ p.1 ≤ 2430 ∧ 1000002 ≤ p.2 ∧ p.2 ≤ 1000038) ∧
  Ring (Oct GPrime) 1000008 1000200 p

private theorem clipped : (· ∈ points) = inside :=
  funext fun p => propext (Fifty.exact p)

theorem compact_order : points.Pairwise (fun p q => Survey.lex (vertical p) (vertical q)) :=
  Fifty.row_order

theorem components : Partition points (Edge inside 36) vertical groups := by
  rw [← clipped]
  exact certify_jumps (by decide +kernel)

theorem faces :
    Partition bottom (Edge (· ∈ bottom) 36) horizontal bottomPorts ∧
    Partition top (Edge (· ∈ top) 36) horizontal topPorts ∧
    Partition left (Edge (· ∈ left) 36) vertical leftPorts ∧
    Partition right (Edge (· ∈ right) 36) vertical rightPorts :=
  ⟨certify_jumps (by decide +kernel), certify_jumps (by decide +kernel),
   certify_jumps (by decide +kernel), certify_jumps (by decide +kernel)⟩

theorem sizes :
    groups.map List.length = [49,1] ∧
    bottomPorts.map List.length = [5,1,6] ∧
    bottomPorts.map anchor = [(2398,1000007),(2411,1000010),(2417,1000012)] ∧
    groups.map (fun g => points.idxOf (anchor g)) = [0,5] := by decide +kernel

/-- The entire clipped halo of the neighbour immediately below this
    tile is its shared strip. Its top row is included in both halos. -/
theorem below (p : Point) : p ∈ bottom ↔
    (2394 ≤ p.1 ∧ p.1 ≤ 2430 ∧ 999978 ≤ p.2 ∧ p.2 ≤ 1000014) ∧
    Ring (Oct GPrime) 1000008 1000200 p := by
  rw [bottom, List.mem_filter, decide_eq_true_eq, Fifty.exact]
  constructor
  · rintro ⟨⟨⟨a,b,c,_⟩, ring⟩, d⟩
    exact ⟨⟨a,b,by omega,d⟩, ring⟩
  · rintro ⟨⟨a,b,c,d⟩, ring⟩
    have lo : 1000002 ≤ p.2 := by
      apply Int.le_of_not_gt
      intro bad
      have u := sq_mono (by omega : 0 ≤ p.1) b
      have v := sq_mono (by omega : 0 ≤ p.2) (by omega : p.2 ≤ 1000001)
      have h := ring.2.1
      unfold normSq at h
      omega
    exact ⟨⟨⟨a,b,lo,by omega⟩, ring⟩, d⟩


/-! ### Compact indexing and the neighbouring bits -/

def earlier (p : Point) :=
  points.filter fun q => decide (Survey.lex (vertical q) (vertical p) ∧ distSq q p ≤ 36)

theorem lookup :
    let p : Point := (2428,1000035)
    (points.filter (fun q => decide (q.2 < p.2))).length = 41 ∧
    (points.filter (fun q => decide (q.2 = p.2))).map (fun q => q.1 - 2394) = [2,28,32,34] ∧
    points.idxOf p = 44 ∧ 33 * 37 + 34 = 1255 ∧
    (earlier p).map points.idxOf = [35,39,42,43] ∧
    distSq p (2398,1000007) = 1684 := by decide +kernel

theorem edges : (points.map (fun p => (earlier p).length)).sum = 110 :=
  by decide +kernel

/-! ### Face lists, marks and the entire report -/

def label (p : Point) := groups.findIdx (fun g => g.contains p) + 1
def ports := [bottomPorts, topPorts, leftPorts, rightPorts]
def lists := ports.map fun face => face.map fun g => label (anchor g)

/-- Every halo group is referenced by a port in this example. Every
    member of a strip component gives the same label as its first point. -/
theorem labels :
    (groups.zipIdx.all fun t => t.1.all (fun p => label p == t.2+1)) = true ∧
    (ports.flatten.all fun g => g.all (fun p => label p == label (anchor g))) = true ∧
    lists = [[1,2,1],[1],[1,1],[1,1]] := by decide +kernel

def inner (p : Point) := decide (SqrtSumLE (normSq p) (1000008^2) 36)
def outer (p : Point) := decide (SqrtSumLE (1000200^2) (normSq p) 36)

theorem collar {g : Sites} (hg : g ∈ groups) :
    (g.any inner = true ↔ ∃ p ∈ g, Inner (Oct GPrime) 36 1000008 1000200 p) ∧
    (g.any outer = true ↔ ∃ p ∈ g, Outer (Oct GPrime) 36 1000008 1000200 p) := by
  have ring (p : Point) (hp : p ∈ g) : Ring (Oct GPrime) 1000008 1000200 p :=
    ((Fifty.exact p).mp (components.covers.mem_iff.mpr
      (List.mem_flatten.mpr ⟨g, hg, hp⟩))).2
  simp only [List.any_eq_true, inner, outer, decide_eq_true_eq, Inner, Outer]
  constructor <;> constructor
  · rintro ⟨p,hp,c⟩; exact ⟨p,hp,ring p hp,c⟩
  · rintro ⟨p,hp,_,c⟩; exact ⟨p,hp,c⟩
  · rintro ⟨p,hp,c⟩; exact ⟨p,hp,ring p hp,c⟩
  · rintro ⟨p,hp,_,c⟩; exact ⟨p,hp,c⟩

theorem inherited_mark :
    (points.filter inner).length = 7 ∧ (points.filter outer).length = 0 ∧
    top.any inner = false ∧ groups.map (fun g => (g.any inner, g.any outer)) =
      [(true,false),(true,false)] := by decide +kernel

open Local.Packet

def fields : Fields where
  count f := (lists[f]?.getD []).length
  label f k := ((lists[f]?.getD [])[k]?).getD 0
  inner j := (groups[j]?.getD []).any inner
  outer j := (groups[j]?.getD []).any outer
  status := 0

/-- Compare all 256 bytes, including the unused payload, the high bits
    of both masks, the status byte and the reserved tail. -/
theorem packet :
    (List.range 256).map (read (encode fields)) =
      [3,1,2,2, 1,2,1, 1, 1,1, 1,1] ++ List.replicate 184 0 ++
      [3] ++ List.replicate 59 0 := by decide +kernel

end Halo

/-! ## The shared vertical strip of §3.2

A single halo connects both ports. The strip alone does not. The two
independent local questions therefore give different partitions.
-/

namespace Interface

open OneFourteen

def pick (ids : List Nat) : Sites :=
  ids.map fun i => points[i]?.getD (0,0)

def groups : Groups :=
  [pick [0,3,8,12,13,16,18,21,20,22,25,26,10,32,35,37,43,
     44,5,14,27,33,45,46,38,51,53,50,55,58,59,60,62,1,
     15,19,23,36,42,54,39,61,63,65,64,72,74,11,6,17,24,
     28,29,40,47,66,48,52,71,76,81,77,78,82,86,90,91,85,
     88,89,4,9,34,30,56,67,68,79,49,57,97,98,94,87,92,
     95,100,99,104,105,106,109,108,2,7,31,41,73,75,107,101,110,
     111,83,102,69,80,84,96,103,112,70,93,113]]

def ports : Groups :=
  [pick [2,4,7,9,6,17,11,24,28,29,34,40,39,47,48,30,52,
     31,41,49,56,57],
   pick [67,73,75,83,69,80,84,96,70,93,103,102,112,113]]

def inside (p : Point) : Prop :=
  (18 ≤ p.1 ∧ p.1 ≤ 54 ∧ 2066 ≤ p.2 ∧ p.2 ≤ 2102) ∧ Ring (Oct GPrime) 2000 2200 p

def shared (p : Point) : Prop :=
  (42 ≤ p.1 ∧ p.1 ≤ 54 ∧ 2066 ≤ p.2 ∧ p.2 ≤ 2102) ∧ Ring (Oct GPrime) 2000 2200 p

/-- These two illustrative tiles have lower-left corners (24,2072)
    and (48,2072). Only their relative alignment matters here. -/
theorem overlap (p : Point) :
    shared p ↔ inside p ∧
      (42 ≤ p.1 ∧ p.1 ≤ 78 ∧ 2066 ≤ p.2 ∧ p.2 ≤ 2102) := by
  unfold shared inside
  constructor
  · rintro ⟨⟨a,b,c,d⟩, r⟩
    exact ⟨⟨⟨by omega,b,c,d⟩,r⟩,a,by omega,c,d⟩
  · rintro ⟨⟨⟨_,b,c,d⟩,r⟩,a,_⟩
    exact ⟨⟨a,b,c,d⟩,r⟩

theorem components : Partition points (Edge inside 36) vertical groups := by
  rw [← show (· ∈ points) = inside from funext fun p => propext (OneFourteen.exact p)]
  exact certify_jumps (by decide +kernel)

theorem strip : Partition ThirtySix.points (Edge shared 36) vertical ports := by
  rw [← show (· ∈ ThirtySix.points) = shared from
    funext fun p => propext (ThirtySix.exact p)]
  exact certify_jumps (by decide +kernel)

theorem sizes :
    groups.map List.length = [114] ∧ ports.map List.length = [22,14] ∧
    ports.map anchor = [(51,2066),(43,2088)] := by decide +kernel

/-- A five-site route connects two distinct ports by leaving the strip. -/
theorem detour :
    shared (45,2074) ∧ shared (43,2088) ∧
    ¬ Reach (Edge shared 36) (45,2074) (43,2088) ∧
    Reach (Edge inside 36) (45,2074) (43,2088) := by
  have p : shared (45,2074) := (ThirtySix.exact _).mp (by decide +kernel)
  have q : shared (43,2088) := (ThirtySix.exact _).mp (by decide +kernel)
  have a : inside (40,2077) := (OneFourteen.exact _).mp (by decide +kernel)
  have b : inside (37,2082) := (OneFourteen.exact _).mp (by decide +kernel)
  have c : inside (37,2088) := (OneFourteen.exact _).mp (by decide +kernel)
  refine ⟨p, q, ?_, ?_⟩
  · let g := ports.headD []
    have hg : g ∈ ports := by decide +kernel
    have h : (45,2074) ∈ g := by decide +kernel
    exact fun walk => (by decide +kernel : (43,2088) ∉ g)
      ((strip.exact g hg _ h _).mp walk)
  · have h : Reach (Edge inside 36) (45,2074) (40,2077) :=
      Reach.single ⟨((overlap _).mp p).1,a,by decide,by decide⟩
    have i := h.step (c := (37,2082)) ⟨a,b,by decide,by decide⟩
    have j := i.step (c := (37,2088)) ⟨b,c,by decide,by decide⟩
    exact j.step ⟨c,((overlap _).mp q).1,by decide,by decide⟩

end Interface
end TileOp.Worked
