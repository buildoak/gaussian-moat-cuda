# What would let someone else check?

[History](README.md) · September to December 2026

Here is a test for a research archive. You find two runs at the same radii, with the same answer and the same 512 samples. How many more tiles have you checked by running the second one?

## The reproduction branch

`87a5f8a` set up three K = 36 cases in `verification/postflight/k36_reentry.py`. Read the actual widths.

```sh
rev=$(python3 legacy/resolve.py 87a5f8a) &&
git show "$rev:verification/postflight/k36_reentry.py" | grep '^ROWS ='
```

Expect 15,782, 17,000 and 20,000. The last two are quite different from a test at 15,790. The broader runner at `a231fcb` and `d4fdf95` lives in `verification/postflight/broad_reentry.py`. `87e4a4c` preserved timings even when the requested sample was absent. `8830b4c` distinguished a successful program exit from complete comparisons with the GPU. Neither a recorded time nor a successful exit can supply missing comparisons.

The [chronology](../reference/tileop-history.md) dates the reproduction branch to a 20 September push. The 7 October manuscript was a private review copy. The [December citations](../CITING.md) distinguish the program used from the paper describing it. See also the citation change at `6eb2657`.

## Run the three annuli again

`f961b9c` prepared `verification/postflight/paper_reentry.py`. At `3d9342a`, `tiles-maxxing/cuda-campaign-v2-sqrt-36/src/kernel_uf_v2.cu` corrected concurrent reads of parent pointers and how threads collected collar marks. For the three before-and-after pairs we kept the geometry, machine and sampling rule unchanged.

```sh
python3 -B - <<'PY'
import csv
with open("paper/evidence/release/measurements/runs.csv") as f:
    rows = {(r["run"],r["row"]): r for r in csv.DictReader(f)}
for case in ("k36-span","k36-moat","k36-lower-moat"):
    a, b = rows["baseline",case], rows["corrected",case]
    print(case, a["samples_sha256"] == b["samples_sha256"], b["grade"])
PY
python3 -B paper/evidence/release/overlap.py
```

Expect three `True` entries, one `SPAN_PROOF_PASS` and two `TILE_SAMPLE_AUDIT_PASS`. The repeated samples agree in all three pairs. They cover **zero new locations**. Agreement cannot establish the safety of the earlier concurrent accesses. `e21df5c` changed sample selection. In the [17-scan inventory](../paper/evidence/release/) the 8,704 reported samples cover 4,791 distinct locations.

## Which program did the work?

```sh
python3 -B paper/evidence/tested-source/verify.py --case spread/k36-span
```

Look for source `9380e08` and recorded executable digest beginning `7e5178e6`. The [source archive](../paper/evidence/tested-source/) identifies five builds and 19 records. The checker applies patches in memory. A fresh build, the original executable and a repeat of a scan are three different things. If your distribution separates a witness table, follow its setup instructions before this check.

Two qualifications are especially easy to miss.

* At `319801e` the CUDA application began refusing inner radii below 100. The [vanished starts](../paper/evidence/lost-crossing/) explain why. At radius 99 a genuine prime disappeared while all four reports still agreed with the reference. `1cd3b79` records the comparison.
* `5abb772` began the Colab tests. The [December comparison](../reference/colab-pair.md) at `267ab1f` has warm T4 timings for 107,490 tiles per pass. L4 and G4 allocation attempts produced no timings. Read the recorded median and look for the two empty timing cells.

```sh
rev=$(python3 legacy/resolve.py 267ab1f) &&
git show "$rev:reference/colab-pair.md" | grep -E '^\| (Tesla|NVIDIA|G4)' | cut -d '|' -f 2,4
```

Expect 7.011 seconds for the T4 and dashes for the L4 and G4. These observations are specific to that experiment.

## Throw away the search code

For a crossing, check [each coordinate](../verification/src/span_cert_check.cpp). For a negative, the [independent CPU search](../verification/direct-annulus/) deliberately admits extra sites. Failure even in that larger graph suffices under the search assumptions. Allowing extra sites makes a positive inconclusive.

```sh
python3 -B - <<'PY'
from pathlib import Path
import json
for name in ("high", "lower", "k40"):
    record = json.loads(Path("verification/direct-annulus/evidence", name + ".json").read_text())
    print(name, record["result"], record["vertices"])
PY
```

Expect `NO_CROSSING_IN_SUPERGRAPH` three times. The last search kept 5,449,751,079,571 sites. Reading the records does not repeat those searches. At the same K = 40 inner circle the [shorter walks and bounds](../verification/direct-annulus/thresholds/) put the change between widths 208,012 and 208,013, conditional on the calculated maximum. This is a different question from the cost of scanning width 262,144.

John Tinsman's [deposit](https://doi.org/10.5281/zenodo.24600452) answers a different question. A walk from 1+i gives a lower bound. An enclosing curve with no escape and no farther prime inside gives the upper bound. At `2b461e7` these became separate checks. Match the jump limit, data edition and endpoint before combining the conclusions.

```sh
(cd verification/compare-paths && python3 -B check_receipts.py)
(cd verification/compare-curves && python3 -B check.py --receipt-only)
(cd verification/compare-curves && python3 -B pairs.py)
```

Expect six matching recorded endpoints, six matching upper receipts and eight candidate jumps ruled out by divisors. To check the certificates afresh requires the original files and the [walk](../verification/compare-paths/) and [curve](../verification/compare-curves/) programs. The [Lean development](../formal/) checks mathematical statements and their stated hypotheses. It cannot tell us which binary ran.

[Next · Ask for every prime the impala can visit](counting.md)
