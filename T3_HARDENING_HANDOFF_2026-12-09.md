# T3 hardening — handoff (2026-12-09, end of session)

**Repo:** `D:\finaction-guard` (WSL `/mnt/d/finaction-guard`)
**Branch:** `docs/sync-2026-12-04`
**HEAD:** `5b6c7a7` — clean, synced with origin
**CI:** Formal #86 success (tla, coq, tlaps, image); CI #111 success
**Python:** 908 passed, 36 skipped; `ruff check .` clean

This document replaces `T3_HARDENING_HANDOFF_2026-12-08.md` for the "what is
next" part. Read §1–§3 first, then §7 for the plan.

> **Update, 2026-12-09 (later): the branch was merged and the two open items of
> §7 moved on.** `docs/sync-2026-12-04` is merged into `main` (PR #74,
> `66e420e`); the local branch is stale, work from `main`. The core→trace
> bridge of §7 N1 is **proved** (`96925d5`, `formal/t3/T3TraceBridge.v`,
> C-008 evidence updated), the stand soak ran 60/60 with `trace_rejected=0`
> (`0f6a858`), and the client parsing bug (empty trailing state fields) is
> fixed (`9449469`). The **verifier contract (variant A)** from
> `docs/T3_ENFORCE_READINESS.md` §2.1 is implemented in **PR #75**
> (`feat/t3-verifier-body`, `3057ef3`): `core_check --verify-body` passes the
> exact S6 signed bytes as `CMD RECORD_PATH < BODY>`, with a reference adapter
> and a 7/7 drill. Local gate: `make ci` green, 929 passed / 39 skipped, ruff
> clean. Remaining before `trace=enforce`: long soak over a mixed traffic
> profile, restart drill, real AIA/HSM adapter wired to
> `FINACTION_T3_CORE_VERIFIER_COMMAND`. CI note: the self-hosted runner is
> serialised (dependabot branch runs queue ahead of main/PR runs); the hosted
> `Security` job cannot start because of the GitHub billing limit, so the local
> gate and `act` are the source of truth.

---

## 1. State snapshot

```text
branch          docs/sync-2026-12-04 @ 5b6c7a7, working tree clean
Formal CI       #86 success (tla, coq, tlaps, image) on 32784f9
CI              #111 success (Python 3.11/3.12, postgres, contracts, pkcs11, ui)
TLAPS           9 committed logs, 1588 obligations, 0 failed
TLC             TraceConformance: 2169 generated / 348 distinct, 0 errors
Coq             formal/trace/TraceConformance.v: coqc + coqchk clean, no axioms
pytest          908 passed / 36 skipped (Windows .venv)
push lock       free (cooldown 15 min per repo after a push)
```

Commits of this session (on top of `00bdcb1`):

```text
5b6c7a7 chore(formal): commit the C-008 proof generator
11a3b52 docs(plan): record Formal #86 (image job) and CI #111
32784f9 ci(formal): flatten the t3-binaries artifact; require core=enforce for trace=enforce
d4508be feat(deploy): ship the extracted checkers in the image; gate the audit export (C-008)
e773b27 docs(plan): record Formal #84 and CI #110 evidence
4a1e278 ci(formal): compile the extracted trace-checker interface before the module
10ad3d0 feat(t3): make the trace validator the TLA machine (per-step invariants, connector evidence)
fef1e68 feat(t3): real verifier oracle in core_check and trace conformance refinement (C-008)
```

---

## 2. What this session did

### 2.1 P1 — real verifier in the extracted core (`fef1e68`)

`core_check` was Presence-only; it now instantiates the Coq oracle parameter:

```text
formal/t3/T3CoreImpl.v   extraction extended with core_step_v, signature_present
formal/t3/core_cli.ml    core_check [--verify-cmd CMD] [--require-verifier]
```

- `--verify-cmd CMD`: CMD reads the 23-field record on stdin, exit 0 = approved;
  anything else (spawn failure included) = rejected. Fail-closed.
- `--require-verifier`: exit 3 without `--verify-cmd` (no silent fallback).
- Below S6 the core short-circuits (`stage < 6 || ...`), so the oracle is not
  consulted and a verifier outage cannot block S1–S5.
- Service: `FINACTION_T3_CORE_VERIFIER_COMMAND` is appended as
  `--verify-cmd ... --require-verifier`; a verifier without a core command, or
  with `VERIFIED_CORE_MODE=off`, is a startup error.
