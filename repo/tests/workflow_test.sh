#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# workflow_test.sh: verificaciones estáticas de higiene de .github/workflows/release.yml. Sin red,
# sin docker: solo bash, grep y awk.
#   bash repo/tests/workflow_test.sh [path-to-release.yml]
set -u
here=$(cd "$(dirname "$0")" && pwd)
top=$(cd "$here/../.." && pwd)
# shellcheck source=repo/tests/lib.sh
. "$here/lib.sh"
wf=${1:-$top/.github/workflows/release.yml}
if [ ! -f "$wf" ]; then
    bad ".github/workflows/release.yml exists"
    summary; exit 1
fi

# annotate: "<job>\t<número-de-paso>\t<línea>" por cada línea bajo jobs: (job = clave de 2 espacios,
# paso = cada elemento "- " a 6 espacios); las líneas anteriores a jobs: reciben el job "-"
ann=$(awk '
    /^jobs:/ {in_jobs = 1; job = "-"; step = 0; next}
    /^[^ #]/ {in_jobs = 0; job = "-"}
    in_jobs && /^  [A-Za-z0-9_-]+:[ ]*$/ {job = $1; sub(":", "", job); step = 0}
    in_jobs && /^      - / {step++}
    {printf "%s\t%d\t%s\n", (in_jobs ? job : "-"), step, $0}' "$wf")
code=$(grep -vE '^\s*#' "$wf")

# 1. cada acción fijada a un SHA de commit completo
uses=$(grep -E '^\s*(- )?uses:' "$wf")
unpinned=$(echo "$uses" | grep -vE 'uses:\s*[A-Za-z0-9_.-]+/[A-Za-z0-9_./-]+@[0-9a-f]{40}(\s|$)')
if [ -n "$uses" ] && [ -z "$unpinned" ]; then ok "every uses: is pinned to a 40-hex commit SHA"
else bad "every uses: is pinned to a 40-hex commit SHA"; echo "$unpinned"; fi
for a in 'actions/checkout@11d5960a326750d5838078e36cf38b85af677262' 'actions/upload-artifact@ea165f8d65b6e75b540449e92b4886f43607fa02'; do
    if grep -q "uses: ${a%@*}@" "$wf" && ! grep -q "uses: $a" "$wf"; then bad "${a%@*} uses the SHA reviewed in tlania-release"
    else ok "${a%@*} (if used) uses the SHA reviewed in tlania-release"; fi
done

# 2. permissions de nivel superior: contents: read
if awk '/^permissions:/ {p = 1; next} p && /^[^ ]/ {p = 0} p && /^  contents: read/ {f = 1} END {exit !f}' "$wf" \
   && ! grep -qE '^permissions:\s*(write-all|read-all)' "$wf"; then ok "top-level permissions: contents: read"
else bad "top-level permissions: contents: read"; fi
if ! awk '/^permissions:/ {p = 1; next} p && /^[^ ]/ {p = 0} p && /write/ {f = 1} END {exit !f}' "$wf"; then
    ok "no write scope at top level"; else bad "no write scope at top level"; fi

# 3. disparadores: solo workflow_dispatch
trig=$(awk '/^on:/ {o = 1; next} o && /^[^ ]/ {o = 0} o && /^  [a-z_]+:/ {t = $1; sub(":", "", t); print t}' "$wf")
if [ "$trig" = workflow_dispatch ]; then ok "only trigger is workflow_dispatch"; else bad "only trigger is workflow_dispatch (got: ${trig//$'\n'/ })"; fi
for t in pull_request pull_request_target push schedule workflow_run; do
    if echo "$code" | grep -qE "^\s*$t:"; then bad "no $t trigger"; else ok "no $t trigger"; fi
done
for i in tag channel dry_run; do
    if awk -v i="$i" '/^    inputs:/ {p = 1; next} p && $1 == i ":" {f = 1} END {exit !f}' "$wf"; then ok "input $i declared"
    else bad "input $i declared"; fi
done
if awk '/^      dry_run:/ {p = 1; next} p && /^      [a-z_]+:/ {p = 0} p && /default: true/ {f = 1} END {exit !f}' "$wf"; then
    ok "dry_run defaults to true"; else bad "dry_run defaults to true"; fi

# 4. secretos: los de firma solo en el job publish; cada secreto en exactamente un job permitido
sec_lines=$(echo "$ann" | awk -F'\t' '$3 ~ /secrets\./ && $3 !~ /^\s*#/')
bad_sign=$(echo "$sec_lines" | awk -F'\t' '$3 ~ /TLANIA_SIGNING_/ && $1 != "publish"')
if echo "$sec_lines" | grep -q TLANIA_SIGNING_KEY && [ -z "$bad_sign" ]; then ok "signing secrets referenced only in job publish"
else bad "signing secrets referenced only in job publish"; echo "$bad_sign"; fi
other=$(echo "$sec_lines" | awk -F'\t' '
    $3 ~ /TLANIA_SIGNING_/ {next}
    $3 ~ /TLANIA_ARTIFACTS_TOKEN/ && $1 == "collect" {next}
    $3 ~ /TLANIA_REPO_DEPLOY_KEY/ && $1 == "deploy" {next}
    {print}')
if [ -z "$other" ]; then ok "every other secret is used only in its one job (artifacts token: collect, deploy key: deploy)"
else bad "every other secret is used only in its one job"; echo "$other"; fi
if echo "$ann" | awk -F'\t' '$1 == "-" && $3 ~ /secrets\./ {f = 1} END {exit !f}'; then bad "no secret at workflow level"; else ok "no secret at workflow level"; fi
if echo "$code" | grep -q 'secrets: inherit'; then bad "no secrets: inherit"; else ok "no secrets: inherit"; fi

# 5. sin omisión de firma, sin trazado del shell, sin registro de depuración
if echo "$code" | grep -qE -- '--skip-signing|-skip-signature'; then bad "no --skip-signing / -skip-signature"; else ok "no --skip-signing / -skip-signature"; fi
if echo "$code" | grep -qE 'set -[a-wyz]*x|set -o xtrace|bash -x|sh -x|ACTIONS_STEP_DEBUG|ACTIONS_RUNNER_DEBUG'; then
    bad "no set -x / xtrace / step debug anywhere"; else ok "no set -x / xtrace / step debug anywhere"; fi
if echo "$ann" | awk -F'\t' '$1 == "publish" && $3 ~ /set \+x/ {f = 1} END {exit !f}'; then ok "the key import step says set +x"
else bad "the key import step says set +x"; fi

# 6. manejo de la llave en el job publish
pubj=$(echo "$ann" | awk -F'\t' '$1 == "publish" {print $3}')
# shellcheck disable=SC2016 # literal $TLANIA_SIGNING_KEY as written in the workflow
if echo "$pubj" | grep -qE 'TLANIA_SIGNING_KEY"? *\| *gpg .*--import|gpg .*--import.*<<< *"\$TLANIA_SIGNING_KEY"'; then
    ok "signing key imported from the secret through stdin"; else bad "signing key imported from the secret through stdin"; fi
if echo "$pubj" | grep -q 'environment: release'; then ok "job publish runs in environment release"; else bad "job publish runs in environment release"; fi
if echo "$pubj" | grep -qE 'image: .*@sha256:[0-9a-f]{64}'; then ok "job publish container pinned by digest"; else bad "job publish container pinned by digest"; fi
if echo "$pubj" | grep -q 'digest-algo SHA512'; then ok "job publish writes the SHA-512 gpg.conf lines"; else bad "job publish writes the SHA-512 gpg.conf lines"; fi
if echo "$pubj" | grep -q 'check-key.sh'; then ok "job publish runs repo/check-key.sh before signing"; else bad "job publish runs repo/check-key.sh before signing"; fi
fpr=$(grep -oE 'F612 *2142 *67D8 *87A1 *4FCB *03FA *8FB5 *7350 *DD0C *F4F7' "$top/docs/release/key-rotation.md" | head -1 | tr -d ' ')
if [ -n "$fpr" ] && echo "$code" | grep -q "SIGNING_SUBKEY: $fpr"; then ok "pinned subkey fingerprint = key-rotation.md ($fpr)"
else bad "pinned subkey fingerprint = key-rotation.md"; fi
# paso de limpieza: el mismo paso contiene gpgconf --kill all, elimina el home y tiene if: always()
cl=$(echo "$ann" | awk -F'\t' '$1 == "publish" && $3 ~ /gpgconf --kill all/ {print $2; exit}')
if [ -n "$cl" ] && echo "$ann" | awk -F'\t' -v s="$cl" '$1 == "publish" && $2 == s && $3 ~ /if: always\(\)/ {f = 1} END {exit !f}'; then
    ok "cleanup step (gpgconf --kill all) has if: always()"; else bad "cleanup step (gpgconf --kill all) has if: always()"; fi
last=$(echo "$ann" | awk -F'\t' '$1 == "publish" {s = $2} END {print s}')
if [ -n "$cl" ] && [ "$cl" = "$last" ]; then ok "cleanup is the last step of job publish"; else bad "cleanup is the last step of job publish"; fi

# 7. alcance de escritura solo en el job deploy, que nunca se ejecuta en una ejecución de prueba
w=$(echo "$ann" | awk -F'\t' '$3 ~ /^\s+contents: write|^\s+pages: write|^\s+id-token: write/ {print $1}' | sort -u)
if [ -z "$w" ] || [ "$w" = deploy ]; then ok "write permissions appear only in job deploy"; else bad "write permissions appear only in job deploy ($w)"; fi
if echo "$ann" | awk -F'\t' '$1 == "deploy" && $2 == 0 && $3 ~ /^    if: .*dry_run/ {f = 1} END {exit !f}'; then
    ok "job deploy is skipped on dry runs"; else bad "job deploy is skipped on dry runs"; fi
if echo "$ann" | awk -F'\t' '$1 == "deploy" && $2 == 0 && $3 ~ /environment: release/ {f = 1} END {exit !f}'; then
    ok "job deploy runs in environment release"; else bad "job deploy runs in environment release"; fi

# 8. se rechaza stable mientras el producto es una alpha
if echo "$code" | grep -q 'alpha' && echo "$code" | grep -qE 'stable'; then ok "channel stable is refused for pre-releases"
else bad "channel stable is refused for pre-releases"; fi

# 9. el job verify instala tlania-release mediante apt: depende de ucf, que un debian:13 limpio
#    no tiene, así que "dpkg -i tlania-release_*.deb" lo deja sin configurar (hallado en la ejecución de prueba local)
verj=$(echo "$ann" | awk -F'\t' '$1 == "verify" {print $3}')
if echo "$verj" | grep -qE 'dpkg -i [^|;&]*tlania-release'; then bad "job verify does not dpkg -i tlania-release (Depends: ucf)"
else ok "job verify does not dpkg -i tlania-release (Depends: ucf)"; fi
if echo "$verj" | grep -qE 'apt-get install [^|;&]*/debs/tlania-release_'; then ok "job verify installs tlania-release with apt-get install ./file"
else bad "job verify installs tlania-release with apt-get install ./file"; fi

# 10. sin direcciones de laboratorio
if grep -qE '172\.16\.|192\.168\.' "$wf"; then bad "no lab address in the workflow"; else ok "no lab address in the workflow"; fi

# --- comportamiento de los pasos del release ----------------------------------------------------------
# Los scripts run: del workflow se extraen y se ejecutan contra comandos gh/git de relleno, de modo que
# lo que se verifica es el script que ejecuta GitHub, no una copia de él.
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# step_script <nombre del paso>: el bloque run: | de ese paso, sin sangría
step_script() {
    awk -v n="$1" '
        r { if ($0 ~ /^[ ]*$/) {print ""; next}
            match($0, /^ */); if (ind < 0) ind = RLENGTH
            if (RLENGTH < ind) exit
            print substr($0, ind + 1); next }
        f && /^ *- (name|uses):/ {exit}
        f && /^ +run: \|/ {r = 1; ind = -1; next}
        /^ *- name: / { s = $0; sub(/^ *- name: /, "", s); if (s == n) f = 1 }' "$wf"
}
# wf_env <name>: valor de una entrada env de nivel de workflow (valores entre comillas simples sin comillas)
wf_env() {
    awk -v n="$1" '/^env:/ {e = 1; next} e && /^[^ #]/ {e = 0}
        e && $1 == n ":" {v = $0; sub(/^[^:]*: */, "", v); gsub(/^'\''|'\''$/, "", v); print v; exit}' "$wf"
}

OWNER=$(wf_env OWNER)
TAG_RE=$(wf_env TAG_RE)
if [ "$OWNER" = tlaniapbx ]; then ok "workflow env OWNER is tlaniapbx (FX-41)"; else bad "workflow env OWNER is tlaniapbx (got '$OWNER')"; fi
if grep -oE 'github\.com/[A-Za-z0-9-]+/' "$wf" | grep -vqx 'github\.com/tlaniapbx/'; then bad "every github.com owner in the workflow is tlaniapbx (FX-41)"; else ok "every github.com owner in the workflow is tlaniapbx (FX-41)"; fi
if grep -qE '\b21 (code )?repositories' "$wf"; then bad "no '21 repositories' in the workflow (FX-43)"; else ok "no '21 repositories' in the workflow (FX-43)"; fi
check "the workflow names the 24 repositories" grep -qE '24 (code )?repositories' "$wf"
check "the artifacts token scope names tlania-theme" grep -q 'tlania-theme' "$wf"
check "the artifacts token scope names tlania-sounds-es-mx (FX-43)" grep -q 'tlania-sounds-es-mx' "$wf"
n=$(grep -vcE '^\s*(#|$)' "$top/repo/components.list")
if [ "$n" = 24 ]; then ok "repo/components.list lists 24 repositories"; else bad "repo/components.list lists 24 repositories (got $n)"; fi
if grep -vE '^\s*(#|$)' "$top/repo/components.list" | grep -qx tlania-theme; then ok "repo/components.list collects tlania-theme (web themes of the ISO)"; else bad "repo/components.list collects tlania-theme (web themes of the ISO)"; fi

# patrón del nombre de etiqueta
if [ -n "$TAG_RE" ]; then ok "workflow env TAG_RE is set"; else bad "workflow env TAG_RE is set"; fi
for t in v0.1.0-alpha.1 tlania-0.1.0-alpha.1-rc1 v1.2.3 v0.2.0-beta.2-rc3; do
    if [ -n "$TAG_RE" ] && [[ $t =~ $TAG_RE ]]; then ok "TAG_RE accepts release tag $t"; else bad "TAG_RE accepts release tag $t"; fi
done
for t in main debian13 HEAD el10-final pre-rename 0123456789abcdef0123456789abcdef01234567 0123abc \
         'v0.1.0;x' 'v0.1.0 ' refs/tags/v0.1.0 v0.1 '../v0.1.0'; do
    if [ -n "$TAG_RE" ] && ! [[ $t =~ $TAG_RE ]]; then ok "TAG_RE refuses '$t'"; else bad "TAG_RE refuses '$t'"; fi
done

# el paso inputs rechaza una etiqueta incorrecta y toda ref de tlania-distro que no sea main o una etiqueta de release
s=$W/inputs.sh
step_script 'Check inputs and the ref this workflow runs from' > "$s"
if [ -s "$s" ]; then ok "step 'Check inputs and the ref this workflow runs from' exists"
else bad "step 'Check inputs and the ref this workflow runs from' exists"; fi
inputs() { # <tag> <channel> <ref>
    env TAG="$1" CHANNEL="$2" RUN_REF="$3" TAG_RE="$TAG_RE" bash --noprofile --norc -eo pipefail "$s"
}
check "inputs: v0.1.0-alpha.1 from refs/heads/main accepted" inputs v0.1.0-alpha.1 testing refs/heads/main
check "inputs: run from a release tag of tlania-distro accepted" inputs v0.1.0-alpha.1 testing refs/tags/v0.1.0-alpha.1
refuse "inputs: run from another branch of tlania-distro refused" inputs v0.1.0-alpha.1 testing refs/heads/feature
refuse "inputs: run from a pull request ref refused" inputs v0.1.0-alpha.1 testing refs/pull/1/merge
refuse "inputs: run from a non-release tag of tlania-distro refused" inputs v0.1.0-alpha.1 testing refs/tags/el10-final
refuse "inputs: tag 'main' (a branch) refused" inputs main testing refs/heads/main
refuse "inputs: a commit SHA as tag refused" inputs 0123456789abcdef0123456789abcdef01234567 testing refs/heads/main
refuse "inputs: stable with an alpha tag refused (D21)" inputs v0.1.0-alpha.1 stable refs/heads/main
refuse "inputs: stable with a beta tag refused (D21)" inputs v0.1.0-beta.1 stable refs/heads/main
refuse "inputs: stable with a release candidate tag refused (D21)" inputs v0.1.0-rc1 stable refs/heads/main
check "inputs: stable with a final tag accepted (D21)" inputs v0.1.0 stable refs/heads/main
check "inputs: testing with a beta tag accepted" inputs v0.1.0-beta.1 testing refs/heads/main

# el paso de red contra gh y git de relleno
s=$W/download.sh
step_script 'Download the deb13 artifacts of the tagged commits' > "$s"
if [ -s "$s" ]; then ok "step 'Download the deb13 artifacts of the tagged commits' exists"
else bad "step 'Download the deb13 artifacts of the tagged commits' exists"; fi
# shellcheck disable=SC2016
if grep -q 'commits/\$TAG' "$s"; then bad "the tag is not resolved through commits/\$TAG (accepts branches and SHAs)"
else ok "the tag is not resolved through commits/\$TAG (accepts branches and SHAs)"; fi
# shellcheck disable=SC2016
check "the tag is resolved through git/ref/tags/\$TAG" grep -q 'git/ref/tags/\$TAG' "$s"
# shellcheck disable=SC2016
if grep -qE 'x-access-token:|\$GH_TOKEN@|\$\{GH_TOKEN\}@' "$s"; then bad "the artifacts token never appears in a URL (FX-40)"
else ok "the artifacts token never appears in a URL (FX-40)"; fi
if grep -qE 'ls-remote[^|]*2>/dev/null' "$s"; then bad "git ls-remote errors are not hidden (FX-37)"; else ok "git ls-remote errors are not hidden (FX-37)"; fi
REAL_GIT=$(command -v git)
SHA_C=1111111111111111111111111111111111111111
SHA_T=2222222222222222222222222222222222222222
mkdir -p "$W/stub"
cat > "$W/stub/gh" <<'EOF'
#!/bin/bash
# stub of gh: the GitHub API answers of one repository set; prints what --jq would select
echo "gh $*" >> "$STUB_LOG"
case "$1 $2" in
    "api repos/$STUB_OWNER/"*)
        p=${2#repos/$STUB_OWNER/*/}
        case $p in
            "git/ref/tags/$STUB_TAG")
                if [ "${STUB_ANNOTATED:-no}" = yes ]; then printf 'refs/tags/%s\ttag\t%s\n' "$STUB_TAG" "$SHA_T"
                else printf 'refs/tags/%s\tcommit\t%s\n' "$STUB_TAG" "$SHA_C"; fi ;;
            "git/tags/$SHA_T") printf 'commit\t%s\n' "$SHA_C" ;;
            "commits/"*) printf '%s\n' "$SHA_C" ;;   # what the old resolution accepted for any ref
            *) echo "gh: Not Found (HTTP 404)" >&2; exit 1 ;;
        esac ;;
    "run list") echo 4242 ;;
    "run download")
        while [ $# -gt 0 ]; do [ "$1" = -D ] && d=$2; shift; done
        mkdir -p "$d" && touch "$d/x_1.0_all.deb" ;;
    *) echo "gh stub: unexpected: $*" >&2; exit 1 ;;
