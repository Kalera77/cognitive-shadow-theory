#!/usr/bin/env python3
"""Scratch: drop the duplicated Coq evidence row from PROJECT_PLAN."""

from pathlib import Path

path = Path("/mnt/d/finaction-guard/PROJECT_PLAN.md")
text = path.read_text(encoding="utf-8")
dup = (
    "| 2026-12-08 | work | Coq `formal/trace/TraceConformance.v` (8.18, WSL) | "
    "coqc + coqchk clean; 19 step lemmas + `step_safety`/`run_safety`/`accept_*`; "
    "assumptions: none |\n"
)
if dup in text:
    text = text.replace(dup, "", 1)
    path.write_text(text, encoding="utf-8")
    print("removed duplicate row")
else:
    print("not found")
