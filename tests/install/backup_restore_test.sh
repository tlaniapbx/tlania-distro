#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad always return 0
# backup_restore_test.sh: the GUI backup -> restore harness of T19.7 (lab/backup-restore.sh,
# lab/lib/backup-restore.sh, lab/lib/backup-restore-guest.sh) with stand-ins, without a guest.
#   bash tests/install/backup_restore_test.sh
# 1. backup-restore.sh prints its usage with --help and refuses (exit 2, before any SSH) a missing
#    run directory, the same directory twice, an unknown --phase and a --battery stage that is
#    not a battery stage number;
# 2. helpers: br_guest_port reads the SSH port from the running QEMU's hostfwd (a process whose
#    argv carries it) and fails without qemu.pid; br_restore_missing names the gui_restore_target
#    ids that are not PASS and ignores A2 and R7; br_fx107 accepts a stage 11 failing only on
#    "recordings:"/"music:" lines and refuses another failed stage or another FAIL line;
# 3. guest script, source mode, with stand-in curl (the GUI), mariadb, sendmail, mailq, IMAP and
#    sasldblistusers2: the domain and account are created through the GUI requests, 2 messages
#    delivered, facts printed (extensions, devices, ringgroups, settings, sasl_users, inbox=2, 2 subjects)
#    and the backup request (em_mailbox among the components) leaves backup_file and its sha256;
#    an existing account is not created again;
# 4. guest script, target mode: the source's facts and the target's admin login PASS (RESUMEN
#    FAIL=0, exit 0); a different extensions count, a missing SASL user, a refused IMAP login, a
#    missing message and a refused admin login each FAIL naming what differs (exit 1);
# 5. backup-restore.sh --phase backup end to end with a stand-in ssh that runs the guest side
#    locally: the port comes from the stand-in QEMU process, facts.txt, the tar (same sha256 as
#    the guest's), the battery secrets and "BACKUP-RESTORE: PASS"; --phase restore against a
#    target with extensions is refused as not fresh ("fresh: FAIL", exit 1) and without a backup
#    exits 1 naming --phase backup.
# Needs bash, sqlite3, python3. No root, no network, no QEMU.
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
t=$(mktemp -d); bgpid=""
trap '[ -z "$bgpid" ] || kill "$bgpid" 2>/dev/null; rm -rf "$t"' EXIT
# shellcheck source=lab/lib/backup-restore.sh
. "$d/lab/lib/backup-restore.sh"
G=$d/lab/lib/backup-restore-guest.sh

# 1. usage and refusals
if out=$(bash "$d/lab/backup-restore.sh" --help 2>&1) && grep -q 'BACKUP-RESTORE: PASS' <<< "$out"; then ok "--help"; else bad "--help"; fi
mkrun() { mkdir -m 700 "$1" "$1/media"; for f in id_ed25519 root.pw admin.pw; do printf 'x' > "$1/$f"; done
          printf 'TLANIA_ADMIN_PASSWORD=x\nTLANIA_MARIADB_PASSWORD=y\n' > "$1/media/firstboot.answers"; }
mkrun "$t/src"; mkrun "$t/dst"
mkdir "$t/nossh"; printf '#!/bin/sh\necho called >> %s/ssh-called\nexit 1\n' "$t" > "$t/nossh/ssh"; chmod +x "$t/nossh/ssh"
refuse() { # LABEL PATTERN args...
    local l=$1 pat=$2 out rc; shift 2
    out=$(PATH="$t/nossh:$PATH" bash "$d/lab/backup-restore.sh" "$@" 2>&1); rc=$?
    if [ "$rc" = 2 ] && grep -q -- "$pat" <<< "$out" && [ ! -e "$t/ssh-called" ]; then ok "$l"
    else bad "$l (rc $rc: $out)"; fi
}
refuse "missing source run dir" "SRC_RUN_DIR" "$t/none" "$t/dst"
refuse "missing target run dir" "DST_RUN_DIR" "$t/src" "$t/none"
refuse "same directory twice" "two guests" "$t/src" "$t/src/"
refuse "unknown phase" "--phase" "$t/src" "$t/dst" --phase verify
refuse "battery stage that is not a number" "--battery" "$t/src" "$t/dst" --battery "11 rec"

