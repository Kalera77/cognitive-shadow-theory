#!/usr/bin/env python3
"""Scratch: inspect the block sequence for a failing obligation."""

from __future__ import annotations

import subprocess

cmd = [
    "tlapm",
    "--threads",
    "1",
    "--toolbox",
    "0",
    "0",
    "-I",
    "specs",
    "specs/TraceConformanceProof.tla",
]
run = subprocess.run(cmd, capture_output=True, text=True, timeout=1800, cwd="/mnt/d/finaction-guard")
text = run.stdout + run.stderr
print("exit:", run.returncode)
blocks: list[dict[str, str]] = []
block: dict[str, str] | None = None
for raw in text.splitlines():
    line = raw.strip()
    if line == "@!!BEGIN":
        block = {}
    elif line == "@!!END":
        if block is not None and block.get("type") == "obligation":
            blocks.append(block)
        block = None
    elif block is not None and line.startswith("@!!"):
        key, _, value = line[3:].partition(":")
        if key:
            block[key] = value

ids = {b.get("id") for b in blocks}
print("distinct ids:", len(ids), "blocks:", len(blocks))
for oid in sorted(ids, key=lambda x: int(x or 0)):
    bl = [b for b in blocks if b.get("id") == oid]
    statuses = [b.get("status") for b in bl]
    if "proved" not in statuses and "trivial" not in statuses:
        print("---- id", oid, statuses)
        for b in bl:
            print("   ", {k: b.get(k) for k in ("status", "prover", "reason", "already")})
        break
