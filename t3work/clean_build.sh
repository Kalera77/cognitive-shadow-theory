#!/usr/bin/env bash
set -u
cd /mnt/d/finaction-guard/formal/t3 || exit 1
rm -f T3*.vo T3*.vok T3*.vos T3*.glob T3*.aux
coqc -v | head -1
status=0
for f in T3Runtime T3Payload T3CoreInterface T3CoreImpl T3TraceChecker T3TraceLink; do
  coqc "$f".v 2> "/tmp/clean_$f.err"
  rc=$?
  echo "$f exit=$rc"
  if [ "$rc" -ne 0 ]; then
    status=1
    tail -20 "/tmp/clean_$f.err"
  fi
done
if [ "$status" -ne 0 ]; then
  echo "CLEAN BUILD FAILED"
  exit 1
fi
echo "--- assumptions ---"
grep -nE 'Admitted|Axiom|Parameter' T3TraceLink.v || echo "none in T3TraceLink.v"
echo "--- coqchk ---"
coqchk T3TraceLink.vo > /tmp/clean_coqchk.out 2>&1
echo "coqchk exit=$?"
tail -2 /tmp/clean_coqchk.out
