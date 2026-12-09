#!/usr/bin/env bash
cd /mnt/d/finaction-guard || exit 1
export SOFTHSM2_CONF=/tmp/softhsm2.conf
python3 -c "import pkcs11; pkcs11.lib(\"/usr/lib/softhsm/libsofthsm2.so\"); print(\"plain ok\")" 2>&1 | tail -2
PYTHONPATH=src python3 -c "import pkcs11; import finaction_guard.core.pkcs11_provider; pkcs11.lib(\"/usr/lib/softhsm/libsofthsm2.so\"); print(\"after-import ok\")" 2>&1 | tail -3
PYTHONPATH=src python3 -c "import pytest; import pkcs11; pkcs11.lib(\"/usr/lib/softhsm/libsofthsm2.so\"); print(\"pytest-import ok\")" 2>&1 | tail -3
