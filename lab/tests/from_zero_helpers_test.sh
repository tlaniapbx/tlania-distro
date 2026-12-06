#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $ and backticks in fixtures
# Auxiliares de lab/lib/from-zero-stages.sh: verificación de Debian 13, la lista TOOLCHAIN leída
# de lab/bootstrap-builder.sh, el análisis de lab/rc-commits.tsv, la compuerta de sources.tsv, el orden de
# compilación, nombres DNS a partir de texto de tcpdump y la lista de permitidos de salida, la verificación de la salida de deb13.sh.
# Shell puro; no contacta a ningún host.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"
# shellcheck source=lab/lib/from-zero-stages.sh
. "$LAB_TOP/lab/lib/from-zero-stages.sh"

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# os-release
printf 'PRETTY_NAME="Debian GNU/Linux 13 (trixie)"\nVERSION_ID="13"\nID=debian\n' > "$W/os13"
printf 'VERSION_ID="12"\nID=debian\n' > "$W/os12"
printf 'VERSION_ID="13"\nID=ubuntu\n' > "$W/osu"
fz_check_os_release "$W/os13" 2>/dev/null && ok "Debian 13 accepted" || bad "Debian 13 accepted"
fz_check_os_release "$W/os12" 2>/dev/null && bad "Debian 12 refused" || ok "Debian 12 refused"
fz_check_os_release "$W/osu" 2>/dev/null && bad "other distribution refused" || ok "other distribution refused"

# TOOLCHAIN del bootstrap-builder.sh real (fuente única de la lista de paquetes)
list=$(fz_toolchain_list "$LAB_TOP/lab/bootstrap-builder.sh")
n=$(printf '%s\n' "$list" | grep -c .)
printf '%s\n' "$list" | grep -qx build-essential && printf '%s\n' "$list" | grep -qx libtonezone-dev &&
    [ "$n" -ge 30 ] && ok "TOOLCHAIN read from lab/bootstrap-builder.sh ($n packages, first and last present)" ||
    bad "TOOLCHAIN list ($n): $(printf '%s' "$list" | tr '\n' ' ' | head -c 200)"
printf 'TOOLCHAIN=(\n    git $(evil)\n)\n' > "$W/evil.sh"
fz_toolchain_list "$W/evil.sh" >/dev/null 2>&1 && bad "unexpected TOOLCHAIN word refused" || ok "unexpected TOOLCHAIN word refused"

printf '%s\n' "$list" | grep -qx curl && ok "TOOLCHAIN has curl (stage 4 fetch: get-orig.sh, netinst download)" || bad "TOOLCHAIN lacks curl"
printf '%s\n' "$list" | grep -qxE 'libcodec2-dev|libunbound-dev' &&
    bad "TOOLCHAIN has libcodec2-dev/libunbound-dev (Asterisk would build codec_codec2/res_resolver_unbound)" ||
    ok "TOOLCHAIN has no library that adds Asterisk modules outside the expected list"

# rc-commits.tsv
c1=$(printf 'a%.0s' {1..40}) c2=$(printf 'b%.0s' {1..40}) c3=$(printf 'c%.0s' {1..40})
T=tlania-0.1.0-alpha.3-rc1
printf 'repo\ttag\tcommit\ntlania-distro\t%s\t%s\ntlania-framework\t%s\t%s\ntlania-asterisk\t%s\t%s\n' \
    "$T" "$c1" "$T" "$c2" "$T" "$c3" > "$W/rc.tsv"
[ "$(fz_read_rc "$W/rc.tsv" | wc -l)" -eq 3 ] && ok "rc-commits.tsv: header skipped, 3 rows" || bad "rc rows"
printf 'tlania-x\t%s\tnot-a-sha\n' "$T" > "$W/rcbad.tsv"
fz_read_rc "$W/rcbad.tsv" >/dev/null 2>&1 && bad "malformed rc row refused" || ok "malformed rc row refused"