- Evidence: `scripts/t3_core_oracle.py` (15 cases: tampered signature/hash/key,
  missing/crashing verifier, "not consulted below S6"); tests
  `tests/test_t3_core_oracle.py`, `tests/test_t3_core_verifier_wiring.py`.

Claims: C-012 stays `PROVEN_MODEL`; its limitations now say the CLI defaults to
presence and delegates to the external verifier only with `--verify-cmd`.

### 2.2 C-008 — trace conformance (`fef1e68`, then `10ad3d0`)

Three layers, all machine-checked:

```text
L1 specs/TraceConformance.tla + TraceConformanceProof.tla    Spec => []Safety        (1350 obligations)
   specs/TraceConformanceRefinement.tla + ...Proof.tla       Spec => []ALSafety      (21 obligations)
L2 formal/trace/TraceConformance.v (1553 lines)              exact checker, no axioms
   formal/trace/trace_conf_cli.ml                            token CLI over the extraction
L3 scripts/trace_conformance_diff.py                         Python validator vs extracted checker
```

`Safety` (18 invariants) covers execution gating, executed/executing phase,
begun/connector bookkeeping, single execution, expiry, denial, cancellation,
revocation, approver bookkeeping and two-person separation. The refinement
module projects the machine onto `ApprovalLifecycle` and proves that all six
abstract invariants hold in every reachable state (`ALPhase`, `ALApproved`,
`ALPhaseApproved` handle DENY/REVOKE/CANCEL/re-ask, which AL cannot model).

Second round (`10ad3d0`) made **Python the same accept relation as the machine**:

- `validate_trace` checks the invariants after **every** event (a violation can
  no longer be repaired later);
- `action.executed` / `action.reconciled` require a preceding `connector.called`
  (`ExecutedImpliesConnector`; TLA guards on Settle/Reconcile; Coq
  `inv_exec_connector`);
- the differential has **no delta allowance**: 23 fixed + 500 generated traces,
  exact verdict agreement;
- `_t3_core_states` is a bounded LRU (10k, `_t3_core_state_lookup/_store`),
  eviction falls back to the audit replay (`tests/test_t3_core_state_cache.py`).

Documented limitations (do not re-open without a reason):
Decision!ConnectorCallsConsistent only in the direction `executed =>
connectorCalls = 1` (the converse is false for an in-flight call); two
verdict-neutral state normalisations (DENY clears path, re-ask clears
`approved`/`approver`); trace emission itself is trusted (C-010 stays
NOT_CLAIMED).

### 2.3 Deployment image + read-path gate (`d4508be`, `32784f9`)

Image: the deployment image now contains the enforcement binaries.

```text
deploy/Dockerfile          COPY native core_check/trace_check/trace_conf_check -> /usr/local/bin
scripts/build_t3_binaries.sh   ocamlopt build into deploy/bin (make t3-binaries)
.github/workflows/formal.yml   coq job stages dist-bin/ -> artifact t3-binaries
                               image job: download -> deploy/bin -> docker build -> smoke
deploy/docker-compose.yml      FINACTION_T3_VERIFIED_CORE_COMMAND / TRACE_CHECK_COMMAND
deploy/local-stand/docker-compose.yml   same
```

Read path: `GET /v1/audit/export` validates every action's trace before the
bytes leave the service.

```text
FINACTION_TRACE_CONFORMANCE_MODE=off|shadow|enforce   (default off)
shadow   200 + X-Trace-Conformance: ok|violations=N, X-Trace-Conformance-Actions: a1,a2
enforce  409 {"violations": N, "actions": [{action_id, violation}]}
```

Ordering is restored from the audit hash chain (`_order_trace`): the export is
newest-first and timestamps are not a total order (coarse clocks). Approval
reuse and mandate revocation sets are shared across the export, so cross-action
reuse is caught. MCP `export_audit` goes through the same endpoint.

Gate position decision (`32784f9`): `trace=enforce` now **requires**
`core=enforce` at startup. The S8 gate runs after `connector.called` and
`action.executed`, so it protects the evidence; the pre-side-effect check is the
per-step verified core. A Trace7 prefix checker is deliberately **not** built
(it would duplicate the per-step core). Written up in
`docs/T3_TRACE_CONFORMANCE.md` §8 "Gate position".

---

## 3. File map

### Repo (`D:\finaction-guard`)

