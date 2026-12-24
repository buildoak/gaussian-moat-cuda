# Gaussian Primes Connectivity Transfer Operator

*Tile Operator* (TileOp) for short.

---

## Motivation

Can we compute the connections through a square before we know where a walk enters it? Look a little beyond its four sides. In this enlarged square, restricted to the region under study, we can find all the Gaussian primes, join every pair within one jump and work out which contacts on its sides lead to one another. We can also mark the groups that touch either radial collar of the annulus. We can do all of this for the next square at the same time.

A **tile operator** (TileOp) turns that calculation into a report. Align the squares so that the enlarged regions of two side neighbours share exactly the same strip. Each can independently number the connected groups *within the strip*. The third such group then means the same thing on both sides of the fence. One square may connect it to the fifth by a detour through its interior. Its neighbour may see no such connection. That difference is what we want to keep.

The question here is **whether any path crosses a specified annulus**. A crossing can belong to a component unreachable from zero. A valid complete negative under the conditions below gives a strict upper bound on how far a walk from zero can get.

**Reading the proof.** The numbering here is local to these notes. [Paper §4](../paper/editions/04-correctness.md) gives the assumptions in §4.2, passes from ports to the host graph in §§4.3–4.5 and proves the column scan and origin bound in §§4.6–4.7. For the separate count at $K=32$, see [who counts a shared prime](source32.md).

Start in Lean with [`Annulus.exact_verdict`](../formal/TileOp/Theorem.lean). It concerns mathematical reports. [Read.lean](../formal/Read.lean) and the [proof guide](../formal/README.md) trace the additional hypotheses for packed reports and a recorded answer. The proof does not verify a GPU execution.

## Definitions

**G_full = (V, E)** is a graph on a bounded region of the Gaussian integers.

- **V** consists of the Gaussian primes in the region. Off the axes, $a+bi$ is a Gaussian prime exactly when $a^2+b^2$ is a rational prime. On an axis it must be an associate of a rational prime congruent to 3 modulo 4.
- **E** consists of the unordered pairs of distinct vertices at squared Euclidean distance at most $K$.

Let **I** and **O** be two subsets of **V**. In the annular test these are the inner and outer radial collars.

Write **u ~ v** if a path in **G_full** connects u to v. A single vertex is a path of length zero. Write **u !~ v** when no such path exists.

**I ~ O** means that some u in I and v in O satisfy u ~ v. Equivalently, at least one component meets both sets. **I !~ O** means that every component misses at least one of them.

**UF partition of G_full.** G_full decomposes into its connected components {G_1, ..., G_k} — disjoint subgraphs such that u ~ v over G_full iff u and v lie in the same G_i.

**ufs_global on vertices.** For v ∈ V(G_full), ufs_global(v) := the index of the unique G_i containing v. Equivalently:

    u ~ v over G_full  ⟺  ufs_global(u) = ufs_global(v).

**ufs_local on vertices.** For any subgraph G_local ⊆ G_full — meaning V(G_local) ⊆ V(G_full) and E(G_local) ⊆ E(G_full) — and any v ∈ V(G_local), ufs_local(v; G_local) := the index of the G_local-connected-component containing v.

**Single local connectivity group.** A set S ⊆ V(G_full) is a *single local connectivity group with respect to G_local* iff S is **exactly** the vertex set of a single connected component of G_local. (Necessary but not sufficient: every `u ∈ S` shares the same `ufs_local(·; G_local)` value — sufficiency additionally requires S to contain *every* vertex of that component, not merely a subset in agreement.)

Note: such an S need not itself be a full G_full-component. It sits inside some G_i (by the Fact below), but may be a strict subset of it — because G_local drops some edges of G_full, a single G_full-component can split into several G_local-components.

**Fact — `ufs_global` is single-valued on single local connectivity groups.** For any subgraph G_local ⊆ G_full and any S that is a single local connectivity group with respect to G_local, all elements of S share one `ufs_global` value.

Proof: if u, v ∈ S, then u and v lie in the same connected component of G_local, so a path from u to v exists in G_local. Since E(G_local) ⊆ E(G_full), the same sequence of edges is a path in G_full, so u and v lie in the same G_full-component — hence ufs_global(u) = ufs_global(v). ∎

**Extension of `ufs_global`.** By the Fact, we extend ufs_global consistently:

- To a single local connectivity group S:
    ufs_global(S) := the common ufs_global value of any element of S   (a scalar).
- To a finite set of vertices I ⊆ V(G_full):
    ufs_global(I) := { ufs_global(u) : u ∈ I }   (a set of scalars).
- To a finite collection {P_1, ..., P_n} of single local connectivity groups:
    ufs_global({P_1, ..., P_n}) := { ufs_global(P_1), ..., ufs_global(P_n) }   (a set of scalars).

**Process P.** Write P(I) = {P^I_1, ..., P^I_a} for a collection of nonempty sets with the following properties. The same conditions define P(O).

1. Every vertex of I belongs to at least one set in P(I).
2. Every vertex of each such set belongs to I.
3. Each set is the vertex set of a connected subgraph of G_full. In particular, it is one local group for that subgraph and has a common global label.

Different sets may overlap. We need not retain every edge of the graph induced by I. A group has a scalar label when treated as one group and a singleton set of labels when treated as a set of vertices.

**Lemma 1.** I ~ O iff ufs_global(I) ∩ ufs_global(O) ≠ ∅.

Proof. A common label gives vertices of I and O in the same component. Conversely, the endpoints of any path from I to O have the same label. ∎

**Lemma 2.** I ~ O over G_full is equivalent (both ways) to existence of a common scalar in ufs_global(P(I)) and ufs_global(P(O)).

Proof: we show ufs_global(P(I)) = ufs_global(I) as sets of scalars; by symmetry the same holds for O. Combined with Lemma 1, the result follows.

(⊆) Take s ∈ ufs_global(P(I)). Then s = ufs_global(P^I_j) for some j — the common ufs_global value of all elements of P^I_j, well-defined by the Fact (each P^I_j is a single local connectivity group by Process P condition 3). Pick any u ∈ P^I_j; by Process P condition 2, u ∈ I. Hence s = ufs_global(u) ∈ ufs_global(I).

(⊇) Take s ∈ ufs_global(I). Then s = ufs_global(u) for some u ∈ I. By Process P condition 1, u ∈ P^I_j for some j. Since all elements of P^I_j share one ufs_global value (Fact), s = ufs_global(u) = ufs_global(P^I_j) ∈ ufs_global(P(I)).

Hence ufs_global(P(I)) = ufs_global(I), and by symmetry ufs_global(P(O)) = ufs_global(O). Apply Lemma 1. ∎

---
## Tile Operator

### Tile

Fix positive integers K and S. A tile T has lower-left corner (tₓ, tᵧ) ∈ Z² and the following geometry.

| Parameter | Symbol | Role |
|-----------|--------|------|
| Side | S | Tile proper spans [tₓ, tₓ + S] × [tᵧ, tᵧ + S] — (S+1)² lattice points |
| Collar | C = ⌊√K⌋ | Extension beyond tile proper on all four sides |
| Halo | — | Full processing domain: tile proper + collar = (S + 1 + 2C)² lattice points |

**Boundary sharing (by design).** Tile proper regions are CLOSED intervals [tₓ, tₓ + S] × [tᵧ, tᵧ + S], so two face-adjacent tiles share a full row (or column) of S+1 lattice points along their common boundary line; at a shared corner, up to four tiles share one lattice point. If that point is prime, every adjacent tile uses it for connectivity. Counting primes requires a separate ownership rule, as in [the K32 calculation](source32.md).

**Collar sufficiency.** C = ⌊√K⌋ bounds each coordinate of every permitted integer displacement. For any edge {p, q} ∈ E, the per-axis offset satisfies |Δ| ≤ C: if |Δ| ≥ C + 1, then Δ² ≥ (⌊√K⌋ + 1)² > K, contradicting ‖p − q‖² ≤ K.

**Edge completeness.** If p lies in a tile's proper region, every neighbour q (with ‖p − q‖² ≤ K) lies within its halo. Lemma 6 supplies such a tile for each prime in the annular grid.

**Face-to-face connections.** The report graph joins side neighbours across a full shared face. Halos can also meet at a corner. Lemma 8 routes these contacts through a common side neighbour.


Each tile has four faces at the edges of its proper region — the interfaces the host uses to join reports. Face names I and O denote bottom and top. They do not determine membership in the radial sets I and O.

**Coordinate convention.** Tile-relative coordinates: col = x − tₓ (horizontal), row = y − tᵧ (vertical). Row 0 is the bottom edge (face I), row S is the top edge (face O).

| Face | Boundary | Along-face coord h | Depth predicate (tile-relative) |
|------|----------|--------------------|---------------------------------|
| **face_I** (inner) | row = 0 | h = col | row ∈ [−C, C] |
| **face_O** (outer) | row = S | h = col | row ∈ [S−C, S+C] |
| **face_L** (left) | col = 0 | h = row | col ∈ [−C, C] |
| **face_R** (right) | col = S | h = row | col ∈ [S−C, S+C] |

A **face prime** of tile T on face f is a Gaussian prime p ∈ V(G_full) ∩ halo(T) within perpendicular distance C of f's boundary line. Face primes have no along-face restriction beyond the halo — a prime in a corner of the halo (outside T's proper region in both axes) belongs to both adjacent faces of T.

