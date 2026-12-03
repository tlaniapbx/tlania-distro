#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016,SC2086,SC1090,SC1091,SC2031  # ok/bad return 0; literal hook bodies; $REPOS splits; sourced libs in subshells
# switch_main_test.sh: lab/switch-main.sh contra repositorios bare locales desechables usados
# como el remoto `official`; sin red, no se toca ningún repositorio real.
#   bash tests/release/switch_main_test.sh
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
S=$d/lab/switch-main.sh
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
export GIT_CONFIG_GLOBAL=$W/gitconfig GIT_CONFIG_NOSYSTEM=1
git config --global user.name 'Switch Test'
git config --global user.email switch@example.invalid
git config --global init.defaultBranch debian13
git config --global advice.detachedHead false
REPOS="tlania-aa tlania-bb tlania-sounds-es-mx"
RC=tlania-0.1.0-alpha.3-rc1

# commit REPO MSG: un commit con un debian/changelog que nombra MSG como versión
commit() {
    printf 'tlania-x (%s) unstable; urgency=medium\n' "$2" > "$1/debian/changelog"
    git -C "$1" add -A && git -C "$1" commit -qm "$2"
}

# setup NAME: espacio de trabajo $W/NAME/ws/<repo> con remoto official = $W/NAME/remotes/<repo>.git;
# main está 1 commit detrás de debian13 (sin main en tlania-sounds-es-mx); el remoto rechaza
# los no fast-forward y registra cada ref recibida en $W/NAME/hooks.log. Variables de entorno:
# ORDER (orden de repositorios), NODENY=1 (sin receive.denyNonFastForwards), PRE=1 (main tiene un commit
# padre 0.9), EXTRA=1 (debian13 = main + 2 commits); $W/NAME/hook-<repo> lo carga con source el hook
# post-receive con $ref definido (sirve para mover refs bajo los pies del script)
setup() {
    local base=$W/$1 r b
    mkdir -p "$base/ws" "$base/remotes"
    printf '%s\n' "# test list" ${ORDER:-$REPOS} > "$base/components.list"
    for r in $REPOS; do
        b=$base/remotes/$r.git
        git init -q --bare "$b"
        [ "${NODENY:-0}" = 1 ] || git -C "$b" config receive.denyNonFastForwards true
        printf '#!/bin/sh\nwhile read o n ref; do echo "%s $ref" >> "%s"; [ -r "%s" ] && . "%s"; done; exit 0\n' \
            "$r" "$base/hooks.log" "$base/hook-$r" "$base/hook-$r" > "$b/hooks/post-receive"
        printf '#!/bin/sh\nwhile read o n ref; do [ "$ref" = refs/heads/main ] && [ -e "%s/fail-%s" ] && { echo "injected failure" >&2; exit 1; }; done; exit 0\n' \
            "$base" "$r" > "$b/hooks/pre-receive"
        chmod +x "$b/hooks/post-receive" "$b/hooks/pre-receive"
        git init -q "$base/ws/$r"
        mkdir -p "$base/ws/$r/debian"
        [ "${PRE:-0}" = 1 ] && commit "$base/ws/$r" 0.9
        commit "$base/ws/$r" 1.0
        git -C "$base/ws/$r" remote add official "$b"
        if [ "$r" != tlania-sounds-es-mx ]; then
            git -C "$base/ws/$r" branch main
            git -C "$base/ws/$r" push -q official main
        fi
        commit "$base/ws/$r" 1.1
        [ "${EXTRA:-0}" = 1 ] && commit "$base/ws/$r" 1.2
        git -C "$base/ws/$r" push -q official debian13
        git -C "$base/ws/$r" fetch -q official
    done
    : > "$base/hooks.log"
}
sw() { local n=$1; shift; "$S" --workspace "$W/$n/ws" --components "$W/$n/components.list" --out "$W/$n/rc.tsv" "$@"; }
rmain() { git -C "$W/$1/remotes/$2.git" rev-parse -q --verify refs/heads/main || true; }
rd13() { git -C "$W/$1/remotes/$2.git" rev-parse refs/heads/debian13; }
rtag() { git -C "$W/$1/remotes/$2.git" rev-parse -q --verify "refs/tags/$3^{commit}" || true; }
snap() { local r; for r in $REPOS; do git -C "$W/$1/remotes/$r.git" for-each-ref; git -C "$W/$1/ws/$r" for-each-ref; done; }

