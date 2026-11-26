# AXIOM_REGISTRY — реестр аксиом и параметров (2026-11)

**Дата:** 24 ноября 2026 г.  
**Репозиторий:** `D:\cognitive-shadow-theorem`  
**Метод:** построчный подсчёт `Axiom`, `Parameter`, `Theorem/Lemma/Corollary`; комментарии не учитываются.  
**Область:** все `.v` в `src/` и `tla-spec/`; сборка — только файлы из `_CoqProject`.

## 1. Сводка

| Показатель | Все файлы | Только сборка |
|---|---:|---:|
| Модули .v | 67 | 65 |
| Axiom | 390 | 376 |
| Parameter | 306 | 292 |
| Theorem/Lemma/Corollary | 467 | 454 |
| Admitted | 0 | 0 |
| Abort | 0 | 0 |

Два legacy-модуля `src/Protocols/` (`ForcedReportDecision.v`, `FormalEthicsPrinciples.v`) лежат в дереве, но не входят в `_CoqProject` и не собираются. Их аксиомы входят в колонку «Все файлы» и не входят в «Только сборка».

**Обновление 26.11.2026:** добавлены `src/Quantum/CloningPhase.v` (15 Lemma/Theorem), `src/Quantum/CloningBridge.v` (5), `src/Ethics/ConsentRefinement.v` (10) и `Bridge_Next_consensus` (+3 в `CoqTLA_Bridge_Next.v`); 0 Axiom, 0 Parameter. Сборка 65 модулей, всего 67 `.v`, 467 утверждений (454 в сборке). TLA-мост больше не фиксирует `consensus=100`: `Bridge_Next_consensus` работает при фактическом `consensus_of_scores`, если состояние не в ABSTAIN-режиме (`70 <= c` или hard violation). `ConsentRefinement` — representation refinement с явными потерями (scope/proxy identity); в нормативный `Consent` добавлен `consent_revoked_at`, embedding его сохраняет (`revocation_distinguishes_embedding`). `ValidConsent` остаётся `Parameter`; аксиомы «revoked ⇒ invalid» пока нет.

**Классическая логика:** используется в 6 модулях этики (`ShadowEthics_v3_Alignment`, `_ClinicalAudit`, `_MultiAgent`, `_Operator`, `_ProxyConsent`) и в legacy `FormalEthicsPrinciples.v`. Утверждение «все доказательства конструктивны» для текущего дерева неверно.

## 2. По модулям

