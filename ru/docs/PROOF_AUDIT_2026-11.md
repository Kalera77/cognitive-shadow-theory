# Аудит доказательств Cognitive Shadow: полнота, непротиворечивость, слои

**Дата:** 23 ноября 2026 г.
**Объект:** `D:\cognitive-shadow-theorem` — `src/` (48 модулей Coq), `tla-spec/` (17 TLA⁺-спецификаций, 13 Coq-модулей моста, документация), `axiom_audit.txt`, `coq_build.log`.
**Статус:** аналитический отчёт. Ничего в коде и теории не изменялось.
**Ограничение метода:** `coqc` в системе отсутствует; сборка не запускалась. Выводы получены статическим анализом исходников, журналов TLC и сопроводительных документов. Проверка «доказано» означает «в файле есть `Qed`, нет `Admitted`», а не «модуль скомпилирован в этой среде».

> **Постскриптум 26.11.2026:** TLAPS partial: `ShadowEthics_Step_Refines_Partial.tla` доказывает `Next_Refines_Proof` и `Spec_Refines_Manual` (15 obligations: action/bracket + PTL temporal manual spec). Полный `Spec => Abs!Spec` и TLA step-level 0/4 остаются открытыми; добавлен `Bridge_Next_consensus` (фактический `consensus_of_scores`, без фиксации 100, при условии отсутствия ABSTAIN-режима). Step-level TLA по-прежнему **0/4**; композиция с `EntropyShield_Composed_v3` не закрыта. Этот отчёт остаётся историческим.

---

## 0. Резюме

1. **Масштаб:** 48 модулей Coq в `src` + 13 модулей моста в `tla-spec` = 61 файл; **381** теорема/лемма (299 + 82); **0 `Admitted`**, но **1 `Abort`** (незавершённое доказательство в этике).
2. **Аксиоматика:** **388 `Axiom` + 305 `Parameter`** = 693 декларации-допущения. `axiom_audit.txt` покрывает только **290** из них и **33** модуля; этика v3 и новые модули в аудит не входят.
3. **Сборка:** в `_CoqProject` входят **46 из 48** модулей; `Protocols/ForcedReportDecision.v` и `Protocols/FormalEthicsPrinciples.v` — вне сборки; 13 модулей моста собираются отдельно и тоже не входят в корневой проект.
4. **Полнота неоднородна:** ядро и динамика держатся на сотнях аксиом (94+175), этика — 82 аксиомы, продукт — 0 аксиом (50 теорем), но на условном мосте с 5 гипотезами.
5. **Непротиворечивость нарушена на уровне моделей:** два несовместимых `Consent`, два разных `forced_report_decision_soundness`, два `AuditLog`, четыре разных определения `QuarantineThreshold`, три — `ρ_max`, три — `φ_crit`.
6. **Мост условен:** `Bridge_Extract_derived` требует 5 гипотез (в плане заявлено 3); `Refinement` применим только к стуттер-замыканию, потому что однородности ломаются 10 из 18 действий; `SafetyInvariant` встроен в `Init_Full` и постусловия действий (тавтологичен).
7. **TLA⁺:** TLC-подтверждение есть для **8 прогонов** (включая 4 композиционных, из них 2 тривиальных/слабых); step-level `Next_Refines` — **0/4**; композиция с основным `EntropyShield_Composed_v3` **заблокирована** архитектурным разрывом.
8. **Документация отстаёт от кода:** «47 файлов», «9 модулей, 1 Admitted», «55/55» — не совпадают с фактическими 48 модулями, 0 Admitted и 1 Abort; шапки 6 модулей моста помечены «WIP/scaffolding Q3 2027», хотя относящиеся к ним теоремы уже доказаны.
9. **Классификация:** ядро — 12 модулей, динамика — 19, этика — 8, клиника/протокол — 3, продукт — 3, legacy (вне сборки) — 2, расширения — 1.
10. **Главный риск для корпуса `ru`:** документы ссылаются на «единственную формальную этику», тогда как в коде сосуществуют две параллельные формализации, а продуктовые константы (`φ_crit`, `ρ_max`, `QuarantineThreshold`) не совпадают с ядерными.

