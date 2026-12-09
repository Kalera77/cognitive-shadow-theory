#!/usr/bin/env python3
"""Scratch: run tlapm exactly as tlaps_obligations.py does and report."""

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
print("lines:", len(text.splitlines()))
print("failed markers:", text.count("status:failed"))
print("proved markers:", text.count("status:proved"))
for line in text.splitlines():
    if "status:failed" in line or "reason:" in line:
        print(line)
