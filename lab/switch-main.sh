#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# switch-main.sh: atomic switch of `main` to `debian13` and the rc tag (T19.1, D-L136).
#
#   lab/switch-main.sh --check  [OPTIONS]   read-only precheck table; exit 1 on any blocker
#   lab/switch-main.sh --plan   [OPTIONS]   print the exact command sequence, change nothing
#   lab/switch-main.sh --apply  --i-understand [--confirm TEXT] [OPTIONS]
#   lab/switch-main.sh --rc-tag --i-understand [--confirm TEXT] [OPTIONS]
#
# The repositories are the code repositories of repo/components.list, cloned side by side in
# the workspace (default: the directory holding tlania-distro), each with the remote `official`.
#
# --check   per repository: local main, official main and debian13 (git ls-remote), local
#           debian13, fast-forward test (merge-base --is-ancestor main debian13), clean tracked
#           tree, the rollback tag `main-before-debian13` and the rc tag on the remote. Blockers:
#           no debian13; its commit not fetched; tracked changes; local debian13 holding commits
#           the remote lacks; main not an ancestor of debian13; local main not an ancestor of
#           debian13; a remote rollback tag not exactly at main (stale, or main moved after it was
#           tagged, e.g. debian13 moved mid-run), or a local one differing from it; main already at
#           debian13 without a rollback tag; main missing (except tlania-sounds-es-mx, which gets
#           a new main and never a rollback tag, D-L136).
# --apply   refuses unless --i-understand is given and the confirmation text is typed (stdin, or
#           --confirm) as "switch main to debian13 in N repositories". Fetches `official` (no
#           prune), re-runs --check (fresh ls-remote, mandatory), then:
#             1. every repository: annotated tag main-before-debian13 on official/main, pushed;
#                all tags are pushed and read back (tag = main, main and debian13 unmoved since
#                the check) before any branch moves;
#             2. every repository: re-read its rollback tag on the remote (must still be at the
#                checked main), then a compare-and-swap push
#                  git push --force-with-lease=refs/heads/main:<checked main> official \
#                      <debian13 sha>:refs/heads/main
#                (tlania-sounds-es-mx: `--force-with-lease=refs/heads/main:`, main must not
#                exist). This is the only use of a lease and of any force: the push applies only
#                when the remote main is still the checked commit, and the script verifies before
#                pushing that this commit is an ancestor of debian13, so the update is always a
#                fast-forward; then the local main follows (fast-forward only);
#             3. writes the rc commits file (--out, default lab/rc-commits.tsv).
#           Any error stops before the next repository. A re-run resumes: the state is read from
#           the remote (a pushed tag or a main already at debian13 counts as done).
# --rc-tag  same gate ("tag <RC> in N repositories"): annotated <RC> on every repository at the
#           commit of the rc commits file (official main must still be there), pushed; resumable.
#
# rc commits file (the format lab/lib/from-zero-stages.sh fz_read_rc reads): header
# "repo<TAB>tag<TAB>commit", one row per repository, then one comment per repository
# "# version<TAB><repo><TAB><first version of debian/changelog at that commit>".
#
# Options:
#   --workspace DIR     directory holding the repositories
#   --components FILE   repository list (default repo/components.list of this tlania-distro)
#   --remote NAME       remote to read and push (default official)
#   --out FILE          rc commits file (default lab/rc-commits.tsv)
#   --rc NAME           rc tag (default tlania-0.1.0-alpha.3-rc1)
#   --token-file PATH   GitHub token file, read only by a one-shot git credential helper
#                       (never printed, never in argv); without it git uses no credential and
#                       never prompts
#   --no-ls-remote      --check/--plan only: read the remote-tracking refs and local tags
#                       instead of the remote (no network, possibly stale; not for --apply)
# Exit: 0 ok; 1 blocker or failed step; 2 usage or refused gate.
# Environment: SWITCH_NET_TIMEOUT (seconds per network git call, default 120).
set -euo pipefail

