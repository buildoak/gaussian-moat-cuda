# Colab GPU comparison for Gaussian Moat

Static-annulus benchmark, 19 December 2026. Source revision
`5abb772ea955aa1179898715b8646c068db15c10` on `experiment/colab-t4-20261219`.
The benchmark uses the same kernel source archive as the original T4 test.

| Device | CU/h | Median wall | CUDA K1–K5 | Compositor | Tiles/s | Sustained tiles/CU |
|---|---:|---:|---:|---:|---:|---:|
| Tesla T4 | 1.32 | 7.011 s | 6.671 s | 0.186 s | 15,333 | 41.82 million |
| NVIDIA L4 | Unavailable | — | — | — | — | — |
| G4 Blackwell | Unavailable | — | — | — | — | — |

The T4 warmed up in 7.037 s. Its timed passes took 6.882, 7.011 and 7.020 s,
a range of 15,312–15,619 tiles/s. The VM reported two logical CPUs, 15,360
MiB of GPU memory, driver 580.82.07, CUDA 13.0.88, g++ 13.3.0 and
CMake 3.31.10. The T4 build targeted sm_75. The live meter read 1.32 CU/h.
The interval from the T4 request through verified release took 142.81 s,
equivalent to about 0.052 CU at that rate, including setup and testing.

## L4 availability

All five L4 allocation attempts between 16:30 and 16:39 UTC on 19 December
returned HTTP 503. No L4 ran the probe or benchmark. The meter remained at
799.96 CU and the final server check reported no active sessions. The L4
job contains the same kernel archive, repeat driver and benchmark as the T4
job. Replaying the T4 log through the updated checker reproduced the original
summary byte for byte.

In the local evidence directory, `L4.sha256` covers the L4 packet, request
and usage logs, final account check and T4 replay summary. For a future run,
measure the actual L4 rate and compare against the T4's 41.82 million tiles
per CU. At an illustrative 2.73 CU/h the L4 needs 31,710 tiles/s or about
3.39 seconds per pass to break even.

## Blackwell availability and break-even

