import TileOp

/-!
# Read the proof with Lean

From formal/, run

    python3 -B check.py --statements

For an editor session, build the library first with lake build.
Each #check prints the statement of a declaration. The two short
proofs at the end are exercises in using the library.
-/

open TileOp

-- Which mathematical question did we ask? Start with the five hypotheses
-- on K, r, R and S (§4.2). Theorem 14 compares the scan with a full-annulus crossing.
#print TileOp.Annulus
#print Annulus.crossing
#print Annulus.Reports
#check Annulus.ideal
#check Annulus.exact_verdict
#print axioms Annulus.exact_verdict

-- Which sites are primes? Which connections stay inside one strip?
-- Which strip components become connected inside the whole halo (§4.3)?
#check GaussianInt.gprime_iff_prime
#check Sieve.tile_iff
#check Local.Bitmap.scan_pass
#check Local.Bitmap.strip_pass
#check Local.strip_label
#check Local.halo_label
#check Survey.face_lists_eq
#check Survey.ordinal_bridge_iff

-- Is every row, diagonal neighbour and jump accounted for (§4.4)?
#check Grid.section_iff
#check Grid.active_interval
#check Grid.exact_enumeration
#check Grid.corner_transfer
#check Grid.tile_coverage
#check Grid.edge_coverage
#check Grid.halo_overlap

-- Which direction of the equivalence in Proposition 9 gives a negative answer (§4.5)?
#check Survey.port_prime_iff
#check Radial.inner_iff_test
#check Radial.outer_iff_test
#check Survey.exit_port
#check Survey.portless_component
#check Survey.portless_no_crossing
#check Annulus.host_iff

-- Lemma 10 applies to every prefix (§4.6). For n > 0, how far do
-- the processed halos reach beyond the common face at x = nS?
#check Frontier.invariant
#check Frontier.batching
#check Handover.once

-- Suppose column 3 arrives before column 2 (§7.2).
-- When can the host decide the crossing? How many reports must it buffer?
#check Delivery.gap
#check Delivery.packets
#check Delivery.capacity
#check Delivery.grid
#check Delivery.four_columns
#check Delivery.piles
#check Delivery.delayed
#check Delivery.sixteen
#check Delivery.tight
#print axioms Delivery.packets

-- Can we infer the shortest crossing length from the reports (§7.4)?
-- Remove the single site (19,46) from the example with radii 46 and 58.
#check Annulus.Pin.sites_iff
#check Annulus.Pin.five
#check Annulus.Pin.six
#check Annulus.Pin.minimum
#check Annulus.Pin.same
#check Annulus.Pin.jobs
#check Annulus.Pin.no_distance
#print axioms Annulus.Pin.no_distance

-- Which differences can an arbitrary undirected continuation detect (§E.5)?
-- The future is allowed to touch either terminal or any named contact.
#check Interface.terminals
#check Interface.project
#check Interface.observations
#print axioms Interface.observations
#check Interface.TwoContacts.enough
#check Interface.TwoContacts.necessary
#check Interface.TwoContacts.bits
#print axioms Interface.TwoContacts.bits

-- How many messages when there are n named contacts? What can we do
-- with sixteen? Try the two facing lists in §3.2.3.
#print Interface.Messages.Protocol
#check Interface.Messages.partitions
#check Interface.Messages.sharp
#check Interface.Messages.fixed_width
#check Interface.Messages.five_bytes
#check Interface.Messages.read_rank
#check Interface.Messages.write_back
#check Interface.Messages.pair
#print axioms Interface.Messages.sharp
#print axioms Interface.Messages.read_rank

-- Now include all four lists of one tile and make the lengths part
-- of the question. The upper bound 193 here is exclusive.
#print Interface.Messages.FourLists.Allowed
#check Interface.Messages.FourLists.all_sizes
#check Interface.Messages.FourLists.exact_size
#check Interface.Messages.FourLists.capacity
#check Interface.Messages.FourLists.bytes
#check Interface.Messages.bounded_partitions
#check Interface.Messages.FourLists.enough_full
#check Interface.Messages.FourLists.limit_128
#print axioms Interface.Messages.FourLists.limit_128
#print axioms Interface.Messages.FourLists.capacity

-- Can we number each face separately? At radii 45 and 57 the
-- endpoints of any crossing cannot both be in two consecutive rows.
#check ThreeRows.endpoints
#check ThreeRows.no_pair
#check ThreeRows.split_fails
#check ThreeRows.three
#check ThreeRows.neutral
#print axioms ThreeRows.split_fails

