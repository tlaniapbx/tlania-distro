#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2034  # check strings are eval'd: the variables they name are used there
# rehearse_test.sh: autoprueba sin conexión de los controladores del ensayo (rehearse.sh, load_source.sh,
# t06_to_export.sh) en modo --dry-run contra un destino falso, y del sustituto de tlania-import.
# Sin red: ssh, sshpass y scp son sustitutos que registran toda llamada, y ninguna debe ocurrir.
set -u
LC_ALL=C; export LC_ALL
H=$(cd "$(dirname "$0")" && pwd)
W=$(mktemp -d) || exit 2
trap 'rm -rf "$W"' EXIT
fail=0
check() { if eval "$2"; then echo "PASS: $1"; else echo "FAIL: $1"; fail=1; fi; }

mkdir -p "$W/bin"
for t in ssh sshpass scp; do printf '#!/bin/sh\necho "%s $*" >> "%s/net.log"\nexit 99\n' "$t" "$W" > "$W/bin/$t"; done
chmod +x "$W/bin"/*
printf 'Synthetic-Pass-7\n' > "$W/pw"; chmod 600 "$W/pw"
: > "$W/fake-export"; : > "$W/fake-export-test"
# un entorno limpio: solo lo que lee el arnés
E=(env -i PATH="$W/bin:$PATH" HOME="$W" TMPDIR="$W" VM=target.invalid VMUSER=tester SSHPASS_FILE="$W/pw"
   SRC=source.invalid SRCUSER=tester TLANIA_EXPORT_BIN="$W/fake-export" TLANIA_EXPORT_TEST="$W/fake-export-test")

echo "# rehearse.sh --dry-run"
o=$("${E[@]}" bash "$H/rehearse.sh" --dry-run --out "$W/out" 2>&1); r=$?
check "dry run of every default stage exits 0 (rc=$r)" "[ $r = 0 ] && printf '%s\n' \"\$o\" | tail -n1 | grep -q '^rehearse: done'" || printf '%s\n' "$o" | tail -5
for s in check tools unchanged-before snap-src export unchanged-after fetch push snap-pre import-dry import snap-dst compare probe battery assert report; do
    check "stage $s announced" "printf '%s\n' \"\$o\" | grep -qx '== $s'"
done
check "no network call, nothing written to the result directory" "[ ! -e '$W/net.log' ] && [ ! -e '$W/out' ]"
check "the password never appears in the output" "! printf '%s\n' \"\$o\" | grep -q Synthetic-Pass-7"
check "tlania-export runs on the source, dry run first, output in the working directory" "printf '%s\n' \"\$o\" | grep -q '^DRY \[source as root\] tlania-export.*--output /var/tmp/tlania-rehearsal/export --dry-run.*--output /var/tmp/tlania-rehearsal/export'"
check "source_unchanged before and after the export, working directory excluded" "[ \"\$(printf '%s\n' \"\$o\" | grep -c 'source_unchanged.sh snapshot .*--exclude /var/tmp/tlania-rehearsal')\" = 2 ]"
check "the installed tlania-import runs on the target (dry run and import)" "printf '%s\n' \"\$o\" | grep -q '^DRY \[target as root\] tlania-import --dry-run: /usr/bin/tlania-import --dry-run' && printf '%s\n' \"\$o\" | grep -q '^DRY \[target as root\] tlania-import: /usr/bin/tlania-import '"
check "battery 05:ivr runs stage 05 limited to T05=ivr, not a stage 11 filter" "printf '%s\n' \"\$o\" | grep -qx 'DRY \[local\] battery stage 05 T05=ivr on the target -> battery.tsv 05:ivr'"
check "the export is validated with tlania_export_test.sh --validate" "printf '%s\n' \"\$o\" | grep -q 'fake-export-test --validate .*/out/export .*path-map.tsv'"
check "compare.sh and assert_import.sh run locally" "printf '%s\n' \"\$o\" | grep -q 'compare.sh.* --removed .*snap-src.*snap-dst' && printf '%s\n' \"\$o\" | grep -q 'assert_import.sh.*expected.env'"
check "snapshots: source plain, target with --system" "printf '%s\n' \"\$o\" | grep -q 'snapshot.sh --side source' && printf '%s\n' \"\$o\" | grep -q 'snapshot.sh --side target --system'"
check "the local copy of the export is deleted after the push" "printf '%s\n' \"\$o\" | grep -q 'delete the local copy of the export'"