Four standard G4 jobs ended in HTTP 503 during allocation, including retries
by the first job. A high-memory G4 request was rejected with HTTP 400.
None acquired a runtime. The [Colab issue tracker](https://github.com/googlecolab/colabtools/issues/6487)
contains a similar report. The underlying cause is unconfirmed. No G4
hardware, compiler, correctness, throughput or CU rate was observed.

At a G4 rate of `r` CU/h, matching the T4 requires `11,615.54 × r` tiles/s.
At an illustrative 10 CU/h this is 116,155 tiles/s, or 0.9254 seconds per
107,490-tile pass. Actual G4 throughput and cost efficiency remain open.

The T4 was the only observed allocation. At 16:10 UTC the server showed
zero assignments, 0.00 CU/h and an unchanged displayed balance of 799.96.
Use the elapsed-time estimate above for budgeting until charges settle.
The G4 request logs are under `g4-503-*/` and `g4-high-mem-400/`. The
`bound` field in failed runs is a guard fallback for a missing rate and
does not represent a charge.

## Verification

The T4 passed the 4,096-value probe, both CUDA diff CTests, seven captured
tiles, two 64-tile CPU comparisons (M4 and K1–K5) and the tiny full octant.
The 27,216-tile audit passed independent checks of 512 samples and its
1,900-point coordinate path (`SPAN_PROOF_PASS`). The certificate lacks a
build binding. The log and its hashes preserve which run provided the file.

In each large pass, 107,490 tiles were active, produced and ingested. The
boundary checks were clean and all overflow counters were zero. The
512-sample file matched byte for byte across all four passes. The independent
verifier regenerated the samples and returned `TILE_SAMPLE_AUDIT_PASS`.
These timing runs make no mathematical claim. Candidate-count and prime-count
distributions are unavailable.

Local evidence is in `_archive/workbench/colab-pair-20261219/`. See
`t4/kernel.log`, `t4/meter.log`, `t4/audit/`, `solo-t4/summary.json`
and `RUN.sha256`. Source payload SHA-256 is
`8130b0f999bd895b80498f213b573c84d9fa6ac42cdbc6a5871e80485030ff4b`.
The repeat driver and full application source together hash to
`9c1cb0ae1c82d9eaf50278241423df81699402fc85e4c31502d295557c26b1f2`.

## What the times cover

Both job configurations use the same committed Gaussian Moat CUDA kernels, compiled in
Release mode for their native architecture. The benchmark appends a repeat
driver to the temporary copy of the command-line program. The driver keeps
one CUDA context, rebuilds campaign state each pass and isolates outputs in
four directories. No kernel code or register limits change.

The small audit includes a path certificate. The larger timing run leaves
out certificate construction and keeps the 512-sample audit enabled. The
two workloads have different purposes and their times should be kept separate.

Each large pass processes K=36, full octant, radii 1,048,576 to 1,056,768,
width 8,192, chunk size 4,096, exact integer boundary check, no early exit
and no snapshots. The first full pass warms up the process. For each of the
next three, divide 107,490 by the application's total seconds, then take
the median. Total includes grid setup, GPU dispatch, CPU composition and
sample output. Timing stops before the profile file is written. CUDA K1–K5
measures elapsed dispatch time, including transfers. Individual kernel
timings can overlap.

For sustained work, multiply median tiles/s by 3,600 and divide by the live
Colab rate in CU/hour. This estimate excludes VM startup, compilation,
correctness checks and warm-up. Those costs count toward the balance change.
The T4 job used a single fresh VM with no concurrent user job. CPU
allocation and host overhead can affect this application-level comparison.
Physical GPU exclusivity was unverified.

## Reusing the T4 result

The L4 target uses sm_89. The original T4 packet predates L4 support.
Use the newer packer with the original source revision to preserve the
kernel archive and repeat driver. The original T4 log supplies the baseline.
The checker compares the source archive, driver, command, sample files,
manifest, grid and results across devices.

From this worktree, set `PY`, `JSON_ROOT` and `colab_cli` as in the
[local setup](colab-t4.md). Verify and pack locally first.

```bash
set -euo pipefail
umask 077
prior="$PWD/_archive/workbench/colab-pair-20261219"
check="$PWD/_archive/workbench/colab-t4-20261219/check"
(cd "$prior" && shasum -a 256 -c RUN.sha256)
sha=$(cat "$prior/commit")
out=$(mktemp -d "$PWD/_archive/workbench/l4.XXXXXXXX")
"$PY" tools/pack_colab_t4.py --source-commit "$sha" \
  --json-header "$JSON_ROOT/single_include/nlohmann/json.hpp" --output "$out/job.py"
```

Only the next command requests paid compute. Use a fresh name, monitor
elapsed time and record the live L4 rate with `colab_cli usage`. Check
the return code, `colab_cli sessions` and `colab_cli usage` even on failure.
An idle timeout alone cannot enforce a CU budget.

```bash
colab_cli run -s "gm-l4-${out##*.}" --gpu L4 --timeout 175 \
  "$out/job.py" --benchmark L4 >"$out/l4.log" 2>&1
```

After release, set `l4_rate` to the observed CU/hour and verify locally.

```bash
"$PY" tools/check_colab_t4.py "$out/l4.log" --gpu L4 --build "$check" \
  --out "$out/l4-audit" --commit "$sha"
"$check/span_cert_check" "$out/l4-audit/span.json"
"$PY" tools/check_colab_pair.py --commit "$sha" --build "$check" \
  --l4 "$out/l4.log" --l4-rate "$l4_rate" \
  --t4 "$prior/t4/kernel.log" --t4-rate "$(cat "$prior/t4/rate")" --out "$out/paired"
```

## Reproduction from a clean checkout

Follow [the local build and packing steps](colab-t4.md) with the updated
tools. Pack once and send the same script twice. No Drive mount is needed.
Each `colab_cli run` requests a billable runtime. Verify the cost limit,
check the live rate during each job, and check release before starting
another one. The CLI timeout measures inactivity and does not cap spending.

```bash
tag=${out##*.}
colab_cli run -s "gm-g4-$tag" --gpu G4 --timeout 175 "$out/job.py" --benchmark G4 >"$out/g4.log" 2>&1
# Verify release. Record g4_rate and t4_rate from colab_cli usage while each GPU is active.
colab_cli run -s "gm-t4-$tag" --gpu T4 --timeout 175 "$out/job.py" --benchmark T4 >"$out/t4.log" 2>&1
for card in g4 t4; do
  gpu=$(echo "$card" | tr '[:lower:]' '[:upper:]')
  "$PY" tools/check_colab_t4.py "$out/$card.log" --gpu "$gpu" --build "$out/check" \
    --out "$out/$card-audit" --commit "$sha"
  "$out/check/span_cert_check" "$out/$card-audit/span.json"
done
"$PY" tools/check_colab_pair.py --commit "$sha" --build "$out/check" \
  --g4 "$out/g4.log" --g4-rate "$g4_rate" --t4 "$out/t4.log" --t4-rate "$t4_rate" \
  --out "$out/paired"
```
