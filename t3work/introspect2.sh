#!/usr/bin/env bash
set -u
export SOFTHSM2_CONF=/tmp/softhsm2.conf
python3 - <<PY
import inspect, pkcs11
print(inspect.getsource(pkcs11.Session.generate_keypair))
print("---")
print(inspect.signature(pkcs11.Token.open))
print("---")
print(inspect.getsource(pkcs11.Token.generate_keypair)[:800])
PY
