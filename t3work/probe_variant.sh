#!/usr/bin/env bash
# Scratch: run the variant probe against the built proof modules.
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
tlapm --threads 1 --toolbox 0 0 -I specs specs/ProbeVariant.tla > /tmp/probev.out 2>&1
echo "exit=$?"
python3 /mnt/d/cognitive-shadow-theory/t3work/laps_status.py /tmp/probev.out
python3 /mnt/d/cognitive-shadow-theory/t3work/laps_failed_goals.py /tmp/probev.out | head -8
