#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# T19.5 on a local QEMU guest (L163: QEMU substitutes the lab): the Phase 18 rehearsal repeated
# against a fresh install of the ISO, from the export T18.5 recorded. The source is never
# contacted again (the export, the source snapshot, expected.env, secrets.env and the R18 result
# are read from the T18.5 result directory), so the run proves the import on the new ISO only.
#
#   lab/qemu-migrate.sh --run-dir RUN --iso FILE --rehearsal DIR --export-digest SHA256
#                       [--imap-accounts FILE] [--firmware bios|uefi] [--cpu TYPE]
#                       [--ssh-port N] [--https-port N] [--source-tz ZONE] [--pages N]
#                       [--battery-ref REF]
#                       [--steps "identity install snapshot migrate battery t195-battery report"]
#                       [--dry-run]
#
# RUN (0700) receives guest/ (lab/iso-answers.sh run directory and the QEMU disk), mig/ (the
# rehearse.sh result directory: export copy, snapshots, import-dry.out, import.out, compare.txt,
# battery.tsv, assert.txt, summary.txt), post/ (qemu-iso-stages.sh run directory of the batteries
# after the import, with the source's admin password) and t195-summary.txt, one PASS/FAIL line
# per T19.5 assertion and "result GREEN|RED".
# Steps (default: all, in this order; a step reads what the earlier ones left in RUN):
#   identity  the T18.5 export (DIR/export) is intact and its identity, sha256 of its SHA256SUMS
#             after proving SHA256SUMS lists exactly its files and every one matches
#             (lab/lib/migrate.sh), equals --export-digest
#   install   lab/iso-answers.sh + lab/qemu-iso-install.sh --stages "checks battery" --battery setup
#             (the battery's build tools are installed before the snapshot)
#   snapshot  the guest is powered off, qcow2 internal snapshot "installed" (qemu-img snapshot -c;
#             uefi: the OVMF variables copied to ovmf-vars.installed.fd), booted again with a
#             user-mode NIC (SSH and HTTPS on 127.0.0.1 only)
#   revert    (explicit only) power off, qemu-img snapshot -a installed, boot: a new attempt from
#             the fresh install without installing again
#   migrate   copy of the T18.5 files into mig/, identity of the copy, same timezone as the
#             source (--source-tz, default America/Mexico_City: CDR calldate is local time),
#             harness tools pushed to the target, then tests/migration/rehearse.sh
#             push snap-pre import-dry import snap-dst compare probe (target-only stages: the
#             source variables name a host that is never contacted)
#   battery   tests/migration/guitest_guard.sh (no GUITEST name of the batteries belongs to
#             imported data; the batteries do not start otherwise), the R9-R16 battery of
#             rehearse.sh with the source's extension secrets and voicemail PIN read from the
#             export (vm_pin, 02, 03, 05:ivr, mail, portknock, 11 -> mig/battery.tsv),
#             rehearse.sh assert report (R1-R18)
#   t195-battery  every SIPp the battery left running is stopped (sipp_stop_all of stage 09: the
#             UAS of stages 05/11 keep their ports for 1200 s and stage 02 then fails with
#             rc 254), then the T19.5 battery: pages (--pages, default 84, FAIL=0) and
#             real-server stages 02 03 05 06 11 10 (lab/qemu-iso-stages.sh) after stage 00, whose
#             start mark is the window of stage 10 (AppArmor denials, failed units); rerunnable
#   report    RUN/t195-summary.txt
# Never touches another guest; the only QEMU process it starts or stops is RUN/guest/qemu.pid.
# Environment passed through: TLANIA_DISTRO_REPO, TLANIAPBX_REPO, TLANIA_SECURITY_REPO (sources
# of the batteries, from git refs), OVMF_DIR/OVMF_CODE (uefi), TLANIA_EXPORT_TEST (manifest
# validation of rehearse.sh), DOCKER (iso-answers.sh).
# Exit 0 only when every step ran and result is GREEN; 1 otherwise; 2 usage.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
distro=$(dirname "$here")
mig=$distro/tests/migration
# shellcheck source=lab/lib/migrate.sh
. "$here/lib/migrate.sh"
usage() { sed -n '2,/^set -uo/p' "$0" | sed '$d; s/^# \{0,1\}//'; }
[ $# -ge 1 ] || { usage >&2; exit 2; }
run="" iso="" reh="" digest="" imap="" fw=bios cpu=host sport=22951 hport=22952 tz=America/Mexico_City
pages=84 bref=debian13 steps="identity install snapshot migrate battery t195-battery report" dry=0
while [ $# -gt 0 ]; do
    case $1 in
        -h|--help) usage; exit 0 ;;
        --run-dir) run=${2:-}; shift 2 ;;
        --iso) iso=${2:-}; shift 2 ;;
        --rehearsal) reh=${2:-}; shift 2 ;;
        --export-digest) digest=${2:-}; shift 2 ;;
        --imap-accounts) imap=${2:-}; shift 2 ;;
        --firmware) fw=${2:-}; shift 2 ;;
        --cpu) cpu=${2:-}; shift 2 ;;
        --ssh-port) sport=${2:-}; shift 2 ;;
        --https-port) hport=${2:-}; shift 2 ;;
        --source-tz) tz=${2:-}; shift 2 ;;
        --pages) pages=${2:-}; shift 2 ;;
        --battery-ref) bref=${2:-}; shift 2 ;;
        --steps) steps=${2:-}; shift 2 ;;
        --dry-run) dry=1; shift ;;
        *) echo "qemu-migrate: unknown option: $1" >&2; exit 2 ;;
    esac
