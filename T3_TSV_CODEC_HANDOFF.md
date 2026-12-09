# T3 TSV codec — handoff (gap closed)

> Текущее состояние продукта и следующие шаги — в
> `T3_HARDENING_HANDOFF_2026-12-08.md`. Этот файл описывает только
> завершённый инкремент с TSV-кодеком.

## 1. Repo and state

```text
Repo:    D:\finaction-guard   (WSL: /mnt/d/finaction-guard)
Branch:  docs/sync-2026-12-04
HEAD:    8df883e  docs(plan): record splitter completeness and line roundtrip evidence
Status:  clean; ahead of origin/docs/sync-2026-12-04 by 19 commits; not pushed
```

New commits on top of `cc5d1d8`:

```text
8df883e docs(plan): record splitter completeness and line roundtrip evidence
6b22db9 feat(t3): prove TSV splitter completeness and line roundtrips
```

## 2. What is proved now

Everything listed in the previous handoff **plus** the previously open gap:

`formal/t3/T3Tsv.v` (splitter completeness):

```text
no_tab / all_no_tab
safe_string_no_tab            safe_string s = true -> no_tab s = true
no_tab_render_stage/_bool     rendered stage (<=8) and bool are tab-free
append_char_cons              (a ++ c) ++ rest = a ++ (c :: rest)
split_aux_app_acc             split_aux s cur acc = acc ++ split_aux s cur nil
split_aux_acc                 split_aux s "" acc = acc ++ split_tab s
split_aux_no_tab              no_tab f -> split_aux f cur acc = acc ++ ((cur ++ f) :: nil)
split_tab_safe                no_tab f -> split_tab f = f :: nil
split_aux_append_tab          no_tab f -> split_aux (f ++ "\t" ++ s) ...
split_append_tab_safe         no_tab f -> split_tab (f ++ "\t" ++ s) = f :: split_tab s
all_no_tab_app                all_no_tab (a ++ b) = all_no_tab a && all_no_tab b
join_fields_cons              rest <> nil -> join_fields (f :: rest) = f ++ "\t" ++ join_fields rest
split_join_fields_safe        fs <> nil -> all_no_tab fs -> split_tab (join_fields fs) = fs
split_exact_join              split_exact s n = Some fs  from  join_fields fs = s + arity n
```

`formal/t3/T3CoreImpl.v` (line roundtrip):

```text
all_no_tab_render_state_fields / all_no_tab_render_event_fields
all_no_tab_render_core_fields
parse_render_core_line   safe_state s -> stage s <= 8 -> safe_event e -> e.stage <= 8 ->
                         parse_core_line (render_core_line s e) = Some (s, e)
```

`formal/t3/T3TraceChecker.v` (line roundtrip):

```text
all_no_tab_render_event_fields / all_no_tab_render_events
all_no_tab_render_trace_fields
parse_render_trace_line   (16 hypotheses, same shape as parse_render_trace_fields)
                          parse_trace_line (render_trace_line t) = Some t
```

Proofs are `Admitted`/`Axiom`-free; `coqchk` checks T3Tsv/T3CoreImpl/T3TraceChecker/
T3TraceLink. The TSV parser is now sound **and** complete: the OCaml boundary can no
longer lose or invent fields.

## 3. How the proof was actually built (previous plan was wrong)

The "exact next patch" in the previous handoff (§4, `hd_string`/`tl_string` +
`split_aux_spec`) **does not compile**. Its `rewrite app_assoc` in the tab branch
fails:

```text
Error: Found no subterm matching "(?M ++ ?M ++ ?M)%list"
```

Two independent reasons, both worth knowing:

```text
1. Since Coq 8.18 the direction of `app_assoc` is reversed:
   app_assoc : l ++ m ++ n = (l ++ m) ++ n   (so use `rewrite <- app_assoc`
   to go from (l ++ m) ++ n to l ++ (m ++ n)).  `app_assoc_reverse` is the
   deprecated old name.
2. `split_tab (String c rest)` cannot be produced by a local `assert` whose
   statement is not syntactically reachable — the `change`-free workaround in
   the old plan still left a goal the rewrite could not see.
```

The approach that works avoids `hd`/`tl` entirely: prove the accumulator law
`split_aux_app_acc`, then the tab-free segment lemmas, then induct over the field
list (`join_fields_cons` keeps `join_fields` folded so `split_append_tab_safe`
matches syntactically).

Version-specific gotchas hit while porting between Rosq 9.0 and Coq 8.18:

```text
- 8.18 `simpl` unfolds `render_event_fields`/`render_state_fields` and then
  reduces `app`, so `rewrite all_no_tab_app` finds no `all_no_tab (?a ++ ?b)`.
  Fix: `change (all_no_tab (app ...) = true)` before the rewrite.
- 8.18 `rewrite` does not unfold `parse_core_line`/`parse_trace_line` to reach the
  `split_exact ... 23/96` subterm.  Fix: `unfold parse_core_line.` first.
- `-q` twice (repo `addopts = "-q"` plus a manual `-q`) suppresses pytest's
  summary line; the run still exits 0 but prints no "N passed" counts.
```

## 4. Build and test

WSL Coq 8.18 is authoritative (CI uses it):

```bash
cd /mnt/d/finaction-guard/formal/t3
coqc T3Runtime.v && coqc T3Payload.v && coqc T3CoreInterface.v
coqc T3Tsv.v && coqc T3CoreImpl.v && coqc T3TraceChecker.v && coqc T3TraceLink.v
coqchk -silent T3Tsv.vo T3CoreImpl.vo T3TraceChecker.vo T3TraceLink.vo
```

Plain `coqc` finds sibling modules via the current directory; `-Q . ""` is not
needed (and `-Q` with an empty root silently failed to bind under 8.18).

OCaml (matches CI):

```bash
ocamlc -c T3Tsv.mli && ocamlc -c T3Tsv.ml
ocamlc -c T3TraceChecker.mli && ocamlc -c T3TraceChecker.ml
ocamlc -o trace_check T3Tsv.cmo T3TraceChecker.cmo trace_cli.ml
ocamlc -c T3CoreImpl.mli && ocamlc -c T3CoreImpl.ml
ocamlc -o core_check T3Tsv.cmo T3CoreImpl.cmo core_cli.ml
```

Scratch helpers (outside repo, Windows workspace):

```text
D:\cognitive-shadow-theory\t3work\final_trace_build.sh   clean Coq+OCaml build in the repo
D:\cognitive-shadow-theory\t3work\test_codec.sh          core canonical/negatives + 24-case trace diff
D:\cognitive-shadow-theory\t3work\build318.sh            rebuild staged copies under WSL 8.18
D:\cognitive-shadow-theory\t3work\coq\assemble.ps1       reassemble the three modified .v files
D:\cognitive-shadow-theory\t3work\coq\my_block.v         splitter block
D:\cognitive-shadow-theory\t3work\coq\extra_tsv.v        no_tab/safe_string/render helpers
D:\cognitive-shadow-theory\t3work\coq\core_block.v       core line roundtrip
D:\cognitive-shadow-theory\t3work\coq\trace_block.v      trace line roundtrip
```

Windows Rocq 9.0 (scratch only) needs the bin dir on `PATH`, otherwise `coqc.exe`
dies with `0xC0000135` (DLL not found):

```powershell
$env:ROCQLIB = "C:\Rocq-Platform~9.0~2025.08\lib\coq"
$env:PATH = "C:\Rocq-Platform~9.0~2025.08\bin;$env:PATH"
```

Result of the last runs (`6b22db9`):

```text
Coq 8.18 (WSL):      7 modules exit 0; coqchk OK; assumptions: none
Rocq 9.0.1 (Win):    same three changed files compile; coqchk OK
OCaml build:         T3Tsv/T3CoreImpl/T3TraceChecker .cmo + core_check/trace_check
Codec tests:         canonical core 8/8; empty pin rejected; arity/stage/bool exit 2
Differential:        24/24 Python<->Coq verdicts agree
pytest (.venv):      827 passed, 25 skipped
```

## 5. Git / push

AGENTS.md requires `D:\entropy-shield\scripts\ci_push_lock.py --acquire
"<repo>: <branch>: <purpose>"` before `git push` (cooldown 15 min/repo), release
after CI. Branch is 19 commits ahead and **not pushed**; a push triggers Formal
(T3 chain + differential) and, for `main`, the Python CI.

Generated artefacts are ignored (`T3Tsv.ml/.mli`, `T3CoreImpl.ml/.mli`,
`T3TraceChecker.ml/.mli`, `*.cmi`, `*.cmo`, `*.vo`, `core_check`,
`trace_check`). Do not commit them.

## 6. Trusted residual after completion

```text
- native OCaml input line (trailing CR strip) and process boundary;
- JSON parser (not verified);
- AIA/HSM/Ed25519/GOST validity (only signature presence/equality in T3);
- Python execution semantics (T3 uses translation validation, not Python proof).
```

The TSV parser TCB is closed: parse is sound and complete for every rendered
record. Nothing above is removed by this work.
