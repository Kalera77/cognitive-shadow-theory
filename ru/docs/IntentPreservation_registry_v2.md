# IntentPreservation.v — реестр теорем и обязательств

**Файл:** `src/Ethics/IntentPreservation.v`
**Сборка:** `coqc -Q src CognitiveShadow src/Ethics/IntentPreservation.v`
**Позиция в `_CoqProject`:** после `src/Ethics/Consent.v`
**Зависимости:** `GovernanceGraph`, `Consent` (проектные); `Arith`, `List`, `Lia`, `Bool`, `String` (stdlib)
**Статус:** компиляция подтверждена владельцем. `Admitted` — 0.
**Счёт:** **56** доказанных утверждений. Точное число: `grep -cE "^(Lemma|Theorem|Corollary)" src/Ethics/IntentPreservation.v`.

**Единицы времени:** `TimeUS := nat`, микросекунды UTC (IL10). `Hash := nat` — инъективная абстракция sha256 (OB-08).

---

## 1. Как читать документ

Каждое утверждение даётся в трёх строках: точная формулировка Coq, чтение по-русски, якорь в коде. Отдельно указано, чего утверждение **не** говорит — это обязательная часть, потому что большинство формулировок слабее, чем звучат их названия.

Раздел 8 — реестр обязательств. Обязательство — это условие, при котором теорема начинает говорить о продукте, а не о модели. Пока оно не снято, соответствующий claim в §5.6 архитектуры держать нельзя.

### Карта зависимостей (спина доказательств)

```
mem_str_spec ─────────────────────────► unknown_kid_no_crypto

forallb_cons_false ┐
forallb_tail_false ┴──────────────────► file_backend_not_confined

aia_add_monotone_kids ┐
aia_remove_revokes    ┴───────────────► no_grace_without_retired

bec_invalid_at_boundary ──────────────► (граница IL09)

nonce_only_after_all_prior ───────────► context_mismatch_no_nonce

ILNext_signer ────────────────────────► ILReachableP_signer ┐
IL_Rotate_grows_keys ────────────────► IL_Mediated_Authority │
IL_no_bypass_when_mediated ───────────────────────────────┐ │
                                                          │ │
s0_init → s0_reachable ┐                                  │ │
s0_s1_bypass ──────────┴──► s1_reachable                  │ │
bad_mandate_never_conforms ─────────────┐                 │ │
                                        ▼                 ▼ ▼
                    IL_Bypass_breaks_Authority    IL_Mediated_Authority
                    IL_Bypass_breaks_FailClosed   IL_Mediated_FailClosed
                    IL_Bypass_breaks_NoDup        IL_Mediated_NoDup
                                                       ▲
NoDup_snoc ────────────────────────────────────────────┤
ILInit_inv + ILNext_inv → ILReachableP_inv ─────────────┘
```

Три `IL_Bypass_breaks_*` и три `IL_Mediated_*` — парные. Левые доказывают необходимость политики подписанта, правые — достаточность. Ни одна пара не самодостаточна.

---

## 2. Часть A — граница ключа

### A1. `confined_exactly_three`

```coq
Lemma confined_exactly_three :
  key_confined BK_AWSKMS = true /\
  key_confined BK_GCPKMS = true /\
  key_confined BK_PKCS11 = true /\
  key_confined BK_File = false /\
  key_confined BK_Env = false /\
  key_confined BK_Mock = false.
```

**Чтение.** Из шести backend'ов ровно три выполняют подпись на своей стороне; три держат приватный ключ в памяти процесса.

**Якорь.** `keystore.py`: `AWSKMSKeyStore.sign` → `kms.sign(MessageType="RAW")`; `GCPKMSKeyStore.sign` → `asymmetric_sign`; `PKCS11KeyStore.sign` → `priv_obj.sign(mechanism=EDDSA)`. `FileKeyStore` / `EnvKeyStore` / `MockKeyStore` → `self._private_key.sign(data)`.

**Не говорит.** Что ключ действительно не покидает HSM. Это классификация по коду, не аттестация железа (OB-09).

### A2. `file_backend_not_confined`

```coq
Lemma file_backend_not_confined : forall ks,
  In BK_File (map ks_backend ks) -> all_confined ks = false.
```

**Чтение.** Один файловый слот в наборе — и весь набор не является конфиденциальным. Свойство конъюнктивное, не усредняемое.

**Якорь.** L17 из `EVIDENCE.md`. Формально закрыт в v3.1.2 добавлением KMS-backend'ов, но `FileKeyStore` остаётся дефолтом в `app.py::_session_kwargs` при `ENTROPYSHIELD_IDENTITY_KEY_PATH`.

**Опирается на.** `forallb_cons_false`, `forallb_tail_false` — две вспомогательные леммы о том, что `forallb` в Coq определён через `if`, а не `andb`, поэтому `false` в любой позиции обнуляет результат.

---

## 3. Часть B — AIA: выпуск и ротация

### B1. `aia_issue_kid_in_keyset`

```coq
Theorem aia_issue_kid_in_keyset : forall a kid,
  aia_well_formed a -> issued_under a kid -> In kid (aia_kids a).
```

**Чтение.** Мандат выпускается только под тем `kid`, который есть в наборе ключей.

**Якорь.** `aia.py::issue` → `self._issuers[self._primary_kid]`. Конструктор отвергает пустой dict и `primary_kid not in keystores`.

**Не говорит.** Что `aia_well_formed` выполняется в рантайме — это гипотеза (OB-02).

### B2. `aia_add_preserves_wf`

