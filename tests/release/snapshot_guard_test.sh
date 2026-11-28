#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $ in greps
# snapshot_guard_test.sh: a release ISO is always built from a Debian snapshot (FX-95). Static
# checks only, no network:
# 1. nothing under .github/ names --no-snapshot-dev or --snapshot-dev-override (no workflow may
#    build from the live mirror or from another stamp than the rc pin);
#    every workflow line that runs build-iso.sh passes --snapshot;
# 2. build-iso.sh refuses a release build without --snapshot unless --no-snapshot-dev is given,
#    and one with a --snapshot other than the pin unless --snapshot-dev-override is given; both
#    are switched on only by their own argument (no environment variable);
# 3. the rc's snapshot is pinned once, in iso/lib/iso-build.sh, and from-zero stage 8 uses it.
# The functional side (refusals, records) is iso/tests/snapshot_test.sh.
#   bash tests/release/snapshot_guard_test.sh
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }

hits=$(grep -rn -- 'no-snapshot-dev\|no_snapshot_dev\|snapshot-dev-override\|snapshot_override' "$d/.github" 2>/dev/null)
[ -z "$hits" ] && ok "nothing under .github/ names --no-snapshot-dev or --snapshot-dev-override" ||
    bad "a workflow names a development snapshot option: $hits"
hits=$(grep -rn 'build-iso\.sh' "$d/.github" 2>/dev/null | grep -v -- '--snapshot')
[ -z "$hits" ] && ok "every workflow line running build-iso.sh passes --snapshot" || bad "build-iso.sh without --snapshot: $hits"

b=$d/iso/build-iso.sh
assigns=$(grep -nE '(^|[[:space:];])no_snapshot_dev=' "$b" | grep -vE 'no_snapshot_dev=0$|--no-snapshot-dev\) no_snapshot_dev=1;')
[ -z "$assigns" ] && ok "no_snapshot_dev is set only from the --no-snapshot-dev argument" ||
    bad "other assignments of no_snapshot_dev: $assigns"
assigns=$(grep -nE '(^|[[:space:];])snapshot_override=' "$b" | grep -vE 'snapshot_override=0$|--snapshot-dev-override\) snapshot_override=1;')
[ -z "$assigns" ] && ok "snapshot_override is set only from the --snapshot-dev-override argument" ||
    bad "other assignments of snapshot_override: $assigns"
grep -qF '[ "$snapshot" != "$TLANIA_DEBIAN_SNAPSHOT" ] &&' "$b" && grep -qF 'differs from the rc pin TLANIA_DEBIAN_SNAPSHOT=' "$b" &&
    ok "build-iso.sh refuses a release --snapshot other than the pin" || bad "pin refusal in build-iso.sh"
grep -qF 'if [ -z "$inner" ] && [ -z "$lab_key" ] && [ -z "$snapshot" ] && [ "$no_snapshot_dev" = 0 ]; then' "$b" &&
    grep -qF 'die "a release build needs --snapshot STAMP' "$b" &&
    ok "build-iso.sh refuses a release build without --snapshot" || bad "release refusal in build-iso.sh"

lib=$d/iso/lib/iso-build.sh
[ "$(grep -cE '^TLANIA_DEBIAN_SNAPSHOT=[0-9]{8}T[0-9]{6}Z$' "$lib")" -eq 1 ] &&
    ok "the rc's snapshot is pinned once in iso/lib/iso-build.sh ($(sed -n 's/^TLANIA_DEBIAN_SNAPSHOT=//p' "$lib"))" ||
    bad "one TLANIA_DEBIAN_SNAPSHOT pin in iso/lib/iso-build.sh"
! grep -nE '(^|;)[[:space:]]*((export|local|readonly|declare)[[:space:]]+)?TLANIA_DEBIAN_SNAPSHOT=' "$b" && ok "build-iso.sh never reassigns the pin" ||
    bad "build-iso.sh reassigns TLANIA_DEBIAN_SNAPSHOT"
sed -n '/^fz_stage_iso()/,/^}/p' "$d/lab/lib/from-zero-stages.sh" | grep -q -- '--snapshot "$snap"' &&
    ok "from-zero stage 8 passes the rc's snapshot" || bad "from-zero stage 8 passes --snapshot"

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