o=$("${E[@]}" TLANIA_IMPORT_BIN="$H/stubs/tlania-import" bash "$H/rehearse.sh" --dry-run --out "$W/out" tools rollback 2>&1); r=$?
check "rollback stage: injected failure at sqlite, --rollback, exact comparison, second import (rc=$r)" "[ $r = 0 ] && printf '%s\n' \"\$o\" | grep -q 'TLANIA_IMPORT_FAIL_AT=sqlite /var/tmp/tlania-rehearsal/tlania-import' && printf '%s\n' \"\$o\" | grep -q 'tlania-import --rollback' && printf '%s\n' \"\$o\" | grep -q 'compare.sh.* --exact .*snap-pre.*snap-rollback'"
check "TLANIA_IMPORT_BIN is pushed and used instead of the installed tool" "printf '%s\n' \"\$o\" | grep -q 'stage tlania-import: cp .*stubs/tlania-import'"
printf 'GUI_ADMIN_PASSWORD=Synthetic-Gui-9\n' > "$W/rbs"; chmod 600 "$W/rbs"
o=$("${E[@]}" ROLLBACK_SECRETS="$W/rbs" bash "$H/rehearse.sh" --dry-run --out "$W/out" rollback 2>&1); r=$?
check "rollback stage: the fresh target's GUI login is probed after --rollback, before the second import (rc=$r)" "[ $r = 0 ] && [ \"\$(printf '%s\n' \"\$o\" | grep -o 'tlania-import --rollback:\|probe.sh GUI login after the rollback\|^DRY \[target as root\] tlania-import: ' | paste -sd,)\" = 'tlania-import --rollback:,probe.sh GUI login after the rollback,DRY [target as root] tlania-import: ' ] && printf '%s\n' \"\$o\" | grep -q 'gui-login-after-rollback' && ! printf '%s\n' \"\$o\" | grep -q Synthetic-Gui-9"
o=$("${E[@]}" ROLLBACK_TCMAINT=1 bash "$H/rehearse.sh" --dry-run --out "$W/out" rollback 2>&1); r=$?
check "ROLLBACK_TCMAINT=1: a tc-maint call file is queued after the injected failure, the spool and quarantine are listed after --rollback (rc=$r)" "[ $r = 0 ] && [ \"\$(printf '%s\n' \"\$o\" | grep -o 'TLANIA_IMPORT_FAIL_AT=sqlite\|schedtc.php 60 /var/spool/asterisk/outgoing\|tlania-import --rollback:\|rollback-outgoing-' | paste -sd,)\" = 'TLANIA_IMPORT_FAIL_AT=sqlite,schedtc.php 60 /var/spool/asterisk/outgoing,tlania-import --rollback:,rollback-outgoing-' ]"
o=$("${E[@]}" bash "$H/rehearse.sh" --dry-run --out "$W/out" rollback 2>&1); r=$?
check "rollback without ROLLBACK_TCMAINT queues no call file but still lists the spool (rc=$r)" "[ $r = 0 ] && ! printf '%s\n' \"\$o\" | grep -q schedtc.php && printf '%s\n' \"\$o\" | grep -q rollback-outgoing-"
o=$("${E[@]}" bash "$H/rehearse.sh" --dry-run --out "$W/out" snap-pre 2>&1); r=$?
check "snap-pre: the probe (GUI login writes acl.db) runs before the snapshot (rc=$r)" "[ $r = 0 ] && [ \"\$(printf '%s\n' \"\$o\" | grep -o 'probe.sh facts\|snapshot of the target (snap-pre)' | paste -sd,)\" = 'probe.sh facts,snapshot of the target (snap-pre)' ]"
o=$("${E[@]}" ROLLBACK_SECRETS="$W/missing" bash "$H/rehearse.sh" --dry-run --out "$W/out" rollback 2>&1); r=$?
check "unreadable ROLLBACK_SECRETS: exit 2" "[ $r = 2 ] && printf '%s\n' \"\$o\" | grep -q 'ROLLBACK_SECRETS not readable'"
o=$("${E[@]}" bash "$H/rehearse.sh" --dry-run --out "$W/out" battery 2>&1); r=$?
check "battery stage: R11 vm_pin.sh with the source PIN of 7902 runs before the battery stages (rc=$r)" "[ $r = 0 ] && printf '%s\n' \"\$o\" | grep -q 'voicemail PIN of mailbox 7902 (source)' && [ \"\$(printf '%s\n' \"\$o\" | grep -o 'vm_pin.sh 7902 /var/tmp/tlania-rehearsal/vm_pin/vmpin\|battery stage 02' | paste -sd,)\" = 'vm_pin.sh 7902 /var/tmp/tlania-rehearsal/vm_pin/vmpin,battery stage 02' ]"
check "battery stage: stage 11's test.env gets the source's admin password, the target's kept as test.env.pre-import" "printf '%s\n' \"\$o\" | grep -q 'cp -p /root/tlania-install/test.env /root/tlania-install/test.env.pre-import' && printf '%s\n' \"\$o\" | grep -q 'TLANIA_ADMIN_PASSWORD=//p. /root/tlania-install/credentials.txt) awk ./^TLANIA_ADMIN_PW=/'"
o=$("${E[@]}" VM_BOX='79;x' bash "$H/rehearse.sh" --dry-run --out "$W/out" battery 2>&1); r=$?
check "non-numeric VM_BOX: exit 2" "[ $r = 2 ] && printf '%s\n' \"\$o\" | grep -q 'VM_BOX must be a mailbox number'"
o=$("${E[@]}" EXPORT_PASSPHRASE_FILE="$W/pw" EXPORT_SKIP="mail-spool asterisk-monitor" bash "$H/rehearse.sh" --dry-run --out "$W/out" export import 2>&1); r=$?
check "encrypted export: --passphrase-file on both sides, --skip passed (rc=$r)" "[ $r = 0 ] && printf '%s\n' \"\$o\" | grep -q -- '--passphrase-file /var/tmp/tlania-rehearsal/pass/p --skip mail-spool --skip asterisk-monitor' && printf '%s\n' \"\$o\" | grep -q 'tlania-import --passphrase-file /var/tmp/tlania-rehearsal/pass/p /var/tmp/tlania-rehearsal/export/tlania-export-\*.tar.gpg'"

