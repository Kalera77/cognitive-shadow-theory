#!/usr/bin/env bash
# Scratch: TLAPS method help.
set -u
export PATH=/opt/tlaps/bin:$PATH
tlapm --method help 2>&1 | head -30
