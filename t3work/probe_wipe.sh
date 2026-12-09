#!/usr/bin/env bash
# Scratch: wipe TLAPS fingerprint caches and re-prove both C-008 modules.
set -u
cd /mnt/d/finaction-guard || exit 1
rm -rf TraceConformanceProof.tlaps TraceConformanceRefinementProof.tlaps
export PATH=/opt/tlaps/bin:$PATH
for f in TraceConformanceProof TraceConformanceRefinementProof; do
  echo "=== $f ==="
  tlapm --threads 1 --toolbox 0 0 -I specs "specs/$f.tla" > "/tmp/$f.out" 2>&1
  echo "exit=$?"
  python3 /mnt/d/cognitive-shadow-theory/t3work/laps_fails.py "/tmp/$f.out"
done
