#!/usr/bin/env bash
set -u
cd /mnt/d/finaction-guard || exit 1
export SOFTHSM2_CONF=/tmp/softhsm2.conf
export FINACTION_TEST_PKCS11_MODULE=/usr/lib/softhsm/libsofthsm2.so
export FINACTION_TEST_PKCS11_TOKEN=t3
export FINACTION_TEST_PKCS11_PIN=123456
PYTHONPATH=src python3 -m pytest tests/test_pkcs11_provider.py -q -p no:cacheprovider --tb=long -x 2>&1 | grep -A 25 "ERROR at setup" | head -40
