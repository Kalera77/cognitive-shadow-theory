#!/usr/bin/env bash
# Scratch: lemma-level summary of one proof module.
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
tlapm --summary -I specs "$1" 2>&1 | tail -40
