#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad always return 0
# rewrite_history_test.sh: tools/rewrite-history.sh sobre un repositorio sintético con términos
# inventados: --prepare copia las refs "oficiales" sin tocar el clon de origen, --rewrite mapea el
# correo institucional (metadatos y contenidos), reemplaza el teléfono y el login, conserva las identidades
# upstream y los conteos de commits, y --verify pasa; un árbol alterado falla --verify; los rechazos
# (sin términos, un espejo con remoto, una segunda reescritura) salen con 2. Necesita git-filter-repo para la
# parte de reescritura (se omite sin él).
#   bash tests/release/rewrite_history_test.sh
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
s=$d/tools/rewrite-history.sh
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
REAL_HOME=$HOME
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 HOME=$t

# términos inventados: propietario "Jane Roe", institución "exampleuni", login "jroe-personal", un término PHONE
phone1=5520001111 phone2=5530002222
printf '%s\t%s\t%s\n' PERSON '\bJane(?:\s+Roe)?\b' '<person>' PERSON '\bjroe-personal\b' '<person-login>' \
    PERSON '\bexampleuni\b' '<person-org>' PHONE "$phone2" '<phone>' > "$t/terms"
id1=$(printf %s "$phone1" | sha256sum | cut -c1-10)
inst=jane@mail.exampleuni.edu

# un remoto "oficial" con historial upstream, commits del propietario, una etiqueta anotada y una ligera
git init -q --bare -b main "$t/official.git"
git init -q -b main "$t/work"
w() { git -C "$t/work" "$@"; }
as() { local n=$1 e=$2; shift 2; GIT_AUTHOR_NAME=$n GIT_AUTHOR_EMAIL=$e GIT_COMMITTER_NAME=$n GIT_COMMITTER_EMAIL=$e w "$@"; }
echo "upstream code" > "$t/work/README"; w add README; as "Up Stream" up@issabel.org commit -qm "upstream: initial"
printf 'pkg (1.0) unstable\n -- Jane Roe <%s>  Mon, 01 Jan 2024 00:00:00 +0000\n' "$inst" > "$t/work/changelog"
printf 'call %s or %s; see https://github.com/jroe-personal/tools\n' "$phone1" "$phone2" > "$t/work/notes.md"
printf '* @jroe-personal\n' > "$t/work/CODEOWNERS"
printf 'uid\0https://github.com/jroe-personal/x\0' > "$t/work/keyring.pgp"
w add -A; as Jane "$inst" commit -qm "owner work by jroe-personal" -m "Signed-off-by: Jane Roe <$inst>"
GIT_COMMITTER_NAME=Jane GIT_COMMITTER_EMAIL=$inst w tag -a -m "frozen by jroe-personal" el10-final
printf 'call <phone> or <phone>; see https://github.com/jroe-personal/tools\n' > "$t/work/notes.md"
w add -A; as "Jane Roe" taniapbx@gmail.com commit -qm "docs: placeholder for the phones"
echo "more upstream" >> "$t/work/README"; w add -A; as "Up Stream" up@issabel.org commit -qm "upstream: more"
w tag light
w branch side HEAD~1
w remote add official "$t/official.git"; w push -q official main side --tags
git clone -q -o official "$t/official.git" "$t/src/tlania-distro"
git -C "$t/src/tlania-distro" remote set-head official main
before=$(git -C "$t/src/tlania-distro" for-each-ref --format='%(objectname) %(refname)'; git -C "$t/src/tlania-distro" status --porcelain)
up_before=$(git -C "$t/src/tlania-distro" log --all --format='%an <%ae> %cn <%ce>' | grep -c 'Up Stream <up@issabel.org> Up Stream <up@issabel.org>')

