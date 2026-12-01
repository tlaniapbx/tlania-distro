#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# go-public.sh: make the Tlania repositories public (T20.6, U7; Actions purge per L161/FX-82).
#
#   lab/go-public.sh --check         --token-file PATH [OPTIONS]   read-only table; exit 1 on a blocker
#   lab/go-public.sh --plan          --token-file PATH [OPTIONS]   the exact API calls in order (GET only)
#   lab/go-public.sh --purge-actions --token-file PATH --i-understand [--confirm TEXT] [OPTIONS]
#   lab/go-public.sh --apply         --token-file PATH --i-understand [--confirm TEXT] [OPTIONS]
#
# Repositories: github.com/tlaniapbx/<name> for tlania-distro and every name of
# repo/components.list. Switch order (T20.6): tlania-framework, tlania-email_admin (the siblings
# other CI runs read) -> the other components in list order -> tlania-asterisk, tlania-release ->
# tlania-distro -> tlania-repo (C4: the APT tree, created here when missing). Nothing outside that
# list, tlania-repo and that owner is ever written (D19).
#
# --check   per repository: visibility, default branch, main branch, branch protection on main,
#           secret scanning and push protection, Actions default workflow permissions, deploy
#           keys, Actions secret names (names only, never values), workflow runs and artifacts.
#           Blockers: repository unreadable or token without admin; token not of tlaniapbx;
#           default branch not main; no main branch; a private repository that still has
#           workflow runs or artifacts (run --purge-actions first); TLANIA_REPO_DEPLOY_KEY as a
#           repository secret of tlania-distro (it must be an environment secret of environment
#           release only: docs/release/repository.md).
#           A private repository of a free account has no branch protection and no secret
#           scanning (the API answers HTTP 403 / security_and_analysis null): both are shown as
#           n/a and --apply sets them right after that repository's switch, before the next one.
#           tlania-repo is shown apart: "missing -> will be created" (not a blocker), or its
#           visibility, main branch, Pages source, protection and both statuses; "PENDING
#           (Pages/protection)" (not a blocker) while main, Pages or the protection is missing.
#           Blockers: cannot be read (any HTTP error but 404), not owned by tlaniapbx (owner/name
#           the API answers), a fork, token without admin, a branch other than main, Pages from
#           anything but main / or not built from the branch (build_type legacy), content of
#           main outside the APT tree that repo/publish.sh and release.yml write (.nojekyll
#           debian index.html manifests release-manifest.txt[.asc]
#           tlania-archive-keyring.{asc,pgp,pgp.sha256}).
# --plan    --check, then every write --apply would make, in order (nothing is executed).
# --purge-actions  gate: --i-understand and the typed text "delete R runs and A artifacts in N
#           repositories". Lists every run and artifact again (fresh), refuses while a run is not
#           completed, downloads the ones missing from the archive (run logs, artifacts; an
#           artifact already expired on GitHub is recorded as expired), then verifies that every
#           listed id is in MANIFEST.tsv (same repository and kind) and that its file exists, is
#           not empty and has the recorded size and sha256; "expired" (no file) is accepted only
#           for an artifact the fresh listing reports expired. An empty download is a failure. Any
#           id that is not archived refuses the whole purge (nothing deleted). Then DELETE artifacts and
#           runs, and lists again (new runs since the listing: re-run).
# --apply   gate: --i-understand and the typed text "make N repositories public" (N counts
#           tlania-repo: 24). Fresh --check
#           (any blocker: nothing changed), then:
#             1. every repository, while private: Actions default workflow permissions read
#                (contents: read), no approval of pull requests by Actions;
#             2. in the switch order, per repository: visibility public; secret scanning and
#                push protection enabled; protection on main (no force push, no deletion,
#                admins included); read back; any error stops before the next repository;
#             2b. tlania-repo, after tlania-distro: created when missing (POST user/repos, public,
#                no initial commit: release.yml's first_release deploy needs it empty) and read
#                back (owner tlaniapbx, not a fork, public), or switched when private; secret
#                scanning and push protection enabled right away; once main exists (the first
#                release deploy pushed it) GitHub Pages from main / and the protection on main,
#                both read back. Before that deploy both wait: a re-run of --apply sets them, and
#                the final line says "tlania-repo PENDING (Pages/protection)" instead of "complete".
#                Its deploy key (the release deploy's write credential) is never deleted;
#             3. every repository: delete each deploy key and each of the 8 sibling Actions secrets
#                (GP_SIBLING_SECRETS; never TLANIA_REPO_DEPLOY_KEY or another secret; the CI then
#                clones the siblings over HTTPS, its fallback when the key is empty); read back;
#             4. every repository: anonymous `git -c credential.helper= clone --depth 1` (no
#                credential, no global or system git config) and HTTP 200 without authentication
#                (tlania-repo included; an empty clone is fine).
#           Every write is read back (workflow permissions, visibility, both statuses, the
#           protection body, empty key and secret lists); on any stop it prints
#           "already public: ...". A re-run resumes: the state is read from the API (a public repository, an enabled
#           setting, a deleted key count as done).
#
# Options:
#   --token-file PATH   token of tlaniapbx, mode 0600; read only into GH_TOKEN of each single gh
#                       command (never in argv, never printed; gh's own stored login is never used).
#                       Classic token: scope repo. Fine-grained: owner tlaniapbx, "All repositories"
#                       (creating tlania-repo needs it), Administration, Secrets, Actions and Pages
#                       read and write, Contents and Metadata read (docs/release/go-public.md)
#   --components FILE   repository list (default repo/components.list of this tlania-distro); it
#                       must hold exactly the 22 code repositories this script knows (built in)
#   --archive DIR       Actions archive (default $HOME/tlania-actions-archive): MANIFEST.tsv
#                       "repo kind id name created_at size sha256", SHA256SUMS, <repo>/logs,
#                       <repo>/artifacts
#   --confirm TEXT      the typed confirmation (otherwise one line of stdin; an inherited
#                       GP_CONFIRM variable never answers it)
# Exit: 0 ok; 1 blocker or failed step; 2 usage or refused gate.
# Environment: GOPUBLIC_NET_TIMEOUT (seconds per network call, default 120),
#   GOPUBLIC_CLONE_BASE / GOPUBLIC_WEB_BASE (default https://github.com; tests only).
set -euo pipefail