done
die() { echo "qemu-migrate: $*" >&2; exit 2; }
fail() { echo "qemu-migrate: $*" >&2; exit 1; }
[ -n "$run" ] || die "--run-dir RUN is required"
for s in $steps; do case $s in identity|install|snapshot|revert|migrate|battery|t195-battery|report) ;; *) die "unknown step: $s" ;; esac; done
case $fw in bios|uefi) ;; *) die "--firmware bios|uefi" ;; esac
for n in "$sport" "$hport" "$pages"; do case $n in ''|*[!0-9]*) die "--ssh-port, --https-port and --pages take numbers" ;; esac; done
printf '%s' "$digest" | grep -qE '^[0-9a-f]{64}$' || die "--export-digest takes the 64-hex identity recorded for the T18.5 export"
# shellcheck disable=SC2015  # C must run when either test fails
[ -n "$reh" ] && [ -d "$reh/export" ] && [ -r "$reh/expected.env" ] && [ -r "$reh/secrets.env" ] && [ -d "$reh/snap-src" ] &&
    [ -r "$reh/unchanged.txt" ] || die "--rehearsal DIR must be a T18.5 result directory (export/, snap-src/, expected.env, secrets.env, unchanged.txt)"
[ -z "$imap" ] || [ -r "$imap" ] || die "--imap-accounts FILE is not readable"
case " $steps " in *" install "*) [ -r "$iso" ] || die "--iso FILE is required for the install step" ;; esac
G=$run/guest M=$run/mig P=$run/post
SUM=$run/t195-steps.txt
log() { printf '[%s] %s\n' "$(date +%T)" "$*"; }
note() { [ "$dry" = 1 ] || echo "$*" >> "$SUM"; echo "$*"; }
plan() { [ "$dry" = 1 ] && { echo "DRY $*"; return 0; }; return 1; }
gssh() { ssh -F none -i "$G/id_ed25519" -p "$sport" -o UserKnownHostsFile="$G/known_hosts" \
    -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o BatchMode=yes root@127.0.0.1 "$@"; }