# 2. helpers
python3 -c 'import time; time.sleep(60)' -nic 'user,hostfwd=tcp:127.0.0.1:22999-:22,hostfwd=tcp:127.0.0.1:22998-:443' &
bgpid=$!
mkdir -p "$t/q"; echo "$bgpid" > "$t/q/qemu.pid"
for _ in 1 2 3 4 5; do grep -q hostfwd "/proc/$bgpid/cmdline" 2>/dev/null && break; sleep 0.2; done
[ "$(br_guest_port "$t/q")" = 22999 ] && ok "br_guest_port: SSH hostfwd of the running QEMU" || bad "br_guest_port: '$(br_guest_port "$t/q")'"
br_guest_port "$t/dst" > /dev/null && bad "br_guest_port without qemu.pid succeeded" || ok "br_guest_port: no qemu.pid fails"
printf 'PASS\t%s\tx\n' upload restore A1 A3 A4 A5 R8 R16 > "$t/gr-ok"; printf 'FAIL\tA2\t242 rows\nFAIL\tR7\tlogin\n' >> "$t/gr-ok"
[ -z "$(br_restore_missing "$t/gr-ok")" ] && ok "br_restore_missing: A2 and R7 FAIL are informational" || bad "br_restore_missing: '$(br_restore_missing "$t/gr-ok")'"
grep -vE '	(A4|R16)	' "$t/gr-ok" > "$t/gr-bad"; printf 'FAIL\tR16\tunits\n' >> "$t/gr-bad"
[ "$(br_restore_missing "$t/gr-bad")" = "A4 R16" ] && ok "br_restore_missing names A4 R16" || bad "br_restore_missing: '$(br_restore_missing "$t/gr-bad")'"
L='== stages (exit code; 0 = passed, 3 = Tlania not installed):'
printf 'PASS: x\nFAILURE(not-authorized)\nFAIL: recordings: upload accepted (HTTP 302)\nFAIL: music: uploaded file in the category (HTTP 302)\n' > "$t/b-fx"
cp "$t/b-fx" "$t/b-other"; echo 'FAIL: mail: SMTP message read over IMAP 143/STARTTLS' >> "$t/b-other"
br_fx107 "$L 02=0 03=0 05=0 06=0 11=1 10=0" "$t/b-fx" && ok "br_fx107: stage 11 with only recordings/music FAILs (a client's FAILURE line is not a FAIL)" || bad "br_fx107 refused the FX-107 shape"
br_fx107 "$L 02=0 03=0 05=0 06=0 11=1 10=0" "$t/b-other" && bad "br_fx107 accepted a mail FAIL" || ok "br_fx107: another FAIL line is not FX-107"
br_fx107 "$L 02=1 03=0 05=0 06=0 11=1 10=0" "$t/b-fx" && bad "br_fx107 accepted a failed stage 02" || ok "br_fx107: another failed stage is not FX-107"
br_fx107 "$L 02=0 11=0 10=0" "$t/b-fx" && bad "br_fx107 accepted a passing stage 11" || ok "br_fx107: stage 11 passed is not FX-107"

