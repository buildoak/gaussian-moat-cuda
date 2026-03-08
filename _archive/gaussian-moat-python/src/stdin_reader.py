"""Streaming stdin parser for lines formatted as: a b norm."""

from __future__ import annotations

import sys
from collections.abc import Iterator


def primes_from_stdin(chunk_size: int = 1 << 20) -> Iterator[tuple[int, int, int]]:
    """Yield ``(a, b, norm)`` triples from stdin."""
    read = sys.stdin.buffer.read
    pending = b""

    while True:
        chunk = read(chunk_size)
        if not chunk:
            break
        pending += chunk
        lines = pending.split(b"\n")
        pending = lines.pop()

        for line in lines:
            if not line:
                continue
            parts = line.split()
            if len(parts) >= 3:
                try:
                    yield int(parts[0]), int(parts[1]), int(parts[2])
                except ValueError:
                    continue

    if pending:
        parts = pending.split()
        if len(parts) >= 3:
            try:
                yield int(parts[0]), int(parts[1]), int(parts[2])
            except ValueError:
                pass