echo "# rehearse.sh refusals"
o=$(env -i PATH="$W/bin:$PATH" HOME="$W" bash "$H/rehearse.sh" --dry-run 2>&1); r=$?
check "no VM: exit 2 naming VM" "[ $r = 2 ] && printf '%s\n' \"\$o\" | grep -q 'set VM'"
o=$("${E[@]}" VMID=150 bash "$H/rehearse.sh" --dry-run 2>&1); r=$?
check "VMID outside the lab range: exit 2" "[ $r = 2 ] && printf '%s\n' \"\$o\" | grep -q 'outside the lab range 200-249'"
o=$("${E[@]}" SRC=target.invalid bash "$H/rehearse.sh" --dry-run 2>&1); r=$?
check "source and target the same host: exit 2" "[ $r = 2 ] && printf '%s\n' \"\$o\" | grep -q 'same host'"
o=$("${E[@]}" bash "$H/rehearse.sh" --dry-run nosuchstage 2>&1); r=$?
check "unknown stage: exit 2" "[ $r = 2 ]"
o=$("${E[@]}" SSHPASS_FILE="$W/missing" bash "$H/rehearse.sh" --dry-run 2>&1); r=$?
check "unreadable password file: exit 2" "[ $r = 2 ] && printf '%s\n' \"\$o\" | grep -q 'SSHPASS_FILE is not readable'"
check "still no network call" "[ ! -e '$W/net.log' ]"

echo "# load_source.sh --dry-run"
o=$("${E[@]}" bash "$H/load_source.sh" --dry-run --out "$W/load" 2>&1); r=$?
check "battery stages on the source, probe, expected.env (rc=$r)" "[ $r = 0 ] && printf '%s\n' \"\$o\" | grep -q 'battery stage 01 on the source' && printf '%s\n' \"\$o\" | grep -q 'probe.sh facts of the loaded source' && printf '%s\n' \"\$o\" | grep -q 'expected.env'"
o=$("${E[@]}" LOAD_STAGES="01 09" bash "$H/load_source.sh" --dry-run --out "$W/load" 2>&1); r=$?
check "the cleanup stage 09 is refused" "[ $r = 2 ] && printf '%s\n' \"\$o\" | grep -q 'cleanup'"
o=$("${E[@]}" SOURCE_TZ=America/Mexico_City bash "$H/load_source.sh" --dry-run --out "$W/load" 2>&1); r=$?
check "SOURCE_TZ: the source timezone is set and Asterisk restarted before the first stage (rc=$r)" "[ $r = 0 ] && printf '%s\n' \"\$o\" | head -1 | grep -q 'timedatectl set-timezone America/Mexico_City && systemctl try-restart asterisk'"
o=$("${E[@]}" SOURCE_TZ='UTC; reboot' bash "$H/load_source.sh" --dry-run --out "$W/load" 2>&1); r=$?
check "SOURCE_TZ that is not a zone name: refused, exit 2" "[ $r = 2 ] && printf '%s\n' \"\$o\" | grep -q 'invalid SOURCE_TZ'"
check "no network call" "[ ! -e '$W/net.log' ]"

