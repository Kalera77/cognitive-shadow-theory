# Границы репозиториев и правила «не смешивать» (26.11.2026)

**Контекст:** проекты уже разделены по каталогам/репозиториям. Проблема не в количестве репозиториев, а в **дублировании formal-кода и перекрытии продуктовых ролей**. Этот документ фиксирует, кто владеет чем, что можно импортировать и что подлежит удалению/заморозке.

**Статус 26.11.2026:** P0-аксиомы удалены из stale-снимков (`theory/src`, `FORCED_REPORT/02_formal/coq/src`) и помечены read-only; `scripts/check_boundaries.py` проходит; `ETHICS_CONTRACT.yaml` v1 и conformance-тест `es_monitor` добавлены. Продуктовый канон — `es_monitor`; `entropy-shield/genai/agent_monitor` помечен deprecated.

---

## 1. Фактическая карта

| Репозиторий | Фактическая роль | Что внутри | Проблема |
|---|---|---|---|
| `D:\cognitive-shadow-theorem` | **Канонический formal-код** | `src/` 51 `.v`, `tla-spec/` 13 `.v` + TLA, `ru/`, `preprints/`, `replication_kit/`, `cosmoai-formal/` | `ru/` дублирует docs-репозиторий; `cosmoai-formal/` — старый отдельный проект (38 `.v`, не собирается) |
| `D:\cognitive-shadow-theory` | **Канонические тексты/эмпирика** | `ru/`, `en/`, `ru/EMPIRICAL/SDT_ENT`, `src/` 43 `.v`, `tla-spec/` 5 `.tla` | **содержит устаревшую копию Coq/TLA**; 43 файла пересекаются с theorem, 6 отличаются, 8 новых отсутствуют |
| `D:\FORCED_REPORT` | **Клинический протокол + runtime + research** | `01_protocol`, `02_formal` (полная копия Coq/TLA), `03_runtime`, `04_research`, `05_clinical` | `02_formal/coq` — **редактируемая копия** theorem-репозитория; `archive_prev/`, `_prev_flat/` — тройное дублирование |
| `D:\entropy-shield` | **Платформа** (XDR/core/backend/GenAI) | `core/`, `agent/`, `backend/`, `genai/`, `probe/`, `enforcer*/`, `dashboard/` | v2.9; `genai/agent_monitor` и agent-слой пересекаются с `es_monitor` — считать legacy/адаптером |
| `D:\es_monitor` | **Канонический Agent Monitor** (runtime SDK) | `python/entropyshield/{core/identity,core/oracle,api,mcp_proxy,...}`, `rust/`, `tests/`, `docs/` | v3.4; **именно его логика — цель доказательств и мостов**; не хранит Coq-код |
| `D:\root-cause-analyzer` | **RCA product** (Cognitive Incident Analyzer v8) | `api.py`, `causal_analyzer.py`, `akdip/`, `dada/`, `cwcp` | корневого `README.md` нет (только `docs/README.md`); не должен зависеть от Coq |
| `D:\cognitive-shadow-theory\ru\EMPIRICAL\SDT_ENT` | **Эмпирическое исследование SDT** | `data_raw`, `data_processed`, `results`, `src`, `zenodo` | данные/код исследования смешаны с docs-репозиторием |

**Канонический Agent Monitor:** `D:\es_monitor`.
Именно его модули — целевая семантика для Coq/TLA:

| Coq / TLA | `es_monitor` |
|---|---|
| `Ethics/Consent.v` | `core/operator/consent.py` |
| `Ethics/IntentPreservation.v` | `core/identity/{aia,bec,guard,keystore,nonce_store,signer,control}.py` |
| `Ethics/SanctionGate.v` | `core/identity/{sanction_gate,sanction_gate_redis}.py`, `core/oracle/enforcer.py` |
| `Ethics/GovernanceGraph.v` | `core/oracle/state_machine.py`, `core/oracle/consumer.py` |
| `Ethics/TemporalRefinement.v`, `Liveness.v` | `core/oracle/{event_bus,consumer}.py`, `mcp_proxy/{proxy,sequence_guard}.py` |
| `tla-spec/GovernanceGraph.tla`, `CoqTLA_*` | `core/oracle/state_machine.py` + `api/oracle_service.py` |
| API/protocol contract | `api/{aia_service,oracle_service,models}.py` |

`entropy-shield/genai/agent_monitor` и его agent-слой — **legacy/адаптер**, не второй канон.

**Проверка дублей:**
- `theory/src` 43 `.v` — все имеют такой же путь в theorem; 6 файлов отличаются, 8 модулей theorem отсутствуют.
- `theory/tla-spec` — 5 `.tla`/5 `.cfg` против 17/17 в theorem.
- `theory/src/GlobalParameters.v` и `FORCED_REPORT/02_formal/coq/src/GlobalParameters.v` **всё ещё содержат `Axiom min_profile_variation`** (P0, удалённый в theorem 26.11).
- `FORCED_REPORT/02_formal/coq` содержит `src`, `_prev_flat`, `archive_prev` — три слоя одной formal-копии.

