#!/usr/bin/env bash
# Scratch: full tlapm trace for the trace-machine safety proof.
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
tlapm -v -I specs specs/TraceConformanceProof.tla 2>&1 | tail -80