SM_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
SM_ROLLBACK=main-before-debian13
SM_NEW_MAIN=tlania-sounds-es-mx
SM_WS=$(dirname "$SM_DIR")
SM_COMPONENTS=$SM_DIR/repo/components.list
SM_REMOTE=official
SM_OUT=$SM_DIR/lab/rc-commits.tsv
SM_RC=tlania-0.1.0-alpha.3-rc1
SM_LSREMOTE=1
SM_NET_TIMEOUT=${SWITCH_NET_TIMEOUT:-120}
export GIT_TERMINAL_PROMPT=0 GIT_OPTIONAL_LOCKS=0

sm_usage() { sed -n '2,/^set -euo/p' "${BASH_SOURCE[0]}" | sed '$d; s/^# \{0,1\}//'; }
sm_die2() { printf 'switch-main: %s\n' "$*" >&2; exit 2; }
sm_err() { printf 'switch-main: %s\n' "$*" >&2; }
sm_say() { printf '%s\n' "$*"; }

# sm_git REPO ARGS...: git in the repository; network calls go through sm_net
sm_git() { local r=$1; shift; git -C "$SM_WS/$r" "$@"; }

# sm_net REPO ARGS...: git with a timeout and, when --token-file was given, the one-shot
# credential helper (the helper reads the file; the token never reaches argv, env or output)
sm_net() {
    local r=$1 h='credential.https://github.com.helper'; shift
    if [ -n "${TLANIA_SWITCH_TOKEN_FILE:-}" ]; then
        # shellcheck disable=SC2016  # expanded by the helper's shell, not here
        timeout "$SM_NET_TIMEOUT" git -C "$SM_WS/$r" -c "$h=" \
            -c "$h="'!f() { echo username=x-access-token; echo "password=$(cat "$TLANIA_SWITCH_TOKEN_FILE")"; }; f' "$@"
    else
        timeout "$SM_NET_TIMEOUT" git -C "$SM_WS/$r" -c credential.helper= "$@"
    fi
}

sm_repos() { sed -e 's/#.*//' -e 's/[[:space:]]//g' -e '/^$/d' "$SM_COMPONENTS"; }
sm_short() { [ -n "$1" ] && printf '%.10s' "$1" || printf -- '-'; }
sm_anc() { sm_git "$1" merge-base --is-ancestor "$2" "$3" 2>/dev/null; }
sm_has() { sm_git "$1" cat-file -e "$2^{commit}" 2>/dev/null; }

# sm_refs REPO: "sha<TAB>ref" lines for the remote's main, debian13 and the two tags (tags as
# refs/tags/T and, when annotated, the peeled refs/tags/T^{}).
sm_refs() {
    local r=$1
    if [ "$SM_LSREMOTE" = 1 ]; then
        sm_net "$r" ls-remote "$SM_REMOTE" refs/heads/main refs/heads/debian13 \
            "refs/tags/$SM_ROLLBACK" "refs/tags/$SM_ROLLBACK^{}" "refs/tags/$SM_RC" "refs/tags/$SM_RC^{}"
    else
        sm_git "$r" for-each-ref --format='%(objectname)%09%(refname)' \
            "refs/remotes/$SM_REMOTE/main" "refs/remotes/$SM_REMOTE/debian13" |
            sed "s#refs/remotes/$SM_REMOTE/#refs/heads/#"
        sm_git "$r" for-each-ref --format='%(objectname)%09%(refname)%0a%(*objectname)%09%(refname)^{}' \
            "refs/tags/$SM_ROLLBACK" "refs/tags/$SM_RC" | { grep -v '^[[:space:]]' || true; }
    fi
}

# sm_pick REFS REF: commit of REF (the peeled line wins for an annotated tag)
sm_pick() { awk -F '\t' -v r="$2" '$2 == r "^{}" {p = $1} $2 == r {s = $1} END {print (p != "" ? p : s)}' <<< "$1"; }

