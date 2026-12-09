#!/usr/bin/env bash
# Scratch: tlapm with stretched timeouts on one module.
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
tlapm --stretch 10 --toolbox 0 0 -I specs "$1" 2>&1 |
  grep -E "status:|prover:|reason:|count:" | tail -30
