# T3 hardening — handoff (2026-12-09, afternoon session)

**Repo:** `D:\finaction-guard` (WSL `/mnt/d/finaction-guard`)  
**Branch:** `docs/sync-2026-12-04`  
**HEAD:** `0b82869` (pushed; docs sync + enforce readiness on top of `0f6a858`)  
**CI:** Formal #87 success (tla, tlaps, coq, image); CI #112 success
(Python 3.11/3.12, postgres, contracts, pkcs11, ui)  
**Python:** 911 passed, 36 skipped (Windows `.venv`); `ruff check .` clean

This file supersedes `T3_HARDENING_HANDOFF_2026-12-09.md` for "what is next".
The morning session closed P1 (real verifier), C-008 (trace conformance) and
the deployment image; this session closed N1 (the core→trace bridge theorem)
and ran the N2 `trace=shadow` stand soak.

---

## 1. State snapshot

```text
branch          docs/sync-2026-12-04 @ 0b82869, working tree clean, pushed
Formal CI       #87 success (tla, tlaps, coq incl. T3TraceBridge, image) on 0f6a858
CI              #112 success (Python 3.11/3.12, postgres, contracts, pkcs11, ui)
TLAPS           9 committed logs, 1588 obligations, 0 failed (unchanged)
TLC             TraceConformance: 2169 generated / 348 distinct, 0 errors
Coq             T3TraceBridge.v: coqc + coqchk clean, no axioms
pytest          911 passed / 36 skipped; ruff clean
push lock       released (free)
stand           finaction-local-stand is up, trace=shadow (see §5)
```

Commits of this session (on top of `5b6c7a7`):

```text
0b82869 docs(t3): readiness checklist for trace=enforce [skip ci]
08b96c9 docs: sync status/index docs after the T3 bridge and soak [skip ci]
0f6a858 docs(t3): record the bridge, the client-parsing contract and the trace=shadow soak
96925d5 feat(t3): prove the core-to-trace bridge (C-008 gate position)
08f12a4 fix(tests): satisfy core=enforce in the trace gate tests
9449469 fix(t3): keep empty trailing state fields in the verified-core client
```

Docs sync (`08b96c9`, no CI by design): `IMPLEMENTATION_STATUS` (was 05.12
and, by its own rule, would have read the whole T3 cluster as "planned") gained
the T3 rows and current checks; `PHASE_STATUS` trace-refinement row refreshed;
`FORMAL_VERIFICATION` §9 documents C-008 + the bridge, and its artifact table
lists the modules; `FORMAL_EVIDENCE_BUNDLE` has a 2026-12-09 addendum (the
committed index is the 07.12 snapshot). `REMAINING_WORK_PLAN` is left alone —
it is explicitly marked a historical plan.

---

## 2. N1 — core→trace bridge (done)

### 2.1 What was already there

`formal/t3/T3TraceLink.v` (716 lines, committed 2026-12-08) already linked the
finite checker and the verified core **at the level of `TraceValid`**:

```text
trace_valid_core_steps          TraceValid -> the eight core_step calls accept
reverse_core_steps_trace_valid  the eight accepted calls -> TraceValid
```

That file was not in the previous handoff's file map, so N1 looked bigger than
it was. The actual missing half: the S8 gate runs `check_trace`, and only
`check_trace -> TraceValid` was proved.

### 2.2 What this session added

```text
formal/t3/T3TraceChecker.v
  check_trace_complete        TraceValid -> check_trace e1..e8 = true
                              (with check_trace_sound: checker = specification)

formal/t3/T3TraceBridge.v   (new)
  core_state_chain_implies_check_trace
      the eight accepted core steps against the canonical states
      (state1..state7) -> check_trace
  core_steps_imply_check_trace
      operational form: each step is fed the result state of the previous
      accepted step (`step_ok`, `step_state`; `core_step_result_state`
      identifies result_state with `advance`)
  core_state_chain_v_implies_check_trace
      same for `core_step_v verify`, i.e. the `--verify-cmd` path actually
      deployed at S6+ (`signature_valid verify -> signature_check`)
```

