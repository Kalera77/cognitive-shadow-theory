#!/usr/bin/env bash
set -u
cd /mnt/d/finaction-guard/formal/t3 || exit 1
ocamlc -c T3CoreImpl.mli 2> /tmp/c1.err || { echo "mli failed"; cat /tmp/c1.err; exit 1; }
ocamlc -c T3CoreImpl.ml 2> /tmp/c2.err || { echo "ml failed"; cat /tmp/c2.err; exit 1; }
ocamlc -o core_check T3CoreImpl.cmo core_cli.ml 2> /tmp/c3.err || { echo "link failed"; cat /tmp/c3.err; exit 1; }
echo "core_check built"

cd /mnt/d/finaction-guard || exit 1
python3 - <<'PY'
import copy
import json
import subprocess

trace = json.load(open("tests/fixtures/t3_trace_v1.json", encoding="utf-8"))
state_fields = ["intent_id", "intent_hash", "pin_hash", "context_hash", "commitment",
                "mandate_id", "mandate_hash", "attestation_id", "attestation_hash",
                "attestation_signature"]
event_fields = ["intent_id", "intent_hash", "mandate_id", "attestation_id", "pin_hash",
                "context_hash", "commitment", "mandate_hash", "attestation_hash",
                "attestation_signature"]

def state(p):
    if p is None:
        return ["0"] + [""] * 10
    return [str(int(p["stage"][1:]))] + [p.get(name, "") for name in state_fields]

def event(p):
    return [str(int(p["stage"][1:])), "1" if p.get("verified") is True else "0"] + [
        p.get(name, "") for name in event_fields
    ]

def run(state_line, event_line):
    line = "\t".join(state_line + event_line) + "\n"
    return subprocess.run(["formal/t3/core_check"], input=line, text=True,
                          capture_output=True)

prev = None
for payload in trace["payloads"]:
    result = run(state(prev), event(payload))
    print(f"{payload['stage']}: exit={result.returncode} {result.stdout.strip()[:16]}")
    if result.returncode != 0:
        raise SystemExit("canonical step rejected")
    prev = payload
print("core canonical: OK")

# Empty pin_hash at S2 must be rejected by the extended intro check.
bad = copy.deepcopy(trace["payloads"][1])
bad["pin_hash"] = ""
result = run(state(trace["payloads"][0]), event(bad))
print(f"empty pin at S2: exit={result.returncode} {result.stderr.strip()[:40]}")
if result.returncode == 0:
    raise SystemExit("empty pin_hash was accepted")
print("core negative: OK")
PY
echo "core check exit=$?"
