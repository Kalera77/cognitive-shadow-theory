#!/usr/bin/env bash
# Scratch: probe the TLAPS prover backends.
set -u
ls /opt/tlaps/bin
export PATH=/opt/tlaps/bin:$PATH
for tool in z3 cvc4 zenon isabelle tlapm; do
  printf '%s: ' "$tool"
  command -v "$tool" || echo MISSING
done
z3 --version 2>/dev/null || true