esac
EOF
cat > "$W/stub/git" <<'EOF'
#!/bin/bash
# stub of git: ls-remote/clone of the published tree; records argv and checks that the token
# reaches git only through the credential helper of the environment
echo "git $*" >> "$STUB_LOG"
case $1 in
    ls-remote)
        printf 'protocol=https\nhost=github.com\npath=%s/tlania-repo.git\n\n' "$STUB_OWNER" |
            "$REAL_GIT" credential fill 2>/dev/null | grep -qx "password=$GH_TOKEN" && echo "credential-helper-ok" >> "$STUB_LOG"
        case $STUB_LS in
            fail) echo "fatal: Authentication failed for 'https://github.com/$STUB_OWNER/tlania-repo.git/'" >&2; exit 128 ;;
            empty) exit 0 ;;
            full) printf '%s\tHEAD\n%s\trefs/heads/main\n' "$SHA_C" "$SHA_C" ;;
        esac ;;
    clone)
        for d; do :; done
        mkdir -p "$d/.git" "$d/debian/dists" && echo "tlania-13-testing: v0.0.9" > "$d/release-manifest.txt" ;;
    *) exec "$REAL_GIT" "$@" ;;
esac
EOF
chmod +x "$W/stub/gh" "$W/stub/git"
mkdir -p "$W/ws/tlania-distro/repo"
printf '# test\ntlania-fx-one\ntlania-fx-two\n' > "$W/ws/tlania-distro/repo/components.list"
TOKEN=ghp_stubtoken0123456789
# download <tag> <ls-remote: fail|empty|full> [annotated: yes|no]; deja $W/rt (RUNNER_TEMP)
download() {
    rm -rf "$W/rt" && mkdir -p "$W/rt" && : > "$W/stub.log"
    (cd "$W/ws" && env -u GIT_CONFIG_COUNT PATH="$W/stub:$PATH" HOME="$W/home" GIT_CONFIG_NOSYSTEM=1 \
        STUB_LOG="$W/stub.log" STUB_OWNER=tlaniapbx STUB_TAG=v0.1.0-alpha.1 STUB_LS="$2" STUB_ANNOTATED="${3:-no}" \
        SHA_C=$SHA_C SHA_T=$SHA_T REAL_GIT="$REAL_GIT" RUNNER_TEMP="$W/rt" GITHUB_OUTPUT="$W/rt/output" OWNER="$OWNER" TAG="$1" GH_TOKEN=$TOKEN \
        bash --noprofile --norc -eo pipefail "$s") > "$W/download.out" 2>&1
}
mkdir -p "$W/home"
if download v0.1.0-alpha.1 full; then ok "download: tag + published tree reachable -> exit 0"
else bad "download: tag + published tree reachable -> exit 0"; cat "$W/download.out"; fi
check "download: the tag is looked up as refs/tags only (git/ref/tags/<tag>)" grep -q "^gh api repos/tlaniapbx/tlania-fx-one/git/ref/tags/v0.1.0-alpha.1 " "$W/stub.log"
check "download: the deb13 run is looked up for the tag's commit" grep -q -- "--commit $SHA_C" "$W/stub.log"
check "download: the published tree is copied to tree-before" test -f "$W/rt/tree-before/release-manifest.txt"
if [ ! -e "$W/rt/tree-before/.git" ]; then ok "download: tree-before has no .git"; else bad "download: tree-before has no .git"; fi
if grep -q "$TOKEN" "$W/stub.log"; then bad "download: the token is in no gh/git command line (FX-40)"
else ok "download: the token is in no gh/git command line (FX-40)"; fi
check "download: git authenticates through the credential helper (FX-40)" grep -qx credential-helper-ok "$W/stub.log"
check "download: git ls-remote/clone use https://github.com/tlaniapbx/tlania-repo.git" grep -q '^git ls-remote https://github.com/tlaniapbx/tlania-repo.git' "$W/stub.log"
if download v0.1.0-alpha.1 full yes && grep -q -- "--commit $SHA_C" "$W/stub.log"; then ok "download: an annotated tag is peeled to its commit"
else bad "download: an annotated tag is peeled to its commit"; cat "$W/download.out"; fi
refuse "download: a name that is no tag (a branch, a SHA) is refused" download main full
if ! download v0.1.0-alpha.1 fail; then ok "download: git ls-remote failure fails the job (FX-37)"
else bad "download: git ls-remote failure fails the job (FX-37)"; fi
if [ -z "$(ls -A "$W/rt/tree-before" 2>/dev/null)" ] && ! grep -q '^git clone' "$W/stub.log"; then ok "download: after a failed ls-remote nothing is cloned"
else bad "download: after a failed ls-remote nothing is cloned"; fi
check "download: empty published repository (ls-remote exit 0, no output) -> exit 0, decided by the next step" download v0.1.0-alpha.1 empty
if [ -z "$(ls -A "$W/rt/tree-before" 2>/dev/null)" ]; then ok "download: empty repository leaves tree-before empty"; else bad "download: empty repository leaves tree-before empty"; fi
# el HEAD del sitio publicado que vio collect pasa a deploy como salida del job
check "download: empty repository -> step output site_head is empty (FX-53)" grep -qx 'site_head=' "$W/rt/output"
if download v0.1.0-alpha.1 full && grep -qx "site_head=$SHA_C" "$W/rt/output"; then ok "download: step output site_head is the HEAD sha of git ls-remote (FX-53)"
else bad "download: step output site_head is the HEAD sha of git ls-remote (FX-53)"; cat "$W/rt/output" 2>/dev/null; fi
# shellcheck disable=SC2016 # literal workflow expressions
check "job collect exports site_head from the download step (FX-53)" grep -qE '^      site_head: \$\{\{ steps\.download\.outputs\.site_head \}\}' "$wf"
# shellcheck disable=SC2016
check "job deploy receives needs.collect.outputs.site_head (FX-53)" grep -qE 'SITE_HEAD: \$\{\{ needs\.collect\.outputs\.site_head \}\}' "$wf"

