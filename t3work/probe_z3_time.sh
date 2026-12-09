#!/usr/bin/env bash
# Scratch: time the bundled z3 startup and a trivial query.
set -u
Z=/opt/tlaps/lib/tlaps/bin/z3
echo "--- trivial query ---"
time $Z /tmp/smt_probe.smt2
echo "--- tlapm one obligation (stretch 1) ---"
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
time tlapm -I specs /mnt/d/cognitive-shadow-theory/t3work/Diag2.tla 2>&1 | tail -3