declare -A LMAIN RMAIN RD13 LD13 TAG RCT STATE BLOCK NOTE
# sm_scan REPO: fills the arrays for REPO; returns 1 when it cannot read the remote
sm_scan() {
    local r=$1 refs b='' n='' s
    LMAIN[$r]='' RMAIN[$r]='' RD13[$r]='' LD13[$r]='' TAG[$r]='' RCT[$r]=''
    if ! sm_git "$r" rev-parse --git-dir > /dev/null 2>&1; then
        STATE[$r]=missing BLOCK[$r]="no clone at $SM_WS/$r" NOTE[$r]=''; return 0
    fi
    if ! refs=$(sm_refs "$r" 2> /dev/null); then
        STATE[$r]=unknown BLOCK[$r]="cannot read $SM_REMOTE (no token? use --token-file or --no-ls-remote)"
        NOTE[$r]=''; return 0
    fi
    RMAIN[$r]=$(sm_pick "$refs" refs/heads/main)
    RD13[$r]=$(sm_pick "$refs" refs/heads/debian13)
    TAG[$r]=$(sm_pick "$refs" "refs/tags/$SM_ROLLBACK")
    RCT[$r]=$(sm_pick "$refs" "refs/tags/$SM_RC")
    LMAIN[$r]=$(sm_git "$r" rev-parse -q --verify refs/heads/main || true)
    LD13[$r]=$(sm_git "$r" rev-parse -q --verify refs/heads/debian13 || true)
    local d=${RD13[$r]} m=${RMAIN[$r]} t=${TAG[$r]} lt
    lt=$(sm_git "$r" rev-parse -q --verify "refs/tags/$SM_ROLLBACK^{commit}" || true)
    if [ -n "$lt" ] && [ "$lt" != "${t:-$m}" ]; then b+="local $SM_ROLLBACK at $(sm_short "$lt") differs from ${t:+the remote tag}${t:-main}; "; fi
    if [ -n "$t" ] && [ "$r" = "$SM_NEW_MAIN" ]; then b+="$SM_ROLLBACK on the new-main repository; "; fi
    if [ -n "$(sm_git "$r" status --porcelain --untracked-files=no)" ]; then b+="tracked changes; "; fi
    s=$(sm_git "$r" status --porcelain | grep -c '^??' || true)
    [ "$s" = 0 ] || n+="$s untracked; "
    if [ -z "$d" ]; then
        b+="no $SM_REMOTE/debian13; "; STATE[$r]=blocked
    elif ! sm_has "$r" "$d"; then
        b+="debian13 commit not fetched (git fetch $SM_REMOTE); "; STATE[$r]=blocked
    else
        if [ -n "${LD13[$r]}" ] && [ "${LD13[$r]}" != "$d" ]; then
            if sm_anc "$r" "${LD13[$r]}" "$d"; then n+="local debian13 behind; "
            else b+="local debian13 has commits $SM_REMOTE lacks; "; fi
        fi
        if [ -n "${LMAIN[$r]}" ] && ! sm_anc "$r" "${LMAIN[$r]}" "$d"; then
            b+="local main is not an ancestor of debian13; "
        fi
        if [ -z "$m" ]; then
            if [ "$r" = "$SM_NEW_MAIN" ]; then STATE[$r]=create
            else b+="no $SM_REMOTE/main; "; STATE[$r]=blocked; fi
        elif [ "$m" = "$d" ]; then
            STATE[$r]=switched
            if [ -z "$t" ] && [ "$r" != "$SM_NEW_MAIN" ]; then b+="main at debian13 without $SM_ROLLBACK; "
            elif [ -n "$t" ] && ! sm_anc "$r" "$t" "$m"; then b+="$SM_ROLLBACK not an ancestor of main; "; fi
        elif ! sm_has "$r" "$m"; then
            b+="main commit not fetched (git fetch $SM_REMOTE); "; STATE[$r]=blocked
        elif sm_anc "$r" "$m" "$d"; then
            STATE[$r]=ff
            # the rollback tag must name the current main exactly: an older tag is stale, and a
            # main that moved after its tag (debian13 moved mid-run) needs the operator
            if [ -n "$t" ] && [ "$t" != "$m" ]; then
                b+="$SM_ROLLBACK at $(sm_short "$t") is not main $(sm_short "$m") (stale tag, or main moved after tagging); "
            fi
        else
            b+="non-fast-forward (main not an ancestor of debian13); "; STATE[$r]=blocked
        fi
        if [ -n "${RCT[$r]}" ]; then
            if [ -n "$m" ] && [ "${RCT[$r]}" = "$m" ]; then n+="$SM_RC present; "
            else n+="$SM_RC present at another commit; "; fi
        fi
    fi
    BLOCK[$r]=${b%; } NOTE[$r]=${n%; }
}

