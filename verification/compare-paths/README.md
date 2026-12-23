# Can the impala reach the last prime?

Start at $1+i$. If every landing is a Gaussian prime and every squared jump length lies between 1 and $K$, we can reach the last prime $P$. That gives a lower bound. Could we go farther? The [enclosing curve](../compare-curves/README.md) answers that question.

John Tinsman published six walks in [*Gaussian Prime Moat Certificates, K20–K40*](https://doi.org/10.5281/zenodo.24600452) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). His [preprint, §3.7](https://doi.org/10.20944/preprints202612.0779.v1) explains how he found them. We transcribed the endpoints, counts and digests, wrote an independent checker and saved [its results](receipts.json). The original walks remain on Zenodo.

## Check the saved records

Run all commands on this page from the repository root. The first needs only Python 3.10 or later and its standard library.

```sh
python3 -B verification/compare-paths/check_receipts.py
```

Expect `All six recorded endpoints and norms agree. No certificate replayed.` This compares the walk summaries with the [curve records](../compare-curves/receipt.json). It checks the recorded endpoints, lengths and joins. For $K=40$ the deposit gives a hash of the piece manifest. Checking that hash requires the original input.

## Build and test without a download

Use a 64-bit macOS or Linux system with a C++17 compiler supporting unsigned 128-bit integers. Keep this shell open for the replay. No CUDA, NumPy or campaign build is required.

```sh
work=$(mktemp -d)
c++ -std=c++17 -O3 verification/compare-paths/path.cpp -o "$work/path"
python3 -B verification/compare-paths/test_compare.py "$work/path"
```

Expect five tests ending in `OK`. The [test walk](test_compare.py) goes from $(1,1)$ through the axis prime $(3,0)$ to $(3,2)$. Damaged inputs include an illegal jump, a composite landing and a duplicated join.

## Replay a walk

Set `data` to the directory containing the [pinned originals](../README.md#original-inputs). For $K=20$ use `CONTENTS_SHA256.txt` and `path_compact_r20-r36.zip`. Leave the ZIP closed. The driver reads the originals directly and writes the new JSON below the temporary directory.

```sh
data="$HOME/Downloads/zenodo-24600452"  # change to your directory
python3 -B verification/compare-paths/compare.py "$data" "$work/path" --k 20 --match > "$work/path20.json"
```

Require exit status zero. Look for `K=20 verified` on standard error and 61,694 positions ending at $(120510,57857)$ in [the same order as the deposit](compare.py). The norm is 17,870,092,549. The `--match` comparison with our saved result happens **after** the progress message. A mismatch stops the command.

For $K=40$ use the index and `path_compact_r40.zip`. For all six use the index and **both** ZIPs. Choose one command. The second already includes the first case.

```sh
python3 -B verification/compare-paths/compare.py "$data" "$work/path" --k 40 --match > "$work/path40.json"
python3 -B verification/compare-paths/compare.py "$data" "$work/path" --match > "$work/paths.json"
```

[compare.py](compare.py) verifies file sizes and SHA-256 digests, checks each piece against the index and decodes its offset table. [path.cpp](path.cpp) follows every jump and emits the canonical coordinates for hashing. At $K=40$ there are 62 pieces. Each piece after the first begins at the previous endpoint. Count each join once to obtain **550,562,823 positions and 550,562,822 jumps**. A walk may visit a prime more than once. The expected endpoint is $(825296609,125815370)$.

Off the axes the checker tests the norm. On the positive real axis it tests the coordinate and requires it to be 3 modulo 4. Every primality input is below $2^{60}$. The twelve Miller–Rabin bases through 37 suffice in this range by [Sorenson and Webster, Theorem 1.1](https://arxiv.org/pdf/1509.00864#page=2).
