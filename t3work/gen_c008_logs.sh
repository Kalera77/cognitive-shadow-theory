#!/usr/bin/env bash
# Scratch: generate the C-008 TLAPS obligation logs, then verify all logs.
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
export PYTHONPATH=/mnt/d/finaction-guard/src:/mnt/d/finaction-guard
python3 scripts/tlaps_obligations.py --proof specs/TraceConformanceProof.tla \
  --include specs --out specs/logs || exit 1
python3 scripts/tlaps_obligations.py \
  --proof specs/TraceConformanceRefinementProof.tla \
  --include specs --out specs/logs || exit 1
head -10 specs/logs/TraceConformanceProof.obligations.log
head -10 specs/logs/TraceConformanceRefinementProof.obligations.log
python3 scripts/tlaps_obligations.py --check specs/logs
