#!/usr/bin/env python3
"""Scratch generator: per-action/per-invariant TLAPS lemmas for C-008.

Writes specs/TraceConformanceProof.tla in the style of specs/DecisionProof.tla
(one small obligation per action and invariant), which the SMT backend can
discharge; a single monolithic BY DEF times out.
"""

from __future__ import annotations

from pathlib import Path

REPO = Path("/mnt/d/finaction-guard")
OUT = REPO / "specs" / "TraceConformanceProof.tla"

INVARIANTS = [
    "NoExecuteWithoutApproval",
    "ExecutingAuthorized",
    "ExecutedPhase",
    "ExecutedPhaseBack",
    "ExecutionImpliesBegun",
    "ExecutingImpliesBegun",
    "ConnectorNeedsExecution",
    "ExecutedImpliesConnector",
    "NoDoubleExecution",
    "ExpiredNeverExecutes",
    "DeniedNoExecution",
    "DeniedNotBegun",
    "CancelNeverExecuted",
    "CancelledState",
    "RevokedNotSettled",
    "ApprovedHasApprover",
    "PhaseApprovedImpliesApproved",
    "TwoPersonSeparation",
]

# (lemma_prefix, assumption_guard, definition name)
ACTIONS: list[tuple[str, str, str]] = [
    ("Receive", "NEW i \\in Agents, Safety, Receive(i)", "Receive"),
    ("Revoke", "Safety, Revoke", "Revoke"),
    ("DecideDeny", 'Safety, Decide("DENY")', "Decide"),
    ("DecideAllow", 'Safety, Decide("ALLOW")', "Decide"),
    ("DecideAsk", 'Safety, Decide("ASK")', "Decide"),
    ("Approve", "NEW actor \\in Agents, Safety, Approve(actor)", "Approve"),
    ("Reject", "Safety, Reject", "Reject"),
    ("Expire", "Safety, Expire", "Expire"),
    ("Reask", "Safety, Reask", "Reask"),
    ("StartExecution", "Safety, StartExecution", "StartExecution"),
    ("Flagged", "Safety, Flagged", "Flagged, vars"),
    ("ApprovalRequested", "Safety, ApprovalRequested", "ApprovalRequested, vars"),
    ("CallConnector", "Safety, CallConnector", "CallConnector"),
    ("FailExecution", "Safety, FailExecution", "FailExecution"),
    ("Settle", "Safety, Settle", "Settle"),
    ("Reconcile", "Safety, Reconcile", "Reconcile"),
    ("Cancel", "Safety, Cancel", "Cancel"),
]

DEF_ALL = ", ".join(["Safety", *INVARIANTS])


def main() -> None:
    lines: list[str] = [
        "---- MODULE TraceConformanceProof ----",
        "(* Safety of the trace machine: every reachable state of every accepted",
        "   trace satisfies the conformance invariant set.",
        "",
        "   Generated in the per-action/per-invariant style of specs/DecisionProof.tla:",
        "   one small obligation per event and invariant, then one step lemma per",
        "   event and a main theorem that lifts the step lemmas over Next. A single",
        "   monolithic BY DEF makes the SMT backend time out.",
        "",
        "   TypeOK is model checked by TLC (specs/TraceConformance.cfg) rather than",
        "   proved here: it constrains the model, it is not a conformance claim. *)",
        "EXTENDS TraceConformance, TLAPS",
        "",
    ]

    # Base cases: Init => each invariant (unprimed: the initial state).
    for inv in INVARIANTS:
        lines += [
            f"LEMMA Init_{inv} ==",
            "  ASSUME Init",
            f"  PROVE {inv}",
            f"  BY DEF Init, {inv}",
            "",
        ]
    lines += [
        "LEMMA InitStep ==",
        "  ASSUME Init",
        "  PROVE Safety",
        "  BY "
        + ", ".join(f"Init_{inv}" for inv in INVARIANTS)
        + f" DEF {DEF_ALL}",
        "",
    ]

    # Preservation: one lemma per action and invariant, then a step lemma that
    # assembles the conjuncts propositionally (the SMT backend chokes on a
    # 15-fact BY, the assembly is trivial).
    for prefix, assume, defs in ACTIONS:
        for inv in INVARIANTS:
            lines += [
                f"LEMMA {prefix}_{inv} ==",
                f"  ASSUME {assume}",
                f"  PROVE {inv}'",
                f"  BY DEF {defs}, {DEF_ALL}",
                "",
            ]
        lines += [
            f"LEMMA {prefix}_Step ==",
            f"  ASSUME {assume}",
            "  PROVE Safety'",
        ]
        for index, inv in enumerate(INVARIANTS, start=1):
            lines += [
                f"  <1>{index}. {inv}'",
                f"    BY {prefix}_{inv}",
            ]
        lines += [
            "  <1> QED",
            "    BY "
            + ", ".join(f"<1>{i}" for i in range(1, len(INVARIANTS) + 1))
            + f" DEF {DEF_ALL}",
            "",
        ]

    # The stutter step.
    for inv in INVARIANTS:
        lines += [
            f"LEMMA Noop_{inv} ==",
            "  ASSUME Safety, UNCHANGED vars",
            f"  PROVE {inv}'",
            f"  BY DEF vars, {DEF_ALL}",
            "",
        ]
    lines += [
        "LEMMA Noop_Step ==",
        "  ASSUME Safety, UNCHANGED vars",
        "  PROVE Safety'",
        "  BY "
        + ", ".join(f"Noop_{inv}" for inv in INVARIANTS)
        + f" DEF {DEF_ALL}",
        "",
    ]

    # Group lemmas: TLAPS cannot discharge the whole Next disjunction in one
    # obligation, so each group of actions is discharged once and the main
    # theorem only combines the six group facts.
    groups = [
        ("NextA", ["Receive"]),
        ("NextB", ["Revoke", "DecideDeny", "DecideAllow", "DecideAsk", "Approve"]),
        (
            "NextC",
            [
                "Reject",
                "Expire",
                "Reask",
                "Flagged",
                "ApprovalRequested",
                "Cancel",
            ],
        ),
        ("NextD", ["StartExecution", "CallConnector", "FailExecution"]),
        ("NextE", ["Settle", "Reconcile"]),
    ]
    for group, members in groups:
        lines += [
            f"LEMMA {group}_Step ==",
            f"  ASSUME Safety, {group}",
            "  PROVE Safety'",
            "  BY "
            + ", ".join(f"{member}_Step" for member in members)
            + f" DEF {group}",
            "",
        ]

    lines += [
        "THEOREM SafetyTheorem ==",
        "  Spec => []Safety",
        "PROOF",
        "  <1>1. Init => Safety",
        "    BY InitStep",
        "",
        "  <1>2. Safety /\\ [Next]_vars => Safety'",
        "    BY "
        + ", ".join(f"{group}_Step" for group, _ in groups)
        + ", Noop_Step DEF Next, Noop, vars",
        "",
        "  <1> QED",
        "    BY <1>1, <1>2, PTL DEF Spec",
        "",
        "====",
    ]
    OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"wrote {OUT} ({len(lines)} lines)")


if __name__ == "__main__":
    main()