# --- --check y --plan en un espacio de trabajo limpio
setup a
out=$(sw a --check 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q 'no blocker' <<< "$out" && ok "--check passes on a fast-forwardable workspace" || bad "--check rc=$rc: $out"
grep -q '^tlania-sounds-es-mx .* create ' <<< "$out" && ok "--check: tlania-sounds-es-mx without main is 'create'" || bad "sounds state: $out"
before=$(snap a)
out=$(sw a --plan 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q "push --force-with-lease=refs/heads/main:$(rmain a tlania-aa) official $(rd13 a tlania-aa):refs/heads/main" <<< "$out" &&
    grep -q "push --force-with-lease=refs/heads/main: official $(rd13 a tlania-sounds-es-mx):refs/heads/main" <<< "$out" &&
    [ "$(grep -c -- '--force' <<< "$out")" = "$(grep -c -- 'push --force-with-lease=refs/heads/main:' <<< "$out")" ] &&
    grep -q 'tag -a main-before-debian13' <<< "$out" && ok "--plan prints the tag and push commands" || bad "--plan: $out"
[ "$(grep -n 'tag -a' <<< "$out" | head -1 | cut -d: -f1)" -lt "$(grep -n 'refs/heads/main' <<< "$out" | head -1 | cut -d: -f1)" ] &&
    ok "--plan: tags come before the first branch move" || bad "--plan order"
[ "$before" = "$(snap a)" ] && [ ! -s "$W/a/hooks.log" ] && [ ! -e "$W/a/rc.tsv" ] && ok "--plan changes nothing" || bad "--plan changed refs"

# --- compuertas de --apply
out=$(sw a --apply --confirm 'switch main to debian13 in 3 repositories' 2>&1); rc=$?
[ "$rc" = 2 ] && grep -q 'i-understand' <<< "$out" && ok "--apply without --i-understand refuses (2)" || bad "no-flag rc=$rc"
out=$(echo 'yes' | sw a --apply --i-understand 2>&1); rc=$?
[ "$rc" = 2 ] && grep -q 'confirmation text does not match' <<< "$out" && ok "--apply with a wrong typed confirmation refuses (2)" || bad "wrong confirm rc=$rc: $out"
out=$(sw a --apply --i-understand --confirm 'switch main to debian13' 2>&1); rc=$?
[ "$rc" = 2 ] && ok "--apply with a partial --confirm refuses (2)" || bad "partial confirm rc=$rc"
[ "$before" = "$(snap a)" ] && [ ! -s "$W/a/hooks.log" ] && ok "refused --apply changed nothing" || bad "refused apply changed refs"
out=$(sw a --apply --i-understand --no-ls-remote --confirm x 2>&1); rc=$?
[ "$rc" = 2 ] && ok "--apply refuses --no-ls-remote" || bad "apply no-ls-remote rc=$rc"

# --- camino feliz de --apply (escrito por stdin)
old_aa=$(rmain a tlania-aa)
out=$(echo 'switch main to debian13 in 3 repositories' | sw a --apply --i-understand 2>&1); rc=$?
[ "$rc" = 0 ] && ok "--apply succeeds" || bad "--apply rc=$rc: $out"
all=1; for r in $REPOS; do [ "$(rmain a "$r")" = "$(rd13 a "$r")" ] || all=0; done
[ "$all" = 1 ] && ok "fast-forward: official main = debian13 in every repository (sounds created)" || bad "mains not switched"
[ "$(rtag a tlania-aa main-before-debian13)" = "$old_aa" ] && ok "rollback tag at the old main" || bad "rollback tag"
[ -z "$(rtag a tlania-sounds-es-mx main-before-debian13)" ] && ok "no rollback tag where main was new" || bad "sounds tag"
git -C "$W/a/remotes/tlania-aa.git" cat-file -t main-before-debian13 | grep -qx tag && ok "rollback tag is annotated" || bad "tag type"
first_main=$(grep -n 'refs/heads/main' "$W/a/hooks.log" | head -1 | cut -d: -f1)
last_tag=$(grep -n 'refs/tags/' "$W/a/hooks.log" | tail -1 | cut -d: -f1)
[ -n "$first_main" ] && [ "$last_tag" -lt "$first_main" ] && ok "every tag was pushed before any main moved" || bad "push order: $(cat "$W/a/hooks.log")"
all=1; for r in $REPOS; do [ "$(git -C "$W/a/ws/$r" rev-parse main)" = "$(rd13 a "$r")" ] || all=0; done
[ "$all" = 1 ] && ok "local main follows in every repository" || bad "local main"
[ "$(git -C "$W/a/ws/tlania-aa" symbolic-ref HEAD)" = refs/heads/debian13 ] && ok "checked-out branch unchanged" || bad "HEAD changed"
rows=$(awk -F '\t' '!/^#/ && !(NR == 1 && $1 == "repo") && NF == 3 && $2 == "'$RC'" && $3 ~ /^[0-9a-f]{40}$/' "$W/a/rc.tsv" | wc -l)
[ "$(head -1 "$W/a/rc.tsv")" = "$(printf 'repo\ttag\tcommit')" ] && [ "$rows" = 3 ] && ok "rc commits file: header + 3 repo/tag/commit rows" || bad "rc.tsv: $(cat "$W/a/rc.tsv")"
grep -qx "$(printf '# version\ttlania-bb\t1.1')" "$W/a/rc.tsv" && ok "rc commits file: version from debian/changelog" || bad "version comment"
grep -qx "$(printf 'tlania-bb\t%s\t%s' "$RC" "$(rd13 a tlania-bb)")" "$W/a/rc.tsv" && ok "rc commits file: switched commit" || bad "rc commit"
out=$(sw a --check 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q '^tlania-aa .* switched ' <<< "$out" && ok "--check after the switch: switched, no blocker" || bad "post check: $out"

# --- --rc-tag
out=$(sw a --rc-tag --confirm "tag $RC in 3 repositories" 2>&1); rc=$?
[ "$rc" = 2 ] && [ -z "$(rtag a tlania-aa $RC)" ] && ok "--rc-tag without --i-understand refuses" || bad "rc-tag gate rc=$rc"
out=$(sw a --rc-tag --i-understand --confirm "tag $RC in 3 repositories" 2>&1); rc=$?
all=1; for r in $REPOS; do [ "$(rtag a "$r" $RC)" = "$(rd13 a "$r")" ] || all=0; done
[ "$rc" = 0 ] && [ "$all" = 1 ] && ok "--rc-tag: $RC at the switched commit everywhere" || bad "rc-tag rc=$rc: $out"
git -C "$W/a/remotes/tlania-bb.git" cat-file -t $RC | grep -qx tag && ok "rc tag is annotated" || bad "rc tag type"
out=$(sw a --rc-tag --i-understand --confirm "tag $RC in 3 repositories" 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q 'already on official (done)' <<< "$out" && ok "--rc-tag re-run is a no-op" || bad "rc-tag rerun rc=$rc"

# --- no fast-forward: bloqueado por --check, y el push mismo se rechaza
setup b
git -C "$W/b/ws/tlania-bb" checkout -q main
commit "$W/b/ws/tlania-bb" 9.9
git -C "$W/b/ws/tlania-bb" push -q official main
git -C "$W/b/ws/tlania-bb" checkout -q debian13
git -C "$W/b/ws/tlania-bb" reset -q --hard official/debian13
git -C "$W/b/ws/tlania-bb" branch -f main official/debian13~1
: > "$W/b/hooks.log"
out=$(sw b --check 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q '^tlania-bb .*non-fast-forward' <<< "$out" && ok "non-ff main: --check blocks (1)" || bad "non-ff check rc=$rc: $out"
nonff=$(rmain b tlania-bb)
out=$(sw b --apply --i-understand --confirm 'switch main to debian13 in 3 repositories' 2>&1); rc=$?
[ "$rc" = 1 ] && [ ! -s "$W/b/hooks.log" ] && ok "non-ff: --apply refuses before pushing anything" || bad "non-ff apply rc=$rc"
# shellcheck source=lab/switch-main.sh
out=$( (SM_WS=$W/b/ws; . "$S"; SM_WS=$W/b/ws; sm_push_main tlania-bb "$(rd13 b tlania-bb)" "$nonff") 2>&1); rc=$?
[ "$rc" != 0 ] && [ "$(rmain b tlania-bb)" = "$nonff" ] && ok "non-ff push of main refused, remote main unchanged" || bad "non-ff push rc=$rc: $out"

# --- un árbol sucio bloquea
setup c
echo change >> "$W/c/ws/tlania-aa/debian/changelog"
out=$(sw c --check 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q '^tlania-aa .*tracked changes' <<< "$out" && ok "dirty tree: --check blocks (1)" || bad "dirty check rc=$rc: $out"
out=$(sw c --apply --i-understand --confirm 'switch main to debian13 in 3 repositories' 2>&1); rc=$?
[ "$rc" = 1 ] && [ ! -s "$W/c/hooks.log" ] && ok "dirty tree: --apply pushes nothing" || bad "dirty apply rc=$rc"
touch "$W/c/ws/tlania-bb/untracked.txt"
git -C "$W/c/ws/tlania-aa" checkout -q -- debian/changelog
out=$(sw c --check 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q '^tlania-bb .*1 untracked' <<< "$out" && ok "untracked file: a note, not a blocker" || bad "untracked rc=$rc: $out"
out=$(cd "$W" && "$S" --check --no-ls-remote --workspace "$W/c/ws" --components "$W/c/components.list" 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q 'no-ls-remote' <<< "$out" && ok "--no-ls-remote reads the local remote-tracking refs" || bad "no-ls-remote rc=$rc: $out"

# --- falla a mitad de ejecución y reanudación
setup e
touch "$W/e/fail-tlania-bb"
out=$(sw e --apply --i-understand --confirm 'switch main to debian13 in 3 repositories' 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'stopped at tlania-bb' <<< "$out" && ok "mid-run failure stops at the failing repository" || bad "mid-run rc=$rc: $out"
[ -n "$(rtag e tlania-aa main-before-debian13)" ] && [ -n "$(rtag e tlania-bb main-before-debian13)" ] &&
    ok "mid-run failure: every rollback tag already pushed" || bad "tags missing after failure"
[ "$(rmain e tlania-aa)" = "$(rd13 e tlania-aa)" ] && [ "$(rmain e tlania-bb)" != "$(rd13 e tlania-bb)" ] &&
    [ -z "$(rmain e tlania-sounds-es-mx)" ] && ok "mid-run failure: aa switched, bb and the next repository untouched" || bad "state after failure"
[ ! -e "$W/e/rc.tsv" ] && ok "mid-run failure: no rc commits file" || bad "rc.tsv written after failure"
rm "$W/e/fail-tlania-bb"
out=$(sw e --apply --i-understand --confirm 'switch main to debian13 in 3 repositories' 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q 'tlania-aa: already switched' <<< "$out" &&
    ok "resume: done repositories are skipped, the run completes" || bad "resume rc=$rc: $out"
all=1; for r in $REPOS; do [ "$(rmain e "$r")" = "$(rd13 e "$r")" ] || all=0; done
[ "$all" = 1 ] && [ "$(grep -c refs/tags/main-before-debian13 "$W/e/hooks.log")" = 2 ] &&
    ok "resume: all switched, each rollback tag pushed once" || bad "resume state: $(cat "$W/e/hooks.log")"

# --- sonda 1: main avanza en el remoto justo después de subir su etiqueta de rollback
EXTRA=1 setup p1
echo '[ "$ref" = refs/tags/main-before-debian13 ] && git update-ref refs/heads/main "$(git rev-parse debian13~1)"' > "$W/p1/hook-tlania-aa"
out=$(sw p1 --apply --i-understand --confirm 'switch main to debian13 in 3 repositories' 2>&1); rc=$?
[ "$rc" = 1 ] && ! grep -q refs/heads/main "$W/p1/hooks.log" && grep -q 'tlania-aa: main moved' <<< "$out" &&
    ok "main moved after its rollback tag: --apply stops before any main push" || bad "probe 1 rc=$rc: $out"

# --- sonda 2: una etiqueta de rollback remota obsoleta (ancestro más antiguo de main)
PRE=1 setup p2
git -C "$W/p2/ws/tlania-aa" tag -a main-before-debian13 -m stale official/main~1
git -C "$W/p2/ws/tlania-aa" push -q official refs/tags/main-before-debian13
git -C "$W/p2/ws/tlania-aa" tag -d main-before-debian13 > /dev/null
out=$(sw p2 --check 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q '^tlania-aa .*BLOCKER: main-before-debian13' <<< "$out" && ok "stale remote rollback tag: --check blocks" || bad "probe 2 rc=$rc: $out"
# una etiqueta de rollback local que apunta a otro lugar también es un bloqueador
setup p2b
git -C "$W/p2b/ws/tlania-bb" tag main-before-debian13 official/debian13
out=$(sw p2b --check 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q '^tlania-bb .*local main-before-debian13' <<< "$out" && ok "local rollback tag elsewhere: --check blocks" || bad "probe 2b rc=$rc: $out"

# --- sonda 3: primero el repositorio con el nuevo main, falla en bb, reanudación: nunca una etiqueta de rollback en él
ORDER="tlania-sounds-es-mx tlania-aa tlania-bb" setup p3
touch "$W/p3/fail-tlania-bb"
sw p3 --apply --i-understand --confirm 'switch main to debian13 in 3 repositories' > /dev/null 2>&1
rm "$W/p3/fail-tlania-bb"
out=$(sw p3 --apply --i-understand --confirm 'switch main to debian13 in 3 repositories' 2>&1); rc=$?
[ "$rc" = 0 ] && [ -z "$(rtag p3 tlania-sounds-es-mx main-before-debian13)" ] && ok "resume: no rollback tag on the new-main repository" || bad "probe 3 rc=$rc: $out"

# --- sonda 4: debian13 avanza tras el push de main de aa; la reanudación nunca sube el main de aa dos veces
setup p4
git -C "$W/p4/ws/tlania-aa" checkout -q -b next official/debian13
commit "$W/p4/ws/tlania-aa" 1.5
git -C "$W/p4/ws/tlania-aa" push -q official next
git -C "$W/p4/ws/tlania-aa" checkout -q debian13
echo '[ "$ref" = refs/heads/main ] && git update-ref refs/heads/debian13 refs/heads/next' > "$W/p4/hook-tlania-aa"
: > "$W/p4/hooks.log"
out=$(sw p4 --apply --i-understand --confirm 'switch main to debian13 in 3 repositories' 2>&1); rc1=$?
rm "$W/p4/hook-tlania-aa"
git -C "$W/p4/ws/tlania-aa" fetch -q official
out=$(sw p4 --apply --i-understand --confirm 'switch main to debian13 in 3 repositories' 2>&1); rc=$?
n_aa=$(grep -c '^tlania-aa refs/heads/main' "$W/p4/hooks.log")
[ "$rc1" = 1 ] && [ "$rc" = 1 ] && [ "$n_aa" = 1 ] && grep -q '^tlania-aa .*BLOCKER' <<< "$out" &&
    ok "debian13 moved mid-run: explicit blocker, aa main pushed once" || bad "probe 4 rc1=$rc1 rc=$rc pushes=$n_aa: $out"

# --- sonda 5: un remoto sin receive.denyNonFastForwards aun así no recibe actualización no fast-forward
NODENY=1 setup p5
git -C "$W/p5/ws/tlania-bb" checkout -q -b side main
commit "$W/p5/ws/tlania-bb" 7.7
git -C "$W/p5/ws/tlania-bb" push -q official side:main
git -C "$W/p5/ws/tlania-bb" checkout -q debian13
nonff=$(rmain p5 tlania-bb)
out=$( (. "$S"; SM_WS=$W/p5/ws; sm_push_main tlania-bb "$(rd13 p5 tlania-bb)" "$nonff") 2>&1); rc=$?
[ "$rc" != 0 ] && [ "$(rmain p5 tlania-bb)" = "$nonff" ] && ok "no denyNonFastForwards: non-ff push still refused" || bad "probe 5 rc=$rc: $out"

# --- sonda 6: variantes de confirmación
setup p6
before=$(snap p6)
cf='switch main to debian13 in 3 repositories'
for v in 'switch main to debian13 in 4 repositories' 'switch main to debian13 in 2 repositories' \
    "$cf " 'Switch main to debian13 in 3 repositories'; do
    out=$(sw p6 --apply --i-understand --confirm "$v" 2>&1); rc=$?
    [ "$rc" = 2 ] || bad "confirm variant '$v' rc=$rc"
done
printf '%s\r\n' "$cf" > "$W/crlf"
out=$(sw p6 --apply --i-understand < "$W/crlf" 2>&1); rc=$?
[ "$rc" = 2 ] && [ "$before" = "$(snap p6)" ] && ok "confirmation variants (count +-1, trailing space, case, CRLF) refused, nothing changed" || bad "probe 6 crlf rc=$rc"

# --- sonda 7: el token nunca llega a argv ni a la salida
setup p7
mkdir -p "$W/bin"
for t in git cat; do
    real=$(command -v $t)
    printf '#!/bin/sh\necho "%s $*" >> "%s"\nexec "%s" "$@"\n' "$t" "$W/argv.log" "$real" > "$W/bin/$t"
    chmod +x "$W/bin/$t"
done
echo 'SEKRIT-TOKEN-0123' > "$W/tok"; chmod 600 "$W/tok"
out=$(PATH=$W/bin:$PATH sw p7 --check --token-file "$W/tok" 2>&1); rc=$?
fill=$( (PATH=$W/bin:$PATH; . "$S"; SM_WS=$W/p7/ws; TLANIA_SWITCH_TOKEN_FILE=$W/tok; export TLANIA_SWITCH_TOKEN_FILE
    printf 'protocol=https\nhost=github.com\n\n' | sm_net tlania-aa credential fill) 2>/dev/null)
[ "$rc" = 0 ] && ! grep -q SEKRIT <<< "$out" && ! grep -q SEKRIT "$W/argv.log" && grep -q "^cat $W/tok" "$W/argv.log" &&
    grep -qx 'password=SEKRIT-TOKEN-0123' <<< "$fill" && ok "token only through the helper: absent from argv and output" || bad "probe 7 rc=$rc"

# --- sonda 8: lab/lib/from-zero-stages.sh fz_read_rc lee el archivo de commits rc generado
n=$( (. "$d/lab/lib/from-zero-stages.sh" && fz_read_rc "$W/a/rc.tsv") 2>&1 | grep -c $'\t'"$RC"$'\t')
[ "$n" = 3 ] && ok "fz_read_rc reads the generated rc commits file (3 rows)" || bad "probe 8 rows=$n"

# --- compare-and-swap: el push de main de aa mueve el main de bb antes del push propio de bb
EXTRA=1 setup cas1
bbg=$W/cas1/remotes/tlania-bb.git
bbmain=$(rmain cas1 tlania-bb)
echo "[ \"\$ref\" = refs/heads/main ] && GIT_DIR=$bbg git update-ref refs/heads/main \"\$(GIT_DIR=$bbg git rev-parse debian13~1)\"" > "$W/cas1/hook-tlania-aa"
out=$(sw cas1 --apply --i-understand --confirm 'switch main to debian13 in 3 repositories' 2>&1); rc=$?
[ "$rc" = 1 ] && [ "$(rmain cas1 tlania-bb)" = "$(GIT_DIR=$bbg git rev-parse debian13~1)" ] && ! grep -q '^tlania-bb refs/heads/main' "$W/cas1/hooks.log" &&
    [ "$(rtag cas1 tlania-bb main-before-debian13)" = "$bbmain" ] && ok "bb main moved after the read-back: lease refuses, bb main untouched" || bad "cas1 rc=$rc: $out"
# --- el push de main de aa mueve, o elimina, la etiqueta de rollback de bb: rechazado antes del push de bb
for how in move delete; do
    setup "cas-$how"
    bbg=$W/cas-$how/remotes/tlania-bb.git
    if [ "$how" = move ]; then act="GIT_DIR=$bbg git update-ref refs/tags/main-before-debian13 \"\$(GIT_DIR=$bbg git rev-parse debian13)\""
    else act="GIT_DIR=$bbg git update-ref -d refs/tags/main-before-debian13"; fi
    echo "[ \"\$ref\" = refs/heads/main ] && $act" > "$W/cas-$how/hook-tlania-aa"
    bbmain=$(rmain "cas-$how" tlania-bb)
    out=$(sw "cas-$how" --apply --i-understand --confirm 'switch main to debian13 in 3 repositories' 2>&1); rc=$?
    [ "$rc" = 1 ] && [ "$(rmain "cas-$how" tlania-bb)" = "$bbmain" ] && ! grep -q '^tlania-bb refs/heads/main' "$W/cas-$how/hooks.log" &&
        grep -q 'tlania-bb: main-before-debian13' <<< "$out" && ok "bb rollback tag ${how}d after the read-back: refused before bb's push" || bad "cas-$how rc=$rc: $out"
done

# --- uso
out=$("$S" --bogus 2>&1); rc=$?
[ "$rc" = 2 ] && ok "unknown argument exits 2" || bad "bogus rc=$rc"
"$S" --help | grep -q -- '--rc-tag' && ok "--help documents --rc-tag" || bad "help"

echo "switch_main: pass=$pass fail=$failed"
[ "$failed" = 0 ]