---

## 2. Каноническое владение

| Артефакт | Единственный владелец | Потребители |
|---|---|---|
| Coq `.v` (core/ethics/protocols/bridge) | `cognitive-shadow-theorem` | theory (цитаты), FORCED_REPORT (pinned formal), продукты (только API-контракт) |
| TLA⁺ `.tla`/`.cfg` | `cognitive-shadow-theorem` | theory (docs), FORCED_REPORT (pinned), CI |
| Проза/статьи/эмпирические протоколы | `cognitive-shadow-theory` | внешние читатели, Zenodo |
| `SDT_ENT` данные/результаты | `cognitive-shadow-theory` (research) | статья, prereg |
| Клинический протокол/CRF/IRB | `FORCED_REPORT` | клинические партнёры |
| Agent Monitor runtime | `es_monitor` | продажа/интеграция |
| XDR/GenAI/core платформы | `entropy-shield` | продажа/интеграция |
| RCA | `root-cause-analyzer` | отдельный продукт |

**Правило:** ни один потребитель не хранит **редактируемую** копию чужого formal-кода. Допустимы только:
- pinned submodule;
- read-only vendor snapshot с `UPSTREAM.md` (commit/DOI/дата);
- сгенерированные контракты (JSON/YAML), а не исходники.

---

## 2a. Этика: нормативная теория vs продуктовая реализация

Этика — не «продуктовый код» и не «ещё одна копия в es_monitor». Её нужно разделить на три вещи:

| Слой | Где живёт | Что входит |
|---|---|---|
| **Нормативная теория** | `cognitive-shadow-theorem` (пакет `ethics/`) | P1–P6 как предикаты, `N1`, `Impermissible`, арбитраж/приоритеты, `ProxyKind`, `ValidConsent` (операционная модель), теоремы; P2/P3 явно помечены как постулированные/операторские |
| **Контракт** | `cognitive-shadow-theorem/contracts/ETHICS_CONTRACT.yaml` (v1.0.0) | Consent-поля, `ProxyKind`, порядок приоритетов, `Decision`, `AuditEntry`, коды отказов; версия фиксируется в `es_monitor/docs/ETHICS_DEPENDENCY.md` |
| **Продуктовая реализация** | `es_monitor` | `core/operator/consent.py`, `proxy`-маппинг, consent store, audit, API `/consent`, enforcement, тесты поведения |

`es_monitor` **ссылается** на этику, но не переписывает её:
- импортирует только сгенерированный контракт/пакет, не Coq;
- в `es_monitor/docs/ETHICS_DEPENDENCY.md` фиксирует commit/версию контракта;
- `tests/test_ethics_conformance.py` проверяет: поля Consent, `ProxyKind`, порядок приоритетов, expired/revoked, коды решений/аудита;
- если поведение расходится с контрактом — это баг продукта, а не «новая этика».

**Разграничение моделей:**
- `Ethics/Consent.v` — **операционная** модель для продукта; её поля должны совпадать с product-схемой (`granted_at`, `standard`, `source` сейчас отсутствуют — это надо исправить).
- `ShadowEthics_v3_Foundations.Consent` — **нормативная** абстракция; не выдавать её за product-схему.
- Мост «нормативная модель ↔ операционная» должен быть отдельной теоремой/контрактом, а не подменой одного `Consent` другим.

**Чего нельзя:**
- копировать `ShadowEthics_v3_*.v` в `es_monitor`;
- заявлять, что `es_monitor` «доказывает» P1–P6;
- менять `Consent.v` без bump `CONTRACT_VERSION` и без падения conformance-тестов;
- смешивать P2/P3 (постулаты) с P1/P5/P6 (выводы из N1) в продуктовых claims.

---

## 3. Направления зависимостей

```
cognitive-shadow-theorem  (Coq/TLA, no products)
        │  tagged release / opam / submodule
        ├──> cognitive-shadow-theory   (docs + empirical; no .v/.tla)
        ├──> FORCED_REPORT             (clinical; formal = pinned submodule)
        └──> es_monitor                (canonical Agent Monitor; protocol contract only, not Coq)

entropy-shield (platform: XDR/GenAI/backend)  ── adapter ──> es_monitor (Agent Monitor)
        └── Agent Monitor в платформе — legacy, не канон

root-cause-analyzer  — независим; интеграция только через API
```

Запрещено:
- `cognitive-shadow-theory` → любой `.v`/`.tla` (docs не собирают formal);
- `FORCED_REPORT` → редактируемая копия `src/`;
- product → импорт Coq-модулей или копирование теорем;
- `root-cause-analyzer` → зависимости от EntropyShield-кода без явного контракта;
- `entropy-shield` и `es_monitor` → два разных Agent Monitor с разными версиями.

