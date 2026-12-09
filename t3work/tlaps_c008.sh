#!/usr/bin/env bash
# Scratch: TLAPS proofs for the C-008 trace machine.
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
export PYTHONPATH=/mnt/d/finaction-guard/src:/mnt/d/finaction-guard
python3 scripts/tlaps_obligations.py --proof specs/TraceConformanceProof.tla \
  --include specs --out specs/logs || exit 1
python3 scripts/tlaps_obligations.py \
  --proof specs/TraceConformanceRefinementProof.tla \
  --include specs --out specs/logs || exit 1
cat specs/logs/TraceConformanceProof.obligations.log
cat specs/logs/TraceConformanceRefinementProof.obligations.log
