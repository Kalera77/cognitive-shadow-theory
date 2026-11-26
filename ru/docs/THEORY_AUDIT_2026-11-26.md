# Аудит теории Cognitive Shadow — 26.11.2026

**Объект:** `D:\cognitive-shadow-theorem` (Coq `src/` + `tla-spec/`), документы `D:\cognitive-shadow-theory\ru/`.
**Метод:** сборка Docker `coqorg/coq:8.18` (62/62), `Print Assumptions` для ключевых теорем, статический анализ аксиом/дублей, сверка TLA⁺/TLAPS и документов.
**Статус:** аудит; код не изменялся. Временные audit-файлы удалены.

> **Постскриптум 26.11:** добавлены `src/Quantum/CloningPhase.v` (15 Lemma/Theorem), `src/Quantum/CloningBridge.v` (5), `src/Ethics/ConsentRefinement.v` (10) и `Bridge_Next_consensus` (+3 в `CoqTLA_Bridge_Next.v`). Сборка **65/65**, всего 67 `.v`, **463** утверждения в сборке (476 всего); Axiom 372/386, Parameter 291/305. `ConsentRefinement` фиксирует потери: scope list → один `Scope`, proxy kind → `ProxySource`, proxy identity не хранится (в embedding `consent_proxy = None`); В нормативный `Consent` добавлен `consent_revoked_at`; `ValidConsent` стал Definition (revocation/expiry/proxy), 4 аксиомы согласованности заменены леммами; `operational_valid_implies_normative_self` даёт validity-мост для self-consent. `Bridge_Next_consensus` снимает фиксацию `consensus=100`, но не закрывает step-level TLA (0/4) и требует условия отсутствия ABSTAIN-режима.

---

## 0. Резюме

| Уровень | Находка |
|---|---|
| **P0 — исправлено 26.11** | Две аксиомы были противоречивы: `GlobalParameters.min_profile_variation` и `AlgorithmicEntropy.irreversible_step`; из каждой выводился `False` (проверено `coqc`). Патч: первая удалена, вторая превращена в гипотезу; сборка 62/62. |
| **P1 — структурно** | Три несвязанных кластера: core/R-теория, этика L2/L3, product/bridge (nat-граф). Нет теорем, связывающих core с product; мост соединяет product с product-абстракцией. |
| **P1 — дубли** | Два `Consent`, 7 `QuarantineThreshold`, 4 `rho_max`, 5 `phi_crit`, 2 `AuditLog`; `GovernanceGraph` перекрывает имена core-констант другими типами/шкалами. Два Consent связаны `ConsentRefinement` (representation, не `ValidConsent`). |
| **P1 — заявления** | `COQ_TLA_BRIDGE_PLAN` обещает «полный refinement / 5 гипотез»; в коде 2 гипотезы. `Bridge_Next` исторически при `consensus=100`; добавлен `Bridge_Next_consensus` при фактическом consensus и условии отсутствия ABSTAIN-режима. TLA step-level — полный `Spec => Abs!Spec` не закрыт; `Next_Refines_Proof` + `Spec_Refines_Manual` (15 TLAPS obligations) доказаны для локального `AbsNext`; полный `Abs!Spec` — нет. |
| **P2 — документы** | `AXIOM_REGISTRY` обновлён: 434/421, 390/376; `PROOF_AUDIT_2026-11` оставлен как исторический (48/61, 388, 1 Abort). |
| **P2 — эмпирика** | `ru/EMPIRICAL/Article.md` прямо говорит: данные **не подтверждают** `δ_min(M)=ln2/M` и `T(ε)`; core-теоремы используют эту формулу. |
| **P2 — гигиена** | Незакоммиченное изменение `SDTMicrofoundations.v` (замена локального `δ_min=1/1000` на глобальный `ln2/M`) собирается, но не зафиксировано; `cosmoai-formal/` — 38 `.v` вне сборки. |

**Положительно:** сборка 62/62, 0 `Admitted`/`Abort`; product/bridge-теоремы (`IL_Mediated_*`, `Trace_refines_mediated`, `Bridge_Extract_derived`, `Bridge_Next`, `Refinement`, `liveness_mediated_under_fairness`, `gated_*`) — **Closed under the global context**, без аксиом. Product OB-22 закрыт и проверен отдельно.

---

## 1. P0: две противоречивые аксиомы (исправлено 26.11.2026)

