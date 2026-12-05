#!/bin/sh
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# in-target.sh: la parte del late_command de la ISO de Tlania que se ejecuta dentro del sistema instalado,
# como root mediante in-target de d-i. Agrega a /root/tlania-install.log.
# TLANIA_IN_TARGET_STEPS (solo pruebas, iso/tests/preseed_test.sh): ejecuta solo los pasos nombrados
# (hostname, pool_current, sources), con todo archivo bajo la raíz temporal TLANIA_DI_ROOT.
set -eu
R=${TLANIA_DI_ROOT:-}
LOG=$R/root/tlania-install.log
log() { echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) in-target: $*" >> "$LOG"; }

# Instalación sin conexión: apt lee SOLO /etc/apt/sources.list, donde d-i guarda los pools del medio,
# e ignora /etc/apt/sources.list.d. Cuando se ejecuta este script, el paquete tlania-release ya
# puso su fuente en línea (tlania.sources) en el sistema destino, de modo que un apt-get simple contactaría
# Internet: un repositorio no publicado o inalcanzable (404, proxy, portal cautivo) hacía entonces fallar
# toda la instalación en un equipo con la NIC activa (instalación asistida en Proxmox). Toda llamada a apt
# pasa por esta función.
apt_pool() { apt-get -o Dir::Etc::sourceparts=/nonexistent "$@"; }
export DEBIAN_FRONTEND=noninteractive PAGER=cat

# netcfg escribe el nombre de host solo cuando se ejecutó el paso de red; una instalación sin él (el
# medio de respuestas puede deshabilitar netcfg, la ruta asistida puede aceptar el valor por omisión de debootstrap) conserva
# "debian". Sea cual sea el nombre, /etc/hosts debe resolverlo: sudo y postfix lo consultan, y
# sin NIC d-i deja allí "127.0.1.1 debian" ("unable to resolve host tlania").
step_hostname() {
    if [ "$(cat "$R/etc/hostname" 2>/dev/null || true)" = debian ]; then
        echo tlania > "$R/etc/hostname"
        # la línea de d-i conserva su dominio: "debian.example debian" -> "tlania.example tlania"
        sed -i '/^127\.0\.1\.1[[:space:]]/ s/\([[:space:]]\)debian\([.[:space:]]\|$\)/\1tlania\2/g' "$R/etc/hosts"
        log "host name set to tlania"
    fi
    h=$(cat "$R/etc/hostname")
    case $h in
        ''|*[!A-Za-z0-9.-]*) log "invalid host name in /etc/hostname: /etc/hosts not changed"; return 1 ;;
    esac
    if ! awk -v h="$h" '$1 !~ /^#/ { for (i = 2; i <= NF; i++) if ($i == h) f = 1 } END { exit !f }' "$R/etc/hosts"; then
        if grep -q '^127\.0\.1\.1[[:space:]]' "$R/etc/hosts"; then
            sed -i "s/^127\.0\.1\.1[[:space:]].*/127.0.1.1\t$h/" "$R/etc/hosts"
        else
            printf '127.0.1.1\t%s\n' "$h" >> "$R/etc/hosts"
        fi
        log "/etc/hosts: 127.0.1.1 resolves $h"
    fi
    # sin red d-i no pregunta el dominio, así que `hostname --fqdn` (el primer nombre de la
    # línea) no lo tiene y el postinst de postfix escribió myhostname = <host>.UNKNOWN. El host recibe
    # <host>.localdomain; un dominio dado por netcfg o por el administrador se conserva.
    case $h in
        *.*) ;;
        *)  awk -v h="$h" 'BEGIN { OFS = "\t" }
                 $1 == "127.0.1.1" && $2 !~ /\./ { for (i = 2; i <= NF; i++) if ($i == h) f = 1
                     if (f) { s = $1 OFS h ".localdomain"; for (i = 2; i <= NF; i++) s = s OFS $i; print s; next } }
                 { print }' "$R/etc/hosts" > "$R/etc/hosts.tlania" &&
                if cmp -s "$R/etc/hosts" "$R/etc/hosts.tlania"; then rm -f "$R/etc/hosts.tlania"
                else cat "$R/etc/hosts.tlania" > "$R/etc/hosts"; rm -f "$R/etc/hosts.tlania"; log "/etc/hosts: 127.0.1.1 $h.localdomain $h"; fi ;;
    esac
    fqdn=$(awk -v h="$h" '$1 !~ /^#/ { for (i = 2; i <= NF; i++) if ($i == h) { print $2; exit } }' "$R/etc/hosts")
    case $fqdn in
        *.*) mail_fqdn "$fqdn" ;;
        *) log "no domain for $h in /etc/hosts: postfix not changed" ;;
    esac
}

