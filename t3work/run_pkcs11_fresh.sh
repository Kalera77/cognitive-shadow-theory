#!/usr/bin/env bash
set -u
rm -rf /tmp/hsm && mkdir -p /tmp/hsm/tokens
printf "directories.tokendir = /tmp/hsm/tokens\nobjectstore.backend = file\nlog.level = ERROR\n" > /tmp/hsm.conf
export SOFTHSM2_CONF=/tmp/hsm.conf
softhsm2-util --init-token --free --label hsm --so-pin 123456 --pin 123456 2>&1 | tail -1
python3 -c "import pkcs11; lib=pkcs11.lib(\"/usr/lib/softhsm/libsofthsm2.so\"); t=lib.get_token(token_label=\"hsm\"); print(\"plain ok\", t)" 2>&1 | tail -3
