#!/usr/bin/env bash
set -u
cd /mnt/d/finaction-guard/formal/t3 || exit 1
coqc T3Tsv.v || { echo "coqc T3Tsv failed"; exit 1; }
ocamlc -c T3Tsv.mli || exit 1
ocamlc -c T3Tsv.ml || exit 1
ocamlc -c TsvCompat.ml || exit 1
ocamlc -c T3CoreImpl.mli || exit 1
ocamlc -c T3CoreImpl.ml || exit 1
ocamlc -c T3TraceChecker.mli || exit 1
ocamlc -c T3TraceChecker.ml || exit 1
ocamlc -o core_check T3Tsv.cmo TsvCompat.cmo T3CoreImpl.cmo core_cli.ml || exit 1
ocamlc -o trace_check T3Tsv.cmo TsvCompat.cmo T3TraceChecker.cmo trace_cli.ml || exit 1
echo "build OK"