# un árbol publicado vacío solo con first_release: true
# shellcheck disable=SC2016 # awk program
check "input first_release declared" awk '/^    inputs:/ {p = 1; next} p && $1 == "first_release:" {f = 1} END {exit !f}' "$wf"
if awk '/^      first_release:/ {p = 1; next} p && /^      [a-z_]+:/ {p = 0} p && /default: false/ {f = 1} END {exit !f}' "$wf"; then
    ok "first_release defaults to false"; else bad "first_release defaults to false"; fi
s=$W/first.sh
step_script 'Check the published tree against first_release' > "$s"
if [ -s "$s" ]; then ok "step 'Check the published tree against first_release' exists"
else bad "step 'Check the published tree against first_release' exists"; fi
first() { # <first_release> <estado del árbol previo: empty|nojekyll|tree|junk>
    rm -rf "$W/rt" && mkdir -p "$W/rt/tree-before"
    case $2 in
        nojekyll) touch "$W/rt/tree-before/.nojekyll" ;;
        tree) touch "$W/rt/tree-before/.nojekyll"; echo "tlania-13-testing: v0.0.9" > "$W/rt/tree-before/release-manifest.txt" ;;
        junk) touch "$W/rt/tree-before/index.html" ;;
    esac
    env RUNNER_TEMP="$W/rt" FIRST_RELEASE="$1" bash --noprofile --norc -eo pipefail "$s"
}
refuse "empty published tree without first_release refused (FX-37)" first false empty
refuse "published tree with only .nojekyll without first_release refused" first false nojekyll
check "empty published tree with first_release: true accepted" first true empty
refuse "first_release: true on an existing published tree refused" first true tree
check "existing published tree without first_release accepted" first false tree
refuse "a published tree without release-manifest.txt refused" first false junk

