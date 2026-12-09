#!/usr/bin/env python3
"""Scratch: repair mangled em dashes introduced by PowerShell writes."""

from pathlib import Path

for name in (
    "/mnt/d/cognitive-shadow-theory/T3_HARDENING_SESSION_2026-12-09.md",
    "/mnt/d/finaction-guard/docs/T3_TRACE_CONFORMANCE.md",
):
    path = Path(name)
    text = path.read_text(encoding="utf-8", errors="replace")
    fixed = (
        text.replace("as the machine \ufffd invariants", "as the machine: invariants")
        .replace("\ufffd invariants", ": invariants")
        .replace("\ufffd", "-")
    )
    if fixed != text:
        path.write_text(fixed, encoding="utf-8")
        print(f"fixed {path}")
    else:
        print(f"clean {path}")