printf 'tlania-asterisk\t%s\ntlania-distro\t%s\ntlania-framework\t%s\n' "$c3" "$c1" "$c2" > "$W/src-ok.tsv"
printf 'tlania-asterisk\t%s\ntlania-distro\t%s\ntlania-framework\t%s\n' "$c3" "$c1" "$c1" > "$W/src-bad.tsv"
head -2 "$W/src-ok.tsv" > "$W/src-short.tsv"
fz_compare_sources "$W/rc.tsv" "$W/src-ok.tsv" 2>/dev/null && ok "sources.tsv equal to rc-commits.tsv passes" || bad "equal sources"
fz_compare_sources "$W/rc.tsv" "$W/src-bad.tsv" 2>/dev/null && bad "a different commit stops the run" || ok "a different commit stops the run"
fz_compare_sources "$W/rc.tsv" "$W/src-short.tsv" 2>/dev/null && bad "a missing repository stops the run" || ok "a missing repository stops the run"

# orden de compilación: asterisk, release, framework, luego el orden de repo/components.list; distro nunca
for r in tlania-pbx tlania-release tlania-system tlania-extra-new; do printf '%s\t%s\t%s\n' "$r" "$T" "$c1" >> "$W/rc.tsv"; done
printf '# comment\ntlania-framework\ntlania-system\ntlania-pbx\ntlania-asterisk\ntlania-release\n' > "$W/comps"
got=$(fz_build_order "$W/rc.tsv" "$W/comps" | tr '\n' ' ')
[ "$got" = "tlania-asterisk tlania-release tlania-framework tlania-system tlania-pbx tlania-extra-new " ] &&
    ok "build order: asterisk, release, framework, components.list, then the rest" || bad "build order: $got"

# nombres DNS a partir de texto de tcpdump -n -r (direcciones reemplazadas por palabras: sin direcciones literales aquí)
cat > "$W/dns.txt" <<'EOF'
10:00:00.1 eth0 Out IP HOST.40000 > RESOLVER.53: 1234+ A? deb.debian.org. (32)
10:00:00.2 eth0 Out IP HOST.40000 > RESOLVER.53: 1235+ AAAA? deb.debian.org. (32)
10:00:00.3 eth0 In  IP RESOLVER.53 > HOST.40000: 1234 2/0/0 CNAME debian.map.fastlydns.net., A ADDR (80)
10:00:00.4 eth0 Out IP HOST.40001 > RESOLVER.53: 77+ SRV? _http._tcp.deb.debian.org. (40)
10:00:00.5 eth0 Out IP HOST.40002 > RESOLVER.53: 78+ A? GitHub.com. (28)
10:00:00.6 eth0 Out IP HOST.40003 > RESOLVER.53: 79+ A? 2.debian.pool.ntp.org. (39)
10:00:00.7 eth0 Out IP HOST.40004 > RESOLVER.53: 80+ A? evil.example.com. (34)
EOF
fz_dns_names < "$W/dns.txt" > "$W/names"
[ "$(tr '\n' ' ' < "$W/names")" = "2.debian.pool.ntp.org _http._tcp.deb.debian.org deb.debian.org evil.example.com github.com " ] &&
    ok "DNS query names: unique, lower-case, no final dot, answers ignored" || bad "names: $(tr '\n' ' ' < "$W/names")"
outside=$(fz_egress_check "$LAB_TOP/lab/egress-allow.txt" "$W/names")
rc=$?
[ "$rc" -ne 0 ] && [ "$outside" = evil.example.com ] && ok "egress check names only the name outside the allow list" ||
    bad "egress check: rc=$rc outside='$outside'"
grep -v evil "$W/names" > "$W/names-ok"
fz_egress_check "$LAB_TOP/lab/egress-allow.txt" "$W/names-ok" >/dev/null && ok "allowed names pass (SRV prefix, *.debian.pool.ntp.org)" ||
    bad "allowed names pass"
