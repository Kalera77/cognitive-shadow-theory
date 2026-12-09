#!/usr/bin/env bash
set -u
cd /mnt/d/finaction-guard/formal/t3 || exit 1
coqc -v | head -1
status=0
for f in T3Runtime T3Payload T3CoreInterface T3CoreImpl T3TraceChecker T3TraceLink; do
  coqc "$f".v 2> "/tmp/$f.err"
  rc=$?
  echo "$f exit=$rc"
  if [ "$rc" -ne 0 ]; then
    status=1
    tail -20 "/tmp/$f.err"
  fi
done
if [ "$status" -ne 0 ]; then
  echo "BUILD FAILED"
  exit 1
fi
coqchk T3TraceLink.vo > /tmp/coqchk.out 2>&1
echo "coqchk exit=$?"
tail -3 /tmp/coqchk.out
