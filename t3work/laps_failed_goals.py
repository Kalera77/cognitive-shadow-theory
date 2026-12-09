#!/usr/bin/env python3
"""Scratch: list failed-obligation goals from a TLAPS toolbox log."""

from __future__ import annotations

import re
import sys

SUCCESS = {"proved", "trivial"}
blocks: dict[int, list[dict[str, str]]] = {}
block: dict[str, str] | None = None
for raw in open(sys.argv[1], encoding="utf-8", errors="replace"):
    line = raw.strip()
    if line == "@!!BEGIN":
        block = {}
    elif line == "@!!END":
        if block is not None and block.get("type") == "obligation" and "id" in block:
            blocks.setdefault(int(block["id"]), []).append(block)
        block = None
    elif block is not None and line.startswith("@!!"):
        key, _, value = line[3:].partition(":")
        if key:
            block[key] = value

failed = [
    b
    for attempts in blocks.values()
    if not any(a.get("status") in SUCCESS for a in attempts)
    for b in [attempts[-1]]
]
print(f"failed ids: {len(failed)}")
for b in failed:
    provers = ",".join(a.get("prover", "?") for a in blocks[int(b["id"])])
    obl = b.get("obl", "")
    m = re.search(r"PROVE\s+(.{0,110})", obl.replace("\n", " "), re.S)
    print(f"{b['id']:>5} {b.get('loc','')} [{provers}] {m.group(1) if m else obl[:100]}")