printf 'debian.pool.ntp.org\n' > "$W/names-bare"
fz_egress_check "$LAB_TOP/lab/egress-allow.txt" "$W/names-bare" >/dev/null && bad "*.x does not match x itself" || ok "*.x does not match x itself"

# sonda: dns-names.txt (texto de tcpdump mediante fz_dns_names) es igual a los nombres de consulta que tshark
# vuelve a derivar de dns.pcap; un tipo de consulta que fz_dns_names no lista ocultaría un nombre de la
# verificación de salida. tshark es un sustituto aquí (FZ_TSHARK); un tshark real también lee un pcap de fixture más abajo.
mkdir -p "$W/tsbin"
printf '#!/bin/sh\nprintf "tshark %%s\\n" "$*" >> "$FAKE_LOG"\ncat "$FAKE_TSHARK_OUT"\n' > "$W/tsbin/tshark"
printf '#!/bin/sh\ncat "$FAKE_TCPDUMP_OUT"\n' > "$W/tsbin/tcpdump"
chmod +x "$W/tsbin/tshark" "$W/tsbin/tcpdump"
export FAKE_LOG=$W/ts.log FAKE_TSHARK_OUT=$W/ts.out FAKE_TCPDUMP_OUT=$W/dns.txt
printf 'deb.debian.org\ndeb.debian.org\n_http._tcp.deb.debian.org\nGitHub.com\n2.debian.pool.ntp.org\nevil.example.com\n\n' > "$W/ts.out"
: > "$W/fake.pcap"
d=$(FZ_TSHARK=$W/tsbin/tshark fz_dns_cross_check "$W/fake.pcap" "$W/names"); rc=$?
[ "$rc" = 0 ] && [ -z "$d" ] && grep -q "dns.flags.response==0" "$W/ts.log" && grep -q -- '-e dns.qry.name' "$W/ts.log" &&
    ok "fz_dns_cross_check: tshark names (queries only) equal dns-names.txt: 0" || bad "cross-check equal: rc=$rc d='$d' $(cat "$W/ts.log" 2>&1)"
printf 'deb.debian.org\nGitHub.com.,ANY-only.example.net\n_http._tcp.deb.debian.org\n2.debian.pool.ntp.org\nevil.example.com\n' > "$W/ts.out"
d=$(FZ_TSHARK=$W/tsbin/tshark fz_dns_cross_check "$W/fake.pcap" "$W/names"); rc=$?
[ "$rc" = 1 ] && [ "$d" = "+any-only.example.net" ] &&
    ok "fz_dns_cross_check: a query name only in the pcap (two questions, one packet): 1, '+NAME'" || bad "cross-check extra: rc=$rc d='$d'"
printf 'deb.debian.org\n_http._tcp.deb.debian.org\n2.debian.pool.ntp.org\nevil.example.com\n' > "$W/ts.out"
d=$(FZ_TSHARK=$W/tsbin/tshark fz_dns_cross_check "$W/fake.pcap" "$W/names"); rc=$?
[ "$rc" = 1 ] && [ "$d" = "-github.com" ] && ok "fz_dns_cross_check: a name only in dns-names.txt: 1, '-NAME'" || bad "cross-check missing: rc=$rc d='$d'"
d=$(FZ_TSHARK=$W/no-such-tshark fz_dns_cross_check "$W/fake.pcap" "$W/names"); rc=$?
[ "$rc" = 2 ] && ok "fz_dns_cross_check without tshark: 2 (not judged)" || bad "cross-check no tshark: rc=$rc d='$d'"
# la etapa 9 (fz_stage_report) falla ante una diferencia y la conserva en dns-names-diff.txt
mkdir -p "$W/fzrun"; printf 'x' > "$W/fzrun/dns.pcap"
printf 'deb.debian.org\nany-only.example.net\n' > "$W/ts.out"
grep -v evil "$W/dns.txt" > "$W/dns-ok.txt"; export FAKE_TCPDUMP_OUT=$W/dns-ok.txt
out=$(PATH=$W/tsbin:$PATH FZ_TSHARK=$W/tsbin/tshark FZ_RUN=$W/fzrun FZ_EGRESS_ALLOW=$LAB_TOP/lab/egress-allow.txt fz_stage_report 2>&1); rc=$?
[ "$rc" != 0 ] && grep -q 'dns-names.txt differs from the query names of dns.pcap' <<<"$out" && grep -qx '+any-only.example.net' "$W/fzrun/dns-names-diff.txt" &&
    ok "stage 9: dns-names.txt differs from the tshark names of dns.pcap: fails" || bad "stage 9 diff: rc=$rc $out"