| Модуль | Группа | Axiom | Parameter | Thm/Lem | Admitted | Abort | В сборке |
|---|---|---:|---:|---:|---:|---:|---|
| `src/Complexity/QualiaReducibility.v` | Core | 1 | 4 | 0 | 0 | 0 | да |
| `src/Ethics/Consent.v` | Ethics | 0 | 0 | 11 | 0 | 0 | да |
| `src/Ethics/ConsentRefinement.v` | Ethics | 0 | 0 | 10 | 0 | 0 | да |
| `src/Ethics/ForcedReportDecision_v3.v` | Ethics | 9 | 13 | 8 | 0 | 0 | да |
| `src/Ethics/GovernanceGraph.v` | Ethics | 0 | 0 | 18 | 0 | 0 | да |
| `src/Ethics/IntentPreservation.v` | Ethics | 0 | 0 | 60 | 0 | 0 | да |
| `src/Ethics/Liveness.v` | Ethics | 0 | 0 | 6 | 0 | 0 | да |
| `src/Ethics/SanctionGate.v` | Ethics | 0 | 0 | 12 | 0 | 0 | да |
| `src/Ethics/ShadowEthics_v3_Alignment.v` | Ethics | 15 | 10 | 12 | 0 | 0 | да |
| `src/Ethics/ShadowEthics_v3_Arbitration.v` | Ethics | 0 | 0 | 15 | 0 | 0 | да |
| `src/Ethics/ShadowEthics_v3_ClinicalAudit.v` | Ethics | 6 | 3 | 12 | 0 | 0 | да |
| `src/Ethics/ShadowEthics_v3_Foundations.v` | Ethics | 23 | 26 | 3 | 0 | 0 | да |
| `src/Ethics/ShadowEthics_v3_MultiAgent.v` | Ethics | 18 | 11 | 12 | 0 | 0 | да |
| `src/Ethics/ShadowEthics_v3_Operator.v` | Ethics | 8 | 9 | 10 | 0 | 0 | да |
| `src/Ethics/ShadowEthics_v3_ProxyConsent.v` | Ethics | 4 | 12 | 1 | 0 | 0 | да |
| `src/Ethics/ShadowEthics_v3_Relational.v` | Ethics | 10 | 5 | 11 | 0 | 0 | да |
| `src/Ethics/TemporalRefinement.v` | Ethics | 0 | 0 | 13 | 0 | 0 | да |
| `src/Expansion/A20_ICU_NoiseBound.v` | Dynamics | 9 | 6 | 5 | 0 | 0 | да |
| `src/Expansion/A20_MeasurementError.v` | Dynamics | 3 | 2 | 1 | 0 | 0 | да |
| `src/Expansion/A29_Orchestrator_Stability.v` | Dynamics | 12 | 1 | 9 | 0 | 0 | да |
| `src/Expansion/CascadeMergeStability.v` | Dynamics | 7 | 4 | 3 | 0 | 0 | да |
| `src/Expansion/CognitiveShadow_Complete.v` | Dynamics | 24 | 38 | 10 | 0 | 0 | да |
| `src/Expansion/ComputationalSynergy.v` | Dynamics | 8 | 10 | 2 | 0 | 0 | да |
| `src/Expansion/Interfaces_Deadband.v` | Dynamics | 4 | 4 | 3 | 0 | 0 | да |
| `src/Expansion/InterfacesMatrix.v` | Dynamics | 9 | 0 | 1 | 0 | 0 | да |
| `src/Expansion/InterfacesTheorem6.v` | Dynamics | 12 | 7 | 5 | 0 | 0 | да |
| `src/Expansion/InterfacesTheorem7.v` | Dynamics | 4 | 5 | 1 | 0 | 0 | да |
| `src/Expansion/ParasitismTheorem.v` | Dynamics | 2 | 0 | 4 | 0 | 0 | да |
| `src/Expansion/PhiFromInterfaces.v` | Dynamics | 8 | 2 | 11 | 0 | 0 | да |
| `src/Expansion/PhiHierarchy.v` | Dynamics | 2 | 1 | 3 | 0 | 0 | да |
| `src/Expansion/QuarantineSynergyLimit.v` | Dynamics | 4 | 0 | 2 | 0 | 0 | да |
| `src/Expansion/RecursiveStabilityTheorem.v` | Dynamics | 38 | 14 | 4 | 0 | 0 | да |
| `src/Expansion/ResonanceLimitFull.v` | Dynamics | 3 | 2 | 2 | 0 | 0 | да |
| `src/Expansion/StreamingEntropy.v` | Dynamics | 1 | 2 | 0 | 0 | 0 | да |
| `src/Expansion/SystemProfile.v` | Dynamics | 3 | 6 | 0 | 0 | 0 | да |
| `src/Expansion/Theorem10_SignatureObservability.v` | Dynamics | 10 | 8 | 10 | 0 | 0 | да |
| `src/Expansion/Theorem8_Degradation.v` | Dynamics | 37 | 10 | 11 | 0 | 0 | да |
| `src/Extensions/SDTMicrofoundations.v` | Extensions | 4 | 0 | 35 | 0 | 0 | да |
| `src/Extensions/ShadowEthicsInvariants.v` | Extensions | 6 | 0 | 15 | 0 | 0 | да |
| `src/GlobalParameters.v` | Core | 29 | 16 | 8 | 0 | 0 | да |
| `src/HigherHilbert/Homotopy.v` | Core | 2 | 2 | 1 | 0 | 0 | да |
| `src/Phenomenological/Collapse.v` | Phenomenology | 15 | 17 | 0 | 0 | 0 | да |
| `src/Phenomenological/QualiaBasis.v` | Phenomenology | 0 | 3 | 0 | 0 | 0 | да |
| `src/Principles/AlgorithmicEntropy.v` | Core | 2 | 0 | 4 | 0 | 0 | да |
| `src/Protocols/ForcedReportDecision.v` | Legacy | 1 | 0 | 4 | 0 | 0 | нет |
| `src/Protocols/FormalEthicsPrinciples.v` | Legacy | 13 | 14 | 9 | 0 | 0 | нет |
| `src/Quantum/ChannelLimits.v` | Quantum | 3 | 2 | 1 | 0 | 0 | да |
| `src/Quantum/Hilbert.v` | Quantum | 5 | 18 | 0 | 0 | 0 | да |
| `src/Quantum/QuantumErrorCorrection.v` | Quantum | 3 | 6 | 2 | 0 | 0 | да |
| `src/Quantum/QuantumQualiaMap.v` | Quantum | 8 | 4 | 2 | 0 | 0 | да |
| `src/Quantum/QuantumState.v` | Quantum | 1 | 6 | 0 | 0 | 0 | да |
| `src/Quantum/CloningPhase.v` | Quantum | 0 | 0 | 15 | 0 | 0 | да |
| `src/Quantum/CloningBridge.v` | Quantum | 0 | 0 | 5 | 0 | 0 | да |
| `src/Theorem11_FORCED_REPORT_Safety.v` | Core | 4 | 3 | 3 | 0 | 0 | да |
| `tla-spec/CoqTLA_Bridge.v` | Bridge | 0 | 0 | 6 | 0 | 0 | да |
| `tla-spec/CoqTLA_Bridge_Derived.v` | Bridge | 0 | 0 | 2 | 0 | 0 | да |
| `tla-spec/CoqTLA_Bridge_Derived_Full.v` | Bridge | 0 | 0 | 0 | 0 | 0 | да |
| `tla-spec/CoqTLA_Bridge_Extract.v` | Bridge | 0 | 0 | 8 | 0 | 0 | да |
| `tla-spec/CoqTLA_Bridge_FRState.v` | Bridge | 0 | 0 | 7 | 0 | 0 | да |
| `tla-spec/CoqTLA_Bridge_Next.v` | Bridge | 0 | 0 | 8 | 0 | 0 | да |
| `tla-spec/CoqTLA_Bridge_Protocol.v` | Bridge | 0 | 0 | 4 | 0 | 0 | да |
| `tla-spec/CoqTLA_Derived.v` | Bridge | 0 | 0 | 1 | 0 | 0 | да |
| `tla-spec/CoqTLA_Init.v` | Bridge | 0 | 0 | 0 | 0 | 0 | да |
| `tla-spec/CoqTLA_Next.v` | Bridge | 0 | 0 | 5 | 0 | 0 | да |
| `tla-spec/CoqTLA_Next_Full.v` | Bridge | 0 | 0 | 18 | 0 | 0 | да |
| `tla-spec/CoqTLA_Safety.v` | Bridge | 0 | 0 | 3 | 0 | 0 | да |
| `tla-spec/CoqTLA_State.v` | Bridge | 0 | 0 | 0 | 0 | 0 | да |