The **set of face primes** of a face f is denoted face_f_primes — the full perpendicular-C strip of face f, clipped to V(G_full) ∩ halo(T). We write face_I_primes, face_O_primes, face_L_primes, face_R_primes for the four faces of T. Equivalently: face_f_primes = { p ∈ V(G_full) ∩ halo(T) : p is within perpendicular distance C of f's boundary line }.


**Ports.** For each face f ∈ {I, O, L, R} of tile T:

1) Take the set of face primes face_f_primes.

2) Let **G_facestrip_f** be the graph induced from G_full on face_f_primes — V(G_facestrip_f) = face_f_primes, E(G_facestrip_f) = { {p, q} ∈ E(G_full) : p, q ∈ face_f_primes }. Apply ufs_local with G_local = G_facestrip_f. Every prime in face_f_primes receives a ufs_local(·; G_facestrip_f) scalar.

3) Group face_f_primes by this scalar — primes sharing a value form one set.

4) Enumerate the sets by a canonical lexicographic rule:
   - along-face coord h: h = col for face_I, face_O; h = row for face_L, face_R.
   - perpendicular coord p⊥: p⊥ = row for face_I, face_O; p⊥ = col for face_L, face_R.
   Each port's representative is its member with minimum (h, p⊥) under lex order. Sort ports by representative and assign ordinals 1..N_f. Representatives are well-defined because distinct ports hold disjoint primes on a single face, so (h, p⊥) uniquely identifies one prime per port.

Ports(face_f_primes) = [port_1, port_2, ..., port_{N_f}] — enumerated set.

G_facestrip_f and the enumeration rule depend only on the physical face-prime strip and the edges of G_full among those primes — not on which tile T we are inside. This is the property Lemma 4 rests on.

**Lemma 3.** For each face f of tile T, Ports(face_f_primes) is a valid Process P decomposition of face_f_primes (taking face_f_primes in the role of I).

Proof. Each port is a nonempty connected component of the face graph. Its induced subgraph witnesses condition 3. The ports partition the face primes, giving conditions 1 and 2. An empty strip gives an empty list. ∎


**Corollary (Lemma 3 + Lemma 2) — port-level face connectivity.** For any single tile T and any two faces A, B of T (possibly A = B):

    face_A_primes ~ face_B_primes over G_full  ⟺  ufs_global(Ports(face_A_primes)) ∩ ufs_global(Ports(face_B_primes)) ≠ ∅.

Proof: by Lemma 3, `Ports(face_A_primes)` and `Ports(face_B_primes)` are valid Process P decompositions of `face_A_primes` and `face_B_primes`. Apply Lemma 2 with `I := face_A_primes`, `P(I) := Ports(face_A_primes)`, and similarly for B. ∎

This equivalence uses global labels. The tile alone knows only local connectivity. Theorem 9 recovers the global comparison from the assembled reports.

**Lemma 4.**

*Prerequisite (shared-grid alignment).* Tile A and Tile B share a full face **and** lie on a common grid with uniform origin offset, so that the along-face base coordinate matches between them:
- vertical shared face (A's face_R = B's face_L): tᵧ_A = tᵧ_B,
- horizontal shared face (A's face_O = B's face_I): tₓ_A = tₓ_B.

This holds automatically under the snapped grid of §Tower tiling (all tiles use the same offset (o_x, o_y)). Lemma 4 is stated and used only under this prerequisite.

*Claim.* Under the prerequisite, with Tile A's face_R coinciding with Tile B's face_L,
    Ports(Tile_A_face_R_primes) = Ports(Tile_B_face_L_primes)
as ordered sets. (Horizontal face-sharing — face_O of A coincident with face_I of B — is symmetric and uses the tₓ_A = tₓ_B clause.)

Proof: the two face-prime sets are identical — both consist of the Gaussian primes in V(G_full) within perpendicular distance C of the shared face boundary line x = tₓ_A + S, clipped to the common halo strip. Consequently:

- V(G_facestrip_{A,R}) = V(G_facestrip_{B,L}) — the shared strip's primes.
- E(G_facestrip_{A,R}) = E(G_facestrip_{B,L}) — edges of G_full with both endpoints in the shared strip, tile-independent.
- The canonical enumeration reads each prime's (h, p⊥) coordinates in the tile-local frame. For the shared vertical face: h (= row) coincides exactly between A and B **by the prerequisite** (tᵧ_A = tᵧ_B forces identical row-values), and p⊥ (= col) differs by a constant shift of S (A-col = x − tₓ_A vs. B-col = x − tₓ_A − S). Lexicographic ordering under (h, p⊥) is invariant under constant translation of either coordinate, so both tiles produce the same permutation of primes — hence the same ordinal assignment.

Identical input graph plus identical prime ordering yield identical ordered ports. ∎


### Tile Operator Creation Process

Let T be an arbitrary tile. Let **G_tile** be the graph induced from G_full on T's halo — V(G_tile) = V(G_full) ∩ halo(T), E(G_tile) = { {p, q} ∈ E(G_full) : p, q ∈ V(G_tile) }. G_tile ⊆ G_full.

**Tile Operator Data structure** is the result of applying the following procedure:

1) Build the UF partition over G_tile, defining ufs_local(·; G_tile) on every vertex of G_tile.

2) For each face f, construct Ports(face_f_primes) via the Ports process above. Note: the Ports UF runs on G_facestrip_f — a different graph from G_tile. Enumeration is tile-independent.

3) For each face f and each port p ∈ Ports(face_f_primes), assign
       face_f_groups[p] := ufs_local(w; G_tile)   for any w ∈ port_p.
   Well-defined: every port is a single G_facestrip_f connected component; since G_facestrip_f ⊆ G_tile, it is contained in one G_tile connected component, so all primes in port_p share a common ufs_local(·; G_tile) value. It need not exhaust that halo component; several ports may join through the halo outside the strip.

4) Emit
       TileOp_T = { face_I_groups, face_O_groups, face_L_groups, face_R_groups },
   four lists, allowing repeated labels, where position k in face_f_groups holds the G_tile-UF label of port k on face f.

**Lemma 5.** Let u and v be face primes of T. Choose any two ports port_u and port_v of T containing u and v respectively. The two faces or even the ports may coincide. Then

    u ~ v over G_tile  ⟺  ufs_local(port_u; G_tile) = ufs_local(port_v; G_tile).

Proof: by step 3 of the Tile Operator Creation Process, ufs_local(port_p; G_tile) = ufs_local(w; G_tile) for every w ∈ port_p — well-defined because port_p is a single G_facestrip_f-component and G_facestrip_f ⊆ G_tile. Hence ufs_local(port_u; G_tile) = ufs_local(u; G_tile) and ufs_local(port_v; G_tile) = ufs_local(v; G_tile). The claim follows: u ~ v over G_tile iff ufs_local(u; G_tile) = ufs_local(v; G_tile) iff ufs_local(port_u; G_tile) = ufs_local(port_v; G_tile). ∎


### Stitching operator

**Port graph of a single tile.**

For Tile T with TileOp_T = {face_I_groups, face_O_groups, face_L_groups, face_R_groups}, define the **port graph** G_ports_T:

- V(G_ports_T) := set of ports of Tile T. Each port is denoted (f, p) — f ∈ {I, O, L, R} is the face the port belongs to and p is its ordinal position in the TileOp_T ordered set for that face.
- E(G_ports_T) := { {(f, p), (f', p')} : (f, p) ≠ (f', p'), face_f_groups[p] = face_f'_groups[p'] }.

Two ports are connected in G_ports_T iff they have the same group number in TileOp_T. The connected components of G_ports_T correspond exactly to the distinct group numbers referenced by ports.

For distinct port vertices, by Lemma 5, {(f, p), (f', p')} ∈ E(G_ports_T) iff port_{f,p} ~ port_{f',p'} over G_tile — port-graph edges encode within-tile connectivity at the port level.

**Corollary of Lemma 5 — a prime's component in G_ports_T is well-defined.**

If a Gaussian prime w is a face prime of Tile T on multiple faces (e.g., a corner prime sitting on both face_R and face_O simultaneously), all ports of Tile T containing w lie in the same connected component of G_ports_T.

Proof. All such ports have the halo label of w by Lemma 5. Distinct ports with this label share an edge. ∎

**Stitched port graph.**

Tile A and Tile B are placed on the snapped grid sharing a full face — face_R of Tile A coincides with face_L of Tile B. Define:

- **G_A** := graph over Tile A's halo — the single-tile graph G_tile from the Tile Operator Creation Process instantiated with T = Tile A. Vertices V(G_A) = V(G_full) ∩ halo(Tile A); edges E(G_A) = edges of E(G_full) with both endpoints in V(G_A).
- **G_B** := graph over Tile B's halo — analogous, with T = Tile B.
- **G_AB** := combined halo graph. Vertices V(G_AB) = V(G_A) ∪ V(G_B); edges E(G_AB) = edges of E(G_full) with both endpoints in V(G_AB).

G_A and G_B both belong to G_full. G_AB belongs to G_full as well and contains both G_A and G_B as subgraphs.

By Lemma 4, Ports(Tile_A_face_R_primes) = Ports(Tile_B_face_L_primes) as ordered sets of N ports.

