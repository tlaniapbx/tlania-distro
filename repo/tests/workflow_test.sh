#!/bin/bash
# workflow_test.sh: static hygiene checks of .github/workflows/release.yml (T16.3). No network,
# no docker: bash, grep and awk only.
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

# annotate: "<job>\t<step-number>\t<line>" for every line under jobs: (job = 2-space key,
# step = each "- " item at 6 spaces); lines before jobs: get job "-"
ann=$(awk '
    /^jobs:/ {in_jobs = 1; job = "-"; step = 0; next}
    /^[^ #]/ {in_jobs = 0; job = "-"}
    in_jobs && /^  [A-Za-z0-9_-]+:[ ]*$/ {job = $1; sub(":", "", job); step = 0}
    in_jobs && /^      - / {step++}
    {printf "%s\t%d\t%s\n", (in_jobs ? job : "-"), step, $0}' "$wf")
code=$(grep -vE '^\s*#' "$wf")

# 1. every action pinned to a full commit SHA
uses=$(grep -E '^\s*(- )?uses:' "$wf")
unpinned=$(echo "$uses" | grep -vE 'uses:\s*[A-Za-z0-9_.-]+/[A-Za-z0-9_./-]+@[0-9a-f]{40}(\s|$)')
if [ -n "$uses" ] && [ -z "$unpinned" ]; then ok "every uses: is pinned to a 40-hex commit SHA"
else bad "every uses: is pinned to a 40-hex commit SHA"; echo "$unpinned"; fi
for a in 'actions/checkout@11d5960a326750d5838078e36cf38b85af677262' 'actions/upload-artifact@ea165f8d65b6e75b540449e92b4886f43607fa02'; do
    if grep -q "uses: ${a%@*}@" "$wf" && ! grep -q "uses: $a" "$wf"; then bad "${a%@*} uses the SHA reviewed in tlania-release"
    else ok "${a%@*} (if used) uses the SHA reviewed in tlania-release"; fi
done

# 2. top-level permissions: contents: read
if awk '/^permissions:/ {p = 1; next} p && /^[^ ]/ {p = 0} p && /^  contents: read/ {f = 1} END {exit !f}' "$wf" \
   && ! grep -qE '^permissions:\s*(write-all|read-all)' "$wf"; then ok "top-level permissions: contents: read"
else bad "top-level permissions: contents: read"; fi
if ! awk '/^permissions:/ {p = 1; next} p && /^[^ ]/ {p = 0} p && /write/ {f = 1} END {exit !f}' "$wf"; then
    ok "no write scope at top level"; else bad "no write scope at top level"; fi

# 3. triggers: workflow_dispatch only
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

# 4. secrets: signing secrets only in job publish; every secret in exactly one allowed job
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

# 5. no signature bypass, no shell tracing, no debug logging
if echo "$code" | grep -qE -- '--skip-signing|-skip-signature'; then bad "no --skip-signing / -skip-signature"; else ok "no --skip-signing / -skip-signature"; fi
if echo "$code" | grep -qE 'set -[a-wyz]*x|set -o xtrace|bash -x|sh -x|ACTIONS_STEP_DEBUG|ACTIONS_RUNNER_DEBUG'; then
    bad "no set -x / xtrace / step debug anywhere"; else ok "no set -x / xtrace / step debug anywhere"; fi
if echo "$ann" | awk -F'\t' '$1 == "publish" && $3 ~ /set \+x/ {f = 1} END {exit !f}'; then ok "the key import step says set +x"
else bad "the key import step says set +x"; fi

# 6. key handling in job publish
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
# cleanup step: same step holds gpgconf --kill all, removes the home, and has if: always()
cl=$(echo "$ann" | awk -F'\t' '$1 == "publish" && $3 ~ /gpgconf --kill all/ {print $2; exit}')
if [ -n "$cl" ] && echo "$ann" | awk -F'\t' -v s="$cl" '$1 == "publish" && $2 == s && $3 ~ /if: always\(\)/ {f = 1} END {exit !f}'; then
    ok "cleanup step (gpgconf --kill all) has if: always()"; else bad "cleanup step (gpgconf --kill all) has if: always()"; fi
last=$(echo "$ann" | awk -F'\t' '$1 == "publish" {s = $2} END {print s}')
if [ -n "$cl" ] && [ "$cl" = "$last" ]; then ok "cleanup is the last step of job publish"; else bad "cleanup is the last step of job publish"; fi

# 7. write scope only in job deploy, which never runs on a dry run
w=$(echo "$ann" | awk -F'\t' '$3 ~ /^\s+contents: write|^\s+pages: write|^\s+id-token: write/ {print $1}' | sort -u)
if [ -z "$w" ] || [ "$w" = deploy ]; then ok "write permissions appear only in job deploy"; else bad "write permissions appear only in job deploy ($w)"; fi
if echo "$ann" | awk -F'\t' '$1 == "deploy" && $2 == 0 && $3 ~ /^    if: .*dry_run/ {f = 1} END {exit !f}'; then
    ok "job deploy is skipped on dry runs"; else bad "job deploy is skipped on dry runs"; fi
if echo "$ann" | awk -F'\t' '$1 == "deploy" && $2 == 0 && $3 ~ /environment: release/ {f = 1} END {exit !f}'; then
    ok "job deploy runs in environment release"; else bad "job deploy runs in environment release"; fi

# 8. stable refused while the product is an alpha (D21)
if echo "$code" | grep -q 'alpha' && echo "$code" | grep -qE 'stable'; then ok "channel stable is refused while the version carries alpha"
else bad "channel stable is refused while the version carries alpha"; fi

# 9. job verify installs tlania-release through apt: it Depends on ucf, which a clean debian:13
#    lacks, so "dpkg -i tlania-release_*.deb" leaves it unconfigured (found by the local dry run)
verj=$(echo "$ann" | awk -F'\t' '$1 == "verify" {print $3}')
if echo "$verj" | grep -qE 'dpkg -i [^|;&]*tlania-release'; then bad "job verify does not dpkg -i tlania-release (Depends: ucf)"
else ok "job verify does not dpkg -i tlania-release (Depends: ucf)"; fi
if echo "$verj" | grep -qE 'apt-get install [^|;&]*/debs/tlania-release_'; then ok "job verify installs tlania-release with apt-get install ./file"
else bad "job verify installs tlania-release with apt-get install ./file"; fi

# 10. no lab address
if grep -qE '172\.16\.|192\.168\.' "$wf"; then bad "no lab address in the workflow"; else ok "no lab address in the workflow"; fi

summary