```coq
Theorem aia_add_preserves_wf : forall a k mp,
  aia_well_formed a ->
  ~ In (ks_kid k) (aia_kids a) ->
  aia_well_formed (aia_add a k mp).
```

**Чтение.** Добавление нового `kid` сохраняет корректность набора при любом значении `make_primary`.

**Якорь.** `aia.py::add_key` — `ValueError` при пустом или дублирующем `kid`; оба предусловия теоремы обеспечены кодом.

### B3. `aia_add_monotone_kids`

```coq
Theorem aia_add_monotone_kids : forall a k mp kid,
  In kid (aia_kids a) -> In kid (aia_kids (aia_add a k mp)).
```

**Чтение.** Добавление ключа никогда не удаляет существующий `kid`. Это и есть механизм grace-period в v3.1.3 — без отдельной структуры `_retired`.

**Якорь.** `aia.py::_rebuild_verifier` строит `BecVerifier` из всего `_keystores`; `add_key` только добавляет.

**Тест-корроборация.** `test_identity_rotation.py::TestRotation::test_old_key_still_verifies_in_flight`.

### B4. `aia_remove_revokes`

```coq
Theorem aia_remove_revokes : forall a kid,
  ~ In kid (aia_kids (aia_remove a kid)).
```

**Чтение.** После удаления `kid` исчезает из набора верификации. Отзыв немедленный.

**Якорь.** `aia.py::remove_key` — `del self._keystores[kid]` + `_rebuild_verifier()`.

**Тест-корроборация.** `test_identity_rotation.py::TestRotation::test_after_remove_old_token_rejected`.

**Не говорит.** Что отзыв отложенный. В загруженном `aia.py` нет `_retired` — см. B6.

### B5. `aia_remove_primary_is_head_not_sorted_min`

```coq
Definition ex_aia : AIA :=
  mkAIA [mkKeySlot "z" BK_File; mkKeySlot "b" BK_File; mkKeySlot "a" BK_File] "z".

Lemma aia_remove_primary_is_head_not_sorted_min :
  aia_primary (aia_remove ex_aia "z") = "b".
```

**Чтение.** Свидетель: при наборе `["z";"b";"a"]` и удалении primary `"z"` новым primary становится `"b"` — голова остатка в порядке вставки, а не сортировочный минимум `"a"`.

**Якорь.** `aia.py::remove_key`: `others = [k for k in self._keystores if k != kid]; self._primary_kid = others[0]`.

**Статус.** PRE-факт об E18. Станет ложным после накатки E18 (`sorted(...)`). Обязательство OB-13.

### B6. `no_grace_without_retired`

```coq
Theorem no_grace_without_retired : forall a kid,
  In kid (aia_kids a) ->
  In kid (aia_kids (aia_add a (mkKeySlot "new" BK_PKCS11) true)) /\
  ~ In kid (aia_kids (aia_remove a kid)).
```

**Чтение.** Добавление сохраняет верифицируемость, удаление обрывает. Промежуточного состояния «выпуск запрещён, верификация разрешена» в модели нет.

**Якорь.** Отсутствие `_retired` в `aia.py`.

**Статус.** PRE-факт об E17. Обязательство OB-14.

---

## 4. Часть C–D — BecToken и мост к Consent

### C1. `bec_invalid_at_boundary`

```coq
Definition bec_temporal_ok (t : BecToken) (now : TimeUS) : bool :=
  Nat.ltb now (bec_expires_at t).

Lemma bec_invalid_at_boundary : forall t,
  bec_temporal_ok t (bec_expires_at t) = false.
```

**Чтение.** В момент истечения мандат уже невалиден: граница строгая, как в RFC 7519.

**Якорь.** После IL09 Python должен использовать `now < exp`. Текущий `bec.py` — `time.time() > exp` (OB-11 в Python открыт, OB-29).

### D1. `bec_consent_agree`

```coq
Definition bec_as_consent (t : BecToken) (pk : ProxyKind) : Consent :=
  mkConsent (bec_nonce t) (bec_agent_id t) (bec_action t) (bec_scope t)
            (Some (bec_expires_at t)) None pk.

Theorem bec_consent_agree : forall t n pk,
  ValidConsent (bec_as_consent t pk) n <-> bec_temporal_ok t n = true.
```

**Чтение.** На одном объекте и в один момент BEC и Consent дают одинаковый ответ. Сдвига на единицу больше нет — IL09.

**Замечание.** `pk` не читается `ValidConsent`; `c_revoked_at = None` — см. D2.
### D2. `bec_consent_never_revoked`

```coq
Lemma bec_consent_never_revoked : forall t pk,
  c_revoked_at (bec_as_consent t pk) = None.
```

**Чтение.** BEC не моделирует отзыв вообще. Единственный механизм прекращения действия — истечение срока.

**Якорь.** `bec.py::BecToken` — 13 полей, поля отзыва нет. `Consent.v::Consent` — `c_revoked_at : option nat` есть.

**Продуктовое следствие.** Отозвать выпущенный мандат нельзя. Для кошелька это дыра: украденный мандат живёт до TTL. Обязательство OB-23.

---

## 5. Часть E — порядок проверок

```coq
Inductive VStep : Type :=
  | VS_Kid | VS_Sig | VS_Exp | VS_Action | VS_Context
  | VS_Intent | VS_Scope | VS_Nonce.
```

### E1. `unknown_kid_no_crypto`

```coq
Theorem unknown_kid_no_crypto : forall ks t n a ah need io,
  ~ In (bec_kid t) (map ks_kid ks) ->
  verify_trace ks t n a ah need io = [VS_Kid].
```

