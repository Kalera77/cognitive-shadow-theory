#!/usr/bin/env bash
# Scratch: tlapm options.
set -u
export PATH=/opt/tlaps/bin:$PATH
tlapm --help 2>&1 | head -60