# mail_fqdn FQDN: myhostname de postfix (y mydestination, que lo repite) y /etc/mailname
# reciben FQDN cuando no tienen dominio o tienen el ".UNKNOWN" del postinst; un dominio real se conserva.
# Sin postfix no cambia nada.
mail_fqdn() {
    cf=$R/etc/postfix/main.cf
    [ -f "$cf" ] || return 0
    old=$(sed -n 's/^myhostname[[:space:]]*=[[:space:]]*//p' "$cf" | tail -1)
    fix=
    case $old in
        '') printf 'myhostname = %s\n' "$1" >> "$cf"; log "postfix: myhostname = $1" ;;
        *[!A-Za-z0-9.-]*) log "postfix myhostname '$old' not changed" ;;
        *.UNKNOWN) fix=1 ;;
        *.*) ;;
        *) fix=1 ;;
    esac
    if [ -n "$fix" ]; then
        re=$(printf '%s' "$old" | sed 's/\./\\./g')
        sed -i -E "/^(myhostname|mydestination)[[:space:]]*=/ s/(^|[=,[:space:]])$re([,[:space:]]|\$)/\\1$1\\2/g" "$cf"
        log "postfix: myhostname $old -> $1"
    fi
    m=$(cat "$R/etc/mailname" 2>/dev/null || true)
    case $m in
        *.UNKNOWN|'') ;;
        *.*) return 0 ;;
    esac
    echo "$1" > "$R/etc/mailname"
    log "/etc/mailname: $1"
}

# d-i instala el sistema base y el kernel desde la netinst, cuyas versiones pueden ser
# más antiguas que las de los pools (krb5 +deb13u1 instalado, +deb13u2 en el pool).
# pkgsel/upgrade safe-upgrade los actualizó antes de tasksel; esto lo repite (sin efecto entonces, y
# sigue valiendo cuando un medio de respuestas cambió pkgsel/upgrade), conservando los archivos de configuración
# que la instalación modificó; luego una simulación de apt contra los pools (las únicas fuentes ahora) debe
# no encontrar nada que actualizar: ningún paquete instalado queda más antiguo que el del pool.
step_pool_current() {
    apt_pool -y -q --no-install-recommends -o Dpkg::Options::=--force-confdef \
        -o Dpkg::Options::=--force-confold upgrade --with-new-pkgs >> "$LOG" 2>&1 ||
        { log "apt-get upgrade against the pool failed"; return 1; }
    sim=$(apt_pool -s dist-upgrade 2>> "$LOG") || { log "apt-get -s dist-upgrade against the pool failed"; return 1; }
    old=$(printf '%s\n' "$sim" | awk '$1 == "Inst" {printf "%s ", $2}')
    if [ -n "$old" ]; then log "FAILED: still older than the pool after the upgrade: $old"; return 1; fi
    log "every installed package is at the pool version (nothing to upgrade from the pool)"
}

# Espejos de Debian del sistema instalado: versiones puntuales y actualizaciones de seguridad
# una vez que hay red. Se escribe al final, después de toda ejecución de apt de este script, para que la instalación nunca
# los alcance (no necesita red); el pool del medio permanece en /etc/apt/sources.list
# junto a ellos. Un archivo existente (una reejecución, el late.sh de respuestas) se conserva.
DEBIAN_SOURCES=/etc/apt/sources.list.d/debian.sources
step_sources() {
    k=/usr/share/keyrings/debian-archive-keyring.pgp
    [ -f "$R$k" ] || { log "missing $k (debian-archive-keyring): no Debian sources"; return 1; }
    if [ -e "$R$DEBIAN_SOURCES" ]; then log "$DEBIAN_SOURCES exists; kept"; return 0; fi
    mkdir -p "$R${DEBIAN_SOURCES%/*}"
    cat > "$R$DEBIAN_SOURCES" <<EOF
# Debian 13 (trixie) sources of this Tlania system, written by the ISO install. The pool of
# the install medium (/etc/apt/sources.list) only served the offline install; these bring the
# Debian point releases (trixie, trixie-updates) and the security updates (trixie-security)
# once the system has network. Tlania packages come from tlania.sources (tlania-release).
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie trixie-updates
Components: main non-free-firmware
Signed-By: $k

Types: deb
URIs: http://security.debian.org/debian-security
Suites: trixie-security
Components: main non-free-firmware
Signed-By: $k
EOF
    chmod 644 "$R$DEBIAN_SOURCES"
    log "Debian sources added: $DEBIAN_SOURCES (trixie, trixie-updates, trixie-security)"
}

