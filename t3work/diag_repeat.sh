#!/usr/bin/env bash
# Scratch: is the TLAPS failure deterministic?
set -u
cd /mnt/d/cognitive-shadow-theory/t3work || exit 1
export PATH=/opt/tlaps/bin:$PATH
for i in 1 2 3; do
  echo "=== run $i ==="
  tlapm -I /mnt/d/finaction-guard/specs Diag.tla 2>&1 |
    grep -E "^(Proved|Failed|Obligation)|obligation" | tail -8
  echo "exit=$?"
done
