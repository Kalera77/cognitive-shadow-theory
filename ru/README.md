# Теория когнитивной тени: формальные пределы оцифровки сознания

**Автор:** Калинин Валерий Сергеевич  
**ORCID:** [0009-0003-0610-5137](https://orcid.org/0009-0003-0610-5137)  
**Контакт:** kalera77@gmail.com  
**Версия:** v3.3-draft (ноябрь 2026; тег v3.3 ещё не опубликован)  
**Стабильный релиз:** [v3.2](https://github.com/Kalera77/cognitive-shadow-theory/releases/tag/v3.2)  
**Версии документов:** core 2.0, dynamics 3.0, ethics 3.1, Article 3.0, Microfoundations 3.2-final, MATURE_STATUS 3.0. **v3.3-draft** — сводный snapshot, не отдельный релиз.

---

## 📖 О проекте

Теория когнитивной тени устанавливает **формальные пределы полной оцифровки сознания**. Любая вычислительная система, претендующая на исчерпывающее формальное представление познающего агента, неизбежно оставляет неформализуемый остаток — когнитивную тень.

### Что нового в v3.3-draft (ноябрь 2026)

- **Ядро (v2.0), динамика (v3.0), методология (v2.0), манифест зрелости (v3.0):** явный статус параметра `M`, квантового блока и qualia; целеполагание (A30/A31) раскрыто как аспект рефлексивной оси; граница Теоремы 3.9 (примитивный паразитизм) зафиксирована.
- **Новые документы:** `A30_A31_goal_setting.md`, `dominance_and_mirror_paradox.md`, `AI_ARCHITECTURE_MAP.md`, `VALIDATION_PROTOCOL.md`.
- **Этика (v3.1):** P2_extended (структурная провокация), P6_extended_1/2 (согласие без контроля; моделирование как наблюдение), профили 3.9″-N/P, карта применимости для семейств A–G, проекция человеческой нормативной базы.
- **Приложения:** статья (v3.0), платформа превентивной защиты (v2.0), искусственная экзистенция (v3.0) — с явными границами применимости и проекции.

### Ключевые результаты

**Эмпирика:**
- **AUC = 0.947** для детекции LIS vs healthy (epoch-level, GroupKFold); subject-wise revision — **0.86**, см. `EMPIRICAL/Article.md`
- **Кросс-популяционный перенос (DOC → CLIS):** исторический AUC 0.887
  **не воспроизводится**; canonical 0.706–0.748, критерий фальсификации
  сработал (`FALSIFICATION_RECORD_PHI_2026-11.md`).
- **Специфичность подтверждена:** AUC ≈ 0.5 для контрольных задач (сон, пол, эпилепсия)
- **Параметр A (Awareness)** подтверждён (p = 0.045)
- **Теорема 10:** AUC < 1 — `A10_auc_not_perfect` Axiom; Theorem 10
  conditional, используются 4 A10 Axioms. AUC ∈ (0.5,1) — не безусловный закон.

**Ответ на рецензию:** [`../REVIEW_RESPONSE_2026-11-29.md`](../REVIEW_RESPONSE_2026-11-29.md)

**Единая сверка:** [`CANONICAL_SNAPSHOT_2026-11-29.md`](CANONICAL_SNAPSHOT_2026-11-29.md)

**Формальная верификация:**
- **Coq 8.18+ canonical (`cognitive-shadow-theorem`):** 75 `.v` в `src`
  +13 bridge `.v`, 245 Axiom commands, 305 Parameter commands (335 имён),
  0 `admit`/`Abort`; full build `EXIT 0`.
- **Public snapshot:** 35 `.v`, 192 Axiom commands, 251 Parameter commands;
  собирается отдельно (`EXIT 0`). Все 35 общих с canonical файлов
  синхронизированы (35/35 идентичны); 40 canonical-модулей остаются private
  и не синхронизируются. См. [`../PUBLIC_SCOPE.md`](../PUBLIC_SCOPE.md).
- **TLA⁺:** bounded TLC. `ShadowEthicsInvariants` — 225 000 состояний /
  depth 22; `CognitiveShadow_Model` — 18 992 160 / depth 34;
  `CognitiveShadow_Model_Small` — 28 800 / depth 21. C2/C3 false, C6
  7-field refuted. Это не полная верификация.
- **3 из 4 SDT-мостов** — теоремы (immiseration→P2, elite→P2, fiscal→P3);
  1 мост-аксиома (SG→P6) в `EXTENSIONS/Microfoundations_for_SDT.md` §6.10.

### Структура репозитория

- `THEORY/` — теоретическое ядро (аксиомы, теоремы, философские основания)
  - `EXTENSION_MAP.md` — обзор уровней формализации L1–L4
  - `UNIVERSALITY_OF_THEOREMS.md`
  - `A30_A31_goal_setting.md` — целеполагание и рефлексивная воля (A30/A31)
  - `dominance_and_mirror_paradox.md` — доминантность, рефлексивный паразитизм, парадокс зеркала
  - `AI_ARCHITECTURE_MAP.md` — карта архитектур ИИ (семейства A–G), профили, риски
- `EMPIRICAL/` — эмпирическая валидация (статья, приложения, экспериментальная программа)
  - `VALIDATION_PROTOCOL.md` — протокол эмпирической валидации A30/A31 и профилей 3.9″-N/P
  - `Appendix_S7_SG_Data_Collection.md` — методология сбора данных и калибровка SG(t) (§5bis)
- `ETHICS/` — этические принципы Shadow Ethics v3
  - `specification/` — формальная спецификация
  - `clinical/` — FORCED_REPORT и клинические приложения
  - `meta/` — метаэтическое обоснование
  - `narrative/` — философский нарратив
  - `archive/` — ранние версии (DEPRECATED, см. git history)
- `EXTENSIONS/` — расширения: SDT-микрооснования через теорию когнитивной тени (`Microfoundations_for_SDT.md`)
- `ESSAYS/` — сборник архитектурных эссе «Тень и её маски»
  - `shadow_masks_genius_vanity_addiction.md`
  - `shadow_masks_dynamics_resources.md`
  - `shadow_masks_civilization.md`
- `src/` — публичный Coq snapshot: 35 `.v`, 192 Axiom commands, 251 Parameter
  commands, 0 actual admits; независимая сборка — снимок, не canonical.
  - `src/Quantum/`, `src/Phenomenological/`, `src/Principles/`,
    `src/Complexity/`, `src/HigherHilbert/`, `src/Expansion/` — ядро теории
  - `src/Ethics/` — этика v3 (6 модулей: Foundations, Relational, Arbitration, ProxyConsent, Alignment, MultiAgent)
  - `src/Extensions/` — `ShadowEthicsInvariants.v`
- `tla-spec/` — TLA⁺ спецификации инвариантов Shadow Ethics
  - `ShadowEthicsInvariants.tla` — v2.0 (consent-aware, per-agent P6, CloneKind для P1)
  - `ShadowEthicsInvariants.cfg` — конфигурация TLC
  - `logs/` — логи верификации (см. `.gitignore` для build artifacts)
- `reports/` — результаты анализа и графики
- `docs/` — сопроводительные документы

### Как воспроизвести верификацию

**Coq:**
```bash
docker-compose run --rm coq
# или локально:
coq_makefile -f _CoqProject -o Makefile && make -j$(nproc)
Ожидание: 35 модулей, 0 admit, 0 Abort; независимая сборка в theory не запускалась.

TLA⁺ (TLC):

bash
java -XX:+UseParallelGC -jar tla-spec/tla2tools.jar \
    tla-spec/ShadowEthicsInvariants.tla \
    *> tla-spec/logs/ShadowEthicsInvariants.log
Ожидание: Model checking completed. No error has been found. (225 000 различных состояний, глубина 22).

🔒 Политика доступа
1. Научное использование (бесплатно, без NDA)
Вся теоретическая документация, эмпирика, этика, формальные доказательства Coq, TLA⁺

Лицензия: CC BY-NC 4.0 (тексты); код — closed/proprietary; коммерческое использование теории — только по лицензии

Обязательное цитирование

2. Некоммерческое исследование (бесплатно, с NDA)
Реализация алгоритмов, калибровочные константы, обученные модели

Требуется подписание NDA (шаблон: см. раздел «Запрос доступа»)

3. Коммерческое использование (платно, с лицензией)
Использование FORCED_REPORT в коммерческих продуктах

Требуется лицензионное соглашение и оплата роялти

4. Клиническое партнёрство (бесплатно, с соглашением)
Участие в проспективных клинических испытаниях

Требуется подписание соглашения о сотрудничестве и IRB

5. Патентная защита
Патентная заявка RU 2026XXXXXX подана 2 июля 2026 г.

Формула из 18 пунктов, 3 независимых способа

Все коммерческие материалы защищены патентным правом

📝 Запрос доступа
Email: kalera77@gmail.com
Темы писем:

NDA for research access — для некоммерческого исследования

Commercial license inquiry — для коммерческого использования

Clinical partnership — для клинической валидации

🤝 Приглашение к сотрудничеству
Приглашаем нейробиологов, клиницистов, математиков, философов, инженеров и этиков к развитию теории.

Цитирование:

bibtex
@techreport{kalinin2026cognitive-shadow,
  title = {Теория когнитивной тени: формальные пределы оцифровки сознания},
  author = {Калинин, Валерий Сергеевич},
  year = {2026},
  month = {November},
  version = {3.2},
  url = {https://github.com/Kalera77/cognitive-shadow-theory},
  note = {v3.2: 35 public Coq modules (0 admit); canonical 75 src +13 bridge in private theorem}
}
Лицензия: тексты и формальные доказательства — CC BY-NC 4.0; код — proprietary; коммерческое использование теории — только по лицензии.