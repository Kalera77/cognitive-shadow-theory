#!/usr/bin/env bash
set -u
cd /mnt/d/finaction-guard/formal/t3 || exit 1
ocamlc -c T3TraceChecker.mli 2> /tmp/ocaml1.err || { echo "mli failed"; cat /tmp/ocaml1.err; exit 1; }
ocamlc -c T3TraceChecker.ml 2> /tmp/ocaml2.err || { echo "ml failed"; cat /tmp/ocaml2.err; exit 1; }
ocamlc -o trace_check T3TraceChecker.cmo trace_cli.ml 2> /tmp/ocaml3.err || { echo "link failed"; cat /tmp/ocaml3.err; exit 1; }
echo "trace_check built"

# Lightweight package shim: the full package __init__ pulls pydantic_settings,
# which is irrelevant for the pure trace validator.
rm -rf /tmp/t3shim
mkdir -p /tmp/t3shim/finaction_guard/core
: > /tmp/t3shim/finaction_guard/__init__.py
: > /tmp/t3shim/finaction_guard/core/__init__.py
cp /mnt/d/finaction-guard/src/finaction_guard/core/t3_trace.py /tmp/t3shim/finaction_guard/core/
cp /mnt/d/finaction-guard/src/finaction_guard/core/t3_stage.py /tmp/t3shim/finaction_guard/core/

cd /mnt/d/finaction-guard || exit 1
PYTHONPATH=/tmp/t3shim python3 scripts/t3_trace_diff.py --trace tests/fixtures/t3_trace_v1.json --ocaml formal/t3/trace_check
echo "diff exit=$?"
