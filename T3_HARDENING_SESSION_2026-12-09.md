# T3 hardening — session handoff (2026-12-09)

> Afternoon session: N1 (core→trace bridge) proved, `trace=shadow` stand soak
> run, verified-core client bug found/fixed. See
> `T3_HARDENING_HANDOFF_2026-12-09B.md`.

**Repo:** `D:\finaction-guard` (WSL `/mnt/d/finaction-guard`), branch
`docs/sync-2026-12-04`, commit `fef1e68` (local, not pushed).

This session closed the two items left open by
`T3_HARDENING_HANDOFF_2026-12-08.md`:

1. real verifier wired into the extracted core (`P1`);
2. C-008 trace conformance: validator → TLA refinement + Coq checker.

## 1. P1 — real verify in `core_check`

The Coq core is parameterised by a verifier oracle; the CLI now instantiates it.

```text
formal/t3/T3CoreImpl.v   extraction extended with core_step_v, signature_present
formal/t3/core_cli.ml    core_check [--verify-cmd CMD] [--require-verifier]
```

```text
--verify-cmd CMD      oracle = CMD run with the 23-field record on stdin;
                      exit 0 = approved, anything else (including spawn
                      failure) = rejected: fail-closed
--require-verifier    exit 3 without --verify-cmd (no silent presence fallback)
default               signature presence (historical behaviour, unchanged)
```

Below S6 the core evaluates `stage < 6 || ...`, so the oracle is never consulted
and a verifier outage cannot block S1–S5.

Service wiring:

```text
FINACTION_T3_CORE_VERIFIER_COMMAND   appended as --verify-cmd + --require-verifier
FINACTION_T3_VERIFIED_CORE_COMMAND   the core command
```

Startup validation rejects a verifier configured without a core command or with
`T3_VERIFIED_CORE_MODE=off` (a verifier that is never consulted is a silent
no-op).

Evidence: `scripts/t3_core_oracle.py` — 15 cases, all pass:

```text
S2 presence / S6 presence / S2 verifier not consulted / S6 real verifier
S6 tampered signature (presence accepts it, verifier rejects → exit 1)
S6 tampered attestation hash / wrong public key / verifier missing /
verifier exits 2 / empty command / require-verifier alone / unknown argument /
require-verifier + verifier
```

Tests: `tests/test_t3_core_oracle.py`, `tests/test_t3_core_verifier_wiring.py`,
`tests/test_t3_rollout_config.py` (3 new cases).

Claims: C-012 evidence updated (the deployed path now instantiates the oracle);
the verifier's cryptography (Ed25519/AIA/HSM) stays trusted.

## 2. C-008 — trace conformance

C-008 moves from `PARTIAL` ("validator catches violations, no refinement") to
`PROVEN_MODEL`. Full description: `docs/T3_TRACE_CONFORMANCE.md`.

### Layer 1 — TLA machine + refinement (TLAPS)

```text
specs/TraceConformance.tla                the validator as a state machine
specs/TraceConformanceProof.tla           Spec => []Safety
specs/TraceConformanceRefinement.tla      abstraction map, ALSafety
specs/TraceConformanceRefinementProof.tla Spec => []ALSafety
specs/TraceConformance.cfg                TLC: 2392 generated / 370 distinct
specs/TraceConformanceRefinement.cfg      TLC: ALSafety + TypeOK
specs/logs/TraceConformance*.obligations.log   per-obligation evidence
```

TLAPS: `TraceConformanceProof` 1278/1278 obligations, `TraceConformanceRefinementProof`
21/21, 0 failed; all nine committed logs check clean (`1516 obligations`).
The 18-invariant `Safety` set is grouped into `NextA..NextE` actions because a
single 18-way disjunction exceeds what the SMT backend can discharge.

`Safety` covers: execution gating, executing authorization, executed phase,
execution/connector "begun" bookkeeping, single execution, expiry, denial,
cancellation, revocation, approver bookkeeping and two-person separation.
`ALSafety` is `ApprovalLifecycle`'s six invariants under the abstraction map, so
an accepted trace is an abstract-safe trace.

