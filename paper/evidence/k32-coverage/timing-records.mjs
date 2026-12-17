// Optional import for readers with the historical campaign directory.
import {createHash} from 'node:crypto';
import {readdirSync, readFileSync} from 'node:fs';
import {join} from 'node:path';
import assert from 'node:assert/strict';
const base = process.argv[2];
assert(base, 'Usage: node timing-records.mjs path/to/sampled-audits');
const rows = {};
for (const name of readdirSync(base).sort().filter(f => f.endsWith('.profile.json'))) {
  const data = readFileSync(join(base, name));
  const p = JSON.parse(data);
  const {radii, region, early_exit_enabled, early_exit_taken, telemetry_level, verdict,
         tiles, overflow_counters, host_tileop_counters} = p;
  rows[name] = {
    sha256: createHash('sha256').update(data).digest('hex'),
    radii, region, early_exit_enabled, early_exit_taken, telemetry_level, verdict,
    command: p.command.filter(arg => ['--chunk-size=200000', '--no-early-exit'].includes(arg)),
    tiles, overflow_counters, host_tileop_counters,
    device: {name: p.device.name}, build: {commit: p.build.commit, cuda_arch: p.build.cuda_arch},
    timings_seconds: {total: p.timings_seconds.total},
    cuda_stage_timings_seconds: {k1_sieve: p.cuda_stage_timings_seconds.k1_sieve, mr: p.cuda_stage_timings_seconds.mr},
    stats_v2: {tile_samples_written: p.stats_v2.tile_samples_written},
    bz: {override_used: p.bz.override_used, checked: p.bz.checked}
  };
}
assert.equal(Object.keys(rows).length,6);
console.log(JSON.stringify(rows,null,2));
