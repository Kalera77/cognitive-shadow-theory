#!/usr/bin/env bash
# Scratch: can the SMT backend alone discharge the C-008 obligations?
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
rm -rf TraceConformanceProof.tlaps
time tlapm --method smt --threads 1 --toolbox 0 0 -I specs \
  specs/TraceConformanceProof.tla > /tmp/tc_smt.out 2>&1
echo "exit=$?"
python3 /mnt/d/cognitive-shadow-theory/t3work/laps_fails.py /tmp/tc_smt.out
