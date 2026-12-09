#!/usr/bin/env python3
"""Scratch: fix the mangled em dash in docs/T3_ROLLOUT.md."""

from pathlib import Path

path = Path("/mnt/d/finaction-guard/docs/T3_ROLLOUT.md")
text = path.read_text(encoding="utf-8", errors="replace")
text = text.replace("the validator became stricter \ufffd invariants", "the validator became stricter: invariants")
path.write_text(text, encoding="utf-8")
print("fixed")
