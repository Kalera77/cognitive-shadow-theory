#!/usr/bin/env bash
# Scratch: does stdout being a pipe change TLAPS results?
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
echo "--- to file ---"
tlapm --threads 1 --toolbox 0 0 -I specs specs/TraceConformanceProof.tla \
  > /tmp/tc_file.out 2>&1
echo "exit_file=$?"
echo "--- to pipe ---"
tlapm --threads 1 --toolbox 0 0 -I specs specs/TraceConformanceProof.tla \
  2>&1 | cat > /tmp/tc_pipe.out
echo "exit_pipe=${PIPESTATUS[0]}"
echo "--- failures file ---"
python3 /mnt/d/cognitive-shadow-theory/t3work/laps_fails.py /tmp/tc_file.out
echo "--- failures pipe ---"
python3 /mnt/d/cognitive-shadow-theory/t3work/laps_fails.py /tmp/tc_pipe.out
