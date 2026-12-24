# Could the impala go farther?

Suppose a [walk](../compare-paths/README.md) takes us from $1+i$ to $P$. Draw a curve around them both. Where can we jump out?

John Tinsman published six curves in [*Gaussian Prime Moat Certificates, K20–K40*](https://doi.org/10.5281/zenodo.24600452) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). His [preprint, §3.9](https://doi.org/10.20944/preprints202612.0779.v1) explains their construction. We transcribed the expected fields into [claims.json](claims.json) and wrote an independent checker. The [results](receipt.json) and [eight candidate jumps](pairs.json) come from that check. The original curves remain on Zenodo.

## Check the saved records

Run all commands on this page from the repository root. These two need only Python 3.10 or later and its standard library.

```sh
python3 -B verification/compare-curves/check.py --receipt-only
python3 -B verification/compare-curves/pairs.py
```

Expect `Six upper receipts agree with the published fields. No curve replayed.` and `8 candidate jumps, each blocked by a proper divisor.` These commands check the recorded counts and the factors of the proposed escape jumps. To check that the list covers every candidate, replay the curves.

## Build and test without a download

Use 64-bit macOS or Linux, a C++17 compiler with unsigned 128-bit integers and pthreads, `pkg-config`, and the development headers and libraries for zstd and OpenSSL libcrypto. Keep this shell open for the replay. No CUDA or campaign build is required.

```sh
work=$(mktemp -d)
pkg-config --modversion libzstd libcrypto
c++ -std=c++17 -O3 -pthread verification/compare-curves/curve.cpp -o "$work/curve" $(pkg-config --cflags --libs libzstd libcrypto)
c++ -std=c++17 -O3 -pthread verification/compare-curves/unit.cpp -o "$work/unit" $(pkg-config --cflags --libs libzstd libcrypto)
"$work/unit"
python3 -B verification/compare-curves/test_check.py "$work/curve"
```

Expect the two library versions, `Exact arithmetic, direct parity, disk, and crossing tests passed.` and five tests ending in `OK`. One [small region](test_check.py) admits an escape when $K$ rises from 1 to 2. Other tests reject a broken chain and a false endpoint.

## Replay a curve

Set `data` to the directory containing the [pinned originals](../README.md#original-inputs). Start with `moat_curve_r20-r36.zip` alone. Leave it zipped. The [driver](check.py) checks the archive and the selected chain index, then passes the part locations to [curve.cpp](curve.cpp).

```sh
data="$HOME/Downloads/zenodo-24600452"  # change to your directory
python3 -B verification/compare-curves/check.py "$data" "$work/curve" --k 20 > "$work/curve20.jsonl"
```

Require exit status zero. The JSON record should give `moves` of 240,169, endpoint `P` of `[120510, 57857]` and `norm` of 17,870,092,549. Check the corresponding [walk](../compare-paths/README.md) before concluding this is the exact reach.

For $K=40$ alone use `moat_curve_r40.zip`. Allow several hours for a large replay. The driver accepts one or two workers.

```sh
python3 -B verification/compare-curves/check.py "$data" "$work/curve" --k 40 --jobs 2 > "$work/curve40.jsonl" 2> "$work/trace40.log"
```

Expect 12,522,627,569 curve moves, endpoint $(825296609,125815370)$ and six retained pairs. **A trace for $K=40$ alone cannot match the eight saved pairs.** To compare all eight, run the complete set with **both** ZIPs. This includes the large replay.

```sh
python3 -B verification/compare-curves/check.py "$data" "$work/curve" --jobs 2 > "$work/curves.jsonl" 2> "$work/trace.log" &&
  python3 -B verification/compare-curves/pairs.py "$work/trace.log"
```

The driver compares each result to the published fields and prints one JSON object per successful case. The last command compares all proposed jumps with the saved list. Check the exit status and the log before using any partial output.

## How a jump is ruled out

The checker reconstructs the inside of each curve one row at a time by counting crossings to the right, with repetitions. It checks that $1+i$ and the named prime $P$ lie inside. It then checks two things.

1. No permitted jump goes from a Gaussian prime inside to one outside.
2. Every lattice point inside and farther from the origin than $P$ fails the Gaussian primality test.

The first condition keeps the entire walk inside. The second bounds its reach. Taking absolute values and sorting the coordinates preserves primality and distance from the origin and cannot lengthen a jump. One octant therefore suffices.

A failed preliminary primality test discards a point. A pass keeps it for further checking. Trial division resolves every remaining pair. The eight pairs are specific to our choice of preliminary tests.

**Here is one of the eight.** At $K=26$ we could try to leave by jumping from $(968433,270458)$ to $(968430,270461)$. Subtract the coordinates. The squared length is $3^2+3^2=18$, well within the limit. Now square the coordinates of the starting point and add them up.

$$968433^2+270458^2=1011010005253=710989\cdot 1421977.$$

The impala cannot stand there in the first place. You can check the remaining seven in [pairs.json](pairs.json). In each record, `reject` tells you which end of the proposed jump to try dividing.