GP_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
GP_OWNER=tlaniapbx
GP_COMPONENTS=$GP_DIR/repo/components.list
GP_ARCHIVE=${HOME:-/nonexistent}/tlania-actions-archive
GP_TIMEOUT=${GOPUBLIC_NET_TIMEOUT:-120}
GP_CLONE_BASE=${GOPUBLIC_CLONE_BASE:-https://github.com}
GP_WEB_BASE=${GOPUBLIC_WEB_BASE:-https://github.com}
GP_TOKEN_FILE=''
# the only repositories this script may read or write: tlania-distro and the 22 code repositories
# of repo/components.list (2026-11-23); the --components file must list exactly those 22
GP_KNOWN="tlania-distro tlania-framework tlania-firstboot tlania-config_helpers tlaniaPBX tlania-pbx
tlania-system tlania-security tlania-email_admin tlania-reports tlania-agenda tlania-endpointconfig2
tlania-my_extension tlania-extras tlania-storage tlania-geoip tlania-packetbl tlania-portknock
tlania-prosody-auth tlania-control-panel tlania-asterisk tlania-sounds-es-mx tlania-release"
# the Actions secrets step 3 deletes: exactly the 8 read-only sibling deploy keys of the component CI
# (deb13.yml; docs/release/u7-go-public.md O8). Never TLANIA_REPO_DEPLOY_KEY (release.yml's deploy
# writes tlania-repo with it) nor any other secret.
GP_SIBLING_SECRETS='TLANIA_FRAMEWORK_DEPLOY_KEY TLANIA_EMAIL_ADMIN_DEPLOY_KEY TLANIA_CONFIG_HELPERS_DEPLOY_KEY
TLANIA_SYSTEM_DEPLOY_KEY TLANIA_TLANIAPBX_DEPLOY_KEY TLANIA_PBX_DEPLOY_KEY TLANIA_REPORTS_DEPLOY_KEY
TLANIA_AGENDA_DEPLOY_KEY'
# the APT repository (GitHub Pages, docs/release/repository.md): its own step after tlania-distro (C4)
GP_SITE=tlania-repo
# the root of the tree repo/publish.sh writes and release.yml's deploy pushes to its main branch
GP_SITE_ROOT='.nojekyll debian index.html manifests release-manifest.txt release-manifest.txt.asc
tlania-archive-keyring.asc tlania-archive-keyring.pgp tlania-archive-keyring.pgp.sha256'
# the confirmation is answered only by --confirm or stdin, never by an inherited variable
unset GP_CONFIRM
# only the per-command GH_TOKEN below authenticates gh; no ambient token, no stored login
unset GH_TOKEN GITHUB_TOKEN GH_ENTERPRISE_TOKEN GITHUB_ENTERPRISE_TOKEN
export GH_PROMPT_DISABLED=1 GH_NO_UPDATE_NOTIFIER=1 GIT_TERMINAL_PROMPT=0 NO_COLOR=1
GP_TMP=$(mktemp -d)
trap 'rm -rf "$GP_TMP"' EXIT
export GH_CONFIG_DIR=$GP_TMP/gh
mkdir -p "$GH_CONFIG_DIR"

gp_usage() { sed -n '2,/^set -euo/p' "${BASH_SOURCE[0]}" | sed '$d; s/^# \{0,1\}//'; }
gp_die2() { printf 'go-public: %s\n' "$*" >&2; exit 2; }
gp_err() { printf 'go-public: %s\n' "$*" >&2; }
gp_say() { printf '%s\n' "$*"; }

# gp_api ARGS...: gh api with the token in its environment only
gp_api() { GH_TOKEN="$(cat "$GP_TOKEN_FILE")" timeout "$GP_TIMEOUT" gh api "$@"; }

# gp_get EP: GET; prints the body; on failure prints nothing and records the HTTP code (e.g. 404) for gp_http
# (the code goes to a file: gp_get usually runs in a command substitution; gp_http reads it)
gp_get() {
    local out c
    : > "$GP_TMP/http$GP_SLOT"
    if out=$(gp_api "$1" 2> "$GP_TMP/err$GP_SLOT"); then printf '%s' "$out"; return 0; fi
    c=$(grep -oE 'HTTP [0-9]+' "$GP_TMP/err$GP_SLOT" | head -1 | cut -d' ' -f2 || true)
    printf '%s' "${c:-error}" > "$GP_TMP/http$GP_SLOT"
    return 1
}
gp_http() { cat "$GP_TMP/http$GP_SLOT"; }
GP_SLOT=

# gp_list EP KEY: every page of a list endpoint as one JSON array of KEY items
gp_list() { gp_api --paginate --slurp "$1" 2> "$GP_TMP/err" | jq -c "[.[].$2[]]"; }

# the switch order (T20.6); fails unless the list holds exactly the 22 known code repositories
gp_repos() {
    local all r known
    all=$(sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e '/^$/d' "$GP_COMPONENTS")
    known=$(tr -s ' \n' '\n' <<< "$GP_KNOWN" | grep -vx tlania-distro)
    if [ "$(sort <<< "$all")" != "$(sort <<< "$known")" ]; then
        gp_err "$GP_COMPONENTS must list exactly the 22 Tlania code repositories, once each (no tlania-distro, tlania-repo, Biografia or any other name)"
        return 1
    fi
    printf '%s\n' tlania-framework tlania-email_admin
    grep -vxE 'tlania-(framework|email_admin|asterisk|release|distro)' <<< "$all" || true
    printf '%s\n' tlania-asterisk tlania-release tlania-distro
}

# gp_write METHOD EP [ARGS...]: the only write path; refuses any endpoint outside the list
gp_write() {
    local m=$1 ep=$2 r; shift 2
    [[ $ep != *..* ]] || { gp_err "refusing $m $ep (..)"; return 1; }
    if [ "$ep" = user/repos ]; then
        # the only creation: tlania-repo, public, empty
        [ "$m $*" = "POST -f name=$GP_SITE -F private=false -F auto_init=false" ] || { gp_err "refusing $m $ep $* (only the public creation of $GP_SITE)"; return 1; }
    elif [[ $ep =~ ^repos/$GP_OWNER/$GP_SITE(/.*)?$ ]]; then
        case "$m ${BASH_REMATCH[1]}" in
            "PATCH ")
                # only the switch to public and the security.json body; never private, archived, a
                # rename, another default branch or any other body
                [ "$*" = "-f visibility=public" ] || [ "$*" = "--input $GP_TMP/security.json" ] ||
                    { gp_err "refusing $m $ep $* ($GP_SITE: only -f visibility=public or --input security.json)"; return 1; } ;;
            "POST /pages" | "PUT /branches/main/protection") ;;
            *) gp_err "refusing $m $ep ($GP_SITE: visibility, security, Pages and main protection only)"; return 1 ;;
        esac
    else
        [[ $ep =~ ^repos/$GP_OWNER/([A-Za-z0-9._-]+)(/|$) ]] || { gp_err "refusing $m $ep (owner)"; return 1; }
        r=${BASH_REMATCH[1]}
        grep -qxF -- "$r" <<< "$GP_ORDER" || { gp_err "refusing $m $ep (not in the list)"; return 1; }
        grep -qxF -- "$r" <<< "$(tr -s ' \n' '\n' <<< "$GP_KNOWN")" || { gp_err "refusing $m $ep (not a Tlania repository)"; return 1; }
    fi
    gp_say "+ gh api -X $m $ep${*:+ $*}"
    # GitHub locks a repository for a few seconds after its visibility changes: the security and protection
    # calls that follow answer HTTP 403 "Repository has been locked". That is transient, so it is retried
    # (GP_LOCK_TRIES times, GP_LOCK_WAIT seconds apart); any other error stops at once.
    local try=1 max=${GP_LOCK_TRIES:-12}
    while :; do
        gp_api -X "$m" "$ep" "$@" > /dev/null 2> "$GP_TMP/err" && return 0
        if grep -qi 'has been locked' "$GP_TMP/err" && [ "$try" -lt "$max" ]; then
            gp_say "  repository locked by GitHub after the visibility change; retry $try of $((max - 1)) in ${GP_LOCK_WAIT:-15}s"
            sleep "${GP_LOCK_WAIT:-15}"
            try=$((try + 1))
            continue
        fi
        gp_err "$m $ep failed: $(head -c 300 "$GP_TMP/err")"
        return 1
    done
}

