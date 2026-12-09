#!/usr/bin/env bash
# Scratch: stability of the generated C-008 proof under a stretched SMT budget.
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
for i in 1 2; do
  echo "=== run $i (stretch $1) ==="
  tlapm --threads 1 --stretch "$1" --toolbox 0 0 -I specs \
    specs/TraceConformanceProof.tla > "/tmp/tc_stretch_$i.out" 2>&1
  echo "exit=$?"
  python3 /mnt/d/cognitive-shadow-theory/t3work/laps_fails.py "/tmp/tc_stretch_$i.out"
done
