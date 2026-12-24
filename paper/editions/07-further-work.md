# 7. Further results and open questions

We developed the Tile Operator to obtain upper bounds on the distance reachable from zero. The same calculation gave us access to the structure of components beyond that distance. How far we can pursue these investigations depends in part on what we retain from each local calculation.

We first consider larger jump limits (§7.1) and the distribution of the work among several machines (§7.2). We then ask what information would allow us to follow the component of zero through successive bands (§7.3), recover a shortest crossing (§7.4) or recognise a component encountered in an earlier scan (§7.5). Finally we consider which features of the Gaussian prime graph made the method economical and where else we might find them (§7.6).

## 7.1. Larger jump limits

Consider two Gaussian primes, $(256,281)$ and $(263,282)$. Their norms are $144\,497$ and $148\,693$. The squared length of the jump between them is $7^2+1^2=50$. Take a tile of side $S=256$ with its right face at $a=256$ and the first prime on that face. At $K=40$ its halo ends at $a=262$. At $K=50$ the new jump is permitted, and we need the extra column at $a=263$.

Increasing $K$ changes two local calculations. The margin $C=\lfloor\sqrt K\rfloor$ grows in steps, enlarging the halo to $(S+1+2C)^2$ lattice positions. The jump-offset table gains possible neighbours. In our example the side of the halo increases from 269 to 271 positions and the number of offsets to earlier sites from 64 to 80.

Some of the new jumps may join groups which used to be separate, so we may finish with fewer ports. Yet a job may exhaust the array holding the primes long before it has a report to send. Doubling the size of the report would give us all the extra space at the wrong stage.

The computations of §6 stop at $K=40$. The geometric argument allows larger jumps. The present proof that the computer evaluates the collar inequalities without an arithmetic overflow assumes $K\le40$ (§4.9). A larger-$K$ configuration therefore needs a fresh assessment of temporary storage, interface occupancy, arithmetic bounds and kernel indexing.

Smaller tiles reduce each job's working set but increase the number of jobs and the work repeated in overlapping halos. The tile side must exceed twice the margin, and its diagonal must be shorter than the gap between the collars (§4.2). Within these limits we should compare tile sizes on the same annuli, measure the use of each array, check the results independently and include the cost of retries.

## 7.2. Dividing the work among more machines

In §6.3 we put the two frontiers side by side at the end of two independent scans. Now divide the grid into *three* parts. What must the middle machine send us?

There are contacts on both sides. A group may join one side to the other, or join two contacts on the same side. One sufficient report gives the partition of the combined list, the marks and a record of any crossing already found. Sending a separate partition for each side would lose the very connections for which we wanted the middle part (§E.5).

We could repeat this operation. To combine two adjacent parts, make the matches at their common boundary, unite the groups and keep the resulting partition on the outside, with the marks and the crossing bit. The argument of §4.6 suggests a way of organising a whole tree of such joins. For a census we must also transfer weights and account exactly once for every group that can no longer meet another. It remains to compare such a tree with a single ordered scan, including the cost of transferring the intermediate results.

There is a simpler arrangement. Let several machines compute individual batches of tiles and send the reports to one host. The host can restore the order before joining them. How much space would it need while it waits?

After processing a column we retain the connections along its right edge, their collar marks and a record of any crossing found so far. The connections and marks form the live frontier. We also need space for the reports which arrive too early. If the first column arrives last we may have to store every report before we can use one.

We tried three orders of delivery on the annulus of radii 35 and 47, with $K=4$ and $S=5$ (Figure 64). Its seven columns, numbered from zero, contain $4,4,4,4,5,4,3$ tiles. Four CPU threads compute the tiles of one column at a time. On delivery of a complete column we count the waiting reports, including those just received. We then process as many consecutive columns as we can, starting with the first one still required.

![The same 28 tile reports delivered in three orders. Each bar gives the number of reports waiting just after a delivery. The underlined delivery first permits the host to finish processing column 3 and establish a crossing. We continue to the end in all three experiments.](../figures/delivery.svg){width=100%}

The scan first detects a crossing in column 3. In the middle experiment, columns 1 and 0 arrive first. We can now process both. Column 3 arrives next. It contains all the reports needed to establish a crossing, but we cannot process it until column 2 arrives.

With the columns in order we had at most 5 reports waiting. Reversing successive pairs raised this number to 9. Reversing the whole order raised it to 28. The largest number of classes on the frontier was five in every case.

We need room for only 16 reports to delay the answer until the last delivery. Deliver $0,1,2,4,5,6,3$. Just before processing column 3 the host holds $4+5+4+3=16$ reports. Fewer will not do. We must withhold one of the first four columns until the end. When it arrives, columns 3 through 6 must all still be processed.

