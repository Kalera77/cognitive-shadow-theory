#!/usr/bin/env bash
# Scratch: test the main-theorem assembly variants quickly.
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
python3 /mnt/d/cognitive-shadow-theory/t3work/gen_probe.py
tlapm --threads 1 --toolbox 0 0 -I specs specs/MainProbe.tla > /tmp/mainprobe.out 2>&1
echo "exit=$?"
python3 /mnt/d/cognitive-shadow-theory/t3work/laps_status.py /tmp/mainprobe.out
python3 /mnt/d/cognitive-shadow-theory/t3work/laps_failed_goals.py /tmp/mainprobe.out | head -5
