#!/usr/bin/env bash
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
tlapm -I specs specs/DecisionProof.tla > /tmp/dec.log 2>&1; echo "exit=$?"
wc -l /tmp/dec.log
grep -nE "obligation|Obligation|proved|failed|Status" /tmp/dec.log | head -20
