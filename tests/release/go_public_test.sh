#!/bin/bash
# shellcheck disable=SC2015,SC2016  # ok/bad return 0; literal bodies of the fake gh
# go_public_test.sh: lab/go-public.sh (T20.6) against a fake `gh` on PATH that serves a small
# state tree, a fake `curl`, and local bare repositories for the anonymous clone; no network,
# no real repository or account is touched.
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
REPOS="tlania-framework tlania-aa tlania-email_admin tlania-asterisk tlania-bb tlania-release"
ORDER="tlania-framework tlania-email_admin tlania-aa tlania-bb tlania-asterisk tlania-release tlania-distro"
printf '%s\n' '# test list' $REPOS > "$W/components.list"
mkdir -p "$W/bin"

# --- fake gh: state in $FAKE/state/<repo>/; every call logged (argv) to $FAKE/calls.log; the
# token it received compared with $FAKE/expected-token (result in $FAKE/token.log)
cat > "$W/bin/gh" <<'EOF'
#!/bin/bash
F=$FAKEGH_DIR
printf '%s\n' "$*" >> "$F/calls.log"
if [ "${GH_TOKEN:-}" = "$(cat "$F/expected-token")" ]; then echo ok >> "$F/token.log"; else echo BAD >> "$F/token.log"; fi
[ "$1" = api ] || exit 9
shift
m=GET ep='' input='' slurp=0 vis=''
while [ $# -gt 0 ]; do
    case $1 in
        -X) m=$2; shift ;;
        --input) input=$2; shift ;;
        --paginate) ;;
        --slurp) slurp=1 ;;
        -f) vis=${2#visibility=}; shift ;;
        *) ep=$1 ;;
    esac
    shift
done
p=${ep%%\?*}
die() { echo "gh: $2 (HTTP $1)" >&2; exit 1; }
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
    "GET branches/main/protection")
        [ "$(jq -r .visibility "$D/repo.json")" = public ] || die 403 "Upgrade to GitHub Pro or make this repository public to enable this feature."
        [ -e "$D/protection" ] && echo '{"enforce_admins":{"enabled":true}}' || die 404 "Branch not protected" ;;
    "PUT branches/main/protection") cp "$input" "$D/protection" ;;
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

# setup NAME: state tree $W/NAME/state (every repository private, default main, one deploy key,
# two deploy-key secrets plus OTHER_SECRET, no runs or artifacts), archive $W/NAME/archive with
# a MANIFEST header, bare repositories $W/NAME/remotes/tlaniapbx/<repo> for the clone check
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
        git init -q "$W/seed-$1-$r" && git -C "$W/seed-$1-$r" commit -q --allow-empty -m init &&
            git clone -q --bare "$W/seed-$1-$r" "$F/remotes/tlaniapbx/$r" && rm -rf "$W/seed-$1-$r"
    done
}
# runs REPO ID...: completed runs; arts REPO ID...: artifacts named a-ID
runs() { local F=$W/$1 r=$2 id; shift 2; for id in "$@"; do
    jq -c ".workflow_runs += [{\"id\":$id,\"name\":\"ci\",\"run_number\":$id,\"created_at\":\"2026-11-23T00:00:00Z\",\"status\":\"completed\"}] | .total_count = (.workflow_runs|length)" "$F/state/$r/runs.json" > "$F/x" && mv "$F/x" "$F/state/$r/runs.json"; done; }
arts() { local F=$W/$1 r=$2 id; shift 2; for id in "$@"; do
    jq -c ".artifacts += [{\"id\":$id,\"name\":\"a-$id\",\"created_at\":\"2026-11-23T00:00:00Z\",\"expired\":false}] | .total_count = (.artifacts|length)" "$F/state/$r/arts.json" > "$F/x" && mv "$F/x" "$F/state/$r/arts.json"; done; }
# archived NAME REPO KIND ID FILE-CONTENT: an archive entry as the archive script wrote it
archived() {
    local A=$W/$1/archive f h
    if [ "$3" = run-log ]; then f=$2/logs/run-$4.zip; else f=$2/artifacts/artifact-$4-a-$4_.zip; fi
    mkdir -p "$A/$(dirname "$f")"; printf '%s\n' "$5" > "$A/$f"; h=$(sha256sum "$A/$f" | cut -d' ' -f1)
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$2" "$3" "$4" x 2026-11-23T00:00:00Z 1 "$h" >> "$A/MANIFEST.tsv"
}
gp() { local n=$1; shift; FAKEGH_DIR=$W/$n GOPUBLIC_CLONE_BASE=file://$W/$n/remotes GOPUBLIC_WEB_BASE=https://example.invalid \
    "$S" --components "$W/components.list" --archive "$W/$n/archive" --token-file "$W/token" "$@"; }