# errores de uso
"$s" --mirror-dir "$t/x" --prepare "$t/src" --repos tlania-distro > /dev/null 2>&1; rc=$?
[ "$rc" = 2 ] && ok "no terms file: exit 2" || bad "no terms file: exit $rc"
"$s" --mirror-dir "$t/x" --terms "$t/terms" > /dev/null 2>&1; rc=$?
[ "$rc" = 2 ] && ok "no action: exit 2" || bad "no action: exit $rc"
"$s" --mirror-dir "$t/work/inside" --prepare "$t/src" --terms "$t/terms" --repos tlania-distro > /dev/null 2>&1; rc=$?
[ "$rc" = 2 ] && ok "a mirror dir inside a repository is refused" || bad "mirror dir inside a repository: exit $rc"
"$s" --help | grep -q -- '--mirror-dir DIR' && ok "--help prints the usage" || bad "--help"
! grep -nE 'git( -C [^ ]+)? push|ls-remote' "$s" && ok "the script has no push and no remote access" || bad "the script pushes or reads a remote"

fr=$(command -v git-filter-repo || true)
[ -z "$fr" ] && [ -x "${REAL_HOME:-/nonexistent}/.local/bin/git-filter-repo" ] && fr=$REAL_HOME/.local/bin/git-filter-repo
if [ -z "$fr" ]; then
    echo "skip - git-filter-repo not installed: rewrite checks skipped"
    echo "tests: pass=$pass fail=$failed"; [ "$failed" = 0 ]; exit
fi
export GIT_FILTER_REPO=$fr

m=$t/w
out=$("$s" --mirror-dir "$m" --prepare "$t/src" --rewrite --verify --terms "$t/terms" --phone-id "$id1" --repos tlania-distro 2>&1); rc=$?
[ "$rc" = 0 ] && ok "prepare + rewrite + verify: exit 0" || bad "prepare + rewrite + verify: exit $rc: $out"
for v in "$phone1" "$phone2" jroe-personal exampleuni; do
    grep -qF "$v" <<< "$out" && bad "the output prints a term value" && break
done
grep -qF "$phone1" <<< "$out" || grep -qF jroe-personal <<< "$out" || grep -qF exampleuni <<< "$out" || ok "no term value in the output"
after=$(git -C "$t/src/tlania-distro" for-each-ref --format='%(objectname) %(refname)'; git -C "$t/src/tlania-distro" status --porcelain)
[ "$before" = "$after" ] && ok "the source clone is unchanged" || bad "the source clone changed"
n=$m/tlania-distro.git
[ -z "$(git -C "$n" config --get-regexp '^remote\.')" ] && ok "the rewritten mirror has no remote" || bad "the rewritten mirror has a remote"
[ "$(git -C "$n" for-each-ref --format='%(refname)' | tr '\n' ' ')" = "refs/heads/main refs/heads/side refs/tags/el10-final refs/tags/light " ] &&
    ok "official branches and tags only" || bad "refs: $(git -C "$n" for-each-ref --format='%(refname)' | tr '\n' ' ')"
ids=$(git -C "$n" log --all --format='%an <%ae>%n%cn <%ce>'; git -C "$n" for-each-ref --format='%(taggername) %(taggeremail)' refs/tags)
! grep -q exampleuni <<< "$ids" && grep -q 'Jane Roe <taniapbx@gmail.com>' <<< "$ids" &&
    ok "the institutional e-mail is mapped in author, committer and tagger" || bad "identities after: $ids"
up_after=$(git -C "$n" log --all --format='%an <%ae> %cn <%ce>' | grep -c 'Up Stream <up@issabel.org> Up Stream <up@issabel.org>')
[ "$up_before" = "$up_after" ] && [ "$up_after" = 2 ] && ok "upstream identities unchanged" || bad "upstream identities $up_before -> $up_after"
[ "$(git -C "$n" rev-list --count main)" = 4 ] && [ "$(git -C "$n" rev-list --count side)" = 3 ] &&
    ok "commit counts kept (the commit that becomes empty is not pruned)" || bad "commit counts changed"
