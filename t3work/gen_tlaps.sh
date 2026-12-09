#!/usr/bin/env bash
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
python3 scripts/tlaps_obligations.py --proof specs/DecisionProof.tla --include specs --out /tmp/tlapslogs
echo "--- head ---"
head -14 /tmp/tlapslogs/DecisionProof.obligations.log
echo "--- check ---"
python3 scripts/tlaps_obligations.py --check /tmp/tlapslogs