**Чтение.** Неизвестный `kid` отвергается на первом шаге. Трасса состоит из одного элемента — криптография не вызывается.

**Якорь.** `bec.py::verify`, шаг 3: `public_key = self._keys.get(kid); if public_key is None: return unknown_kid` — до шага 4 (signature). Комментарий в коде: «O(1) dict lookup — защита от DoS через перебор kid».

**Тест-корроборация.** `test_identity_rotation.py::TestKidInToken::test_unknown_kid_rejected`, `TestGuardUnknownKid::test_guard_rejects_unknown_kid`.

**Не говорит.** Что криптография корректна. Только что она не вызывается на этом пути.

### E2. `nonce_only_after_all_prior`

```coq
Theorem nonce_only_after_all_prior : forall ks t n a ah need io,
  In VS_Nonce (verify_trace ks t n a ah need io) ->
  mem_str (bec_kid t) (map ks_kid ks) = true /\
  bec_crypto_ok t = true /\
  bec_temporal_ok t n = true /\
  String.eqb a (bec_action t) = true /\
  bec_context_ok t ah = true /\
  io = true /\
  scope_ok t need = true.
```

**Чтение.**Nonce сжигается только после прохождения всех семи предшествующих проверок.任何 отказ раньше — мандат остаётся живым.

**Якорь.** `guard.py::check` — шаг 8 (`nonce_store.consume`) последний; docstring объясняет: «если consume был бы раньше — при context_mismatch BEC сгорал бы, и легитимный use-case падал».

**Тест-корроборация.** `test_identity_guard.py::TestNonceNotConsumedOnFailure::test_context_mismatch_does_not_burn_nonce`, `::test_scope_violation_does_not_burn_nonce`; `test_identity_guard_intent.py::TestFailClosed::test_intent_mismatch_does_not_consume_nonce`.

### E3. `context_mismatch_no_nonce`

```coq
Corollary context_mismatch_no_nonce : forall ks t n a ah need io,
  bec_context_ok t ah = false ->
  ~ In VS_Nonce (verify_trace ks t n a ah need io).
```

**Чтение.** Частный случай E2 для подмены аргументов: мандат не сгорает.

---

## 6. Часть F–G — мандат и граница подписи

### F1. `mandate_is_extraction`

```coq
Record Mandate : Type := mkMandate {
  mnd_tok  : BecToken;
  mnd_step : nat;
  mnd_args : option Hash
}.

Lemma mandate_is_extraction : forall m,
  mnd_nonce m = bec_nonce (mnd_tok m) /\
  mnd_kid m = bec_kid (mnd_tok m) /\
  mnd_scope m = bec_scope (mnd_tok m).
```

**Чтение.** `Mandate` не вводит новых полей авторизации. Это проекция `BecToken` плюс позиция шага и хеш аргументов.

**Зачем нужно.** Без этой леммы теоремы части G говорили бы о отдельной сущности, а не о токене, который выпускает AIA.

### G0. Определение свойства

```coq
Definition tx_authority (s : ILState) (tx : SignedTx) : Prop :=
  exists n need,
    conforms (tx_mandate tx) (tx_act tx) n need = true /\
    tx_nonce tx = mnd_nonce (tx_mandate tx) /\
    tx_kid tx = mnd_kid (tx_mandate tx) /\
    In (mnd_kid (tx_mandate tx)) (aia_kids (aia s)) /\
    In (tx_nonce tx) (consumed s).
```

**Ключевая деталь.** Свойство говорит о **предъявленном** мандате (`tx_mandate tx`), а не о существовании какого-то валидного мандата в системе._Preжняя формулировка была `exists m, conforms m …` — она выполнялась бы даже при обходе, если в системе есть хоть один валидный мандат с тем же nonce. Усиление до `tx_mandate` делает контрпримеры возможными, а свойство — осмысленным.

**Продуктовое требование.** Аудит обязан хранить предъявленный мандат. Сейчас `guard.py::_audit` пишет только `bec_token_hash[:12]` и `agent_id` из параметра вызова. Патч IL04, обязательство OB-22.

### G1. `IL_Mediated_Authority`

```coq
Theorem IL_Mediated_Authority : forall s tx,
  ILReachableP pol_mediated s ->
  In tx (sign_log s) -> tx_authority s tx.
```

**Чтение.** Если подписант требует вердикта, каждая произведённая подпись имеет соответствующий предъявленный мандат, известный `kid` и сожжённый nonce.

**Гипотеза.** `ILReachableP pol_mediated s`, где `pol_mediated = mkSignerPolicy true`. Это **антецедент, обеспечиваемый кодом**, не теорема. Обязательство OB-01.

### G2. `IL_Mediated_FailClosed`

```coq
Theorem IL_Mediated_FailClosed : forall s s',
  sp_requires_verdict (signer s) = true ->
  guard_ok s = false ->
  ILNext s s' -> sign_log s' = sign_log s.
```

**Чтение.** При недоступном гейте и требующем вердикта подписанте новых подписей не появляется.

**Не говорит.** Что гейт может упасть в рантайме — это отдельный переход `IL_GuardDown` (OB-25, закрыто частично).

### G3. `IL_Mediated_NoDup`

```coq
Theorem IL_Mediated_NoDup : forall s,
  ILReachableP pol_mediated s -> NoDup (map tx_nonce (sign_log s)).
```

**Чтение.** Ни один nonce не использован дважды. Линейность мандата.

**Опирается на.** `NoDup_snoc`, `ILReachableP_inv` (соответствие `consumed` и `sign_log`), `ILReachableP_signer`, `IL_no_bypass_when_mediated`.

