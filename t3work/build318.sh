#!/usr/bin/env bash
set -u
cd /mnt/d/cognitive-shadow-theory/t3work/coq318
rm -f *.vo *.glob *.aux
coqc --version | head -1
fail=0
for f in T3Runtime T3Payload T3CoreInterface T3Tsv T3CoreImpl T3TraceChecker T3TraceLink; do
  if coqc -q $f.v; then echo "OK $f"; else echo "FAIL $f"; fail=1; fi
done
exit $fail
