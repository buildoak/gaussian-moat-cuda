# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Repeat both joins of the two saved weighted frontiers without rebuilding any tile."""
import gzip
import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory

from join import merge

if not __debug__ or sys.byteorder != 'little':
    raise SystemExit('Use a little-endian host and keep assertions enabled.')

base = Path(__file__).resolve().parent
with TemporaryDirectory() as tmp:
    output = Path(tmp)
    frontiers = []
    for side in ('left', 'right'):
        (output / side).mkdir()
        for name in ('census.json', 'frontier.bin'):
            with gzip.open(base / side / (name + '.gz')) as stream:
                (output / side / name).write_bytes(stream.read())
        frontiers.append(output / side / 'frontier.bin')
    result = merge(*frontiers)
    expected = json.loads((base / 'joined.json').read_bytes())
    for key, value in result.items():
        if key != 'elapsed_s':
            assert expected[key] == value, key
    print('Join reproduced, including', result['seam_unions'], 'unions', flush=True)
    subprocess.run([sys.executable, '-B', base / 'rounds.py', *frontiers, base / 'joined.json',
                    base / 'recovery.json', output / 'levels'], check=True)
    for name, original in [('chain.json', base), ('rounds.csv', base.parents[2] / 'diagrams/data')]:
        assert (output / 'levels' / name).read_bytes() == (original / name).read_bytes()
    print('PASS (two joins, all 15 levels and the last chain)')
