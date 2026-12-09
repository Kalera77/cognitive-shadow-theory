#!/usr/bin/env bash
# Scratch: capture failures with their goals.
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
tlapm -I specs "$1" > /tmp/laps_out.txt 2>&1
echo "exit=$?"
grep -nE "Error:|Failed|failed|timeout|status" /tmp/laps_out.txt | head -40
echo "--- failed goals ---"
awk '/^Error: Failed to prove/{print NR": FAILED GOAL"}' /tmp/laps_out.txt | head