---

## 1. Инвентарь и классификация по слоям

### 1.1. Сводка по слоям

| Слой | Модулей | Теорем/лемм | `Axiom` | `Parameter` | В сборке |
|---|---:|---:|---:|---:|---|
| **Ядро** (статическое) | 12 | 24 | 94 | 115 | 12/12 |
| **Динамика** | 19 | 77 | 175 | 84 | 19/19 |
| **Этика** (нормативное ядро) | 8 | 76 | 82 | 73 | 8/8 |
| **Клиника / протокол** | 3 | 23 | 19 | 19 | 3/3 |
| **Продукт** (runtime governance) | 3 | 50 | 0 | 0 | 3/3 |
| **Legacy** (параллельная формализация) | 2 | 13 | 14 | 14 | **0/2** |
| **Расширения** (SDT) | 1 | 36 | 4 | 0 | 1/1 |
| **Итого `src`** | **48** | **299** | **388** | **305** | **46/48** |
| **Мост Coq↔TLA** (`tla-spec/CoqTLA_*.v`) | 13 | 82 | 0 | 0 | отдельно |

### 1.2. Ядро (12)

`GlobalParameters.v`; `Quantum/` — `Hilbert`, `QuantumState`, `ChannelLimits`, `QuantumQualiaMap`, `QuantumErrorCorrection`; `Phenomenological/` — `QualiaBasis`, `Collapse`; `Principles/AlgorithmicEntropy`; `Complexity/QualiaReducibility`; `HigherHilbert/Homotopy`; `Expansion/CognitiveShadow_Complete.v`.

Назначение: статическая аксиоматика, `δ_min(M)`, Теорема 1′, 3.8, 3.10–3.12, вывод `T(ε)`. Аксиоматизация высокая (96 `Axiom`), но это в основном физические и калибровочные допущения; число теорем мало (29) — слой «дорогой» по допущениям и «дешёвый» по результатам, что ожидаемо для фундамента.

### 1.3. Динамика (19)

`Expansion/`: `A20_ICU_NoiseBound`, `A20_MeasurementError`, `A29_Orchestrator_Stability`, `CascadeMergeStability`, `ComputationalSynergy`, `Interfaces_Deadband`, `InterfacesMatrix`, `InterfacesTheorem6`, `InterfacesTheorem7`, `ParasitismTheorem`, `PhiFromInterfaces`, `PhiHierarchy`, `QuarantineSynergyLimit`, `RecursiveStabilityTheorem`, `ResonanceLimitFull`, `StreamingEntropy`, `SystemProfile`, `Theorem8_Degradation`, `Theorem10_SignatureObservability`.

Назначение: Теоремы 2, 3.9, 4–10, интерфейсы, оркестратор, деградация. Наибольшая аксиоматическая нагрузка: `RecursiveStabilityTheorem` — 38 `Axiom`, `Theorem8_Degradation` — 37, `GlobalParameters` — 30, `CognitiveShadow_Complete` — 25 (последние два учтены в ядре/динамике по месту).

### 1.4. Этика (8)

`Ethics/ShadowEthics_v3_Foundations`, `_Relational`, `_Arbitration`, `_ProxyConsent`, `_Operator`, `_Alignment`, `_MultiAgent`; `Extensions/ShadowEthicsInvariants`.

Назначение: N1/M2/M1 → P1–P6, арбитраж, операторский слой, multi-agent. Аксиоматизация: `Foundations` — 23 `Axiom` + 26 `Parameter`, `MultiAgent` — 18+11, `Alignment` — 15+10, `Relational` — 10+5. `ShadowEthicsInvariants` — 6 аксиом-мостов к динамике.

### 1.5. Клиника / протокол (3)

`Ethics/ForcedReportDecision_v3.v` (8 теорем, 9 `Axiom`), `Ethics/ShadowEthics_v3_ClinicalAudit.v` (12 теорем, 6 `Axiom`), `Theorem11_FORCED_REPORT_Safety.v` (3 теоремы, 4 `Axiom`).