We can bound the number of waiting reports by limiting how far ahead of the scan we work. Let $j$ be the first unprocessed column. Admit only columns $j$ through $j+q-1$ for a fixed $q\ge1$, each at most once. As $j$ advances, any columns still waiting remain in the new interval. If no column contains more than $H$ tiles, at most $qH$ reports can be waiting. A slow job may leave processors idle.

For example, the tallest column in the $K=40$ scan of width $262\,144$ has $1\,450$ tiles, one below the general bound in §4.8. Four columns therefore require at most $4\cdot1\,450\cdot256=1\,484\,800$ bytes for the reports alone. In `Delivery.lean`, `capacity` and `four_columns` prove these storage bounds.

The width of this window has no bearing on correctness. Under the geometric hypotheses of §4.2 and $K\le R_{\mathrm{in}}^2$, `packets` proves that any permutation of the complete columns gives the correct crossing answer once we restore their order. This requires correct, accepted reports at every address.

To measure a speedup we should time the same calculation on one GPU and on several, including transfers, reordering and composition. Complete scans and searches stopped at the first crossing need separate comparisons. For the latter we should also count the reports produced beyond the stopping point. The two independent sweeps of §6.3 show that we can do the calculation in parts. They give us no such controlled comparison.

## 7.3. Continuing across radial bands from the origin

In §6.2.2 we began with the farthest prime someone else had found. Suppose nobody has told us where to look. Can we start at zero and keep adding one more band? Finding a crossing in each of two successive bands need not give us a crossing of their union. The first walk may finish at one end of the common arc and the second start at the other.

For a lower bound on reach from zero we should like to exhibit a single walk. Check every prime on it and every jump, including the first jump from zero. The distance of the last prime gives a lower bound, however much of the plane we have left unexplored. To prove it is a farthest prime we also need a matching upper bound, as in Tinsman’s argument in §2.6.

Suppose the region already processed meets the next band at three contacts $a,b,c$. We have reached only $a$ from zero. We have also found a path from $b$ to $c$ in the processed region. The new band joins $a$ to $b$ and has a route from $c$ to its far side. We can now go from $a$ to $b$, **back into the preceding region** to get to $c$, and out again. Retaining only the contact reached from zero would lose this route.

On the column frontier we kept even the classes which had reached neither collar (§4.6). At a radial cut we likewise need the contacts available to the next computation, their partition according to connections through the processed region, and the marks of the resulting classes. A radial cut requires its own coverage argument. Both bands must identify the same contacts and account for every jump across the cut. When we use ports, we must include the parts of their strips extending beyond the cut.

For a crossing test on the whole annulus the two marks refer throughout to the *original* collars. A cut by itself gives no prime a mark. We must also remember any crossing already found.

For a search from zero, a mark must record a verified connection to zero. Marking every prime in each new inner collar would allow us to start afresh there. A farthest-point search must also keep the maxima of groups that may subsequently be reached. Even with bands of fixed width, the length of the circular interface grows with the radius.

