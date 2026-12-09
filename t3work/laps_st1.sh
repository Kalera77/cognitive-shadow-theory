#!/usr/bin/env bash
# Scratch: run one proof module single-threaded and report statuses.
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
tlapm --threads 1 --toolbox 0 0 -I specs "$1" > /tmp/laps_st1.txt 2>&1
echo "exit=$?"
python3 /mnt/d/cognitive-shadow-theory/t3work/laps_fails.py /tmp/laps_st1.txt