sm_scan_all() { local r; for r in $(sm_repos); do sm_scan "$r"; done; }

# sm_table: prints the precheck table; returns 1 when any repository has a blocker
sm_table() {
    local r rc=0 tree
    if [ "$SM_LSREMOTE" = 1 ]; then sm_say "source: git ls-remote $SM_REMOTE (fresh)"
    else sm_say "source: local refs/remotes/$SM_REMOTE/* and local tags (--no-ls-remote: may be stale)"; fi
    printf '%-24s %-10s %-10s %-10s %-10s %-9s %-10s %-10s %s\n' REPO LOCAL-MAIN MAIN DEBIAN13 \
        LOCAL-D13 STATE ROLLBACK RC 'BLOCKERS / NOTES'
    for r in $(sm_repos); do
        tree="${BLOCK[$r]}"
        [ -z "$tree" ] || rc=1
        printf '%-24s %-10s %-10s %-10s %-10s %-9s %-10s %-10s %s\n' "$r" "$(sm_short "${LMAIN[$r]}")" \
            "$(sm_short "${RMAIN[$r]}")" "$(sm_short "${RD13[$r]}")" "$(sm_short "${LD13[$r]}")" \
            "${STATE[$r]}" "$(sm_short "${TAG[$r]}")" "$(sm_short "${RCT[$r]}")" \
            "${tree:+BLOCKER: $tree}${tree:+${NOTE[$r]:+ | }}${NOTE[$r]}"
    done
    local n; n=$(sm_repos | wc -l)
    if [ "$rc" = 0 ]; then sm_say "check: $n repositories, no blocker"; else sm_say "check: BLOCKED"; fi
    return "$rc"
}

# sm_plan: the command sequence --apply would run (prints only)
sm_plan() {
    local r d m g
    sm_say "# 0. every repository: git -C <ws>/<repo> fetch --no-prune $SM_REMOTE; --check with ls-remote"
    sm_say "# network git calls use the one-shot helper (credential.https://github.com.helper reading the --token-file path)"
    sm_say "# 1. rollback tags, all pushed and read back before any branch moves"
    for r in $(sm_repos); do
        m=${RMAIN[$r]} g="git -C $SM_WS/$r"
        if [ -z "$m" ]; then sm_say "#   $r: no main, new main (D-L136), no rollback tag"
        elif [ -n "${TAG[$r]}" ]; then sm_say "#   $r: $SM_ROLLBACK already on $SM_REMOTE (done)"
        else
            sm_say "$g tag -a $SM_ROLLBACK -m 'main before the switch to debian13 (T19.1)' $m"
            sm_say "$g push $SM_REMOTE refs/tags/$SM_ROLLBACK"
        fi
    done
    sm_say "#   then: git ls-remote $SM_REMOTE refs/tags/$SM_ROLLBACK in every repository"
    sm_say "# 2. per repository: re-read its rollback tag (must be at the checked main), compare-and-swap"
    sm_say "#    fast-forward push (the lease is the checked main; it is an ancestor of debian13), local main follows"
    for r in $(sm_repos); do
        d=${RD13[$r]} g="git -C $SM_WS/$r"
        if [ "${STATE[$r]}" = switched ]; then sm_say "#   $r: main already at debian13 (done)"; continue; fi
        sm_say "$g ls-remote $SM_REMOTE refs/tags/$SM_ROLLBACK^{}   # must be ${RMAIN[$r]:-absent}"
        sm_say "$g push --force-with-lease=refs/heads/main:${RMAIN[$r]} $SM_REMOTE ${d:-<debian13>}:refs/heads/main"
        if [ -z "${LMAIN[$r]}" ]; then sm_say "$g branch main ${d:-<debian13>}"
        else sm_say "$g update-ref refs/heads/main ${d:-<debian13>} ${LMAIN[$r]}   # merge --ff-only when main is checked out"; fi
    done
    sm_say "# 3. write $SM_OUT (repo, tag $SM_RC, commit; version comments)"
    sm_say "# later, after CI on main: $0 --rc-tag --i-understand (annotated $SM_RC, pushed)"
    [ -z "$(for r in $(sm_repos); do printf '%s' "${BLOCK[$r]}"; done)" ] ||
        sm_say "# NOTE: --check reports blockers; --apply would refuse"
}