# target environment of the rehearse.sh stages: user "usuario" (sudo) with root.pw, as the
# batteries use it; the source variables are required by its argument checks and never used
target_env() {
    local pwf=$G/root.pw pw=''
    [ "$dry" = 0 ] || { pwf='' pw=dry-run; }
    env VM=127.0.0.1 VMPORT="$sport" VMUSER=usuario SSHPASS_FILE="$pwf" SSHPASS="$pw" \
        VMSSHOPTS="-o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=$G/known_hosts" \
        SRC=source-not-contacted.invalid SRCUSER=none SRC_SSHPASS=none SRC_SSHPASS_FILE='' \
        KEEP_EXPORT=1 ${imap:+IMAP_ACCOUNTS="$imap"} "$@"
}
qemu_boot() { # SERIALLOG: boot the installed disk (unrestricted user-mode NIC), wait for SSH
    local fwa=() waited=0 code
    if [ "$fw" = uefi ]; then
        code=${OVMF_CODE:-${OVMF_DIR:-}/OVMF_CODE_4M.fd}
        [ -r "$code" ] || fail "uefi needs OVMF_CODE or OVMF_DIR (as lab/qemu-iso-install.sh)"
        fwa=(-drive "if=pflash,format=raw,unit=0,readonly=on,file=$code" -drive "if=pflash,format=raw,unit=1,file=$G/ovmf-vars.fd")
    fi
    qemu-system-x86_64 -name "tlania-$fw-$cpu" -machine q35,accel=kvm -cpu "$cpu" -smp 2 -m 4096 "${fwa[@]}" \
        -display none -vga std -qmp "unix:$G/qmp.sock,server=on,wait=off" \
        -drive "file=$G/disk.qcow2,if=virtio,format=qcow2,cache=unsafe,discard=unmap" -boot order=c \
        -daemonize -pidfile "$G/qemu.pid" \
        -nic "user,model=virtio-net-pci,restrict=off,hostfwd=tcp:127.0.0.1:$sport-:22,hostfwd=tcp:127.0.0.1:$hport-:443" \
        -serial "file:$1" || fail "QEMU did not start"
    until gssh true 2> /dev/null; do
        [ "$waited" -lt 900 ] || fail "no SSH after 900 s"
        sleep 10; waited=$((waited + 10))
    done
    # the services of a normal boot (no first-boot markers any more)
    # shellcheck disable=SC2016  # expanded by the guest shell
    gssh 'for i in $(seq 1 60); do s=$(systemctl is-system-running 2>/dev/null); case $s in running|degraded) break ;; esac; sleep 5; done; echo "system $s"'
}
qemu_off() { # power the guest of this run off (its own pid only)
    local pid
    pid=$(cat "$G/qemu.pid" 2> /dev/null) || return 0
    kill -0 "$pid" 2> /dev/null || return 0
    gssh 'systemctl poweroff' 2> /dev/null || true
    for _ in $(seq 1 90); do kill -0 "$pid" 2> /dev/null || return 0; sleep 2; done
    fail "the guest (pid $pid) did not power off"
}

