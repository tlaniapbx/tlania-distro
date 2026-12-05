#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $ in greps
# iso_closure_ci_test.sh: la comprobación del cierre de la ISO en CI (.github/workflows/iso-closure.yml y
# .github/ci/iso-closure.sh) solo lee y nunca firma ni publica. Solo verificaciones estáticas, sin red:
# 1. el workflow no lee ningún secreto ni pasa token, llave o contraseña;
# 2. sus permisos son de solo lectura (contents: read, nada con escritura, ni en un job);
# 3. ni el workflow ni el script nombran el modo de firma de laboratorio ni un snapshot de desarrollo;
# 4. disparadores: workflow_dispatch, un schedule semanal y pull_request hacia main limitado por paths
#    a iso/ y a los dos archivos de esta comprobación; ningún otro;
# 5. el script ejecuta build-iso.sh solo con --stage input o closure, --snapshot fijado y el árbol APT publicado,
#    sin --keys; nada etiqueta, publica ni empuja;
# 6. acciones fijadas por SHA completo y el contenedor debian:13 con el digest de distro.yml.
#   bash tests/release/iso_closure_ci_test.sh
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
wf=$d/.github/workflows/iso-closure.yml
sh=$d/.github/ci/iso-closure.sh
for f in "$wf" "$sh"; do
    [ -f "$f" ] && ok "${f#"$d"/} exists" || bad "${f#"$d"/} exists"
done
[ -f "$wf" ] && [ -f "$sh" ] || { echo "$pass passed, $failed failed"; exit 1; }

# 1. secretos
hits=$(grep -nE 'secrets[.[]|GITHUB_TOKEN|github\.token' "$wf" "$sh")
[ -z "$hits" ] && ok "no secret and no job token is read" || bad "a secret is read: $hits"
hits=$(grep -niE '^[[:space:]]*(token|github-token|ssh-key|password|[a-z_-]*_key|[a-z_-]*_token):' "$wf")
[ -z "$hits" ] && ok "no token, key or password input" || bad "credential input: $hits"
grep -qE '^[[:space:]]+persist-credentials: false$' "$wf" &&
    ok "checkout does not persist the job token" || bad "checkout without persist-credentials: false"

# 2. permisos
grep -qE '^permissions:$' "$wf" && grep -qE '^  contents: read$' "$wf" &&
    ok "top-level permissions: contents: read" || bad "top-level permissions are not contents: read"
hits=$(grep -nE ':[[:space:]]*write\b|write-all|read-all' "$wf")
[ -z "$hits" ] && ok "no write permission" || bad "write permission: $hits"
[ "$(grep -cE '^[[:space:]]*permissions:' "$wf")" = 1 ] &&
    ok "permissions are declared once (no job widens them)" || bad "job-level permissions in iso-closure.yml"

# 3. sin modo de laboratorio ni snapshot de desarrollo
hits=$(grep -niE 'lab[-_ ]?key|lab-only' "$wf" "$sh")
[ -z "$hits" ] && ok "the lab signing mode is never named" || bad "the lab signing mode is named: $hits"
hits=$(grep -nE 'snapshot-dev|snapshot_dev|snapshot_override' "$wf" "$sh")
[ -z "$hits" ] && ok "no development snapshot option" || bad "development snapshot option: $hits"

# 4. disparadores
on=$(sed -n '/^on:/,/^[a-z]/p' "$wf")
trig=$(grep -E '^  [a-z_]+:' <<<"$on" | sed 's/^  //; s/:.*//' | sort | tr '\n' ' ')
[ "$trig" = 'pull_request schedule workflow_dispatch ' ] &&
    ok "triggers: workflow_dispatch, schedule, pull_request" || bad "triggers: $trig"
crons=$(grep -E "^    - cron: '" <<<"$on")
[ "$(grep -c . <<<"$crons")" = 1 ] && grep -qE "cron: '[0-9]+ [0-9]+ \* \* [0-6]'" <<<"$crons" &&
    ok "one weekly schedule" || bad "schedule is not one weekly cron: $crons"