Это не «ядро этики», а прикладной слой: решение FORCED_REPORT и его аудит. По смыслу — клинический продукт; в корпусе его следует относить к этико-клиническому приложению, а не к P1–P6.

### 1.6. Продукт (3)

`Ethics/Consent.v` (11 теорем, 0 аксиом), `Ethics/GovernanceGraph.v` (18, 0), `Ethics/IntentPreservation.v` (21, 0).

Это runtime-слой governance: модель согласия 1:1 с Python, граф состояний 1:1 с `GovernanceGraph.tla`, целостность намерения поверх моста. Формально самый «чистый» слой (0 аксиом), но зависит от моста и от продуктовых констант.

### 1.7. Legacy (2, вне сборки)

`Protocols/ForcedReportDecision.v` (4 теоремы, 1 `Axiom`) и `Protocols/FormalEthicsPrinciples.v` (9 теорем, 13 `Axiom`, 14 `Parameter`, включая P1 как `Principle0_LiberatingIncomprehensibility`).

Ни один модуль их не импортирует, в `_CoqProject` они не входят. Это **старая параллельная формализация**, на которую при этом ссылаются документы корпуса (см. §6).

### 1.8. Расширения (1)

`Extensions/SDTMicrofoundations.v` — 36 теорем, 4 аксиомы; социо-экономическое расширение, не ядро и не продукт.

### 1.9. Мост Coq↔TLA (13)

`CoqTLA_State`, `_Init`, `_Derived`, `_Safety`, `_Next`, `_Next_Full` — модель Combined; `_Bridge`, `_Bridge_Protocol`, `_Bridge_FRState`, `_Bridge_Extract`, `_Bridge_Derived`, `_Bridge_Derived_Full`, `_Bridge_Next` — семантический мост. Всего 82 `Qed`, 0 `Admitted`, 0 `Axiom`/`Parameter`.

---

## 2. Полнота доказательств

### 2.1. Формальные показатели

| Показатель | Значение | Комментарий |
|---|---:|---|
| Файлов Coq | 61 | 48 `src` + 13 мост |
| Теорем/лемм | 381 | 299 + 82 |
| `Qed` | 381 | по числу деклараций |
| `Admitted` | **0** | подтверждено |
| `admit` как тактика | **0** | слово встречается только в комментариях |
| `Abort` | **1** | `Ethics/ShadowEthics_v3_Operator.v`, теорема `high_risk_deployment_requires_layer` (стр. 371–397): классический шаг не доведён |
| `Axiom` | 388 | логические допущения (после удаления вложенных комментариев) |
| `Parameter` | 305 | константы/предикаты без определения |
| Покрытие `axiom_audit.txt` | 290 записей / 33 модуля | аудит неполон: 693 против 290, этика v3 — 0 записей |
| Модулей в сборке | 46/48 | `Protocols/*` — вне |
| TLC | 8 прогонов / 17 спецификаций | 2 из 8 — тривиальные/слабые; 6 старых журналов в `logs/` |

### 2.2. Что действительно доказано, а что аксиоматизировано

- **Ядро:** доказаны Теорема 1′ (`CognitiveShadow_Full`), 3.8 (`quantum_qualia_irreducibility`), 3.12 (`Theorem_3_12`), линейная граница энтропии, `predictability_horizon`. Остальное — определения и аксиомы.
- **Динамика:** Теорема 3.9 (`parasitism_limit_param`), 4, 5, 6 (weak/strong), 7, 8 (`Theorem_8_degradation`, `metacognitive_paradox`), 9 (`Metacognitive_Collapse_Weak/Strong`), 10 (набор лемм AUC). Это самые содержательные результаты корпуса.
- **Этика:** P1–P6 в рамках A/B/C, арбитраж (`priority`, `arbitrate`, `pick_min`), operator layer (O1–O4), multi-agent. Доказательства условны относительно 82 аксиом в 8 активных модулях; ещё 14 — в legacy `Protocols/*` (вне сборки). Часть аксиом — нормативные посылки (N1, M2), часть — технические (`FrameC_ProportionalLiability` и др.).
- **Клиника:** `FORCED_REPORT_Safety`, `forced_report_decision_soundness` (в ethics-версии), аудит. Условны относительно порогов и `H_min_threshold`.
- **Продукт:** 50 теорем без аксиом — Consent, GovernanceGraph, IntentPreservation. Формально чисто, но семантика зависит от констант и моста.
- **Мост:** 82 `Qed`, 0 аксиом, но результаты условны (см. §3).

