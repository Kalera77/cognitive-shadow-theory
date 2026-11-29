# Документация модулей Coq (CognitiveShadow) — версия 2026-11
> **Сверка 2026-11-29.** Canonical `cognitive-shadow-theorem`: **75 `.v` в `src` + 13 bridge `.v` в `tla-spec`**, **245 Axiom commands**, **305 Parameter commands (335 имён)**, 0 `Abort`, 0 `Admitted`, 0 actual admits; полная сборка `EXIT 0`. Public snapshot: **35 `.v`, 3 `.tla`**, 192/251. Theorem 8 — legacy model theorem; остаётся `A28_plasticity`; A28-free concrete model — отдельно.



**Обновлено:** 29 ноября 2026 г.
**Репозиторий:** приватный `cognitive-shadow-theorem` (доступ по запросу)
**Сборка:** 75 модулей `src` + 13 bridge-модулей `tla-spec`, `Admitted` — 0;
`Abort` — 0; canonical full build — `EXIT 0`.
**Логика:** ядро и динамика — конструктивные по снимку; 6 модулей этики
используют `Coq.Logic.Classical_Prop` (утверждение требует отдельного
`Print Assumptions`).
**Легаси:** `src/Protocols/ForcedReportDecision.v` не входит в `_CoqProject`
и содержит Axiom; `FormalEthicsPrinciples.v` добавлен в build как legacy L2′
(13 Axioms). Не цитировать `ForcedReportDecision.v` как полный proof.

---

## 1. Карта зависимостей (уровни `_CoqProject`)

```
GlobalParameters
  └─ Quantum/Hilbert, QuantumState
  └─ Phenomenological/QualiaBasis, Collapse
       └─ Principles/AlgorithmicEntropy, Quantum/ChannelLimits,
          QuantumQualiaMap, QuantumErrorCorrection,
          Complexity/QualiaReducibility, HigherHilbert/Homotopy
            └─ Expansion/Interfaces* → PhiFromInterfaces → A20* →
               InterfacesMatrix → A29 → PhiHierarchy →
               ComputationalSynergy → QuarantineSynergyLimit
                 └─ Expansion/CascadeMergeStability, SystemProfile,
                    StreamingEntropy, ResonanceLimitFull,
                    ParasitismTheorem, Theorem8_Degradation,
                    RecursiveStabilityTheorem,
                    Theorem10_SignatureObservability
                      └─ Expansion/CognitiveShadow_Complete
                         └─ Theorem11_FORCED_REPORT_Safety
                            └─ Ethics/ShadowEthics_v3_* →
                               ForcedReportDecision_v3 →
                               ClinicalAudit → Extensions/*
                               → GovernanceGraph → Consent →
                               IntentPreservation →
                               SanctionGate → TemporalRefinement
                                 └─ tla-spec/CoqTLA_* (13 bridge)
```

---

## 2. Ядро

### `GlobalParameters.v`
Параметры ε, δ_min, пороги, константы динамики. 25 `Axiom`, 15 `Parameter`.

### Квантовый и феноменологический базис
| Модуль | Роль |
|---|---|
| `Quantum/Hilbert.v` | нормы, fidelity, вероятности (5 `Axiom`) |
| `Quantum/QuantumState.v` | квантовые состояния, правило Борна |
| `Phenomenological/QualiaBasis.v` | базис квалиа |
| `Phenomenological/Collapse.v` | коллапс по Борну (14 `Axiom`) |
| `Quantum/QuantumQualiaMap.v` | Qualia → QState (8 `Axiom`) |
| `Quantum/QuantumErrorCorrection.v` | восстановление при потере |
| `Quantum/ChannelLimits.v` | пределы каналов |
| `Complexity/QualiaReducibility.v` | вычислительная нередуцируемость |
| `HigherHilbert/Homotopy.v` | топологическая устойчивость |
| `Principles/AlgorithmicEntropy.v` | когнитивный горизонт (Теорема 4) |

---

## 3. Динамика и теоремы 1′–10

| Модуль | Ключевой результат |
|---|---|
| `Expansion/CognitiveShadow_Complete.v` | Теорема 1′ (неформализуемый остаток), сборка ядра |
| `Expansion/ParasitismTheorem.v` | Теорема 3.9: предел паразитизма, `T(ε)` |
| `Expansion/ResonanceLimitFull.v` | Теорема 2: предел резонанса |
| `Expansion/CascadeMergeStability.v` | Теорема 5: стабильность каскада |
| `Expansion/InterfacesTheorem6.v` | Теорема 6: перераспределение ресурсов |
| `Expansion/InterfacesTheorem7.v` | Теорема 7: предел управляемости |
| `Expansion/Theorem8_Degradation.v` | Теорема 8: деградация φ(refl) |
| `Expansion/RecursiveStabilityTheorem.v` | Теорема 9: метакогнитивный коллапс |
| `Expansion/Theorem10_SignatureObservability.v` | Теорема 10: наблюдаемость сигнатур |
| `Expansion/A20_MeasurementError.v`, `A20_ICU_NoiseBound.v` | границы ошибки/шума |
| `Expansion/A29_Orchestrator_Stability.v` | устойчивость оркестратора |
| `Expansion/InterfacesMatrix.v`, `Interfaces_Deadband.v`, `PhiHierarchy.v` | матричное расширение, deadband, иерархия |
| `Expansion/ComputationalSynergy.v`, `QuarantineSynergyLimit.v` | синергия и её предел |
| `Expansion/StreamingEntropy.v`, `SystemProfile.v` | потоковая энтропия, профили |
| `Expansion/PhiFromInterfaces.v` | эффект математического вето |