### G4. `IL_no_bypass_when_mediated`

```coq
Lemma IL_no_bypass_when_mediated : forall s s' m tx,
  sp_requires_verdict (signer s) = true -> ~ IL_Bypass s s' m tx.
```

**Чтение.** Требование вердикта делает переход обхода невозможным. Это мост между политикой и структурой переходов.

### G5–G7. Три контрпримера

```coq
Theorem IL_Bypass_breaks_Authority :
  exists s tx,
    ILReachableP pol_open s /\ In tx (sign_log s) /\ ~ tx_authority s tx.

Theorem IL_Bypass_breaks_FailClosed :
  exists s s',
    guard_ok s = false /\ ILNext s s' /\ sign_log s' <> sign_log s.

Theorem IL_Bypass_breaks_NoDup :
  exists s, ILReachableP pol_open s /\ ~ NoDup (map tx_nonce (sign_log s)).
```

**Чтение.** При `pol_open = mkSignerPolicy false` все три свойства нарушаются **на достижимых состояниях**, а не на гипотетических. Свидетели построены явно: `s0` (пустые логи, `guard_ok = false`), `s1` (одна подпись с `bad_mandate`), `s2` (тот же nonce дважды).

**Свидетель невалидности.** `bad_token` отличается одним полем: `bec_crypto_ok = false`. `bad_mandate_never_conforms` доказывает, что `conforms` на нём ложен при любых аргументах — по первой конъюнкте.

**Что это даёт для разговора.** Необходимость границы подписи доказана, а не заявлена. Формулировка «мы доказали, что агент не обойдёт» неверна; верна «мы доказали, что без этого требования всё ломается, и вот требование».

### G8. Инвариант-связка

```coq
Definition ILInv (s : ILState) : Prop :=
  consumed s = map tx_nonce (sign_log s).

Theorem ILReachableP_inv : forall pol s, ILReachableP pol s -> ILInv s.
```

**Чтение.** Журнал подписей и список сожжённых nonce параллельны. Сохраняется **всеми тремя** переходами, включая обход — единственный инвариант, не зависящий от политики.

### G9. Константность политики

```coq
Lemma ILNext_signer : forall s s', ILNext s s' -> signer s' = signer s.

Lemma ILReachableP_signer : forall pol s,
  ILReachableP pol s -> signer s = pol.
```

**Чтение.** Политика подписанта фиксирована на весь прогон. Это то, что позволяет переносить гипотезу `sp_requires_verdict = true` с конечного состояния на все предшествующие в индукции.

**Побочное ограничение.** Модель не выражает смену политики подписанта в рантайме (OB-34).

### G10. Ротация и падение гейта

```coq
Definition IL_Rotate (s s' : ILState) (k : KeySlot) (mp : bool) : Prop :=
  sign_log s' = sign_log s /\ consumed s' = consumed s /\
  aia s' = aia_add (aia s) k mp /\
  signer s' = signer s /\ guard_ok s' = guard_ok s.

Definition IL_GuardDown (s s' : ILState) : Prop :=
  guard_ok s = true /\ guard_ok s' = false /\
  sign_log s' = sign_log s /\ consumed s' = consumed s /\
  aia s' = aia s /\ signer s' = signer s.
```

**Чтение.** `aia` и `guard_ok` больше не константы: ключ можно ротировать, гейт может упасть. Политика подписанта остаётся константой.

### G11. `IL_Rotate_grows_keys`

```coq
Lemma IL_Rotate_grows_keys : forall s s' k mp kid,
  IL_Rotate s s' k mp ->
  In kid (aia_kids (aia s)) ->
  In kid (aia_kids (aia s')).
```

**Чтение.** Ротация только добавляет `kid`; часть B композирует с частью G. Закрывает OB-26.

### G12. FailClosed после падения гейта

`IL_Mediated_FailClosed` сохраняется: `IL_GuardDown` не производит подпись, а `IL_Sign` требует `guard_ok = true`. После падения гейта новых подписей нет.
### G13. `verify_trace_iff_conforms` (OB-27, legacy)

```coq
Lemma conforms_token_iff : forall t step ah actual now need,
  capsule_ok t = true ->
  bec_action_sequence t = None ->
  bec_step_args_hashes t = None ->
  conforms (mkMandate t step ah) actual now need = true <->
  bec_crypto_ok t = true /\ bec_temporal_ok t now = true /\
  String.eqb actual (bec_action t) = true /\
  bec_context_ok t ah = true /\ scope_ok t need = true.

Theorem verify_trace_iff_conforms : forall ks t now actual ah need io,
  capsule_ok t = true ->
  bec_action_sequence t = None ->
  bec_step_args_hashes t = None ->
  verify_trace ks t now actual ah need io = full_trace <->
  mem_str (bec_kid t) (map ks_kid ks) = true /\
  conforms (mkMandate t 0 ah) actual now need = true /\ io = true.
```

**Чтение.** Полная трасса и `conforms` описывают одно и то же. Для per-step ветки добавлены `action_at_ok_sequence_eq`, `step_args_ok_some_eq`, `conforms_token_iff_step`, `verify_trace_iff_conforms_step`. OB-27 закрыт.
### G14. `SanctionGate.v` (OB-28)