### 2.3. Три места, где «доказано» слабее, чем звучит

1. **`SafetyInvariant` тавтологичен.** `Init_Full := Init ∧ SafetyInvariant` (`CoqTLA_Safety.v:21–28`), а постусловия всех 18 действий прямо содержат `safety_state s' = DerivedStateFrom s' p` (`CoqTLA_Next_Full.v:117–121, 307–311`). Индукция `Reachable_Full_satisfies_SafetyInvariant` доказывает предикат, вложенный в базу и шаг; поведение модели его не выводит.
2. **`Refinement` вырожден.** Предпосылка требует `components_uniform ∧ agents_uniform ∧ mutual_info_uniform` для всех достижимых состояний. Но `DegradePhiRefl` меняет `phi_refl` одного агента, `SE_DegradePhi` — одной компоненты, `SE_IncreaseMutualInfo` — одной пары; 10 из 18 действий ломают однородность. Применимо только к стуттер-замыканию `Init`.
3. **`Bridge_Extract_derived` условна.** 5 гипотез: `params_match_governance`, `components_uniform`, `agents_uniform`, `mutual_info_uniform`, `no_consent`. В плане заявлены 3; в коде — 5 (`CoqTLA_Bridge_Derived_Full.v:189–197`). Дополнительно `extract_evidence` жёстко ставит `consensus := 100` и `intent_mismatch := false`, отключая FR/ABSTAIN-ветку (`CoqTLA_Bridge_Extract.v:79–80`).

### 2.4. TLA⁺: две серии данных и реальное покрытие

В репозитории сосуществуют **две разные серии** TLC-данных, и смешивать их нельзя.

**A. Журналы `tla-spec/logs` (сентябрь 2026, широкие конфигурации):**

| Спецификация | distinct | Глубина |
|---|---:|---:|
| `CognitiveShadow_Model.tla` | 18 992 160 | 34 |
| `ShadowEthicsInvariants.tla` | 225 000 | 22 |
| `FiveLayerPipeline.tla` | 23 587 | 20 |
| `FORCED_REPORT_Model.tla` | 265 946 | 9 |
| `FORCED_REPORT_AdaptiveThreshold.tla` | 571 758 | 10 |
| «deep_check» | 41 979 | 2009 |

**B. Таблица `PEER_REVIEW_REPORT` (14.11.2026, уменьшенные конфигурации):** 8 прогонов.

| Модель | distinct | Глубина | Тип |
|---|---:|---:|---|
| ShadowEthics | 3 750 | 20 | full state-level |
| FiveLayer | 23 | 8 | full (identity mapping) |
| CognitiveShadow | 62 | 3 | partial: Abs-константы, Conc = stuttering |
| FORCED_REPORT | 34 922 | 3 | partial: то же |
| EntropyShield_Combined | 90 000 | 27 | TLC-only, отдельный Abs |
| Composition_2modules | 90 000 | 27 | тривиально (`Conc = Abs`) |
| Composition_2modules_Weak | 90 000 | 27 | non-trivial, но `Abs = WeakAbs` |
| Composition_4modules_Weak | 360 000 | 27 | 4 модуля, CS/FR — только toggles |

