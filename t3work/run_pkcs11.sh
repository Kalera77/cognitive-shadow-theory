#!/usr/bin/env bash
set -u
export SOFTHSM2_CONF=/tmp/softhsm2.conf
mkdir -p /tmp/softhsm/tokens
printf "directories.tokendir = /tmp/softhsm/tokens\nobjectstore.backend = file\nlog.level = ERROR\n" > /tmp/softhsm2.conf
if ! softhsm2-util --show-slots 2>/dev/null | grep -q "Label: *t3"; then
  softhsm2-util --init-token --free --label t3 --so-pin 123456 --pin 123456
fi
python3 /mnt/d/cognitive-shadow-theory/t3work/probe_pkcs11.py