# systemd-ssh-generator (systemd 257) ofrece sshd por AF_VSOCK; en una VM sin dispositivo vsock
# (Proxmox por omisión) falla en cada arranque con «Failed to query local AF_VSOCK CID: Cannot assign
# requested address» en la consola (falla D8 de la validación beta1). Tlania no usa sshd por vsock
# ni por AF_UNIX: el generador se enmascara (systemd.generator(7): un enlace a /dev/null en /etc).
step_ssh_generator() {
    g=/etc/systemd/system-generators/systemd-ssh-generator
    mkdir -p "$R${g%/*}"
    ln -sfn /dev/null "$R$g"
    log "systemd-ssh-generator masked ($g -> /dev/null)"
}

if [ -n "${TLANIA_IN_TARGET_STEPS:-}" ]; then
    for s in $TLANIA_IN_TARGET_STEPS; do "step_$s"; done
    exit 0
fi

# Mientras corre late_command, la línea `deb cdrom:` de la netinst sigue activa y
# in-target no monta el medio, así que cualquier apt-get update fallaría. d-i la comenta
# más tarde de todos modos (apt-setup/disable-cdrom-entries); aquí se ejecuta primero el mismo sed idempotente.
sed -i 's/^\(deb\(-src\)\{0,1\} cdrom:\)/#\1/' /etc/apt/sources.list
apt_pool update >> "$LOG" 2>&1 || { log "apt-get update against the pool failed"; exit 1; }

# Lo que habría agregado finish-install.d/08hw-detect (eliminado por #1110957): el agente de invitado
# del hipervisor detectado, o el microcódigo de la CPU en hardware físico. Todos están en el pool
# (iso/packages/installer-extras.list).
extras=
virt=$(systemd-detect-virt 2>/dev/null || true)
case $virt in
    kvm|qemu) extras=qemu-guest-agent ;;
    vmware) extras=open-vm-tools ;;
    microsoft) extras=hyperv-daemons ;;
    none|'')
        case $(awk '/^vendor_id/ {print $3; exit}' /proc/cpuinfo) in
            GenuineIntel) extras=intel-microcode ;;
            AuthenticAMD) extras=amd64-microcode ;;
        esac ;;
esac
log "virtualization: ${virt:-unknown}; hardware extras: ${extras:-none}"
if [ -n "$extras" ]; then
    # shellcheck disable=SC2086 # una palabra o ninguna
    apt_pool install -y $extras >> "$LOG" 2>&1 || { log "installing $extras failed"; exit 1; }
fi
step_pool_current

step_hostname

# Unidades de primer arranque (tlania-firstboot). Una compilación con un conjunto parcial de componentes (aún sin
# tlania-firstboot) se registra, no es fatal: el metapaquete tlania, cuando está presente, lo instala como dependencia.
# (Una prueba de archivo, no `systemctl cat`: en el chroot de d-i ese comando sale con 0 para una unidad inexistente.)
for u in tlania-firstboot.service amportal-reload.service; do
    if [ -e "/usr/lib/systemd/system/$u" ] || [ -e "/etc/systemd/system/$u" ]; then
        systemctl enable "$u" >> "$LOG" 2>&1
        log "enabled $u"
    else
        log "unit $u not installed; not enabled"
    fi
done
log "packages from the pool: $(dpkg-query -W -f='${Package}\n' 'tlania*' 2>/dev/null | tr '\n' ' ')"

# Los paquetes que el producto reemplazó durante esta instalación dejan su configuración en estado
# "rc" (observado el 2026-11-22: exim4-* de la tarea "standard" de tasksel reemplazado por postfix,
# systemd-timesyncd por chrony). El sistema es nuevo, así que esa configuración no contiene datos:
# se purga, de modo que todo paquete del sistema instalado queda en estado "ii".
rc=$(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' | awk '$1 == "rc" {print $2}')
if [ -n "$rc" ]; then
    # shellcheck disable=SC2086 # nombres de paquetes, una palabra cada uno
    dpkg --purge $rc >> "$LOG" 2>&1 || { log "purging the removed packages failed: $rc"; exit 1; }
    log "purged packages replaced during the install: $(echo "$rc" | tr '\n' ' ')"
fi

step_ssh_generator

step_sources
