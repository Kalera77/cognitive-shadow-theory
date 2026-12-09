#!/usr/bin/env bash
# Scratch: native compile the extracted checkers from the existing extraction
# (skips coqc; used to test the image quickly).
set -euo pipefail
cd /mnt/d/finaction-guard || exit 1
(cd formal/t3 && ocamlopt -c T3Tsv.mli && ocamlopt -c T3Tsv.ml \
  && ocamlopt -c T3TraceChecker.mli && ocamlopt -c T3TraceChecker.ml \
  && ocamlopt -o trace_check T3Tsv.cmx T3TraceChecker.cmx trace_cli.ml \
  && ocamlopt -c T3CoreImpl.mli && ocamlopt -c T3CoreImpl.ml \
  && ocamlopt -o core_check T3Tsv.cmx T3CoreImpl.cmx core_cli.ml)
(cd formal/trace && ocamlopt -c TraceConformance.mli && ocamlopt -c TraceConformance.ml \
  && ocamlopt -o trace_conf_check TraceConformance.cmx trace_conf_cli.ml)
mkdir -p deploy/bin
cp formal/t3/core_check formal/t3/trace_check formal/trace/trace_conf_check deploy/bin/
chmod 0755 deploy/bin/core_check deploy/bin/trace_check deploy/bin/trace_conf_check
file deploy/bin/core_check deploy/bin/trace_check deploy/bin/trace_conf_check
echo "--- smoke (host) ---"
./deploy/bin/trace_conf_check <<< 'recv:alice allow start:- connector executed'
./deploy/bin/core_check < tests/fixtures/t3_core_s2.tsv | cut -c1-40
