#!/usr/bin/env bash
cd /mnt/d/cognitive-shadow-theory/t3work/coq318
for f in T3Tsv T3CoreImpl T3TraceChecker T3TraceLink; do
  if coqchk -silent $f.vo >/dev/null 2>&1; then echo "CHK OK $f"; else echo "CHK FAIL $f"; fi
done
echo "ocamlc: $(command -v ocamlc || echo none)"
coqc --version | head -1
