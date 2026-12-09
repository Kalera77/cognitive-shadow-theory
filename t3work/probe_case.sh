#!/usr/bin/env bash
set -u
cd /mnt/d/cognitive-shadow-theory/t3work || exit 1
export PATH=/opt/tlaps/bin:$PATH
tlapm --threads 1 --toolbox 0 0 CaseProbe.tla > /tmp/caseprobe.out 2>&1
echo "exit=$?"
python3 /mnt/d/cognitive-shadow-theory/t3work/laps_status.py /tmp/caseprobe.out
python3 /mnt/d/cognitive-shadow-theory/t3work/laps_failed_goals.py /tmp/caseprobe.out | head -10
