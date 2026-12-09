cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
echo "=== summary ==="
tlapm --summary -I specs specs/DecisionProof.tla 2>&1 | tail -20
echo "=== verbose ==="
tlapm --verbose -I specs specs/DecisionProof.tla 2>&1 | grep -iE "obligation|proved|failed|status" | head -20
