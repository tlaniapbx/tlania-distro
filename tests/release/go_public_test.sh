#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016,SC1090,SC2034,SC2086,SC2030,SC2031  # ok/bad return 0; literal fake gh bodies; the sourced script reads GP_* set here; $ORDER and $SIB8 are word lists; each subshell exports its own FAKEGH_DIR
# go_public_test.sh: lab/go-public.sh contra un `gh` falso en PATH que sirve un pequeño
# árbol de estado, un `curl` falso y repositorios bare locales para el clon anónimo; sin red,
# no se toca ningún repositorio ni cuenta reales.
#   bash tests/release/go_public_test.sh
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
S=$d/lab/go-public.sh
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
export GIT_CONFIG_GLOBAL=$W/gitconfig GIT_CONFIG_NOSYSTEM=1
git config --global user.name 'Go Public Test'
git config --global user.email gopublic@example.invalid
git config --global init.defaultBranch main
TOKEN=ghp_FAKEtokenNEVERprinted0123456789
printf '%s\n' "$TOKEN" > "$W/token"
chmod 600 "$W/token"
# la lista real (el script acepta solo los 24 repositorios de Tlania) y su orden de cambio
cp "$d/repo/components.list" "$W/components.list"
ORDER="tlania-framework tlania-email_admin tlania-firstboot tlania-config_helpers tlaniaPBX tlania-pbx tlania-system
tlania-security tlania-reports tlania-agenda tlania-endpointconfig2 tlania-my_extension tlania-extras tlania-storage
tlania-geoip tlania-packetbl tlania-portknock tlania-prosody-auth tlania-control-panel tlania-acme tlania-theme tlania-sounds-es-mx
tlania-asterisk tlania-release tlania-distro"
ORDER=$(tr '\n' ' ' <<< "$ORDER" | sed 's/ $//')
git init -q "$W/seed" && git -C "$W/seed" commit -q --allow-empty -m init && git clone -q --bare "$W/seed" "$W/seed.git"
git init -q --bare "$W/empty.git"   # tlania-repo antes del primer deploy de release
mkdir -p "$W/bin"

# --- gh falso: estado en $FAKE/state/<repo>/; cada llamada registrada (argv) en $FAKE/calls.log; el
# token que recibió se compara con $FAKE/expected-token (resultado en $FAKE/token.log)
cat > "$W/bin/gh" <<'EOF'
#!/bin/bash
F=$FAKEGH_DIR
printf '%s\n' "$*" >> "$F/calls.log"
if [ "${GH_TOKEN:-}" = "$(cat "$F/expected-token")" ]; then echo ok >> "$F/token.log"; else echo BAD >> "$F/token.log"; fi
# inyección de fallas (una expresión regular sobre argv): hook.re ejecuta $F/hook una vez; noop.re responde 0 sin hacer
# nada; fail.re falla con HTTP 500 tras fail.after llamadas coincidentes
if [ -e "$F/hook" ] && grep -qE -- "$(cat "$F/hook.re")" <<< "$*"; then bash "$F/hook"; rm -f "$F/hook"; fi
if [ -e "$F/noop.re" ] && grep -qE -- "$(cat "$F/noop.re")" <<< "$*"; then echo "$* (NOOP)" >> "$F/calls.log"; exit 0; fi
if [ -e "$F/fail.re" ] && grep -qE -- "$(cat "$F/fail.re")" <<< "$*"; then
    n=$(( $(cat "$F/fail.n" 2>/dev/null || echo 0) + 1 )); echo "$n" > "$F/fail.n"
    if [ "$n" -gt "$(cat "$F/fail.after" 2>/dev/null || echo 0)" ]; then echo "$* (FAILED)" >> "$F/calls.log"; echo "gh: boom (HTTP 500)" >&2; exit 1; fi
fi
# GitHub bloquea un repositorio unos segundos después de cambiar su visibilidad: lock.re responde HTTP 403
# "Repository has been locked" a las primeras lock.times llamadas coincidentes y luego las deja pasar
if [ -e "$F/lock.re" ] && grep -qE -- "$(cat "$F/lock.re")" <<< "$*"; then
    n=$(( $(cat "$F/lock.n" 2>/dev/null || echo 0) + 1 )); echo "$n" > "$F/lock.n"
    if [ "$n" -le "$(cat "$F/lock.times" 2>/dev/null || echo 0)" ]; then echo "$* (LOCKED)" >> "$F/calls.log"; echo "gh: Repository has been locked. (HTTP 403)" >&2; exit 1; fi
fi
[ "$1" = api ] || exit 9
shift
m=GET ep='' input='' slurp=0 vis='' name='' priv=''
while [ $# -gt 0 ]; do
    case $1 in
        -X) m=$2; shift ;;
        --input) input=$2; shift ;;
        --paginate) ;;
        --slurp) slurp=1 ;;
        -f | -F) case $2 in visibility=*) vis=${2#*=} ;; name=*) name=${2#*=} ;; private=*) priv=${2#*=} ;; esac; shift ;;
        *) ep=$1 ;;
    esac
    shift
done
p=${ep%%\?*}
die() { echo "gh: $2 (HTTP $1)" >&2; exit 1; }
if [ "$m $p" = "POST user/repos" ]; then
    D=$F/state/$name; [ ! -e "$D" ] || die 422 "name already exists on this account"
    mkdir -p "$D"; v=public; [ "$priv" != true ] || v=private
    printf '{"name":"%s","full_name":"tlaniapbx/%s","fork":false,"visibility":"%s","default_branch":"main","security_and_analysis":null,"permissions":{"admin":true},"owner":{"login":"tlaniapbx"}}\n' "$name" "$name" "$v" > "$D/repo.json"
    echo '[]' > "$D/keys.json"; echo '[]' > "$D/secrets.json"
    echo '{"total_count":0,"workflow_runs":[]}' > "$D/runs.json"; echo '{"total_count":0,"artifacts":[]}' > "$D/arts.json"
    cat "$D/repo.json"; exit 0
fi
[ "$p" = user ] && { echo '{"login":"tlaniapbx"}'; exit 0; }
[[ $p =~ ^repos/tlaniapbx/([^/]+)(/(.*))?$ ]] || die 404 "Not Found"
r=${BASH_REMATCH[1]} rest=${BASH_REMATCH[3]} D=$F/state/${BASH_REMATCH[1]}
[ -d "$D" ] || die 404 "Not Found"
upd() { jq -c "$1" "$D/$2" > "$D/$2.n" && mv "$D/$2.n" "$D/$2"; }
lst() { if [ "$slurp" = 1 ]; then jq -c '[.]' "$D/$1"; else cat "$D/$1"; fi; }
case "$m $rest" in
    "GET ") cat "$D/repo.json" ;;
    "PATCH ")
        if [ -n "$vis" ]; then upd ".visibility = \"$vis\"" repo.json
        else upd ".security_and_analysis = $(jq -c .security_and_analysis "$input")" repo.json; fi ;;
    "GET branches/main") [ -e "$D/main" ] && echo '{"name":"main"}' || die 404 "Branch not found" ;;
    "GET branches") if [ -e "$D/branches.json" ]; then cat "$D/branches.json"; elif [ -e "$D/main" ]; then echo '[{"name":"main"}]'; else echo '[]'; fi ;;
    "GET contents" | "GET contents/") [ -e "$D/main" ] || die 404 "This repository is empty."; cat "$D/contents.json" ;;
    "GET pages") [ -e "$D/pages.json" ] && cat "$D/pages.json" || die 404 "Not Found" ;;
    "POST pages") [ -e "$D/main" ] || die 422 "The main branch must exist before GitHub Pages can be built."; cp "$input" "$D/pages.json" ;;
    "GET branches/main/protection")
        [ "$(jq -r .visibility "$D/repo.json")" = public ] || die 403 "Upgrade to GitHub Pro or make this repository public to enable this feature."
        [ -e "$D/main" ] || die 404 "Branch not found"
        [ -e "$D/protection" ] || die 404 "Branch not protected"
        jq -c '{enforce_admins: {enabled: .enforce_admins}, allow_force_pushes: {enabled: .allow_force_pushes}, allow_deletions: {enabled: .allow_deletions}}' "$D/protection" ;;
    "PUT branches/main/protection") [ -e "$D/main" ] || die 404 "Branch not found"; cp "$input" "$D/protection" ;;
    "GET actions/permissions/workflow") cat "$D/wf.json" ;;
    "PUT actions/permissions/workflow") cp "$input" "$D/wf.json" ;;
    "GET keys") cat "$D/keys.json" ;;
    DELETE\ keys/*) upd "map(select(.id != ${rest#keys/}))" keys.json ;;
    "GET actions/secrets") jq -c '{total_count: (.|length), secrets: .}' "$D/secrets.json" ;;
    DELETE\ actions/secrets/*) upd "map(select(.name != \"${rest#actions/secrets/}\"))" secrets.json ;;
    "GET actions/runs") lst runs.json ;;
    "GET actions/artifacts") lst arts.json ;;
    GET\ actions/runs/*/logs) id=${rest#actions/runs/}; id=${id%/logs}
        [ -e "$D/fail-$id" ] && die 404 "Not Found"; printf 'log-%s\n' "$id" ;;
    GET\ actions/artifacts/*/zip) id=${rest#actions/artifacts/}; id=${id%/zip}
        [ -e "$D/fail-$id" ] && die 410 "Gone"; printf 'art-%s\n' "$id" ;;
    DELETE\ actions/runs/*) id=${rest#actions/runs/}
        upd ".workflow_runs |= map(select(.id != $id)) | .total_count = (.workflow_runs|length)" runs.json ;;
    DELETE\ actions/artifacts/*) id=${rest#actions/artifacts/}
        upd ".artifacts |= map(select(.id != $id)) | .total_count = (.artifacts|length)" arts.json ;;
    *) die 404 "fake: no route for $m $rest" ;;
esac
EOF
cat > "$W/bin/curl" <<'EOF'
#!/bin/bash
printf '%s\n' "curl $*" >> "$FAKEGH_DIR/calls.log"
[ -n "${GH_TOKEN:-}${GITHUB_TOKEN:-}" ] && { echo 401; exit 0; }
r=${!#}; r=${r##*/}
[ "$(jq -r .visibility "$FAKEGH_DIR/state/$r/repo.json")" = public ] && echo 200 || echo 404
EOF
chmod +x "$W/bin/gh" "$W/bin/curl"
export PATH=$W/bin:$PATH