st_identity() {
    plan "check the identity of $reh/export against $digest (lab/lib/migrate.sh t195_check_identity)" && return 0
    local l
    l=$(t195_check_identity "$reh/export" "$digest"); note "$l"
    [ "${l#PASS}" != "$l" ]
}
st_install() {
    plan "lab/iso-answers.sh $G --hostname t195; lab/qemu-iso-install.sh --run-dir $G --iso $iso --firmware $fw --cpu $cpu --ssh-port $sport --https-port $hport --stages 'checks battery' --battery setup" && return 0
    mkdir -p "$run" && chmod 700 "$run"
    [ ! -e "$G" ] || fail "$G exists: one install per run directory (use --steps without install, or revert)"
    "$here/iso-answers.sh" "$G" --hostname t195 > "$run/answers.log" 2>&1 || fail "iso-answers.sh failed ($run/answers.log)"
    "$here/qemu-iso-install.sh" --run-dir "$G" --iso "$iso" --firmware "$fw" --cpu "$cpu" --ssh-port "$sport" \
        --https-port "$hport" --stages "checks battery" --battery setup > "$run/install.log" 2>&1
    local rc=$?
    note "$([ "$rc" = 0 ] && echo PASS || echo FAIL) install: $(grep -E '^checks:' "$G/summary.txt" 2> /dev/null) $(grep -E '^battery' "$G/stages.txt" 2> /dev/null | tail -n1) rc=$rc"
    [ "$rc" = 0 ]
}
st_snapshot() {
    plan "power off $G, qemu-img snapshot -c installed $G/disk.qcow2, boot (unrestricted user NIC)" && return 0
    qemu_off
    qemu-img snapshot -c installed "$G/disk.qcow2" || fail "qemu-img snapshot -c installed failed"
    [ "$fw" = bios ] || cp "$G/ovmf-vars.fd" "$G/ovmf-vars.installed.fd"
    qemu-img snapshot -l "$G/disk.qcow2" > "$G/snapshots.txt"
    note "PASS snapshot: $(grep -c ' installed ' "$G/snapshots.txt") snapshot named installed in disk.qcow2"
    qemu_boot "$G/serial-migrate.log"
}
st_revert() {
    plan "power off, qemu-img snapshot -a installed $G/disk.qcow2, boot" && return 0
    qemu_off
    qemu-img snapshot -a installed "$G/disk.qcow2" || fail "qemu-img snapshot -a installed failed"
    [ "$fw" = bios ] || cp "$G/ovmf-vars.installed.fd" "$G/ovmf-vars.fd"
    note "reverted to snapshot installed"
    qemu_boot "$G/serial-revert-$(date +%s).log"
}
st_migrate() {
    local f
    if plan "copy $reh/{export,snap-src,expected.env,secrets.env,unchanged.txt,manifest.json,.export-bytes} to $M; identity of the copy; timezone of the target = $tz; push snapshot.sh source_unchanged.sh probe.sh path-map.tsv guitest_guard.sh to the target"; then
        target_env DRY_RUN=1 "$mig/rehearse.sh" --dry-run --out "$M" push snap-pre import-dry import snap-dst compare probe
        return 0
    fi
    [ ! -e "$M" ] || fail "$M exists: one import per fresh target (revert, then a new RUN)"
    mkdir -p "$M/log" && chmod 700 "$M" "$M/log"
    for f in export snap-src expected.env secrets.env unchanged.txt manifest.json .export-bytes; do
        [ -e "$reh/$f" ] || continue
        cp -a "$reh/$f" "$M/" || fail "cannot copy $reh/$f"
    done
    local l
    l=$(t195_check_identity "$M/export" "$digest"); note "${l/export-identity/export-identity (copy pushed)}"
    [ "${l#PASS}" != "$l" ] || return 1
    local ttz
    ttz=$(gssh "$MIG_TZ_CMD_T195")
    if [ "$ttz" = "$tz" ]; then note "PASS timezone: target $ttz = source $tz"; else note "FAIL timezone: target $ttz, source $tz (CDR calldate, L12)"; return 1; fi
    local d=$M/.push
    mkdir -p "$d"
    cp "$mig/snapshot.sh" "$mig/source_unchanged.sh" "$mig/probe.sh" "$mig/guitest_guard.sh" "$distro/docs/migration/path-map.tsv" "$d/"
    tar -C "$d" -cf - . | gssh 'umask 077; mkdir -p /var/tmp/tlania-rehearsal && tar --no-same-owner -C /var/tmp/tlania-rehearsal -xf - && chmod 0700 /var/tmp/tlania-rehearsal /var/tmp/tlania-rehearsal/*.sh' ||
        fail "cannot push the harness tools"
    rm -rf "$d"
    target_env "$mig/rehearse.sh" --out "$M" push snap-pre import-dry import snap-dst compare probe > "$M/log/rehearse-import.log" 2>&1
    local rc=$?
    note "$([ -s "$M/import-dry.out" ] && grep -q $'^STEP\t' "$M/import-dry.out" && echo PASS || echo FAIL) import-dry: report saved ($(grep -c $'^ITEM\t' "$M/import-dry.out" 2> /dev/null) items, $(grep -c $'^WARNING\t' "$M/import-dry.out" 2> /dev/null) warnings)"
    note "$(awk -F'\t' '$1 == "STEP" { n++; if ($3 == "done") d++ } END { if (n && d == n) printf "PASS"; else printf "FAIL"; printf " import: %d/%d steps done", d, n }' "$M/import.out" 2> /dev/null)"
    note "$(grep -cE '^FAIL' "$M/compare.txt" 2> /dev/null | sed 's/^0$/PASS compare: 0 FAIL/; t; s/^\(.*\)$/FAIL compare: \1 FAIL lines/')"
    [ "$rc" = 0 ] || note "rehearse.sh (import stages) rc=$rc: $(tail -n1 "$M/log/rehearse-import.log")"
    return 0
}
post_dir() { # RUN/post: a qemu-iso-stages.sh run directory whose answers carry the source's admin password
    local apw
    apw=$(mig_kv GUI_ADMIN_PASSWORD "$M/secrets.env")
    [ -n "$apw" ] || fail "no GUI_ADMIN_PASSWORD in $M/secrets.env"
    mkdir -p "$P/media" && chmod 700 "$P" "$P/media"
    cp "$G/id_ed25519" "$G/root.pw" "$P/"
    [ ! -f "$G/known_hosts" ] || cp "$G/known_hosts" "$P/"
    (umask 077; t195_answers_admin "$G/media/firstboot.answers" "$apw" > "$P/media/firstboot.answers")
}
stages() { # STAGES BATTERY_STAGES
    "$here/qemu-iso-stages.sh" --run-dir "$P" --ssh-port "$sport" --stages "$1" ${2:+--battery "$2"} --battery-ref "$bref"
}
vmsh() { # STAGE T05 T11: tlaniaPBX vm.sh of the battery source of RUN/post against the guest
    SSHPASS_FILE=$P/root.pw VM=tlania-guest VMUSER=usuario PSTN=0 PATH="$P/bin:$PATH" T05=$2 T11=$3 \
        "$P/battery-src/tests/real-server/vm.sh" "$1"
}
st_battery() {
    local box snd name stage t05 t11 rc
    if plan "guitest_guard.sh on the target; RUN/post with the source's admin password; qemu-iso-stages.sh --stages battery --battery setup; source extension secrets and voicemail PIN from the export; $(t195_battery_runs | awk '{printf "%s ", $1}')-> $M/battery.tsv; rehearse.sh assert report"; then
        target_env DRY_RUN=1 "$mig/rehearse.sh" --dry-run --out "$M" assert report
        return 0
    fi
    local g grc
    gssh 'bash /var/tmp/tlania-rehearsal/guitest_guard.sh' > "$M/guitest-guard.txt" 2>&1; grc=$?
    g=$(t195_guard_verdict "$M/guitest-guard.txt" "$grc"); note "$g"
    [ "${g#PASS}" != "$g" ] || { note "batteries not started: GUITEST collision"; return 1; }
    post_dir
    stages battery setup > "$M/log/battery-setup.log" 2>&1 || { note "FAIL battery setup ($M/log/battery-setup.log)"; return 1; }
    # the source's battery secrets, from the export (the source is not contacted again)
    # shellcheck disable=SC2016  # expanded by the guest shell
    t195_ext_secrets "$M/export" | gssh 't=/root/tlania-install/t45/secrets; [ ! -f $t ] || [ -f $t.pre-import ] || cp -p $t $t.pre-import; umask 077; cat > $t'
    box=7902
    t195_vm_pin "$M/export" "$box" | gssh 'umask 077; cat > /root/t195-vmpin'
    : > "$M/battery.tsv"
    gssh "bash -s $box /root/t195-vmpin; rc=\$?; rm -f /root/t195-vmpin; exit \$rc" < "$mig/vm_pin.sh" > "$M/log/vm_pin.log" 2>&1
    printf 'vm_pin\t%s\n' "$?" >> "$M/battery.tsv"
    # 05:ivr runs stage 05 with T05=ivr only (lab/lib/migrate.sh t195_battery_runs)
    while read -r name stage t05 t11; do
        [ "$t05" != - ] || t05=""
        [ "$t11" != - ] || t11=""
        vmsh "$stage" "$t05" "$t11" > "$M/log/battery-$name.log" 2>&1 < /dev/null
        rc=$?; printf '%s\t%s\n' "$name" "$rc" >> "$M/battery.tsv"
    done < <(t195_battery_runs)
    snd=$(mig_kv IVR_SOUND "$M/expected.env")
    [ -z "$snd" ] || printf 'ivr_sound_played\t%s\n' "$(gssh "grep -cF -- $(printf '%q' "$snd") /var/log/asterisk/full")" >> "$M/battery.tsv"
    target_env "$mig/rehearse.sh" --out "$M" assert report > "$M/log/rehearse-assert.log" 2>&1
    grep -E '^(PASS|FAIL|SKIP) R[0-9]+:' "$M/assert.txt" | while IFS= read -r l; do note "$l"; done
    return 0
}
st_t195_battery() {
    if plan "stop every SIPp of the battery on the target (sipp_stop_all of stage 09); qemu-iso-stages.sh --run-dir $P --stages 'pages battery' --battery '00 02 03 05 06 11 10'"; then
        return 0
    fi
    [ -r "$P/media/firstboot.answers" ] || post_dir
    # a rerun replaces the verdicts of the previous attempt
    sed -i -E '/^(PASS|FAIL) (pages|battery (00 )?02 03 05 06 11 10|t195-battery)[: ]/d' "$SUM"
    # sipp_stop_all of tlaniaPBX tests/real-server/lib.sh: every SIPp of the battery (UAC and the
    # UAS of uas_start, which keep their ports for -timeout 1200s)
    # (the pattern stays in a variable: a literal one in this command line matches the remote
    # shell itself, which pkill -f then kills)
    gssh "$T195_SIPP_STOP" ||
        { note "FAIL t195-battery: battery SIPp still running"; return 1; }
    : > "$P/stages.txt"
    stages "pages battery" "00 02 03 05 06 11 10" > "$M/log/t195-battery.log" 2>&1
    note "$(t195_pages_verdict "$P/stages.txt" "$pages")"
    local b
    b=$(t195_stage_line "$P/stages.txt" "battery")
    note "$(case $b in *": PASS "*) echo PASS ;; *) echo FAIL ;; esac) battery 00 02 03 05 06 11 10: ${b:-no battery line}"
    return 0
}
st_report() {
    plan "write $run/t195-summary.txt from $SUM" && return 0
    {
        echo "# T19.5 $(date -u +%FT%TZ) ISO $(basename "${iso:-?}") firmware $fw cpu $cpu"
        echo "rehearsal: $reh (export identity $digest)"
        t195_install_provenance "$G/summary.txt"
        cat "$SUM" 2> /dev/null
        if [ -s "$SUM" ] && ! grep -q '^FAIL' "$SUM" && grep -q '^PASS pages' "$SUM" && grep -q '^PASS R18' "$SUM"; then echo "result GREEN"; else echo "result RED"; fi
    } > "$run/t195-summary.txt"
    cat "$run/t195-summary.txt"
    tail -n1 "$run/t195-summary.txt" | grep -q GREEN
}
mig_kv() { sed -n "s/^$1=//p" "$2" 2> /dev/null | tail -n1; }
# the timezone command of tests/migration/lib.sh (never timedatectl)
# shellcheck disable=SC2016  # expanded on the guest
MIG_TZ_CMD_T195='tz=$(readlink -f /etc/localtime 2>/dev/null | sed -n "s#.*/zoneinfo/##p"); [ -n "$tz" ] || tz=$(head -n1 /etc/timezone 2>/dev/null); echo "$tz"'

[ "$dry" = 1 ] || { mkdir -p "$run" && chmod 700 "$run"; case " $steps " in *" identity "*) : > "$SUM" ;; esac; }
rcall=0
for s in $steps; do
    log "step $s"
    "st_${s//-/_}" || { rcall=1; log "step $s failed"; [ "$s" = report ] || { case $s in identity|install|snapshot|revert) break ;; esac; }; }
done
[ "$dry" = 1 ] && exit 0
case " $steps " in *" report "*) ;; *) exit "$rcall" ;; esac
tail -n1 "$run/t195-summary.txt" 2> /dev/null | grep -q GREEN && [ "$rcall" = 0 ]