In a [June comparison](https://github.com/buildoak/gaussian-moat-cuda/blob/e2f5d318a51a11adfa8e6daf1058f2865eeedada/tiles-maxxing/lb-source-propagation/docs/lb-static-reach-production-report-20260609.md#L94-L108) we took $K=36$, inner radius $60\,000\,000$ and width $8\,192$. We computed the annulus first in one piece and then in two bands of width $4\,096$. The program visited $6\,125\,167$ tiles the first time and $6\,359\,560$ the second. It reported a crossing in both cases and the same connections at the far boundary. The saved checksums of the two final records agree (`paper/evidence/bands/split.json`). In both calculations we allowed every prime in the original inner collar as a start. The comparison tells us nothing about which of these primes we could reach from zero.

To test continuation from zero we would begin with an exact calculation in a small disk, as we did at $K=32$ in §6.2.1. At each cut we would compare all the retained contacts, their partition and their marks with those from a single computation up to the same cut. In the three-contact example both versions could agree that only $a$ had been reached and still disagree about $b$ and $c$. Finally, we would reconstruct and check a walk from zero, including any excursions back across the cuts.

## 7.4. The shortest crossing

How many jumps do we need to get from one collar to the other? Suppose we saved every tile report. Could we read the answer from them?

With jumps of at most two units we crossed the annulus of radii 46 and 58 in five jumps (§1.5). Let us forbid a single landing in our octant. **The minimum will go up from five jumps to six. Every tile will send exactly the same report as before.**

Take the 79 Gaussian primes in our octant of the annulus. We supply them directly, since the large-radius sieve does not apply here. At $K=4$ and $S=5$ there are 34 tiles. Figure 65 shows the walk of five jumps.
$$
(19,44)\to(19,46)\to(20,47)\to(20,49)\to(20,51)\to(20,53).
$$
Forbid the landing at $(19,46)$. The point is still a Gaussian prime. We have imposed an extra restriction on the walk. To get from $(19,44)$ to $(20,47)$ we can take three jumps in place of the first two.
$$
(19,44)\to(21,44)\to(21,46)\to(20,47).
$$
The last three jumps are unchanged.

![The octant annulus and the two walks. At right the 79 primes are shown on the grid of 34 tiles. The four tiles with heavy outlines have $(19,46)$ in their halos. At left and centre, the shading shows the part common to all four halos. The dashed lines meet at the tile corner $(20,45)$.](../figures/pin.svg){width=100%}

**Allowing for every starting prime.** Run a breadth-first search from *all* the inner-collar primes at once. Give them level zero, give their unnumbered neighbours level one, and continue. The first outer-collar prime occurs at level five in the original graph and level six after the deletion. Since one jump can raise the level by at most one, these are lower bounds as well as the lengths of the displayed walks.

**The information in the reports.** The three neighbours of $(19,46)$ are $(19,44)$, $(21,46)$ and $(20,47)$. All three lie on the detour. The forbidden prime lies one unit to the left of $a=20$ and one above $b=45$. With a margin of two units, every halo and every face strip containing the prime also contains the entire detour. A local group is a component in the halo and a port is a component in a strip. In either case we can replace a visit to the forbidden prime by a path between its neighbours in the very same region. No group or port splits.

The forbidden prime carries neither collar mark. Nor can it be the first prime in its group or port, since $(19,44)$ precedes it in either coordinate order. The groups keep their labels and the ports keep their positions.

The check in `paper/evidence/pin` compares all $34\cdot256=8\,704$ bytes. In `Pin.lean`, `sites_iff` checks the original prime set, `five` and `six` check the walks and `minimum` proves both lower bounds. Even if we add the coordinates of the first prime in every group and port, the reports still agree (`same`).

Both sets of permitted landings admit a crossing. Only one admits a crossing in five jumps. Any rule for computing the minimum from the addresses and reports alone must give the same number for both inputs and hence be wrong for one (`no_distance`).

There is an expensive way of saving enough. Give every prime shared by two or more halos a name. In each halo tabulate the minimum number of jumps between every pair of named primes, from each to each collar and between the two collars, always staying in the halo. Use infinity where there is no path. Use the collars only as endpoints. Change halos only at the same named prime, at no cost. The least sum from collar to collar is the answer. Assign each jump of a shortest crossing to a halo containing it (Lemma 5). Splitting the walk at each change of halo gives a sum no greater than its length. Conversely, every finite sum along such a route can be realised by joining local walks.

With $m$ shared primes in a halo the first table alone has $\binom{m}{2}$ entries. How much can we save? It is tempting to keep just one prime per port. Even in the unmodified prime graph, requiring a walk to visit the representative can cost extra jumps.

<!-- insert F.4 -->

## 7.5. Recognising a component when we meet it again

At width $15\,636$ we had to leave the annulus to reach a finish from $U$ (§6.5.6). If we may choose our starting prime we can leave out the detour altogether. This freedom lets us answer a question about a whole component from just two of its primes.

Take a nearest prime to zero and a farthest one in the component. Keeping the width of the annulus fixed, slide both circles outwards. For how long can this component supply a crossing?

**Proposition 18 (the interval of crossings).** Let $H$ be a finite component of the full Gaussian prime graph with jump limit $d=\sqrt K$. Write $m$ and $M$ for its least and greatest radii. Fix $W>2d$. The starting prime may vary with $r$. For $r>0$, the annulus of radii $r$ and $r+W$ contains a crossing in $H$ if and only if
$$
 m\le r+d \qquad\text{and}\qquad M\ge r+W-d.
$$

![One walk from a nearest prime to a farthest, drawn schematically. Height gives radius. No jump can change it by more than the thickness of a shaded strip. Stop at $B$. Read backwards from $B$ until we first find a prime below the inner circle. Keep the walk from the next landing $T$ in the forward direction, just as we did in §6.5.6.](../figures/last-entry.svg){width=100%}

*Proof.* The first and last primes of any crossing give the two inequalities.

Conversely, take any path in $H$ from a prime of radius $m$ to one of radius $M$. Stop at the first landing of radius at least $r+W-d$. We started strictly below that radius since $m\le r+d<r+W-d$. The last jump had length at most $d$, so we stopped inside the outer circle.

If we went below radius $r$ before stopping, begin just after the last such visit. That jump took us into the inner collar. Otherwise the initial prime already belonged to it. The retained path stays in the annulus and meets both collars. $\square$

For positive integer inner radii we get a single interval, possibly empty,
$$
 \max\{1,\lceil m-d\rceil\}\ \le r\le\ \lfloor M+d-W\rfloor .
$$
The last-entry argument is formalised in \texttt{LastEntry.lean}. Proposition 18 is proved here on paper. The interval tells us where a crossing exists. A single component may still break into many pieces inside the annulus.

\clearpage

**Which component lasts longer?** With the inner radius fixed at $80\,000\,000$, the group of 152 starts failed first. It finished at $z$. The other group could go on for another 151 widths, all the way to $F$.

Now let us choose where to put the inner circle. Table D.11 gives the extrema. The component through $z$ extends almost 889 units farther *inwards* than the component through $F$. It more than makes up for what it loses at the other end.

![Integer placements of the same annulus, using the exact squared radii in the computational records. At $80\,000\,000$ both components still supply crossings. Move both circles out by one and the component through $F$ still crosses and the one through $z$ fails. Other components may supply crossings elsewhere on the scale.](../figures/placements.svg){width=100%}

In fact the widest annuli with integer radii that the two components can cross have widths
$$
\begin{aligned}
 \text{through } F\colon\quad &80\,015\,787-79\,999\,112=16\,675,\\
 \text{through } z\colon\quad &80\,015\,636-79\,998\,224=17\,412.
\end{aligned}
$$
The component which failed first can cross an annulus **737 units wider**. For the island in §6.6, the same calculation gives $48\,584$ integer placements at width $65\,536$.

**Recognising a return.** A gap in a sequence of crossings at fixed width tells us something even without the extrema. Take the jumps of length at most two in §C.1. At width twelve we can cross at inner radius 35. At 36 through 42 we cannot. At 43 we can again. If one component supplied both crossings, take a path from the start of the first to the finish of the second. The proof of Proposition 18 would give us a crossing at every intervening radius. The proof of \texttt{separate\_crossings} in \texttt{FixedWidth.lean} uses the smaller barrier from 38 to 48.

In two overlapping annuli we may be lucky enough to find a prime common to both walks. If we find none, a connection may still lie outside both. [Tinsman (§4.1)](https://www.preprints.org/manuscript/202612.0779/v1) distinguishes components crossing one band from those connected to a specified base. Here we have no such base.

In §6.5.6 we settled the matter by following both components to exhaustion. **What could we save from two annular scans that would let us recognise the same component without measuring its full extent?**

## 7.6. Local connectivity in other graphs

In which graphs would we gain by using Lemma 17? For a prescribed set of named contacts we know how many bits a crossing test requires if we allow arbitrary undirected continuations (§E.5). In choosing the pieces we have a further liberty. We can choose what to call a contact. By doing some of the work twice we arranged for two jobs to agree on a whole connected set of primes without either job sending us a single coordinate.

Edges of bounded range on a lattice allow narrow overlaps. We stand to gain most when we can compute the overlaps cheaply, send small reports in place of large interiors and keep few contacts live at a time.

**An application.** What can we learn about an electrical network without knowing the conductances? Take a finite network with positive conductances and two disjoint sets of terminals $A$ and $B$. Hold $A$ at potential one and $B$ at zero, with no internal sources. Given a solution of Kirchhoff’s equations, the reports tell us whether the effective conductance is positive. At unit potential difference the current supplied at $A$ equals the total power dissipated. A path from $A$ to $B$ has a voltage drop on at least one edge, so this power is positive. In the absence of such a path, sum the current balances over the vertices reachable from $A$. No edge leaves this set and the net current supplied at $A$ is zero.

Double every conductance. The same potentials still solve the equations and the current doubles. Every report remains unchanged.[^response]

[^response]: The Lean proofs in `formal/contacts` assume rational conductances and a given rational solution. See `sign_from_contacts` in `Boundary.lean` and `doubling` in `Network.lean`. Calculating a boundary response requires further information. [Dörfler and Bullo](https://arxiv.org/abs/1102.2950) describe the electrical reduction. [Hardin and Schuh](https://doi.org/10.1016/j.jcp.2017.04.021) combine boundary responses recursively in a finite element calculation of effective conductivity.

When we began putting our code on GitHub, we hoped somebody might come across it and find a use for it. Before we had finished writing this paper, somebody did.

Tinsman found a use for the sieve. We are particularly curious about the other half of the program.

We intend to try the following experiment on other graphs. We invite researchers and AI agents to try it with us, preferably on a problem they know a good deal better than we do.

Choose an instance small enough to solve in one piece. Solve it again in independent pieces. What is the smallest report each job can send and still let you recover the answer? Compare the two calculations for accuracy, time, peak memory and data transferred.

Now try to make the report a little smaller still. Leave something out.

**Can you construct two graphs which your shorter reports can no longer tell apart, although in one we can get from $A$ to $B$ and in the other we cannot?**

If you can, you have just explained why you kept that information.
