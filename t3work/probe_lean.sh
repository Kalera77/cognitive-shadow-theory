#!/usr/bin/env bash
# Scratch: timed proof of the (leaner) C-008 machine safety module.
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
rm -rf TraceConformanceProof.tlaps
start=$(date +%s)
tlapm --threads 1 --toolbox 0 0 -I specs specs/TraceConformanceProof.tla \
  > /tmp/tc_lean.out 2>&1
echo "exit=$? seconds=$(( $(date +%s) - start ))"
python3 /mnt/d/cognitive-shadow-theory/t3work/laps_fails.py /tmp/tc_lean.out
