# Restore the witness table

The CPU and CUDA campaigns use a table to choose the second witness in a primality test. The [manuscript](../paper/manuscript.pdf) and the [prime walk proofs](../formal/paths/README.md) can be read and checked without it. Supply the table before building the campaigns or running `paper/check.py`.

## One local input

The hashed witness method is due to [Michal Forišek and Jakub Jančina](https://ceur-ws.org/Vol-1326/020-Forisek.pdf). This implementation uses the table from [Andrew Epstein’s FJ64_262K.cc](https://github.com/Eppie/euler/blob/d45112ecb86e4cca7946d3062c4d30a129947168/bench/FJ64_262K.cc) in `Eppie/euler`, revision `d45112ecb86e4cca7946d3062c4d30a129947168`.

Obtain the original `bench/FJ64_262K.cc` separately under the terms applicable to your use. Keep it outside this checkout. Save the raw file with LF line endings. From the repository root, with Python 3.10 or later, run

```sh
python3 -B distribution/prepare_table.py /path/to/FJ64_262K.cc
python3 -B distribution/prepare_table.py --check
python3 -B paper/evidence/tested-source/verify.py
```

A fresh copy reports `Verified all three FJ64 headers. Created 3.` The second command checks the headers without writing. The last command [reconstructs the measured sources](../paper/evidence/tested-source/README.md) in memory and verifies 57 ordinary files, 63 census files, five builds and 19 records. No command needs a compiler, GPU or network connection.

## What changes

[The script](prepare_table.py) checks the input before reading the decimal literals. It never runs the supplied code. It checks the ordered witnesses and the exact bytes of these three headers, preserving the formatting used by the December programs.

- `tiles-maxxing/cpp-campaign-v2/include/campaign/fj64_table.h`
- `tiles-maxxing/cuda-campaign-v2-sqrt-36/include/cuda_campaign/fj64_table.cuh`
- `legacy/campaign-sqrt-40/tile_cuda_multi_kernel/include/fj64_262k_table.h`

A second run leaves matching headers alone and fills any gaps. If a header differs or its path contains a symbolic link, the script stops before installing any headers. Preserve your changes and try a fresh checkout. Use a writable filesystem that supports hard links.

**Keep restored copies private.** Redistribution terms for the upstream table remain unconfirmed. The same table appears in the generated `WordData.lean` and any sources written by `tested-source/verify.py --write`. A clean Git status can hide ignored files. Keep these files out of commits and release archives.

## Verify the input independently

The SHA-256 digests cover the original file and the 262,144 positive 16-bit witnesses in little-endian order.

```text
bed45835a46a5b7e404150d3e7168b5f683fe2e51b7d8f01fc75d0945b5e8ed5  FJ64_262K.cc
92b8b0ea7ae8703a3fae4f7a1581dd0d04e041bde4eb1d23621a8f39846e909c  witnesses
```

To compare every entry against the upstream file and check the worked example, run

```sh
python3 -B paper/evidence/witness-table/replay.py --epstein /path/to/FJ64_262K.cc
```

For the argument that a positive second witness preserves prime landings, see the [Lean table check](../formal/table/README.md).

**Historical copies.** Older public commits contain generated 262K headers. They can still occur in a full clone. The Paper I source ZIP omits those headers. Use the pinned upstream input above to reproduce the build.

## A different table in the history

The April prototype included an earlier 16,384-entry table in `legacy/tiles-maxxing-archive/tile-cuda/include/fj64_table.h` at edition revision `1c19ab6`. We compared all 16,384 integers in order with the array `bases64` in [OpenSiv3D](https://github.com/Siv3D/OpenSiv3D/blob/8458f3d8d5b974eeabbc6c3824d4648b48bf0cfa/Siv3D/src/Siv3D/PrimeNumber/SivPrimeNumber.cpp#L43). They agree. Keep the [OpenSiv3D copyright and MIT notice](OpenSiv3D-LICENSE.txt) with copies of this material.

That prototype table cannot replace the separate 262K input used for Paper I.
