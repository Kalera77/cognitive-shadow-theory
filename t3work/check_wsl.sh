#!/usr/bin/env bash
set -u
SRC=/mnt/d/cognitive-shadow-theory/t3work
DST=/tmp/t3build
rm -rf "$DST"
mkdir -p "$DST"
cp "$SRC"/T3CoreInterface.v "$SRC"/T3CoreImpl.v "$SRC"/T3TraceChecker.v "$SRC"/T3TraceLink.v "$DST"/
cd "$DST" || exit 1
coqc -v | head -1
status=0
for f in T3CoreInterface T3CoreImpl T3TraceChecker T3TraceLink; do
  coqc "$f".v 2> "$DST/$f.err"
  rc=$?
  echo "$f exit=$rc"
  if [ "$rc" -ne 0 ]; then
    status=1
    tail -15 "$DST/$f.err"
  fi
done
if [ "$status" -ne 0 ]; then
  echo "BUILD FAILED"
  exit 1
fi
echo "--- admitted check ---"
grep -nE 'Admitted|admit|Axiom|Parameter' T3TraceLink.v || echo "none"
echo "--- coqchk ---"
coqchk T3TraceLink.vo > coqchk.out 2>&1
echo "coqchk exit=$?"
tail -4 coqchk.out
