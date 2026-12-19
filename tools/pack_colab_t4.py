"""Prepare one offline Colab diagnostic from the committed K=36 sources."""
import argparse
import base64
import lzma
from hashlib import sha256
from io import BytesIO
from pathlib import Path
import subprocess
import tarfile

ROOT = Path(__file__).resolve().parents[1]
CPU = 'tiles-maxxing/cpp-campaign-v2'
GPU = 'tiles-maxxing/cuda-campaign-v2-sqrt-36'
LB = 'tiles-maxxing/lb-source-propagation/src'
FILES = {
    'LICENSE', f'{GPU}/CMakeLists.txt', f'{CPU}/CMakeLists.txt',
    f'{CPU}/scripts/bz_check.py', f'{CPU}/scripts/bz_config.json',
    f'{GPU}/scripts/check_tile_capture.py',
    *(f'{LB}/{unit}.cpp' for unit in (
        'detector_band_handoff', 'diagnostic_telemetry', 'source_propagation',
        'tileop_port_stream', 'tileop_static_reach')),
}
PREFIXES = tuple(f'{root}/{folder}/' for root in (CPU, GPU)
                 for folder in ('include', 'src', 'apps')) + (f'{GPU}/tests/',)

# nlohmann/json v3.11.3 single_include/nlohmann. region.h uses the forward declarations.
HEADERS = {
    'json.hpp': '9bea4c8066ef4a1c206b2be5a36302f8926f7fdc6087af5d20b417d0cf103ea6',
    'json_fwd.hpp': '5cefbba751baf5243033fd894c70be9b37103d64b3d3a959e4173197d71137b9',
}
CMAKE = b"""add_library(nlohmann_json INTERFACE)
target_include_directories(nlohmann_json SYSTEM INTERFACE "${CMAKE_CURRENT_SOURCE_DIR}/include")
add_library(nlohmann_json::nlohmann_json ALIAS nlohmann_json)
"""


def git(*args):
    return subprocess.check_output(['git', *args], cwd=ROOT)


def payload(commit, header):
    files = {'json/CMakeLists.txt': CMAKE}
    for name, digest in HEADERS.items():
        data = (header if name == 'json.hpp' else header.with_name(name)).read_bytes()
        if sha256(data).hexdigest() != digest:
            raise ValueError(f'Expected nlohmann/json v3.11.3 single_include/nlohmann/{name}')
        files[f'json/include/nlohmann/{name}'] = data

    for entry in git('ls-tree', '-rz', commit, '--', 'LICENSE', CPU, GPU, LB).split(b'\0'):
        if not entry:
            continue
        meta, path = entry.decode().split('\t', 1)
        if path not in FILES and not (path.startswith(PREFIXES)
                                       and path.endswith(('.cpp', '.cu', '.h', '.cuh', '.hpp'))):
            continue
        mode, kind, oid = meta.split()
        if kind != 'blob' or mode not in ('100644', '100755'):
            raise ValueError(f'Expected a regular file at {path}')
        files[path] = git('cat-file', 'blob', oid)
    if missing := FILES.difference(files):
        raise ValueError(f'Missing committed sources: {sorted(missing)}')

    buf = BytesIO()
    with tarfile.open(fileobj=buf, mode='w') as archive:
        for name, data in sorted(files.items()):
            info = tarfile.TarInfo(name)
            info.size = len(data)
            archive.addfile(info, BytesIO(data))
    return lzma.compress(buf.getvalue(), preset=6)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--json-header', required=True, type=Path)
    parser.add_argument('--output', required=True, type=Path)
    parser.add_argument('--source-commit', default='HEAD',
                        help='Git revision for kernel sources when repeating a previous run')
    args = parser.parse_args()
    commit = git('rev-parse', '--verify', '--end-of-options',
                 args.source_commit + '^{commit}').decode().strip()
    bundle = payload(commit, args.json_header)
    digest = sha256(bundle).hexdigest()
    script = (ROOT / 'tools/colab_t4_job.py').read_text(encoding='utf-8')
    probe = (ROOT / 'tools/colab_t4_smoke.py').read_text(encoding='utf-8')
    for key, value in [("'__PROBE__'", repr(probe)), ('__SOURCE_SHA__', commit), ('__PAYLOAD_SHA__', digest),
                       ('__PACKED_ARCHIVE__', base64.b64encode(bundle).decode('ascii'))]:
        if script.count(key) != 1:
            parser.error(f'Expected exactly one {key} in job template')
        script = script.replace(key, value)
    compile(script, str(args.output), 'exec')
    with args.output.open('x', encoding='utf-8') as output:
        output.write(script)
    print(f'Source {commit}, archive {digest} ({len(bundle)} bytes), job {args.output}')


if __name__ == '__main__':
    main()