# home de firma en /dev/shm, herramientas fijadas
pubj=$(echo "$ann" | awk -F'\t' '$1 == "publish" {print $3}')
if echo "$pubj" | grep -q 'mktemp -d /tmp/tlania-gnupg'; then bad "GNUPGHOME is not created in /tmp (FX-39)"; else ok "GNUPGHOME is not created in /tmp (FX-39)"; fi
check "GNUPGHOME (and the passphrase file in it) is created on /dev/shm (FX-39)" grep -q '/dev/shm' <<< "$pubj"
for p in aptly=1.6.1+ds1-3 gnupg=2.4.7-21+deb13u1 gpg=2.4.7-21+deb13u1+b5 gpg-agent=2.4.7-21+deb13u1+b5 gpgv=2.4.7-21+deb13u1+b5 dpkg-dev=1.22.22; do
    check "job publish installs $p (versions of tlania/deb-build:13, FX-39)" grep -qF -- " $p" <<< "$pubj"
done

# deploy fija las llaves de host de github.com y tolera un árbol sin cambios
depj=$(echo "$ann" | awk -F'\t' '$1 == "deploy" {print $3}')
if echo "$depj" | grep -q 'accept-new'; then bad "deploy does not use StrictHostKeyChecking=accept-new (FX-40)"; else ok "deploy does not use StrictHostKeyChecking=accept-new (FX-40)"; fi
check "deploy uses StrictHostKeyChecking=yes" grep -q 'StrictHostKeyChecking=yes' <<< "$depj"
check "deploy uses its own UserKnownHostsFile" grep -q 'UserKnownHostsFile=' <<< "$depj"
# Huellas SHA256 publicadas por GitHub (docs.github.com "GitHub's SSH key fingerprints",
# api.github.com/meta ssh_key_fingerprints, verificadas)
declare -A GHFP=([ssh-ed25519]=+DiY3wvvV6TuJJhbpZisF/zLDA0zPMSvHdkr4UvCOqU
                 [ecdsa-sha2-nistp256]=p2QAMXNIC1TJYWeIOttrVc98/R1BUFWu3/LiyKgUfQM
                 [ssh-rsa]=uNiVztksCsDhcc0u9e8BujQXVUpKZIDTMczCvj3tD2s)
