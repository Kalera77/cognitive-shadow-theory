#!/usr/bin/env bash
# Scratch: does the bundled z3 run, and what does TLAPS actually try?
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
echo "--- z3 direct ---"
/opt/tlaps/lib/tlaps/bin/z3 --version 2>&1 | head -3
echo "exit=$?"
cat > /tmp/smt_probe.smt2 <<'EOF'
(declare-const x Int)
(assert (and (> x 3) (< x 2)))
(check-sat)
EOF
/opt/tlaps/lib/tlaps/bin/z3 /tmp/smt_probe.smt2 2>&1 | head -3
echo "--- toy theorem ---"
cat > /tmp/Toy.tla <<'EOF'
---- MODULE Toy ----
EXTENDS Naturals, TLAPS
VARIABLES x
vars == <<x>>
Init == x = 0
Next == x' = x + 1
Spec == Init /\ [][Next]_vars
THEOREM Spec => [](x >= 0)
PROOF
  <1>1. Init => x >= 0
    BY DEF Init
  <1>2. x >= 0 /\ [Next]_vars => x' >= 0
    BY DEF Next, vars
  <1> QED
    BY <1>1, <1>2, PTL DEF Spec
====
EOF
tlapm --toolbox 0 0 -I /tmp /tmp/Toy.tla 2>&1 | grep -E "@!!(type|status|prover|reason)" | head -40