**Покрытие:** 17 файлов `.tla`; TLC-подтверждение есть для 8 прогонов; `.cfg` — 17, но не 1:1 к `.tla` (нет `EntropyShield_WeakAbs.cfg`, `FORCED_REPORT_States.cfg`; есть лишние `ShadowEthics_Refines_Abs.cfg` и др.). Заявление «до 360 000 состояний» относится к `Composition_4modules_Weak`, а не ко всем моделям; state-level модули дают максимум 3 750 distinct.

**Что именно доказано на уровне TLA⁺:**

- TLAPS: **только** `Init_Refines` для ShadowEthics — 55/55 обязательств.
- Step-level `Next_Refines`: **0/4**, скелет на Q1 2027 (покрыты CASE 1 и CASE 13).
- Композиция с **основным** `EntropyShield_Composed_v3` **заблокирована**: `safety_state` выводится только из SE-переменных, FL-переменные в derivation не входят; контрпример — `alert_level = "CRITICAL"` при нормальных SE-переменных даёт `NORMAL`, тогда как FL-логика требует `QUARANTINE`. Композиция «проходит» только против отдельного `EntropyShield_Combined` (14 переменных) или `WeakAbs`, и только в TLC, без TLAPS.

### 2.5. CS full refinement: «математически невозможно» — условно

Документы (`PEER_REVIEW_REPORT`) утверждают, что полный refinement CognitiveShadow невозможен, и обосновывают это отсутствием целочисленного решения уравнения `MaxEntropy³ = 800·phi_max`. Проверка показывает:

- уравнение действительно не имеет целых решений при дополнительном допущении `MaxEntropy = phi_max` (`x³ = 800x` → `x² = 800`, целого нет);
- но при других соотношениях решения есть: `MaxEntropy = 20`, `phi_max = 10`; сами документы используют `MaxEntropy = 10`, `phi_max = 5` в варианте редизайна;
- арифметика в отчёте содержит ошибки: `14³/100 = 27,44`, а не 27; `5³/100 = 1,25`, а не 1.

Следовательно, корректная формулировка — «полный refinement невозможен **в текущей модели и при выбранном `MaxEntropy = phi_max`**», а не «математически невозможен» вообще.

---

## 3. Непротиворечивость: карта конфликтов

### 3.1. Конфликты уровня модели (критичные)

| № | Что | Где | Суть | Последствие |
|---|---|---|---|---|
| **C1** | Два `Consent` | `Ethics/Consent.v:24–35` vs `ShadowEthics_v3_Foundations.v` (`Record Consent`) | Разные поля и сигнатуры: строковые id и `ValidConsent c now` против `Agent/Action/Scope/Time` и `Parameter ValidConsent c a act t`. | Продуктовый consent (исполнимый) не связан с этическим (неинтерпретированным). Доказательства Consent.v ничего не говорят о Foundations. |
| **C2** | `proxy_priority` | `Consent.v` (`ProxyKind`) vs `ShadowEthics_v3_ProxyConsent.v` (`ProxySource`) | Одинаковые числовые приоритеты, разные типы. | Дублирование без моста; изменение одной таблицы не отразится на другой. |
| **C3** | `forced_report_decision_soundness` | `Protocols/ForcedReportDecision.v:67` vs `Ethics/ForcedReportDecision_v3.v:212` | Одно имя — разные утверждения: `locked_state_sound` против `∀ patient t, CanActivate → …`. | Документы, ссылающиеся на «теорему soundness», неоднозначны; модули несовместимы по смыслу. |
| **C4** | `AuditLog` | `GovernanceGraph.v:185` (пары состояний) vs `ShadowEthics_v3_Arbitration.v:156` (`AuditEntry`) | Разные типы журнала. | Аудит продукта и аудит этики не сходятся; «1-в-1 с Coq» неверно для журнала. |
| **C5** | Пороговые константы | `GlobalParameters` (`QuarantineThreshold = ln 2 ≈ 0.693`), `A20_MeasurementError`/`PhiHierarchy` (`0.5`), `GovernanceGraph` (`2`, шкала 0–10), `Foundations`/`FormalEthicsPrinciples`/`A20_ICU` (Parameter) | Одно имя — разные значения и шкалы; модули не импортируют друг друга, равенства не доказаны. | Продуктовые решения и ядерные теоремы используют разные пороги; перенос результатов между слоями не обоснован. |
| **C6** | `ρ_max` | `GlobalParameters` (`0.85`), `ShadowEthics_v3_Relational`/`ResonanceLimitFull` (Parameter), `GovernanceGraph` (`3`), доки — `≈0.50` | Четыре разных источника. | «Единая константа» не существует; калибровка не переносится. |
| **C7** | `φ_crit` | `Foundations`/`RecursiveStabilityTheorem`/`FormalEthicsPrinciples` (Parameter), `ShadowEthicsInvariants` (`0.4`), `GovernanceGraph` (`3`, шкала 0–10) | Нет единого значения/шкалы. | Сравнение φ с порогом в разных слоях несопоставимо. |
| **C8** | Две формализации этики | `Ethics/ShadowEthics_v3_*` (активная, в сборке) vs `Protocols/FormalEthicsPrinciples.v` (вне сборки, P1–P6 + P1) | Параллельные наборы аксиом и теорем; ничего не импортируют друг друга. | Документы цитируют `FormalEthicsPrinciples.v` как основную верификацию, хотя активна другая ветка. |