Port identifiers (f, p) are tile-local, so we tag vertices with their tile of origin: (A, f, p) for ports of Tile A, (B, f, p) for ports of Tile B. The tagged vertex sets are disjoint.

G_ports_AB is the graph (V_AB, E_AB) defined as follows.

V_AB — disjoint union of the two tagged port sets:
    V_AB := { (A, f, p) : (f, p) ∈ V(G_ports_A) } ∪ { (B, f, p) : (f, p) ∈ V(G_ports_B) }

E_AB — three kinds of edges:

1) Within-tile A-edges — the lift of E(G_ports_A) onto the tagged vertices:
    E_A_tagged := { { (A, f, p), (A, f', p') } : {(f, p), (f', p')} ∈ E(G_ports_A) }

2) Within-tile B-edges — symmetric:
    E_B_tagged := { { (B, f, p), (B, f', p') } : {(f, p), (f', p')} ∈ E(G_ports_B) }

3) Bridge edges at the shared face:
    E_bridge := { { (A, R, i), (B, L, i) } : i ∈ 1..N }

   connecting port i on face_R of Tile A to port i on face_L of Tile B — which correspond to the same set of Gaussian primes by Lemma 4.

Then:
    E_AB := E_A_tagged ∪ E_B_tagged ∪ E_bridge

In compact notation (tile tagging implicit):
    G_ports_AB := ( V(G_ports_A) ⊔ V(G_ports_B), E(G_ports_A) ∪ E(G_ports_B) ∪ E_bridge )

**Stitched group of a port** (X, f, p), X ∈ {A, B}, is its connected component in G_ports_AB.

**Stitching.**

    stitch(TileOp_A, TileOp_B) := (TileOp_AS, TileOp_BS)

where each face_f_groups_XS[p] is a canonical label — any fixed injection on connected components of G_ports_AB — of the stitched group of (X, f, p).

Two ports receive the same stitched label iff they are connected in G_ports_AB — linked by a chain alternating within-tile same-group steps and shared-face port identifications.

TileOp_AS and TileOp_BS are the result of applying stitching to initial TileOp_A and TileOp_B.


---

## Tiling and Moat Verdict

### Tower tiling on the annular octant

**Assumptions for the crossing test.** As in [§4.2](../paper/editions/04-correctness.md), take positive integers K, S, R_inner and R_outer with

    C = ⌊√K⌋,   2C < S,   W = R_outer − R_inner > S√2 + 2√K.

Use zero offset, nonnegative tile indices and closed proper squares. We require exact arithmetic and primality decisions, completed local operations, lossless reports within all capacities and correct placement of each report. The host reads complete columns in increasing order, with rows in increasing order within each column. These requirements apply to every column used in the answer. Each procedure must also be within its numerical domain.

**Region R (octant-annulus).** Define

    R := { (x, y) ∈ Z² : x ≥ 0, y ≥ x, R_inner² ≤ x² + y² ≤ R_outer² }

From this point on, G_full is the Gaussian-prime graph of §Definitions restricted to V(G_full) = { Gaussian primes in R }. Edges of G_full are edges of the underlying ‖p − q‖² ≤ K connectivity graph with both endpoints in R.

**Lattice-witness boundary sets (comparison definition).** Distinguish available integer jumps beyond a radial boundary from radial collar membership. Define:

    geo_I_w := { p ∈ V(G_full) : ∃ q ∈ Z² with ‖q‖² < R_inner² and ‖p − q‖² ≤ K },
    geo_O_w := { p ∈ V(G_full) : ∃ q ∈ Z² with ‖q‖² > R_outer² and ‖p − q‖² ≤ K }.

The witness q is a lattice point, not necessarily prime. Intersection of a continuous jump disk with the outside region does not itself supply such a witness. The pipeline uses the radial definitions below.

**Canonical definition (norm form).** From this point forward we take:

    geo_I := { p ∈ V(G_full) : ‖p‖² ≤ (R_inner + √K)² },
    geo_O := { p ∈ V(G_full) : ‖p‖² ≥ (R_outer − √K)² }.

These radial sets contain every possible annular endpoint of an entry/exit jump. They can also contain primes without an outside lattice witness. The computation tests connectivity between these radial sets. A negative suffices for a global barrier. A positive alone does not establish origin reachability.

**Integer-arithmetic test.** For `p ∈ V(G_full)` in the sufficient domain `R_inner ≥ √K`, with representable intermediates, membership reduces to pure integer comparisons:

    p ∈ geo_I   ⟺   (‖p‖² − R_inner² − K)² ≤ 4 · R_inner² · K,
    p ∈ geo_O   ⟺   (R_outer² − ‖p‖² + K)² ≤ 4 · R_outer² · K.

*Derivation.* For a boundary radius r ≥ √K, either squared test amounts to

    |‖p‖² − r² − K| ≤ 2r√K  ⟺  (r − √K)² ≤ ‖p‖² ≤ (r + √K)².

Taking square roots gives the interval from r − √K to r + √K. Annulus membership supplies the lower bound at the inner circle and the upper bound at the outer circle. All steps are reversible. Outside the stated domain the radial definitions still apply, but squaring a negative lower endpoint can exclude a collar prime. See [Lemma 7](../paper/editions/04-correctness.md) and [§E.1](../paper/editions/appendix-e-proof-details.md).

*Arithmetic footprint.* For the radius `R` of the boundary being tested, a prime that passes the collar test satisfies `|‖w‖²−R²−K|≤2R√K`. Its squared left side is therefore at most `4R²K`. At `R=80,000,000`, `K=36`, this bound is `9.216·10¹⁷`. Before squaring, the implementation conservatively rejects `|‖w‖²−R²−K|>2R⌈√K⌉+1`. Using `⌊√K⌋` here is unsound for non-square K because it can reject a true collar member. The norm, signed difference, prefilter and squared product must each be representable. The current CUDA squared comparison uses two 64-bit limbs. A prefilter alone does not establish that earlier arithmetic was valid. Use R_inner for the inner collar and R_outer for the outer collar.

**Relation to the lattice-witness form.** Let `geo_I_w`, `geo_O_w` denote the witness-based sets defined at the top of this section. Triangle inequality gives one-directional inclusion:

    p ∈ geo_I_w  ⟹  ‖p‖ ≤ R_inner + √K  ⟹  p ∈ geo_I      (analogous for O).

The reverse **does not hold in general**. At `R_inner = 2` and `K = 1`, the prime `p = (0, 3)` lies exactly on the limit `‖p‖ = 3 = R_inner + √K`. The lattice points within distance 1 of p are `(0, 2), (0, 3), (0, 4), (±1, 3)`. Their squared radii are 4, 9, 16, 10 and 10. None satisfies `‖q‖² < R_inner² = 4`, so `p ∉ geo_I_w`.

**BZ intervals and their limitation.** The operational “bad zone” check tests narrow intervals of squared radii for Gaussian-prime norms. It does not test the directions of the available integer jumps. Its inner interval is

    BZ_I := ( (√(R_inner² − 1) + √K)²,  (R_inner + √K)² ].

Its width is `1 + 2√K / (R_inner + √(R_inner² − 1))`. Compute the integer endpoints explicitly. The outer interval is

    BZ_O := [(R_outer − √K)²,  (√(R_outer² + 1) − √K)² ).

For example, at `R_inner = 80 000 000` and `R_outer = 80 008 192` the [integer check](../paper/evidence/bz.py) gives the following candidates.

| K | BZ_I | BZ_O |
|---|---|---|
| 36 | 6 400 000 960 000 035 and 6 400 000 960 000 036 | 6 401 309 827 010 596 |
| 40 | 6 400 001 011 928 891 | 6 401 309 775 076 432 |

All five are greater than two and congruent to 0 or 3 modulo 4. Every Gaussian-prime norm greater than two is 1 modulo 4. This settles the interval checks. Equality with the witness sets at these radii would require separate evidence.

At `K=36`, `R_inner=1000` and `R_outer=2000`, the only candidates are 1,012,035, 1,012,036 and 3,976,036. The same residue check excludes all three. Yet both reverse inclusions fail.

* The prime (322,953) has norm 1,011,893, below 1006². Among all 113 permitted integer displacements including zero, the minimum destination norm is 319² + 948² = 1,000,465 > 1000².
* The prime (729,1856) has norm 3,976,177, above 1994². The maximum destination norm is 732² + 1861² = 3,999,145 < 2000².

See [§E.2](../paper/editions/appendix-e-proof-details.md) for the arithmetic and [`appendix_e_counterexample`](../formal/TileOp/Boundary.lean) for the Lean proof of both examples.

**Implementation and proof scope.** The pipeline computes radial marks. Theorem 11 uses their radial bounds directly. The triangle inequality puts every possible crossing endpoint in these collars. The full-annulus negative consequence needs neither a BZ premise nor equality with the witness sets. Paper §4.7 supplies the explicit first-hit/last-entry proof and strict origin-radius bound.

**Domain of the CUDA sieve.** A graph argument can start with any exact list of primes. How far in can we take the particular sieve that deletes off-axis norms divisible by any prime through 10,000? At integer inner radius 100, equality means a norm of 10,000, which is composite. Every off-axis prime in the ring is therefore larger than every sieving prime. On the axis the coordinate 100 is itself composite and the axis rule is separate. At radius 99 the sieve would delete a prime, (57,82), since 57² + 82² = 9,973. Even a clean BZ check cannot repair a missing vertex. The release CUDA driver and constant upload require `R_inner ≥ 100`. See [SieveEdge.lean](../formal/TileOp/SieveEdge.lean) for the sharp threshold at fixed outer radius at least 100, with correct roots and primality tests. The paper's large experiments all use `R_inner > 100`. This restriction is specific to the sieve and does not apply to the mathematical definition of a tile.

