#!/usr/bin/env bash
# Scratch: what is inside the TLAPS install and is z3 installable?
set -u
echo "--- /opt/tlaps ---"
ls /opt/tlaps
echo "--- lib ---"
ls /opt/tlaps/lib 2>/dev/null | head
echo "--- find provers ---"
find /opt/tlaps -maxdepth 4 -type f \( -name "z3*" -o -name "zenon*" -o -name "isabelle*" -o -name "ls4*" \) 2>/dev/null | head -20
echo "--- tlaps config ---"
cat /opt/tlaps/lib/tlaps/defs.tlaps 2>/dev/null | head -20 || true
export PATH=/opt/tlaps/bin:$PATH
tlapm --version
echo "--- z3 candidate ---"
ls /usr/bin/z3 /usr/local/bin/z3 2>/dev/null || echo "no z3"
command -v apt-get >/dev/null && echo "apt available"