---

## 4. Что сделать в первую очередь

### Шаг 1. P0-распространение (сегодня)
1. Обновить/удалить `theory/src/GlobalParameters.v` (там ещё `min_profile_variation`).
2. Обновить/удалить `FORCED_REPORT/02_formal/coq/src/GlobalParameters.v`.
3. Не собирать эти копии; если они нужны как артефакт — пометить `READ-ONLY SNAPSHOT` и указать commit theorem.

### Шаг 2. Убрать formal-код из docs-репозитория
- `cognitive-shadow-theory/src` и `tla-spec` — удалить или заменить на `formal-snapshot/` с `README` «mirror of theorem@<commit>, do not edit».
- Удалить `_CoqProject`, `Dockerfile`, `docker-compose.yml`, `Makefile` из docs-репо, если они относятся к formal-сборке.
- В `README` — ссылка на theorem и версию; `UPSTREAM.md` с commit/DOI.

### Шаг 3. FORCED_REPORT → потребитель formal
- `02_formal/coq` → git submodule на `cognitive-shadow-theorem` (pinned tag).
- `_prev_flat/`, `archive_prev/` — в `archive/` с явной датой, не в сборке.
- Уникальные клинические модули (`ForcedReportDecision_v3`, `Theorem11`) остаются в theorem; FORCED_REPORT их не редактирует.
- `02_formal/PROVENANCE.md` — commit, дата, какие модули использованы.

### Шаг 4. `entropy-shield` и `es_monitor` — роли зафиксированы
- **`es_monitor` — канонический Agent Monitor.** Его логика — цель доказательств и мостов; версия 3.4, 2761 тест.
- **`entropy-shield` — платформа XDR/GenAI/backend.** Agent Monitor-код в `genai/agent_monitor` и agent-слое — legacy/адаптер: не развивать как второй канон, не заявлять как отдельный Agent Monitor.
- Если платформе нужен Agent Monitor — использовать `es_monitor` как зависимость/сервис, а не копию.
- Версии не смешивать: platform v2.9 и Agent Monitor v3.4 — разные релизы, у каждого свой `VERSION`.

### Шаг 5. SDT_ENT
- Оставить как research-подкаталог theory, но отделить данные от документации: `research/sdt_ent/`.
- Либо вынести в отдельный data-репозиторий; theory хранит только статью и ссылку.
- Зафиксировать `PREREG`/датасет/скрипты; не смешивать с `ru/docs`.

### Шаг 6. RCA
- Добавить корневой `README.md` (сейчас только `docs/README.md`).
- Явно указать: не зависит от Coq/теории; `entropyshield_demo_cia.py` — интеграционный demo, не часть formal.
- Если использует `CWCP/φ`, вынести контракт в docs, не копировать формулы.

---

## 5. Контракты между репозиториями

1. **`cognitive-shadow-theorem`** публикует:
   - git tag/DOI;
   - `VERSION`;
   - Coq package/`_CoqProject`;
   - `CONTRACT.md`: состояния, действия, Consent-схема, версия TLA.
2. **`cognitive-shadow-theory`** хранит `UPSTREAM.md`: commit theorem, дата, какие результаты цитируются.
3. **`FORCED_REPORT`** — `02_formal/UPSTREAM.md`: commit theorem + список клинических модулей.
4. **`es_monitor`/`entropy-shield`** — `PROTOCOL_VERSION`: версия контракта, которую они реализуют; без Coq-копий.
5. **`SDT_ENT`** — `DATA_VERSION`, `PREREG`, checksum.

---

## 6. CI-проверки «не смешивать»

- В theory: запрет файлов `*.v`, `*.tla`, `_CoqProject`.
- В FORCED_REPORT: `02_formal/coq` — submodule или read-only snapshot; CI проверяет, что нет локальных изменений.
- В products: запрет импорта `cognitive_shadow`/Coq; только generated contract.
- Дубликаты: hash-сравнение `GlobalParameters.v`, `AlgorithmicEntropy.v`, `ForcedReportDecision_v3.v` между репозиториями; расхождение → fail.
- README: обязательные поля `UPSTREAM`, `VERSION`, `ROLE` (formal/docs/clinical/product/research).

---

## 7. Критерий готовности

1. `GlobalParameters.v` существует **в одном** месте — theorem; остальные ссылаются на pinned commit.
2. `cognitive-shadow-theory` не содержит `.v`/`.tla`.
3. `FORCED_REPORT` не содержит редактируемого `src/` (submodule/snapshot only).
4. `entropy-shield` и `es_monitor` не дублируют Agent Monitor; роли зафиксированы.
5. `SDT_ENT` и RCA имеют явные README/границы.
6. У каждого репозитория есть `UPSTREAM`/`VERSION`/`ROLE`; CI проверяет границы.
```