### Layer 2 — exact checker in Coq

```text
formal/trace/TraceConformance.v   state machine + invariants, no axioms
                                  (1538 lines; coqc 191 s, coqchk clean)
                                  step_safety, run_safety, run_prefix_safety,
                                  accept_safety, accept_no_audit_duplicates,
                                  audit_chain_linked,
                                  accept_never_settles_after_revoke,
                                  accept_no_approval_reuse
formal/trace/trace_conf_cli.ml    token CLI over the extracted accept
                                  (native extraction: bool/int/string/list)
```

### Layer 3 — differential

```text
scripts/trace_conformance_diff.py   Python validator vs extracted checker
                                    (fixed runtime-shaped traces + Hypothesis)
tests/test_trace_conformance_coq.py gated on TRACE_CONF_CHECK
```

Follow-up (same day, after the first push round): the Python validator was made
the same accept relation as the machine: invariants are checked after *every*
event (a violation can no longer be repaired later) and settlement
(`action.executed` / `action.reconciled`) requires a preceding `connector.called`.
That removed the three strictness deltas; only two verdict-neutral state
normalisations remain (DENY clears the path; re-ask clears
`approved`/`approver`). TLA and Coq gained the matching guard and
`ExecutedImpliesConnector`; the differential now allows no deltas.

## 3. Residuals (unchanged or newly documented)

```text
- Python runtime refinement stays NOT_CLAIMED (C-010): the trace is trusted.
- Decision!ConnectorCallsConsistent is NOT implied: action.executed does not
  require a connector.called event.
- full behavioural refinement Spec => AL!Spec is not claimed (AL cannot model
  DENY/CANCEL/REVOKE/re-ask).
- the event-mapping adapter and the JSON parser are trusted.
- TLAPS evidence runs are single-threaded (--threads 1) and clear the
  fingerprint cache: a cached failure is replayed, not retried.
```

## 4. Results of this session

```text
pytest (.venv)              902 passed, 36 skipped
ruff check .                clean
TLAPS (9 logs)              1588 obligations, 0 failed
TLC TraceConformance/Ref.   2169 generated / 348 distinct states, 0 errors
Coq trace checker           coqc + coqchk clean, assumptions: none
differential                23/23 fixed + 500 generated traces, exact verdicts
Formal CI #84 (4a1e278)     tla, coq, tlaps - success
CI #110 (10ad3d0)           Python 3.11/3.12, postgres, contracts, pkcs11, ui - success
```

## 4a. Second round (same day): deployment image, export gate, gate position

```text
deploy/Dockerfile        copies native core_check/trace_check/trace_conf_check
                         (ocamlopt; ocamlc bytecode needs ocamlrun) from deploy/bin
Formal image job         artifact t3-binaries -> deploy/bin -> docker build ->
                         smoke (accept/reject trace, core fixture, --require-verifier 3)
compose                  FINACTION_T3_VERIFIED_CORE_COMMAND / TRACE_CHECK_COMMAND
read path                GET /v1/audit/export validates every action trace:
                         FINACTION_TRACE_CONFORMANCE_MODE=off|shadow|enforce,
                         chain-ordered events, cross-action reuse/revocation,
                         X-Trace-Conformance headers (shadow) or 409 (enforce)
gate position            trace=enforce now requires core=enforce: the S8 gate is
                         post-effect, the per-step core is the pre-effect check;
                         a Trace7 prefix checker is deliberately not built
```

## 5. Verification commands

```bash
wsl -e bash /mnt/d/cognitive-shadow-theory/t3work/final_trace_build.sh
wsl -e bash /mnt/d/cognitive-shadow-theory/t3work/tla_c008.sh
wsl -e bash /mnt/d/cognitive-shadow-theory/t3work/build_trace_conf.sh
wsl -e bash /mnt/d/cognitive-shadow-theory/t3work/gen_c008_logs.sh
cd D:\finaction-guard && .\.venv\Scripts\python.exe -m pytest -q -p no:warnings
```
