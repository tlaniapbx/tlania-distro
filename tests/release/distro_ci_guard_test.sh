#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $ in greps
# distro_ci_guard_test.sh: the offline CI of tlania-distro (.github/workflows/distro.yml and
# .github/ci/distro-tests.sh) holds no credential and never reaches a release-only mode.
# Static checks only, no network:
# 1. distro.yml exists, runs on push and pull_request to main only, and reads no secret
#    (no "secrets." expression, no GITHUB_TOKEN, no token/key/password input);
# 2. its permissions are read-only (contents: read, nothing with write);
# 3. every action is pinned to a full commit SHA, like release.yml;
# 4. distro.yml never names the lab signing mode of build-iso.sh or its development snapshot
#    options, the CI scripts never pass them, and neither runs build-iso.sh at all.
#   bash tests/release/distro_ci_guard_test.sh
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }

wf=$d/.github/workflows/distro.yml
ci=$d/.github/ci/distro-tests.sh
skip=$d/.github/ci/distro-skip
for f in "$wf" "$ci" "$skip"; do
    [ -f "$f" ] && ok "${f#"$d"/} exists" || bad "${f#"$d"/} exists"
done
[ -f "$wf" ] || { echo "$pass passed, $failed failed"; exit 1; }

# 1. triggers and secrets
on=$(sed -n '/^on:/,/^[a-z]/p' "$wf")
grep -qE '^  push:' <<<"$on" && grep -qE '^  pull_request:' <<<"$on" &&
    ok "distro.yml runs on push and pull_request" || bad "distro.yml triggers: $on"
others=$(grep -E '^  [a-z_]+:' <<<"$on" | grep -vE '^  (push|pull_request):')
[ -z "$others" ] && ok "distro.yml has no other trigger" || bad "other triggers in distro.yml: $others"
[ "$(grep -cE '^    branches: \[main\]$' <<<"$on")" = 2 ] &&
    ok "both triggers are limited to main" || bad "triggers not limited to main"
hits=$(grep -nE 'secrets[.[]|GITHUB_TOKEN|github\.token' "$wf")
[ -z "$hits" ] && ok "distro.yml reads no secret" || bad "distro.yml reads a secret: $hits"
hits=$(grep -niE '^[[:space:]]*(token|ssh-key|password|[a-z_-]*_key|[a-z_-]*_token):' "$wf")
[ -z "$hits" ] && ok "distro.yml passes no token, key or password" || bad "credential input in distro.yml: $hits"
grep -qE '^[[:space:]]+persist-credentials: false$' "$wf" &&
    ok "checkout does not persist the job token" || bad "checkout without persist-credentials: false"

# 2. permissions
grep -qE '^permissions:$' "$wf" && grep -qE '^  contents: read$' "$wf" &&
    ok "top-level permissions: contents: read" || bad "top-level permissions are not contents: read"
hits=$(grep -nE ':[[:space:]]*write\b|write-all' "$wf")
[ -z "$hits" ] && ok "no write permission" || bad "write permission in distro.yml: $hits"

# 3. pinned actions
uses=$(grep -E '^[[:space:]-]*uses:' "$wf")
[ -n "$uses" ] && ok "distro.yml uses actions" || bad "no action in distro.yml"
unpinned=$(grep -vE 'uses: [A-Za-z0-9_.-]+/[A-Za-z0-9_./-]+@[0-9a-f]{40} # v[0-9]' <<<"$uses")
[ -z "$unpinned" ] && ok "every action is pinned to a commit SHA with its version" || bad "unpinned action: $unpinned"
grep -qE '^      image: debian:13@sha256:[0-9a-f]{64}$' "$wf" &&
    ok "the job runs in a debian:13 container pinned by digest" || bad "debian:13 container by digest"

# 4. no release-only mode: the workflow never names it in any spelling; the CI scripts never
#    pass its options (a skip entry may name a test file such as iso/tests/lab_key_test.sh)
hits=$(grep -niE 'lab[-_ ]?key|lab-only' "$wf")
[ -z "$hits" ] && ok "distro.yml never names the lab signing mode" || bad "distro.yml names the lab signing mode: $hits"
hits=$(grep -nE 'snapshot-dev|snapshot_dev|snapshot_override' "$wf")
[ -z "$hits" ] && ok "distro.yml never names a development snapshot option" || bad "distro.yml names a development snapshot option: $hits"
for f in "$ci" "$skip"; do
    [ -f "$f" ] || continue
    hits=$(grep -nE -- '--lab-key|--no-snapshot-dev|--snapshot-dev-override' "$f")
    [ -z "$hits" ] && ok "${f#"$d"/} passes no lab or development snapshot option" ||
        bad "${f#"$d"/} passes a release-only option: $hits"
done
hits=$(grep -nE 'build-iso\.sh' "$wf" "$ci")
[ -z "$hits" ] && ok "the offline CI never runs build-iso.sh" || bad "the offline CI runs build-iso.sh: $hits"
grep -qE 'run: bash \.github/ci/distro-tests\.sh$' "$wf" &&
    ok "distro.yml runs .github/ci/distro-tests.sh" || bad "distro.yml does not run distro-tests.sh"

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