**Статус патча:** `min_profile_variation` удалена; `irreversible_step` больше не глобальная аксиома — `IrreversibleStep` стал явной гипотезой `entropy_linear_bound` и `CognitiveHorizon` (в обоих файлах). Сборка 62/62, `Admitted`/`Abort` = 0. Ниже — исходный разбор (сохранён как свидетельство, почему патч был нужен).

### 1.1. `GlobalParameters.min_profile_variation`

**Файл:** `src/GlobalParameters.v`, строки 148–168.

```coq
Axiom min_profile_variation :
  forall (alpha_comp beta_comp : Component -> R)
         (C Sel : forall (A : Type) (t : nat), Component -> R)
         (use intent noise : forall (A : Type) (t : nat), Component -> R),
    (forall k, alpha_comp k > 0) ->
    (forall k, beta_comp k > 0) ->
    (forall (A : Type) (t : nat),
       alpha_comp ... C A t ... + beta_comp ... Sel A t ... <= R_max) ->
    forall (A : Type) (t : nat),
    delta_min <= alpha_comp ... Rabs (C A (S t) ... - C A t ...) + ...
```

**Контрпример.** Возьмите `C = Sel = fun _ _ _ => 0`, `alpha_comp = beta_comp = fun _ => 1`.
Предпосылка `0 <= R_max` истинна: `R_max = INR M`, `M > 0` (`R_max_equals_M`, `M_pos`).
Заключение даёт `delta_min <= 0`, что противоречит `delta_min_pos`.

**Проверка.** Временный `audit_inconsistency.v` успешно компилировался:

```coq
Definition zero_iface (A : Type) (t : nat) (k : Component) : R := 0.

Lemma min_profile_variation_is_inconsistent : False.
Proof.
  ...
  pose proof (min_profile_variation
    (fun _ => 1) (fun _ => 1)
    zero_iface zero_iface zero_iface zero_iface zero_iface
    Halpha Hbeta Hbound unit 0) as Hconcl.
  ...
Qed.
```

`Print Assumptions` показал зависимость от `min_profile_variation`, `M_pos`, `Classical_Prop.classic`, `FunctionalExtensionality` — то есть `False` выводится именно из этой аксиомы.

**Последствия.**
- `GlobalParameters` импортируют 17 модулей (core/dynamics: `CognitiveShadow_Complete`, `Theorem8_Degradation`, `RecursiveStabilityTheorem`, `SDTMicrofoundations`, `A20_*`, `Interfaces*`, `ResonanceLimitFull`, `Theorem10`, `AlgorithmicEntropy`, `Theorem11` и legacy). В их контексте **любая** теорема доказуема; это не «слабое место», а отсутствие модели.
- Product/bridge/этика L2 не импортируют `GlobalParameters` и от этой аксиомы не зависят; их `Closed under global context` — отдельный, более здоровый слой.
- Coq не падает: противоречивая аксиома не ломает проверку, но делает результаты бессодержательными.

**Исправление (минимальное).** Аксиома **нигде не используется** (поиск по `min_profile_variation` — только объявление). Удалить её; сборка не изменится. Если концепт нужен — переформулировать с явной невырожденностью, например:

```coq
Axiom min_profile_variation :
  ... ->
  (exists A t k, C A (S t) k <> C A t k \/ Sel A (S t) k <> Sel A t k) ->
  forall A t, delta_min <= ...
```

и доказать, что новая формулировка satisfiable (модель с непостоянным профилем). Добавить regression-тест, что `False` не выводится (не в сборку, а в CI-скрипт проверки аксиом).

### 1.2. `AlgorithmicEntropy.irreversible_step`

**Файл:** `src/Principles/AlgorithmicEntropy.v`, строки 38–41.

```coq
Axiom irreversible_step :
  forall (s : ShadowState) (t : nat), (t > 0)%nat ->
    entropy (evolve s t) - entropy (evolve s (t-1)) >= delta_min.
```

Секция объявляет `ShadowState`, `evolve`, `entropy` как `Variable`; после закрытия секции аксиома получает их как **параметры**:

```coq
irreversible_step :
  forall (ShadowState : Type) (evolve : ShadowState -> nat -> ShadowState)
         (entropy : ShadowState -> R) ...,
    ... >= delta_min.
```

**Контрпример:** `ShadowState = unit`, `evolve _ _ = tt`, `entropy _ = 0`.
Тогда `irreversible_step` даёт `0 - 0 >= delta_min`, то есть `delta_min <= 0`, что противоречит `delta_min_pos`. Временный `audit_entropy.v` успешно компилировался, `Print Assumptions` показал `irreversible_step` и `delta_min_pos`.