writes() { grep -cE -- '-X (PATCH|PUT|DELETE|POST)' "$W/$1/calls.log" || true; }

# --- gates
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
printf '%s\n' tlania-aa > "$W/short.list"
out=$(FAKEGH_DIR=$W/g "$S" --check --components "$W/short.list" --token-file "$W/token" 2>&1); rc=$?
[ "$rc" = 2 ] && grep -q 'lacks tlania-framework' <<< "$out" && ok "a list without the fixed names refuses" || bad "short list rc=$rc: $out"

# --- --check: blockers and the table
setup c
jq -c '.default_branch = "debian13"' "$W/c/state/tlania-aa/repo.json" > "$W/c/x" && mv "$W/c/x" "$W/c/state/tlania-aa/repo.json"
rm "$W/c/state/tlania-bb/main"
runs c tlania-release 5; arts c tlania-release 6
: > "$W/c/calls.log"
out=$(gp c --check 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q '^3 .*tlania-aa .*BLOCKER: default branch debian13, not main' <<< "$out" &&
    grep -q 'tlania-bb .*no main branch' <<< "$out" && grep -q 'tlania-release .*Actions not purged (1 runs, 1 artifacts' <<< "$out" &&
    ! grep -q 'tlania-framework .*BLOCKER' <<< "$out" && grep -q 'check: BLOCKED' <<< "$out" &&
    ok "--check reports default branch, missing main and unpurged Actions as blockers" || bad "--check blockers rc=$rc: $out"
grep -q '^1 .*tlania-framework .*private .*main .*yes .*n/a .*n/a .*n/a .*write .*1 .*3 ' <<< "$out" &&
    grep -q '  tlania-framework: TLANIA_FRAMEWORK_DEPLOY_KEY TLANIA_EMAIL_ADMIN_DEPLOY_KEY OTHER_SECRET' <<< "$out" &&
    ok "--check table: visibility, protection n/a while private, key and secret counts, secret names" || bad "--check table: $out"
[ "$(writes c)" = 0 ] && ! grep -q -- ' -X ' "$W/c/calls.log" && ok "--check makes GET calls only" || bad "--check wrote: $(cat "$W/c/calls.log")"

# --- --plan: exact calls, order, nothing executed
setup p
: > "$W/p/calls.log"
out=$(gp p --plan 2>&1); rc=$?
vis=$(grep -E '^gh api -X PATCH repos/tlaniapbx/[^ ]+ -f visibility=public$' <<< "$out" | awk '{print $5}' | sed 's#repos/tlaniapbx/##' | tr '\n' ' ')
[ "$rc" = 0 ] && [ "$vis" = "$ORDER " ] && ok "--plan: visibility switch in the T20.6 order ($vis)" || bad "--plan order rc=$rc '$vis': $out"
lastvis=$(grep -n -- '-f visibility=public' <<< "$out" | tail -1 | cut -d: -f1)
firstdel=$(grep -n -- '-X DELETE' <<< "$out" | head -1 | cut -d: -f1)
firstwf=$(grep -n -- 'actions/permissions/workflow --input' <<< "$out" | head -1 | cut -d: -f1)
firstvis=$(grep -n -- '-f visibility=public' <<< "$out" | head -1 | cut -d: -f1)
[ -n "$firstdel" ] && [ "$firstdel" -gt "$lastvis" ] && [ "$firstwf" -lt "$firstvis" ] &&
    ok "--plan: workflow permissions before any switch, deploy keys/secrets after the last switch" || bad "--plan phases: $out"
grep -q '^gh api -X DELETE repos/tlaniapbx/tlania-aa/keys/103   # ci-sibling-readonly$' <<< "$out" &&
    grep -q '^gh api -X DELETE repos/tlaniapbx/tlania-aa/actions/secrets/TLANIA_EMAIL_ADMIN_DEPLOY_KEY$' <<< "$out" &&
    ! grep -q 'secrets/OTHER_SECRET' <<< "$out" && ok "--plan: exact key ids and only *_DEPLOY_KEY secrets" || bad "--plan deletes: $out"
grep -q '^git -c credential.helper= clone -q --depth 1 file://.*/tlaniapbx/tlania-distro ' <<< "$out" &&
    ok "--plan ends with the anonymous clone per repository" || bad "--plan clone: $out"
[ "$(writes p)" = 0 ] && ok "--plan executes no write" || bad "--plan wrote: $(cat "$W/p/calls.log")"

# --- --purge-actions
setup u
runs u tlania-aa 11 12; arts u tlania-aa 21
archived u tlania-aa run-log 11 L11; archived u tlania-aa artifact 21 A21
touch "$W/u/state/tlania-aa/fail-12"          # run 12 not archived and its download fails
: > "$W/u/calls.log"
out=$(gp u --purge-actions --i-understand --confirm 'delete 2 runs and 1 artifacts in 1 repositories' 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'tlania-aa run 12 not in the archive' <<< "$out" && grep -q 'nothing deleted' <<< "$out" &&
    [ "$(writes u)" = 0 ] && ok "--purge-actions refuses when an id is missing from the archive (nothing deleted)" || bad "purge missing rc=$rc: $out"
rm "$W/u/state/tlania-aa/fail-12"
printf 'tampered\n' > "$W/u/archive/tlania-aa/logs/run-11.zip"
out=$(gp u --purge-actions --i-understand --confirm 'delete 2 runs and 1 artifacts in 1 repositories' 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'run 11: archived file missing or sha256 differs' <<< "$out" && [ "$(writes u)" = 0 ] &&
    ok "--purge-actions refuses when an archived file does not match its sha256" || bad "purge sha rc=$rc: $out"
printf 'L11\n' > "$W/u/archive/tlania-aa/logs/run-11.zip"
runs u tlania-bb 31; arts u tlania-bb 41
out=$(gp u --purge-actions --i-understand --confirm 'delete 2 runs and 1 artifacts in 1 repositories' 2>&1); rc=$?
[ "$rc" = 2 ] && [ "$(writes u)" = 0 ] && ok "--purge-actions: confirmation counts every fresh id (stale text refused)" || bad "purge stale confirm rc=$rc: $out"
out=$(gp u --purge-actions --i-understand --confirm 'delete 3 runs and 2 artifacts in 2 repositories' 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q 'none left' <<< "$out" &&
    [ "$(awk -F '\t' '$1 == "tlania-aa" && $3 == 12 {print $7}' "$W/u/archive/MANIFEST.tsv")" = "$(sha256sum "$W/u/archive/tlania-aa/logs/run-12.zip" | cut -d' ' -f1)" ] &&
    grep -q 'tlania-bb/artifacts/artifact-41-a-41_.zip' "$W/u/archive/SHA256SUMS" &&
    ok "--purge-actions downloads the missing ids into the archive (MANIFEST + SHA256SUMS), then deletes" || bad "purge ok rc=$rc: $out"
del=$(grep -- '-X DELETE' "$W/u/calls.log" | awk '{print $4}' | tr '\n' ' ')
[ "$del" = "repos/tlaniapbx/tlania-aa/actions/artifacts/21 repos/tlaniapbx/tlania-aa/actions/runs/11 repos/tlaniapbx/tlania-aa/actions/runs/12 repos/tlaniapbx/tlania-bb/actions/artifacts/41 repos/tlaniapbx/tlania-bb/actions/runs/31 " ] &&
    ok "--purge-actions deletes exactly the listed ids, artifacts before runs" || bad "purge deletes: $del"
[ "$(stat -c %a "$W/u/archive/tlania-aa/logs/run-12.zip")" = 600 ] && ok "downloaded archive files are 0600" || bad "mode $(stat -c %a "$W/u/archive/tlania-aa/logs/run-12.zip")"
setup v
runs v tlania-aa 51
jq -c '.workflow_runs[0].status = "in_progress"' "$W/v/state/tlania-aa/runs.json" > "$W/v/x" && mv "$W/v/x" "$W/v/state/tlania-aa/runs.json"
out=$(gp v --purge-actions --i-understand --confirm x 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'a run is not completed' <<< "$out" && [ "$(writes v)" = 0 ] && [ ! -e "$W/v/archive/tlania-aa/logs/run-51.zip" ] &&
    ok "--purge-actions refuses while a run is in progress (no download, no delete)" || bad "purge in progress rc=$rc: $out"

# --- --apply
setup a
out=$(gp a --apply --i-understand --confirm 'make 7 repositories public' 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q 'public: 7 repositories; anonymous clone and HTTP 200 on each' <<< "$out" &&
    ok "--apply switches every repository and the anonymous checks pass" || bad "--apply rc=$rc: $out"
vis=$(grep -- '-f visibility=public' "$W/a/calls.log" | awk '{print $4}' | sed 's#repos/tlaniapbx/##' | tr '\n' ' ')
[ "$vis" = "$ORDER " ] && ok "--apply: visibility in the T20.6 order" || bad "--apply order '$vis'"
L=$W/a/calls.log
n_wf=$(grep -n 'actions/permissions/workflow --input' "$L" | tail -1 | cut -d: -f1)
n_v1=$(grep -n -- '-f visibility=public' "$L" | head -1 | cut -d: -f1)
n_vN=$(grep -n -- '-f visibility=public' "$L" | tail -1 | cut -d: -f1)
n_d1=$(grep -n -- '-X DELETE' "$L" | head -1 | cut -d: -f1)
[ "$n_wf" -lt "$n_v1" ] && [ "$n_d1" -gt "$n_vN" ] && ok "--apply: permissions while private, keys removed only after every switch" || bad "--apply phases: $(cat "$L")"
# per repository: visibility, then security, then protection, before the next repository's visibility
seq=$(grep -E -- '-X (PATCH|PUT) repos/tlaniapbx/tlania-(framework|email_admin)( |/branches)' "$L" | awk '{print $3 $4 $5}' | tr '\n' ' ')
[ "$seq" = "PATCHrepos/tlaniapbx/tlania-framework-f PATCHrepos/tlaniapbx/tlania-framework--input PUTrepos/tlaniapbx/tlania-framework/branches/main/protection--input PATCHrepos/tlaniapbx/tlania-email_admin-f PATCHrepos/tlaniapbx/tlania-email_admin--input PUTrepos/tlaniapbx/tlania-email_admin/branches/main/protection--input " ] &&
    ok "--apply: secret scanning and protection set right after each switch" || bad "--apply per-repo seq: $seq"
st=$(for r in $ORDER; do jq -r '[.visibility, .security_and_analysis.secret_scanning.status, .security_and_analysis.secret_scanning_push_protection.status]|join(",")' "$W/a/state/$r/repo.json"; done | sort -u)
[ "$st" = "public,enabled,enabled" ] && [ "$(jq -r .default_workflow_permissions "$W/a/state/tlania-aa/wf.json")" = read ] &&
    jq -e '.allow_force_pushes == false and .allow_deletions == false and .enforce_admins == true' "$W/a/state/tlania-distro/protection" > /dev/null &&
    ok "--apply end state: public, secret scanning + push protection, main protected, permissions read" || bad "--apply state: $st"
k=$(for r in $ORDER; do jq length "$W/a/state/$r/keys.json"; jq -r '.[].name' "$W/a/state/$r/secrets.json"; done | sort | uniq -c | awk '{print $1 ":" $2}' | tr '\n' ' ')
[ "$k" = "7:0 7:OTHER_SECRET " ] && ok "--apply removes every deploy key and *_DEPLOY_KEY secret, keeps the others" || bad "--apply keys/secrets: $k"
out=$(gp a --apply --i-understand --confirm 'make 7 repositories public' 2>&1); rc=$?
[ "$rc" = 0 ] && ! grep -q -- '-X' <<< "$(sed -n '/== 1/,$p' <<< "$out")" && ok "--apply re-run resumes: everything already done, no write" || bad "--apply re-run rc=$rc: $out"
setup b
runs b tlania-aa 7
out=$(gp b --apply --i-understand --confirm 'make 7 repositories public' 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'nothing changed' <<< "$out" && [ "$(writes b)" = 0 ] && ok "--apply refuses on a --check blocker (unpurged runs)" || bad "--apply blocker rc=$rc: $out"
setup e
rm -rf "$W/e/remotes/tlaniapbx/tlania-bb"
out=$(gp e --apply --i-understand --confirm 'make 7 repositories public' 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'tlania-bb: anonymous clone FAIL' <<< "$out" && ok "--apply reports a failing anonymous clone" || bad "--apply clone fail rc=$rc: $out"

# --- the token: only in gh's environment, never in argv or output
all=$(cat "$W"/*/calls.log)
! grep -qF "$TOKEN" <<< "$all" && ok "the token never appears in any gh/curl argv" || bad "token in argv"
! grep -q BAD "$W"/*/token.log && [ "$(cat "$W"/*/token.log | grep -c ok)" -gt 50 ] && ok "every gh call received the token in GH_TOKEN" || bad "token env: $(sort "$W"/*/token.log | uniq -c)"
out=$(GH_TOKEN=ambient GITHUB_TOKEN=ambient gp a --check 2>&1; gp a --plan 2>&1)
! grep -qF "$TOKEN" <<< "$out" && ! grep -q BAD "$W/a/token.log" && ok "the token is never printed; an ambient GH_TOKEN is ignored" || bad "token printed or ambient used"

echo "go_public_test: $pass passed, $failed failed"
[ "$failed" = 0 ]