### 3.2. Конфликты документации с кодом (важные)

| № | Утверждение в `ru`/доках | Факт |
|---|---|---|
| **D1** | «43 модуля Coq» (README) | 48 в `src` (+13 мост) |
| **D2** | «26 модулей» (MATURE_STATUS §2.4), «27 модулей» (docs/Documentation, ENTSHIELD) | 48 |
| **D3** | «36 модулей / 290 аксиом» (AXIOM_REGISTRY) | 48 модулей; 693 декларации; аудит покрывает 33 модуля / 290 записей |
| **D4** | Теорема 2 — модуль `ResonanceLimitFull.v` (core §3.4) | `ResonanceLimit_Theorem` — в `CognitiveShadow_Complete.v`; в `ResonanceLimitFull.v` только леммы |
| **D5** | Теорема 3.11 — `Homotopy.v` | в модуле только `Corollary merge_preserves_charge`, отдельной теоремы нет |
| **D6** | P1 — `PostulateP1_GiftOfIncomprehensibility.v` (core §2.6, §4, §11) | файла нет; P1 — `Principle0_LiberatingIncomprehensibility` в `Protocols/FormalEthicsPrinciples.v` (вне сборки) |
| **D7** | «Все инварианты верифицированы в `FormalEthicsPrinciples.v`» (core §7) | активная верификация — `ShadowEthics_v3_*`; `FormalEthicsPrinciples.v` вне сборки |
| **D8** | «9 модулей Coq, 1 Admitted» (архитектурный документ) | 48 модулей (или 9 этических), 0 Admitted, 1 Abort |
| **D9** | «47 файлов» (PEER_REVIEW_REPORT) | 48 `src` + 13 мост; 47 — устаревшее |
| **D10** | «55/55 TLAPS» (PEER_REVIEW) | относится к `Init_Refines` ShadowEthics; step-level `Next_Refines` — скелет |
| **D11** | «TLC до 360 000 состояний» | 360 000 — это `Composition_4modules_Weak`; state-level модули — максимум 3 750. В репозитории две серии данных: старые журналы (до 18,99 млн) и таблица PEER_REVIEW (8 прогонов) |
| **D12** | «13/13 `.vo`, 0 Admitted» (COQ_TLA_BRIDGE_PLAN) | `.vo`/`_CoqProject` в `tla-spec` нет; компиляция не подтверждена |
| **D13** | «9 governance states + ABSTAIN» | фактически **9 всего**, включая `ABSTAIN` (и в Coq, и в TLA⁺); формулировка даёт 10 |
| **D14** | «Coq bridge (12 файлов)» (REFINEMENT_MILESTONE_v2) | 13 модулей (PR и факт) |
| **D15** | «Combined ↔ Coq State» | `CoqTLA_State.v` — 28 полей и соответствует `EntropyShield_Composed_v3` (28 переменных); `EntropyShield_Combined` — 14 переменных. Документы смешивают два объекта |
| **D16** | `GovernanceGraph.tla` | существует (9 состояний, `DerivedState`/`NextState`/`Spec`), но в таблице спецификаций PR отсутствует |