**Последствия.** `AlgorithmicEntropy` импортируют `ParasitismTheorem`, `CognitiveShadow_Complete` (через `AlgorithmicEntropy`/`GlobalParameters`) и др.; `entropy_linear_bound` и все T-оценки условны на ложной аксиоме. Просто удалить её нельзя — от неё зависит `entropy_linear_bound`; правильный путь:

1. Убрать глобальную `Axiom`; сделать `irreversible_step` **гипотезой** теоремы:
   ```coq
   Theorem entropy_linear_bound :
     (forall s t, t > 0 -> entropy (evolve s t) - entropy (evolve s (t-1)) >= delta_min) ->
     forall s t, entropy (evolve s t) >= entropy s + INR t * delta_min.
   ```
2. Или определить конкретную `evolve`/`entropy` с доказуемым ростом и работать с ней.
3. Обновить все downstream-теоремы (T-оценки) как условные на эту гипотезу; убрать «безусловные» формулировки.

Это не косметика: сейчас `irreversible_step` — не «слишком сильная физика», а **формально ложная** аксиома.

---

## 2. Кластеры и отсутствие связей

```
CORE (R): GlobalParameters → CognitiveShadow_Complete / Theorem8 / Recursive / SDT
   ↛ нет импортов/теорем в сторону продукта

ETHICS L2 (R/абстрактные предикаты): Foundations → Relational → Arbitration → ...
   свой Record Consent + Parameter ValidConsent
   ↛ нет связи с Consent.v

PRODUCT/BRIDGE (nat): Consent.v, GovernanceGraph, IntentPreservation, SanctionGate, Liveness
   GovernanceGraph → TLA-абстракция; IntentPreservation импортирует CoqTLA bridge
   ↛ нет связи с core (φ∈[0,1], δ_min, Theorem 8)
```

**Следствия:**
- «Теория» — это не один связанный корпус, а три параллельные формализации. Формулировки «доказано для системы» требуют явного указания кластера.
- `Bridge_Extract_derived` доказывает equivalence `DerivedStateFrom ↔ GovernanceGraph.DerivedState`, но обе стороны — product-шкала `phi_max=10, phi_crit=3, phi_warning=6, QT=2, rho_max=3`; это не core-шкала `φ∈[0,1]`, `QT=ln2`, `rho_max=0.85`.
- `Refinement`/`Bridge_Next` — не полный TLA-refinement и не связь core↔product; это утверждение о `Reachable_Full` при `consensus=100`. `Bridge_Next_consensus` снимает фиксацию 100, но требует, чтобы состояние не было в ABSTAIN-режиме (`70 <= c` или hard violation), потому что TLA Combined не моделирует ABSTAIN.

---

## 3. Дубли и затенение имён

| Имя | Где | Проблема |
|---|---|---|
| `Consent` | `Ethics/Consent.v`; `ShadowEthics_v3_Foundations.v` | 2 record с разными полями; `ValidConsent` — Definition vs Parameter; нет теоремы-связки. **Частично исправлено:** `Consent.v` получил `granted_at/revocable/source`, `ETHICS_CONTRACT.yaml` v1, conformance-тест `es_monitor`; `standard` остаётся derived. Два Consent всё ещё не связаны теоремой. |
| `QuarantineThreshold` | `GlobalParameters` (R, `ln2`), `ForcedReportDecision_v3` (Parameter R), `GovernanceGraph` (nat 2), `A20_ICU` (Parameter R), `A20_MeasurementError` (0.5), `PhiHierarchy` (0.5), legacy Protocol (Parameter R) | 7 разных сущностей; часть импортирует `GlobalParameters` и **затеняет** его. |
| `rho_max` | `GlobalParameters` (Parameter R), `GovernanceGraph` (nat 3), `Relational` (Parameter R), `ResonanceLimitFull` (Parameter R + Axiom 0.85) | 4 сущности; в `ResonanceLimitFull` перекрывает глобальную. |
| `phi_crit` | `GovernanceGraph` (nat 3), `Foundations` (Parameter R), `RecursiveStability` (Parameter R), `ShadowEthicsInvariants` (R 0.4), legacy (Parameter R) | 5 значений/типов. |
| `AuditLog` | `GovernanceGraph` (`list (GovState*GovState)`), `Arbitration` (`list AuditEntry`) | два несовместимых аудита. |

