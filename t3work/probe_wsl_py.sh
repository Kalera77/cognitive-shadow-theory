#!/usr/bin/env bash
# Scratch: probe the WSL python environment used for repo differentials.
set -u
cd /mnt/d/finaction-guard || exit 1
python3 -V
python3 - <<'PY'
import sys
print("exe:", sys.executable)
try:
    import finaction_guard
    print("pkg:", finaction_guard.__file__)
except Exception as exc:  # noqa: BLE001
    print("pkg missing:", exc)
for mod in ("pytest", "jsonschema", "hypothesis", "cryptography"):
    try:
        m = __import__(mod)
        print(mod, getattr(m, "__version__", "?"))
    except Exception as exc:  # noqa: BLE001
        print(mod, "missing:", exc)
PY