### 3.3. Внутренние противоречия архитектурного документа (выборка)

Полный разбор — 23 пункта; наиболее существенные:

- **A1.** §14.1: «арбитраж не различает профиль» ↔ §3.10/§7.5: «с v3.2.0 различает в Decision» (`V5 = 2` для 3.9″-P).
- **A2.** «15 слоёв» ↔ 18 рамок в §4.1/§4.2 (0, 1, 1.5, 2, 2.5, …, 15); правило счёта не задано.
- **A3.** §4.4 объявляет «вне 15 слоёв» ровно те модули, которые в §4.1 пронумерованы как слои 12, 13, 1.5, 2.5.
- **A4.** §4.3 «слой 1 = Инфраструктура» ↔ §4.1/§4.2 (слой 1 = Adapters, слой 2 = Инфраструктура).
- **A5.** §6.2 «готово 15» ↔ сумма строк 17; «частично 0» ↔ Semantic помечен «частично».
- **A6.** §11.1 отправляет domain-specific проверки в будущее v2.9.0 ↔ §6.1/§10.1 фиксируют Domain Validation как реализованную.
- **A7.** «φ ≤ 2» в условии `QUARANTINE` ↔ φ ∈ [0,1] в терминологическом реестре.
- **A8.** «Реализует подмножество Shadow Ethics» (аннотация) ↔ «6/6 принципов полностью» (§6.2/§13).
- **A9.** Версия в имени файла 3.1 ↔ содержимое v3.2.

### 3.4. Противоречия в документации моста

- План трижды расходится по агентам: «`Agents=[0;1;2]` DONE (ноябрь 2026)» ↔ «сейчас `Agents=[0]`, расширение Q1 2027» ↔ «`Agents=[0;1;2]` — 2–3 дня».
- Сигнатуры теорем в плане ослаблены: 3 гипотезы вместо 5 (`Bridge_Extract_derived`), 4 вместо 6 (`Bridge_Next`).
- Шапки 6 модулей (`State`, `Init`, `Derived`, `Safety`, `Next`, `Extract`) помечены «WIP/scaffolding Q3 2027», хотя соответствующие определения и теоремы уже реализованы; два файла содержат TODO-черновики одной и той же теоремы, доказанной в третьем.
- `Bridge_Derived_Full.v` утверждает «Agents=[0], однородности не нужны» — при `Agents=[0;1;2]` в `CoqTLA_State.v:109` и использовании обеих гипотез.

---

## 4. Классификация: что к ядру, что к этике, что к продукту

### 4.1. Рекомендуемое отнесение

| Слой | Модули | Куда в корпусе |
|---|---|---|
| **Ядро** | 12 (см. §1.2) | `THEORY/` — core, dynamics (теоремы 1′, 3.8, 3.10–3.12) |
| **Динамика** | 19 (см. §1.3) | `THEORY/cognitive_shadow_dynamics.md`, §2.22–2.28 — только как раскрытия |
| **Этика** | 8 (см. §1.4) | `ETHICS/narrative`, `ETHICS/meta`, `ETHICS/specification` |
| **Клиника/протокол** | 3 (см. §1.5) | `ETHICS/clinical` + `ENTROPYSHIELD` (протокол FORCED_REPORT) |
| **Продукт** | 3 (Consent, GovernanceGraph, IntentPreservation) | `ENTROPYSHIELD` / `EXTENSIONS` — как продуктовый governance-слой, **не** как ядро теории |
| **Мост** | 13 `CoqTLA_*` | `ENTROPYSHIELD` (верификация продукта) |
| **Legacy** | 2 `Protocols/*` | архив или удаление; **не** ссылаться как на актуальную верификацию |
| **Расширения** | SDT | `EXTENSIONS/Microfoundations_for_SDT.md` |