echo "# timezone check (T18.5 FX-33: imported CDR rows keep the source's local time)"
o=$("${E[@]}" bash "$H/rehearse.sh" --dry-run --out "$W/out" check 2>&1); r=$?
check "check stage reads the timezone of both hosts (rc=$r)" "[ $r = 0 ] && printf '%s\n' \"\$o\" | grep -q 'source as root\] timezone of the source: tz=\$(readlink -f /etc/localtime' && ! printf '%s\n' \"\$o\" | grep -q 'timezone of the .*timedatectl' && printf '%s\n' \"\$o\" | grep -q 'target as root\] timezone of the target'"
# shellcheck source=/dev/null  # lib.sh is checked on its own; following it mixes its local array o with this o
(. "$H/lib.sh"; mig_tz_check UTC UTC > /dev/null); r1=$?
# shellcheck source=/dev/null  # lib.sh is checked on its own; following it mixes its local array o with this o
o=$(. "$H/lib.sh"; mig_tz_check UTC America/Mexico_City); r2=$?
# shellcheck source=/dev/null  # lib.sh is checked on its own; following it mixes its local array o with this o
(. "$H/lib.sh"; mig_tz_check '' UTC > /dev/null); r3=$?
check "mig_tz_check: equal zones pass, different or unknown zones fail naming SOURCE_TZ" "[ $r1 = 0 ] && [ $r2 = 1 ] && [ $r3 = 1 ] && printf '%s\n' \"\$o\" | grep -q 'SOURCE_TZ=America/Mexico_City'"

echo "# t06_to_export.sh --dry-run"
mkdir -p "$W/t06"; for f in mysqldump-all.sql.gz sqlite-db.tgz etc-asterisk.tgz SHA256SUMS; do : > "$W/t06/$f"; done
if PATH=$PATH:/usr/sbin:/usr/libexec command -v mariadbd > /dev/null && command -v mariadb-install-db mariadb mariadb-dump sqlite3 > /dev/null 2>&1; then
    o=$(TLANIA_EXPORT_BIN="$W/fake-x" bash "$H/t06_to_export.sh" --t06 "$W/t06" --output "$W/exp" 2>&1); r=$?
    check "no tlania-export: refused (rc=$r)" "[ $r = 1 ]"
    printf '#!/bin/sh\n' > "$W/fake-x"; chmod +x "$W/fake-x"
    o=$(TLANIA_EXPORT_BIN="$W/fake-x" bash "$H/t06_to_export.sh" --t06 "$W/t06" --output "$W/exp" --dry-run 2>&1); r=$?
    check "dry run lists the steps and touches nothing (rc=$r)" "[ $r = 0 ] && printf '%s\n' \"\$o\" | grep -q 'without the mysql, sys' && [ ! -e '$W/exp' ]"
else
    echo "SKIP: t06_to_export.sh dry run (no local mariadbd/mariadb-install-db)"
fi
o=$(bash "$H/t06_to_export.sh" --t06 "$W/t06" --output "$H/../../t06-out" --dry-run 2>&1); r=$?
check "an output inside the repository is refused" "[ $r = 1 ] && printf '%s\n' \"\$o\" | grep -q 'inside the repository'"

echo "# stubs/tlania-import (interface of T18.3)"
X=$W/export; mkdir -p "$X"
printf '{\n  "format": 1,\n  "mariadb": {"databases": [{"item": "mariadb-asterisk"}]},\n  "astdb": {"item": "astdb"}\n}\n' > "$X/manifest.json"
(cd "$X" && sha256sum manifest.json > SHA256SUMS)
I="$H/stubs/tlania-import"
o=$(bash "$I" --dry-run "$X"); r=$?
check "stub --dry-run: rc 0, ITEM lines, report lines for network and cron" "[ $r = 0 ] && printf '%s\n' \"\$o\" | grep -q '^ITEM	mariadb-asterisk	' && printf '%s\n' \"\$o\" | grep -q '^ITEM	network-identity	report'"
o=$(TLANIA_IMPORT_FAIL_AT=sqlite bash "$I" "$X"); r=$?
check "stub with TLANIA_IMPORT_FAIL_AT=sqlite: rc 1, step sqlite failed" "[ $r = 1 ] && printf '%s\n' \"\$o\" | grep -q '^STEP	sqlite	failed'"
bash "$I" --rollback > /dev/null; r1=$?; bash "$I" --status > /dev/null; r2=$?
check "stub --rollback and --status: rc 0" "[ $r1 = 0 ] && [ $r2 = 0 ]"
echo tampered >> "$X/manifest.json"; bash "$I" "$X" > /dev/null 2>&1; r=$?
check "stub refuses a manifest that does not match SHA256SUMS (rc=$r)" "[ $r = 1 ]"
bash "$I" > /dev/null 2>&1; r=$?
check "stub without an export: usage, rc 2" "[ $r = 2 ]"
[ "$fail" = 0 ] && echo "rehearse_test: all passed" || echo "rehearse_test: FAILED"
exit $fail
