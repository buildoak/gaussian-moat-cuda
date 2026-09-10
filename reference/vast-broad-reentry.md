# Bounded K26–K40 reentry

Mode: `static-annulus`. The executable contract is
`verification/postflight/broad_bundle.json`: nine full-ingest audits and five
matched early-enabled/full-ingest profiling pairs. The K36 negative is
R72739560..72772328; only the K36 R80000000..80015782 audit requests a certificate.
Seeds explicitly preserve the current source's deterministic default calculation.

Use a fresh clean checkout at the exact committed SHA on one isolated RTX 4090
host. Require CUDA development tools, compatible g++, CMake >=3.22, GNU time,
Git, Python >=3.11 with mpmath==1.3.0, 48 GiB effective available RAM, and 15 GiB
free disk. The selected 128 GB host still has a 40 GiB process-group RSS soft
guard. Keep outputs outside the checkout. Do not send cloud credentials to it.

Create `/workspace` before uploading files; the container image may not provide
it. The prepared source archive contains one top-level `source/` directory,
including `.git` and the complete tracked tree. Upload it as
`/workspace/source.tar.gz`, then verify and extract into a fresh destination:

```bash
set -euo pipefail
mkdir -p /workspace
test ! -e /workspace/source
test ! -L /workspace/source
printf '%s  %s\n' EXPECTED_ARCHIVE_SHA256 /workspace/source.tar.gz \
  | sha256sum --check --strict -
tar --no-same-owner -xzf /workspace/source.tar.gz -C /workspace
test "$(stat -c %u /workspace/source/.git)" = "$(id -u)"
test "$(git -C /workspace/source rev-parse HEAD)" = FULL_COMMIT_SHA
source_status="$(git -C /workspace/source status --porcelain --untracked-files=all)"
test -z "$source_status"
cd /workspace/source
```

Replace both expected hashes with the independently recorded packet values.
Use `mkdir -p /workspace` as the pre-upload step too. Root extraction without
`--no-same-owner` can retain the Mac's numeric owner IDs and make Git refuse the
checkout as dubiously owned. The flag gives extracted files to the extracting
user. The archive hash, ownership check, exact HEAD and clean status are separate
checks; all must pass before launch. Preserve the failed extraction/attempt's
evidence rather than overwriting an existing source directory or run directory.

From the checkout, review the non-mutating plan:

```bash
python3 -B verification/postflight/broad_reentry.py plan \
  --out /workspace/runs/UNIQUE_RUN_ID --source-sha FULL_COMMIT_SHA
```

On the authorized rental, with the prepared uv installation/environment:

```bash
timeout --signal=TERM --kill-after=10s 3590s \
  uv run --no-project --python 3.12 --with mpmath==1.3.0 \
  python -B verification/postflight/broad_reentry.py execute \
  --out /workspace/runs/UNIQUE_RUN_ID --source-sha FULL_COMMIT_SHA
```

Resolve the Python environment before starting this command if its download
time belongs to bootstrap. Run in tmux and retain the launch log. The internal
clock begins before preflight/builds: 15 minutes for builds/tests, no GPU start
at/after minute 50, child deadlines at minute 55, bounded sealing by minute 60.
The outer timeout sends TERM at 3590 seconds and allows ten seconds of kill
grace within the hour. It is an additional process guard; neither guard stops billing.
An independently armed exact-instance rental deadline and verified collection/
destruction remain the operator's responsibility.

All five CUDA builds use four jobs in aggregate, one shared verifier and pinned
JSON dependency source. The manifest lists exact targets and 13 CUDA test names.
Fresh dependency fetching can clone substantial history and consume minutes.
For a later authorized attempt, explicitly reuse a preserved clean dependency
checkout rather than its build products. Add this option to both plan and execute:

```bash
--json-source /workspace/PRIOR_RUN/build-verification/_deps/nlohmann_json-src
```

