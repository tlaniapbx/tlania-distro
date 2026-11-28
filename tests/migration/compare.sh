#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# compare.sh: before/after comparison of the T18.5 rehearsal, one verdict per path-map item.
#
#   compare.sh [options] SRC_SNAPSHOT DST_SNAPSHOT
#     --map FILE          path-map.tsv (default: docs/migration/path-map.tsv of this repository)
#     --statements FILE   statements.tsv of the name migration (T18.4); default: the tlania-framework
#                         clone next to this repository. It gives the table renames
#                         (issabelpbx_* -> tlaniapbx_*) and the columns each statement writes.
#     --removed FILE      resource ids that tlania-import removed from menu.db/acl.db because their
#                         module is not installed on Tlania (one per line; rehearse.sh takes them
#                         from the "REMOVED" lines of the import report)
#     --exact             rollback check: both snapshots of the same host must be identical
#                         (every table, file, key and count), no rename, no subset rule
#
# Snapshots come from snapshot.sh (SRC: --side source; DST: --side target). Rules per handler:
#   copiar   compared (below); regenerar and informar: SKIP with the reason.
#   mariadb  every source table exists on the target (after the D7 rename), same row count
#            (live tables asteriskcdrdb.cdr, asteriskcdrdb.cel, asterisk.queue_log: target >=),
#            same COUNT:SUM(CRC32) of every column the statements do not write.
#   sqlite   integrity ok; same rows and column digests except the columns the statements
#            write; menu.db/menu and acl.db/acl_resource: every source id is on the target or
#            named in --removed; the permission tables follow them and are only reported.
#   astdb    the same keys with the same values (volatile families excepted, see ASTDB_VOLATILE).
#   files    every source file exists on the target with the same content, the owner of the
#            path map and the mode of the path map (tree "0DDD/0FFF": source mode masked by it;
#            single file "0NNN": exactly it); extra target files (package defaults) are allowed;
#            every count of the item (users, mailboxes, messages, IMAP login, voicemail per box,
#            line sets, ignoreip entries) is equal.
# Known limits (docs/migration/known-limits.md) are expected differences, never a FAIL, and only
# where the limit applies; each is printed as "  known L<n>: ..." and named in the verdict line:
#   L5  mail-cyrus-domain: content of a quota file (quota/...) when the source and target
#       families differ (another Cyrus version writes another quota format)
#   L7  mariadb tlaniapbx_settings (issabelpbx_settings on the source): column description
#       (install_amp writes the texts of the installed version)
#   L13 mariadb asterisk.ampusers: column password_sha1 (tlania-import sets admin to the AMI/ARI
#       secret of the target, /etc/tlania.conf amiadminpwd, as a GUI restore does)
#   L14 mariadb asterisk.module_xml: column time (when the module list was cached)
#   FX34 mariadb asterisk.admin: the row need_reload (snapshot.sh "@need_reload"): the import's
#       dialplan step applies the configuration and clears it (fixes.md FX-34); other admin rows
#       stay compared through the column sums, which leave that row out
# Output: detail lines ("  - " difference, "  note: " information) followed by one line
# "PASS|FAIL|SKIP <item>: ..." per item, and a closing "compare: ..." line.
# Exit: 0 no FAIL; 1 at least one FAIL; 2 usage error.
set -u
LC_ALL=C; export LC_ALL
here=$(cd "$(dirname "$0")/../.." && pwd)
map=${TLANIA_PATH_MAP:-$here/docs/migration/path-map.tsv}
stm=${TLANIA_STATEMENTS:-$(dirname "$here")/tlania-framework/additionals/usr/share/tlania/migration/statements.tsv}
removed="" exact=0
# menu ids / ACL resource names renamed by the D18 statements (statements.tsv Q2a, Q2d)
KEY_RENAMES='_issabelutils=_tlaniautils _issabelpanel=_tlaniapanel'
# astdb families that change while the PBX runs (registrations); not part of the migrated data
ASTDB_VOLATILE=${ASTDB_VOLATILE:-'^/(registrar|SIP/Registry|IAX/Registry)/'}

usage() { sed -n '2,31p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
while [ $# -gt 0 ]; do
    case $1 in
        --map) map=${2:-}; shift 2 || usage ;;
        --statements) stm=${2:-}; shift 2 || usage ;;
        --removed) removed=${2:-}; shift 2 || usage ;;
        --exact) exact=1; shift ;;
        -h|--help) usage ;;
        -*) echo "compare.sh: unknown option: $1" >&2; usage ;;
        *) break ;;
    esac