tip=$(git -C "$n" show main~2:changelog)
grep -q -- '-- Jane Roe <taniapbx@gmail.com>' <<< "$tip" && ok "changelog trailer rewritten" || bad "changelog: $tip"
notes=$(git -C "$n" show side:notes.md)
[ "$notes" = "call <phone> or <phone>; see https://github.com/tlaniapbx/tools" ] && ok "phones (--phone-id and PHONE term) and login URL replaced" || bad "notes: $notes"
[ "$(git -C "$n" show main:CODEOWNERS)" = "* @tlaniapbx" ] && ok "CODEOWNERS login replaced" || bad "CODEOWNERS"
msg=$(git -C "$n" log --format=%B -1 main~2)
grep -q 'owner work by tlaniapbx' <<< "$msg" && grep -q 'Signed-off-by: Jane Roe <taniapbx@gmail.com>' <<< "$msg" &&
    ok "commit message replaced" || bad "message: $msg"
[ "$(git -C "$n" cat-file -t el10-final)" = tag ] && [ "$(git -C "$n" cat-file -t light)" = commit ] &&
    git -C "$n" cat-file -p el10-final | grep -q 'frozen by tlaniapbx' && ok "tag types kept, tag message replaced" || bad "tags"
grep -q '^BINARY P3 keyring.pgp' "$m/report/tlania-distro.verify" && ok "binary blob with a term is listed" || bad "binary leftover not listed"
[ -s "$m/maps/tlania-distro.commit-map" ] && ok "commit map written" || bad "no commit map"
grep -q '^PASS tlania-distro (a) audit: 0 findings with a P1/P3 value' <<< "$out" && ok "audit over tips and history: no P1/P3 value" || bad "audit line: $out"
[ "$(stat -c %a "$m")" = 700 ] && ok "mirror dir mode 0700" || bad "mirror dir mode $(stat -c %a "$m")"

# rechazos sobre el espejo reescrito
"$s" --mirror-dir "$m" --rewrite --terms "$t/terms" --repos tlania-distro > /dev/null 2>&1; rc=$?
[ "$rc" = 2 ] && ok "a second rewrite is refused" || bad "second rewrite: exit $rc"

# un cambio de árbol que no es un reemplazo hace fallar --verify
n2=$t/w2
"$s" --mirror-dir "$n2" --prepare "$t/src" --rewrite --terms "$t/terms" --phone-id "$id1" --repos tlania-distro > /dev/null 2>&1
g="git --git-dir=$n2/tlania-distro.git"
old=$($g rev-parse main) blob=$(echo "sneaked in" | $g hash-object -w --stdin)
tree=$( ($g ls-tree main | grep -v '	README$'; printf '100644 blob %s\tREADME\n' "$blob") | $g mktree)
fake=$(GIT_AUTHOR_NAME=x GIT_AUTHOR_EMAIL=x@example.com GIT_COMMITTER_NAME=x GIT_COMMITTER_EMAIL=x@example.com $g commit-tree "$tree" -p "$($g rev-parse main~1)" -m x)
$g update-ref refs/heads/main "$fake"; sed -i "s/ $old\$/ $fake/" "$n2/maps/tlania-distro.commit-map"
out2=$("$s" --mirror-dir "$n2" --verify --terms "$t/terms" --repos tlania-distro 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q '^FAIL (b) tree refs/heads/main' "$n2/report/tlania-distro.verify" &&
    ok "a changed blob outside the replacements fails (b)" || bad "tampered tree: exit $rc: $out2"
mkdir -m 0700 "$t/w3"; git clone -q --mirror "$m/tlania-distro.orig.git" "$t/w3/tlania-distro.orig.git"
git clone -q --mirror "$m/tlania-distro.orig.git" "$t/w3/tlania-distro.git"
err=$("$s" --mirror-dir "$t/w3" --rewrite --terms "$t/terms" --repos tlania-distro 2>&1 > /dev/null); rc=$?
[ "$rc" = 2 ] && grep -q 'has a remote configured' <<< "$err" && ok "a mirror with a remote is refused" || bad "mirror with a remote: exit $rc: $err"

echo "tests: pass=$pass fail=$failed"
[ "$failed" = 0 ]