```coq
Definition signing_allowed (s : ILState) (d : Delivery) : bool := ...
Definition gate_open (s : ILState) (d : Delivery) (a : ControlAction) : bool := ...

Theorem gate_satisfies_enforcer_fail_closed : forall s d,
  enforcer_fail_closed d (signing_allowed s d).

Theorem not_delivered_no_sign :
  forall a s s' d d', GatedNext a s d s' d' -> d = NotDelivered ->
  sign_log s' = sign_log s.

Theorem gated_next_refines :
  forall a s d s' d', GatedNext a s d s' d' -> ILNext s s'.

Theorem gated_blocking_no_sign :
  forall a s s' d d', GatedNext a s d s' d' ->
  action_blocks_signing a = true -> sign_log s' = sign_log s.

Theorem blocking_sanction_no_sign :
  action_blocks_signing a = true -> d = Delivered ->
  gate_open s d a = true -> IL_Sign s s' m tx n need -> False.

Theorem blocking_sanction_does_not_stop_bypass :
  exists s s' m tx a, guard_ok s = true /\ action_blocks_signing a = true /\
  gate_open s Delivered a = false /\ IL_Bypass s s' m tx.
```

**Чтение.** Санкция — явный параметр границы. `gate_open` различает недоставку, доставленную блокирующую и неблокирующую санкцию; `gate_satisfies_enforcer_fail_closed` доказывает, что гейт удовлетворяет требованию. Контрпример показывает: санкция не заменяет политику подписанта — два независимых механизма.

### G15. `TemporalRefinement.v` (OB-19, safety)

```coq
Inductive AbsStep : AbsState -> AbsState -> Prop :=
  | AbsAppend : forall lg cs tx, ~ In (tx_nonce tx) cs ->
      AbsStep (lg, cs) (lg ++ [tx], cs ++ [tx_nonce tx])
  | AbsStutter : forall a, AbsStep a a.

Inductive TraceOk : ILState -> list ILState -> Prop :=
  | TNil : forall s, TraceOk s []
  | TCons : forall s s' tr, ILNext s s' -> TraceOk s' tr -> TraceOk s (s' :: tr).

Theorem ILNext_abs_step_mediated : forall s s',
  ILReachableP pol_mediated s -> ILNext s s' ->
  AbsStep (abs_state s) (abs_state s').

Theorem Trace_refines_mediated : forall s tr,
  ILReachableP pol_mediated s ->
  TraceOk s tr -> AbsTraceOk (abs_state s) (map abs_state tr).

Theorem Trace_AllInv / Trace_AllAuthority / Trace_AllNoDup :
  safety выполняется на каждом состоянии трассы.

Corollary Abs_rejects_duplicate : NoDup cs -> In (tx_nonce tx) cs ->
  ~ AbsStep (lg, cs) (lg ++ [tx], cs ++ [tx_nonce tx]).
```

**Чтение.** `AbsStep` запрещает повтор nonce, поэтому refinement условен на `pol_mediated`; `Abs_rejects_duplicate` отсекает поведение, а не только записывает его. `Trace_AllInv` не требует `pol_mediated`, `Trace_AllAuthority`/`AllNoDup` — требуют.

**Чего нет.** Liveness: см. `Liveness.v` — без fairness она ложна, при `FairGuardDown` условна (OB-33).
### G16. `Liveness.v` (OB-33)

```coq
Definition Eventually (P : ILState -> Prop) (tr : list ILState) : Prop := ...
Definition FairGuardDown (tr : list ILState) : Prop := ...

Theorem liveness_without_fairness_false :
  exists s tr, guard_ok s = true /\ TraceOk s tr /\
    Forever (fun x => guard_ok x = true) (s :: tr).

Theorem fair_eventually_guard_down : FairGuardDown (s :: tr) ->
  guard_ok s = true -> exists s', In s' (s :: tr) /\ guard_ok s' = false.

Theorem Trace_no_sign_when_guard_false :
  ILReachableP pol_mediated s -> guard_ok s = false -> TraceOk s tr ->
  forall s', In s' tr -> sign_log s' = sign_log s.
```

**Чтение.** Безусловная liveness в реляционной модели ложна: возможен вечный `IL_Other`. При явной fairness-гипотезе `FairGuardDown` достигается закрытие гейта; после `guard_ok=false` в mediated-политике подписей нет. «Halt/quarantine рано или поздно» без fairness — не теорема.
### Вспомогательные (5 + 3)

| Имя | Формулировка | Роль |
|---|---|---|
| `NoDup_snoc` | `NoDup l -> ~In x l -> NoDup (l ++ [x])` | стандартная лемма о списках |
| `bad_mandate_never_conforms` | `forall a n need, conforms bad_mandate a n need = false` | свидетель для контрпримера Authority |
| `s0_init` | `ILInit s0` | база достижимости |
| `s0_reachable` | `ILReachableP pol_open s0` | база |
| `s0_s1_bypass` | `IL_Bypass s0 s1 bad_mandate tx0` | шаг обхода |
| `s1_reachable` | `ILReachableP pol_open s1` | достижимость свидетеля |
| `ILInit_inv` | `ILInit s -> ILInv s` | база инварианта |
| `ILNext_inv` | `ILInv s -> ILNext s s' -> ILInv s'` | шаг инварианта |

---

## 7. Части H–I — GAP-леммы и транспорт

### H1–H4. Формализованные дыры

```coq
Lemma unbound_context_accepts_any : forall t a,
  bec_context_hash t = None -> bec_context_ok t a = true.

Lemma no_step_binding_accepts_any : forall t st a,
  bec_step_args_hashes t = None -> step_args_ok t st a = true.

Lemma step_binding_rejects_changed : forall t st l h1 h2,
  bec_step_args_hashes t = Some l -> nth_error l st = Some h1 -> h1 <> h2 ->
  step_args_ok t st (Some h2) = false.

Lemma step_binding_short_list_rejects : forall t st l a,
  bec_step_args_hashes t = Some l -> nth_error l st = None ->
  step_args_ok t st a = false.
```