```text
specs/
  TraceConformance.tla              the validator machine + Safety + TypeOK (383 lines)
  TraceConformance.cfg              TLC config (Agents = {"alice","bob"})
  TraceConformanceProof.tla         GENERATED per-action/per-invariant proof (2485 lines)
  TraceConformanceRefinement.tla    abstraction map + ALSafety (hand-written)
  TraceConformanceRefinementProof.tla   the two refinement theorems (hand-written)
  TraceConformanceRefinement.cfg    TLC config for ALSafety + TypeOK
  logs/TraceConformance*.obligations.log   committed per-obligation evidence
  README.md                         spec inventory (updated)

formal/trace/
  TraceConformance.v                exact checker + invariants (1553 lines, no axioms)
  trace_conf_cli.ml                 token CLI (input format in its header)

formal/t3/
  T3CoreImpl.v                      extraction now includes core_step_v, signature_present
  core_cli.ml                       --verify-cmd / --require-verifier adapter

scripts/
  gen_trace_conformance_proof.py    regenerates TraceConformanceProof.tla byte-for-byte
  tlaps_obligations.py              TLAPS runner: --threads 1, clears fingerprint cache,
                                    "any successful attempt" per obligation, writes logs
  trace_conformance_diff.py         Python vs extracted checker (no delta allowance)
  t3_core_oracle.py                 verifier-oracle wiring test (15 cases)
  build_t3_binaries.sh              native (ocamlopt) build into deploy/bin

src/finaction_guard/
  formal_trace.py                   the validator (per-step invariants, connector evidence,
                                    validate_export, _order_trace)
  config.py                         T3 rollout settings + startup validation
                                    (trace=enforce requires core=enforce;
                                     trace_conformance_mode;
                                     t3_core_verifier_command)
  core/service.py                   verifier wiring, LRU core-state cache, trace gate
  api/app.py                        export_audit read-path gate

tests/
  test_trace_export_conformance.py  read-path gate (off/shadow/enforce, cross-action reuse)
  test_t3_core_oracle.py            gated on T3_CORE_CHECK
  test_t3_core_verifier_wiring.py   service appends --verify-cmd/--require-verifier
  test_t3_core_state_cache.py       LRU semantics
  test_trace_conformance_coq.py     gated on TRACE_CONF_CHECK
  tests/fixtures/t3_core_s2.tsv     valid 23-field record (image smoke)

docs/
  T3_TRACE_CONFORMANCE.md           C-008: machine, layers, read path, deltas, gate position (269 lines)
  T3_ROLLOUT.md                     rollout order, image prerequisites, re-soak note
  T3_VERIFIED_CORE_INTERFACE.md     CLI contract + oracle
  formal/CLAIMS.yaml                C-008 PROVEN_MODEL, C-012 PROVEN_MODEL, C-010 NOT_CLAIMED
  T3_FORMAL_REFINEMENT.md           oracle section updated

deploy/
  Dockerfile                        bakes the three binaries (COPY fails if absent)
  bin/README.md                     how to produce them (binaries are gitignored)
  docker-compose.yml, local-stand/docker-compose.yml   commands wired, modes off
```

### Workspace scratch (`D:\cognitive-shadow-theory`)

The handoffs and the `t3work/*.sh|*.py|*.ps1` scripts are tracked in this
repository (`cognitive-shadow-theory`, branch `main`); build artefacts, pytest
logs and proof caches are gitignored. The scratch scripts below are convenience
wrappers around the commands in §4.

```text
T3_HARDENING_HANDOFF_2026-12-08.md   previous handoff
T3_HARDENING_SESSION_2026-12-09.md   this session's short log
T3_TSV_CODEC_HANDOFF.md              TSV codec increment
t3work/
  final_trace_build.sh      clean Coq+OCaml build of formal/t3 (build318-style)
  tla_c008.sh               TLC for the two new cfgs
  gen_c008_logs.sh          TLAPS prove + logs for both C-008 modules + --check
  gen_refine_log.sh         TLAPS for the refinement module only
  build_trace_conf.sh       coqc + coqchk + ocamlc + CLI for formal/trace
  rebuild_trace_cli.sh      ocamlc-only rebuild of trace_conf_check
  native_binaries.sh        ocamlopt build + stage into deploy/bin
  run_core_oracle.sh        scripts/t3_core_oracle.py in WSL
  run_trace_conf_diff.sh    scripts/trace_conformance_diff.py in WSL
  gen_core_fixture.py       writes tests/fixtures/t3_core_s2.tsv
  laps_status.py            per-obligation status from a toolbox log
  laps_fails.py             list failed obligations
  laps_failed_goals.py      dump failed obligation goals
  probe_*.sh                TLAPS/z3/isf/pipe diagnostics
  gh_runs.ps1               Actions run/job status via API (token from Credential Manager)
  gh_job_log2.ps1           download the failed job log (text, not zip)
  gh_annotations.ps1        failing check-run annotations
  gh_dispatch_ci.ps1        workflow_dispatch ci.yml
  scan_mojibake.py          U+FFFD scan of changed files
```

