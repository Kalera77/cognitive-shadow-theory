#!/usr/bin/env bash
set -u
export SOFTHSM2_CONF=/tmp/softhsm2.conf
python3 - <<PY
import inspect, pkcs11
from pkcs11 import Mechanism, KeyType, Attribute
print("version:", getattr(pkcs11, "__version__", "?"))
print([m for m in dir(Mechanism) if "EDWARD" in m or "EDDSA" in m])
print([k for k in dir(KeyType) if "EDWARD" in k or "EC" in k])
print(inspect.signature(pkcs11.Session.generate_keypair))
print(inspect.signature(pkcs11.Session.open))
print(str(pkcs11.__file__))
PY