# setup NAME: árbol de estado $W/NAME/state (todo repositorio privado, main por omisión, una deploy key,
# dos secretos de deploy key más OTHER_SECRET, sin ejecuciones ni artefactos), archivo $W/NAME/archive con
# un encabezado MANIFEST, repositorios bare $W/NAME/remotes/tlaniapbx/<repo> para la verificación del clon
setup() {
    local F=$W/$1 r D
    rm -rf "$F"; mkdir -p "$F/state" "$F/remotes/tlaniapbx" "$F/archive"
    chmod 700 "$F/archive"
    printf 'repo\tkind\tid\tname\tcreated_at\tsize\tsha256\n' > "$F/archive/MANIFEST.tsv"
    : > "$F/archive/SHA256SUMS"
    printf '%s\n' "$TOKEN" > "$F/expected-token"
    : > "$F/calls.log"; : > "$F/token.log"
    local i=100
    for r in $ORDER; do
        D=$F/state/$r; mkdir -p "$D"; touch "$D/main"; i=$((i + 1))
        printf '{"visibility":"private","default_branch":"main","security_and_analysis":null,"permissions":{"admin":true},"owner":{"login":"tlaniapbx"}}\n' > "$D/repo.json"
        echo '{"default_workflow_permissions":"write","can_approve_pull_request_reviews":true}' > "$D/wf.json"
        printf '[{"id":%s,"title":"ci-sibling-readonly","read_only":true}]\n' "$i" > "$D/keys.json"
        echo '[{"name":"TLANIA_FRAMEWORK_DEPLOY_KEY"},{"name":"TLANIA_EMAIL_ADMIN_DEPLOY_KEY"},{"name":"OTHER_SECRET"}]' > "$D/secrets.json"
        echo '{"total_count":0,"workflow_runs":[]}' > "$D/runs.json"
        echo '{"total_count":0,"artifacts":[]}' > "$D/arts.json"
        ln -s "$W/seed.git" "$F/remotes/tlaniapbx/$r"
    done
    ln -s "$W/empty.git" "$F/remotes/tlaniapbx/tlania-repo"   # falta el propio tlania-repo
}
# site NAME VIS: un tlania-repo existente (aún sin main); sitetree NAME: el primer deploy de release
# subió el árbol APT a main; sitedone NAME: Pages desde main / y main protegido
site() { local D=$W/$1/state/tlania-repo sa=null
    [ "$2" = public ] && sa='{"secret_scanning":{"status":"enabled"},"secret_scanning_push_protection":{"status":"enabled"}}'
    mkdir -p "$D"
    printf '{"name":"tlania-repo","full_name":"tlaniapbx/tlania-repo","fork":false,"visibility":"%s","default_branch":"main","security_and_analysis":%s,"permissions":{"admin":true},"owner":{"login":"tlaniapbx"}}\n' "$2" "$sa" > "$D/repo.json"
    echo '[{"id":900,"title":"release-deploy","read_only":false}]' > "$D/keys.json"; echo '[]' > "$D/secrets.json"
    echo '{"total_count":0,"workflow_runs":[]}' > "$D/runs.json"; echo '{"total_count":0,"artifacts":[]}' > "$D/arts.json"; }
sitetree() { local D=$W/$1/state/tlania-repo; touch "$D/main"
    jq -nc '[".nojekyll","debian","index.html","manifests","release-manifest.txt","release-manifest.txt.asc","tlania-archive-keyring.asc","tlania-archive-keyring.pgp","tlania-archive-keyring.pgp.sha256"] | map({name: ., type: (if . == "debian" or . == "manifests" then "dir" else "file" end)})' > "$D/contents.json"; }
sitedone() { local D=$W/$1/state/tlania-repo
    echo '{"build_type":"legacy","source":{"branch":"main","path":"/"}}' > "$D/pages.json"
    echo '{"allow_force_pushes":false,"allow_deletions":false,"enforce_admins":true}' > "$D/protection"; }
# runs REPO ID...: ejecuciones completadas; arts REPO ID...: artefactos llamados a-ID
runs() { local F=$W/$1 r=$2 id; shift 2; for id in "$@"; do
    jq -c ".workflow_runs += [{\"id\":$id,\"name\":\"ci\",\"run_number\":$id,\"created_at\":\"2026-11-23T00:00:00Z\",\"status\":\"completed\"}] | .total_count = (.workflow_runs|length)" "$F/state/$r/runs.json" > "$F/x" && mv "$F/x" "$F/state/$r/runs.json"; done; }
arts() { local F=$W/$1 r=$2 id; shift 2; for id in "$@"; do
    jq -c ".artifacts += [{\"id\":$id,\"name\":\"a-$id\",\"created_at\":\"2026-11-23T00:00:00Z\",\"expired\":false}] | .total_count = (.artifacts|length)" "$F/state/$r/arts.json" > "$F/x" && mv "$F/x" "$F/state/$r/arts.json"; done; }
# archived NAME REPO KIND ID FILE-CONTENT: una entrada de archivo como la escribió el script de archivo
archived() {
    local A=$W/$1/archive f h
    if [ "$3" = run-log ]; then f=$2/logs/run-$4.zip; else f=$2/artifacts/artifact-$4-a-$4_.zip; fi
    mkdir -p "$A/$(dirname "$f")"; printf '%s\n' "$5" > "$A/$f"; h=$(sha256sum "$A/$f" | cut -d' ' -f1)
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$2" "$3" "$4" x 2026-11-23T00:00:00Z "$(stat -c %s "$A/$f")" "$h" >> "$A/MANIFEST.tsv"
}
gp() { local n=$1; shift; FAKEGH_DIR=$W/$n GOPUBLIC_CLONE_BASE=file://$W/$n/remotes GOPUBLIC_WEB_BASE=https://example.invalid \
    "$S" --components "$W/components.list" --archive "$W/$n/archive" --token-file "$W/token" "$@"; }
writes() { grep -cE -- '-X (PATCH|PUT|DELETE|POST)' "$W/$1/calls.log" || true; }

# --- compuertas
setup g
out=$(gp g --apply 2>&1); rc=$?
[ "$rc" = 2 ] && grep -q 'add --i-understand' <<< "$out" && [ "$(writes g)" = 0 ] && [ ! -s "$W/g/calls.log" ] &&
    ok "--apply without --i-understand refuses before any call" || bad "--apply gate rc=$rc: $out"
