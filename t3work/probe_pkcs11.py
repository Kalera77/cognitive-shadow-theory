"""Probe: Ed25519 keypair + sign/verify through SoftHSM via python-pkcs11."""

import pkcs11
from pkcs11 import Attribute, Mechanism

MODULE = "/usr/lib/softhsm/libsofthsm2.so"
PIN = "123456"
LABEL = "t3-audit"

lib = pkcs11.lib(MODULE)
try:
    token = lib.get_token(token_label="t3")
except pkcs11.TokenNotPresent:
    token = None
if token is None:
    raise SystemExit("no token")

with token.open(user_pin=PIN) as session:
    # Ed25519 OID 1.3.101.112 DER
    params = lib.to_byte_array(bytes.fromhex("06032b6570"))
    public, private = session.generate_keypair(
        Mechanism.EC_EDWARDS_KEY_PAIR_GEN,
        {
            Attribute.EC_PARAMS: params,
            Attribute.LABEL: LABEL,
            Attribute.ID: b"\x01",
            Attribute.VERIFY: True,
            Attribute.TOKEN: True,
        },
        {
            Attribute.LABEL: LABEL,
            Attribute.ID: b"\x01",
            Attribute.SIGN: True,
            Attribute.SENSITIVE: True,
            Attribute.EXTRACTABLE: False,
            Attribute.TOKEN: True,
        },
    )
    signature = private.sign(b"hello", mechanism=Mechanism.EDDSA)
    print("sig_len", len(signature))
    print("verify", public.verify(b"hello", signature, mechanism=Mechanism.EDDSA))
    print("pub_ec_point", bytes(public[Attribute.EC_POINT]).hex())
    print("pub_value", bytes(public[Attribute.VALUE]).hex()[-64:])
    try:
        print("private extractable", private[Attribute.EXTRACTABLE])
        print("private value", bytes(private[Attribute.VALUE]).hex())
    except Exception as exc:  # noqa: BLE001
        print("private value blocked:", type(exc).__name__)
