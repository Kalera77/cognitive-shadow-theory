#!/usr/bin/env bash
# Scratch: dump every obligation attempt (not just the last) for one module.
set -u
cd /mnt/d/finaction-guard || exit 1
export PATH=/opt/tlaps/bin:$PATH
tlapm --toolbox 0 0 -I specs "$1" 2>&1 |
  awk '/@!!BEGIN/{inb=1;blk=""} inb{blk=blk $0 "\n"} /@!!END/{inb=0; if (blk ~ /type:obligation/) print blk "---"}'
