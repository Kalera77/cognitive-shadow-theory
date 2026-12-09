cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
tlapm --verbose -I specs specs/DecisionProof.tla > /tmp/decv.log 2>&1; echo "exit=$?"
grep -n "obligation 1 " /tmp/decv.log | head -3
sed -n "1,40p" /tmp/decv.log
echo "=== tail ==="
tail -15 /tmp/decv.log