**Последствие:** Coq допускает shadowing, поэтому сборка зелёная; но документы, трактующие эти имена как одну константу, противоречат коду. `GovernanceGraph` импортирует `Arbitration` и переопределяет `phi_crit/QT/rho` как `nat` — это осознанная product-шкала, но её нужно явно назвать иначе (`g_phi_crit`, `g_quarantine_threshold`, ...), иначе bridge читается как связь с core.

---

## 4. TLA⁺/TLAPS и мост

| Артефакт | Факт |
|---|---|
| `ShadowEthics_Refines_Abs_v3_Proof.tla` | TLAPS: только `Init_Refines` (55/55); `Next_Refines_Proof`/`Refinement_Proof` **отложены**; в файле `AXIOM Abs_DerivedStateFrom_eq`. |
| `ShadowEthics_Refines_Abs_v3.tla` | `THEOREM Refinement == Spec => Abs!Spec` без step-level доказательства; TLC — finite state-level. |
| `REFINEMENT_PROOF_MILESTONE_v2.md` | Честно: step-level **0/4**, TLAPS 1.6.0-pre блокирует; composition с `EntropyShield_Composed_v3` заблокирована. |
| `COQ_TLA_BRIDGE_PLAN.md` | Устарело: заявляет «полный `Spec_Conc ⇒ Abs!Spec`» и 5 гипотез (`params_match_governance`, `components_uniform`, ...); текущий код: 2 гипотезы (`SafetyInvariant`, `Reachable_Full`), `NextState ... 100`, `intent_mismatch`/consensus фиксированы. |

`Print Assumptions` для `Bridge_Next`/`Refinement` — **Closed**, но это не делает их полным TLA-refinement: теоремы условны на `Reachable_Full`, а `consensus=100` — не произвольный параметр.

**Рекомендация:** в документах разделить:
- TLC state-level (проверено);
- TLAPS Init (55/55);
- Coq `Bridge_Extract_derived` (полная эквивалентность derivations, без гипотез);
- Coq `Bridge_Next`/`Refinement` (conditional, consensus=100);
- step-level TLA — 0/4, Q1 2027.

---

## 5. Аксиоматическая нагрузка core/ethics

`Print Assumptions` ключевых результатов:

| Теорема | Статус |
|---|---|
| `IL_Mediated_Authority`, `_FailClosed`, `_NoDup` | Closed |
| `Trace_refines_mediated`, `Trace_AllAuthority` | Closed |
| `liveness_mediated_under_fairness` | Closed (но `FairGuardDown` — гипотеза) |
| `gated_next_refines`, `gate_satisfies_enforcer_fail_closed` | Closed |
| `Bridge_Extract_derived`, `Bridge_Next`, `Refinement`, `SafetyState_to_GovState_if` | Closed |
| `P3_overrides_P6`, `no_deadlock`, `audit_completeness` | Closed |
| `CognitiveShadow_Full` | зависит от `GodelSentence_prop`, `A8_resource_bridge`, `A5_pair_exists`, `A4_star`, `A2_quantum`, `Classical_Prop.classic`, `FunctionalExtensionality`, ... |
| `Theorem_8_degradation` | зависит от `A28_stress_degradation`, `phi_refl_monotonic`, `eta_refl`, ... (~30 аксиом/параметров) |
| `Metacognitive_Collapse_*` | зависит от `phi_strict_decrease_step`, `archimedean_nat`, `c_min_pos`, ... |
| `survival_iff_principles` | зависит от 6 `bridge_P*_collapse` + classical; P2/P3 не выведены из N1 |

**Вывод:** product/bridge/ядро арбитража — действительно `Qed` без аксиом; core/dynamics/этика L3 — условные теоремы. Формулировка «доказано» для `CognitiveShadow_Full` без списка аксиом некорректна.

---

## 6. Документы и числа

Фактически (26.11.2026, с учётом незакоммиченного SDT-изменения):

| Показатель | Факт | В `AXIOM_REGISTRY` |
|---|---:|---:|
| `.v` всего / в сборке | 64 / 62 | 64 / 62 |
| Axiom всего / сборка | **390 / 376** | 390 / 376 |
| Parameter всего / сборка | **306 / 292** | 306 / 292 |
| Theorem/Lemma/Corollary всего / сборка | **434 / 421** | 434 / 421 |
| Admitted / Abort | 0 / 0 | 0 / 0 |

Причины расхождения:
- `SDTMicrofoundations.v`: 36 → **35** после удаления локальной `delta_min_pos` (незакоммичено);
- `ShadowEthics_v3_Relational.v`: 10 → **11**;
- `Extensions/ShadowEthicsInvariants.v`: 14 → **15**;
- общий счёт 433 → **434**, сборка 420 → **421**.

