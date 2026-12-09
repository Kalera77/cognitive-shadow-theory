#!/usr/bin/env bash
# Scratch: TLC over the C-008 trace machine and its abstraction lemmas.
set -u
cd /mnt/d/finaction-guard || exit 1
java -cp tla2tools.jar tlc2.TLC -config specs/TraceConformance.cfg \
  specs/TraceConformance.tla || exit 1
java -cp tla2tools.jar tlc2.TLC -config specs/TraceConformanceRefinement.cfg \
  specs/TraceConformanceRefinement.tla || exit 1
