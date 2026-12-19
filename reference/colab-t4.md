# Gaussian moat on a Colab T4

**Static-annulus diagnostic, 19 December 2026.** K=36 ran on a Tesla T4
with the existing kernels and register limits. Override the CMake default
(sm_89) with `-DCMAKE_CUDA_ARCHITECTURES=75`. The experiment used source
`6eb265792b63c347bf8aa3c5c8d030c5cadfcbe4` from the December release.
The local branch is `experiment/colab-t4-20261219`.

## Observations

The T4 reported 15,360 MiB, compute capability 7.5 and driver 580.82.07.
The runtime had two logical CPUs, CUDA 13.0.88, g++ 13.3.0, CMake 3.31.10
and mpmath 1.3.0. Two one-shot allocations took the displayed balance
from 800.00 to 799.96 units. The observed T4 rate was 1.32 units/hour.
Both assignments terminated. The balance updated a little later.

| Check | Result |
|---|---|
| Separate CUDA probe | 4,096 integer results matched, 3.30 s including compilation |
| CUDA diff CTests | 2 passed, including the axis tile |
| Paper fixtures | 7 debug and production outputs matched the CPU encoder and independent Python reconstruction |
| R = 80,000,000 to 80,008,192 | The same 64 evenly spaced tiles passed M4 and K1–K5 byte comparisons |
| README demonstration | Full octant, 100 to 478, chunk 64, 4/4 tiles ingested, SPANNING |
| Audit | Full octant, 262,144 to 270,336, chunk 4,096, 7 batches, 27,216/27,216 tiles produced and ingested |
| Independent verification | Exact boundary check clean, zero overflows, 512 regenerated samples, 1,900 path coordinates, SPAN_PROOF_PASS |

Both octant runs disabled early exit. The checked crossing applies only to
the audited annulus (ANY-SPAN). It establishes no connection to the origin.
The coordinate certificate omits a build binding. Keep its hash with the run
log and profile. The checker also reports unavailable candidate and prime
count distributions. See the [verification contract](current-verification-spine.md).

The main job took 95.65 s inside the runtime. Build completion came at
75.38 s. The audited campaign reported 3.234 s total, including 1.719 s
for CUDA K1–K5 and 0.033 s for composition. Snapshots were disabled.
That is about 8,416 tiles/s end to end on one short audit. GPU exclusivity
was not established. This single timing is unsuitable for hardware rankings.
Batch several tests per build before tuning. For a future Blackwell comparison,
first identify the actual GPU, compile for that device, repeat these checks
and compare warm runs on the same input. This branch deliberately gates on T4.

## Repeat the check

Use Bash at the repository root. Set `PY` to a Python 3.12 interpreter and
`JSON_ROOT` to an unpacked nlohmann/json v3.11.3 source tree. Use an
authenticated Google Colab CLI. Preparing and checking the packet are local.
Each `colab run` spends compute and transmits its script to Google. The packet
contains selected committed sources, the pinned JSON headers and the test
driver. Review them before sending. No Drive mount or remote Git access is needed.

```bash
set -euo pipefail
umask 077
mkdir -p _archive/workbench
out=$(mktemp -d "$PWD/_archive/workbench/t4.XXXXXXXX")
sha=$(git rev-parse HEAD)
echo "$out $sha"
cmake -S verification -B "$out/check" -DCMAKE_BUILD_TYPE=Release \
  -DFETCHCONTENT_SOURCE_DIR_NLOHMANN_JSON="$JSON_ROOT" -DPython3_EXECUTABLE="$PY"
cmake --build "$out/check" -j2 --target bz_exact_check tile_sample_check postflight_check span_cert_check
"$out/check/bz_exact_check" --k-sq 36 --r-inner 262144 --r-outer 270336
"$PY" tools/pack_colab_t4.py --json-header "$JSON_ROOT/single_include/nlohmann/json.hpp" \
  --output "$out/job.py"
colab_cli() { uvx --from google-colab-cli==0.8.1 colab "$@" </dev/null; }
run_t4() {
  local rc=0
  colab_cli run -s "$1" --gpu T4 --timeout "$2" "$3" >"$4" 2>&1 || rc=$?
  colab_cli sessions
  colab_cli usage
  return "$rc"
}
colab_cli usage
colab_cli sessions
```

Start with no active assignments. Use a fresh session name for each run.
Check the return code, release and account state even on failure. If the CLI
disconnects, inspect `colab_cli sessions` and stop only the matching session
with `colab_cli stop -s NAME`. The CLI timeout limits silence. The job also
bounds build and test subprocesses to a combined 330 seconds plus kill grace.

```bash
tag=gm-${out##*.}
run_t4 "$tag-probe" 100 tools/colab_t4_smoke.py "$out/probe.log"
grep '^SMOKE_PASS' "$out/probe.log"
```

After the probe passes and its session ends, run the packed test. Keep the log
intact. It contains the six compressed output files and their digests.

```bash
run_t4 "$tag-audit" 265 "$out/job.py" "$out/kernel.log"
"$PY" tools/check_colab_t4.py "$out/kernel.log" --build "$out/check" \
  --out "$out/evidence" --commit "$sha"
"$out/check/span_cert_check" "$out/evidence/span.json"
```

The [job](../tools/colab_t4_job.py) records the exact subcommands.
The [local checker](../tools/check_colab_t4.py) requires a fresh output path
and the expected source commit. Keep the raw records under ignored scratch.
The December run is in `_archive/workbench/colab-t4-20261219/` on the original
worktree. Use `RUN.sha256` there to check the logs and returned files.