The checkout must be rooted at that directory, have HEAD
`9cca280a4d0ccf0c08f47a99aa71d1b0e52f8d03` (v3.11.3), and contain no tracked,
untracked or ignored modifications, nor assume-unchanged/skip-worktree entries.
The runner verifies it before configuration, passes the explicit source to all
six CMake configurations, and records its absolute path, commit/tree and key-file
SHA256 hashes in `json-source.json`. Keep this source immutable during the build;
do not edit or remove the prior attempt's evidence. If transferring a separate
dependency archive, independently verify its archive SHA256 and extract with
`--no-same-owner` into a fresh directory, retaining `.git`. Merely cached headers
or an unverified cache are not accepted. Without this option, the first verifier
configure fetches normally and its checkout is identity-checked before building.
Plan mode reports the requested path without accessing Git or fetching anything;
execution performs the validation. This option changes neither the frozen source
of an earlier attempt nor the original experiment deadline/spending allowance.

Direct test execution honors the captured CTest working directory (or its
default build directory), rejects directories outside that K's build, and
records the actual child directory. This is necessary for relative sibling tools.
Two actual nonsquare application-test failures are retained only for their
exact unsupported-BZ signatures; explicit diagnostic smokes substitute for them.
The complete suite must not be described as wholly green for those builds.

Test names also overstate some coverage. `test_face_groups_parity` runs real
face-encoding GPU kernels for empty/overflow fixtures and 100 nonempty tiles,
comparing face indices, roots and representatives with CPU calculations. Its
additional whole-face-payload comparison is unwired and skipped.
`test_port_sort_collision` runs the real GPU sort/pack kernel on 101 fixtures.
`test_full_tileop_parity` exercises CPU fixtures and CLI mismatch diagnostics,
but its 1024-tile GPU byte comparison is unwired and skipped. The selected build
also leaves the GPU comparison APIs disabled in `test_k3k4_parent_parity` and
`test_dense_remap_adversarial`. Preserve their pending-API messages; do not report
all selected tests as production GPU parity. Actual campaign execution and
independent manifested sample regeneration remain separate evidence.

Nonsquare rows retain runtime override provenance and canonical `REJECT`.
External Python boundary checks and independent samples are separate diagnostics.
The single allowlisted K26 positive quota failure remains a failed manifested
audit; a separate unmanifested regeneration can report debug-only agreement.
K36 audits require the requested sample/proof grades. Profile pairs are timing
observations, not accepted audit/certificate substitutes. Completion of all 19
executions does not imply paper acceptance of all rows.

Any unexpected integrity, checker, verdict, build, or resource failure stops the
remaining queue conservatively. The runner does not patch or retry automatically.
The operator may preserve the failed evidence, diagnose the cause, reproduce and
test a narrow operational fix, commit it, verify a fresh packet, and retry when
the user's explicit authorization permits it. The current experiment goal
authorizes operational fixes and retries within the original **$1.50 across all
attempts**, one-hour bundle limit and 90-minute rental deadline. A retry does not
reset an existing deadline or grant a fresh spending allowance. Check the actual
remaining time and all-attempt spend before admitting it. This authorization does
not permit weakening mathematical acceptance or changing a scientific case to
manufacture success.

Each attempt keeps its own frozen source SHA, packet hash, output directory and
outcome. A later code or documentation commit does not change the recorded source
of an already deployed packet. Conservative stopping can reduce independent-family
coverage; completed evidence is retained. Missing budget skips optional work
explicitly, and a pair can remain incomplete if its second member reaches the
minute-50 start cutoff.

Watch atomic `result.json`, append-only `events.jsonl`, per-row `row.json`,
`observer.jsonl`, process logs/resources, and `configuration-evidence/`. Closed
row files are ready for incremental operator-side transfer. Sealing produces
`UNIQUE_RUN_ID.evidence.tar.gz`, its external SHA256, and internal `SHA256SUMS`;
build products are excluded but copied configuration/failure evidence remains.
If sealing is interrupted, preserve the raw directory and mark the partial
archive unusable until independently verified. Source archive hash, image and
rental identity should accompany the operator's local evidence packet.

Preparation checks (no CUDA):

```bash
python3 -B -m unittest discover -s verification/postflight -p 'test_broad_reentry.py'
```

Local tests verify failure/deadline/grade contracts; cold builds and scientific
outputs remain real-host gates.