---

## 4. Verification playbook

Run everything in WSL unless noted (the Windows `.venv` cannot execute the
Linux binaries, so the gated tests skip there).

```bash
# 1. Coq + OCaml build of formal/t3 (≈2 min)
wsl -e bash /mnt/d/cognitive-shadow-theory/t3work/final_trace_build.sh

# 2. TLC (≈2 s)
wsl -e bash /mnt/d/cognitive-shadow-theory/t3work/tla_c008.sh
#    expect: 2169 generated / 348 distinct, "No error has been found" (twice)

# 3. TLAPS + evidence logs (≈25 min, single-threaded by design)
wsl -e bash /mnt/d/cognitive-shadow-theory/t3work/gen_c008_logs.sh
#    expect: 1350/1350 + 21/21; "TLAPS obligation logs OK: 9 modules, 1588"

# 4. Coq checker + CLI (coqc ≈3 min, coqchk ≈7 min)
wsl -e bash /mnt/d/cognitive-shadow-theory/t3work/build_trace_conf.sh

# 5. Differentials
wsl -e bash /mnt/d/cognitive-shadow-theory/t3work/run_core_oracle.sh       # 15/15
wsl -e bash /mnt/d/cognitive-shadow-theory/t3work/run_trace_conf_diff.sh 200

# 6. Python suite (Windows, ≈3-6 min)
cd D:\finaction-guard && .\.venv\Scripts\python.exe -m pytest -q -p no:warnings
.\.venv\Scripts\python.exe -m ruff check .
```

Image (Docker Desktop must be running):

```powershell
cd D:\finaction-guard
docker build -f deploy/Dockerfile -t finaction-guard:ci .
# smoke: accept / reject / core fixture / --require-verifier (see Formal image job)
```

Regenerating the TLA proof after changing `specs/TraceConformance.tla`:

```bash
python scripts/gen_trace_conformance_proof.py     # then re-run step 3
```

The generator does not read the spec; keep `INVARIANTS` and `ACTIONS` in sync by
hand (an invariant added to the spec but not to the generator is simply not
proved).

---

## 5. CI

```text
.github/workflows/formal.yml
  tla     TLC: Decision, ApprovalLifecycle, AuditChain, Idempotency, T3 x3,
          TraceConformance, TraceConformanceRefinement
  tlaps   TLAPS with per-obligation logs, then --check; timeout 45 min
          (9 modules, 1588 obligations, single-threaded ≈23 min on this host)
  coq     Coq chain + ocamlopt build + Python differentials + t3_core_oracle
          + trace_conformance_diff; uploads artifact t3-binaries (dist-bin/)
  image   needs: coq; downloads t3-binaries, stages deploy/bin, docker build,
          smoke tests inside the image (accept, reject, core fixture,
          --require-verifier = 3, binaries on PATH)
```

- Formal triggers on push touching `specs/**`, `coq/**`, `formal/**`,
  `.github/workflows/formal.yml`.
- `ci.yml` triggers on push to `main` and on PR only: for this branch dispatch it
  manually (`t3work/gh_dispatch_ci.ps1`, POSTs workflow_dispatch).
- Runner: self-hosted `finaction-runner` (container `myoung34/github-runner`,
  `--network host`, docker socket available). `runs-on: ${{ vars.CI_RUNNER ||
  'ubuntu-latest' }}`.
- Push protocol: `python D:\entropy-shield\scripts\ci_push_lock.py --acquire
  "<repo>: <branch>: <purpose>"` → push once → wait for CI → `--release`.
  Cooldown is 15 min per repo: batch commits, and note that when `--acquire`
  prints a cooldown message it did **not** take the lock (do not push anyway).

---

## 6. Pitfalls (learned the hard way)

TLAPS:

- The proof is generated per action and per invariant, then per action there are
  group lemmas (`NextA..NextE`) because a single 18-way disjunction makes the
  SMT backend time out. Do not "simplify" it into one `BY DEF`.
- Always run with `--threads 1`. With the default (many threads) trivial
  obligations randomly time out on this VM and Isabelle fallbacks take 300 s.
