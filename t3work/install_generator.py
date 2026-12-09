#!/usr/bin/env python3
"""Scratch: install the C-008 proof generator into the repo and check it reproduces the file."""

from __future__ import annotations

import subprocess
from pathlib import Path

repo = Path("/mnt/d/finaction-guard")
source = Path("/mnt/d/cognitive-shadow-theory/t3work/gen_c008.py")
target = repo / "scripts" / "gen_trace_conformance_proof.py"

text = source.read_text(encoding="utf-8")
old_doc_start = text.index('"""')
old_doc_end = text.index('"""', old_doc_start + 3) + 3
new_doc = '''"""Generate specs/TraceConformanceProof.tla (the C-008 TLAPS proof).

The proof is generated: one small obligation per action and invariant is what
the SMT backend can discharge, while a monolithic ``BY DEF`` times out, and an
18-invariant x 17-action case split is not hand-maintainable.

Usage (from the repo root):

    python scripts/gen_trace_conformance_proof.py
    # then re-prove and regenerate the evidence log:
    PATH=/opt/tlaps/bin:$PATH \\
      python scripts/tlaps_obligations.py --proof specs/TraceConformanceProof.tla \\
        --include specs --out specs/logs

Keep INVARIANTS and ACTIONS in sync with specs/TraceConformance.tla: the
generator does not parse the spec, it emits the proof for the definitions named
here (an invariant added to the spec without adding it here is simply not
proved).
"""'''
text = new_doc + text[old_doc_end:]
text = text.replace('REPO = Path("/mnt/d/finaction-guard")', 'REPO = Path(__file__).resolve().parents[1]')
target.write_text(text, encoding="utf-8")
print(f"wrote {target}")

run = subprocess.run(
    ["python3", "scripts/gen_trace_conformance_proof.py"],
    cwd=repo,
    capture_output=True,
    text=True,
    check=False,
)
print(run.stdout.strip(), run.stderr.strip())
diff = subprocess.run(
    ["git", "-C", str(repo), "diff", "--stat", "specs/TraceConformanceProof.tla"],
    capture_output=True,
    text=True,
    check=False,
)
print("diff:", diff.stdout.strip() or "none (identical)")
