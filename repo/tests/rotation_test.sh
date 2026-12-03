#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# rotation_test.sh: de qué depende la rotación rutinaria de llaves de docs/release/key-rotation.md,
# solo con llaves desechables. Se ejecuta en tlania/deb-build:13 como el usuario de compilación:
#   sudo docker run --rm -v "$PWD:/src/tlania-distro:ro" tlania/deb-build:13 \
#       bash /src/tlania-distro/repo/tests/rotation_test.sh
# Casos: un llavero con A+B acepta InRelease firmado por A y por B (el traslape); un llavero
# con solo A rechaza B; una subllave de firma pasada su expiración ya no puede firmar.
# Observado (apt 3.0.4 / sqv 1.3.0): apt aún acepta un InRelease firmado mientras la
# subllave era válida, incluso después de que la subllave expiró (la validez se verifica al momento de la firma). El
# fallo que evita el plazo de rotación es, por tanto, que CI ya no pueda firmar: ninguna nueva
# publicación, ningún rollback, ninguna promoción, porque todas ellas vuelven a firmar Release.
set -u
here=$(cd "$(dirname "$0")" && pwd)
top=$(cd "$here/../.." && pwd)
# shellcheck source=repo/tests/lib.sh
. "$here/lib.sh"
pub=$top/repo/publish.sh
if [ ! -f "$pub" ]; then
    bad "repo/publish.sh exists"
    summary; exit 1
fi

W=$(mktemp -d)
echo "scratch: $W"
read -r APRI ASUB < <(gen_key "$W/a" "$W/pass")
read -r BPRI BSUB < <(gen_key "$W/b" "$W/pass")
GNUPGHOME=$W/a gpg --export "$APRI" > "$W/A.pgp"
GNUPGHOME=$W/b gpg --export "$BPRI" > "$W/B.pgp"
cat "$W/A.pgp" "$W/B.pgp" > "$W/AB.pgp"

mk_fixture "$W/in" tlania-fx-a 1.0
subkey_home "$W/a" "$W/pass" "$ASUB" "$W/a-sub"
GNUPGHOME=$W/a-sub TLANIA_FIRST_RELEASE=true TLANIA_APTLY_ROOT=$W/aptly TLANIA_PUBLISH_ROOT=$W/treeA TLANIA_SIGNING_KEY_FPR=$ASUB \
    TLANIA_PASSPHRASE_FILE=$W/pass TLANIA_KEYRING=$W/AB.pgp "$pub" testing r1 "$W/in" > "$W/publish.log" 2>&1 \
    || { bad "publish.sh with key A"; tail -20 "$W/publish.log"; summary; exit 1; }
ok "publish.sh with key A (keyring A+B on the site)"

# resign <tree> <home> <fpr> [faked-epoch]: firma de nuevo cada suite con otra llave
resign() {
    local tree=$1 home=$2 fpr=$3 at=${4:-} faked=() d
    [ -n "$at" ] && faked=(--faked-system-time "${at}!")
    for d in "$tree"/debian/dists/*/; do
        rm -f "$d/InRelease" "$d/Release.gpg"
        GNUPGHOME=$home gpg --batch -q "${faked[@]}" --pinentry-mode loopback --passphrase-file "$W/pass" \
            --digest-algo SHA512 --local-user "${fpr}!" --clearsign -o "$d/InRelease" "$d/Release" 2>/dev/null || return 1
        GNUPGHOME=$home gpg --batch -q "${faked[@]}" --pinentry-mode loopback --passphrase-file "$W/pass" \
            --digest-algo SHA512 --local-user "${fpr}!" --armor --detach-sign -o "$d/Release.gpg" "$d/Release" 2>/dev/null || return 1
    done
}
cp -a "$W/treeA" "$W/treeB"
resign "$W/treeB" "$W/b" "$BSUB" || bad "sign with key B"

try() { # <descripción> <expect ok|fail> <tree> <keyring>
    local d=$1 want=$2 env=$W/apt-$RANDOM
    apt_env "$env" "file://$3/debian" "$4"
    if apt_update "$env"; then got=ok; else got=fail; fi
    if [ "$got" = "$want" ]; then ok "$d"; else bad "$d (apt-get update: $got)"; sed 's/^/    /' "$env/update.log"; fi
}
try "keyring A+B accepts InRelease signed by A" ok "$W/treeA" "$W/AB.pgp"
try "keyring A+B accepts InRelease signed by B" ok "$W/treeB" "$W/AB.pgp"
try "keyring A rejects InRelease signed by B" fail "$W/treeB" "$W/A.pgp"
try "keyring B rejects InRelease signed by A" fail "$W/treeA" "$W/B.pgp"

# subllave de firma expirada: creada hace 10 días con una subllave de 2 días, el árbol firmado mientras
# aún era válida (día 1); hoy la subllave está expirada
now=$(date +%s)
t0=$((now - 10 * 86400))
read -r CPRI CSUB < <(gen_key "$W/c" "$W/pass" 2d "$t0")
GNUPGHOME=$W/c gpg --export "$CPRI" > "$W/C.pgp"
cp -a "$W/treeA" "$W/treeC"
if resign "$W/treeC" "$W/c" "$CSUB" "$((t0 + 86400))"; then ok "subkey C signs while valid (faked time)"; else bad "subkey C signs while valid"; fi
if GNUPGHOME=$W/c gpg --batch -q --pinentry-mode loopback --passphrase-file "$W/pass" --local-user "${CSUB}!" \
       --clearsign -o "$W/now.asc" "$W/treeC/debian/dists/tlania-13-testing/Release" 2>/dev/null; then
    bad "an expired subkey cannot sign any more"
else
    ok "an expired subkey cannot sign any more (gpg: unusable secret key)"
fi
try "apt-get update still accepts a tree signed before the subkey expired (sqv: validity at signature time)" ok "$W/treeC" "$W/C.pgp"
GNUPGHOME=$W/c TLANIA_FIRST_RELEASE=true TLANIA_APTLY_ROOT=$W/aptlyC TLANIA_PUBLISH_ROOT=$W/treeC2 TLANIA_SIGNING_KEY_FPR=$CSUB \
    TLANIA_PASSPHRASE_FILE=$W/pass TLANIA_KEYRING=$W/C.pgp "$pub" testing r1 "$W/in" > "$W/expired.log" 2>&1
rc=$?
if [ $rc -ne 0 ] && [ ! -e "$W/treeC2/debian" ]; then ok "publish.sh with an expired subkey stops before writing anything"
else bad "publish.sh with an expired subkey stops before writing anything (rc=$rc)"; fi

for h in a b c a-sub; do GNUPGHOME=$W/$h gpgconf --kill all 2>/dev/null; done
summary