kh=$(echo "$depj" | grep -E '^\s*github\.com (ssh-ed25519|ecdsa-sha2-nistp256|ssh-rsa) ' | sed 's/^ *//')
for t in ssh-ed25519 ecdsa-sha2-nistp256 ssh-rsa; do
    blob=$(echo "$kh" | awk -v t="$t" '$2 == t {print $3}')
    hex=$(printf '%s' "$blob" | base64 -d 2>/dev/null | sha256sum | cut -d' ' -f1)
    esc=""
    for ((i = 0; i < ${#hex}; i += 2)); do esc+="\\x${hex:i:2}"; done
    # shellcheck disable=SC2059 # the format is the \x escapes built here
    fp=$(printf "$esc" | base64 | tr -d '=')
    if [ -n "$blob" ] && [ "$fp" = "${GHFP[$t]}" ]; then ok "deploy known_hosts: github.com $t = SHA256:${GHFP[$t]}"
    else bad "deploy known_hosts: github.com $t = SHA256:${GHFP[$t]} (got '${fp:-none}')"; fi
done
nk=$(echo "$kh" | grep -c .)
if [ "$nk" = 3 ]; then ok "deploy known_hosts holds exactly GitHub's three host keys"; else bad "deploy known_hosts holds exactly GitHub's three host keys (got $nk)"; fi

s=$W/deploy.sh
step_script "Push the tree to $OWNER/tlania-repo (the only step with write access)" > "$s"
if [ -s "$s" ]; then ok "deploy push step exists"; else bad "deploy push step exists"; fi
cat > "$W/stub/gitd" <<'EOF'
#!/bin/bash
# stub of git for the deploy step: the site repository is a local bare repository
a=()
for x in "$@"; do [ "$x" = "git@github.com:$STUB_OWNER/tlania-repo.git" ] && x=file://$STUB_REMOTE; a+=("$x"); done
echo "git ${a[*]}" >> "$STUB_LOG"
exec "$REAL_GIT" "${a[@]}"
EOF
chmod +x "$W/stub/gitd"
mkdir -p "$W/dstub" && ln -sf "$W/stub/gitd" "$W/dstub/git"
# site_head: el commit al que apunta main del repositorio bare del sitio (vacío mientras no tiene ninguno)
site_head() { "$REAL_GIT" --git-dir="$W/site.git" rev-parse -q --verify refs/heads/main 2>/dev/null || true; }
# deploy <first_release> <ref> [HEAD del sitio visto por collect, por omisión: el actual]: sube
# $W/drt/tree al repositorio bare $W/site.git
deploy() {
    local seen
    if [ $# -ge 3 ]; then seen=$3; else seen=$(site_head); fi
    : > "$W/stub.log"
    env PATH="$W/dstub:$PATH" HOME="$W/home" GIT_CONFIG_NOSYSTEM=1 STUB_LOG="$W/stub.log" STUB_OWNER=tlaniapbx \
        STUB_REMOTE="$W/site.git" REAL_GIT="$REAL_GIT" RUNNER_TEMP="$W/drt" OWNER="$OWNER" TAG=v0.1.0-alpha.1 \
        TAG_RE="$TAG_RE" SITE_HEAD="$seen" FIRST_RELEASE="$1" RUN_REF="$2" TLANIA_REPO_DEPLOY_KEY=not-a-key \
        bash --noprofile --norc -eo pipefail "$s" > "$W/deploy.out" 2>&1
}
commits() { "$REAL_GIT" --git-dir="$W/site.git" rev-list --count main 2>/dev/null || echo 0; }
"$REAL_GIT" init -q --bare -b main "$W/site.git"
mkdir -p "$W/drt/tree/debian" && echo one > "$W/drt/tree/debian/a"
refuse "deploy: empty site repository without first_release refused (FX-37)" deploy false refs/heads/main
if [ "$(commits)" = 0 ]; then ok "deploy: the refused run pushed nothing"; else bad "deploy: the refused run pushed nothing"; fi
refuse "deploy: run from another branch of tlania-distro refused (FX-38)" deploy true refs/heads/feature
refuse "deploy: run from a non-release tag of tlania-distro refused (TAG_RE, FX-53)" deploy true refs/tags/el10-final
refuse "deploy: run from a tag that only starts like a release tag refused (TAG_RE, FX-53)" deploy true 'refs/tags/v0.1.0;x'
refuse "deploy: empty site seen by collect but a commit pushed since refused (FX-53)" deploy true refs/heads/main "$SHA_C"
if [ "$(commits)" = 0 ]; then ok "deploy: the refused runs pushed nothing"; else bad "deploy: the refused runs pushed nothing"; fi
if deploy true refs/heads/main && [ "$(commits)" = 1 ]; then ok "deploy: first release into the empty site repository -> one commit"
else bad "deploy: first release into the empty site repository -> one commit"; cat "$W/deploy.out"; fi
refuse "deploy: first_release: true on a site repository with commits refused" deploy true refs/heads/main
if deploy false refs/heads/main && [ "$(commits)" = 1 ]; then ok "deploy: unchanged tree -> exit 0, no new commit (FX-40)"
else bad "deploy: unchanged tree -> exit 0, no new commit (FX-40)"; cat "$W/deploy.out"; fi
check "deploy: the unchanged tree is logged as nothing to commit" grep -qi 'nothing to commit' "$W/deploy.out"
echo two > "$W/drt/tree/debian/b"
if deploy false refs/tags/v0.1.0-alpha.1 && [ "$(commits)" = 2 ]; then ok "deploy: changed tree -> one more commit"
else bad "deploy: changed tree -> one more commit"; cat "$W/deploy.out"; fi
# alguien hizo push al sitio entre collect y deploy
before=$(site_head)
echo three > "$W/drt/tree/debian/c"
refuse "deploy: site HEAD differs from the one collect saw -> refused (FX-53)" deploy false refs/heads/main "$SHA_C"
if [ "$(site_head)" = "$before" ]; then ok "deploy: the refused run (site moved) pushed nothing"; else bad "deploy: the refused run (site moved) pushed nothing"; fi
check "deploy: the refusal names the moved site HEAD" grep -q "$SHA_C" "$W/deploy.out"
refuse "deploy: collect saw an empty site but it has commits now -> refused (FX-53)" deploy false refs/heads/main ''
if deploy false refs/tags/v0.1.0-alpha.1 && [ "$(commits)" = 3 ]; then ok "deploy: site HEAD equal to the one collect saw -> pushed"
else bad "deploy: site HEAD equal to the one collect saw -> pushed"; cat "$W/deploy.out"; fi
check "deploy: .nojekyll is published" sh -c "'$REAL_GIT' --git-dir='$W/site.git' ls-tree --name-only main | grep -qx .nojekyll"

summary