# gp_prot_ok < GET protection body: "on" when force pushes and deletions are off and admins are
# included, otherwise "weak"
gp_prot_ok() {
    jq -r 'if (.allow_force_pushes.enabled == false and .allow_deletions.enabled == false
        and .enforce_admins.enabled == true) then "on" else "weak" end'
}
# gp_wf_ok < GET workflow permissions body: "read" only with no PR approval by Actions
gp_wf_ok() {
    jq -r 'if (.default_workflow_permissions == "read" and .can_approve_pull_request_reviews == false)
        then "read" else (.default_workflow_permissions + (if .can_approve_pull_request_reviews then "+approve" else "" end)) end'
}

declare -A VIS DEF MAINB PROT SS PP WFP KEYS SECS RUNS ARTS BLOCK
# gp_scan REPO: fills the arrays for REPO (GET only)
gp_scan() {
    local r=$1 ep=repos/$GP_OWNER/$1 j b='' adm
    VIS[$r]='?' DEF[$r]='?' MAINB[$r]='?' PROT[$r]='?' SS[$r]='?' PP[$r]='?' WFP[$r]='?'
    KEYS[$r]='' SECS[$r]='' RUNS[$r]='?' ARTS[$r]='?'
    if ! j=$(gp_get "$ep"); then BLOCK[$r]="cannot read the repository (HTTP $(gp_http))"; return 0; fi
    IFS=$'\t' read -r "VIS[$r]" "DEF[$r]" "SS[$r]" "PP[$r]" adm < <(jq -r '[.visibility, .default_branch,
        (.security_and_analysis.secret_scanning.status // "n/a"),
        (.security_and_analysis.secret_scanning_push_protection.status // "n/a"),
        (.permissions.admin // false | tostring)] | @tsv' <<< "$j")
    [ "$adm" = true ] || b+="token has no admin; "
    [ "${DEF[$r]}" = main ] || b+="default branch ${DEF[$r]}, not main; "
    if gp_get "$ep/branches/main" > /dev/null; then MAINB[$r]=yes; else MAINB[$r]=no; b+="no main branch; "; fi
    if j=$(gp_get "$ep/branches/main/protection"); then PROT[$r]=$(gp_prot_ok <<< "$j")
    elif [ "$(gp_http)" = 404 ]; then PROT[$r]=off
    elif [ "$(gp_http)" = 403 ] && [ "${VIS[$r]}" = private ]; then PROT[$r]=n/a
    else b+="cannot read branch protection (HTTP $(gp_http)); "; fi
    if j=$(gp_get "$ep/actions/permissions/workflow"); then WFP[$r]=$(gp_wf_ok <<< "$j")
    else b+="cannot read workflow permissions (HTTP $(gp_http)); "; fi
    if j=$(gp_get "$ep/keys?per_page=100"); then KEYS[$r]=$(jq -r '.[] | "\(.id)\t\(.title)"' <<< "$j")
    else b+="cannot read deploy keys (HTTP $(gp_http)); "; fi
    if j=$(gp_get "$ep/actions/secrets?per_page=100"); then SECS[$r]=$(jq -r '.secrets[].name' <<< "$j")
    else b+="cannot read secret names (HTTP $(gp_http)); "; fi
    if [ "$r" = tlania-distro ] && grep -qx TLANIA_REPO_DEPLOY_KEY <<< "${SECS[$r]}"; then
        b+="TLANIA_REPO_DEPLOY_KEY is a repository secret; it must be an environment secret of environment release only (docs/release/repository.md): create it there, delete the repository secret by hand, re-run; "
    fi
    if j=$(gp_get "$ep/actions/runs?per_page=1"); then RUNS[$r]=$(jq -r .total_count <<< "$j")
    else b+="cannot read runs (HTTP $(gp_http)); "; fi
    if j=$(gp_get "$ep/actions/artifacts?per_page=1"); then ARTS[$r]=$(jq -r .total_count <<< "$j")
    else b+="cannot read artifacts (HTTP $(gp_http)); "; fi
    if [ "${VIS[$r]}" = private ] && { [ "${RUNS[$r]}" != 0 ] || [ "${ARTS[$r]}" != 0 ]; }; then
        b+="Actions not purged (${RUNS[$r]} runs, ${ARTS[$r]} artifacts; run --purge-actions); "
    fi
    BLOCK[$r]=${b%; }
}

# gp_scan_all: gp_scan of every repository, GP_JOBS at a time (each in a subshell with its own
# error files), results loaded back into the arrays
GP_JOBS=${GOPUBLIC_JOBS:-6}
gp_scan_all() {
    local r i=0 a D=$GP_TMP/scan
    mkdir -p "$D"
    for r in $GP_ORDER; do
        (
            GP_SLOT=.$r; gp_scan "$r"
            for a in VIS DEF MAINB PROT SS PP WFP KEYS SECS RUNS ARTS BLOCK; do
                local -n arr=$a
                printf '%s[%q]=%q\n' "$a" "$r" "${arr[$r]}"
            done > "$D/$r.tmp" && mv "$D/$r.tmp" "$D/$r"
        ) &
        i=$((i + 1)); [ $((i % GP_JOBS)) != 0 ] || wait
    done
    wait
    for r in $GP_ORDER; do
        [ -r "$D/$r" ] || { BLOCK[$r]="scan failed"; continue; }
        # shellcheck disable=SC1090  # written just above by the scan subshell (printf %q)
        . "$D/$r"
    done
}

# gp_scan_site: tlania-repo (GET only): S_STATE missing|present and its settings; S_BLOCK
gp_scan_site() {
    local ep=repos/$GP_OWNER/$GP_SITE j b='' adm owner name fork def x
    S_STATE=missing S_VIS=- S_MAIN=- S_PAGES=- S_PROT=- S_SS=- S_PP=- S_BLOCK=''
    if ! j=$(gp_get "$ep"); then
        [ "$(gp_http)" = 404 ] || { S_STATE=unreadable; S_BLOCK="cannot read $GP_SITE (HTTP $(gp_http))"; }
        return 0
    fi
    S_STATE=present
    IFS=$'\t' read -r owner name fork S_VIS def S_SS S_PP adm < <(jq -r '[(.owner.login // "?"), (.name // "?"),
        (.fork // false | tostring), .visibility, .default_branch,
        (.security_and_analysis.secret_scanning.status // "n/a"),
        (.security_and_analysis.secret_scanning_push_protection.status // "n/a"),
        (.permissions.admin // false | tostring)] | @tsv' <<< "$j")
    [ "$owner/$name" = "$GP_OWNER/$GP_SITE" ] || b+="not owned by $GP_OWNER (the API answers $owner/$name); "
    [ "$fork" = false ] || b+="a fork; "
    [ "$adm" = true ] || b+="token has no admin; "
    if j=$(gp_get "$ep/branches?per_page=100"); then
        x=$(jq -r '.[].name' <<< "$j" | grep -vx main | tr '\n' ' ' || true)
        [ -z "$x" ] || b+="unexpected branches: ${x% }; "
        if jq -e 'any(.[]; .name == "main")' > /dev/null <<< "$j"; then S_MAIN=yes; else S_MAIN=no; fi
    else b+="cannot read branches (HTTP $(gp_http)); "; fi
    if [ "$S_MAIN" = yes ]; then
        [ "$def" = main ] || b+="default branch $def, not main; "
        if j=$(gp_get "$ep/contents?ref=main"); then
            x=$(jq -r '.[].name' <<< "$j" | grep -vxF -f <(tr -s ' \n' '\n' <<< "$GP_SITE_ROOT") | tr '\n' ' ' || true)
            [ -z "$x" ] || b+="unexpected content: ${x% }; "
            jq -e '([.[].name] | index("debian")) and ([.[].name] | index("release-manifest.txt"))' > /dev/null <<< "$j" ||
                b+="unexpected content: no APT tree (debian/, release-manifest.txt); "
        else b+="cannot read the content of main (HTTP $(gp_http)); "; fi
        if j=$(gp_get "$ep/branches/main/protection"); then S_PROT=$(gp_prot_ok <<< "$j")
        elif [ "$(gp_http)" = 404 ]; then S_PROT=off
        elif [ "$(gp_http)" = 403 ] && [ "$S_VIS" = private ]; then S_PROT=n/a
        else b+="cannot read branch protection (HTTP $(gp_http)); "; fi
    fi
    if j=$(gp_get "$ep/pages"); then
        S_PAGES=$(jq -r '"\(.source.branch) \(.source.path)"' <<< "$j")
        [ "$S_PAGES" = "main /" ] || b+="Pages source $S_PAGES, expected main /; "
        x=$(jq -r '.build_type // "none"' <<< "$j")
        [ "$x" = legacy ] || { b+="Pages build_type $x, expected legacy (built from the branch); "; S_PAGES="$S_PAGES ($x)"; }
    elif [ "$(gp_http)" = 404 ]; then S_PAGES=off
    else b+="cannot read Pages (HTTP $(gp_http)); "; fi
    S_BLOCK=${b%; }
}

# gp_site_pending: true while tlania-repo lacks main, Pages from main / or the protection on main
# (before the first release deploy, a re-run of --apply after it sets Pages and the protection)
gp_site_pending() { [ "$S_MAIN" != yes ] || [ "$S_PAGES" != "main /" ] || [ "$S_PROT" != on ]; }
GP_PENDING='PENDING (Pages/protection)'

gp_count() { [ -n "$1" ] && grep -c . <<< "$1" || echo 0; }
# gp_dksecs REPO: the sibling secret names REPO has (GP_SIBLING_SECRETS order); gp_sibsecs reads names on stdin
gp_sibsecs() { grep -xF -f <(tr -s ' \n' '\n' <<< "$GP_SIBLING_SECRETS") || true; }
gp_dksecs() { local n; for n in $GP_SIBLING_SECRETS; do grep -qxF -- "$n" <<< "${SECS[$1]}" && printf '%s\n' "$n"; done; return 0; }

# gp_check: who the token is, then every repository; prints the table; returns 1 on a blocker
gp_check() {
    local r rc=0 login
    login=$(gp_get user | jq -r .login) || { gp_err "cannot read the token's user (HTTP $(gp_http))"; return 1; }
    [ "$login" = "$GP_OWNER" ] || { gp_err "the token belongs to '$login', not $GP_OWNER"; return 1; }
    gp_say "owner: $GP_OWNER (token user checked); source: GitHub API, fresh"
    printf '%-3s %-23s %-8s %-8s %-4s %-5s %-8s %-8s %-13s %-4s %-7s %-5s %-5s %s\n' '#' REPO VIS DEFAULT MAIN PROT SECSCAN PUSHPROT WFPERM KEYS SECRETS RUNS ARTS BLOCKERS
    local i=0
    gp_scan_all
    for r in $GP_ORDER; do
        i=$((i + 1))
        [ -z "${BLOCK[$r]}" ] || rc=1
        printf '%-3s %-23s %-8s %-8s %-4s %-5s %-8s %-8s %-13s %-4s %-7s %-5s %-5s %s\n' "$i" "$r" "${VIS[$r]}" \
            "${DEF[$r]}" "${MAINB[$r]}" "${PROT[$r]}" "${SS[$r]}" "${PP[$r]}" "${WFP[$r]}" \
            "$(gp_count "${KEYS[$r]}")" "$(gp_count "${SECS[$r]}")" "${RUNS[$r]}" "${ARTS[$r]}" \
            "${BLOCK[$r]:+BLOCKER: ${BLOCK[$r]}}"
    done
    gp_say "Actions secret names (names only):"
    for r in $GP_ORDER; do gp_say "  $r: $(tr '\n' ' ' <<< "${SECS[$r]}" | sed 's/ $//')"; done
    gp_scan_site
    [ -z "$S_BLOCK" ] || rc=1
    gp_say "APT repository (after tlania-distro; GitHub Pages from main /, the branch release.yml deploys to):"
    local pend=''
    [ -n "$S_BLOCK" ] || ! gp_site_pending || pend="  $GP_PENDING: re-run --apply after the first release deploy"
    case $S_STATE in
        unreadable) gp_say "  $GP_SITE: BLOCKER: $S_BLOCK" ;;
        missing) gp_say "  $GP_SITE: missing → will be created (public, empty until the first release deploy)$pend" ;;
        *) gp_say "  $GP_SITE: $S_VIS, main $S_MAIN, Pages $S_PAGES, protection $S_PROT, secret scanning $S_SS, push protection $S_PP${S_BLOCK:+  BLOCKER: $S_BLOCK}$pend" ;;
    esac
    if [ "$rc" = 0 ]; then gp_say "check: $i repositories and $GP_SITE, no blocker${pend:+; $GP_SITE $GP_PENDING}"; else gp_say "check: BLOCKED"; fi
    return "$rc"
}

GP_WF_JSON='{"default_workflow_permissions":"read","can_approve_pull_request_reviews":false}'
GP_SA_JSON='{"security_and_analysis":{"secret_scanning":{"status":"enabled"},"secret_scanning_push_protection":{"status":"enabled"}}}'
GP_PAGES_JSON='{"build_type":"legacy","source":{"branch":"main","path":"/"}}'
GP_PROT_JSON='{"required_status_checks":null,"enforce_admins":true,"required_pull_request_reviews":null,"restrictions":null,"allow_force_pushes":false,"allow_deletions":false}'

gp_plan() {
    local r ep id t n
    gp_say "# request bodies (--input files written by --apply):"
    gp_say "#   workflow.json   $GP_WF_JSON"
    gp_say "#   security.json   $GP_SA_JSON"
    gp_say "#   protection.json $GP_PROT_JSON"
    gp_say "#   pages.json      $GP_PAGES_JSON"
    gp_say "# 0. lab/go-public.sh --purge-actions (separate gate), then --apply re-runs --check (fresh)"
    gp_say "# 1. while private, every repository (Actions default permissions = contents: read)"
    for r in $GP_ORDER; do
        if [ "${WFP[$r]}" = read ]; then gp_say "#   $r: workflow permissions already read"
        else gp_say "gh api -X PUT repos/$GP_OWNER/$r/actions/permissions/workflow --input workflow.json"; fi
    done
    gp_say "# 2. switch, in this order; each repository read back before the next one"
    n=0
    for r in $GP_ORDER; do
        n=$((n + 1)); ep=repos/$GP_OWNER/$r
        gp_say "#   $n. $r"
        if [ "${VIS[$r]}" = public ]; then gp_say "#      already public"
        else gp_say "gh api -X PATCH $ep -f visibility=public"; fi
        if [ "${SS[$r]}" = enabled ] && [ "${PP[$r]}" = enabled ]; then gp_say "#      secret scanning and push protection already enabled"
        else gp_say "gh api -X PATCH $ep --input security.json"; fi
        if [ "${PROT[$r]}" = on ]; then gp_say "#      main already protected"
        else gp_say "gh api -X PUT $ep/branches/main/protection --input protection.json"; fi
        gp_say "gh api $ep   # visibility public, both statuses enabled"
        gp_say "gh api $ep/branches/main/protection"
    done
    ep=repos/$GP_OWNER/$GP_SITE
    gp_say "# 2b. $GP_SITE, after tlania-distro (APT tree; GitHub Pages from main /, the branch release.yml deploys to)"
    if [ "$S_STATE" = unreadable ]; then
        gp_say "#      $GP_SITE: BLOCKER: $S_BLOCK (--apply would refuse; nothing is planned for it)"
    elif [ "$S_STATE" = missing ]; then
        gp_say "#      $GP_SITE: missing → will be created (public, no initial commit: the first release deploy, first_release: true, needs it empty)"
        gp_say "gh api -X POST user/repos -f name=$GP_SITE -F private=false -F auto_init=false"
        gp_say "gh api $ep   # owner $GP_OWNER, name $GP_SITE, not a fork, public"
    elif [ "$S_VIS" = public ]; then gp_say "#      already public"
    else gp_say "gh api -X PATCH $ep -f visibility=public"; fi
    if [ "$S_SS" = enabled ] && [ "$S_PP" = enabled ]; then gp_say "#      secret scanning and push protection already enabled"
    else gp_say "gh api -X PATCH $ep --input security.json"; fi
    gp_say "gh api $ep   # visibility public, both statuses enabled"
    [ "$S_MAIN" = yes ] || gp_say "#      main absent until the first release deploy: the calls below run on the re-run of --apply after it"
    if [ "$S_STATE" = unreadable ]; then :
    elif [ "$S_PAGES" = "main /" ]; then gp_say "#      Pages already from main / (branch build, legacy)"
    else gp_say "gh api -X POST $ep/pages --input pages.json"; fi
    if [ "$S_STATE" = unreadable ]; then :
    elif [ "$S_PROT" = on ]; then gp_say "#      main already protected"
    else gp_say "gh api -X PUT $ep/branches/main/protection --input protection.json"; fi
    gp_say "gh api $ep/pages   # build_type legacy, source main /"
    gp_say "gh api $ep/branches/main/protection"
    gp_say "#      its deploy key stays (the release deploy writes with it): not part of step 3"
    gp_say "# 3. after every repository is public: deploy keys and the 8 sibling secrets ($(tr '\n' ' ' <<< "$GP_SIBLING_SECRETS" | sed 's/ $//'); never TLANIA_REPO_DEPLOY_KEY)"
    for r in $GP_ORDER; do
        ep=repos/$GP_OWNER/$r
        while IFS=$'\t' read -r id t; do
            [ -z "$id" ] || gp_say "gh api -X DELETE $ep/keys/$id   # $t"
        done <<< "${KEYS[$r]}"
        for t in $(gp_dksecs "$r"); do gp_say "gh api -X DELETE $ep/actions/secrets/$t"; done
    done
    gp_say "#    then every repository: gh api .../keys = [] and none of the 8 sibling secrets"
    gp_say "# 4. anonymous checks (no credential, no global/system git config, no token in the environment)"
    for r in $GP_ORDER $GP_SITE; do
        gp_say "git -c credential.helper= clone -q --depth 1 $GP_CLONE_BASE/$GP_OWNER/$r <tmp>/$r"
        gp_say "curl -q -s -o /dev/null -w '%{http_code}' $GP_WEB_BASE/$GP_OWNER/$r   # 200"
    done
    [ -z "$(for r in $GP_ORDER; do printf '%s' "${BLOCK[$r]}"; done)" ] ||
        gp_say "# NOTE: --check reports blockers; --apply would refuse"
}

# gp_confirm TEXT: the typed confirmation (--confirm or one line of stdin) must equal TEXT
gp_confirm() {
    local got=${GP_CONFIRM-}
    if [ -z "${GP_CONFIRM+x}" ]; then
        printf 'Type exactly: %s\n> ' "$1" >&2
        IFS= read -r got || got=''
    fi
    [ "$got" = "$1" ] || gp_die2 "confirmation text does not match; nothing changed"
}

# --- purge ------------------------------------------------------------------------------------
gp_safe() { tr -c 'A-Za-z0-9._-' '_' <<< "$1"; }   # the archive's file-name mapping (adds one _)

# gp_fetch EP DEST: download into the archive; returns 1 (and leaves nothing) on failure
gp_fetch() {
    if gp_api "$1" > "$2.part" 2> "$GP_TMP/err" && [ -s "$2.part" ]; then mv "$2.part" "$2"; return 0; fi
    rm -f "$2.part"; return 1   # an error, or an empty body (never archived as a log or artifact)
}

# gp_record REPO KIND ID NAME CREATED FILE|-: appends to MANIFEST.tsv (and SHA256SUMS)
gp_record() {
    local r=$1 k=$2 id=$3 name=$4 created=$5 f=$6 sz=0 h=expired
    if [ "$f" != - ]; then
        sz=$(stat -c %s "$f"); h=$(timeout "$GP_TIMEOUT" sha256sum "$f" | cut -d' ' -f1)
        printf '%s  %s\n' "$h" "${f#"$GP_ARCHIVE"/}" >> "$GP_ARCHIVE/SHA256SUMS"
    fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$r" "$k" "$id" "$name" "$created" "$sz" "$h" >> "$GP_ARCHIVE/MANIFEST.tsv"
}

# gp_verify REPO KIND ID FILE EXPIRED: prints why the id is not safely archived (nothing when it
# is). "expired" (no file) is accepted only for an artifact the fresh listing says is expired;
# otherwise the file must exist, be non-empty and match the MANIFEST size and sha256 columns.
gp_verify() {
    local r=$1 k=$2 id=$3 f=$4 exp=$5 row sz want h
    row=$(awk -F '\t' -v r="$r" -v k="$k" -v i="$id" '$1 == r && $2 == k && $3 == i {print $6 "\t" $7; exit}' "$GP_ARCHIVE/MANIFEST.tsv")
    [ -n "$row" ] || { echo "$r $k $id not in the archive"; return; }
    IFS=$'\t' read -r sz want <<< "$row"
    if [ "$want" = expired ]; then
        [ "$k" = artifact ] && [ "$exp" = true ] || echo "$r $k $id recorded as expired but GitHub still has it"
        return
    fi
    [ -r "$f" ] || { echo "$r $k $id: archived file missing"; return; }
    [ "$(stat -c %s "$f")" != 0 ] || { echo "$r $k $id: archived file is empty"; return; }
    # shellcheck disable=SC2015  # C must run when either test fails
    [[ $sz =~ ^[1-9][0-9]*$ ]] && [ "$(stat -c %s "$f")" = "$sz" ] || { echo "$r $k $id: size differs from MANIFEST ($sz)"; return; }
    h=$(timeout "$GP_TIMEOUT" sha256sum "$f" | cut -d' ' -f1)
    [ "$h" = "$want" ] || echo "$r $k $id: sha256 differs"
}

gp_purge() {
    local r ep L id name created exp f h want bad='' nr=0 na=0 nrepo=0 got=0
    local M=$GP_ARCHIVE/MANIFEST.tsv
    # shellcheck disable=SC2015  # C must run when either test fails
    [ -d "$GP_ARCHIVE" ] && [ -r "$M" ] && [ -w "$M" ] || { gp_err "no writable archive MANIFEST.tsv in $GP_ARCHIVE"; return 1; }
    [ "$(stat -c %a "$GP_ARCHIVE")" = 700 ] || { gp_err "$GP_ARCHIVE is not mode 0700"; return 1; }
    [ "$(head -1 "$M")" = "$(printf 'repo\tkind\tid\tname\tcreated_at\tsize\tsha256')" ] || { gp_err "unexpected MANIFEST.tsv header"; return 1; }
    local login; login=$(gp_get user | jq -r .login) || { gp_err "cannot read the token's user"; return 1; }
    [ "$login" = "$GP_OWNER" ] || { gp_err "the token belongs to '$login', not $GP_OWNER"; return 1; }
    umask 077
    L=$GP_TMP/purge; mkdir -p "$L"
    gp_say "== listing runs and artifacts (fresh)"
    for r in $GP_ORDER; do
        ep=repos/$GP_OWNER/$r
        gp_list "$ep/actions/runs?per_page=100" workflow_runs > "$L/$r.runs.json" || { gp_err "$r: cannot list runs: $(head -c 200 "$GP_TMP/err")"; return 1; }
        gp_list "$ep/actions/artifacts?per_page=100" artifacts > "$L/$r.arts.json" || { gp_err "$r: cannot list artifacts: $(head -c 200 "$GP_TMP/err")"; return 1; }
        jq -r '.[] | [.id, ((.name // "") + " #" + (.run_number|tostring)), .created_at, .status] | @tsv' "$L/$r.runs.json" > "$L/$r.runs"
        jq -r '.[] | [.id, .name, .created_at, (.expired|tostring)] | @tsv' "$L/$r.arts.json" > "$L/$r.arts"
        if awk -F '\t' '$4 != "completed"' "$L/$r.runs" | grep -q .; then
            bad+="$r: a run is not completed ($(awk -F '\t' '$4 != "completed" {print $1}' "$L/$r.runs" | tr '\n' ' ')); "
        fi
    done
    [ -z "$bad" ] || { gp_err "purge refused: ${bad%; }; nothing deleted"; return 1; }
    gp_say "== downloading what the archive lacks"
    for r in $GP_ORDER; do
        ep=repos/$GP_OWNER/$r; mkdir -p "$GP_ARCHIVE/$r/logs" "$GP_ARCHIVE/$r/artifacts"
        while IFS=$'\t' read -r id name created _; do
            [ -n "$id" ] || continue
            awk -F '\t' -v r="$r" -v i="$id" '$1 == r && $2 == "run-log" && $3 == i {f = 1} END {exit !f}' "$M" && continue
            f=$GP_ARCHIVE/$r/logs/run-$id.zip
            if gp_fetch "$ep/actions/runs/$id/logs" "$f"; then gp_record "$r" run-log "$id" "$name" "$created" "$f"; got=$((got + 1))
            else gp_err "$r: run $id log download failed"; fi
        done < "$L/$r.runs"
        while IFS=$'\t' read -r id name created exp; do
            [ -n "$id" ] || continue
            awk -F '\t' -v r="$r" -v i="$id" '$1 == r && $2 == "artifact" && $3 == i {f = 1} END {exit !f}' "$M" && continue
            if [ "$exp" = true ]; then gp_record "$r" artifact "$id" "$name" "$created" -; got=$((got + 1)); continue; fi
            f=$GP_ARCHIVE/$r/artifacts/artifact-$id-$(gp_safe "$name").zip
            if gp_fetch "$ep/actions/artifacts/$id/zip" "$f"; then gp_record "$r" artifact "$id" "$name" "$created" "$f"; got=$((got + 1))
            else gp_err "$r: artifact $id download failed"; fi
        done < "$L/$r.arts"
    done
    gp_say "downloaded or recorded: $got"
    gp_say "== verifying every listed id against MANIFEST.tsv and its sha256"
    for r in $GP_ORDER; do
        local n=0
        while IFS=$'\t' read -r id name created _; do
            [ -n "$id" ] || continue
            want=$(gp_verify "$r" run-log "$id" "$GP_ARCHIVE/$r/logs/run-$id.zip" false)
            [ -z "$want" ] || bad+="$want; "
            n=$((n + 1))
        done < "$L/$r.runs"
        nr=$((nr + n))
        local m=0
        while IFS=$'\t' read -r id name created exp; do
            [ -n "$id" ] || continue
            want=$(gp_verify "$r" artifact "$id" "$GP_ARCHIVE/$r/artifacts/artifact-$id-$(gp_safe "$name").zip" "$exp")
            [ -z "$want" ] || bad+="$want; "
            m=$((m + 1))
        done < "$L/$r.arts"
        na=$((na + m))
        [ $((n + m)) = 0 ] || nrepo=$((nrepo + 1))
        gp_say "$r: $n runs, $m artifacts archived"
    done
    [ -z "$bad" ] || { gp_err "purge refused: ${bad%; }; nothing deleted"; return 1; }
    [ $((nr + na)) -gt 0 ] || { gp_say "nothing to delete"; return 0; }
    gp_confirm "delete $nr runs and $na artifacts in $nrepo repositories"
    gp_say "== deleting (artifacts, then runs)"
    for r in $GP_ORDER; do
        ep=repos/$GP_OWNER/$r
        while IFS=$'\t' read -r id _; do
            [ -z "$id" ] || gp_write DELETE "$ep/actions/artifacts/$id" || { gp_err "stopped at $r; re-run --purge-actions"; return 1; }
        done < "$L/$r.arts"
        while IFS=$'\t' read -r id _; do
            [ -z "$id" ] || gp_write DELETE "$ep/actions/runs/$id" || { gp_err "stopped at $r; re-run --purge-actions"; return 1; }
        done < "$L/$r.runs"
    done
    local left=0 j
    for r in $GP_ORDER; do
        j=$(gp_get "repos/$GP_OWNER/$r/actions/runs?per_page=1" | jq -r .total_count) || j='?'
        h=$(gp_get "repos/$GP_OWNER/$r/actions/artifacts?per_page=1" | jq -r .total_count) || h='?'
        # shellcheck disable=SC2015  # C must run when either test fails
        [ "$j" = 0 ] && [ "$h" = 0 ] || { left=1; gp_say "$r: still $j runs, $h artifacts (created after the listing?)"; }
    done
    [ "$left" = 0 ] || { gp_err "runs or artifacts remain; re-run --purge-actions"; return 1; }
    gp_say "purged $nr runs and $na artifacts; none left"
}

# --- apply ------------------------------------------------------------------------------------
# gp_apply: gp_apply_run, and on any stop after the confirmation the list of repositories that
# are public (known public at the check, or switched by this run)
GP_PUBLIC='' GP_SITE_DONE=0
gp_apply() {
    local rc=0
    gp_apply_run || rc=$?
    if [ "$rc" != 0 ] && [ "${GP_CONFIRMED:-0}" = 1 ]; then
        gp_say "already public: ${GP_PUBLIC:-none}"
        gp_err "stopped; --check reads the live state, a re-run of --apply resumes"
    fi
    return "$rc"
}

gp_apply_run() {
    local r ep n id t j c
    gp_check || { gp_err "--check has blockers; nothing changed"; return 1; }
    n=$(( $(wc -w <<< "$GP_ORDER") + 1 ))   # and tlania-repo
    gp_confirm "make $n repositories public"
    GP_CONFIRMED=1
    for r in $GP_ORDER; do [ "${VIS[$r]}" != public ] || GP_PUBLIC+="${GP_PUBLIC:+ }$r"; done
    [ "$S_VIS" != public ] || GP_PUBLIC+="${GP_PUBLIC:+ }$GP_SITE"
    printf '%s\n' "$GP_WF_JSON" > "$GP_TMP/workflow.json"
    printf '%s\n' "$GP_SA_JSON" > "$GP_TMP/security.json"
    printf '%s\n' "$GP_PROT_JSON" > "$GP_TMP/protection.json"
    printf '%s\n' "$GP_PAGES_JSON" > "$GP_TMP/pages.json"
    gp_say "== 1. while private: Actions default workflow permissions read"
    for r in $GP_ORDER; do
        [ "${WFP[$r]}" = read ] && { gp_say "$r: already read"; continue; }
        gp_write PUT "repos/$GP_OWNER/$r/actions/permissions/workflow" --input "$GP_TMP/workflow.json" || return 1
        j=$(gp_get "repos/$GP_OWNER/$r/actions/permissions/workflow") || { gp_err "$r: workflow permissions read back failed"; return 1; }
        [ "$(gp_wf_ok <<< "$j")" = read ] || { gp_err "$r: workflow permissions read back '$(gp_wf_ok <<< "$j")', expected read; nothing switched"; return 1; }
    done
    gp_say "== 2. switch"
    for r in $GP_ORDER; do
        ep=repos/$GP_OWNER/$r
        if [ "${VIS[$r]}" != public ]; then
            gp_write PATCH "$ep" -f visibility=public || { gp_err "stopped at $r (visibility)"; return 1; }
            GP_PUBLIC+="${GP_PUBLIC:+ }$r"
        fi
        { [ "${SS[$r]}" = enabled ] && [ "${PP[$r]}" = enabled ]; } ||
            gp_write PATCH "$ep" --input "$GP_TMP/security.json" || { gp_err "stopped at $r (secret scanning)"; return 1; }
        [ "${PROT[$r]}" = on ] ||
            gp_write PUT "$ep/branches/main/protection" --input "$GP_TMP/protection.json" || { gp_err "stopped at $r (protection)"; return 1; }
        j=$(gp_get "$ep") || { gp_err "$r: read back failed"; return 1; }
        c=$(jq -r '[.visibility, (.security_and_analysis.secret_scanning.status // "-"), (.security_and_analysis.secret_scanning_push_protection.status // "-")] | join(" ")' <<< "$j")
        [ "$c" = "public enabled enabled" ] || { gp_err "$r: read back '$c', expected 'public enabled enabled'; stopped"; return 1; }
        j=$(gp_get "$ep/branches/main/protection") || { gp_err "$r: main protection not readable after the PUT; stopped"; return 1; }
        [ "$(gp_prot_ok <<< "$j")" = on ] || { gp_err "$r: main protection read back is weak (force push, deletion or admin bypass); stopped"; return 1; }
        gp_say "$r: public, secret scanning + push protection enabled, main protected"
    done
    gp_say "== 2b. $GP_SITE (after tlania-distro)"
    gp_site_apply || return 1
    gp_say "== 3. deploy keys and the 8 sibling deploy-key secrets"
    for r in $GP_ORDER; do
        ep=repos/$GP_OWNER/$r
        while IFS=$'\t' read -r id t; do
            [ -z "$id" ] || gp_write DELETE "$ep/keys/$id" || { gp_err "stopped at $r (deploy key $t)"; return 1; }
        done <<< "${KEYS[$r]}"
        for t in $(gp_dksecs "$r"); do gp_write DELETE "$ep/actions/secrets/$t" || { gp_err "stopped at $r (secret $t)"; return 1; }; done
        # read back with explicit GETs: a failed GET is a failure, never an empty list
        j=$(gp_get "$ep/keys?per_page=100") || { gp_err "$r: deploy keys read back failed (HTTP $(gp_http))"; return 1; }
        [ "$(jq length <<< "$j")" = 0 ] || { gp_err "$r: deploy keys remain"; return 1; }
        j=$(gp_get "$ep/actions/secrets?per_page=100") || { gp_err "$r: secret names read back failed (HTTP $(gp_http))"; return 1; }
        [ -z "$(jq -r '.secrets[].name' <<< "$j" | gp_sibsecs)" ] || { gp_err "$r: sibling deploy-key secrets remain"; return 1; }
        gp_say "$r: no deploy key, no deploy-key secret"
    done
    gp_say "== 4. anonymous checks"
    local fail=0 home=$GP_TMP/anon code
    mkdir -p "$home"
    for r in $GP_ORDER $GP_SITE; do
        if env -u GH_TOKEN -u GITHUB_TOKEN HOME="$home" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null \
            GIT_TERMINAL_PROMPT=0 timeout "$GP_TIMEOUT" git -c credential.helper= clone -q --depth 1 \
            "$GP_CLONE_BASE/$GP_OWNER/$r" "$home/$r" > /dev/null 2>&1; then c=ok; else c=FAIL; fail=1; fi
        code=$(env -u GH_TOKEN -u GITHUB_TOKEN timeout "$GP_TIMEOUT" curl -q -s -o /dev/null -w '%{http_code}' "$GP_WEB_BASE/$GP_OWNER/$r" || true)
        [ "$code" = 200 ] || fail=1
        gp_say "$r: anonymous clone $c, HTTP $code"
        rm -rf "${home:?}/$r"
    done
    [ "$fail" = 0 ] || { gp_err "an anonymous check failed"; return 1; }
    if [ "$GP_SITE_DONE" = 1 ]; then
        gp_say "public: $n repositories; anonymous clone and HTTP 200 on each; $GP_SITE complete"
    else
        gp_say "public: $n repositories; anonymous clone and HTTP 200 on each; $GP_SITE $GP_PENDING: re-run --apply after the first release deploy"
    fi
}

# gp_site_apply: step 2b (S_* from the fresh --check); every write read back
gp_site_apply() {
    local ep=repos/$GP_OWNER/$GP_SITE j c
    if [ "$S_STATE" = missing ]; then
        gp_write POST user/repos -f name="$GP_SITE" -F private=false -F auto_init=false || { gp_err "stopped at $GP_SITE (creation)"; return 1; }
        # created public (private=false): in the stop summary even when the read back below fails
        GP_PUBLIC+="${GP_PUBLIC:+ }$GP_SITE"
        j=$(gp_get "$ep") || { gp_err "$GP_SITE: read back after the creation failed (HTTP $(gp_http)); stopped"; return 1; }
        c=$(jq -r '[.owner.login, .name, (.fork | tostring), .visibility] | join(" ")' <<< "$j")
        [ "$c" = "$GP_OWNER $GP_SITE false public" ] || { gp_err "$GP_SITE: read back '$c', expected '$GP_OWNER $GP_SITE false public'; stopped"; return 1; }
        IFS=$'\t' read -r S_SS S_PP < <(jq -r '[(.security_and_analysis.secret_scanning.status // "n/a"),
            (.security_and_analysis.secret_scanning_push_protection.status // "n/a")] | @tsv' <<< "$j")
        S_VIS=public S_MAIN=no
    elif [ "$S_VIS" != public ]; then
        gp_write PATCH "$ep" -f visibility=public || { gp_err "stopped at $GP_SITE (visibility)"; return 1; }
        GP_PUBLIC+="${GP_PUBLIC:+ }$GP_SITE"
    fi
    { [ "$S_SS" = enabled ] && [ "$S_PP" = enabled ]; } ||
        gp_write PATCH "$ep" --input "$GP_TMP/security.json" || { gp_err "stopped at $GP_SITE (secret scanning)"; return 1; }
    j=$(gp_get "$ep") || { gp_err "$GP_SITE: read back failed"; return 1; }
    c=$(jq -r '[.visibility, (.security_and_analysis.secret_scanning.status // "-"), (.security_and_analysis.secret_scanning_push_protection.status // "-")] | join(" ")' <<< "$j")
    [ "$c" = "public enabled enabled" ] || { gp_err "$GP_SITE: read back '$c', expected 'public enabled enabled'; stopped"; return 1; }
    if [ "$S_MAIN" != yes ]; then
        gp_say "$GP_SITE: main absent (empty until the first release deploy, release.yml first_release: true): Pages and main protection wait; re-run --apply after that deploy"
        return 0
    fi
    [ "$S_PAGES" = "main /" ] ||
        gp_write POST "$ep/pages" --input "$GP_TMP/pages.json" || { gp_err "stopped at $GP_SITE (Pages)"; return 1; }
    j=$(gp_get "$ep/pages") || { gp_err "$GP_SITE: Pages read back failed (HTTP $(gp_http)); stopped"; return 1; }
    c=$(jq -r '"\(.build_type // "none") \(.source.branch) \(.source.path)"' <<< "$j")
    [ "$c" = "legacy main /" ] || { gp_err "$GP_SITE: Pages read back '$c', expected 'legacy main /'; stopped"; return 1; }
    [ "$S_PROT" = on ] ||
        gp_write PUT "$ep/branches/main/protection" --input "$GP_TMP/protection.json" || { gp_err "stopped at $GP_SITE (protection)"; return 1; }
    j=$(gp_get "$ep/branches/main/protection") || { gp_err "$GP_SITE: main protection not readable after the PUT; stopped"; return 1; }
    [ "$(gp_prot_ok <<< "$j")" = on ] || { gp_err "$GP_SITE: main protection read back is weak; stopped"; return 1; }
    gp_say "$GP_SITE: public, Pages main /, main protected, secret scanning + push protection enabled (Pages build_type legacy)"
    GP_SITE_DONE=1
}

gp_main() {
    local mode='' understand=0
    while [ $# -gt 0 ]; do
        case $1 in
            --check | --plan | --purge-actions | --apply) [ -z "$mode" ] || gp_die2 "one mode only"; mode=${1#--} ;;
            --i-understand) understand=1 ;;
            --confirm) [ $# -ge 2 ] || gp_die2 "--confirm needs a value"; GP_CONFIRM=$2; shift ;;
            --components) [ $# -ge 2 ] || gp_die2 "$1 needs a value"; GP_COMPONENTS=$2; shift ;;
            --archive) [ $# -ge 2 ] || gp_die2 "$1 needs a value"; GP_ARCHIVE=$2; shift ;;
            --token-file) [ $# -ge 2 ] || gp_die2 "$1 needs a value"
                # shellcheck disable=SC2015  # C must run when either test fails
                [ -r "$2" ] && [ -s "$2" ] || gp_die2 "token file not readable or empty"
                [ "$(stat -c %a "$2")" = 600 ] || gp_die2 "token file must be mode 0600"; GP_TOKEN_FILE=$2; shift ;;
            -h | --help) gp_usage; exit 0 ;;
            *) gp_die2 "unknown argument: $1 (see --help)" ;;
        esac
        shift
    done
    [ -n "$mode" ] || { gp_usage >&2; exit 2; }
    case $mode in
        apply | purge-actions) [ "$understand" = 1 ] || gp_die2 "--$mode changes GitHub: add --i-understand; nothing changed" ;;
    esac
    [ -n "$GP_TOKEN_FILE" ] || gp_die2 "--$mode needs --token-file (gh's stored login is never used)"
    [ -r "$GP_COMPONENTS" ] || gp_die2 "not readable: $GP_COMPONENTS"
    command -v jq > /dev/null || gp_die2 "jq is required"
    GP_ORDER=$(gp_repos) || exit 2
    case $mode in
        check) gp_check ;;
        plan) gp_check || true; gp_plan ;;
        purge-actions) gp_purge ;;
        apply) gp_apply ;;
    esac
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then gp_main "$@"; fi