---

## 4. Теорема 11 и FORCED_REPORT

| Модуль | Роль |
|---|---|
| `Theorem11_FORCED_REPORT_Safety.v` | безопасность протокола, отсутствие ложных диагнозов |
| `Ethics/ForcedReportDecision_v3.v` | решающее правило FORCED_REPORT v3 |
| `Ethics/ShadowEthics_v3_ClinicalAudit.v` | клинический аудит, границы диагноза |

Легаси `Protocols/ForcedReportDecision.v` **не входит** в сборку (содержит
Axiom); `Protocols/FormalEthicsPrinciples.v` добавлен в `_CoqProject` как L2′
(13 Axioms), но остаётся legacy.

---

## 5. Этика v3 (активная)

| Модуль | Роль | Axiom | Thm/Lem |
|---|---|---:|---:|
| `ShadowEthics_v3_Foundations.v` | N1, базовые предикаты | 19 | 11 |
| `ShadowEthics_v3_Relational.v` | отношения, резонанс | 10 | 10 |
| `ShadowEthics_v3_Arbitration.v` | приоритеты V1–V6, арбитраж | 0 | 15 |
| `ShadowEthics_v3_ProxyConsent.v` | proxy-иерархия, consent | 3 | 1 |
| `ShadowEthics_v3_Operator.v` | O1–O4, ответственность оператора | 8 | 10 |
| `ShadowEthics_v3_Alignment.v` | согласование, классическая логика | 15 | 12 |
| `ShadowEthics_v3_MultiAgent.v` | мультиагентные обязанности | 18 | 12 |
| `ForcedReportDecision_v3.v` | FR-решения | 9 | 8 |
| `ShadowEthics_v3_ClinicalAudit.v` | клинический аудит | 6 | 12 |
| `Extensions/ShadowEthicsInvariants.v` | L2/L3-инварианты | 6 | 15 |
| `Extensions/SDTMicrofoundations.v` | SDT-микрооснования | 4 | 35 |
| `GovernanceGraph.v` | 9 состояний, Evidence решенческого уровня | 0 | 18 |
| `Consent.v` | `ValidConsent`, `proxy_priority` | 0 | 11 |
| `IntentPreservation.v` | медиированная подпись, ротация, PolicyHarden, trace↔conforms | 0 | 60 |
| `SanctionGate.v` | санкция на границе; gate_open; GatedNext | 0 | 12 |
| `TemporalRefinement.v` | трассы, условный refinement, safety на каждом шаге | 0 | 13 |
| `Liveness.v` | контрпример без fairness; условная liveness; no-sign после guard-down | 0 | 6 |

**Ключевые результаты `IntentPreservation.v`:**
- `IL_Mediated_Authority`, `IL_Mediated_FailClosed`, `IL_Mediated_NoDup` — при `requires_verdict = true`;
- `IL_Bypass_breaks_*` — necessity, контрпримеры при `false`;
- `IL_Rotate`, `IL_GuardDown`, `IL_Rotate_grows_keys` — жизненный цикл;
- `verify_trace_iff_conforms`, `_step` — мост trace ↔ conforms.

---

## 6. Мост Coq ↔ TLA⁺ (13 модулей)

| Модуль | Роль | Thm |
|---|---|---:|
| `CoqTLA_State.v` | 28-полевой `State`, `Params` | 0 |
| `CoqTLA_Init.v` | `Init` | 0 |
| `CoqTLA_Derived.v` | `DerivedStateFrom`, FR-ветка | 1 |
| `CoqTLA_Safety.v` | `SafetyInvariant` | 3 |
| `CoqTLA_Next.v` | базовый `Next` | 5 |
| `CoqTLA_Next_Full.v` | полный `Next_Full` | 18 |
| `CoqTLA_Bridge.v` | `SafetyState_to_GovState` | 6 |
| `CoqTLA_Bridge_Extract.v` | `extract_evidence` (8 полей) | 8 |
| `CoqTLA_Bridge_Derived.v` | `Bridge_Extract_derived` без однородностей | 2 |
| `CoqTLA_Bridge_Derived_Full.v` | wrapper | 0 |
| `CoqTLA_Bridge_Next.v` | `Bridge_Next`, `Refinement` | 5 |
| `CoqTLA_Bridge_Protocol.v` | ProtocolState ↔ Phase | 4 |
| `CoqTLA_Bridge_FRState.v` | ProtocolState ↔ FRState | 7 |

Bridge-модули: **0 `Axiom`**, 59 утверждений.

---

## 7. Статус

| Показатель | Canonical | Public snapshot |
|---|---:|---:|
| Модули `.v` | 75 `src` + 13 bridge | 35 |
| `Admitted` | 0 | 0 |
| `Abort` | 0 | 0 |
| `Axiom` commands | 245 | 192 |
| `Parameter` commands / имён | 305 / 335 | 251 / 280 |
| `Qed` | 388 в `src` | — |
| Классическая логика | требует `Print Assumptions` | — |
| Сборка | `EXIT 0` | снимок, не canonical |

Полный реестр аксиом перенесён в private (см. `PRIVATE_MATERIAL_MOVED.md`); публичная точка сверки — `../CANONICAL_SNAPSHOT_2026-11-29.md`.
