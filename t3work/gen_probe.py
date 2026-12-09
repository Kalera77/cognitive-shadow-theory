#!/usr/bin/env python3
"""Scratch: probe a case-analysis-free assembly for the main theorem."""

from __future__ import annotations

from pathlib import Path

# (lemma prefix, ASSUME guard matching the step lemma)
CASES = [
    ("Receive", "NEW i \\in Agents, Receive(i)"),
    ("Revoke", "Revoke"),
    ("DecideDeny", 'Decide("DENY")'),
    ("DecideAllow", 'Decide("ALLOW")'),
    ("DecideAsk", 'Decide("ASK")'),
    ("Approve", "NEW actor \\in Agents, Approve(actor)"),
    ("Reject", "Reject"),
    ("Expire", "Expire"),
    ("Reask", "Reask"),
    ("StartExecution", "StartExecution"),
    ("Flagged", "Flagged"),
    ("ApprovalRequested", "ApprovalRequested"),
    ("CallConnector", "CallConnector"),
    ("FailExecution", "FailExecution"),
    ("Settle", "Settle"),
    ("Reconcile", "Reconcile"),
    ("Cancel", "Cancel"),
]

lines = [
    "---- MODULE MainProbe ----",
    "EXTENDS TraceConformanceProof, TLAPS",
    "",
    "THEOREM TestSpec == Spec => []Safety",
    "PROOF",
    "  <1>1. Init => Safety",
    "    BY InitStep",
    "",
    "  <1>2. Safety /\\ [Next]_vars => Safety'",
]
for index, (prefix, guard) in enumerate(CASES, start=1):
    lines += [
        f"    <2>{index}. ASSUME Safety, {guard} PROVE Safety'",
        f"      BY {prefix}_Step",
    ]
lines += [
    f"    <2>{len(CASES) + 1}. ASSUME Safety, UNCHANGED vars PROVE Safety'",
    "      BY Noop_Step",
    "    <2> QED",
    "      BY " + ", ".join(f"<2>{i}" for i in range(1, len(CASES) + 2))
    + " DEF Next, vars",
    "",
    "  <1> QED",
    "    BY <1>1, <1>2, PTL DEF Spec",
    "",
    "====",
]
Path("/mnt/d/finaction-guard/specs/MainProbe.tla").write_text("\n".join(lines) + "\n")
print("wrote specs/MainProbe.tla")
