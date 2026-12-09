#!/usr/bin/env bash
set -u
cd /mnt/d/finaction-guard || exit 1
rm -rf /tmp/t3shim && mkdir -p /tmp/t3shim/finaction_guard/core
: > /tmp/t3shim/finaction_guard/__init__.py
: > /tmp/t3shim/finaction_guard/core/__init__.py
cp src/finaction_guard/core/t3_trace.py src/finaction_guard/core/t3_stage.py src/finaction_guard/core/json_canonical.py /tmp/t3shim/finaction_guard/core/
PYTHONPATH=/tmp/t3shim python3 scripts/t3_trace_fuzz.py --ocaml formal/t3/trace_check --max-examples 120
echo "fuzz exit=$?"
PYTHONPATH=/tmp/t3shim python3 scripts/t3_trace_diff.py --trace tests/fixtures/t3_trace_v1.json --ocaml formal/t3/trace_check | tail -2
echo "diff exit=$?"