-- Use the actual port graph with its whole-group marks.
#print ThreeRows.Faces.edge
#check ThreeRows.Faces.all_letters
#check ThreeRows.Faces.detour
#check ThreeRows.Faces.lost
#check ThreeRows.Faces.restore
#print axioms ThreeRows.Faces.lost
#print axioms ThreeRows.Faces.detour

#check Annulus.positive
#check Annulus.scan_corridor_iff
#check Annulus.exact_prefix

-- Why is one octant enough? Where does strict inequality enter (§4.7)?
#check Radial.fold_nonexpansive
#check Radial.gaussian_crosses_iff_octant
#check Radial.strict_barrier_from
#check Radial.strict_barrier
#check Annulus.FixedWidth.separate_crossings
#check Annulus.barrier
#check Annulus.finite
#print axioms Annulus.barrier
#check Radial.origin_iff_seed
#check Radial.origin_zero_of_small_jump
#check Radial.origin_iff_octant_seed

-- Are we counting jobs, classes or entries on the right face (§4.8)?
#check Grid.height_le
#check Grid.height_sharp
#check Grid.calibration_height_iff
#check Annulus.scan_live_bound
#check Annulus.rightEntries_bound
#check Annulus.rightEntries_spaced_scaled

-- The program has returned a bit. Which obligations remain (§4.9)?
#print Annulus.Reported
#check Annulus.reported_of_packets
#check Annulus.reported_positive
#check Annulus.reported_complete
#print Sieve.Supported
#print Local.Encoding.capacities
#check Annulus.word_complete
#print axioms Annulus.word_complete

-- What can a negative establish if the test retains extra sites?
#print Annulus.ArithmeticDomain
#check Sieve.sharp_inner_radius
#check Sieve.campaign_radius_iff
#check CudaRow.tile_survivor_iff
#print CudaMontgomery.Input
#check CudaMontgomery.Input.masks
#check CudaMontgomery.Input.barrier
#check Overgraph.negative
#check Overgraph.lower36
#check Overgraph.selected40

-- When can we test each cut independently? See the computation in §D.4.
#check Separate.of_labels
#check Separate.below_iff
#check Separate.two_cuts

-- For K = 32, separate the geometry, population, local accounting
-- and measured output. Inspect every hypothesis of the last result.
#check ReportCount.jobs
#check ReportCount.traffic
#check Replay32.omitted_disk
#check Source32.Fence.prime
#check Source32.Fence.jobs
#check Source32.Fence.four
#check Source32.Fence.one
#check Source32.Fence.two_strips
#check Source32.Fence.no_owner
#check Source32.Fence.bytes
#check Source32.collar_count
#check Source32.prefix_reached
#check Source32.Census.owner_unique
#print Streaming.ReportsOK
#print Streaming.Table
#print Streaming.Valid
#check Streaming.point_once
#check Streaming.census
#check Streaming.criterion32
#check Streaming.recorded32
#check Whole32.from_strips
#print axioms Streaming.recorded32

-- §2.6. What rules out a longer reach after we have checked the 33 jumps?
#check Annulus.Four.Certificates.left_panel
#check Annulus.Four.Certificates.twelve
#check Annulus.Four.Certificates.crosses_iff
#check Annulus.Four.Certificates.right_panel

-- Three finite examples. A crossing may exist even when no prime in
-- this annulus is reachable from zero.
#check Annulus.Four.packed_span
#check Annulus.Four.outside
open TileOp.Annulus.FourCut
#check packed_span
#check packed_moat
#check Letters.facing
#check Letters.single_byte
#check Latch.which
#check Latch.latch
#check Recovery.surveys
#check Recovery.two_letters
#check Recovery.seven
#check Recovery.at_least_seven

-- Exercise 1. After three columns the bit is still zero.
-- Can we stop? Try replacing 3 by 4 in the first line.
example : ¬ (narrow.decoded (wire narrow) 3).span ∧
              (narrow.decoded (wire narrow) 4).span := by
  rw [Latch.fourth, Latch.fourth]
  decide

-- Exercise 2. Prove confinement of every point reachable from the
-- origin given a complete negative. Replace a.columns in the first
-- hypothesis by a free n and try again.
open TileOp.Radial in
example (a : Annulus) (no : a.Reported a.columns false) (p : Point)
    (reached : OriginReach GPrime a.K p) :
    ¬ SqrtSumLE ((a.R : Int) ^ 2) (normSq p) a.K := by
  apply a.barrier a.ideal _ reached
  intro bit
  exact Bool.false_ne_true (((a.reported_iff a.ideal a.columns false).mp no).mpr bit)
