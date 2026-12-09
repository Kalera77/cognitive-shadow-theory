#!/usr/bin/env bash
# Scratch: verbose tlapm on a single proof module.
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
tlapm -I specs "$1" 2>&1 | tail -60
