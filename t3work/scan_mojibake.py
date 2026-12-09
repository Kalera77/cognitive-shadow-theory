#!/usr/bin/env python3
"""Scratch: scan the repo for replacement characters in changed files."""

from __future__ import annotations

import subprocess
from pathlib import Path

repo = Path("/mnt/d/finaction-guard")
changed = subprocess.run(
    ["git", "-C", str(repo), "diff", "--name-only"],
    capture_output=True,
    text=True,
    check=False,
).stdout.split()

bad = []
for name in changed:
    path = repo / name
    if not path.is_file():
        continue
    text = path.read_text(encoding="utf-8", errors="replace")
    if "\ufffd" in text:
        lines = [i + 1 for i, line in enumerate(text.splitlines()) if "\ufffd" in line]
        bad.append((name, lines[:5]))
print("files with U+FFFD:", bad if bad else "none")
