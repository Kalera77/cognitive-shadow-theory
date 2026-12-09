#!/usr/bin/env bash
set -u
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

def run(binary, fields):
    line = "\t".join(fields) + "\n"
    return subprocess.run([binary], input=line, text=True, capture_output=True)

prev = None
for payload in trace["payloads"]:
    result = run("formal/t3/core_check", state(prev) + event(payload))
    print(f"{payload['stage']}: exit={result.returncode} {result.stdout.strip()[:14]}")
    if result.returncode != 0:
        raise SystemExit("canonical step rejected")
    prev = payload
print("core canonical: OK")

bad = copy.deepcopy(trace["payloads"][1])
bad["pin_hash"] = ""
result = run("formal/t3/core_check", state(trace["payloads"][0]) + event(bad))
print(f"empty pin at S2: exit={result.returncode}")
if result.returncode == 0:
    raise SystemExit("empty pin accepted")

# Malformed arity and stage/bool are rejected by the verified codec (exit 2).
result = run("formal/t3/core_check", ["0"] * 22)
print(f"22 fields: exit={result.returncode}")
if result.returncode != 2:
    raise SystemExit("arity was not rejected by the codec")
fields = state(trace["payloads"][0]) + event(trace["payloads"][1])
fields[0] = "x"
result = run("formal/t3/core_check", fields)
print(f"bad stage: exit={result.returncode}")
if result.returncode != 2:
    raise SystemExit("bad stage was not rejected by the codec")
fields = state(trace["payloads"][0]) + event(trace["payloads"][1])
fields[12] = "2"
result = run("formal/t3/core_check", fields)
print(f"bad verified: exit={result.returncode}")
if result.returncode != 2:
    raise SystemExit("bad verified was not rejected by the codec")
print("codec negatives: OK")
PY
echo "core tests exit=$?"

rm -rf /tmp/t3shim
mkdir -p /tmp/t3shim/finaction_guard/core
: > /tmp/t3shim/finaction_guard/__init__.py
: > /tmp/t3shim/finaction_guard/core/__init__.py
cp src/finaction_guard/core/t3_trace.py src/finaction_guard/core/t3_stage.py /tmp/t3shim/finaction_guard/core/
PYTHONPATH=/tmp/t3shim python3 scripts/t3_trace_diff.py --trace tests/fixtures/t3_trace_v1.json --ocaml formal/t3/trace_check
echo "trace diff exit=$?"