done
[ $# = 2 ] || usage
S=$1 D=$2
for d in "$S" "$D"; do
    [ -f "$d/meta.tsv" ] || { echo "compare.sh: not a snapshot (no meta.tsv): $d" >&2; exit 2; }
done
[ -r "$map" ] || { echo "compare.sh: path map not readable: $map" >&2; exit 2; }
if [ ! -r "$stm" ]; then
    echo "note: statements.tsv not found ($stm): no table renames or touched columns are known"
    stm=/dev/null
fi
[ -z "$removed" ] || [ -r "$removed" ] || { echo "compare.sh: --removed file not readable" >&2; exit 2; }

# ---------------------------------------------------------------- exact (rollback) ---------
if [ "$exact" = 1 ]; then
    fails=0 passes=0
    for f in mariadb sqlite keys astdb files counts; do
        # shellcheck disable=SC2015  # C must run when either test fails
        [ -f "$S/$f.tsv" ] && [ -f "$D/$f.tsv" ] || { echo "FAIL $f: missing in a snapshot"; fails=$((fails + 1)); continue; }
        out=$(awk -F'\t' -v cat="$f" '
            FNR == NR { a[$0] = 1; g = (cat == "astdb" ? "astdb" : $1); grp[g] = 1; next }
            { g = (cat == "astdb" ? "astdb" : $1); grp[g] = 1; if ($0 in a) delete a[$0]; else { bad[g]++; if (bad[g] <= 20) print "D\t" g "\t  - only after: " $0 } }
            END {
                for (l in a) { split(l, p, "\t"); g = (cat == "astdb" ? "astdb" : p[1]); bad[g]++; if (bad[g] <= 20) print "D\t" g "\t  - only before: " l }
                for (g in grp) print (g in bad ? "FAIL\t" g "\t" bad[g] : "PASS\t" g "\t0")
            }' "$S/$f.tsv" "$D/$f.tsv" | sort -t"$(printf '\t')" -k2,2 -k1,1)
        while IFS=$'\t' read -r k g rest; do
            case $k in
                D) printf '%s\n' "$rest" ;;
                PASS) echo "PASS $f $g: identical"; passes=$((passes + 1)) ;;
                FAIL) echo "FAIL $f $g: $rest difference(s)"; fails=$((fails + 1)) ;;
            esac
        done <<< "$out"
    done
    echo "compare --exact: $passes identical, $fails different"
    [ "$fails" = 0 ]; exit $?
fi

# ---------------------------------------------------------------- source vs target --------
# shellcheck disable=SC2016  # awk program
prog='
function oct(s,   i, n) { n = 0; for (i = 1; i <= length(s); i++) n = n * 8 + substr(s, i, 1); return n }
function band(a, b,   r, p) { r = 0; p = 1; while (a > 0 && b > 0) { if (a % 2 == 1 && b % 2 == 1) r += p; a = int(a / 2); b = int(b / 2); p *= 2 } return r }
function o4(n,   s) { s = ""; do { s = (n % 8) s; n = int(n / 8) } while (n > 0); while (length(s) < 4) s = "0" s; return s }
function diff(t) { nd++; if (nd <= 20) print "  - " t; else if (nd == 21) print "  - (more differences not shown)" }
function note(t) { print "  note: " t }
function known(lim, t) { print "  known " lim ": " t; if (!index(" " klist " ", " " lim " ")) klist = klist (klist == "" ? "" : " ") lim }
function verdict(id, ok_text,   k) {
    k = (klist == "" ? "" : " (known limits: " klist ")"); klist = ""
    if (nd > 0) { print "FAIL " id ": " nd " difference(s)" k; nf++ } else { print "PASS " id ": " ok_text k; np++ }
}
function skip(id, why) { print "SKIP " id ": " why; ns++ }
function inlist(x, list,   a, n, i) { n = split(list, a, ","); for (i = 1; i <= n; i++) if (a[i] == x) return 1; return 0 }

BEGIN { vol = ENVIRON["VOL"]; n = split(keyrenames, kr, " "); for (i = 1; i <= n; i++) { split(kr[i], p, "="); krename[p[1]] = p[2] } }
part == "map" && FNR > 1 { n_items++; item[n_items] = $1; mp_el7[$1] = $2; mp_el8[$1] = $3; mp_e10i[$1] = $4; mp_e10t[$1] = $5
    mp_deb[$1] = $6; mp_owner[$1] = $8; mp_mode[$1] = $9; mp_h[$1] = $10; next }
