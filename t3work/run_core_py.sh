#!/usr/bin/env bash
# Scratch: repo Python differentials against the WSL-built extracted CLIs.
set -u
cd /mnt/d/finaction-guard || exit 1
export PYTHONPATH=/mnt/d/finaction-guard/src:/mnt/d/finaction-guard
python3 scripts/t3_core_diff.py --checker formal/t3/core_check || exit 1
python3 scripts/t3_core_negatives.py --checker formal/t3/core_check || exit 1
