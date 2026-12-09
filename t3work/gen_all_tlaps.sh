#!/usr/bin/env bash
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
for p in specs/ApprovalLifecycleProof.tla specs/DecisionProof.tla specs/AuditChainProof.tla specs/IdempotencyProof.tla; do
  python3 scripts/tlaps_obligations.py --proof "$p" --include specs --out specs/logs || echo "FAILED $p"
done
for p in specs/t3/T3RefinementProof.tla specs/t3/T3ConcreteRefinement.tla specs/t3/T3PayloadProof.tla; do
  python3 scripts/tlaps_obligations.py --proof "$p" --include specs/t3 --out specs/logs || echo "FAILED $p"
done
echo "--- files ---"
ls -la specs/logs/*.obligations.log