All closed terms (`Print Assumptions`: "Closed under the global context"),
`coqc` + `coqchk` clean, no `Admitted`/`Axiom`/`Parameter`. Extraction is
untouched: the theorem adds no binary, only proof. CI has a new
`Coq T3TraceBridge` step (`coqc` + `coqchk`); `scripts/build_t3_binaries.sh`
builds the module too.

`docs/T3_TRACE_CONFORMANCE.md` §8 no longer says "architectural argument": the
S8 gate is redundant by theorem. CLAIMS C-008 evidence/limitations/allowed
updated; `docs/T3_FORMAL_REFINEMENT.md` and `docs/T3_TRACE_LINK_SPEC.md`
describe the bridge.

---

## 3. The soak found a real bug (fixed)

On the stand with `core=enforce`, every action failed at S1 with HTTP 500:

```text
T3SemanticError: verified core returned no result state
```

Cause: `core_check` prints `OK<TAB><11 state fields>`; S1-S5 legitimately end in
tabs because `attestation_signature` is empty until S6.
`VerifiedCoreClient.step` did `run.stdout.strip()`, which dropped the empty
trailing fields, so `len(parts) >= 12` failed and `decision.state` was `None`.
This means `core=enforce` could never work for S1-S5 in a deployment.

Fix (`9449469`): `rstrip("\r\n")` instead of `strip()`; regression
`test_client_keeps_empty_trailing_state_fields` asserts all ten state fields
survive an S1 round trip. `docs/T3_VERIFIED_CORE_INTERFACE.md` documents the
trailing-tab contract.

