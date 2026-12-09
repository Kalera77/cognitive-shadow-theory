#!/usr/bin/env bash
# Scratch: rebuild only the extracted checker CLI from the current .ml.
set -u
cd /mnt/d/finaction-guard/formal/trace || exit 1
rm -f trace_conf_check *.cmi *.cmo
ocamlc -c TraceConformance.mli && ocamlc -c TraceConformance.ml || exit 1
ocamlc -o trace_conf_check TraceConformance.cmo trace_conf_cli.ml || exit 1
echo "CLI: OK"
printf 'recv:alice allow executed\n' | ./trace_conf_check; echo "no-connector exit=$?"
printf 'recv:alice allow start:- connector executed\n' | ./trace_conf_check; echo "with-connector exit=$?"