**Annulus thickness assumption.** R_outer − R_inner > S√2 + 2√K. This bound serves two purposes:

- geo_I ∩ geo_O = ∅ (requires R_outer − R_inner > 2√K alone).
- No single tile's proper region can host both a geo_I prime and a geo_O prime simultaneously — used by Theorem 11's degenerate-case argument (requires R_outer − R_inner > S√2 + 2√K, tighter).

At S = 256 and K = 40 the width threshold is about 375. A width of 8,192 satisfies it.

The [May argument](https://github.com/buildoak/gaussian-moat-cuda/blob/0559cfb2a45f59b902b2ef09d04315e0acb172b3/methodology/tile-operator-definition-v-claude.md) inferred a bound on continuous sections from a count of active rows. We use integer sections throughout, including at the diagonal tip.

**Grid parameters.** Fix:
- S — tile side length, positive integer.
- C = ⌊√K⌋ — collar width (from §Tile).
- offset o = (o_x, o_y) — uniform grid offset applied to every tile origin, with o_x, o_y ∈ Z ∩ [0, S) (both integers in the half-open range [0, S)).

**Tile T_{i,j}.** For (i, j) ∈ Z², tile T_{i,j} has origin (o_x + iS, o_y + jS); its proper region is
    [o_x + iS, o_x + (i+1)S] × [o_y + jS, o_y + (j+1)S],
and its halo is
    [o_x + iS − C, o_x + (i+1)S + C] × [o_y + jS − C, o_y + (j+1)S + C].

**Snapped grid.** Tile origins live on the sub-lattice
    { (o_x + iS, o_y + jS) : (i, j) ∈ Z² } ⊂ Z²
— uniformly spaced with period S in both axes. Local halo geometry and full-face interface agreement depend only on this relative structure. Selection against the fixed annulus and octant is a different question: the discrete proof below applies to o=(0,0), i,j≥0 as implemented. Other offsets require an independent grid-invariant argument.

**Grid face-sharing structure (exhaustive classification).** Under the snapped grid, for distinct tiles T_{i,j} and T_{i',j'}:

1) **Face-adjacent**: (|i − i'|, |j − j'|) ∈ {(1, 0), (0, 1)}. The two tiles share a full face — a common length-S boundary edge of their proper regions. Their halos overlap in a strip of width 2C+1 around the shared face boundary line.

2) **Diagonally-adjacent**: |i − i'| = |j − j'| = 1. The two tiles share exactly one corner lattice point of their proper regions. Their halos overlap in a (2C+1)² corner square around that point. They do **not** share a full face.

3) **Distant**: max(|i − i'|, |j − j'|) ≥ 2. The two tiles share no proper-region points. Their halos are disjoint under axiom (I0) below (C < S/2).

**Only face-adjacent pairs (case 1) share full faces**, and full-face sharing is the sole mechanism by which tiles "connect" in the pipeline — bridge edges in G_ports_AB and G_ports_grid run exclusively between face-adjacent tiles. Diagonal adjacency is handled separately via corner-closure (Lemma 8); distant tile pairs play no role in the compositional structure. **No other tile-pair geometries are admissible under the snapped grid.**

**Active tile.** From here on o=(0,0). T_{i,j} is **active** iff i,j≥0 and its proper region contains at least one lattice point of R. A point on the boundary suffices.

**Tower at column i.** Tower_i := { j ≥ 0 : T_{i,j} is active } for integer row indices j.

For each column i with Tower_i non-empty, define:
    j_low(i)  := min Tower_i,
    j_high(i) := max Tower_i,
so j_low(i) ≤ j_high(i).

**Tower-based tiling.** The collection of all active tiles, indexed by (i, j) with i ∈ [i_min, i_max], where
    i_min := min { i : Tower_i ≠ ∅ },   i_max := max { i : Tower_i ≠ ∅ }.
The implemented selection restricts to o=(0,0), i,j≥0, giving i_min=0. If all integer indices were admitted, negative-index squares could touch a closed axis even at zero offset; those redundant squares are not scheduled here.


### Geometrical notes — three views of the grid

Three complementary views of the same object. Pick whichever makes the current reasoning most natural; they are mutually consistent.

**View 1 — Bricks in a wall.** Each tile is an S×S "brick" with 4 labeled faces (I bottom, O top, L left, R right). Tiles in a single column i stack vertically into a **tower**; towers sit side-by-side across the octant. Two adjacent bricks share a full face when they touch edge-to-edge in the same row (left-right) or the same column (up-down). Natural view for face-sharing and port-bridge arguments.

**View 2 — Column-strip slices of R.** Closed column strips cover R and share their boundary lines.
    strip_i := { (x, y) ∈ R : o_x + iS ≤ x ≤ o_x + (i+1)S }.
Each strip consists of the lattice points in a region bounded by the outer arc (above), and either the inner arc or the line y = x (below), depending on x's location relative to R_inner/√2. Tower_i is the set of row-indices j whose horizontal row-strip [o_y + jS, o_y + (j+1)S] captures at least one lattice point of strip_i. Natural view for curvature and boundary-slope arguments.

**View 3 — Z² index grid.** Active tiles form a subset of Z² (the (i, j) index plane). Drawing this subset reveals a **"staircase"-shaped region**: the top and bottom rows each shift by at most one per column. Its exposed faces separate scheduled tiles from absent neighbours. They determine where no cross-tile match is added, not which groups receive radial geo_I/geo_O marks. Natural view for combinatorial/adjacency arguments.

The same tower is: a stack of bricks in View 1; a curved vertical slice of R in View 2; a column of integer points in Z² in View 3. In all three views, the verdict concerns Gaussian-prime connectivity between the radial sets geo_I and geo_O. Component-wide marks carry that question into the port graph; geometric face exposure alone cannot supply those marks.


### Geometric invariants of the tiling

**Cross-section lemma.** At integer x ≥ 0 the section of R is empty or consists of all the integer heights between two bounds. The exact bounds below include points on both circles and on the diagonal.

**Grid conditions.** We assume I0 and derive I1–I4 for the grid of §4.2.

**(I0) Collar-side inequality.** C < S/2.
(Forces distant-tile halos disjoint — used throughout the halo-overlap classification and, load-bearing, in Theorem 9's run-boundary case analysis, which relies on halo(T) ∩ halo(T') ≠ ∅ ⟹ T, T' equal / face-adjacent / diagonally-adjacent. Project params: C = 6, S = 256, abundantly satisfied.)

**(I1) Tower contiguity.** For every non-empty Tower_i:
    Tower_i = { j ∈ Z : j_low(i) ≤ j ≤ j_high(i) }.
(No gaps inside a tower.)

**(I2) Bounded boundary shift.** For every pair of columns i, i+1 both with non-empty towers:
    |j_low(i+1) − j_low(i)| ≤ 1    and    |j_high(i+1) − j_high(i)| ≤ 1.
(Tower endpoints move by at most one tile per column.)

**(I3) Tower overlap.** Every two adjacent nonempty towers share an active row. The discrete argument below proves this for the entire implemented grid; no tower-closing region is excluded from the verdict.

**(I4) Grid face-connectivity — no diagonal orphans.** For every pair of diagonally-adjacent active tiles (T_{i,j}, T_{i+1, j±1}), at least one of the two face-neighbor tiles common to both is also active.

**Exact discrete proof for the implemented grid.** For I1–I4 it suffices to assume integer radii 0 ≤ R_inner < R_outer, integer S ≥ 1, zero offset and i,j ≥ 0. Put X=⌊R_outer/√2⌋. For every integer 0≤a≤X, the annular-octant heights are exactly

    J(a)=[L(a),U(a)]∩Z,
    L(a)=max(a,ceil(sqrt(max(0,R_inner²−a²)))),
    U(a)=floor(sqrt(R_outer²−a²)).

Every section is nonempty. For a≤R_inner/√2 the unrounded circular separation is (R_outer²−R_inner²)/(sqrt(R_outer²−a²)+sqrt(R_inner²−a²))≥W≥1, so an integer height exists even when W=1. For a≥R_inner/√2 the integer point (a,a) satisfies both radial bounds. No section exists for integer a>X.

The real lower function follows the inner arc only up to its meeting with the diagonal, then follows y=a. It is continuous and its slopes have magnitude at most one. The outer function also has slope magnitude at most one on [0,R_outer/√2]. Thus both are 1-Lipschitz; ceil/floor at consecutive integer arguments give |L(a+1)−L(a)|≤1 and |U(a+1)−U(a)|≤1.

**I1.** Consecutive nonempty integer intervals J(a) can be disjoint but cannot skip an integer. For example, at radii 6 and 7 we have J(3)={6} and J(4)={5}. The union of the sections over each nonempty D_i=[iS,min((i+1)S,X)]∩Z is therefore [m_i,M_i]∩Z, where m_i=min L(a), M_i=max U(a). Closed row bands intersect this projection exactly for

    j_low(i)=max(0,ceil(m_i/S)−1),
    j_high(i)=floor(M_i/S).

