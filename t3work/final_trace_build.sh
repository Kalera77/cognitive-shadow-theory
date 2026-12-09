#!/usr/bin/env bash
set -u
cd /mnt/d/finaction-guard/formal/t3 || exit 1
rm -f T3*.vo T3*.vok T3*.vos T3*.glob T3*.aux
status=0
for f in T3Runtime T3Payload T3CoreInterface T3Tsv T3CoreImpl T3TraceChecker T3TraceLink T3TraceBridge; do
  coqc "$f".v 2> "/tmp/trace_$f.err"
  rc=$?
  echo "$f exit=$rc"
  if [ "$rc" -ne 0 ]; then status=1; tail -12 "/tmp/trace_$f.err"; fi
done
if [ "$status" -ne 0 ]; then echo "COQ FAILED"; exit 1; fi
grep -nE 'Admitted|Axiom|Parameter' T3Tsv.v T3CoreImpl.v T3TraceChecker.v T3TraceBridge.v || echo "assumptions: none"
for f in T3Tsv T3CoreImpl T3TraceChecker T3TraceLink T3TraceBridge; do
  coqchk -silent "$f".vo || { echo "coqchk $f failed"; exit 1; }
done
echo "coqchk: OK"
ocamlc -c T3Tsv.mli || exit 1
ocamlc -c T3Tsv.ml || exit 1
ocamlc -c T3TraceChecker.mli || exit 1
ocamlc -c T3TraceChecker.ml || exit 1
ocamlc -o trace_check T3Tsv.cmo T3TraceChecker.cmo trace_cli.ml || exit 1
ocamlc -c T3CoreImpl.mli || exit 1
ocamlc -c T3CoreImpl.ml || exit 1
ocamlc -o core_check T3Tsv.cmo T3CoreImpl.cmo core_cli.ml || exit 1
echo "OCAML BUILD: OK"