out=$(gp g --apply --i-understand --confirm 'make 6 repositories public' 2>&1); rc=$?
[ "$rc" = 2 ] && grep -q 'does not match' <<< "$out" && [ "$(writes g)" = 0 ] &&
    ok "--apply with a wrong typed confirmation refuses, no write" || bad "--apply confirm rc=$rc: $out"
out=$(gp g --apply --i-understand < /dev/null 2>&1); rc=$?
[ "$rc" = 2 ] && [ "$(writes g)" = 0 ] && ok "--apply with no confirmation on stdin refuses" || bad "--apply stdin rc=$rc: $out"
out=$(gp g --purge-actions 2>&1); rc=$?
[ "$rc" = 2 ] && grep -q 'add --i-understand' <<< "$out" && ok "--purge-actions without --i-understand refuses" || bad "purge gate rc=$rc: $out"
out=$(FAKEGH_DIR=$W/g "$S" --check --components "$W/components.list" 2>&1); rc=$?
[ "$rc" = 2 ] && grep -q 'needs --token-file' <<< "$out" && ok "--check without --token-file refuses (no stored gh login)" || bad "token gate rc=$rc: $out"
printf '%s\n' tlania-firstboot > "$W/short.list"
out=$(FAKEGH_DIR=$W/g "$S" --check --components "$W/short.list" --token-file "$W/token" 2>&1); rc=$?
[ "$rc" = 2 ] && grep -q 'exactly the 24 Tlania code repositories' <<< "$out" && ok "a list without the 24 code repositories refuses" || bad "short list rc=$rc: $out"

