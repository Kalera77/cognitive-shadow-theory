#!/usr/bin/env bash
# Scratch: definitive run without the fingerprint cache.
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
tlapm --nofp --threads 1 --toolbox 0 0 -I specs specs/TraceConformanceProof.tla \
  > /tmp/tc_nofp.out 2>&1
echo "exit=$?"
python3 /mnt/d/cognitive-shadow-theory/t3work/laps_fails.py /tmp/tc_nofp.out