# 3. guest script, source mode
st=$t/stubs R=$t/groot; mkdir -p "$st" "$R/var/www/db" "$R/var/www/backup" "$R/etc" "$t/spool"
sqlite3 "$R/var/www/db/email.db" 'create table domain(id integer primary key, domain_name text); create table accountuser(username text)'
printf 'mysqlrootpwd=dbpw\n' > "$R/etc/tlania.conf"
printf 'Mb0x-pw-T1a' > "$t/mpw"; printf 'admin-pw' > "$t/apw"
# GUI: the login form only before a login, the requests logged; the domain/account saves and the backup act
cat > "$st/curl" <<EOF
#!/bin/bash
o=/dev/null args="\$*"; while [ \$# -gt 0 ]; do case \$1 in -o) o=\$2; shift 2 ;; *) shift ;; esac; done
echo "\$args" >> $t/curl.log
: > "\$o"
case \$args in
  *input_pass@*) f=\$(sed -E 's/.*input_pass@([^ ]+).*/\1/' <<< "\$args"); rm -f $t/logged
                 case \$(cat "\$f") in wrong*) ;; *) touch $t/logged ;; esac ;;
  *email_domains*save=Save*domain_name=*) sqlite3 $R/var/www/db/email.db "insert into domain(domain_name) values ('t197br.invalid')" ;;
  *email_accounts*save=Save*) sqlite3 $R/var/www/db/email.db "insert into accountuser values ('t197br@t197br.invalid')"
                              echo "t197br@t197br.invalid" > $t/sasl
                              cp "\$(sed -E 's/.*password1@([^ ]+).*/\1/' <<< "\$args")" $t/acctpw ;;
  *submit_create*) echo "<input type='hidden' name='email_csrf' value='0123456789abcdef0123456789abcdef'>" > "\$o" ;;
  *option_url=backup*) echo 'Backup Complete!' > "\$o"; echo tarbytes > $R/var/www/backup/tlaniabackup-20261123.tar ;;