# sm_confirm TEXT: the typed confirmation (--confirm or one line of stdin) must equal TEXT
sm_confirm() {
    local got=${SM_CONFIRM-}
    if [ -z "${SM_CONFIRM+x}" ]; then
        printf 'Type exactly: %s\n> ' "$1" >&2
        IFS= read -r got || got=''
    fi
    [ "$got" = "$1" ] || sm_die2 "confirmation text does not match; nothing changed"
}

sm_version() { sm_git "$1" show "$2:debian/changelog" 2> /dev/null | sed -n '1s/^[^ ]* (\([^)]*\)).*/\1/p'; }

# sm_push_main REPO SHA EXPECTED: compare-and-swap update of the remote main from EXPECTED (empty:
# main must not exist) to SHA; refuses unless EXPECTED is an ancestor of SHA, so the lease (the
# only force-like push of this script) never rewrites history
sm_push_main() {
    local r=$1 sha=$2 old=${3:-}
    if [ -n "$old" ] && ! sm_anc "$r" "$old" "$sha"; then
        sm_err "$r: $old is not an ancestor of $sha; refusing a non-fast-forward"; return 1
    fi
    sm_net "$r" push --no-verify "--force-with-lease=refs/heads/main:$old" "$SM_REMOTE" "$sha:refs/heads/main"
}

# sm_remote_tag REPO: commit of the rollback tag on the remote now (empty when absent)
sm_remote_tag() {
    local refs
    refs=$(sm_net "$1" ls-remote "$SM_REMOTE" "refs/tags/$SM_ROLLBACK" "refs/tags/$SM_ROLLBACK^{}") || return 1
    sm_pick "$refs" "refs/tags/$SM_ROLLBACK"
}

# sm_follow REPO SHA: the local main follows SHA, fast-forward only
sm_follow() {
    local r=$1 sha=$2 cur head
    cur=$(sm_git "$r" rev-parse -q --verify refs/heads/main || true)
    if [ -z "$cur" ]; then sm_git "$r" branch main "$sha"; return; fi
    [ "$cur" = "$sha" ] && return 0
    sm_anc "$r" "$cur" "$sha" || { sm_err "$r: local main is not an ancestor of $sha"; return 1; }
    head=$(sm_git "$r" symbolic-ref -q HEAD || true)
    if [ "$head" = refs/heads/main ]; then sm_git "$r" merge -q --ff-only "$sha"
    else sm_git "$r" update-ref refs/heads/main "$sha" "$cur"; fi
}

# sm_tag REPO NAME SHA MESSAGE: annotated local tag (reused when already at SHA), pushed
sm_tag() {
    local r=$1 t=$2 sha=$3 msg=$4 have
    have=$(sm_git "$r" rev-parse -q --verify "refs/tags/$t^{commit}" || true)
    if [ -z "$have" ]; then sm_git "$r" tag -a "$t" -m "$msg" "$sha"
    elif [ "$have" != "$sha" ]; then sm_err "$r: local tag $t points at $have, not $sha"; return 1; fi
    sm_net "$r" push --no-verify "$SM_REMOTE" "refs/tags/$t"
}