fz_dns_names < "$W/dns-ok.txt" > "$W/ts.out"; rm -f "$W/fzrun/dns-names-diff.txt"
out=$(PATH=$W/tsbin:$PATH FZ_TSHARK=$W/tsbin/tshark FZ_RUN=$W/fzrun FZ_EGRESS_ALLOW=$LAB_TOP/lab/egress-allow.txt fz_stage_report 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q 'dns-names.txt = the query names tshark reads from dns.pcap' <<<"$out" && [ ! -e "$W/fzrun/dns-names-diff.txt" ] &&
    ok "stage 9: dns-names.txt equal to the tshark names: passes, noted" || bad "stage 9 equal: rc=$rc $out"
# un tshark real sobre un pcap de fixture: una consulta A, una consulta ANY (un tipo que fz_dns_names no lista), una respuesta
if command -v tshark >/dev/null && command -v python3 >/dev/null; then
    cat > "$W/mkpcap.py" <<'PYEOF'
import struct, sys
def name(n): return b''.join(bytes([len(l)]) + l.encode() for l in n.split('.')) + b'\0'
def frame(qid, flags, qname, qtype, sport, dport, ancount=0):
    dns = struct.pack('>HHHHHH', qid, flags, 1, ancount, 0, 0) + name(qname) + struct.pack('>HH', qtype, 1)
    if ancount: dns += b'\xc0\x0c' + struct.pack('>HHIH', 1, 1, 60, 4) + bytes(4)
    udp = struct.pack('>HHHH', sport, dport, 8 + len(dns), 0) + dns
    ip = struct.pack('>BBHHHBBH4s4s', 0x45, 0, 20 + len(udp), 0, 0, 64, 17, 0, bytes([10, 0, 2, 15]), bytes([10, 0, 2, 3])) + udp
    return b'\0' * 12 + b'\x08\x00' + ip
pk = [frame(1, 0x0100, 'Deb.Debian.org', 1, 40000, 53), frame(2, 0x0100, 'any-only.example.net', 255, 40001, 53),
      frame(1, 0x8180, 'answer-only.example.org', 1, 53, 40000, 1)]
with open(sys.argv[1], 'wb') as f:
    f.write(struct.pack('<IHHiIII', 0xa1b2c3d4, 2, 4, 0, 0, 65535, 1))
    for i, p in enumerate(pk): f.write(struct.pack('<IIII', 1, i, len(p), len(p)) + p)
PYEOF
    python3 -I "$W/mkpcap.py" "$W/fix.pcap"
    got=$(FZ_TSHARK=tshark fz_pcap_names "$W/fix.pcap" | tr '\n' ' ')
    [ "$got" = "any-only.example.net deb.debian.org " ] && ok "fz_pcap_names with tshark on a fixture pcap: queries only, ANY included, lower-case" ||
        bad "fz_pcap_names fixture: '$got'"
else
    echo "skip - tshark or python3 absent: fixture pcap not read"
fi

# modo laboratorio de build-iso.sh (verificado en preflight y en la etapa 8): el pin de la versión estable permanece, la llave
# solo de laboratorio de la etapa 6 firma mediante --lab-key
printf 'IMAGE=x\nTLANIA_SUBKEY=F612214267D887A14FCB03FA8FB57350DD0CF4F7\n' > "$W/pinned.sh"
printf 'TLANIA_SUBKEY=F612214267D887A14FCB03FA8FB57350DD0CF4F7\ncase $1 in\n        --lab-key) lab_key=$2 ;;\nesac\n' > "$W/labmode.sh"
fz_iso_key_ok "$W/pinned.sh" 2>"$W/pin.err" && bad "a build-iso.sh without --lab-key is refused" ||
    { grep -q -- '--lab-key' "$W/pin.err" && ok "a build-iso.sh without --lab-key is refused, naming the option" || bad "no --lab-key message"; }
fz_iso_key_ok "$W/labmode.sh" && ok "pinned subkey + --lab-key mode: the lab key may sign" || bad "--lab-key mode accepted"
fz_iso_key_ok "$LAB_TOP/iso/build-iso.sh" && ok "the real iso/build-iso.sh has the lab mode" || bad "the real iso/build-iso.sh has the lab mode"
# preflight ejecuta la verificación de llave antes de cualquier trabajo (primeras líneas de la etapa)
sed -n '/^fz_stage_preflight()/,/^}/p' "$LAB_TOP/lab/lib/from-zero-stages.sh" | head -5 | grep -q 'fz_iso_key_ok' &&
    ok "preflight checks the build-iso.sh lab mode before any work" || bad "preflight key check"
# la etapa 8 pasa el llavero público de la etapa 6 con --lab-key y verifica la marca LAB-ONLY
st8=$(sed -n '/^fz_stage_iso()/,/^}/p' "$LAB_TOP/lab/lib/from-zero-stages.sh")
printf '%s\n' "$st8" | grep -q -- '--lab-key "$FZ_RUN/lab-keyring.pgp"' &&
    ok "stage 8 runs build-iso.sh --lab-key with the stage 6 keyring" || bad "stage 8 --lab-key"
printf '%s\n' "$st8" | grep -q 'LAB-ONLY.txt' && ok "stage 8 checks the LAB-ONLY marker" || bad "stage 8 marker check"
# el snapshot de Debian de la rc (TLANIA_DEBIAN_SNAPSHOT de iso/lib/iso-build.sh en la etiqueta rc)
printf '# x\nTLANIA_DEBIAN_SNAPSHOT=20261122T000000Z\n' > "$W/snap-ok.sh"
printf '# x\n' > "$W/snap-none.sh"
printf 'TLANIA_DEBIAN_SNAPSHOT=20261122\n' > "$W/snap-bad.sh"
printf 'TLANIA_DEBIAN_SNAPSHOT=20261122T000000Z\nTLANIA_DEBIAN_SNAPSHOT=20261123T000000Z\n' > "$W/snap-two.sh"
[ "$(fz_rc_snapshot "$W/snap-ok.sh")" = 20261122T000000Z ] && ok "fz_rc_snapshot reads the pinned stamp" || bad "fz_rc_snapshot reads the pinned stamp"
for c in none bad two; do
    fz_rc_snapshot "$W/snap-$c.sh" >/dev/null 2>"$W/snap.err" && bad "fz_rc_snapshot refuses a $c pin" ||
        { grep -q 'TLANIA_DEBIAN_SNAPSHOT' "$W/snap.err" && ok "fz_rc_snapshot refuses a $c pin, naming it" || bad "fz_rc_snapshot $c message"; }
done
s=$(fz_rc_snapshot "$LAB_TOP/iso/lib/iso-build.sh") && ok "the real iso/lib/iso-build.sh pins the rc snapshot ($s)" ||
    bad "the real iso/lib/iso-build.sh pins the rc snapshot"
sed -n '/^fz_stage_preflight()/,/^}/p' "$LAB_TOP/lab/lib/from-zero-stages.sh" | head -6 | grep -q 'fz_rc_snapshot "$FZ_DISTRO/iso/lib/iso-build.sh"' &&
    ok "preflight checks the rc snapshot pin before any work" || bad "preflight snapshot check"
printf '%s\n' "$st8" | grep -q 'snap=$(fz_rc_snapshot "$FZ_DISTRO/iso/lib/iso-build.sh")' &&
    printf '%s\n' "$st8" | grep -q -- '--snapshot "$snap"' &&
    ok "stage 8 builds with the rc's snapshot (--snapshot from the pin)" || bad "stage 8 --snapshot"
printf '%s\n' "$st8" | grep -q 'lab-only-SHA256SUMS lab-only-SHA256SUMS.asc lab-only-packages.tsv' &&
    printf '%s\n' "$st8" | grep -q 'for f in SHA256SUMS packages.tsv SOURCES.md' &&
    ok "stage 8 expects the lab-only output names and refuses the release ones" || bad "stage 8 lab output names"
# el uid que la etapa 6 da a la llave de laboratorio es uno que build-iso.sh acepta (lab_key_load)
uid=$(sed -nE 's/.*--quick-gen-key "([^"]+)".*/\1/p' "$LAB_TOP/lab/lib/from-zero-stages.sh")
exp=$(sed -nE 's/.*--quick-gen-key "[^"]+" [a-z0-9]+ cert ([0-9]+d).*/\1/p' "$LAB_TOP/lab/lib/from-zero-stages.sh")
if command -v gpg >/dev/null && [ -n "$uid" ] && [ -n "$exp" ]; then
    (
        export GNUPGHOME=$W/gnupg
        mkdir -m 700 "$GNUPGHOME"
        gpg --batch --quiet --passphrase '' --quick-gen-key "$uid" ed25519 cert "$exp" 2>/dev/null
        labfpr=$(gpg --batch --with-colons --list-keys "=$uid" | awk -F: '$1 == "fpr" {print $10; exit}')
        gpg --batch --quiet --passphrase '' --quick-add-key "$labfpr" ed25519 sign "$exp" 2>/dev/null
        gpg --batch --export "$labfpr" > "$W/lab-keyring.pgp"
        gpgconf --homedir "$GNUPGHOME" --kill all 2>/dev/null
        # shellcheck source=iso/lib/iso-build.sh
        . "$LAB_TOP/iso/lib/iso-build.sh"
        lab_key_load "$W/lab-keyring.pgp" && [ "$LAB_KEY_FPR" = "$labfpr" ]
    ) > "$W/labuid.log" 2>&1 && ok "the stage 6 uid ('$uid', $exp) passes lab_key_load of build-iso.sh" ||
        { bad "the stage 6 uid passes lab_key_load"; cat "$W/labuid.log"; }
else
    bad "stage 6 uid/expiry not found in from-zero-stages.sh (uid '$uid', expiry '$exp') or no gpg"
fi

# un deb13.sh fallido: los registros completos de ci-out se conservan en el directorio de ejecución
FZ_SRC=$W/fsrc FZ_RUN=$W/frun FZ_DISTRO=$W/fdistro
mkdir -p "$FZ_DISTRO/lab" "$FZ_DISTRO/repo" "$FZ_SRC/tlania-x/.github/ci"
printf 'tlania-x\n' > "$FZ_DISTRO/repo/components.list"
printf 'repo\ttag\tcommit\ntlania-x\t%s\t%s\n' "$T" "$c1" > "$FZ_DISTRO/lab/rc-commits.tsv"
printf '#!/bin/bash\nmkdir -p ci-out\nfor i in $(seq 1 100); do echo "line $i"; done > ci-out/test-tests_x_test.sh.log\nexit 1\n' \
    > "$FZ_SRC/tlania-x/.github/ci/deb13.sh"
( fz_installed_pkgs() { :; }; fz_stage_build ) > "$W/fbuild.log" 2>&1
[ "$(wc -l < "$FZ_RUN/build/tlania-x-ci-out/test-tests_x_test.sh.log" 2>/dev/null)" = 100 ] &&
    ok "a failed build keeps the full test logs of ci-out in the run directory" ||
    bad "failed build: full test log not kept ($(find "$FZ_RUN/build" -mindepth 1 -printf '%f '))"

# salida de deb13.sh
mkdir -p "$W/ci-out"
touch "$W/ci-out/a_1_all.deb" "$W/ci-out/a_1.dsc" "$W/ci-out/a_1_amd64.buildinfo"
fz_artifacts_ok "$W/ci-out" 2>/dev/null && bad "missing .changes refused" || ok "missing .changes refused"
touch "$W/ci-out/a_1_amd64.changes"
fz_artifacts_ok "$W/ci-out" && ok "deb, dsc, buildinfo, changes accepted" || bad "complete output accepted"

# fz_stage_build compila cada repositorio del orden (un deb13.sh que lee stdin no debe consumir la lista)
FZ_SRC=$W/src FZ_RUN=$W/run FZ_DISTRO=$W/distro
mkdir -p "$FZ_DISTRO/lab" "$FZ_DISTRO/repo"
printf 'tlania-asterisk\ntlania-release\ntlania-framework\n' > "$FZ_DISTRO/repo/components.list"
printf 'repo\ttag\tcommit\n' > "$FZ_DISTRO/lab/rc-commits.tsv"
for r in tlania-asterisk tlania-release tlania-framework; do
    printf '%s\t%s\t%s\n' "$r" "$T" "$c1" >> "$FZ_DISTRO/lab/rc-commits.tsv"
    mkdir -p "$FZ_SRC/$r/.github/ci"
    # como deb13.sh: las salidas quedan en .. y se copian a ci-out; una compilación no debe ver el .deb de otro repositorio en ..
    printf '#!/bin/bash\ncat > /dev/null\nls ../*.deb > /dev/null 2>&1 && { echo "foreign .deb in .."; exit 1; }\ntouch ../%s_1_all.deb ../%s_1_amd64.changes\nmkdir -p ci-out && touch ci-out/x_1_all.deb ci-out/x_1.dsc ci-out/x_1_amd64.buildinfo ci-out/x_1_amd64.changes\n' "$r" "$r" \
        > "$FZ_SRC/$r/.github/ci/deb13.sh"
done
# sustitutos del estado de paquetes: cada compilación "instala" el nombre de su repositorio, el purge elimina nombres
: > "$W/installed"
fz_installed_pkgs() { LC_ALL=C sort "$W/installed"; }
fz_purge_pkgs() { local p; for p; do printf '%s\n' "$p" >> "$W/purged"; grep -vx "$p" "$W/installed" > "$W/i2"; mv "$W/i2" "$W/installed"; done; }
for r in tlania-asterisk tlania-release tlania-framework; do
    printf 'printf "%%s\\n" %s-pkg >> %s\n' "$r" "$W/installed" >> "$FZ_SRC/$r/.github/ci/deb13.sh"
done
( fz_stage_build ) > "$W/build.log" 2>&1
[ "$(paste -sd' ' "$W/purged" 2>/dev/null)" = 'tlania-asterisk-pkg tlania-release-pkg tlania-framework-pkg' ] && [ ! -s "$W/installed" ] &&
    ok "fz_stage_build: after each build the packages it installed are purged (each repo starts like its CI job)" ||
    bad "fz_stage_build purge: purged '$(paste -sd' ' "$W/purged" 2>/dev/null)', left '$(paste -sd' ' "$W/installed")'"
b=("$FZ_SRC"/*/ci-out/x_1_all.deb); built=${#b[@]}
[ "$built" = 3 ] && ok "fz_stage_build: all 3 repositories built, a deb13.sh reading stdin does not stop the list" ||
    { bad "fz_stage_build built $built of 3 repositories"; cat "$W/build.log"; }

summary
