#!/usr/bin/env bash
# Scratch: retry the C-008 TLAPS evidence generation until a clean run.
#
# The local WSL VM is small; Isabelle fallbacks randomly time out. A clean run
# means every obligation was proved, which is what the committed log records.
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
export PYTHONPATH=/mnt/d/finaction-guard/src:/mnt/d/finaction-guard
for attempt in 1 2 3 4 5; do
  echo "=== attempt $attempt ==="
  ok=1
  for module in TraceConformanceProof TraceConformanceRefinementProof; do
    python3 scripts/tlaps_obligations.py --proof "specs/$module.tla" \
      --include specs --out specs/logs || ok=0
  done
  if [ "$ok" = "1" ]; then
    echo "CLEAN RUN"
    python3 scripts/tlaps_obligations.py --check specs/logs
    exit 0
  fi
done
echo "no clean run"
exit 1
