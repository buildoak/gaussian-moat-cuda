# The second witness in the primality test

Can a prime fail the two strong tests? The proof in [CudaMontgomery](../TileOp/CudaMontgomery.lean) uses a positive second witness at every index. This check supplies all 262,144 values from the source headers.

The [main Lean proof](../README.md#run-the-proofs) works without this table. To check the actual entries, obtain the [pinned upstream file](../../distribution/README.md) separately. From the repository root with Python 3.10 or later, restore the headers and check them.

```sh
python3 -B distribution/prepare_table.py /path/to/FJ64_262K.cc
python3 -B distribution/prepare_table.py --check
python3 -B formal/verify_positivity.py
```

The last command should print `PASS CPU and GPU headers agree on all 262144 positive witnesses`. It checks the source data. With Lean 4.22.0 installed, run the proof.

```sh
python3 -B formal/table/replay.py
```

The script builds from source and [audits the axiom dependencies](../README.md#auditing-the-sources). Look for `PASS Table.lean` and compare the digest with the `Table` row in [replays.csv](../replays.csv). No GPU or C++ compiler is needed. To inspect the generated table, append `--out` followed by a new directory outside the repository. Adding `--sources` then generates the files without checking the proofs. Keep both the headers and the generated `WordData.lean` private. Each contains the complete table.

1. [verify_positivity.py](../verify_positivity.py) reads the restored CPU header `fj64_table.h` and CUDA header `fj64_table.cuh`. It checks that the lists agree, the decimal constants fit in positive 16-bit words and the little-endian digest agrees with the [pinned value](../../tiles-maxxing/cpp-campaign-v2/include/campaign/campaign_constants.h).
2. [words.py](words.py) writes 256 pages of 1,024 words to `WordData.lean`. It then traverses the generated tree and compares the decoded words with the inputs.
3. [WordBits](WordBits.lean) proves that each 16-bit field has at least one set bit. In [Table](Table.lean), `referenceInput` combines this table with the proved root search. The theorem `keeps_primes` covers every prime in the test domain.

Why require positivity? In `one_word`, a prime on the imaginary axis selects slot 233,033. Replacing 111 by 206 still accepts 103. The first comparison permits reduction modulo 103, and the resulting zero is accepted. Starting with zero takes a different branch and loses the prime. [WordZero](WordZero.lean) checks the branch distinction.

These statements do not establish rejection of every composite or the contents of a device's memory during a run.