Second find: `32784f9` made `trace=enforce` require `core=enforce`, but
`tests/test_t3_trace_gate.py` still built `trace=enforce` with `core=off`; four
tests were red at `5b6c7a7` (the previous handoff's "908 passed" was stale).
Fixed in `08f12a4` with a deterministic echo core for the enforce cases.

---

## 4. N2 — trace=shadow soak (done, short window)

Configuration (stand overlay, environment only):

```text
FINACTION_T3_SEMANTICS_MODE=enforce
FINACTION_T3_VERIFIED_CORE_MODE=enforce      (presence oracle, no verifier cmd)
FINACTION_T3_TRACE_CHECK_MODE=shadow
FINACTION_TRACE_CONFORMANCE_MODE=shadow
```

60 settled payment actions through the nginx mTLS entrypoint, all `ALLOW`:

```text
                     before -> after
core_ok                 0 -> 480     8 per settled action
core_rejected           0 -> 0
core_error              0 -> 0
trace_checked           0 -> 60      one per settlement
trace_rejected          0 -> 0
core_shadow_*           0 -> 0       core was enforce, not shadow
audit verify            True
GET /v1/audit/export    200, X-Trace-Conformance: ok (781 lines)
```

Latency: `POST /v1/actions` avg 459.5 ms, p95 525.0 ms for the whole settlement
(8 `core_check` subprocesses + S8 trace gate + connector + audit signing).
Checker cost in the image (n=100): `trace_check` 8.33 ms/call,
`core_check` 1.80 ms/call.

The pre-fix smoke run also showed the shadow export gate reporting
`violations=30` with the offending action ids — the gate detects violations and
does not silently pass.

**What the soak does not prove:** minutes, not a full settlement cycle; presence
oracle, not a real AIA/HSM verifier; no restart mid-action (replay is covered by
tests). `trace=enforce` is *not* unblocked by this alone.

---

## 5. Stand and soak reproduction

Files (workspace repo `cognitive-shadow-theory`, `t3work/`):

```text
stand-soak.override.yml   environment overlay (modes + admin in the role map)
stand_soak.py             soak driver (httpx, mTLS client certs, metrics,
                          export headers, JSON summary)
bench_checkers.py         per-call cost of trace_check/core_check in the image
probe_core.py             core_check record/reply probe (used to find §3)
```

Run (Windows PowerShell; Docker Desktop must be running):

```powershell
cd D:\finaction-guard
docker compose -f deploy/local-stand/docker-compose.yml `
  -f D:\cognitive-shadow-theory\t3work\stand-soak.override.yml up -d
.\.venv\Scripts\python.exe D:\cognitive-shadow-theory\t3work\stand_soak.py --count 60
```

The run that produced §4: `t3work/soak-20261209-132557/summary.json`
(per-action bodies in the same directory). Reset with `down -v` before a run:
the audit chain is persistent and old actions would otherwise be included in
the export.

To exercise the S8 gate at scale, actions need a unique
`action_type+payee+amount+currency+purpose` (the duplicate detector asks
otherwise) and a non-empty `mandate_id` (semantics=enforce requires it at S5).

---

## 6. What is next

### N2b — longer shadow window, then enforce

1. Keep `trace=shadow` for the full settlement cycle agreed by ops (hours/days,
   not minutes) and watch `trace_checked` == settlements, `trace_rejected=0`,
   `GET /metrics` p99 of `POST /v1/actions`.
2. Add a real verifier: `FINACTION_T3_CORE_VERIFIER_COMMAND` (AIA/HSM) with
   `FINACTION_T3_VERIFIED_CORE_COMMAND`; re-run the soak at S6+.
3. Restart drill: kill the API mid-action, confirm the audit replay rebuilds the
   core state and the trace gate still passes.
4. Only then `trace=enforce` (startup will require `core=enforce`; both are read
   at startup, rollback is a flag flip + restart).

Full checklist with acceptance criteria: `docs/T3_ENFORCE_READINESS.md`.

Two things discovered while writing that checklist:

- **Verifier contract gap (blocking for §2).** `--verify-cmd` receives only the
  23-field record, but S6 signs the canonical body containing
  `action_id`/`tenant_id`/`agent_id` plus the payload fields. None of those
  three identifiers is in the record, so a real AIA/HSM verifier cannot rebuild
  the signed message. `scripts/t3_core_oracle.py` only pins the exit-code
  contract with a synthetic message over `attestation_hash`. Decide and
  implement the contract (recommended: pass the exact signed bytes, hash-bound
  to `attestation_hash`) before wiring the verifier.
- **Soak coverage.** The current driver produces only ALLOW + settlement; a
  full cycle needs ASK+approve, DENY, cancel and revoke traces too. `/metrics`
  has no S8 latency histogram (only counters), and the restart drill needs a
  slow connector to hit the mid-action window deterministically.

### Optional / later (unchanged)

- Persist the canonical core state (Redis or next to the action row) — latency.
- JCS migration with a version marker (needs a second implementation).
- GOST R 34.10-2012 provider-side (`--verify-cmd` boundary; no Coq change).

---

## 7. Pitfalls

- `core_check` output: trim only `\r\n`, never whitespace (S1-S5 end in tabs).
  This was a production-path bug, not a stand quirk.
- The previous handoff's pytest count was stale: always run the suite after a
  startup-validation change; `32784f9` left four trace-gate tests red.
- Windows `curl.exe` (Schannel) cannot import the stand's ECDSA PEM client cert
  (`0x80092002`); use Python `httpx` with `cert=(crt, key)` as `stand_soak.py`
  does, or run curl under WSL/Linux.
- The stand image must be rebuilt after Python changes; the binaries come from
  `deploy/bin` (`make t3-binaries`), the Python package from the Docker build.
- The soak overlay adds `admin` to the `agent-1` cert role map so `/metrics`
  (admin-only in jwt mode) is readable. Do not ship it as a config.
- `down -v` between soak runs; the audit chain and Postgres state persist
  otherwise and pollute the export counters.
- Coq rebuild order after changing `T3TraceChecker.v`: `T3TraceLink.v` then
  `T3TraceBridge.v` (`.vo` compatibility), as `final_trace_build.sh` does.