pr=$(sed -n '/^  pull_request:/,/^  [a-z_]*:/p' <<<"$on")
grep -qE '^    branches: \[main\]$' <<<"$pr" && ok "pull_request is limited to main" || bad "pull_request not limited to main"
paths=$(sed -n '/^    paths:/,/^    [a-z]/p' <<<"$pr" | sed -n "s/^      - '\(.*\)'$/\1/p")
grep -qx 'iso/\*\*' <<<"$paths" && ok "pull_request runs when iso/ changes" || bad "pull_request paths lack iso/**"
others=$(grep -vxE 'iso/\*\*|\.github/workflows/iso-closure\.yml|\.github/ci/iso-closure\.sh' <<<"$paths")
[ -n "$paths" ] && [ -z "$others" ] && ok "pull_request paths: only iso/ and this check" ||
    bad "pull_request paths: ${paths:-none}"

# 5. solo el cierre, sin llaves, sin publicar
calls=$(grep -E 'build-iso\.sh' "$sh" | grep -vE '^\s*#')
[ "$(grep -c . <<<"$calls")" = 1 ] && grep -qF -- '--stage "$stage"' <<<"$calls" &&
    ok "the script runs build-iso.sh once, with the requested --stage" || bad "build-iso.sh calls: $calls"
grep -qE '^    input\|closure\)$' "$sh" && ! grep -qE '^    [a-z|]*(pool|iso)[a-z|]*\)$' "$sh" &&
    ok "the script accepts only the input and closure stages" || bad "stage arms of the script"
stages=$(grep -oE 'iso-closure\.sh [a-z]+' "$wf" | sort -u | tr '\n' ' ')
[ "$stages" = 'iso-closure.sh closure iso-closure.sh info iso-closure.sh input iso-closure.sh netinst iso-closure.sh tools ' ] &&
    ok "the workflow runs the input and closure stages" || bad "workflow runs: $stages"
hits=$(grep -nE -- '--keys|--stage (pool|iso)' "$wf" "$sh")
[ -z "$hits" ] && ok "no --keys and no pool or iso stage" || bad "signing input or later stage: $hits"
grep -qF -- '--snapshot "$TLANIA_DEBIAN_SNAPSHOT"' <<<"$calls" &&
    ok "build-iso.sh gets the pinned --snapshot" || bad "build-iso.sh without the pinned snapshot"
grep -q 'TLANIA_DEBIAN_SNAPSHOT' "$sh" && grep -q 'iso/lib/iso-build.sh' "$sh" &&
    ok "the snapshot comes from iso/lib/iso-build.sh" || bad "snapshot source"
grep -qE "^repo_url=https://tlaniapbx\.github\.io/tlania-repo/debian$" "$sh" &&
    ok "--repo is the published, signed APT tree" || bad "--repo is not the published APT tree"
grep -qE 'build-iso\.sh.*--no-container' <<<"$calls" && ok "steps run in the job container (--no-container)" ||
    bad "build-iso.sh without --no-container"
hits=$(grep -nE 'git push|git tag|gh release|gh api|publish\.sh|deploy-pages|upload-pages-artifact|aptly publish' "$wf" "$sh")
[ -z "$hits" ] && ok "nothing tags, releases, publishes or pushes" || bad "publication step: $hits"

# 6. acciones y contenedor
uses=$(grep -E '^[[:space:]-]*uses:' "$wf")
unpinned=$(grep -vE 'uses: [A-Za-z0-9_.-]+/[A-Za-z0-9_./-]+@[0-9a-f]{40} # v[0-9]' <<<"$uses")
[ -n "$uses" ] && [ -z "$unpinned" ] && ok "every action is pinned to a commit SHA with its version" ||
    bad "unpinned action: $unpinned"
img=$(sed -n 's/^      image: \(debian:13@sha256:[0-9a-f]\{64\}\)$/\1/p' "$d/.github/workflows/distro.yml")
[ -n "$img" ] && grep -qxF "      image: $img" "$wf" &&
    ok "the job runs in the debian:13 digest of distro.yml" || bad "container image differs from distro.yml"

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