# --- --check: bloqueadores y la tabla
setup c
jq -c '.default_branch = "debian13"' "$W/c/state/tlania-firstboot/repo.json" > "$W/c/x" && mv "$W/c/x" "$W/c/state/tlania-firstboot/repo.json"
rm "$W/c/state/tlania-config_helpers/main"
runs c tlania-release 5; arts c tlania-release 6
: > "$W/c/calls.log"
out=$(gp c --check 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q '^3 .*tlania-firstboot .*BLOCKER: default branch debian13, not main' <<< "$out" &&
    grep -q 'tlania-config_helpers .*no main branch' <<< "$out" && grep -q 'tlania-release .*Actions not purged (1 runs, 1 artifacts' <<< "$out" &&
    ! grep -q 'tlania-framework .*BLOCKER' <<< "$out" && grep -q 'check: BLOCKED' <<< "$out" &&
    ok "--check reports default branch, missing main and unpurged Actions as blockers" || bad "--check blockers rc=$rc: $out"
grep -q '^1 .*tlania-framework .*private .*main .*yes .*n/a .*n/a .*n/a .*write+approve .*1 .*3 ' <<< "$out" &&
    grep -q '  tlania-framework: TLANIA_FRAMEWORK_DEPLOY_KEY TLANIA_EMAIL_ADMIN_DEPLOY_KEY OTHER_SECRET' <<< "$out" &&
    ok "--check table: visibility, protection n/a while private, key and secret counts, secret names" || bad "--check table: $out"
[ "$(writes c)" = 0 ] && ! grep -q -- ' -X ' "$W/c/calls.log" && ok "--check makes GET calls only" || bad "--check wrote: $(cat "$W/c/calls.log")"

# --- --plan: llamadas exactas, orden, nada se ejecuta
setup p
: > "$W/p/calls.log"
out=$(gp p --plan 2>&1); rc=$?
vis=$(grep -E '^gh api -X PATCH repos/tlaniapbx/[^ ]+ -f visibility=public$' <<< "$out" | awk '{print $5}' | sed 's#repos/tlaniapbx/##' | tr '\n' ' ')
[ "$rc" = 0 ] && [ "$vis" = "$ORDER " ] && ok "--plan: visibility switch in the documented order ($vis)" || bad "--plan order rc=$rc '$vis': $out"
lastvis=$(grep -n -- '-f visibility=public' <<< "$out" | tail -1 | cut -d: -f1)
firstdel=$(grep -n -- '-X DELETE' <<< "$out" | head -1 | cut -d: -f1)
firstwf=$(grep -n -- 'actions/permissions/workflow --input' <<< "$out" | head -1 | cut -d: -f1)
firstvis=$(grep -n -- '-f visibility=public' <<< "$out" | head -1 | cut -d: -f1)
[ -n "$firstdel" ] && [ "$firstdel" -gt "$lastvis" ] && [ "$firstwf" -lt "$firstvis" ] &&
    ok "--plan: workflow permissions before any switch, deploy keys/secrets after the last switch" || bad "--plan phases: $out"
grep -q '^gh api -X DELETE repos/tlaniapbx/tlania-firstboot/keys/103   # ci-sibling-readonly$' <<< "$out" &&
    grep -q '^gh api -X DELETE repos/tlaniapbx/tlania-firstboot/actions/secrets/TLANIA_EMAIL_ADMIN_DEPLOY_KEY$' <<< "$out" &&
    ! grep -q 'secrets/OTHER_SECRET' <<< "$out" && ok "--plan: exact key ids and only *_DEPLOY_KEY secrets" || bad "--plan deletes: $out"
grep -q '^git -c credential.helper= clone -q --depth 1 file://.*/tlaniapbx/tlania-distro ' <<< "$out" &&
    ok "--plan ends with the anonymous clone per repository" || bad "--plan clone: $out"
[ "$(writes p)" = 0 ] && ok "--plan executes no write" || bad "--plan wrote: $(cat "$W/p/calls.log")"

# --- --purge-actions
setup u
runs u tlania-firstboot 11 12; arts u tlania-firstboot 21
archived u tlania-firstboot run-log 11 L11; archived u tlania-firstboot artifact 21 A21
touch "$W/u/state/tlania-firstboot/fail-12"          # run 12 not archived and its download fails
: > "$W/u/calls.log"
out=$(gp u --purge-actions --i-understand --confirm 'delete 2 runs and 1 artifacts in 1 repositories' 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'tlania-firstboot run-log 12 not in the archive' <<< "$out" && grep -q 'nothing deleted' <<< "$out" &&
    [ "$(writes u)" = 0 ] && ok "--purge-actions refuses when an id is missing from the archive (nothing deleted)" || bad "purge missing rc=$rc: $out"
rm "$W/u/state/tlania-firstboot/fail-12"
printf 'L12\n' > "$W/u/archive/tlania-firstboot/logs/run-11.zip"
out=$(gp u --purge-actions --i-understand --confirm 'delete 2 runs and 1 artifacts in 1 repositories' 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'run-log 11: sha256 differs' <<< "$out" && [ "$(writes u)" = 0 ] &&
    ok "--purge-actions refuses when an archived file does not match its sha256" || bad "purge sha rc=$rc: $out"
printf 'L11\n' > "$W/u/archive/tlania-firstboot/logs/run-11.zip"
runs u tlania-config_helpers 31; arts u tlania-config_helpers 41
out=$(gp u --purge-actions --i-understand --confirm 'delete 2 runs and 1 artifacts in 1 repositories' 2>&1); rc=$?
[ "$rc" = 2 ] && [ "$(writes u)" = 0 ] && ok "--purge-actions: confirmation counts every fresh id (stale text refused)" || bad "purge stale confirm rc=$rc: $out"
out=$(gp u --purge-actions --i-understand --confirm 'delete 3 runs and 2 artifacts in 2 repositories' 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q 'none left' <<< "$out" &&
    [ "$(awk -F '\t' '$1 == "tlania-firstboot" && $3 == 12 {print $7}' "$W/u/archive/MANIFEST.tsv")" = "$(sha256sum "$W/u/archive/tlania-firstboot/logs/run-12.zip" | cut -d' ' -f1)" ] &&
    grep -q 'tlania-config_helpers/artifacts/artifact-41-a-41_.zip' "$W/u/archive/SHA256SUMS" &&
    ok "--purge-actions downloads the missing ids into the archive (MANIFEST + SHA256SUMS), then deletes" || bad "purge ok rc=$rc: $out"
del=$(grep -- '-X DELETE' "$W/u/calls.log" | awk '{print $4}' | tr '\n' ' ')
[ "$del" = "repos/tlaniapbx/tlania-firstboot/actions/artifacts/21 repos/tlaniapbx/tlania-firstboot/actions/runs/11 repos/tlaniapbx/tlania-firstboot/actions/runs/12 repos/tlaniapbx/tlania-config_helpers/actions/artifacts/41 repos/tlaniapbx/tlania-config_helpers/actions/runs/31 " ] &&
    ok "--purge-actions deletes exactly the listed ids, artifacts before runs" || bad "purge deletes: $del"
[ "$(stat -c %a "$W/u/archive/tlania-firstboot/logs/run-12.zip")" = 600 ] && ok "downloaded archive files are 0600" || bad "mode $(stat -c %a "$W/u/archive/tlania-firstboot/logs/run-12.zip")"
setup v
runs v tlania-firstboot 51
jq -c '.workflow_runs[0].status = "in_progress"' "$W/v/state/tlania-firstboot/runs.json" > "$W/v/x" && mv "$W/v/x" "$W/v/state/tlania-firstboot/runs.json"
out=$(gp v --purge-actions --i-understand --confirm x 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'a run is not completed' <<< "$out" && [ "$(writes v)" = 0 ] && [ ! -e "$W/v/archive/tlania-firstboot/logs/run-51.zip" ] &&
    ok "--purge-actions refuses while a run is in progress (no download, no delete)" || bad "purge in progress rc=$rc: $out"

# --- --apply
setup a
out=$(gp a --apply --i-understand --confirm 'make 26 repositories public' 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q 'public: 26 repositories; anonymous clone and HTTP 200 on each' <<< "$out" &&
    ok "--apply switches every repository and the anonymous checks pass" || bad "--apply rc=$rc: $out"
vis=$(grep -- '-f visibility=public' "$W/a/calls.log" | awk '{print $4}' | sed 's#repos/tlaniapbx/##' | tr '\n' ' ')
[ "$vis" = "$ORDER " ] && ok "--apply: visibility in the documented order" || bad "--apply order '$vis'"
L=$W/a/calls.log
n_wf=$(grep -n 'actions/permissions/workflow --input' "$L" | tail -1 | cut -d: -f1)
n_v1=$(grep -n -- '-f visibility=public' "$L" | head -1 | cut -d: -f1)
n_vN=$(grep -n -- '-f visibility=public' "$L" | tail -1 | cut -d: -f1)
n_d1=$(grep -n -- '-X DELETE' "$L" | head -1 | cut -d: -f1)
[ "$n_wf" -lt "$n_v1" ] && [ "$n_d1" -gt "$n_vN" ] && ok "--apply: permissions while private, keys removed only after every switch" || bad "--apply phases: $(cat "$L")"
# por repositorio: visibilidad, luego seguridad, luego protección, antes de la visibilidad del siguiente repositorio
seq=$(grep -E -- '-X (PATCH|PUT) repos/tlaniapbx/tlania-(framework|email_admin)( |/branches)' "$L" | awk '{print $3 $4 $5}' | tr '\n' ' ')
[ "$seq" = "PATCHrepos/tlaniapbx/tlania-framework-f PATCHrepos/tlaniapbx/tlania-framework--input PUTrepos/tlaniapbx/tlania-framework/branches/main/protection--input PATCHrepos/tlaniapbx/tlania-email_admin-f PATCHrepos/tlaniapbx/tlania-email_admin--input PUTrepos/tlaniapbx/tlania-email_admin/branches/main/protection--input " ] &&
    ok "--apply: secret scanning and protection set right after each switch" || bad "--apply per-repo seq: $seq"
st=$(for r in $ORDER; do jq -r '[.visibility, .security_and_analysis.secret_scanning.status, .security_and_analysis.secret_scanning_push_protection.status]|join(",")' "$W/a/state/$r/repo.json"; done | sort -u)
[ "$st" = "public,enabled,enabled" ] && [ "$(jq -r .default_workflow_permissions "$W/a/state/tlania-firstboot/wf.json")" = read ] &&
    jq -e '.allow_force_pushes == false and .allow_deletions == false and .enforce_admins == true' "$W/a/state/tlania-distro/protection" > /dev/null &&
    ok "--apply end state: public, secret scanning + push protection, main protected, permissions read" || bad "--apply state: $st"
k=$(for r in $ORDER; do jq length "$W/a/state/$r/keys.json"; jq -r '.[].name' "$W/a/state/$r/secrets.json"; done | sort | uniq -c | awk '{print $1 ":" $2}' | tr '\n' ' ')
[ "$k" = "25:0 25:OTHER_SECRET " ] && ok "--apply removes every deploy key and *_DEPLOY_KEY secret, keeps the others" || bad "--apply keys/secrets: $k"
out=$(gp a --apply --i-understand --confirm 'make 26 repositories public' 2>&1); rc=$?
[ "$rc" = 0 ] && ! grep -q -- '-X' <<< "$(sed -n '/== 1/,$p' <<< "$out")" && ok "--apply re-run resumes: everything already done, no write" || bad "--apply re-run rc=$rc: $out"
setup b
runs b tlania-firstboot 7
out=$(gp b --apply --i-understand --confirm 'make 26 repositories public' 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'nothing changed' <<< "$out" && [ "$(writes b)" = 0 ] && ok "--apply refuses on a --check blocker (unpurged runs)" || bad "--apply blocker rc=$rc: $out"
setup e
rm -rf "$W/e/remotes/tlaniapbx/tlania-config_helpers"
out=$(gp e --apply --i-understand --confirm 'make 26 repositories public' 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'tlania-config_helpers: anonymous clone FAIL' <<< "$out" && ok "--apply reports a failing anonymous clone" || bad "--apply clone fail rc=$rc: $out"
# GitHub bloquea un repositorio justo tras el cambio a público: la llamada de protección se reintenta, no es fatal
setup lk; echo '^api -X PUT repos/tlaniapbx/tlania-framework/branches/main/protection' > "$W/lk/lock.re"; echo 2 > "$W/lk/lock.times"
out=$(GP_LOCK_WAIT=0 gp lk --apply --i-understand --confirm 'make 26 repositories public' 2>&1); rc=$?
[ "$rc" = 0 ] && [ "$(grep -c '(LOCKED)' "$W/lk/calls.log")" = 2 ] && grep -q 'locked by GitHub.*retry 2 of' <<< "$out" &&
    jq -e '.enforce_admins == true' "$W/lk/state/tlania-framework/protection" > /dev/null &&
    ok "--apply: a repository locked by GitHub after the switch is retried until it accepts the protection" || bad "--apply lock retry rc=$rc: $(grep -c LOCKED "$W/lk/calls.log") locked: $out"
setup lk2; echo '^api -X PUT repos/tlaniapbx/tlania-framework/branches/main/protection' > "$W/lk2/lock.re"; echo 99 > "$W/lk2/lock.times"
out=$(GP_LOCK_WAIT=0 GP_LOCK_TRIES=3 gp lk2 --apply --i-understand --confirm 'make 26 repositories public' 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'failed: gh: Repository has been locked' <<< "$out" && [ "$(grep -c '(LOCKED)' "$W/lk2/calls.log")" = 3 ] &&
    ok "--apply: a repository that stays locked stops the run after the retries, naming the error" || bad "--apply lock exhausted rc=$rc: $out"


# --- pruebas del verificador (primer lote de correcciones)
C24='make 26 repositories public'
man() { printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$2" "$3" "$4" x 2026-11-23T00:00:00Z "$5" "$6" >> "$W/$1/archive/MANIFEST.tsv"; }
dels() { grep -- '-X DELETE' "$W/$1/calls.log" | grep -v NOOP | awk '{print $4}' | tr '\n' ' '; }
setup p7; runs p7 tlania-firstboot 11; man p7 tlania-firstboot run-log 11 0 expired
out=$(gp p7 --purge-actions --i-understand --confirm 'delete 1 runs and 0 artifacts in 1 repositories' 2>&1); rc=$?
[ "$rc" = 1 ] && [ -z "$(dels p7)" ] && ok "P7: a run log recorded as expired is not archived (nothing deleted)" || bad "P7 rc=$rc del=$(dels p7): $out"
setup p9; arts p9 tlania-firstboot 21; man p9 tlania-firstboot artifact 21 0 expired
out=$(gp p9 --purge-actions --i-understand --confirm 'delete 0 runs and 1 artifacts in 1 repositories' 2>&1); rc=$?
[ "$rc" = 1 ] && [ -z "$(dels p9)" ] && ok "P9: 'expired' in MANIFEST refused while the API lists the artifact as not expired" || bad "P9 rc=$rc del=$(dels p9): $out"
setup p9b; arts p9b tlania-firstboot 21; man p9b tlania-firstboot artifact 21 0 expired
jq -c '.artifacts[0].expired = true' "$W/p9b/state/tlania-firstboot/arts.json" > "$W/p9b/x" && mv "$W/p9b/x" "$W/p9b/state/tlania-firstboot/arts.json"
out=$(gp p9b --purge-actions --i-understand --confirm 'delete 0 runs and 1 artifacts in 1 repositories' 2>&1); rc=$?
[ "$rc" = 0 ] && [ "$(dels p9b)" = "repos/tlaniapbx/tlania-firstboot/actions/artifacts/21 " ] && ok "P9b: an artifact expired on GitHub and recorded expired is purged" || bad "P9b rc=$rc: $out"
setup p8; runs p8 tlania-firstboot 11; mkdir -p "$W/p8/archive/tlania-firstboot/logs"; : > "$W/p8/archive/tlania-firstboot/logs/run-11.zip"
man p8 tlania-firstboot run-log 11 0 "$(sha256sum < /dev/null | cut -d' ' -f1)"
out=$(gp p8 --purge-actions --i-understand --confirm 'delete 1 runs and 0 artifacts in 1 repositories' 2>&1); rc=$?
[ "$rc" = 1 ] && [ -z "$(dels p8)" ] && ok "P8: a zero-size archived file is refused" || bad "P8 rc=$rc del=$(dels p8): $out"
setup p8s; runs p8s tlania-firstboot 11; archived p8s tlania-firstboot run-log 11 L11
sed -i '$s/\t4\t/\t5\t/' "$W/p8s/archive/MANIFEST.tsv"
out=$(gp p8s --purge-actions --i-understand --confirm 'delete 1 runs and 0 artifacts in 1 repositories' 2>&1); rc=$?
[ "$rc" = 1 ] && [ -z "$(dels p8s)" ] && ok "P8 size: a file whose size differs from the MANIFEST size column is refused" || bad "P8s rc=$rc: $out"
setup p8b; runs p8b tlania-firstboot 11; echo 'actions/runs/11/logs' > "$W/p8b/noop.re"
out=$(gp p8b --purge-actions --i-understand --confirm 'delete 1 runs and 0 artifacts in 1 repositories' 2>&1); rc=$?
[ "$rc" = 1 ] && [ -z "$(dels p8b)" ] && [ "$(wc -l < "$W/p8b/archive/MANIFEST.tsv")" = 1 ] &&
    ok "P8b: an empty download body (rc 0) is not archived and nothing is deleted" || bad "P8b rc=$rc: $out"
setup p10; runs p10 tlania-firstboot 11; archived p10 tlania-firstboot run-log 11 L11
printf '%s\n' "jq -c '.workflow_runs += [{\"id\":99,\"name\":\"ci\",\"run_number\":99,\"created_at\":\"x\",\"status\":\"completed\"}] | .total_count = 1' $W/p10/state/tlania-config_helpers/runs.json > $W/p10/y && mv $W/p10/y $W/p10/state/tlania-config_helpers/runs.json" > "$W/p10/hook"
printf '%s\n' '-X DELETE' > "$W/p10/hook.re"
out=$(gp p10 --purge-actions --i-understand --confirm 'delete 1 runs and 0 artifacts in 1 repositories' 2>&1); rc=$?
[ "$rc" = 1 ] && [ "$(dels p10)" = "repos/tlaniapbx/tlania-firstboot/actions/runs/11 " ] && grep -q 'tlania-config_helpers: still 1 runs' <<< "$out" &&
    ok "P10: a run created after the listing is not deleted and is reported (re-run)" || bad "P10 rc=$rc del=$(dels p10): $out"
setup p10b; runs p10b tlania-firstboot 11 12; archived p10b tlania-firstboot run-log 11 L11; archived p10b tlania-firstboot run-log 12 L12
printf '%s\n' '-X DELETE repos/tlaniapbx/tlania-firstboot/actions/runs/11' > "$W/p10b/fail.re"
out=$(gp p10b --purge-actions --i-understand --confirm 'delete 2 runs and 0 artifacts in 1 repositories' 2>&1); rc=$?
[ "$rc" = 1 ] && ! grep -q 'runs/12' "$W/p10b/calls.log" && grep -q 'stopped at tlania-firstboot' <<< "$out" &&
    ok "P10b: a failing DELETE stops the purge before the next id" || bad "P10b rc=$rc: $out"
setup p4; echo '^api repos/tlaniapbx/tlania-firstboot/branches/main/protection$' > "$W/p4/fail.re"; echo 1 > "$W/p4/fail.after"
out=$(gp p4 --apply --i-understand --confirm "$C24" 2>&1); rc=$?
[ "$rc" = 1 ] && ! grep -q 'tlania-config_helpers -f visibility' "$W/p4/calls.log" &&
    grep -q '^already public: tlania-framework tlania-email_admin tlania-firstboot$' <<< "$out" &&
    ok "P4: protection read-back failure stops before the next repository; already-public summary" || bad "P4 rc=$rc: $out"
setup p4b; echo '^api repos/tlaniapbx/tlania-firstboot$' > "$W/p4b/fail.re"; echo 1 > "$W/p4b/fail.after"
out=$(gp p4b --apply --i-understand --confirm "$C24" 2>&1); rc=$?
[ "$rc" = 1 ] && ! grep -q 'tlania-config_helpers -f visibility' "$W/p4b/calls.log" && ok "P4b: repository read-back failure stops the switch" || bad "P4b rc=$rc: $out"
setup p4c; echo '^api -X PATCH repos/tlaniapbx/tlania-firstboot --input' > "$W/p4c/noop.re"
out=$(gp p4c --apply --i-understand --confirm "$C24" 2>&1); rc=$?
[ "$rc" = 1 ] && ! grep -q 'tlania-config_helpers -f visibility' "$W/p4c/calls.log" && ok "P4c: a security PATCH accepted but not applied stops the switch" || bad "P4c rc=$rc: $out"
setup p3; echo '^api -X PATCH repos/tlaniapbx/tlania-firstboot -f visibility' > "$W/p3/fail.re"
out=$(gp p3 --apply --i-understand --confirm "$C24" 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q '^already public: tlania-framework tlania-email_admin$' <<< "$out" && ok "P3: a failed switch prints the already-public summary" || bad "P3 rc=$rc: $out"
setup p6; echo '^api -X DELETE repos/tlaniapbx/tlania-firstboot/keys/' > "$W/p6/noop.re"; echo '^api repos/tlaniapbx/tlania-firstboot/keys' > "$W/p6/fail.re"; echo 1 > "$W/p6/fail.after"
out=$(gp p6 --apply --i-understand --confirm "$C24" 2>&1); rc=$?
[ "$rc" = 1 ] && ! grep -q 'tlania-firstboot: no deploy key' <<< "$out" && ok "P6: a failing deploy-key read-back is not success" || bad "P6 rc=$rc: $out"
setup p6b; echo '^api -X DELETE repos/tlaniapbx/tlania-firstboot/' > "$W/p6b/noop.re"; echo '^api repos/tlaniapbx/tlania-firstboot$' > "$W/p6b/fail.re"; echo 2 > "$W/p6b/fail.after"
out=$(gp p6b --apply --i-understand --confirm "$C24" 2>&1); rc=$?
[ "$rc" = 1 ] && ! grep -q 'tlania-firstboot: no deploy key' <<< "$out" && ok "P6b: deletes that did nothing are caught by the read-back" || bad "P6b rc=$rc: $out"
setup p15
for r in $ORDER; do
    jq -c '.visibility="public"|.security_and_analysis={"secret_scanning":{"status":"enabled"},"secret_scanning_push_protection":{"status":"enabled"}}' "$W/p15/state/$r/repo.json" > "$W/p15/x" && mv "$W/p15/x" "$W/p15/state/$r/repo.json"
    echo '{"allow_force_pushes":true,"allow_deletions":false,"enforce_admins":false}' > "$W/p15/state/$r/protection"
done
out=$(gp p15 --apply --i-understand --confirm "$C24" 2>&1); rc=$?
[ "$rc" = 0 ] && [ "$(grep -c 'branches/main/protection --input' "$W/p15/calls.log")" = 25 ] &&
    jq -e '.allow_force_pushes == false and .enforce_admins == true' "$W/p15/state/tlania-firstboot/protection" > /dev/null &&
    ok "P15: weak protection on an already-public repository is replaced" || bad "P15 rc=$rc: $out"
setup p16; for r in $ORDER; do echo '{"default_workflow_permissions":"read","can_approve_pull_request_reviews":true}' > "$W/p16/state/$r/wf.json"; done
out=$(gp p16 --apply --i-understand --confirm "$C24" 2>&1); rc=$?
[ "$rc" = 0 ] && [ "$(grep -c 'permissions/workflow --input' "$W/p16/calls.log")" = 25 ] &&
    [ "$(jq -r .can_approve_pull_request_reviews "$W/p16/state/tlania-firstboot/wf.json")" = false ] &&
    ok "P16: read permissions with PR approval allowed are corrected" || bad "P16 rc=$rc: $out"
setup p16b; echo '^api -X PUT repos/tlaniapbx/tlania-firstboot/actions/permissions/workflow' > "$W/p16b/noop.re"
out=$(gp p16b --apply --i-understand --confirm "$C24" 2>&1); rc=$?
[ "$rc" = 1 ] && ! grep -q -- '-f visibility' "$W/p16b/calls.log" && ok "P16b: a workflow-permissions PUT that did nothing stops before any switch" || bad "P16b rc=$rc: $out"
setup pg
gr=$( (
    export FAKEGH_DIR=$W/pg
    . "$S"; set +e
    GP_TOKEN_FILE=$W/token GP_ORDER=$(printf '%s\n' $ORDER)
    for ep in repos/tlaniapbx/tlania.firstboot repos/tlaniapbx/tlania-firstboot/../../other/x repos/tlaniapbx/../tlania-firstboot \
        repos/other/tlania-firstboot repos/tlaniapbx/tlania-repo repos/tlaniapbx/Biografia 'repos/tlaniapbx/tlania-firstboot?x' \
        repos/TLANIAPBX/tlania-firstboot repos/tlaniapbx/tlania-firstboot/keys/1; do
        gp_write DELETE "$ep" > /dev/null 2>&1; printf '%s ' "$?"
    done ) )
[ "$gr" = "1 1 1 1 1 1 1 1 0 " ] && [ "$(grep -c -- '-X' "$W/pg/calls.log")" = 1 ] && ok "P1/B3: the write guard refuses lookalikes, '..', other owners and repositories" || bad "guard: $gr"
for l in "Biografia" "tlania-repo" "tlania-framework"; do
    { cat "$W/components.list"; echo "$l"; } > "$W/bad.list"
    out=$(FAKEGH_DIR=$W/pg "$S" --plan --components "$W/bad.list" --token-file "$W/token" 2>&1); rc=$?
    [ "$rc" = 2 ] && ! grep -q 'visibility=public' <<< "$out" && ok "P2/B4: a list adding '$l' refuses" || bad "list +$l rc=$rc: $out"
done
setup pc
out=$(GP_CONFIRM="$C24" gp pc --apply --i-understand < /dev/null 2>&1); rc=$?
[ "$rc" = 2 ] && [ "$(writes pc)" = 0 ] && ok "GP_CONFIRM in the environment does not answer the confirmation" || bad "env confirm rc=$rc: $out"
chmod 644 "$W/token"
out=$(gp pc --check 2>&1); rc=$?
chmod 600 "$W/token"
[ "$rc" = 2 ] && grep -q 'mode 0600' <<< "$out" && ok "a token file not 0600 refuses" || bad "token mode rc=$rc: $out"
grep -q '^curl -q ' "$W/a/calls.log" && ok "the anonymous curl ignores any .curlrc (-q)" || bad "curl -q: $(grep curl "$W/a/calls.log" | head -1)"

# --- tlania-repo: creado público tras tlania-distro; Pages desde main /; protecciones
SR=repos/tlaniapbx/tlania-repo
setup s1
out=$(gp s1 --check 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q '^  tlania-repo: missing → will be created' <<< "$out" && grep -q 'check: 25 repositories and tlania-repo, no blocker' <<< "$out" &&
    ok "C4 --check: tlania-repo reported as missing → will be created (not a blocker)" || bad "C4 --check rc=$rc: $out"
out=$(gp s1 --plan 2>&1); rc=$?
lv=$(grep -n -- 'tlania-distro -f visibility=public' <<< "$out" | cut -d: -f1)
cr=$(grep -n -- '^gh api -X POST user/repos -f name=tlania-repo -F private=false -F auto_init=false$' <<< "$out" | cut -d: -f1)
fd=$(grep -n -- '-X DELETE' <<< "$out" | head -1 | cut -d: -f1)
[ "$rc" = 0 ] && grep -q 'tlania-repo: missing → will be created' <<< "$out" && [ -n "$cr" ] && [ "$cr" -gt "$lv" ] && [ "$cr" -lt "$fd" ] &&
    grep -q "^gh api -X PATCH $SR --input security.json$" <<< "$out" &&
    grep -q "^gh api -X POST $SR/pages --input pages.json$" <<< "$out" &&
    grep -q "^gh api -X PUT $SR/branches/main/protection --input protection.json$" <<< "$out" &&
    grep -q '"source":{"branch":"main","path":"/"}' <<< "$out" && ! grep -qE "DELETE $SR(/| |$)" <<< "$out" &&
    ok "C4 --plan: tlania-repo created after tlania-distro and before the key deletions; Pages main / and protections listed" || bad "C4 --plan rc=$rc: $out"
[ "$(writes s1)" = 0 ] && ! grep -q 'user/repos' "$W/s1/calls.log" && ok "C4 --check/--plan create nothing" || bad "C4 check/plan wrote"
out=$(gp s1 --apply --i-understand --confirm 'make 25 repositories public' 2>&1); rc=$?
[ "$rc" = 2 ] && ! grep -q 'user/repos' "$W/s1/calls.log" && [ ! -e "$W/s1/state/tlania-repo" ] &&
    ok "C4 --apply: the old 25-repository confirmation (before tlania-theme) is refused, tlania-repo not created" || bad "C4 gate rc=$rc: $out"
out=$(gp s1 --apply --i-understand --confirm 'make 26 repositories public' 2>&1); rc=$?
L=$W/s1/calls.log
lv=$(grep -n -- 'tlania-distro -f visibility=public' "$L" | cut -d: -f1)
cr=$(grep -n -- '-X POST user/repos -f name=tlania-repo' "$L" | cut -d: -f1)
ss=$(grep -n -- "-X PATCH $SR --input" "$L" | cut -d: -f1)
fd=$(grep -n -- '-X DELETE' "$L" | head -1 | cut -d: -f1)
[ "$rc" = 0 ] && [ -n "$cr" ] && [ "$cr" -gt "$lv" ] && [ "$ss" -gt "$cr" ] && [ "$fd" -gt "$ss" ] &&
    [ "$(jq -r '[.visibility, .security_and_analysis.secret_scanning.status, .security_and_analysis.secret_scanning_push_protection.status]|join(",")' "$W/s1/state/tlania-repo/repo.json")" = public,enabled,enabled ] &&
    grep -q 'tlania-repo: main absent' <<< "$out" && ! grep -q "POST $SR/pages" "$L" && grep -q 'tlania-repo: anonymous clone ok, HTTP 200' <<< "$out" &&
    ok "C4 --apply: created public after tlania-distro, secret scanning + push protection right after, Pages/protection wait for main" || bad "C4 --apply rc=$rc: $out"
! grep -qE "DELETE $SR(/| |$)" "$L" && ok "C4 --apply: tlania-repo keeps its deploy key (the release deploy writes with it)" || bad "C4 site key deleted"
out=$(gp s1 --apply --i-understand --confirm 'make 26 repositories public' 2>&1); rc=$?
[ "$rc" = 0 ] && ! grep -q -- '-X' <<< "$(sed -n '/== 1/,$p' <<< "$out")" && [ "$(grep -c 'user/repos' "$L")" = 1 ] &&
    ok "C4 --apply re-run before the first deploy: no write, not created twice" || bad "C4 re-run rc=$rc: $out"
sitetree s1; : > "$L"
out=$(gp s1 --apply --i-understand --confirm 'make 26 repositories public' 2>&1); rc=$?
pg=$(grep -n -- "-X POST $SR/pages --input" "$L" | cut -d: -f1); pr=$(grep -n -- "-X PUT $SR/branches/main/protection" "$L" | cut -d: -f1)
[ "$rc" = 0 ] && [ -n "$pg" ] && [ -n "$pr" ] && [ "$(jq -c .source "$W/s1/state/tlania-repo/pages.json")" = '{"branch":"main","path":"/"}' ] &&
    jq -e '.allow_force_pushes == false and .allow_deletions == false and .enforce_admins == true' "$W/s1/state/tlania-repo/protection" > /dev/null &&
    ok "C4 --apply after the first deploy: Pages from main / and main protection, read back" || bad "C4 pages rc=$rc: $out"
: > "$L"
out=$(gp s1 --apply --i-understand --confirm 'make 26 repositories public' 2>&1); rc=$?
[ "$rc" = 0 ] && [ "$(writes s1)" = 0 ] && grep -q 'tlania-repo: public, Pages main /, main protected' <<< "$out" &&
    ok "C4 --apply idempotent once tlania-repo is complete" || bad "C4 idempotent rc=$rc: $out"
out=$(gp s1 --check 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q '^  tlania-repo: public, main yes, Pages main /, protection on, secret scanning enabled, push protection enabled$' <<< "$out" &&
    ok "C4 --check reports an existing tlania-repo" || bad "C4 check existing rc=$rc: $out"
setup s2; site s2 private; sitetree s2
out=$(gp s2 --apply --i-understand --confirm 'make 26 repositories public' 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q -- "-X PATCH $SR -f visibility=public" "$W/s2/calls.log" && ! grep -q 'user/repos' "$W/s2/calls.log" &&
    [ "$(jq -r .visibility "$W/s2/state/tlania-repo/repo.json")" = public ] && [ -e "$W/s2/state/tlania-repo/pages.json" ] &&
    [ "$(jq length "$W/s2/state/tlania-repo/keys.json")" = 1 ] && ! grep -q "$SR/keys/900" "$W/s2/calls.log" &&
    ok "C4 --apply: an existing private tlania-repo with the APT tree is switched, not re-created; its deploy key stays" || bad "C4 private rc=$rc: $out"
setup s3; site s3 public
jq -c '.owner.login = "someone-else" | .full_name = "someone-else/tlania-repo"' "$W/s3/state/tlania-repo/repo.json" > "$W/s3/x" && mv "$W/s3/x" "$W/s3/state/tlania-repo/repo.json"
out=$(gp s3 --check 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'tlania-repo: .*BLOCKER: .*not owned by tlaniapbx' <<< "$out" && ok "C4 --check: a tlania-repo not owned by tlaniapbx is a blocker" || bad "C4 owner check rc=$rc: $out"
out=$(gp s3 --apply --i-understand --confirm 'make 26 repositories public' 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'nothing changed' <<< "$out" && [ "$(writes s3)" = 0 ] && ok "C4 --apply refuses a tlania-repo not owned by tlaniapbx (nothing changed)" || bad "C4 owner apply rc=$rc: $out"
setup s4; site s4 public; sitetree s4
jq -c '. + [{"name":"README.md","type":"file"},{"name":"src","type":"dir"}]' "$W/s4/state/tlania-repo/contents.json" > "$W/s4/x" && mv "$W/s4/x" "$W/s4/state/tlania-repo/contents.json"
out=$(gp s4 --apply --i-understand --confirm 'make 26 repositories public' 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'tlania-repo: .*BLOCKER: .*unexpected content: README.md src' <<< "$out" && [ "$(writes s4)" = 0 ] &&
    ok "C4: a tlania-repo with unexpected content refuses --apply (nothing changed)" || bad "C4 content rc=$rc: $out"
setup s5; site s5 public; echo '[{"name":"gh-pages"}]' > "$W/s5/state/tlania-repo/branches.json"
out=$(gp s5 --check 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'tlania-repo: .*BLOCKER: .*unexpected branches: gh-pages' <<< "$out" && ok "C4: an unexpected branch in tlania-repo is a blocker" || bad "C4 branch rc=$rc: $out"
setup s6; site s6 public; sitetree s6; echo '{"source":{"branch":"main","path":"/docs"}}' > "$W/s6/state/tlania-repo/pages.json"
out=$(gp s6 --check 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'tlania-repo: .*BLOCKER: .*Pages source main /docs, expected main /' <<< "$out" && ok "C4: Pages from another branch or folder is a blocker" || bad "C4 pages src rc=$rc: $out"
setup s7; echo "^api -X POST $SR/pages" > "$W/s7/noop.re"; site s7 public; sitetree s7
out=$(gp s7 --apply --i-understand --confirm 'make 26 repositories public' 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'tlania-repo: Pages read back' <<< "$out" && ok "C4: a Pages POST that did nothing is caught by the read-back" || bad "C4 pages noop rc=$rc: $out"
setup sg
gr=$( (
    export FAKEGH_DIR=$W/sg
    . "$S"; set +e
    GP_TOKEN_FILE=$W/token GP_ORDER=$(printf '%s\n' $ORDER)
    g() { local o; o=$(gp_write "$@" 2>&1); case $o in *refusing*) printf 'R ' ;; *) printf 'P ' ;; esac; }
    g POST user/repos -f name=tlania-repo -F private=false -F auto_init=false
    g POST user/repos -f name=Biografia -F private=false -F auto_init=false
    g POST user/repos -f name=tlania-repo -F private=true -F auto_init=false
    g POST orgs/tlaniapbx/repos -f name=tlania-repo -F private=false -F auto_init=false
    g DELETE $SR
    g DELETE $SR/keys/900
    g PATCH $SR/../tlania-repo --input /dev/null
    g PATCH $SR --input /dev/null
    g POST $SR/pages --input /dev/null
    g PUT $SR/branches/main/protection --input /dev/null ) )
[ "$gr" = "P R R R R R R R P P " ] && ok "C4 guard: only the tlania-repo creation and its PATCH/Pages/protection writes pass" || bad "C4 guard: $gr"

# --- pruebas del verificador (segundo lote de correcciones): TLANIA_REPO_DEPLOY_KEY, marcador pendiente, guardia, tipo de compilación de Pages
SIB8='TLANIA_FRAMEWORK_DEPLOY_KEY TLANIA_EMAIL_ADMIN_DEPLOY_KEY TLANIA_CONFIG_HELPERS_DEPLOY_KEY TLANIA_SYSTEM_DEPLOY_KEY TLANIA_TLANIAPBX_DEPLOY_KEY TLANIA_PBX_DEPLOY_KEY TLANIA_REPORTS_DEPLOY_KEY TLANIA_AGENDA_DEPLOY_KEY'
# addsec NAME REPO SECRET...: secretos de Actions a nivel de repositorio
addsec() { local F=$W/$1 r=$2 s; shift 2; for s in "$@"; do
    jq -c ". + [{\"name\":\"$s\"}]" "$F/state/$r/secrets.json" > "$F/x" && mv "$F/x" "$F/state/$r/secrets.json"; done; }
# A2: orden realista: apply #1 crea tlania-repo; el mantenedor agrega la llave de escritura y (por error) un
# secreto de repositorio en tlania-distro; el primer deploy; apply #2 debe negarse, nunca eliminarlo
setup a2
out=$(gp a2 --apply --i-understand --confirm "$C24" 2>&1); rc=$?
addsec a2 tlania-distro TLANIA_REPO_DEPLOY_KEY
echo '[{"id":900,"title":"release-deploy","read_only":false}]' > "$W/a2/state/tlania-repo/keys.json"
sitetree a2; : > "$W/a2/calls.log"
out=$(gp a2 --apply --i-understand --confirm "$C24" 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'tlania-distro .*BLOCKER: .*TLANIA_REPO_DEPLOY_KEY is a repository secret.*environment secret of environment release' <<< "$out" &&
    grep -q 'nothing changed' <<< "$out" && [ "$(writes a2)" = 0 ] &&
    jq -e 'any(.[]; .name == "TLANIA_REPO_DEPLOY_KEY")' "$W/a2/state/tlania-distro/secrets.json" > /dev/null &&
    ok "A2: TLANIA_REPO_DEPLOY_KEY as a repository secret of tlania-distro blocks --apply; it is never deleted" || bad "A2 rc=$rc: $out"
out=$(gp a2 --check 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'check: BLOCKED' <<< "$out" && ok "A2: --check blocks on TLANIA_REPO_DEPLOY_KEY as a repository secret" || bad "A2 check rc=$rc: $out"
setup a3; addsec a3 tlania-release TLANIA_REPO_DEPLOY_KEY TLANIA_OTHER_DEPLOY_KEY; addsec a3 tlania-firstboot $SIB8
out=$(gp a3 --apply --i-understand --confirm "$C24" 2>&1); rc=$?
[ "$rc" = 0 ] && ! grep -qE -- '-X DELETE .*secrets/(TLANIA_REPO|TLANIA_OTHER)_DEPLOY_KEY' "$W/a3/calls.log" &&
    [ "$(jq -r '.[].name' "$W/a3/state/tlania-release/secrets.json" | sort | tr '\n' ' ')" = "OTHER_SECRET TLANIA_OTHER_DEPLOY_KEY TLANIA_REPO_DEPLOY_KEY " ] &&
    [ "$(jq -r '.[].name' "$W/a3/state/tlania-firstboot/secrets.json" | tr '\n' ' ')" = "OTHER_SECRET " ] &&
    ok "A2: step 3 deletes exactly the 8 sibling secret names, never TLANIA_REPO_DEPLOY_KEY or another *_DEPLOY_KEY" || bad "A2 names rc=$rc: $out"
gr=$( ( export FAKEGH_DIR=$W/a3; . "$S"; set +e
    # shellcheck disable=SC2154  # SECS is an associative array of the sourced script: x is a key
    SECS[x]=$(printf '%s\n' $SIB8 TLANIA_REPO_DEPLOY_KEY TLANIA_OTHER_DEPLOY_KEY OTHER_SECRET); gp_dksecs x | tr '\n' ' ' ) )
[ "$gr" = "$SIB8 " ] && ok "A2: gp_dksecs selects only the 8 sibling names" || bad "A2 gp_dksecs: $gr"
# B: tlania-repo creado (público) pero falla su lectura posterior: el resumen de detención lo lista como público
setup bb; echo "^api $SR\$" > "$W/bb/fail.re"; echo 1 > "$W/bb/fail.after"
out=$(gp bb --apply --i-understand --confirm "$C24" 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q '^already public: .*tlania-distro tlania-repo$' <<< "$out" &&
    ok "B: a tlania-repo created public whose read back fails is in the already-public summary" || bad "B rc=$rc: $out"
# H: un error de lectura distinto de 404 es un bloqueador, nunca "falta → se creará"
setup hh; echo "^api $SR\$" > "$W/hh/fail.re"
out=$(gp hh --check 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q '^  tlania-repo: BLOCKER: cannot read tlania-repo (HTTP 500)$' <<< "$out" && ! grep -q 'will be created' <<< "$out" &&
    ok "H: tlania-repo unreadable (HTTP 500) is reported as a blocker, not as missing" || bad "H rc=$rc: $out"
out=$(gp hh --plan 2>&1)
! grep -q 'user/repos' <<< "$out" && ok "H: --plan lists no creation for an unreadable tlania-repo" || bad "H plan: $out"
# I: la guardia deja pasar solo los PATCH de visibility=public y security.json de tlania-repo
setup ii
gr=$( (
    export FAKEGH_DIR=$W/ii
    . "$S"; set +e
    GP_TOKEN_FILE=$W/token GP_ORDER=$(printf '%s\n' $ORDER)
    g() { local o; o=$(gp_write "$@" 2>&1); case $o in *refusing*) printf 'R ' ;; *) printf 'P ' ;; esac; }
    g PATCH $SR -f visibility=private
    g PATCH $SR -F archived=true
    g PATCH $SR -f name=other
    g PATCH $SR -f default_branch=x
    g PATCH $SR -f visibility=public -f name=other
    g PATCH $SR --input "$W/token"
    g PATCH $SR -f visibility=public
    printf '%s\n' "$GP_SA_JSON" > "$GP_TMP/security.json"; g PATCH $SR --input "$GP_TMP/security.json" ) )
[ "$gr" = "R R R R R R P P " ] && ok "I: tlania-repo PATCH only with -f visibility=public or --input security.json" || bad "I guard: $gr"
# marcador pendiente: hasta que existan main, Pages y la protección, --check y --apply dicen PENDING, no completo
setup pe
out=$(gp pe --apply --i-understand --confirm "$C24" 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q '^public: 26 repositories; .*tlania-repo PENDING (Pages/protection)' <<< "$out" && ! grep -q 'complete' <<< "$(tail -1 <<< "$out")" &&
    ok "pending: --apply before the first deploy ends with tlania-repo PENDING (Pages/protection)" || bad "pending apply rc=$rc: $out"
out=$(gp pe --check 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q '^  tlania-repo: public, main no, .*PENDING (Pages/protection)' <<< "$out" &&
    grep -q '^check: .*no blocker; tlania-repo PENDING (Pages/protection)' <<< "$out" &&
    ok "pending: --check marks tlania-repo PENDING (Pages/protection) while main is absent" || bad "pending check rc=$rc: $out"
sitetree pe
out=$(gp pe --check 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q '^  tlania-repo: public, main yes, Pages off, .*PENDING (Pages/protection)' <<< "$out" &&
    ok "pending: --check still PENDING with main but without Pages and protection" || bad "pending check2 rc=$rc: $out"
out=$(gp pe --apply --i-understand --confirm "$C24" 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q '^public: 26 repositories; .*tlania-repo complete$' <<< "$(tail -1 <<< "$out")" &&
    ok "pending: --apply after the first deploy ends with tlania-repo complete" || bad "pending done rc=$rc: $out"
# K: Pages compilado por un workflow (no desde la rama) es un bloqueador
setup kk; site kk public; sitetree kk; sitedone kk; jq -c '.build_type = "workflow"' "$W/kk/state/tlania-repo/pages.json" > "$W/kk/x" && mv "$W/kk/x" "$W/kk/state/tlania-repo/pages.json"
out=$(gp kk --check 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'tlania-repo: .*BLOCKER: .*Pages build_type workflow, expected legacy' <<< "$out" &&
    ok "K: Pages with build_type workflow is a blocker" || bad "K rc=$rc: $out"
setup kl; site kl public; sitetree kl; sitedone kl
out=$(gp kl --check 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q '^  tlania-repo: public, main yes, Pages main /, protection on, secret scanning enabled, push protection enabled$' <<< "$out" && ok "K: Pages legacy from main / is accepted" || bad "K ok rc=$rc: $out"
# L: --apply crea Pages como compilación de rama y verifica el tipo de compilación que lee de vuelta
setup ll; site ll public; sitetree ll
out=$(gp ll --apply --i-understand --confirm "$C24" 2>&1); rc=$?
[ "$rc" = 0 ] && [ "$(jq -r .build_type "$W/ll/state/tlania-repo/pages.json")" = legacy ] && ok "L: --apply creates Pages with build_type legacy" || bad "L rc=$rc: $out"
setup lm; site lm public; sitetree lm
echo "^api -X POST $SR/pages" > "$W/lm/noop.re"; echo "^api -X POST $SR/pages" > "$W/lm/hook.re"
printf '%s\n' "echo '{\"build_type\":\"workflow\",\"source\":{\"branch\":\"main\",\"path\":\"/\"}}' > $W/lm/state/tlania-repo/pages.json" > "$W/lm/hook"
out=$(gp lm --apply --i-understand --confirm "$C24" 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q "tlania-repo: Pages read back 'workflow main /', expected 'legacy main /'" <<< "$out" &&
    ok "L: Pages read back as a workflow build stops --apply" || bad "L readback rc=$rc: $out"

# --- el token: solo en el entorno de gh, nunca en argv ni en la salida
all=$(cat "$W"/*/calls.log)
! grep -qF "$TOKEN" <<< "$all" && ok "the token never appears in any gh/curl argv" || bad "token in argv"
! grep -q BAD "$W"/*/token.log && [ "$(cat "$W"/*/token.log | grep -c ok)" -gt 50 ] && ok "every gh call received the token in GH_TOKEN" || bad "token env: $(sort "$W"/*/token.log | uniq -c)"
out=$(GH_TOKEN=ambient GITHUB_TOKEN=ambient gp a --check 2>&1; gp a --plan 2>&1)
! grep -qF "$TOKEN" <<< "$out" && ! grep -q BAD "$W/a/token.log" && ok "the token is never printed; an ambient GH_TOKEN is ignored" || bad "token printed or ambient used"

echo "go_public_test: $pass passed, $failed failed"
[ "$failed" = 0 ]