part == "st" { if ($0 ~ /^#/ || $1 == "id" || NF < 10) next
    if (index($4, ">")) { split($4, rn, ">"); if ($2 == "mariadb") rename[$3, rn[1]] = rn[2] }
    else if ($10 != "-") touches[$2, $3, $4] = touches[$2, $3, $4] "," $10
    next }
part == "rm" { if ($0 != "") rem[$0] = 1; next }
part == "smeta" { smeta[$1] = $2; next }
part == "dmeta" { dmeta[$1] = $2; next }
part == "sm" { if (!(($1, $2) in s_tab)) { s_tab[$1, $2] = 1; s_ntab[$1]++; s_tabn[$1, s_ntab[$1]] = $2 }
    if ($3 != "#rows") { s_ncol[$1, $2]++; s_col[$1, $2, s_ncol[$1, $2]] = $3 }
    s_m[$1, $2, $3] = $4; s_db[$1] = 1; next }
part == "dm" { d_tab[$1, $2] = 1; d_ntab[$1]++; d_m[$1, $2, $3] = $4; d_db[$1] = 1; next }
part == "ss" { if ($2 == "#") { s_sq[$1] = $4; next }
    if (!(($1, $2) in s_qt)) { s_qt[$1, $2] = 1; s_nqt[$1]++; s_qtn[$1, s_nqt[$1]] = $2 }
    if ($3 != "#rows") { s_nqc[$1, $2]++; s_qc[$1, $2, s_nqc[$1, $2]] = $3 }
    s_q[$1, $2, $3] = $4; next }
part == "ds" { if ($2 == "#") { d_sq[$1] = $4; next } d_qt[$1, $2] = 1; d_q[$1, $2, $3] = $4; next }
part == "sk" { s_nk[$1, $2]++; s_k[$1, $2, s_nk[$1, $2]] = $3; next }
part == "dk" { d_k[$1, $2, $3] = 1; next }
part == "sa" { if ($1 !~ vol) { s_na++; s_ak[s_na] = $1; s_a[$1] = $2 } next }
part == "da" { if ($1 !~ vol) { d_na++; d_ak[d_na] = $1; d_a[$1] = $2 } next }
part == "sf" { s_nf[$1]++; s_fr[$1, s_nf[$1]] = $2; s_ft[$1, $2] = $3; s_fm[$1, $2] = $4; s_fs[$1, $2] = $6; s_fh[$1, $2] = $7; next }
part == "df" { d_f[$1, $2] = 1; d_ft[$1, $2] = $3; d_fm[$1, $2] = $4; d_fo[$1, $2] = $5; d_fh[$1, $2] = $7; d_nf[$1]++; next }
part == "sc" { s_c[$1, $2] = $3; s_nc[$1]++; s_cm[$1, s_nc[$1]] = $2; next }
part == "dc" { d_c[$1, $2] = $3; next }

function cmp_mariadb(id, db,   i, j, t, tt, c, live, n, rows) {
    if (!(db in s_db)) { if (no_sm) skip(id, "no MariaDB data in the source snapshot"); else skip(id, "absent on the source"); return }
    if (!(db in d_db)) { diff("database " db " missing on the target"); verdict(id, ""); return }
    rows = 0
    for (i = 1; i <= s_ntab[db]; i++) {
        t = s_tabn[db, i]; tt = t
        if (((db, t) in rename) && !((db, t) in d_tab)) tt = rename[db, t]
        if (!((db, tt) in d_tab)) { diff("table " t " missing on the target"); continue }
        live = inlist(db "." t, "asteriskcdrdb.cdr,asteriskcdrdb.cel,asterisk.queue_log")
        rows += s_m[db, t, "#rows"]
        if (live) { if (d_m[db, tt, "#rows"] + 0 < s_m[db, t, "#rows"] + 0) diff("live table " t ": " d_m[db, tt, "#rows"] " rows < " s_m[db, t, "#rows"]); continue }
        if (d_m[db, tt, "#rows"] != s_m[db, t, "#rows"]) diff("table " tt ": rows " s_m[db, t, "#rows"] " -> " d_m[db, tt, "#rows"])
        for (j = 1; j <= s_ncol[db, t]; j++) {
            c = s_col[db, t, j]
            if (inlist(c, substr(touches["mariadb", db, tt], 2))) continue
            if (!((db, tt, c) in d_m)) diff("table " tt ": column " c " missing")
            else if (d_m[db, tt, c] != s_m[db, t, c]) {
                if (tt == "tlaniapbx_settings" && c == "description") known("L7", "table " tt ": column " c " changed (texts of the installed TlaniaPBX)")
                else if (db == "asterisk" && tt == "ampusers" && c == "password_sha1") known("L13", "table " tt ": column " c " changed (the import applies the AMI secret of the target to admin)")
                else if (db == "asterisk" && tt == "module_xml" && c == "time") known("L14", "table " tt ": column " c " changed (time of the module cache)")
                else if (db == "asterisk" && tt == "admin" && c == "@need_reload") known("FX34", "table " tt ": need_reload " s_m[db, t, c] " -> " d_m[db, tt, c] " (tlania-import runs retrieve_conf and clears it)")
                else diff("table " tt ": column " c " changed (" s_m[db, t, c] " -> " d_m[db, tt, c] ")")
            }
        }
        if (tt != t) note("table " t " renamed to " tt)
    }
    if (d_ntab[db] > s_ntab[db]) note((d_ntab[db] - s_ntab[db]) " more table(s) on the target (schema of the new modules)")
    verdict(id, s_ntab[db] " tables, " rows " rows")
}

function cmp_sqlite(id, f,   i, j, k, t, c, key, kc) {
    if (!(f in s_sq)) { skip(id, "absent on the source"); return }
    if (!(f in d_sq)) { diff(f " missing on the target"); verdict(id, ""); return }
    if (d_sq[f] != "ok") diff(f ": integrity_check " d_sq[f])
    for (i = 1; i <= s_nqt[f]; i++) {
        t = s_qtn[f, i]
        if (!((f, t) in d_qt)) { diff("table " t " missing on the target"); continue }
        key = (f == "menu.db" && t == "menu") || (f == "acl.db" && t == "acl_resource")
        if (key) {
            for (k = 1; k <= s_nk[f, t]; k++) {
                kc = s_k[f, t, k]
                if ((f, t, kc) in d_k) continue
                if ((kc in krename) && ((f, t, krename[kc]) in d_k)) { note(t " " kc " renamed to " krename[kc]); continue }
                if (kc in rem) note(t " " kc " removed by the import (module not installed)")
                else diff(t ": " kc " missing on the target (not reported as removed)")
            }
            note(t ": rows " s_q[f, t, "#rows"] " -> " d_q[f, t, "#rows"] " (merged by tlania-menumerge)")
            continue
        }
        if (f == "acl.db" && (t == "acl_group_permission" || t == "acl_user_permission")) {
            note(t ": rows " s_q[f, t, "#rows"] " -> " d_q[f, t, "#rows"] " (follow the merged resources)"); continue }
        if (d_q[f, t, "#rows"] != s_q[f, t, "#rows"]) diff("table " t ": rows " s_q[f, t, "#rows"] " -> " d_q[f, t, "#rows"])
        for (j = 1; j <= s_nqc[f, t]; j++) {
            c = s_qc[f, t, j]
            if (inlist(c, substr(touches["sqlite", f, t], 2))) continue
            if (!((f, t, c) in d_q)) diff("table " t ": column " c " missing")
            else if (d_q[f, t, c] != s_q[f, t, c]) diff("table " t ": column " c " changed")
        }
    }
    verdict(id, s_nqt[f] " tables")
}

function cmp_astdb(id,   i, k, n) {
    if (s_c["astdb", "#present"] != "yes") { skip(id, "absent on the source"); return }
    if (d_c["astdb", "#present"] != "yes") { diff("astdb.sqlite3 missing on the target"); verdict(id, ""); return }
    for (i = 1; i <= s_na; i++) { k = s_ak[i]; if (!(k in d_a)) diff("key " k " missing"); else if (d_a[k] != s_a[k]) diff("key " k ": value changed") }
    for (i = 1; i <= d_na; i++) { k = d_ak[i]; if (!(k in s_a)) { n++; if (n <= 5) diff("key " k " only on the target") } }
    verdict(id, s_na " keys")
}

function cmp_files(id,   i, r, dr, m, dm, sm, exp_m, own, bytes, nocontent, keep, metric) {
    if (s_c[id, "#present"] != "yes") { skip(id, "absent on the source"); return }
    if (d_c[id, "#present"] != "yes") { diff("missing on the target (" mp_deb[id] ")"); verdict(id, ""); return }
    own = mp_owner[id]; m = mp_mode[id]
    nocontent = inlist(id, "mail-sasldb,postfix-relay-networks,postfix-remote-smtp,fail2ban-ignoreip")
    keep = (id == "asterisk-agi-bin")
    for (i = 1; i <= s_nf[id]; i++) {
        r = s_fr[id, i]; dr = r
        if (id == "asterisk-etc-custom" && r == "extensions_override_issabelpbx.conf") dr = "extensions_override_tlaniapbx.conf"
        if (!((id, dr) in d_f)) { diff("missing: " dr); continue }
        if (d_ft[id, dr] != s_ft[id, r]) { diff("type of " dr ": " s_ft[id, r] " -> " d_ft[id, dr]); continue }
        if (s_ft[id, r] == "f") {
            bytes += s_fs[id, r]
            if (!nocontent && d_fh[id, dr] != s_fh[id, r]) {
                if (keep) note("kept the target copy of " dr)
                else if (id == "mail-cyrus-domain" && dr ~ /(^|\/)quota\// && smeta["family"] != dmeta["family"])
                    known("L5", "content differs: " dr " (quota format of the Cyrus version of " dmeta["family"] ")")
                else diff("content differs: " dr)
            }
        }
        if (own != "-" && d_fo[id, dr] != own) diff("owner of " dr ": " d_fo[id, dr] " (expected " own ")")
        if (m != "-") {
            sm = oct(s_fm[id, r]); dm = oct(d_fm[id, dr])
            if (index(m, "/")) exp_m = band(sm, oct(s_ft[id, r] == "d" ? substr(m, 1, 4) : substr(m, 6, 4)))
            else exp_m = oct(m)
            if (dm != exp_m) diff("mode of " dr ": " o4(dm) " (expected " o4(exp_m) ")")
        }
    }
    for (i = 1; i <= s_nc[id]; i++) {
        metric = s_cm[id, i]
        if (metric == "#present") continue
        if (metric == "#special") { note(s_c[id, metric] " special file(s) (links, devices) on the source are not migrated"); continue }
        if (!((id, metric) in d_c)) diff(metric ": missing on the target (source " s_c[id, metric] ")")
        else if (d_c[id, metric] != s_c[id, metric]) diff(metric ": " s_c[id, metric] " -> " d_c[id, metric])
    }
    if (d_nf[id] > s_nf[id]) note((d_nf[id] - s_nf[id]) " more entries on the target (package files)")
    verdict(id, s_nf[id] + 0 " entries, " bytes + 0 " bytes" (s_nc[id] > 1 ? ", counts equal" : ""))
}

END {
    if (!(smeta["side"] == "source")) print "note: the first snapshot was not taken with --side source"
    for (i = 1; i <= n_items; i++) {
        id = item[i]; nd = 0
        fam = smeta["family"]
        sp = (fam == "el7" ? mp_el7[id] : fam == "el8" ? mp_el8[id] : fam == "el10-issabel" ? mp_e10i[id] : mp_e10t[id])
        if (mp_h[id] == "regenerar") { skip(id, "regenerar (produced by the new system, not compared)"); continue }
        if (mp_h[id] == "informar") { skip(id, "informar (reported, never installed)"); continue }
        if (sp == "?" || sp == "-") { skip(id, "no source path for " fam); continue }
        if (sp ~ /^mariadb:/) cmp_mariadb(id, substr(sp, 9))
        else if (id == "astdb") cmp_astdb(id)
        else if (id ~ /^sqlite-/) { f = sp; sub(/.*\//, "", f); cmp_sqlite(id, f) }
        else cmp_files(id)
    }
    print "compare: " np + 0 " passed, " nf + 0 " failed, " ns + 0 " skipped"
    exit (nf > 0 ? 1 : 0)
}'
no_sm=0
[ -s "$S/mariadb.tsv" ] || no_sm=1
# regular expressions go through the environment: awk -v would process their backslashes
VOL=$ASTDB_VOLATILE awk -F'\t' -v no_sm="$no_sm" -v keyrenames="$KEY_RENAMES" "$prog" \
    part=map "$map" part=st "$stm" part=rm "${removed:-/dev/null}" part=smeta "$S/meta.tsv" part=dmeta "$D/meta.tsv" \
    part=sm "$S/mariadb.tsv" part=dm "$D/mariadb.tsv" part=ss "$S/sqlite.tsv" part=ds "$D/sqlite.tsv" \
    part=sk "$S/keys.tsv" part=dk "$D/keys.tsv" part=sa "$S/astdb.tsv" part=da "$D/astdb.tsv" \
    part=sf "$S/files.tsv" part=df "$D/files.tsv" part=sc "$S/counts.tsv" part=dc "$D/counts.tsv"