**Чтение H1.** Пустой `context_hash` accepts любые аргументы. Якорь: `bec.py::_hash_context(None) → ""` (дефолт `issue(args=None)`); `guard.py` передаёт `args=None`, `BecVerifier` пропускает проверку при пустом хеше. Угроза T09.

**Чтение H2.** Без `step_args_hashes` per-step привязки нет: любые аргументы на любом шаге проходят. Якорь: `sequence_guard.py::_continue_session` сверяет только `f"tool_call:{tool_name}"` с `next_action`. Угрозы T28, T29.

**Чтение H3–H4.** С привязкой смена аргументов и короткий список отвергаются. Это спецификация патча IL01b, доказанная до его внесения.

**Практическая ценность.** H1 и H2 — не декларации о недостатках, а теоремы. Их можно показать внешнему аудитору вместо слов «есть нюансы».

### I1–I3. Транспорт

```coq
Lemma nonretry_stops_immediately : forall fuel rs,
  deliver (S fuel) (ST_NonRetry :: rs) = NotDelivered.

Lemma delivered_requires_ok : forall fuel rs,
  deliver fuel rs = Delivered -> In ST_Ok rs.

Lemma all_retry_exhausted : forall fuel,
  deliver fuel (repeat ST_Retry fuel) = NotDelivered.
```

**Чтение.** Non-retryable 4xx не ретраится; доставка требует успешного ответа; исчерпание попыток даёт недоставку.

**Якорь.** `control.py::_post_with_retry`: `if 400 <= code < 500 and code != 429: raise` (немедленно); `_RETRY_DELAYS = (0.1, 0.2, 0.4, 0.8, 1.6)`; после цикла — `raise ControlChannelError`.

**Тест-корроборация.** `test_identity_control.py::TestControlChannelRetry::test_4xx_non_retryable`, `::test_exhausted_raises`, `::test_retry_on_5xx_then_success`; `TestControlChannelNetwork::test_network_error_retries_then_raises`.

### I4. ABSTAIN: транспорт против эффекта

```coq
Definition action_blocks_signing (a : ControlAction) : bool :=
  match a with
  | CA_Halt => true | CA_Isolate => true
  | CA_Abstain => true | CA_Degrade => false
  end.

Definition abstain_mapping (as_degrade : bool) : ControlAction :=
  if as_degrade then CA_Degrade else CA_Abstain.

Theorem abstain_as_degrade_does_not_block :
  action_blocks_signing (abstain_mapping true) = false.

Theorem abstain_direct_blocks :
  action_blocks_signing (abstain_mapping false) = true.

Definition abstain_endpoint : list HttpStatus := [ST_Ok].

Lemma abstain_deliverable : deliver 1 abstain_endpoint = Delivered.

Theorem delivered_not_sufficient_for_blocking :
  exists a rs, deliver 1 rs = Delivered /\ action_blocks_signing a = false.
```

**Чтение.** Endpoint существует и отвечает 200 (`app.py::control_command` принимает `"abstain"`, ставит `_stop_requested := True`, возвращает `ControlResponse`). Но enforcer по умолчанию отображает ABSTAIN в `degrade`, который подпись не блокирует. Доставка и эффект — разные свойства.

**Якорь конфигурации.** `enforcer.py::__init__(…, abstain_as_degrade: bool = True)`; `oracle_service.py::_enforce` конструирует `OracleEnforcer(channel=…, audit_service=…)` **без переопределения флага**. HTTP-путь всегда degrade.

**Тест-корроборация.** `test_oracle_enforcer.py::TestMapAction::test_map[ABSTAIN-degrade]`, `::test_abstain_as_abstain_when_flag_off`; `TestEnforcerDispatch::test_abstain_degrades_week3`.

**Историческая правка.** Ранняя версия файла содержала `abstain_endpoint := [ST_NonRetry]` и `abstain_never_delivered` — посылка 404 была опровергнута `app.py`. Удалена.

### I5. Требование, не теорема

```coq
Definition enforcer_fail_closed
    (sanction : Delivery) (signing_allowed : bool) : Prop :=
  sanction = NotDelivered -> signing_allowed = false.
```

**Статус.** `Definition`, не `Theorem`. Код выполняет требование: `SanctionGate` фиксирует `FAILED`/`BLOCKED`, `GuardedSigner` передаёт `sanction_ok` в `GuardVM.check`, отказ — до nonce. C1–C4 сняты: `FAILED/BLOCKED` не истекают, `guard()` сериализует запись и подпись, Redis даёт cross-process, `build_runtime`/`gate_from_env` связывают AIA и Oracle. E261.

---

## 8. Реестр обязательств

Обязательство — условие, при котором теорема начинает говорить о продукте. Типы: **код** (снимается изменением реализации), **модель** (требует расширения Coq), **док** (требует явной оговорки), **граница** (не снимается принципиально).

### A. Антецеденты, снимаемые кодом

