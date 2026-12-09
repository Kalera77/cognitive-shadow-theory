#!/usr/bin/env bash
# Scratch: prove just the refinement module and regenerate its log.
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
export PYTHONPATH=/mnt/d/finaction-guard/src:/mnt/d/finaction-guard
python3 scripts/tlaps_obligations.py \
  --proof specs/TraceConformanceRefinementProof.tla \
  --include specs --out specs/logs
head -9 specs/logs/TraceConformanceRefinementProof.obligations.log
