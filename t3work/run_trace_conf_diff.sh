#!/usr/bin/env bash
# Scratch: Python validator vs extracted Coq trace checker.
set -u
cd /mnt/d/finaction-guard || exit 1
export PYTHONPATH=/mnt/d/finaction-guard/src:/mnt/d/finaction-guard
python3 scripts/trace_conformance_diff.py \
  --checker formal/trace/trace_conf_check --max-examples "${1:-100}"
