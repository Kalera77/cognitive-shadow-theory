#!/usr/bin/env bash
set -e
rm -rf /tmp/dbg
mkdir -p /tmp/dbg
cp /mnt/d/finaction-guard/formal/t3/T3CoreInterface.vo /tmp/dbg/
python3 - <<'PY'
src = open('/mnt/d/finaction-guard/formal/t3/T3CoreImpl.v', encoding='utf-8').read()
marker = '  - intros Hs.\n'
idx = src.index(marker)
out = src[:idx] + marker + '    Show.\n' + src[idx+len(marker):]
open('/tmp/dbg/T3CoreImpl.v', 'w', encoding='utf-8').write(out)
PY
cd /tmp/dbg
coqc T3CoreImpl.v 2>&1 | head -40
