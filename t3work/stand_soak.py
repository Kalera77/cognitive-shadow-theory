"""T3 trace=shadow soak driver for the local stand.

Expects the stand up with ``stand-soak.override.yml`` (semantics=core=enforce,
trace=shadow, conformance=shadow). Posts settled payment actions through the
mTLS entrypoint, snapshots ``/metrics`` before/after and calls
``GET /v1/audit/export`` (the read-path gate), then writes a JSON summary into
``t3work/soak-<stamp>/``.

The local stand uses short-lived self-signed certs, so TLS verification is off
exactly like ``deploy/local-stand/acceptance.sh`` (``curl -k``); the client
certificate is still presented and nginx still verifies it against the stand CA.
"""

from __future__ import annotations

import argparse
import json
import time
from pathlib import Path

import httpx
import jwt

SECRET = "local-stand-secret-0123456789abcdef"


def mint(sub: str, roles: list[str]) -> str:
    now = int(time.time())
    return jwt.encode(
        {
            "sub": sub,
            "tenant_id": "default",
            "roles": roles,
            "iat": now,
            "exp": now + 3600,
        },
        SECRET,
        algorithm="HS256",
    )


def client(base: str, cert: Path, key: Path) -> httpx.Client:
    return httpx.Client(
        base_url=base,
        verify=False,
        cert=(str(cert), str(key)),
        timeout=30.0,
    )


def t3_stats(http: httpx.Client, admin: str) -> dict[str, int]:
    response = http.get("/metrics", headers={"Authorization": f"Bearer {admin}"})
    response.raise_for_status()
    stats: dict[str, int] = {}
    for line in response.text.splitlines():
        if not line.startswith('finaction_t3_stat{stat="'):
            continue
        name = line.split('"', 2)[1]
        stats[name] = int(line.rsplit(" ", 1)[1])
    return stats


def wait_health(timeout: float = 180.0) -> None:
    deadline = time.time() + timeout
    while time.time() < deadline:
        try:
            if httpx.get("http://127.0.0.1:8020/health", timeout=2.0).status_code == 200:
                return
        except httpx.HTTPError:
            pass
        time.sleep(2.0)
    raise SystemExit("API did not become healthy")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--count", type=int, default=30)
    parser.add_argument("--base", default="https://127.0.0.1:8444")
    parser.add_argument("--repo", default=r"D:\finaction-guard")
    parser.add_argument("--work", default=r"D:\cognitive-shadow-theory\t3work")
    args = parser.parse_args()

    repo = Path(args.repo)
    certs = repo / "deploy" / "local-stand" / "out"
    stamp = time.strftime("%Y%m%d-%H%M%S")
    run_id = f"soak-{stamp}"
    workdir = Path(args.work) / run_id
    workdir.mkdir(parents=True, exist_ok=True)

    operator = mint("agent-1", ["operator"])
    admin = mint("agent-1", ["operator", "admin"])
    auditor = mint("auditor-1", ["auditor"])

    wait_health()
    print("== health: ok ==")

    api = client(args.base, certs / "agent-1.crt", certs / "agent-1.key")
    try:
        before = t3_stats(api, admin)
        print("== baseline metrics ==")
        print(json.dumps(before, sort_keys=True))

        durations: list[float] = []
        decisions: dict[str, int] = {}
        failures: list[dict] = []
        settled = 0
        for index in range(1, args.count + 1):
            action_id = f"{run_id}-{index}"
            payload = {
                "action_id": action_id,
                "action_type": "payment.create",
                "tenant_id": "default",
                "agent_id": "stand",
                "amount_minor": 1000,
                "currency": "RUB",
                "payee": "acme",
                # A unique purpose per action: the duplicate detector keys on
                # action_type+payee+amount+currency+purpose and would turn all
                # but the first action into ASK/DUPLICATE_ACTION.
                "purpose": f"trace-shadow-soak-{index}",
                # semantics=enforce requires an S5 mandate; without one the
                # runtime raises "S5 requires a mandate_id" before S6-S8.
                "mandate_id": "mandate-soak",
            }
            started = time.perf_counter()
            response = api.post(
                "/v1/actions",
                json=payload,
                headers={"Authorization": f"Bearer {operator}"},
            )
            durations.append((time.perf_counter() - started) * 1000.0)
            body = response.text
            (workdir / f"action-{index}.json").write_text(body, encoding="utf-8")
            if response.status_code != 200:
                failures.append(
                    {"action_id": action_id, "status": response.status_code, "body": body}
                )
                print(f"  {action_id} -> HTTP {response.status_code}: {body[:200]}")
                continue
            record = response.json()
            decision = str(record.get("decision"))
            decisions[decision] = decisions.get(decision, 0) + 1
            if record.get("executed"):
                settled += 1
            else:
                failures.append(
                    {"action_id": action_id, "status": 200, "body": f"not executed: {body}"}
                )
            if index % 10 == 0:
                print(f"  {index}/{args.count} settled={settled} last={decision}")

        after = t3_stats(api, admin)
        print("== after metrics ==")
        print(json.dumps(after, sort_keys=True))
        delta = {key: after.get(key, 0) - before.get(key, 0) for key in after}
        print("== deltas ==")
        print(json.dumps(delta, sort_keys=True))
    finally:
        api.close()

    print("== read-path export gate (shadow) ==")
    auditors = client(args.base, certs / "auditor-1.crt", certs / "auditor-1.key")
    try:
        export = auditors.get(
            "/v1/audit/export", headers={"Authorization": f"Bearer {auditor}"}
        )
        verify = auditors.get(
            "/v1/audit/verify", headers={"Authorization": f"Bearer {auditor}"}
        )
    finally:
        auditors.close()
    audit_valid = bool(verify.json().get("valid")) if verify.status_code == 200 else None
    export_headers = {
        name: value
        for name, value in export.headers.items()
        if name.lower().startswith("x-trace-conformance")
    }
    export_lines = len([line for line in export.text.splitlines() if line.strip()])
    print(f"status: {export.status_code}")
    for name, value in sorted(export_headers.items()):
        print(f"{name}: {value}")
    print(f"export lines: {export_lines}")

    ordered = sorted(durations)
    summary = {
        "run_id": run_id,
        "base_url": args.base,
        "count": args.count,
        "settled": settled,
        "decisions": decisions,
        "failures": failures,
        "latency_ms_avg": round(sum(durations) / len(durations), 1) if durations else None,
        "latency_ms_p95": (
            round(ordered[min(len(ordered) - 1, int(len(ordered) * 0.95))], 1)
            if ordered
            else None
        ),
        "metrics_before": before,
        "metrics_after": after,
        "metrics_delta": delta,
        "export_status": export.status_code,
        "export_headers": export_headers,
        "export_lines": export_lines,
        "audit_verify": audit_valid,
    }
    summary_path = workdir / "summary.json"
    summary_path.write_text(json.dumps(summary, indent=2, sort_keys=True), encoding="utf-8")
    print(f"audit verify: {audit_valid}")
    print(f"summary: {summary_path}")
    return 0 if not failures and export.status_code == 200 else 1


if __name__ == "__main__":
    raise SystemExit(main())