esac
[ -e $t/logged ] || [ "\$o" = /dev/null ] || echo '<input name="input_pass">' >> "\$o"
EOF
cat > "$st/mysql" <<EOF
#!/bin/bash
cat $t/counts/"\$(echo "\$2" | sed 's/.* from //')"
EOF
cat > "$st/sendmail" <<EOF
#!/bin/bash
sed -n 's/^Subject: //p' >> $t/spool/INBOX
EOF
printf '#!/bin/sh\necho "Mail queue is empty"\n' > "$st/mailq"
cat > "$st/imap" <<EOF
#!/bin/bash
[ "\$(cat "\$2")" = "\$(cat $t/acctpw)" ] || { echo "LOGIN-FAIL authentication failed"; exit 1; }
touch $t/spool/INBOX; echo "LOGIN-OK count=\$(wc -l < $t/spool/INBOX)"; sed 's/^/SUBJECT: /' $t/spool/INBOX
EOF
printf '#!/bin/sh\n[ -e %s/sasl ] && sed "s/$/: userPassword/" %s/sasl\n' "$t" "$t" > "$st/sasl"
chmod +x "$st"/*
mkdir "$t/counts"; echo 6 > "$t/counts/asterisk.users"; echo 6 > "$t/counts/asterisk.devices"; echo 241 > "$t/counts/asterisk.tlaniapbx_settings"; echo 2 > "$t/counts/asterisk.ringgroups"
export BR_CURL=$st/curl BR_MYSQL=$st/mysql BR_SENDMAIL=$st/sendmail BR_MAILQ=$st/mailq BR_IMAP=$st/imap \
       BR_SASLLIST=$st/sasl BR_ROOT=$R BR_WAIT=3
bash "$G" source "$t/apw" "$t/mpw" > "$t/source.txt" 2>&1; rc=$?
[ "$rc" = 0 ] && ok "source mode exit 0" || bad "source mode rc $rc: $(cat "$t/source.txt")"
for kv in extensions=6 devices=6 ringgroups=2 settings=241 "sasl_users=t197br@t197br.invalid" mail_account=t197br@t197br.invalid inbox=2 \
          backup_file=tlaniabackup-20261123.tar "backup_sha256=$(sha256sum "$R/var/www/backup/tlaniabackup-20261123.tar" | cut -d' ' -f1)"; do
    grep -qxF "$kv" "$t/source.txt" && ok "source fact $kv" || bad "source fact $kv missing ($(tr '\n' ' ' < "$t/source.txt"))"
done
[ "$(grep -c '^subject=T197-BR-' "$t/source.txt")" = 2 ] && ok "source facts: 2 subjects" || bad "source facts: subjects $(grep -c '^subject=' "$t/source.txt")"
grep -q 'email_domains.*save=Save.*domain_name=t197br.invalid.*email_csrf=0123456789abcdef' "$t/curl.log" && ok "domain created through the GUI with its email_csrf" || bad "no GUI domain request"
grep -q 'email_accounts.*save=Save.*password1@' "$t/curl.log" && ok "account created through the GUI, password from a file" || bad "no GUI account request"
grep -q 'option_url=backup.*em_db=on.*em_mailbox=on' "$t/curl.log" && ok "backup request includes em_db and em_mailbox" || bad "backup request: $(grep option_url "$t/curl.log")"
grep -q 'Mb0x-pw' "$t/curl.log" && bad "mail password on the curl command line" || ok "mail password never in argv"
: > "$t/curl.log"; rm -f "$R/var/www/backup/"*
bash "$G" source "$t/apw" "$t/mpw" > "$t/source2.txt" 2>&1; rc=$?
{ [ "$rc" = 0 ] && ! grep -q 'save=Save' "$t/curl.log" && grep -qx inbox=4 "$t/source2.txt"; } &&
    ok "second source run: existing account kept, 2 more messages" || bad "second source run rc $rc: $(tr '\n' ' ' < "$t/source2.txt")"
grep -E '^[a-z_]+=' "$t/source.txt" | grep -vE '^backup_' > "$t/facts"

# 4. guest script, target mode
bash "$G" target "$t/mpw" "$t/facts" "$t/apw" > "$t/target.txt" 2>&1; rc=$?
{ [ "$rc" = 0 ] && grep -q 'RESUMEN: PASS=9 FAIL=0' "$t/target.txt"; } && ok "target mode: source facts PASS" || bad "target mode rc $rc: $(cat "$t/target.txt")"
tfail() { # LABEL PATTERN
    local out rc; out=$(bash "$G" target "$t/mpw" "$t/facts" "$t/apw" 2>&1); rc=$?
    if [ "$rc" = 1 ] && grep -q -- "$2" <<< "$out"; then ok "$1"; else bad "$1 (rc $rc: $out)"; fi
}
echo 5 > "$t/counts/asterisk.users"; tfail "target: other extensions count FAILs" "FAIL: extensions: asterisk.users 5 rows, the source had 6"; echo 6 > "$t/counts/asterisk.users"
mv "$t/sasl" "$t/sasl.off"; tfail "target: missing SASL user FAILs" "FAIL: sasl: missing on the target: t197br@t197br.invalid"; mv "$t/sasl.off" "$t/sasl"
printf 'other' > "$t/mpw2"; out=$(bash "$G" target "$t/mpw2" "$t/facts" "$t/apw" 2>&1)
grep -q 'FAIL: imap: IMAPS login as t197br@t197br.invalid failed' <<< "$out" && ok "target: refused IMAP login FAILs" || bad "target: refused login: $out"
printf 'wrong-admin' > "$t/apw2"; out=$(bash "$G" target "$t/mpw" "$t/facts" "$t/apw2" 2>&1); rc=$?
{ [ "$rc" = 1 ] && grep -q "FAIL: admin: GUI login with the target's own password failed" <<< "$out"; } && ok "target: refused admin login FAILs" || bad "target: refused admin login rc $rc: $out"
head -n1 "$t/spool/INBOX" > "$t/spool/INBOX.x"; mv "$t/spool/INBOX.x" "$t/spool/INBOX"
tfail "target: missing message FAILs" "FAIL: spool: INBOX 1 messages, the source had 2"
unset BR_CURL BR_MYSQL BR_SENDMAIL BR_MAILQ BR_IMAP BR_SASLLIST BR_ROOT BR_WAIT

# 5. backup-restore.sh end to end with a stand-in ssh running the guest side here
rm -f "$t/spool/INBOX" "$t/sasl" "$t/logged" "$R/var/www/backup/"*; sqlite3 "$R/var/www/db/email.db" 'delete from domain; delete from accountuser'
mkdir -p "$t/gr/root/tlania-install/t45" "$t/sshbin"; echo '7903=secret' > "$t/gr/root/tlania-install/t45/secrets"
cp "$t/q/qemu.pid" "$t/src/qemu.pid"
cat > "$t/sshbin/ssh" <<EOF
#!/bin/bash
# stand-in ssh: drops the options, runs the remote command here with /root and /var/www under the test root
echo "\$*" >> $t/ssh-args.log
while [ \$# -gt 0 ]; do case \$1 in root@*) shift; break ;; *) shift ;; esac; done
echo "\$*" >> $t/ssh.log
cmd=\$(printf '%s ' "\$@" | sed -e "s#/root/#$t/gr/root/#g" -e "s#/var/www/#$R/var/www/#g")
export BR_CURL=$st/curl BR_MYSQL=$st/mysql BR_SENDMAIL=$st/sendmail BR_MAILQ=$st/mailq BR_IMAP=$st/imap \
       BR_SASLLIST=$st/sasl BR_ROOT=$R BR_WAIT=3 PATH=$st/path:\$PATH
eval "\$cmd"
EOF
mkdir -p "$st/path"; printf '#!/bin/sh\ncat %s/counts/asterisk.users\n' "$t" > "$st/path/mariadb"
chmod +x "$t/sshbin/ssh" "$st/path/mariadb"
out=$(PATH="$t/sshbin:$PATH" bash "$d/lab/backup-restore.sh" "$t/src" "$t/dst" --phase backup 2>&1); rc=$?
b=$t/src/backup-restore
{ [ "$rc" = 0 ] && grep -q 'BACKUP-RESTORE: PASS (phase backup)' <<< "$out"; } && ok "--phase backup: PASS" || bad "--phase backup rc $rc: $out"
grep -q -- '-p 22999 ' "$t/ssh-args.log" && ! grep -vq -- '-p 22999 ' "$t/ssh-args.log" && ok "--phase backup: SSH port from the running QEMU" || bad "ssh ports: $(sort -u "$t/ssh-args.log" | head -n3)"
{ grep -qx extensions=6 "$b/facts.txt" && grep -qx inbox=2 "$b/facts.txt" && ! grep -q '^backup_' "$b/facts.txt"; } &&
    ok "--phase backup: facts.txt" || bad "facts.txt: $(tr '\n' ' ' < "$b/facts.txt" 2>/dev/null)"
cmp -s "$b/tlaniabackup-20261123.tar" "$R/var/www/backup/tlaniabackup-20261123.tar" && ok "--phase backup: tar copied off the guest" || bad "tar not copied"
grep -qx '7903=secret' "$b/secrets" 2>/dev/null && ok "--phase backup: battery secrets copied" || bad "battery secrets not copied"
[ "$(stat -c %a "$b")" = 700 ] && [ "$(stat -c %a "$b/mail.pw")" = 600 ] && ok "--phase backup: 0700 directory, 0600 mail password" || bad "modes $(stat -c %a "$b" "$b/mail.pw")"
[ ! -e "$t/gr/root/t197br" ] && ok "--phase backup: guest copies of the passwords removed" || bad "guest /root/t197br left"
out=$(PATH="$t/sshbin:$PATH" bash "$d/lab/backup-restore.sh" "$t/src" "$t/dst" --phase restore --dst-port 22997 2>&1); rc=$?
{ [ "$rc" = 1 ] && grep -q 'fresh: FAIL' <<< "$out" && grep -q 'asterisk.users rows 6' <<< "$out"; } &&
    ok "--phase restore: a target with extensions is not fresh" || bad "not-fresh target rc $rc: $out"
rm -rf "$b"
out=$(PATH="$t/sshbin:$PATH" bash "$d/lab/backup-restore.sh" "$t/src" "$t/dst" --phase restore --dst-port 22997 2>&1); rc=$?
{ [ "$rc" = 1 ] && grep -q 'run --phase backup first' <<< "$out"; } && ok "--phase restore without a backup exits 1" || bad "no backup: rc $rc: $out"

echo "RESUMEN: PASS=$pass FAIL=$failed"
[ "$failed" = 0 ]