- `tlaps_obligations.py` clears the fingerprint cache: TLAPS *replays* cached
  failures instead of retrying them, so one overload timeout used to poison
  every later evidence run.
- An obligation counts as proved if *any* attempt succeeded (TLAPS stops after
  the first success; late failure blocks for the same id are artifacts).
- `--stretch` scales every prover timeout including Isabelle: it makes runs
  slower, not more reliable. Not used.
- `BY DEF Safety` alone is not enough for a conjunction assembly: the individual
  invariant definitions must be in the `DEF` list, otherwise the goal unfolds
  into formulas while the facts stay folded.

Coq / OCaml:

- `coqc` regenerates both `TraceConformance.ml` and `.mli`; `ocamlc -c` the
  `.mli` **before** the `.ml` or you get `Could not find the .cmi file`.
- `ocamlc` produces **bytecode scripts** needing `/usr/bin/ocamlrun`, absent from
  `python:3.12-slim`. The deployment binaries must be built with `ocamlopt`
  (native ELF); `file` on the output confirms it.
- coqchk with native extraction imports takes ≈7 min (it roughly doubled).
- `formal/trace/TraceConformance.v` has 23 `inv_safety` conjuncts: the published
  18 plus 2 audit-chain and 3 auxiliary (path/approval-id) strengthenings.

Image / artifact:

- `upload-artifact` stores paths relative to the common ancestor; uploading
  `formal/t3/core_check` + `formal/trace/...` yields `t3/` and `trace/` in the
  artifact. Stage into `dist-bin/` first (done).
- `deploy/bin` is gitignored except `README.md`; the Dockerfile `COPY` fails
  loudly when the binaries are missing (intended).
- Docker is available inside the runner container; `docker build` works there.

Validator / read path:

- Audit search/export returns **newest-first**; validate in chain order
  (`_order_trace`), not by timestamp.
- `time.time()` is not a total order (Windows ~15.6 ms); do not write tests that
  rely on distinct timestamps from rapid `audit.append` calls.
- `formal_trace.validate_trace` is used by tests, the differential and the
  export gate; the S8 trace gate uses the extracted `trace_check` (T3 Trace8),
  a different machine. Do not conflate them.
- When adding `connector.called` to synthetic "accepted" test traces, it must
  come after `execution.started` (the validator rejects a connector call
  outside an execution attempt).
- PowerShell `Set-Content` without `-Encoding utf8` mangles non-ASCII in docs;
  prefer the editor tools or `python` for file rewrites.

---

## 7. What is next

### P0 — owner only

Revoke the leaked `gho_…` OAuth token (GitHub → Settings → Applications), then
re-login in Git Credential Manager; delete the stale offline runner registration
id 21 (the working one is `fg-linux-docker-2`). Until the token is rotated,
`t3work/gh_*.ps1` keep working; after rotation they will need a fresh credential
(or `gh auth login`).

### N1 — Coq bridge theorem "core acceptance implies check_trace" (1–2 days)

The remaining formal debt of the gate-position decision. Statement:

```text
For events e1..e8 with stages 1..8, if starting from the empty core state every
core_step succeeds over the eight events (each event carrying the trace event's
fields), then T3TraceChecker.check_trace e1..e8 = true.
```

Why it is not "just `BY DEF`": `core_step` compares each event to the canonical
state (`payload_check`/`intro_check`), `check_trace` compares the events to each
other; the bridge is the induction that the state fields are exactly the fields
of the previous event (`advance`), so all pairwise `same` facts follow.

Implementation sketch:

```text
new file formal/t3/T3TraceBridge.v, REQUIRE T3CoreImpl T3TraceChecker
1. to_core_event : TraceEvent -> CoreEvent (stage = 1..8, verified = true,
   field names mapped: intent_id/... , signature -> event_signature)
2. empty_state := the S0 state core_step starts from
3. run the 8 steps explicitly (no induction needed): collect
   all_check s_i e_i = true -> payload_check s_i e_i = true etc.
4. derive the pairwise equalities and non-emptiness check_trace requires
5. Theorem core_steps_imply_check_trace : ... -> check_trace e1..e8 = true
   Extraction untouched; add to _CoqProject/CI coq job and coqchk.
```

Then `docs/T3_TRACE_CONFORMANCE.md` §8 changes from "architectural argument" to
"proved", and `TraceConformanceProof`/CI get one more lemma. Estimated 300–500
lines; the risk is string-equality bookkeeping (use the `nonempty_true`,
`eqb_*` helpers already in T3CoreImpl).

