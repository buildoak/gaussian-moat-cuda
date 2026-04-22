#!/usr/bin/env python3
import argparse
import csv
import os
import re
import subprocess
import sys
import time
from pathlib import Path

BIN = Path('/root/cuda-campaign-v2-sqrt-36-current/build-k36-sm89/campaign_main_cuda')
ROOT = Path('/root/hard-negative-sweep')
RESULTS = ROOT / 'results_current.tsv'
STATUS = ROOT / 'status_current.tsv'
LOGDIR = ROOT / 'logs'
SNAPDIR = ROOT / 'snapshots'

PHASES = {
    'p1': [(r, 'SPANNING') for r in range(50_000_000, 78_000_000, 250_000)],
    'p2': [(r, 'SPANNING') for r in range(79_000_000, 80_015_782 + 1, 1_000)],
    'p3': [(80_015_782, 'SPANNING'), (80_015_790, 'MOAT')],
    'p4': [(r, 'MOAT') for r in range(80_016_000, 85_000_000 + 1, 1_000_000)],
}

COUNTER_KEYS = [
    'k1_cand_overflow_count',
    'k4_prime_overflow_count',
    'k4_group_overflow_count',
    'k5_port_overflow_count',
]

def parse_output(text):
    verdict_match = re.search(r'^VERDICT:\s*(\S+)', text, re.M)
    total_match = re.search(r'TIMING:.*?t_total=([0-9.]+)s', text)
    parsed = {
        'verdict': verdict_match.group(1) if verdict_match else 'PARSE_ERROR',
        'runtime_s': total_match.group(1) if total_match else '',
    }
    for key in COUNTER_KEYS:
        m = re.search(r'^\s*' + re.escape(key) + r':\s*(\d+)', text, re.M)
        parsed[key] = int(m.group(1)) if m else -1
    return parsed

def ensure_results_header():
    if not RESULTS.exists() or RESULTS.stat().st_size == 0:
        with RESULTS.open('w', newline='') as f:
            w = csv.writer(f, delimiter='\t')
            w.writerow(['radius', 'verdict', 'overflow_k1', 'overflow_k4', 'runtime_s'])
        with STATUS.open('w', newline='') as sf:
            sw = csv.writer(sf, delimiter='\t')
            sw.writerow(['phase', 'radius', 'verdict', 'expected', 'overflow_k1', 'overflow_k4', 'overflow_k4_group', 'overflow_k5', 'runtime_s', 'status'])

def append_row(row):
    with RESULTS.open('a', newline='') as f:
        w = csv.writer(f, delimiter='\t')
        w.writerow(row)
        f.flush()
        os.fsync(f.fileno())

def run_one(phase, radius, expected, out_to_devnull=False):
    out_path = '/dev/null' if out_to_devnull else str(SNAPDIR / f'snapshot_R{radius}.bin')
    cmd = [str(BIN), '--k-sq', '36', '--r-inner', str(radius), '--r-outer', str(radius + 8192), '--region', 'full-octant', '--out', out_path]
    t0 = time.time()
    proc = subprocess.run(cmd, cwd=str(BIN.parent), text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    wall = time.time() - t0
    text = proc.stdout
    (LOGDIR / f'{phase}_R{radius}.log').write_text(text)
    parsed = parse_output(text)
    overflow_k4 = parsed['k4_prime_overflow_count'] + parsed['k4_group_overflow_count']
    overflow_sum = parsed['k1_cand_overflow_count'] + overflow_k4 + parsed['k5_port_overflow_count']
    ok = (proc.returncode == 0 and parsed['verdict'] == expected and overflow_sum == 0)
    status = 'PASS' if ok else f'FAIL_rc{proc.returncode}'
    runtime_s = parsed['runtime_s'] or f'{wall:.3f}'
    append_row([radius, parsed['verdict'], parsed['k1_cand_overflow_count'], overflow_k4, runtime_s])
    with STATUS.open('a', newline='') as sf:
        sw = csv.writer(sf, delimiter='\t')
        sw.writerow([phase, radius, parsed['verdict'], expected, parsed['k1_cand_overflow_count'], overflow_k4, parsed['k4_group_overflow_count'], parsed['k5_port_overflow_count'], runtime_s, status])
    print(f'{phase}\t{radius}\t{parsed["verdict"]}\texpected={expected}\toverflow_sum={overflow_sum}\truntime_s={runtime_s}\t{status}', flush=True)
    return ok

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('phases', nargs='+', choices=list(PHASES.keys()) + ['all'])
    ap.add_argument('--devnull-snapshots', action='store_true')
    ap.add_argument('--limit', type=int, default=0)
    args = ap.parse_args()
    ROOT.mkdir(exist_ok=True)
    LOGDIR.mkdir(exist_ok=True)
    SNAPDIR.mkdir(exist_ok=True)
    if not BIN.exists():
        raise SystemExit(f'missing binary: {BIN}')
    ensure_results_header()
    phases = ['p1', 'p2', 'p3', 'p4'] if 'all' in args.phases else args.phases
    failures = 0
    count = 0
    for phase in phases:
        for radius, expected in PHASES[phase]:
            if args.limit and count >= args.limit:
                return 2 if failures else 0
            if not run_one(phase, radius, expected, out_to_devnull=args.devnull_snapshots):
                failures += 1
            count += 1
    return 1 if failures else 0

if __name__ == '__main__':
    sys.exit(main())