sm_apply() {
    local r n d tmp
    [ "$SM_LSREMOTE" = 1 ] || sm_die2 "--apply needs the fresh ls-remote check (drop --no-ls-remote)"
    for r in $(sm_repos); do
        sm_git "$r" rev-parse --git-dir > /dev/null 2>&1 || { sm_err "$r: no clone at $SM_WS/$r"; return 1; }
        sm_net "$r" fetch -q --no-prune "$SM_REMOTE" || { sm_err "$r: fetch failed"; return 1; }
    done
    sm_scan_all
    sm_table || { sm_err "--check has blockers; nothing changed"; return 1; }
    n=$(sm_repos | wc -l)
    sm_confirm "switch main to debian13 in $n repositories"
    sm_say "== 1. rollback tags"
    declare -A PMAIN PD13
    for r in $(sm_repos); do PMAIN[$r]=${RMAIN[$r]} PD13[$r]=${RD13[$r]}; done
    for r in $(sm_repos); do
        if [ "$r" = "$SM_NEW_MAIN" ]; then sm_say "$r: new main (D-L136), no rollback tag"; continue; fi
        if [ "${STATE[$r]}" = switched ]; then sm_say "$r: already switched"; continue; fi
        if [ -n "${TAG[$r]}" ]; then sm_say "$r: $SM_ROLLBACK already on $SM_REMOTE (done)"; continue; fi
        sm_tag "$r" "$SM_ROLLBACK" "${RMAIN[$r]}" "main before the switch to debian13 (T19.1)" ||
            { sm_err "stopped at $r (rollback tag); re-run --apply to resume"; return 1; }
        sm_say "$r: $SM_ROLLBACK pushed at ${RMAIN[$r]}"
    done
    # read back: every tag on the remote at the commit tagged, main and debian13 unmoved since the
    # check (the window includes the typed confirmation)
    for r in $(sm_repos); do
        sm_scan "$r"
        [ "${RMAIN[$r]}" = "${PMAIN[$r]}" ] ||
            { sm_err "$r: main moved since the check ($(sm_short "${PMAIN[$r]}") -> $(sm_short "${RMAIN[$r]}")); no branch moved"; return 1; }
        [ "${RD13[$r]}" = "${PD13[$r]}" ] ||
            { sm_err "$r: debian13 moved since the check ($(sm_short "${PD13[$r]}") -> $(sm_short "${RD13[$r]}")); no branch moved"; return 1; }
        if [ "$r" != "$SM_NEW_MAIN" ] && [ -n "${RMAIN[$r]}" ] && [ "${STATE[$r]}" != switched ] && [ "${TAG[$r]}" != "${RMAIN[$r]}" ]; then
            sm_err "$r: $SM_ROLLBACK not on $SM_REMOTE at main after the push; no branch moved"; return 1
        fi
        [ -z "${BLOCK[$r]}" ] || { sm_err "$r: blocker after the tags: ${BLOCK[$r]}; no branch moved"; return 1; }
    done
    sm_say "== 2. fast-forward main to debian13"
    for r in $(sm_repos); do
        d=${RD13[$r]}
        if [ "${STATE[$r]}" != switched ]; then
            local want=${PMAIN[$r]} now
            [ "$r" != "$SM_NEW_MAIN" ] || want=''
            now=$(sm_remote_tag "$r") || { sm_err "stopped at $r (cannot read $SM_ROLLBACK)"; return 1; }
            [ "$now" = "$want" ] || { sm_err "$r: $SM_ROLLBACK on $SM_REMOTE is now $(sm_short "$now"), expected $(sm_short "$want"); stopped before its push"; return 1; }
            sm_push_main "$r" "$d" "${PMAIN[$r]}" || { sm_err "stopped at $r (push main refused); re-run --apply to resume"; return 1; }
        fi
        sm_follow "$r" "$d" || { sm_err "stopped at $r (local main); re-run --apply to resume"; return 1; }
        sm_say "$r: main = $d"
    done
    sm_say "== 3. $SM_OUT"
    tmp=$(mktemp "$SM_OUT.XXXXXX")
    # shellcheck disable=SC2094  # sm_err writes to stderr, not to $tmp
    {
        printf 'repo\ttag\tcommit\n'
        for r in $(sm_repos); do
            sm_scan "$r"
            [ "${RMAIN[$r]}" = "${RD13[$r]}" ] || { sm_err "$r: $SM_REMOTE/main != debian13 after the switch"; rm -f "$tmp"; return 1; }
            printf '%s\t%s\t%s\n' "$r" "$SM_RC" "${RMAIN[$r]}"
        done
        for r in $(sm_repos); do printf '# version\t%s\t%s\n' "$r" "$(sm_version "$r" "${RMAIN[$r]}")"; done
    } > "$tmp" || { rm -f "$tmp"; return 1; }
    mv "$tmp" "$SM_OUT"
    sm_say "switched $n repositories; wrote $SM_OUT"
}