The minus one retains boundary-only intersections. Thus all intermediate rows are active; positive area is not used. The active columns are exactly 0≤i≤floor(X/S).

**I2.** Every integer in either consecutive domain D_i,D_{i+1} lies within S of an integer of the other, using their shared endpoint if necessary. The one-step bounds imply |m_{i+1}−m_i|≤S and |M_{i+1}−M_i|≤S. Hence the displayed floor/ceil row indices differ by at most one, including the shortened final column.

**I3.** Adjacent active columns share the integer line a=(i+1)S. Its nonempty section supplies an actual lattice point in both closed column strips and hence a common active row, also at the diagonal tip.

**I4.** If active T_{i,j} and T_{i+1,j+1} had neither common face neighbour active, I1 would force all rows of the first column to be at most j and all rows of the second to be at least j+1, contrary to I3. The downward diagonal case reverses these inequalities. The intermediate tile's halo contains the entire shared coordinate-C corner square, so a prime there lies on its two relevant face strips, as used in Lemma 8.

The necessary corner and octant bounds preserve every active row. Testing the candidate rows at integer abscissae finds both endpoints, and I1 supplies every row between them. [Lemma 2 and Corollary 3 in §4.4](../paper/editions/04-correctness.md) give the enumeration proof. See also [Towers.lean](../formal/TileOp/Towers.lean). The selection proof is specific to the stated grid.

---

**Corollary — Two-tower interface structure.** For every pair of adjacent non-empty towers Tower_i, Tower_{i+1}, exactly one of the following holds:

**(A) Aligned towers.** Tower_i = Tower_{i+1}. Every tile of Tower_i shares its face_R with the face-adjacent tile of Tower_{i+1}, and symmetrically. **Zero** tiles at this interface have face_R (in Tower_i) or face_L (in Tower_{i+1}) exposed.

**(B) Shifted towers.** Tower_i ≠ Tower_{i+1}, and **at most 2** tiles across the pair have face_R (in Tower_i) or face_L (in Tower_{i+1}) exposed at the i→i+1 interface:
- **Top exposure** (at most 1 tile): either T_{i, j_high(i)}'s face_R is exposed (if j_high(i) > j_high(i+1)) or T_{i+1, j_high(i+1)}'s face_L is exposed (if j_high(i+1) > j_high(i)) — not both, since |Δj_high| ≤ 1 by (I2).
- **Bottom exposure** (at most 1 tile): symmetric, at the j_low endpoints.

Case (A) corresponds to Δj_low = Δj_high = 0; case (B) covers everything else. The total exposed count at the interface is |Δj_low| + |Δj_high| ∈ {0, 1, 2}.

This is the operational form of (I1)+(I2)+(I3): walking the grid column-by-column, each transition either keeps the tower identical or introduces at most 2 exposed face_R/face_L tiles, always concentrated at the tower endpoints (top or bottom), never in the interior.


### Exposed faces

**Exposed face of an active tile T_{i,j}.** A face f of T_{i,j} is exposed iff the face-neighbor tile across f is not active. Face-neighbors by face:
- face_I (bottom): T_{i, j-1}
- face_O (top): T_{i, j+1}
- face_L (left): T_{i-1, j}
- face_R (right): T_{i+1, j}

**Exposure, clipping and radial marks.** Exposure is a scheduling fact: the absent neighbour supplies no bridge edge. The active tile still reports every port on that face, and the host instantiates its referenced halo groups and reads their radial marks. Such a group may connect to another face of the same tile. No exposed-face class is removed from the host graph.

The geometric graph boundaries are the two circles, the axis x=0 and the diagonal y=x. Each local graph is restricted to the annular octant. Axis clipping affects the first column; diagonal clipping affects tiles along the full bisector, not just the final column's right faces. In particular, a vertical final-column face is not the sloping diagonal. A face's outward radial direction does not determine whether any of its halo groups contains a geo_I or geo_O prime.

Folding prime paths preserves the full-annulus crossing answer by paper §4.7. It adds no reflected reports or bridge edges and supplies no radial marks. Paper §§4.3–4.7 prove the report correspondence, component-wide marking and symmetry steps separately.


**Lemma 6 — Tile coverage.**

Every Gaussian prime p ∈ V(G_full) lies in the proper region of at least one active tile.

Proof: let p = (a, b). p ∈ V(G_full) ⇒ p ∈ R. Let i := ⌊(a − o_x)/S⌋ and j := ⌊(b − o_y)/S⌋, and take T = T_{i,j}. By construction of the floor function, o_x + iS ≤ a ≤ o_x + (i+1)S and o_y + jS ≤ b ≤ o_y + (j+1)S, so (a, b) lies in T's proper region. Hence (a, b) is a lattice point of R in T's proper, so T is active. ∎ (For the canonical convention o_x = o_y = 0 used throughout §Tower tiling, this reduces to T_{⌊a/S⌋, ⌊b/S⌋}.)

**Corollary of Lemma 6 — Band-prime coverage.** geo_I ∪ geo_O ⊆ ⋃_{T active} proper(T). Every band prime — whether near the inner arc (geo_I) or near the outer arc (geo_O) — sits inside the proper region of some active tile.

Proof: geo_I ∪ geo_O ⊆ V(G_full) by the canonical radial definitions (both are subsets of V(G_full)). Apply Lemma 6 to each such prime. ∎


**Lemma 7 — Edge coverage.**

Every edge {p, q} ∈ E(G_full) lies in the halo of at least one active tile — i.e., there exists an active tile T with both endpoints in V(G_T), hence {p, q} ∈ E(G_T).

Proof: by Lemma 6, p lies in the proper of some active tile T. By edge completeness (stated in the Tile section): for any p in T's proper and any q with ‖p − q‖² ≤ K, q lies in T's halo. Hence both endpoints of {p, q} lie in V(G_T), so {p, q} ∈ E(G_T). ∎


**Lemma 8 — Corner-closure of the tower tiling.**

Two active tiles P and Q are **diagonally adjacent** if their proper regions share exactly one corner lattice point — i.e., P = T_{i,j} and Q = T_{i+1, j+1} (upward-right) or Q = T_{i+1, j-1} (downward-right).

For any diagonally-adjacent pair of active tiles P, Q, at least one face-neighbor tile R of both P and Q is active, and halo(R) ⊇ halo(P) ∩ halo(Q) — the (2C+1) × (2C+1) corner square around the shared corner point.

Proof: existence of R is (I4). Halo containment: R is face-adjacent to both P and Q, so R's proper region shares a full face with each; R's halo extends C beyond its proper in every direction, so it covers the corner square shared between halo(P) and halo(Q). ∎


### Grid port graph and N-tile equivalence

**G_ports_grid.** The port graph over the whole tower-based tiling — extension of the pairwise G_ports_AB construction to arbitrarily many active tiles:

    V(G_ports_grid) := ⊔_{T active} V(G_ports_T)

with vertices tagged by host tile: (T, f, p) for each port (f, p) of active tile T.

    E(G_ports_grid) := ( ⋃_{T active} E(G_ports_T) lifted to tagged vertices )
                     ∪ ( ⋃_{T, T' active face-adjacent, shared face f} E_bridge^{T, T', f} )

where each E_bridge^{T, T', f} is the set of N_f bridge edges { { (T, f, k), (T', f', k) } : k ∈ 1..N_f } identifying corresponding ports on the shared face of T and T' (T's face f coincides with T''s face f'). This is exactly the pairwise bridge construction from the Stitching operator section, repeated over all shared-face pairs in the tiling.

**G_grid.** By Lemmas 6 and 7, ⋃_{T active} V(G_T) = V(G_full) and ⋃_{T active} E(G_T) = E(G_full). So the union of tile graphs equals G_full; we write G_grid := G_full interchangeably.


**Theorem 9 — N-tile port/prime equivalence.**

Let u, v be two Gaussian primes in V(G_full), each a port prime of some active tile — i.e., each sits in a port of some active tile. Let port_u, port_v be their respective ports (tile-tagged: (T, f, p)).

u ~ v over G_full is equivalent (both ways) to port_u and port_v being in the same connected component of G_ports_grid.

Proof:

(⇐) Given a walk in G_ports_grid from port_u to port_v. Every edge of the walk is one of two kinds:
  - within-tile edge of G_ports_T for some active T — by Lemma 5, any prime in one endpoint-port is connected over G_T ⊆ G_full to any prime in the other.
  - bridge edge at a shared face — by Lemma 4, the two endpoint-ports refer to the same set of primes; any common representative w witnesses w ~ w trivially.

At each bridge choose a common prime. Inside each visited port, connect the chosen primes by a path in its strip component. This also connects u and v to the first and last choices in their own ports. If the walk has no edge, u and v already share a strip component. Concatenating gives u ~ v over G_full.

(⇒) Suppose u ~ v over G_full.

**Trivial case `u = v`.** `port_u` and `port_v` both contain the same prime `u`. If they reside on the same tile (`T_u = T_v`), Corollary of Lemma 5 applied reflexively to `u = u` places them in the same `G_ports_{T_u}`-component — hence the same G_ports_grid-component. If `T_u ≠ T_v`, then `u ∈ halo(T_u) ∩ halo(T_v)`, so by (I0) the pair is face-adjacent or diagonally-adjacent. In the face-adjacent sub-case, `port_u` and `port_v` are joined by:

  (a) a within-`G_ports_{T_u}` walk from `port_u` to the `T_u`-port `(T_u, f^*_u, k)` on `T_u`'s shared face with `T_v` containing `u` — exists by Corollary of Lemma 5 since both ports contain `u`;
  (b) a bridge edge from `(T_u, f^*_u, k)` to `(T_v, f^*_v, k)`, the corresponding port of `T_v` on the shared face containing `u` — by Lemma 4;
  (c) a within-`G_ports_{T_v}` walk from `(T_v, f^*_v, k)` to `port_v` — again by Corollary of Lemma 5.

Any of (a), (c)'s within-tile walks may be trivial (zero hops) if the relevant ports coincide. In the diagonally-adjacent sub-case, the same structure applies with an intermediate active common face-neighbor `R'` supplied by Lemma 8: entry within-tile walk on `T_u`, bridge `T_u → R'`, within-`G_ports_{R'}` walk between `R'`'s two faces shared with `T_u` and `T_v` (both ports containing `u`, again Corollary of Lemma 5), bridge `R' → T_v`, exit within-tile walk on `T_v`. In both sub-cases, `port_u` and `port_v` share a G_ports_grid-component.

