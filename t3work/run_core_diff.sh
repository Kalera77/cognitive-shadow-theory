#!/usr/bin/env bash
cd /mnt/d/finaction-guard || exit 1
PYTHONPATH=src python3 scripts/t3_core_diff.py --checker formal/t3/core_check 2>&1 | tail -3