### 4.2. Что это меняет в текущем корпусе `ru`

1. **Ядро:** из §7 убрать `FormalEthicsPrinciples.v` как «модуль верификации инвариантов»; P1 перенести в клинико-этический слой или пометить «эскиз в legacy-модуле».
2. **Этика:** различать «нормативное ядро» (`ShadowEthics_v3_*`) и «клинические процедуры» (`ForcedReportDecision_v3`, `ClinicalAudit`, `Theorem11`).
3. **Продукт:** `Consent`, `GovernanceGraph`, `IntentPreservation` и мост описывать как инженерный слой с собственными константами, явно указывая, что они **не** выводятся из ядра и используют другие шкалы.
4. **Реестр аксиом:** пересобрать на 48 модулях; разделить `Axiom` (логические допущения) и `Parameter` (константы/предикаты), иначе «290 аксиом» несопоставимы с «693 декларациями».
5. **TLA⁺:** в документах различать «проверено TLC» (6), «проверено TLAPS Init_Refines» (1), «скелет/заблокировано» (остальное).

---

## 5. Приоритеты исправления

### P0 — искажают истинность утверждений

1. **Унифицировать пороги.** Один модуль констант (`φ_crit`, `QuarantineThreshold`, `ρ_max`) либо явные параметры с доказанными соотношениями между слоями. Сейчас четыре значения одного порога.
2. **Развести два `Consent`.** Либо связать (`Consent.v` → экземпляр `Foundations.ValidConsent` с теоремой соответствия), либо переименовать и документировать как разные модели.
3. **Устранить дубль `forced_report_decision_soundness`.** Оставить одну формулировку; вторую — переименовать и пометить legacy.
4. **Пересобрать AXIOM_REGISTRY** на 48 модулях с разделением `Axiom`/`Parameter` и покрытием этики.
5. **Исправить ссылки в ядре:** P1, `FormalEthicsPrinciples.v`, Теорема 2 (модуль), Теорема 3.11 (corollary).
6. **Задокументировать `Abort`** в `ShadowEthics_v3_Operator.v` (теорема `high_risk_deployment_requires_layer`) как открытую цель, а не «0 Admitted = всё доказано».

### P1 — искажают интерпретацию

7. **Мост:** добавить в документацию 5 гипотез, однородность, `no_consent`, отключённую FR-ветку, тавтологичность `SafetyInvariant` и вырожденность `Refinement`.
8. **TLA⁺:** таблица «спецификация → TLC/TLAPS/скелет»; зафиксировать composition blocker и обход через `EntropyShield_Combined`.
9. **Legacy `Protocols/*`:** пометить как не входящие в сборку и не цитировать как актуальные.
10. **Счётчики:** 48 модулей, 13 мост, 6 TLC-журналов, 1 Abort — синхронизировать README, MATURE_STATUS, Documentation, ENTSHIELD.

### P2 — редакционные

11. Архитектурный документ: нумерация слоёв (15 vs 18), §4.3/§4.4, арифметика §6.2, противоречие о профилях (§14.1 vs §3.10), версия в имени файла.
12. Шапки WIP-модулей моста привести к фактическому статусу.
13. Убрать «47 файлов», «360 000 состояний» или подтвердить источниками.

---

## 6. Ограничения аудита

- `coqc` недоступен; полнота подтверждена синтаксически (`Qed` без `Admitted`), но не сборкой. Для окончательного вывода нужен прогон в Docker (`docker-compose run --rm coq`) и фиксация числа успешно скомпилированных модулей.
- `axiom_audit.txt` — UTF-16, 290 записей; методика отбора неизвестна, поэтому сопоставление с 388 `Axiom` приблизительное.
- Классификация слоёв — авторская, основана на импортах и назначении модулей; границы «клиника/продукт» и «этика/клиника» допускают сдвиг на 1–2 модуля.
- Числа TLC взяты из журналов; часть спецификаций проверялась вне репозитория, их статус неизвестен.

---

**Конец отчёта.**
