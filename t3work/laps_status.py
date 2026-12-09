#!/usr/bin/env python3
"""Scratch: per-obligation final status from a (possibly partial) TLAPS log."""

from __future__ import annotations

import sys

SUCCESS = {"proved", "trivial"}
attempts: dict[int, list[str]] = {}
block: dict[str, str] | None = None
for raw in open(sys.argv[1], encoding="utf-8", errors="replace"):
    line = raw.strip()
    if line == "@!!BEGIN":
        block = {}
    elif line == "@!!END":
        if block is not None and block.get("type") == "obligation" and "id" in block:
            attempts.setdefault(int(block["id"]), []).append(block.get("status", "?"))
        block = None
    elif block is not None and line.startswith("@!!"):
        key, _, value = line[3:].partition(":")
        if key:
            block[key] = value

total = len(attempts)
proved = sum(1 for v in attempts.values() if any(s in SUCCESS for s in v))
failed = [oid for oid, v in attempts.items() if not any(s in SUCCESS for s in v)]
print(f"ids={total} proved={proved} pending_or_failed={len(failed)}")
print("attempt stats:", {s: sum(v.count(s) for v in attempts.values()) for s in ("proved", "trivial", "failed", "to be proved", "being proved")})
