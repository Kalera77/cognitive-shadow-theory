#!/usr/bin/env python3
"""Scratch: list failed TLAPS obligations with a one-line goal summary."""

from __future__ import annotations

import re
import sys

path = sys.argv[1]
text = open(path, encoding="utf-8", errors="replace").read()
chunks = text.split("Error: Could not prove or check:")
for chunk in chunks[1:]:
    lines = chunk.splitlines()
    where = ""
    m = re.search(r"line (\d+), characters (\d+)-(\d+)", lines[0] if lines else "")
    if m:
        where = m.group(1)
    goals = [ln.strip() for ln in lines if ln.strip().startswith("PROVE ")]
    print(f"line {where}: {goals[-1][:160] if goals else lines[0][:120]}")