sm_rc_tag() {
    local r n c bad='' rows
    [ "$SM_LSREMOTE" = 1 ] || sm_die2 "--rc-tag needs the remote (drop --no-ls-remote)"
    [ -r "$SM_OUT" ] || { sm_err "missing $SM_OUT (written by --apply)"; return 1; }
    rows=$(awk -F '\t' '/^#/ || NF == 0 || (NR == 1 && $1 == "repo") {next} {print $1 "\t" $2 "\t" $3}' "$SM_OUT")
    for r in $(sm_repos); do
        c=$(awk -F '\t' -v r="$r" -v t="$SM_RC" '$1 == r && $2 == t {print $3}' <<< "$rows")
        [[ $c =~ ^[0-9a-f]{40}$ ]] || { bad+="$r: no $SM_RC row in $SM_OUT; "; continue; }
        sm_scan "$r"
        [ "${RMAIN[$r]}" = "$c" ] || bad+="$r: $SM_REMOTE/main is not $c; "
        [ -z "${RCT[$r]}" ] || [ "${RCT[$r]}" = "$c" ] || bad+="$r: $SM_RC already at ${RCT[$r]}; "
        sm_has "$r" "$c" || bad+="$r: commit $c not fetched; "
    done
    [ -z "$bad" ] || { sm_err "rc-tag blocked: ${bad%; }; nothing changed"; return 1; }
    n=$(sm_repos | wc -l)
    sm_confirm "tag $SM_RC in $n repositories"
    for r in $(sm_repos); do
        c=$(awk -F '\t' -v r="$r" -v t="$SM_RC" '$1 == r && $2 == t {print $3}' <<< "$rows")
        if [ "${RCT[$r]}" = "$c" ]; then sm_say "$r: $SM_RC already on $SM_REMOTE (done)"; continue; fi
        sm_tag "$r" "$SM_RC" "$c" "Tlania 0.1.0 alpha.3 release candidate 1" ||
            { sm_err "stopped at $r ($SM_RC); re-run --rc-tag to resume"; return 1; }
        sm_say "$r: $SM_RC pushed at $c"
    done
}

sm_main() {
    local mode='' understand=0
    while [ $# -gt 0 ]; do
        case $1 in
            --check | --plan | --apply | --rc-tag) [ -z "$mode" ] || sm_die2 "one mode only"; mode=${1#--} ;;
            --i-understand) understand=1 ;;
            --confirm) [ $# -ge 2 ] || sm_die2 "--confirm needs a value"; SM_CONFIRM=$2; shift ;;
            --workspace) [ $# -ge 2 ] || sm_die2 "$1 needs a value"; SM_WS=$2; shift ;;
            --components) [ $# -ge 2 ] || sm_die2 "$1 needs a value"; SM_COMPONENTS=$2; shift ;;
            --remote) [ $# -ge 2 ] || sm_die2 "$1 needs a value"; SM_REMOTE=$2; shift ;;
            --out) [ $# -ge 2 ] || sm_die2 "$1 needs a value"; SM_OUT=$2; shift ;;
            --rc) [ $# -ge 2 ] || sm_die2 "$1 needs a value"; SM_RC=$2; shift ;;
            --token-file) [ $# -ge 2 ] || sm_die2 "$1 needs a value"
                [ -r "$2" ] || sm_die2 "token file not readable"; TLANIA_SWITCH_TOKEN_FILE=$2
                export TLANIA_SWITCH_TOKEN_FILE; shift ;;
            --no-ls-remote) SM_LSREMOTE=0 ;;
            -h | --help) sm_usage; exit 0 ;;
            *) sm_die2 "unknown argument: $1 (see --help)" ;;
        esac
        shift
    done
    [ -n "$mode" ] || { sm_usage >&2; exit 2; }
    [ -r "$SM_COMPONENTS" ] || sm_die2 "not readable: $SM_COMPONENTS"
    [ -d "$SM_WS" ] || sm_die2 "not a directory: $SM_WS"
    case $mode in
        apply | rc-tag) [ "$understand" = 1 ] || sm_die2 "--$mode changes the remotes: add --i-understand; nothing changed" ;;
    esac
    case $mode in
        check) sm_scan_all; sm_table ;;
        plan) sm_scan_all; sm_table || true; sm_plan ;;
        apply) sm_apply ;;
        rc-tag) sm_rc_tag ;;
    esac
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then sm_main "$@"; fi