| ID | Обязательство | Теорема | Условие снятия | Статус |
|---|---|---|---|---|
| **OB-01** | `sp_requires_verdict = true` | `IL_Mediated_Authority`, `_FailClosed`, `_NoDup` | Проверка вердикта **внутри** процесса подписанта; `KeyStore.sign()` не производит подпись без `ALLOW` | **снято продуктом** (`GuardedSigner`, 9/9 tests); guard-down/конкурентность/payload — вне теоремы |
| OB-02 | `aia_well_formed` в рантайме | `aia_issue_kid_in_keyset`, `IL_Sign` | Конструктор AIA отвергает пустой набор и отсутствующий primary | снято чтением `aia.py`; не верифицировано |
| OB-03 | `ILInit` при старте | все `ILReachableP` | Пустые логи при инициализации | снято тривиально; рестарт не моделирован → OB-34 |
| OB-04 | `action_blocks_signing CA_Abstain = true` | `abstain_direct_blocks` | `app.py` ставит `_stop_requested` | снято чтением `app.py` |
| OB-05 | `action_blocks_signing CA_Degrade = false` | `abstain_as_degrade_does_not_block` | degrade → corrective prompt, агент продолжает | снято; тест `test_degrade_sets_prompt` |
| OB-06 | `abstain_endpoint = [ST_Ok]` | `abstain_deliverable` | Роут принимает `abstain`, возвращает 200 | снято чтением `app.py` |

**OB-01 снят продуктом (2026-11-24).** `GuardedSigner.sign_guarded` — единственный путь к ключу; `GuardVM.check` и `KeyStore.sign` под одним локом; отказ — `SignatureRefused`. 9 тестов зелёные. Остаются вне теоремы: падение процесса гейта, конкурентность, привязка payload (`payload_sha256`).

### B. Абстракции модели

| ID | Обязательство | Что абстрагировано | Тип |
|---|---|---|---|
| OB-07 | `bec_crypto_ok : bool` | Ed25519 verify как чёрный ящик | граница (криптография не верифицируется здесь) |
| OB-08 | `Hash := nat` | инъективность hex→nat; коллизии вне модели | док |
| OB-09 | `key_confined` | классификация backend, не аттестация железа | док |
| OB-10 | **закрыто** | `TimeUS := nat`, микросекунды UTC | — |
| OB-11 | **закрыто в Coq** | IL09: `Nat.ltb now exp`; Python — OB-29 | — |
| OB-12 | `deliver 0 rs` допустим | Python `max_attempts = max(1, …)` ≥ 1; модель шире кода | док (безвредно) |

### C. PRE-состояния: теоремы, которые станут ложными

| ID | Теорема | Инвалидируется | Действие |
|---|---|---|---|
| OB-13 | `aia_remove_primary_is_head_not_sorted_min` | E18 (`sorted(...)`) | маркер PRE; переписать в коммите E18 |
| OB-14 | `no_grace_without_retired` | E17 (`_retired` + `grace_sec`) | маркер PRE; переписать в коммите E17 |
| OB-15 | `no_step_binding_accepts_any` | IL01b (`step_args_hashes`) | маркер PRE |
| OB-16 | `unbound_context_accepts_any` | IL01a + IL02 | маркер PRE |
| OB-17 | **закрыто** | `bec_invalid_at_boundary` + `bec_consent_agree` | — |
| OB-18 | `abstain_as_degrade_does_not_block` | флаг `abstain_as_degrade=False` | остаётся истинной как факт о week3-конфигурации; пометить условие |

Без маркеров файл через месяц будет содержать доказанные утверждения, ложные о текущем коде. Это тот же класс ошибки, который закрыт правилом «нет строки — нет числа».

### D. Структурные пробелы покрытия

| ID | Пробел | Следствие | Тип |
|---|---|---|---|
| OB-19 | **закрыто (safety)** | `TemporalRefinement.v`: трассы, step simulation, safety на каждом шаге; liveness/fairness — OB-33 | модель |
| OB-33 | **закрыто (условно)** | `Liveness.v`: без fairness liveness ложна (stutter-контрпример); при `FairGuardDown` достигается guard-down; после него mediated-подписей нет |
| OB-20 | семантика Solidity не моделирована | утверждение о гейте, не о контракте; цепочка не terminaет в EVM | модель (KEVM / Certora) |
| OB-21 | адресация (сессия, тенант) отсутствует в части I | IL06 / IL08 невыразимы в модели | модель |
| OB-22 | **закрыто без оговорок** | `SanctionGate` + `GuardVM.sanction_ok` + `GuardedSigner`; C1–C4 сняты 25.11.2026 (WP1–WP4 `PLAN_OB22_CAVEATS.md`): FAILED/BLOCKED не истекают (TTL только DELIVERED; recovery — явный `clear` + аудит), `RedisSanctionGate` cross-process fail-closed, `guard()`-линеаризация check+sign, wiring env opt-in (`gate_from_env`) + `build_runtime` (es_monitor `524f60a`, `d57ad2d`); 2582 full tests. TTL-оговорка была Python-свойством, не Coq-теоремой (`SanctionGate.v` — Definition) | `PATCH_OB22_SANCTION_GATE.md`, `PLAN_OB22_CAVEATS.md` |
| OB-23 | отзыв BEC не моделируется | мандат живёт до TTL; отзыв невозможен | код (новое поле) + модель |
| OB-24 | MEV внутри объявленного допуска | полоса допуска = бюджет извлечения; не сужается | граница |

### E. Композиционные пробелы

Найдены чтением скомпилированного файла. Части доказаны по отдельности, но не соединены.

