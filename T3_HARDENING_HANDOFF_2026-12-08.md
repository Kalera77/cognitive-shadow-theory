# T3 hardening — handoff (new session)

## 1. Состояние

```text
Repo:    D:\finaction-guard   (WSL: /mnt/d/finaction-guard)
Branch:  docs/sync-2026-12-04
HEAD:    096ee46  docs(plan): record crypto oracle theorem
Status:  clean; синхронизирована с origin/docs/sync-2026-12-04
CI:      локальный self-hosted раннер (см. docs/CI_SELF_HOSTED.md)
         Formal #82 (5ee9013) success: tla, coq, tlaps
         CI #108/#109 success: test 3.11/3.12, contracts, postgres, ui, pkcs11
```

Свежие коммиты (эта сессия, 54 коммита от `d6b1249`):

```text
096ee46 docs(plan): record crypto oracle theorem
5ee9013 feat(t3): parameterise the core step by a verifier oracle
2d94f50 docs(plan): record TLAPS obligations and core negatives
0b45c54 ci(formal): install Java via apt for the TLA job
a19174a feat(formal): per-obligation TLAPS evidence and core CLI negatives
7f0848c feat(t3): export rollout counters and require a checker for shadow
c9ac388 docs(ci): describe the local self-hosted runner
97a0aee ci: route workflows to a self-hosted runner when configured
```

## 2. Что сделано (и чем подтверждено)

### Формальная часть