### N2 — shadow soak on the stand, then enforce (1 day + observation window)

Prerequisites: image from §2.3 on the stand (`deploy/local-stand`), PG/Redis/
MinIO/step-ca up; commands wired by compose already.

```text
1. semantics=shadow -> enforce
2. core=shadow      watch finaction_t3_stat{stat="core_shadow_mismatch"} = 0
                    for at least one full settlement cycle
3. core=enforce     watch core_ok grows, core_rejected = 0, core_error = 0,
                    p99 of the S8 stage (one subprocess per stage)
4. trace=shadow     trace_checked grows exactly with settlements,
                    trace_rejected = 0
5. trace=enforce    (startup now requires core=enforce)
```

Rollback: flip the flag and restart (all modes are read at startup). Record the
counter snapshot before/after in `PROJECT_PLAN.md`; the rollout doc lists the
criteria and the 2026-12-09 re-soak note (the validator became stricter, so a
previous soak does not carry over if `formal_trace` is wired into a gate).

Metrics: `GET /metrics`, labels `finaction_t3_stat{stat=...}`:

```text
trace_checked, trace_rejected
core_ok, core_rejected, core_error
core_shadow_checked, core_shadow_mismatch
```

### N3 — optional / later

- **Persist the canonical core state** (Redis or next to the action row) so a
  restart does not replay up to 7 subprocess calls per action and replicas share
  it; eviction/replay already makes the LRU safe, this is a latency/scale item.
- **JCS migration** for audit/approval/evidence (1–2 weeks): version marker
  outside the signed body (`canon="jcs"`), legacy forever for old events, test
  vectors for a second verifier. Only worth it when a second implementation
  exists.
- **GOST R 34.10-2012**: still out of scope; the `--verify-cmd` boundary means a
  CryptoPro-backed verifier can be plugged in without touching Coq (2–4 weeks
  incl. certification).

---

## 8. Decisions not to reopen without a reason

```text
- Trace7 prefix gate: NOT built. core=enforce is the pre-effect check; the S8
  gate is evidence integrity. trace=enforce requires core=enforce.
- trace=enforce requires core=enforce (startup validation).
- Export gate default off; shadow before enforce.
- The verifier command is intentionally not set in compose: it must point at the
  environment's real AIA/HSM verifier.
- TLA proof is generated; do not hand-edit TraceConformanceProof.tla.
- The Python validator is per-step and requires connector evidence: do not relax
  it back to end-of-trace checks.
- GOST stays provider-side; protocol v2 stays off by default (v1 is the default,
  v2 is irreversible).
- JCS is not switched for audit/approval/evidence without a versioned migration.
- Commit history is not rewritten (PROJECT_PLAN references hashes).
```

---

## 9. First 30 minutes of the next session

```text
1. Read this file (§1, §2.3, §7) and docs/T3_TRACE_CONFORMANCE.md (esp. §5, §8).
2. git -C D:\finaction-guard status; git log --oneline -5; confirm HEAD 5b6c7a7.
3. python D:\entropy-shield\scripts\ci_push_lock.py --status   (should be free)
4. Quick health check (≈5 min):
   wsl -e bash /mnt/d/cognitive-shadow-theory/t3work/final_trace_build.sh
   wsl -e bash /mnt/d/cognitive-shadow-theory/t3work/tla_c008.sh
   cd D:\finaction-guard && .\.venv\Scripts\python.exe -m pytest -q -p no:warnings
5. Decide: N1 (bridge theorem) or N2 (soak). N1 is the formal debt; N2 needs the
   stand and unblocks enforce.
6. If touching specs/TraceConformance.tla: update the generator + re-prove
   (gen_c008_logs.sh, ≈25 min), then TLC, then commit.
```

---

## 10. Evidence snapshot (for the commit message or a review)

```text
TLAPS      TraceConformanceProof 1350/1350, RefinementProof 21/21, all 9 logs
           check clean (1588 obligations, 0 failed)
TLC        2169 generated / 348 distinct, 0 errors (both cfgs)
Coq        1553 lines, coqc + coqchk clean, no Admitted/Axiom/Parameter
Differential 23 fixed + 500 generated traces, exact verdict agreement
pytest     908 passed, 36 skipped; ruff clean
Image      docker build + 4 smoke checks (trace accept/reject, core fixture,
           --require-verifier=3), binaries on PATH
```