## 3. Группы

| Группа | Модулей | Axiom | Parameter | Thm/Lem |
|---|---:|---:|---:|---:|
| Bridge | 13 | 0 | 0 | 59 |
| Core | 5 | 38 | 25 | 16 |
| Dynamics | 20 | 200 | 122 | 87 |
| Ethics | 15 | 93 | 89 | 204 |
| Extensions | 2 | 10 | 0 | 50 |
| Legacy | 2 | 14 | 14 | 13 |
| Phenomenology | 2 | 15 | 20 | 0 |
| Quantum | 5 | 20 | 36 | 5 |

## 4. Что изменилось против версии сентября 2026

| Показатель | Было (сентябрь 2026) | Стало (24.11.2026) |
|---|---:|---:|
| Модулей в сборке | 36 | 62 (49 `src` + 13 bridge) |
| Доказанных утверждений | 120 | 420 в сборке / 433 всего |
| Аксиом | 290 | 376 в сборке / 390 всего |
| Параметров | не учитывались | 292 в сборке / 306 всего |
| `Admitted` | 0 | 0 |
| `Abort` | не учитывался | 0 |
| Классическая логика | «0» | 6 модулей этики + legacy |

## 5. Ключевые новые модули

| Модуль | Роль | Axiom | Thm/Lem |
|---|---|---:|---:|
| `src/Ethics/GovernanceGraph.v` | 9 состояний, Evidence на уровне решений | 0 | 18 |
| `src/Ethics/Consent.v` | Consent, ValidConsent, proxy_priority | 0 | 11 |
| `src/Ethics/IntentPreservation.v` | медиированная подпись, ротация, санкция, policy harden | 0 | 60 |
| `src/Ethics/SanctionGate.v` | санкция на границе; gate_open; GatedNext | 0 | 12 |
| `src/Ethics/Liveness.v` | liveness: контрпример + fairness | 0 | 6 |
| `src/Ethics/TemporalRefinement.v` | трассы, step simulation, safety на каждом шаге (OB-19) | 0 | 9 |
| `tla-spec/CoqTLA_Bridge_Derived.v` | `Bridge_Extract_derived` без однородностей | 0 | 2 |
| `tla-spec/CoqTLA_Bridge_Next.v` | `Bridge_Next`, `Refinement`, `Bridge_Next_consensus` | 0 | 8 |

## 6. Ограничения реестра

- Подсчёт построчный: аксиомы внутри комментариев/строк не различаются; для текущего дерева это не влияет на итог.
- Категоризация аксиом (физические/структурные/содержательные) из версии 2.0 не переаудирована; старые проценты не переносятся.
- `Axiom` в этике — это bridge-постулаты (O1–O4, согласие, клинические предикаты), а не физические законы; смешивать их с ядром нельзя.
- Bridge-модули не содержат аксиом: 13 модулей, 62 утверждения, 0 `Axiom`.

