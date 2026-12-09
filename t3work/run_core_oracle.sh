#!/usr/bin/env bash
# Scratch: run the oracle wiring test against the WSL-built core_check.
set -u
cd /mnt/d/finaction-guard || exit 1
export PYTHONPATH=/mnt/d/finaction-guard/src:/mnt/d/finaction-guard
python3 scripts/t3_core_oracle.py --checker formal/t3/core_check
