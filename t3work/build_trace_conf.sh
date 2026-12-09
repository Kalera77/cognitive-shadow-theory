#!/usr/bin/env bash
# Scratch: build the Coq trace checker, check assumptions, extract, build CLI.
set -u
cd /mnt/d/finaction-guard/formal/trace || exit 1
rm -f TraceConformance.vo TraceConformance.vok TraceConformance.vos \
      TraceConformance.glob .TraceConformance.aux TraceConformance.ml \
      TraceConformance.mli trace_conf_check *.cmi *.cmo
coqc TraceConformance.v || { echo "COQC FAILED"; exit 1; }
echo "coqc: OK"
coqchk -silent TraceConformance.vo || { echo "COQCHK FAILED"; exit 1; }
echo "coqchk: OK"
grep -nE '^\s*(Admitted|Axiom|Parameter)\b' TraceConformance.v && echo "AXIOM FOUND" || echo "assumptions: none"
ocamlc -c TraceConformance.mli && ocamlc -c TraceConformance.ml || { echo "EXTRACTION BUILD FAILED"; exit 1; }
ocamlc -o trace_conf_check TraceConformance.cmo trace_conf_cli.ml || { echo "CLI BUILD FAILED"; exit 1; }
echo "CLI: OK"
echo "--- smoke ---"
printf 'recv:alice allow start:- executed\n' | ./trace_conf_check; echo "allow exit=$?"
printf 'recv:alice executed\n' | ./trace_conf_check; echo "unauthorized exit=$?"
printf 'recv:alice ask approve:bob:p1 start:p1 executed\n' | ./trace_conf_check; echo "ask exit=$?"
printf 'recv:alice allow revoke start:-\n' | ./trace_conf_check; echo "revoked exit=$?"
printf 'audit:1:0 audit:2:0\n' | ./trace_conf_check; echo "audit-gap exit=$?"
printf 'bogus\n' | ./trace_conf_check; echo "malformed exit=$?"