| ID | Пробел | Статус | Основание |
|---|---|---|---|
| OB-25 | `aia`, `signer`, `guard_ok` константны | **закрыто частично** | `IL_Rotate`, `IL_GuardDown` добавлены. `signer` остаётся константой (`ILNext_signer`) → смена политики в рантайме — **OB-34** |
| OB-26 | часть B не композирует с G | **закрыто** | `IL_Rotate_grows_keys` через `aia_add_monotone_kids` |
| OB-27 | `verify_trace` ↔ `conforms` | **закрыто** | `verify_trace_iff_conforms` + `verify_trace_iff_conforms_step` |
| OB-28 | санкция на границе подписи | **закрыто** | `not_delivered_no_sign`, `gate_satisfies_enforcer_fail_closed`, `blocking_sanction_no_sign` |
| OB-34 | `signer` константен вдоль всех переходов | **закрыто (ужесточение)** | `IL_PolicyHarden` false→true; downgrade не моделирован |
| OB-35 | `GatedNext` использует `signing_allowed`, а не `gate_open` | **закрыто** | `GatedNext a` использует `gate_open` для Sign и Bypass; `gated_blocking_no_sign` |

---

## 9. Отображение на claims архитектуры §5.6

| Claim | Теоремы | Обязательства до снятия |
|---|---|---|
| Intent-fidelity | `IL_Mediated_Authority` + `tx_authority` | OB-22 |
| Fail-closed на пути подписи | `IL_Mediated_FailClosed` | OB-01 |
| Защита от replay | `IL_Mediated_NoDup` | OB-01 |
| Необходимость границы подписи | три `IL_Bypass_breaks_*` | нет — доказана безусловно |
| DoS-устойчивость kid lookup | `unknown_kid_no_crypto` | OB-07 |
| Nonce не сгорает при отказе | `nonce_only_after_all_prior`, `context_mismatch_no_nonce` | нет |
| Grace сохраняет in-flight мандаты | `aia_add_monotone_kids` | OB-26 |
| Отзыв немедленный | `aia_remove_revokes`, `no_grace_without_retired` | OB-14 (PRE) |
| Конфигурация ABSTAIN критична | `abstain_as_degrade_does_not_block`, `abstain_direct_blocks` | OB-18 |
| Транспорт ≠ эффект санкции | `delivered_not_sufficient_for_blocking` | нет |

Две строки без обязательств — «необходимость границы» и «транспорт ≠ эффект» — это готовые к внешнему предъявлению результаты. Остальные требуют оговорки.

---

## 10. Воспроизведение

```bash
# сборка проекта: 49 модулей src + 13 bridge = 62 (51 файл src, 2 legacy Protocols вне сборки)
cd ~/coq-bridge && make -j4

# отдельный файл
coqc -Q src CognitiveShadow src/Ethics/IntentPreservation.v

# счёт утверждений
grep -cE "^(Lemma|Theorem|Corollary)" src/Ethics/IntentPreservation.v

# проверка отсутствия Admitted / axiom
grep -nE "Admitted|^\s*Axiom|^\s*Parameter" src/Ethics/IntentPreservation.v
# ожидание: пусто

# инвентарь аксиом конкретного файла
coqtop -Q src CognitiveShadow -batch \
  -l src/Ethics/IntentPreservation.v -e "Print Assumptions IL_Mediated_Authority."
```

Последняя команда — обязательная перед любым внешним предъявлением. `Print Assumptions` покажет, опирается ли теорема на что-то помимо stdlib и проектных определений.

---

## 11. Правки реестра

| ID | Было | Станет |
|---|---|---|
| E60a | Coq-модули (`src/`) | 51 файл; в сборке 49; `.vo` — 49 (плюс 13 bridge = 62) |
| E220 | bridge (`tla-spec/CoqTLA_*.v`) | 13 файлов, 59 утверждений, 0 Admitted |
| E61a | Ethics 11, 0 Admitted | **15** модулей `src/Ethics/*.v`, 0 Admitted |
| E231 (новый) | — | `IntentPreservation.v`: **60** утверждений, 0 Admitted. Три свойства при политике подписанта + три контрпримера; ротация и падение гейта моделированы |
| E232 (новый) | — | `SanctionGate.v`: **12** утверждений, 0 Admitted. Санкция на границе; гейт удовлетворяет `enforcer_fail_closed`; `gate_open`; blocking-санкция не останавливает bypass |
| E233 (новый) | — | `TemporalRefinement.v`: **13** утверждений. Условный refinement на `pol_mediated`; абстракция запрещает повтор nonce (`Abs_rejects_duplicate`) |
| E234 (новый) | — | `Liveness.v`: **6** утверждений. Без fairness liveness ложна; при `FairGuardDown` достигается guard-down; после него mediated-подписей нет |
| L26 (новый) | — | `IL_Rotate`/`IL_GuardDown` моделируют ротацию и отказ гейта; `signer` константен (OB-34) |
| L27 (новый) | — | закрыто: `verify_trace_iff_conforms`, `verify_trace_iff_conforms_step` |
| L28 (новый) | — | BEC не моделирует отзыв; только истечение срока (OB-23) |

Архитектура §2.3: «61 модуль (48 + 13)».

---

## 12. Что документ утверждает

**Утверждает.** 56 утверждений доказаны, `Admitted` нет, компиляция подтверждена. Три свойства безопасности выполняются при явной гипотезе о подписанте; необходимость гипотезы показана контрпримерами на достижимых состояниях. Четыре дыры реализации формализованы как теоремы, а не как описания.

**Не утверждает.** Что гипотеза о подписанте выполнена в коде. Что модель покрывает рестарт. Что доказательство распространяется на контракт. Что MEV предотвращается. Что отзыв мандата возможен.

**Ближайшее по приоритету:** маркеры PRE из группы C. OB-22 закрыт **без оговорок** (C1–C4 сняты 25.11.2026, WP1–WP4 + wiring; см. строку OB-22 и HANDOFF в es_monitor).