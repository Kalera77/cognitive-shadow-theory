#!/usr/bin/env bash
set -u
cd /mnt/d/finaction-guard/formal/t3 || exit 1
coqc T3Tsv.v || exit 1
coqc T3CoreImpl.v || exit 1
coqc T3TraceChecker.v || exit 1
ocamlc -c T3Tsv.mli || exit 1
ocamlc -c T3Tsv.ml || exit 1
ocamlc -c T3TraceChecker.mli || exit 1
ocamlc -c T3TraceChecker.ml || exit 1
ocamlc -o trace_check T3Tsv.cmo T3TraceChecker.cmo trace_cli.ml || exit 1
ocamlc -c T3CoreImpl.mli || exit 1
ocamlc -c T3CoreImpl.ml || exit 1
ocamlc -o core_check T3Tsv.cmo T3CoreImpl.cmo core_cli.ml || exit 1
echo "OCAML BUILD: OK"