We henceforth assume `u ≠ v`, so `n ≥ 1`.

Then there is a path u = x_0, x_1, ..., x_n = v with every edge {x_k, x_{k+1}} ∈ E(G_full). By Lemma 7, every such edge lies in E(G_T) for at least one active T; assign each edge a home tile T_k.

Decompose the path into maximal runs of consecutive edges sharing a home tile. At each run boundary, the boundary vertex x_m lies in V(G_T) ∩ V(G_{T'}) for adjacent home tiles T and T'. Under the snapped grid, halo(T) ∩ halo(T') is non-empty only when T and T' are equal, face-adjacent, or diagonally-adjacent.

We construct a walk in G_ports_grid mirroring the path. For each run with home tile T and endpoints x_a, x_b, the endpoints are face primes of T: internal run boundaries have this property by the cases below; for u or v, either the specified endpoint tile is T, or the endpoint tile-change argument below supplies a shared-face port of T. By Lemma 5, the ports of T containing x_a and x_b lie in the same connected component of G_ports_T ⊆ G_ports_grid, providing a within-G_ports_T walk for the run.

At each run boundary, three sub-cases for the boundary vertex x_m:

  (i) T = T' — not actually a boundary (merge runs).

  (ii) T, T' face-adjacent — x_m lies in the shared strip of width 2C+1 around the shared face of T and T', hence is a face prime of both T and T' on that shared face. By Lemma 4, x_m belongs to corresponding ports (T, f_T, k) and (T', f_{T'}, k) joined by a bridge edge in G_ports_grid. Traverse that bridge edge.

  (iii) T, T' diagonally-adjacent — x_m lies in the (2C+1) × (2C+1) corner square around their shared corner. By Lemma 8 (corner-closure), an active face-neighbor R of both T and T' exists, with halo(R) ⊇ corner square. Hence x_m ∈ V(G_R); moreover, x_m is within perpendicular distance C of two of R's faces — the face R shares with T and the face R shares with T' — so x_m is a face prime of R on both of those faces. x_m therefore belongs to ports of R on two distinct R-faces; by Corollary of Lemma 5, these two R-ports lie in the same connected component of G_ports_R.

  The original path edges adjacent to x_m remain assigned to T and T' respectively; we do not reassign them. Instead, route the transition through R's port structure in three hops:

    - Bridge edge from (T, f_T, k) to (R, f_R, k), where f_T is T's face shared with R and (T, f_T, k), (R, f_R, k) are the corresponding ports containing x_m — exists by Lemma 4 applied to the T–R shared face.
    - Within-G_ports_R walk from (R, f_R, k) to (R, f'_R, k'), where f'_R is R's face shared with T' and (R, f'_R, k') contains x_m — exists by the Corollary above, since both R-ports contain x_m.
    - Bridge edge from (R, f'_R, k') to (T', f_{T'}, k'), the corresponding port of T' on its face shared with R — exists by Lemma 4 applied to the R–T' shared face.

  This handles the diagonal transition without reassigning any original edges.

**Entry and exit hops (at u and v).** The run-based walk constructed above starts at some T_0-port containing u (where T_0 is the first run's home tile) and ends at some T_{n-1}-port containing v. The given port_u sits on T_u, which may differ from T_0; symmetrically port_v sits on T_v ≠ T_{n-1} in general. These tile mismatches are resolved by the same case analysis used at run boundaries, applied at the path endpoints:

  - At u: since u ∈ V(G_{T_u}) and u ∈ V(G_{T_0}), apply the already proved `u=v` tile-change argument to these two copies. If T_u=T_0, choose port_u as the run's initial port. Otherwise first move within G_ports_{T_u} from the specified port_u to its port on the relevant shared face, then cross one face or the active two-face corner route to a T_0-port containing u. The initial within-tile move is necessary: port_u need not itself lie on the face shared with T_0. Prepend this walk.
  - At v: symmetrically append the tile-change walk from the terminal T_{n-1}-port containing v to the specified port_v, including the final within-G_ports_{T_v} move when required.

Concatenating the entry hop, all run within-tile walks and boundary transitions (case (ii) single bridges or case (iii) three-hop routes), and the exit hop yields a walk in G_ports_grid from port_u to port_v. Hence port_u and port_v are in the same connected component of G_ports_grid. ∎


### Boundary port sets

**Inner boundary prime set.** I := geo_I (defined in §Tower tiling above). **Outer boundary prime set.** O := geo_O.

Under the annulus thickness assumption, I ∩ O = ∅.

The moat verdict asks whether I !~ O in G_full. The tile-based pipeline answers this via a port-graph disjointness check; this section formalizes the port-graph labeling and its soundness/completeness.

---

**Extended TileOp with group flags.** For each active tile T, augment the TileOp produced by the Tile Operator Creation Process with two boolean lookup tables indexed by G_tile UF-label:

    inner_flag_T(g) := ∃ w ∈ V(G_tile) with ufs_local(w; G_tile) = g and w ∈ geo_I,
    outer_flag_T(g) := ∃ w ∈ V(G_tile) with ufs_local(w; G_tile) = g and w ∈ geo_O.

The extended TileOp:

    TileOp_T = { face_I_groups, face_O_groups, face_L_groups, face_R_groups, inner_flags, outer_flags }.

**Computation.** Examine every prime w in the tile halo. For `R_inner ≥ √K` and representable intermediates, use the following integer tests on these annular primes.

    w ∈ geo_I  ⟺  (‖w‖² − R_inner² − K)² ≤ 4 · R_inner² · K,
    w ∈ geo_O  ⟺  (R_outer² − ‖w‖² + K)² ≤ 4 · R_outer² · K.

Set the corresponding flag on `ufs_local(w; G_tile)` for every successful test. This takes constant work per prime at fixed precision. No lattice-witness search or communication between tiles is needed.

**Inner port set.** I_ports := { (T, f, p) : T active, inner_flag_T(face_f_groups[p]) = true }.

**Outer port set.** O_ports := { (T, f, p) : T active, outer_flag_T(face_f_groups[p]) = true }.

A port sits in I_ports iff the G_tile UF component labeled by its group label contains at least one prime of geo_I. This definition does **not** depend on whether the port's face is inner-exposed — geo_I primes deep in a tile's interior are represented through whichever port belongs to their UF component. Symmetric for O_ports.

This is the structural fix for the geometric-vs-tile mismatch: inclusion in I_ports is governed by UF-component membership, not by face-exposure heuristics. Every geo_I prime whose G_full component can leave its host tile contributes a port to I_ports via the Exit lemma below; geo_I primes in isolated-interior components cannot reach geo_O regardless and legitimately do not appear in I_ports.

---

**Lemma 10 — Exit lemma.**

Let u ∈ V(G_T) for some active tile T. If the connected component of G_full containing u contains any vertex outside V(G_T), then this component contains a face prime w of T with w in the same G_T UF group as u.

Proof: let v be a vertex of the component with v ∉ V(G_T), and fix a path u = x_0, x_1, ..., x_n = v in G_full. Let m be the **smallest** index in {0, ..., n−1} with x_{m+1} ∉ V(G_T) — the first exit of the path from V(G_T). (Well-defined: x_0 = u ∈ V(G_T) and x_n = v ∉ V(G_T), so at least one such index exists.) Then x_m ∈ V(G_T), x_{m+1} ∉ V(G_T), and {x_m, x_{m+1}} ∈ E(G_full) with ‖x_m − x_{m+1}‖² ≤ K, so per-axis offset |Δ| ≤ C (collar sufficiency). Since x_{m+1} lies outside halo(T) and |Δ| ≤ C, x_m must lie within perpendicular distance C of whichever face boundary x_{m+1} crossed — so x_m is a face prime of T.

Moreover, by minimality of m the sub-path x_0, x_1, ..., x_m stays entirely in V(G_T). Every edge {x_k, x_{k+1}} for 0 ≤ k ≤ m−1 has both endpoints in V(G_T), hence lies in E(G_T). So u = x_0 ~ x_m in G_T — they share a G_T UF group. Take w := x_m. ∎


### Moat verdict

**Remark — Theorem 11 as a Process-P lift.** Lemma 1 reduces the moat verdict to label-disjointness: `geo_I !~ geo_O over G_full ⟺ ufs_global(geo_I) ∩ ufs_global(geo_O) = ∅`. Theorem 9 lifts G_full connectivity of face primes to G_ports_grid connectivity of their ports. The inner_flag/outer_flag machinery extends each port's G_tile UF group with membership verdicts for geo_I and geo_O. Theorem 11 below chains these three ingredients — Lemma 1 framing, Theorem 9 lift, Lemma 10 for interior-prime cases — into a single soundness/completeness statement for the tile-operator pipeline.

**Theorem 11 — Moat verdict.**

The following are equivalent:

1) geo_I !~ geo_O over G_full — no prime of geo_I is connected in G_full to any prime of geo_O.

2) No connected component of G_ports_grid contains both an I_ports vertex and an O_ports vertex.

These are two formulations of a **negative annular crossing test**. The origin consequence follows after folding and the barrier argument.

Proof. By Lemma 1, (1) is equivalent to `ufs_global(geo_I) ∩ ufs_global(geo_O) = ∅`. We prove (1) ⟺ (2) via contrapositive: a common G_full component label in `ufs_global(geo_I) ∩ ufs_global(geo_O)` exists iff a G_ports_grid component contains both an I_ports vertex and an O_ports vertex.

**(⇐)** Suppose a G_ports_grid component contains `(T_I, f_I, p_I) ∈ I_ports` and `(T_O, f_O, p_O) ∈ O_ports`. Since `(T_I, f_I, p_I) ∈ I_ports`, `inner_flag_{T_I}(face_{f_I}_groups_{T_I}[p_I]) = true`, so some `u ∈ geo_I` satisfies `ufs_local(u; G_{T_I}) = face_{f_I}_groups_{T_I}[p_I]`. For any face prime `w_I` in port `(T_I, f_I, p_I)`, step 3 of the Tile Operator Creation Process gives `ufs_local(w_I; G_{T_I}) = face_{f_I}_groups_{T_I}[p_I]`, so `u ~ w_I` over `G_{T_I} ⊆ G_full`. Symmetrically, some `u' ∈ geo_O` and face prime `w_O` in port `(T_O, f_O, p_O)` satisfy `u' ~ w_O` over `G_{T_O} ⊆ G_full`. By Theorem 9, `w_I ~ w_O` over G_full. Chaining: `u ~ w_I ~ w_O ~ u'` over G_full, so `ufs_global(u) = ufs_global(u')` — a common label in `ufs_global(geo_I) ∩ ufs_global(geo_O)`.

**(⇒)** Suppose `ℓ ∈ ufs_global(geo_I) ∩ ufs_global(geo_O)`. Let D be the G_full component with label ℓ; D contains some `u ∈ geo_I` and some `u' ∈ geo_O`. By Lemma 6, u lies in the proper region of some active tile; choose any such tile `T_u`. Since `u ∈ V(G_full) ∩ proper(T_u) ⊆ V(G_full) ∩ halo(T_u) = V(G_{T_u})`, the label `g_u := ufs_local(u; G_{T_u})` is defined. Since `u ∈ geo_I`, `inner_flag_{T_u}(g_u) = true`.

**Case A.** Some port on `T_u` carries face_f_groups value `g_u`. Let `port_I := (T_u, f_I, p_I)` be any such port; `port_I ∈ I_ports`. Apply the symmetric analysis at u' with host tile `T_{u'}` (chosen via Lemma 6) and group `g_{u'} := ufs_local(u'; G_{T_{u'}})`.

* **A.1:** some port on `T_{u'}` carries value `g_{u'}`. Let `port_O` be any such port; `port_O ∈ O_ports`. Pick face primes `w_I ∈ port_I` and `w_O ∈ port_O`. By step 3, `w_I` is in `u`'s `G_{T_u}` UF group and `w_O` is in `u'`'s `G_{T_{u'}}` UF group, so `u ~ w_I` over `G_{T_u} ⊆ G_full` and `u' ~ w_O` over `G_{T_{u'}} ⊆ G_full`. Hence `w_I, w_O ∈ D`. By Theorem 9, `port_I` and `port_O` lie in the same G_ports_grid component.

* **A.2:** no port on `T_{u'}` carries value `g_{u'}` — the G_{T_{u'}} UF component containing u' has no face primes. By Lemma 10 (contrapositive) applied at u' in `T_{u'}`: if D extended outside `V(G_{T_{u'}})`, D would contain a face prime of `T_{u'}` in `u'`'s `G_{T_{u'}}` UF group, contradicting the no-face-primes assumption. Hence `D ⊆ V(G_{T_{u'}})`, so `u ∈ V(G_{T_{u'}})` and `u ~ u'` over `G_{T_{u'}}` (every edge of the G_full path stays in `E(G_{T_{u'}})`). Thus u and u' share the G_{T_{u'}} UF group `g_{u'}`, whose G_{T_{u'}} component has no face primes — so all its members lie in `T_{u'}`'s proper-region interior, giving `‖u − u'‖ ≤ S√2`. But `u ∈ geo_I` (canonical norm form) gives `‖u‖ ≤ R_inner + √K` directly; symmetrically `u' ∈ geo_O` gives `‖u'‖ ≥ R_outer − √K`. Hence `‖u − u'‖ ≥ ‖u'‖ − ‖u‖ ≥ R_outer − R_inner − 2√K > S√2` by the annulus thickness assumption — contradicting `‖u − u'‖ ≤ S√2`. Sub-case A.2 is impossible.

**Case B.** No port on `T_u` carries value `g_u`. The argument of A.2 with roles swapped: Lemma 10 forces `D ⊆ V(G_{T_u})`; `u ~ u'` over `G_{T_u}` in group `g_u`, which has no face primes; all members in `T_u`'s proper interior; `‖u − u'‖ ≤ S√2`; contradiction via the same radial-collar norm gap. Case B is impossible.

In every viable case, we have `port_I ∈ I_ports` and `port_O ∈ O_ports` in the same G_ports_grid component. ∎

**From the port graph to the host.** The host contracts all ports with the same pair (tile, halo label) to one node. Those ports form a clique and have identical flags. Contracting the clique preserves connectivity, and a walk in the contracted graph can be expanded within each clique. Distinct tiles may use the same label for unrelated groups. The host joins their nodes only through matching ports.

The report also retains marked groups with no port. They supply no node in the ordinary crossing test. By Lemma 10 and the diameter argument in Theorem 11, a portless group is a whole component confined to the proper square and cannot cross the annulus. It can matter to a [count](source32.md).

**Column scan.** Keep the partition of the last column's right-face ports by connectivity in the entire processed graph, including classes carrying no flag. Every bridge to the next column uses one of these ports. Each class retains the OR of both flags over its component. Record any component with both flags before retiring it, and preserve that positive answer. [§4.6](../paper/editions/04-correctness.md) proves the invariant and the precise region covered after each column. A valid positive prefix suffices. The program requires every column for a negative. An overflow invalidates this interpretation even if it sets the crossing bit.

### Cross-octant symmetry closure (full-annulus extension)

Theorem 11's verdict is stated on the octant R, using the boundary sets geo_I and geo_O defined in §Tower tiling. The pipeline's actual target is the **full annulus**

    A := { (x, y) ∈ Z² : R_inner² ≤ x² + y² ≤ R_outer² }.

Extend the boundary definitions to A:

    I_A := { p ∈ V(G_full|_A) : ‖p‖² ≤ (R_inner + √K)² },    (full-annulus geo_I, norm form)
    O_A := { p ∈ V(G_full|_A) : ‖p‖² ≥ (R_outer − √K)² },    (full-annulus geo_O, norm form)
    I_R := I_A ∩ R = geo_I,    O_R := O_A ∩ R = geo_O.

(The R-restricted versions I_R, O_R coincide with the canonical norm-form geo_I, geo_O of §Tower tiling by construction. Witness-form counterparts `I_A_w`, `O_A_w` — defined by `∃ q ∈ Z² with ‖q‖² < R_inner²` / `‖q‖² > R_outer²` and `‖p − q‖² ≤ K` — are contained in `I_A` / `O_A` by triangle inequality. The BZ check does not establish the reverse inclusions.)

We show that the octant verdict (I_R !~ O_R over G_full|_R) is equivalent to the full-annulus verdict (I_A !~ O_A over G_full|_A) via the D_4 symmetry of the Gaussian-prime structure. This relates the clipped-octant crossing question to the full annulus and extends Theorem 11 to A; it does not change the report graph or add matches at exposed faces.

---

**D_4 symmetry of Gaussian primes.** The dihedral group D_4 of order 8 — generated by 90° rotation ρ and diagonal reflection σ_diag — acts on Z² by isometries. For g ∈ D_4:

1) g preserves the norm: ‖g(p)‖ = ‖p‖.
2) g preserves Gaussian-prime status: p is a Gaussian prime iff g(p) is. The 4 rotations correspond to unit multiplication (×1, ×i, ×−1, ×−i) in Z[i]; the 4 reflections correspond to complex conjugation composed with rotations. Both preserve the norm-prime / associate-of-p classification of §Definitions.
3) g preserves edges of G_full|_A: ‖g(p) − g(q)‖ = ‖p − q‖, so {p, q} ∈ E(G_full|_A) iff {g(p), g(q)} ∈ E(G_full|_A).

Hence G_full|_A is D_4-equivariant: for any vertices u, v of G_full|_A and g ∈ D_4, u ~ v over G_full|_A iff g(u) ~ g(v) over G_full|_A.

**Octant covering.** A = ⋃_{g ∈ D_4} g(R). The 8 octants meet pairwise only on reflection axes. In particular:
- R and σ_diag(R) share the line y = x.
- R and σ_y(R) share the line x = 0 (where σ_y(x, y) := (−x, y)).

I_A and O_A are D_4-invariant: g(I_A) = I_A and g(O_A) = O_A for all g ∈ D_4. Reason: D₄ preserves norms (‖g(p)‖ = ‖p‖ for all g ∈ D₄), so the norm-form membership conditions `‖p‖² ≤ (R_inner + √K)²` and `‖p‖² ≥ (R_outer − √K)²` are invariant under D₄. The witness-form counterparts `I_A_w`, `O_A_w` are D₄-invariant by the same isometry argument: if q witnesses p ∈ I_A_w, then g(q) witnesses g(p) ∈ I_A_w, since D₄ preserves both ‖q‖ and ‖p − q‖. These invariance statements do not imply equality between the two definitions.

---

**Adjacent Octants Lemma.** Assume R_inner > √(2K). For any edge {u, v} ∈ E(G_full|_A) with u ∈ R: v ∈ R ∪ σ_diag(R) ∪ σ_y(R). Equivalently, every single edge from R reaches at most into R's two axis-adjacent octants.

Proof: u ∈ R has polar angle θ_u ∈ [π/4, π/2]. ‖u − v‖ ≤ √K, so the angular displacement to v satisfies

    |θ_v − θ_u| ≤ arcsin(√K / ‖u‖) ≤ arcsin(√K / R_inner) < π/4

since R_inner > √(2K) gives √K / R_inner < 1/√2 = sin(π/4). Hence θ_v ∈ (θ_u − π/4, θ_u + π/4) ⊂ (0, 3π/4), which is exactly covered by the three octants R (θ ∈ [π/4, π/2]), σ_diag(R) (θ ∈ [0, π/4]), and σ_y(R) (θ ∈ [π/2, 3π/4]). ∎

The large scans at K=36 and K=40 and the count at K=32 all satisfy this additional restriction.

---

**Monotone Reflection Lemma.** Let σ ∈ {σ_diag, σ_y}. For any u ∈ R and v ∈ σ(R):
    ‖u − σ(v)‖² ≤ ‖u − v‖².

(Reflecting v back into R does not increase its distance to u.)

Proof: direct coordinate computation.

Case σ = σ_diag, σ_diag(x, y) = (y, x). u = (a, b) with b ≥ a ≥ 0 (u ∈ R); v = (c, d) with c ≥ d ≥ 0 (v ∈ σ_diag(R)); σ_diag(v) = (d, c) ∈ R.

    ‖u − v‖² − ‖u − σ_diag(v)‖² = [(a − c)² + (b − d)²] − [(a − d)² + (b − c)²]
                                   = 2(b − a)(c − d)
                                   ≥ 0,
since b − a ≥ 0 and c − d ≥ 0.

Case σ = σ_y, σ_y(x, y) = (−x, y). u = (a, b) ∈ R (a ≥ 0); v = (c, d) ∈ σ_y(R) (c ≤ 0); σ_y(v) = (−c, d) ∈ R.

    ‖u − v‖² − ‖u − σ_y(v)‖² = (a − c)² − (a + c)² = −4ac ≥ 0,
since a ≥ 0 and c ≤ 0. ∎

---

**Theorem 12 — Reflection closure.** Assume R_inner > √(2K). Then
    I_R !~ O_R over G_full|_R    iff    I_A !~ O_A over G_full|_A.

Proof:

(⇐ contrapositive: I_R ~ O_R over G_full|_R implies I_A ~ O_A over G_full|_A.) R ⊂ A, so any path in G_full|_R is a path in G_full|_A. I_R ⊆ I_A and O_R ⊆ O_A, so a path from I_R to O_R within R witnesses I_A ~ O_A over G_full|_A.

(⇒ contrapositive: I_A ~ O_A over G_full|_A implies I_R ~ O_R over G_full|_R.) Let p = (y_0, y_1, ..., y_n) be a path in G_full|_A with y_0 ∈ I_A and y_n ∈ O_A. We first construct a folded sequence x = (x_0, x_1, ..., x_n) in G_full|_R with x_0 ∈ I_R and x_n ∈ O_R.

*Base case.* I_A is D_4-invariant and A = ⋃_g g(R), so there exists g_0 ∈ D_4 with g_0⁻¹(y_0) ∈ I_A ∩ R = I_R. (If y_0 is axis-fixed, multiple g_0's work; fix any.) Set x_0 := g_0⁻¹(y_0) ∈ I_R.

*Inductive step.* Suppose x_{k−1} := g_{k−1}⁻¹(y_{k−1}) ∈ R has been constructed. Apply g_{k−1}⁻¹ to the edge {y_{k−1}, y_k}: both endpoints of the edge g_{k−1}⁻¹({y_{k−1}, y_k}) = {x_{k−1}, g_{k−1}⁻¹(y_k)} lie within distance √K in G_full|_A (D_4 preserves distance). By the Adjacent Octants Lemma applied to x_{k−1} ∈ R and g_{k−1}⁻¹(y_k):

    g_{k−1}⁻¹(y_k) ∈ R ∪ σ_diag(R) ∪ σ_y(R).

Choose g_k according to which region contains g_{k−1}⁻¹(y_k):
- If g_{k−1}⁻¹(y_k) ∈ R: set g_k := g_{k−1}, so x_k = g_{k−1}⁻¹(y_k) ∈ R.
- If g_{k−1}⁻¹(y_k) ∈ σ_diag(R): set g_k := g_{k−1} ∘ σ_diag, so x_k = σ_diag(g_{k−1}⁻¹(y_k)) ∈ R.
- If g_{k−1}⁻¹(y_k) ∈ σ_y(R): set g_k := g_{k−1} ∘ σ_y, so x_k = σ_y(g_{k−1}⁻¹(y_k)) ∈ R.

(Ambiguous cases on axes: pick any valid g_k deterministically.)

*Distance bound on the folded edge.* Let u := x_{k−1} ∈ R and v := g_{k−1}⁻¹(y_k); ‖u − v‖ = ‖y_{k−1} − y_k‖ ≤ √K.
- Case 1 (v ∈ R): x_k = v, so ‖x_k − x_{k−1}‖ = ‖v − u‖ ≤ √K.
- Case 2 (v ∈ σ_diag(R)): x_k = σ_diag(v). By the Monotone Reflection Lemma, ‖u − σ_diag(v)‖² ≤ ‖u − v‖² ≤ K.
- Case 3 (v ∈ σ_y(R)): analogous with σ_y.

In every case the images are either equal or joined by an edge of G_full|_R. Distinct original primes may fold to the same prime. A zero-length pair is not an edge.

*Endpoint.* x_n = g_n⁻¹(y_n) with y_n ∈ O_A, and O_A is D_4-invariant, so x_n ∈ O_A ∩ R = O_R.

Delete consecutive repeated vertices from (x_0,...,x_n). The result is a walk in G_full|_R with the same collar endpoints. Remove cycles if a simple path is desired. Thus I_R ~ O_R. ∎

**Direct folding without the adjacent-octant restriction.** [Lemma 12](../paper/editions/04-correctness.md) proves that F(a,b)=(min(|a|,|b|),max(|a|,|b|)) cannot increase distances. Absolute values contract coordinate differences, and sorting two nonnegative pairs minimises squared pairing distance. F preserves norms and primality. Deleting consecutive repetitions therefore proves the same crossing equivalence without the older radius restriction. The numerical requirements on an implementation still apply.

---

**Corollary — Full-annulus crossing verdict.** Under the stated grid and width conditions, direct folding extends Theorem 11 to the full annulus.

    I_R !~ O_R over G_full|_R    iff    I_A !~ O_A over G_full|_A.

Folding requires no additional links at the axis or diagonal. Exposed-face ports keep their halo-group connections and marks. They have no match to a tile across that face.

The diagonal meets the outer circle at `x = y = R_outer/√2`. The integer sections prove I4 at this tip independently of the folding argument. All active tip tiles remain in the implemented grid.

**Origin bound.** A crossing can exist in a component unreachable from zero. In the other direction suppose I_A !~ O_A, with R_inner > 0 and W > 2√K. If a walk from zero reached radius at least B = R_outer − √K, stop at the first such vertex. Its predecessor had radius below B, so this landing has radius strictly below R_outer and belongs to O_A. Find the last preceding vertex strictly inside R_inner. The next landing has radius in [R_inner, R_inner + √K), hence belongs to I_A. The intervening prime path stays in A, contradicting the negative.

Thus every reachable point satisfies **‖p‖ < R_outer − √K**. This proves finiteness of the origin component for this jump bound. See [Lemma 13 and Theorem 14](../paper/editions/04-correctness.md) and [Barrier.lean](../formal/TileOp/Barrier.lean). A recorded negative requires evidence for the execution assumptions above. [§5](../paper/editions/05-campaign-methodology.md) describes those checks.