| Что | Где | Подтверждение |
|---|---|---|
| TSV-кодек: soundness **и completeness** | `formal/t3/T3Tsv.v`, `T3CoreImpl.v`, `T3TraceChecker.v` | `split_join_fields_safe`, `parse_render_core_line`, `parse_render_trace_line`; Coq 8.18 + Rocq 9.0, `coqchk` |
| **TLAPS: статусы по каждому обязательству** (#8 закрыт) | `scripts/tlaps_obligations.py`, `specs/logs/*.obligations.log` | 7 доказательств, **217 обязательств, 0 failed**; `tests/test_tlaps_logs.py`; Formal job |
| **Негативы core CLI** (#7 закрыт) | `scripts/t3_core_negatives.py` | 6 кейсов: arity/stage/leading-zero/bool → 2, stage jump → 1 |
| **Crypto oracle (P1)** | `formal/t3/T3CoreImpl.v` (+136 строк) | `core_step_v_requires_verify`, `core_step_v_contract`, `core_step_requires_present`; closed terms, `coqchk` clean; Formal #82 |

Матрица внешнего ревью: **#1–#9 закрыты** (`docs/T3_EXTERNAL_REVIEW_RESPONSE_2026-12-08.md`). Claims: 12 записей, C-012 — `PROVEN_MODEL` (принятие на S6+ ⇒ оракул одобрил).

### Инженерия T3

```text
strict JSON + JCS          core/json_canonical.py; ytrace-схема additionalProperties:false
generative differential    scripts/t3_trace_fuzz.py + trace_check --render (побайтовая сверка)
core-authoritative state   ключ (tenant, action), реплей по аудиту, drift-детект, shadow-счётчики
whole-trace gate           FINACTION_T3_TRACE_CHECK_MODE=off|shadow|enforce, перед S8-audit
crypto                     S6 self-verify, RFC 8032 векторы, GOST вне scope
protocol v2                FINACTION_T3_ATTESTATION_PROTOCOL=1|2, биндинг key_id/alg в JCS-тело
PKCS#11 / HSM              Pkcs11KeyProvider (Ed25519, non-exportable), SoftHSM CI job
AIA transport              mTLS (cert/key/CA), пул соединений, /ready через probe()
rollout guardrails         startup-валидация режимов; shadow требует TRACE_CHECK_COMMAND
metrics                    finaction_t3_stat{stat="trace_checked"|...} на /metrics
```

## 3. Что осталось (по приоритету)

### P0 — безопасность (делает только владелец)

OAuth-токен `gho_…` засветился в выводе при чтении Credential Manager. Отозвать:
GitHub → Settings → Applications → Authorized OAuth Apps, затем перелогин в Git Credential Manager.
После этого — удалить старую офлайн-регистрацию раннера `fg-linux-docker` (id 21), рабочая — `fg-linux-docker-2`.

### P1 — подключить реальный verify к `core_check` (2–4 дня)

Сейчас теорема про оракул — уровня модели, а CLI инстанцирует оракул как «подпись непуста».
Нужно решение по способу подключения:

```text
вариант A: core_cli.ml --verify-cmd <cmd>  (внешний верификатор, fail-closed по exit code)
           — не тянет новых зависимостей, но оракул = внешняя программа (доверенная граница)
вариант B: Ed25519-верификация внутри OCaml (digestif/mirage-crypto)
           — сильнее, но нужны opam-зависимости, которых нет в CI-образе
вариант C: оставить presence в CLI, а верификацию делать в Python до вызова ядра
           — не двигает TCB, но закрывает разрыв «verified — входной bool» на уровне сервиса
```

Рекомендация: **A** (быстро, проверяемо, честная граница) + тест: подмена подписи → core_check exit 1.

### P2 — продукт (вне репозитория)

```text
production PKI / CA ceremony (OpenBao 3-node seal, HSM-backed keys)
HSM key ceremony (PKCS#11-провайдер готов; нужен вендор-модуль + церемония)
compliance WORM off-host + PITR с подтверждёнными RPO/RTO на объёме
real PSP/EGRUL/KMS credentials, multi-rail
pentest / ФСТЭК / SOC2, Astra Linux / Postgres Pro
network policies в прод; зелёный прогон production gate на реальном стенде
chaos: AIA-down, disk-full, clock-skew — не покрыты
external audit package (матрица #1–#9 готова к отдаче)
```

### P3 — технический долг

```text
- _t3_core_states: unbounded dict (нет LRU), персист только реплеем по аудиту
- канонизация JCS только для T3-тела; audit/approval/evidence — legacy (нужна версия)
- whole-trace gate стоит на S8 (после коннектора): pre-side-effect вариант не спроектирован
- PROJECT_PLAN §9 всё ещё может содержать старые цифры — проверить при следующем коммите
- C-008 (trace conformance) остаётся PARTIAL: валидатор ловит нарушения, refinement к TLA нет
```

## 4. Как проверять

```bash
# Coq 8.18 + OCaml + дифференциалы (WSL, авторитетно)
wsl -e bash /mnt/d/cognitive-shadow-theory/t3work/final_trace_build.sh
# → coqc 7 модулей, coqchk, OCaml build, assumptions: none

# TLAPS: установлен в WSL (/opt/tlaps), 1.4.5
wsl -e bash -c 'cd /mnt/d/finaction-guard && PATH=/opt/tlaps/bin:$PATH \
  python3 scripts/tlaps_obligations.py --check specs/logs'

# Python
cd D:\finaction-guard && .\.venv\Scripts\python.exe -m pytest -q -p no:warnings
.\.venv\Scripts\python.exe -m ruff check .

# CI локально без минут GitHub
act -j test -P ubuntu-latest=catthehacker/ubuntu:act-latest --container-architecture linux/amd64
```

CI на self-hosted раннере:

```text
контейнер  finaction-runner (myoung34/github-runner), --network host
имя        fg-linux-docker-2, метки self-hosted,linux,x64
переменная репозитория CI_RUNNER=self-hosted  (runs-on: ${{ vars.CI_RUNNER || 'ubuntu-latest' }})
CI-воркфлоу сам не триггерится на ветку → workflow_dispatch:
  GitHub API POST /repos/Kalera77/finaction-guard/actions/workflows/ci.yml/dispatches
  (готовые скрипты: D:\cognitive-shadow-theory\t3work\gh_*.ps1)
push — под ci_push_lock.py, после CI — --release
```

## 5. Грабли (проверено на практике)

```text
- TRACE_CHECK_MODE=shadow без команды был тихим no-op → теперь startup error.
- Gate стоит на S8 ПОСЛЕ вызова коннектора и action.executed: при отказе деньги уже ушли,
  S8-событие не пишется, вызывающий получает ошибку. Поэтому порог включения — rejected=0.
- shlex.split на Windows ломает пути с обратными слэшами → в командах использовать posix-пути.
- specs/logs был в .gitignore (правило logs/) → добавлены исключения для *.obligations.log.
- actions/setup-java таймаутит на self-hosted → Java ставится apt (openjdk-17-jre-headless).
- contracts job требует fetch-depth: 0 (verify_freeze проверяет ancestry коммита).
- postgres-service публикует 55432 (5432 занят локальным стендом).
- pytest console-script не видит scripts/ без pythonpath = ["src", "."].
- CI #107/#108: postgres в контейнерном раннере виден только с --network host.
```

## 6. Решения, которые не пересматривать без причины

```text
- GOST R 34.10-2012 — вне scope (provider-side alg через AIA), см. FINAL_FREEZE_CHECKLIST.
- Protocol v2 НЕ включать по умолчанию: v1 остаётся дефолтом, v2 необратим.
- T3 rollout: semantics=enforce (уже требует гейт) → trace=shadow на цикл → trace=enforce.
- История коммитов не перезаписывалась: PROJECT_PLAN ссылается на хеши.
- JCS для audit/approval/evidence не включать без версионированной миграции.
```

## 7. Первые шаги новой сессии

1. Прочитать этот файл + `PROJECT_PLAN.md §3/§9` + `docs/T3_ROLLOUT.md`.
2. Проверить состояние: `git -C D:\finaction-guard status`, `git log -1`, `docker ps | findstr finaction`.
3. P1: подключить `--verify-cmd` к `core_cli.ml` (вариант A), тест «подмена подписи → exit 1»,
   обновить `T3_FORMAL_REFINEMENT` (граница оракула) и перепрогнать Formal.
4. Решение по rollout: прогон shadow на стенде → снять `finaction_t3_stat`.
