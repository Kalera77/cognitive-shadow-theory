#!/usr/bin/env python3
"""Scratch: write a valid S1->S2 core record fixture for the image smoke test."""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path("/mnt/d/finaction-guard/scripts")))

from t3_core_diff import _action, _event_fields, _Signer, _state_fields  # noqa: E402

from finaction_guard.core.t3_semantics import T3Runtime  # noqa: E402
from finaction_guard.core.t3_stage import T3Stage  # noqa: E402


def main() -> None:
    action = _action()
    runtime = T3Runtime(action)
    s1 = runtime.advance(T3Stage.S1_DISCOVER, action, signer=_Signer())
    s2 = runtime.advance(T3Stage.S2_RESOLVE, action, signer=_Signer())
    line = "\t".join(_state_fields(s1) + _event_fields(s2))
    target = Path("/mnt/d/finaction-guard/tests/fixtures/t3_core_s2.tsv")
    target.write_text(line + "\n", encoding="utf-8")
    print(f"wrote {target} ({len(line.split(chr(9)))} fields)")


if __name__ == "__main__":
    main()