`PROOF_AUDIT_2026-11.md` (23.11) устарел: 48 модулей/61 файл, 388 Axiom/305 Parameter, 1 `Abort`, «сборка не запускалась». Сейчас 51/64, 393/306, 0 Abort, сборка 62/62. `PROOF_AUDIT_LAYERS_2026-11.md` тоже говорит про 1 Abort и 5 гипотез моста — устарело.

`HANDOFF` утверждает 394 Axiom — это результат подсчёта слова `axiom` в комментарии `ShadowEthics_v3_Operator.v:454`; деклараций 393.

---

## 7. Эмпирическая несостыковка

`ru/EMPIRICAL/Article.md`:
- «эмпирические результаты **не** подтверждают формулу `δ_min(M) = (ln 2)/M` и **не** подтверждают временны́е оценки `T(ε)`»;
- при этом `GlobalParameters`, `SDT`, `ParasitismTheorem`, `Theorem8` строят T-оценки на этой формуле.

Это не логическое противоречие, а **разрыв external validity**: формальные результаты условны на калибровке, которую корпус сам признаёт неподтверждённой. В статье/README нужно явно разделить «формальная теорема при допущении δ_min(M)» и «эмпирически подтверждённая зависимость».

---

## 8. Гигиена репозитория

- `src/Extensions/SDTMicrofoundations.v` **изменён, не закоммичен**: удалён локальный `delta_min := 1/1000`, добавлен импорт `GlobalParameters`, теперь `δ_min = ln2/M`. Сборка 62/62 проходит, но семантика числовых оценок изменилась; решение нужно зафиксировать коммитом или откатом.
- `tla-spec/Архитектура...3.1.md` изменён, не закоммичен.
- `cosmoai-formal/` — 38 `.v` вне `_CoqProject`, отдельный старый проект (Rle_bool несовместим с Coq 8.18); не должен попадать в счёт «теории» без пометки.

---

## 9. Приоритетный план исправлений

### P0 (сейчас)
1. **Сделано 26.11:** `min_profile_variation` удалена; `irreversible_step` заменена на гипотезу `IrreversibleStep`; сборка 62/62. Осталось добавить regression-проверку, что `False` не выводится (CI).
2. Обновить `AXIOM_REGISTRY`/`PROOF_AUDIT` по фактическим 434/421 и 393/306; пометить `PROOF_AUDIT_2026-11` как исторический.

### P1 (до следующих claims)
3. Выбрать канонический `Consent`; второй — переименовать (`LegacyConsent`) или добавить теорему-связку; привести поля к product-схеме (`granted_at`, `standard`, `source`).
4. Развести имена констант product/core (`g_phi_crit`, `g_quarantine_threshold`, ...); убрать shadowing в `GovernanceGraph`/`ResonanceLimitFull`/`A20`.
5. Исправить `COQ_TLA_BRIDGE_PLAN`: 2 гипотезы, `consensus=100`, `Refinement` ≠ полный TLA-refinement; зафиксировать step-level 0/4.
6. Зафиксировать `SDT`-изменение (коммит/откат) и обновить числа после него.

### P2 (качество корпуса)
7. Ввести таблицу «теорема → аксиомы/гипотезы» (из `Print Assumptions`) в `AXIOM_REGISTRY`.
8. Разделить в статьях формальные и эмпирические утверждения; убрать/квалифицировать `T(ε)` и `δ_min(M)` как проверяемые предсказания.
9. Определить место `cosmoai-formal` (архив/отдельный проект).
10. Добавить CI-проверку: `Admitted`/`Abort` = 0, сборка 62/62, регенерация счётчиков, запрет `Axiom ... False`/подобных.

---

## 10. Что проверено и что нет

**Проверено:** сборка 62/62 после патча; 0 `Admitted`/`Abort`; `Print Assumptions` 12 ключевых теорем (Closed); `Print Assumptions` core-теорем (зависимости); вывод `False` из `min_profile_variation` и `irreversible_step` **до патча**; после патча обеих деклараций нет; статический поиск дублей; TLA proof-файлы; сверка документов.

**Не проверено:** полная TLC/TLAPS перепроверка (не запускалась в этой сессии); формальная непротиворечивость оставшихся **390** аксиом (доказаны два противоречия, оба исправлены); соответствие product-кода схеме `Consent` — теперь покрыто `tests/test_ethics_conformance.py` (5 passed), но не всеми полями; бенчмарки/эмпирика.
