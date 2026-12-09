#!/usr/bin/env bash
set -u
export SOFTHSM2_CONF=/tmp/softhsm2.conf
python3 - <<PY
import pkcs11
from pkcs11 import Attribute, KeyType, Mechanism
lib = pkcs11.lib("/usr/lib/softhsm/libsofthsm2.so")
token = lib.get_token(token_label="t3")
with token.open(user_pin="123456", rw=True) as s:
    pub, priv = s.generate_keypair(
        KeyType.EC_EDWARDS,
        id=b"\\x03", label="t3-audit3", store=True,
        mechanism=Mechanism.EC_EDWARDS_KEY_PAIR_GEN,
        public_template={Attribute.EC_PARAMS: bytes.fromhex("06032b6570"), Attribute.VERIFY: True},
        private_template={Attribute.SIGN: True, Attribute.SENSITIVE: True, Attribute.EXTRACTABLE: False},
    )
    sig = priv.sign(b"hello", mechanism=Mechanism.EDDSA)
    print("sig_len", len(sig))
    print("verify", pub.verify(b"hello", sig, mechanism=Mechanism.EDDSA))
    print("ec_point", bytes(pub[Attribute.EC_POINT]).hex())
    try:
        print("priv_extract", bytes(priv[Attribute.VALUE]).hex())
    except Exception as exc:
        print("priv blocked:", type(exc).__name__)
PY
