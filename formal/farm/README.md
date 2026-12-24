# Two reports, one shared face

Take the two neighbouring tiles $T$ and $U$ of §§3.2.3 and A.5. Port numbers start at 1. Byte offsets start at 0.

| Port on the shared face | 5 | 6 | 7 |
|---|---:|---:|---:|
| $T$, offsets 67–69 | **5** | **5** | 23 |
| $U$, offsets 48–50 | 22 | **19** | **19** |

The two fives connect ports 5 and 6 inside $T$'s halo. The two nineteens connect 6 and 7 inside $U$'s. What makes 6 the same port on both lists?

In [Farm.lean](Farm.lean), `matching` proves equality of the prime sets at every one of the sixteen positions. At port 6, `six` gives the same representative $(20{,}000{,}001,70{,}207{,}030)$, indexed 542 and 540 in the two lists of primes. The paths through this port must leave the common strip, as `via_six` shows. Finally `combined` proves that neither halo alone connects the representatives of ports 5 and 7. Their union does.

## Could we have done it in nineteen jumps?

[Follow the walk in §F.4](../../paper/evidence/bridge/) from the representative of port 5 to that of port 7. In [Bridge.lean](Bridge.lean), `picture` follows all twenty jumps of the drawing. The three jumps inside port 6 are the fewest possible between their endpoints (`three`). `shortcut` proves nineteen optimal for the whole walk. Why can we save one? The prime which we used to enter port 6 can itself be skipped.

`with_name` shows that insisting on a visit to the representative of port 6 takes thirteen jumps to get there and eight more to finish. `penalty` gives the lower bound for any walk split at such a visit. All lower bounds allow jumps of up to six on the entire Gaussian prime graph, even outside both halos.

For the two longer searches we allow nine jumps apiece from the two ends. The third search takes just three jumps from the middle representative. The lists `ballA`, `ballB` and `ballC` enclose these searches. The lemma `next_point` accounts for possible destinations in the full plane using the verified prime tables of the two halos. Only a point with jumps to spare needs a six-unit margin. `meet` gives the common landing that any sufficiently short walk would require.

## Five bytes for sixteen names

For the experiment in §E.5 only the sixteen shared ports may receive new connections. Neither report carries any marks. On each side we can therefore reserve 0 and 1 for the terminals and name the unmarked groups in the order of their first appearances.

Read `7F B9 ED 1D 23` for $T$ and `8B 20 BD DC 05` for $U$, most significant byte first. The theorem `five_bytes` compares each decoded partition with the original one on all 18 names, including the two terminals. The theorem `all_joins` gives agreement for any added graph on these names. What would happen if we numbered each face independently? [Try the three-row example](../../paper/evidence/messages/) in §E.5.

## Replay

From the repository root, with Lean 4.22.0 and Python 3.10 or later, run

```sh
python3 -B formal/farm/replay.py
```

To keep the generated Lean modules, add `--out` followed by a new directory. Add `--sources` too for generation alone, without checking any proofs. The full command uses the [same clean build and axiom audit](../README.md) as the main library.

The input consists of the [two captures](../../paper/evidence/release/measurements/) from the RTX 4090 and A100. The tiles are named `T` and `right` in those files. [table.py](table.py) checks both file digests, device names, geometry, bitmap and agreement of the production, diagnostic and CPU reports. [replay.py](replay.py) reads the literal bytes back from the generated Lean sources and compares them with the captures.

| Quantity | $T$ | $U$ |
|---|---:|---:|
| Lattice sites in the halo | 72,361 | 72,361 |
| Gaussian primes | 2,506 | 2,540 |
| Undirected jumps | 4,850 | 4,987 |
| Connected components | 120 | 87 |
| Ports in bottom, top, left, right order | 22, 21, 16, 16 | 25, 15, 16, 10 |
| Occupied slots | 75 | 66 |
| Distinct labels in the report | 53 | 40 |

## Proof

Each template produces one module per tile. Their Lean namespaces are `TileOp.Farm` and `TileOp.East`.

1. [Sites](FarmSites.in) checks every listed prime and every omission. [sites.py](sites.py) proposes Lucas certificates for the norms of the listed sites and proper divisors of the remaining norms. Try `first_dot` and `gap` in [Farm.lean](Farm.lean).
2. [Roots](FarmRoots.in) checks the connection to each local root and excludes jumps between distinct components. A jump of length at most six cannot skip a whole block of six rows or columns.
3. [Ports](FarmPorts.in) checks the components using only the sites in each strip. For an example where two bottom representatives agree in one coordinate, see `tie` in [Farm.lean](Farm.lean).
4. [Packet](FarmPacket.in), [Decode](FarmDecode.in) and [report](FarmLetter.in) check the labels, face positions, marks, status and padding. The theorem `letter` in each namespace ties the literal 256 bytes to the computed fields. Both halos are clear of both collars. For reports with nonzero marks see [Letters](../TileOp/Letters.lean).

The proof concerns the bytes supplied to Lean. The connection to the hardware relies on the captures. Checking two tiles cannot establish correct execution elsewhere in the grid.
