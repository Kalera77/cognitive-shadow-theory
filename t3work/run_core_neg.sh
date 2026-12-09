cd /mnt/d/finaction-guard || exit 1
PYTHONPATH=src python3 scripts/t3_core_negatives.py --checker formal/t3/core_check
echo "exit=$?"
