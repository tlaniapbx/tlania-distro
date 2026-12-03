#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2086,SC2046,SC2015,SC2012  # word lists on purpose; ok/bad always return 0
# Instalación seam de todos los .deb de Tlania juntos, ejecutada como root dentro de un contenedor
# systemd desechable iniciado desde tlania/base:deb13-clean (destructiva: nunca en un sistema real).
#
#   tests/deb/seam.sh <phase> [args]      resultados y registros van a $SEAM_OUT (por omisión /out)
#
# Fases, en el orden que usa la ejecución seam:
#   fslist NAME          lista de archivos del sistema (tipo + ruta, árboles volátiles omitidos) y la
#                        lista de paquetes dpkg: $SEAM_OUT/fs-NAME.txt, $SEAM_OUT/dpkg-NAME.txt
#   install REPO         REPO es un directorio con los archivos .deb y un índice Packages
#                        (dpkg-scanpackages): se agrega como fuente file: de confianza, luego UN
#                        `apt-get install` de cada paquete binario en él excepto el metapaquete
#                        `tlania`; todo paquete debe terminar "ii" y el registro no debe decir
#                        "trying to overwrite" (la mitad de instalación de la verificación de choques)
#   firstboot            /etc/tlania-firstboot.answers (0600 root) y tlania-firstboot.service
#                        iniciado una vez; un drop-in de ejecución envía su E/S de tty1 al journal (un
#                        contenedor no tiene tty1); la unidad debe terminar inactiva sin nada pendiente
#   gui                  inicia sesión como admin (index.php) y hace GET index.php?menu=<id> por cada fila
#                        de menu.db: cada una 200 y con sesión iniciada; /admin/config.php 200 con la misma
#                        sesión y sin formulario de inicio de sesión
#   onepass              líneas de module-sync.log de la ejecución de instalación, una línea applied por
#                        módulo; `tlania-module-sync --check` sale con 0; `apt-get install
#                        --reinstall` de un módulo deja menu.db y acl.db idénticos
#   clash                `dpkg -i` de todo el conjunto en el sistema instalado, sin
#                        "trying to overwrite" (tests/deb/file_clash.sh es la mitad estática)
#   snapshot NAME        estado comparable: menús, ACL, cada volcado SQLite, volcados de MariaDB,
#                        unidades habilitadas/activas, `nft list table inet tlania` → $SEAM_OUT/snap/NAME
#   upgrade REPO         reemplaza la fuente apt por REPO (el conjunto recompilado) y `apt-get upgrade`;
#                        no queda ningún *.dpkg-new ni *.dpkg-dist bajo /etc
#   aptupdate            el tlania.sources instalado es el predeterminado entregado (solo
#                        tlania-13-testing habilitado) y `apt-get update` sale con 0 con él: tal cual
#                        una vez publicado el repositorio, si no tras el paso de una línea
#                        previo a la publicación de docs/release/updates.md
#   purge-all            `apt-get purge --autoremove` de todo el conjunto; luego
#                        ningún registro de módulo ni solicitud de purga restante, y
#                        ningún módulo de Apache ni estado de PHP de tlania-framework restante
#   purge-order modules|framework
#                        purga los paquetes de módulos primero, o tlania-framework primero
#                        (`dpkg --purge --force-depends`), luego todo lo demás; sin postrm
#                        fallido; lista lo que queda
# Cada fase imprime líneas PASS:/FAIL: y termina con "tests: pass=N fail=M" (exit 1 si hay un FAIL).
# Contraseñas usadas por la ejecución: SEAM_MARIADB_PW / SEAM_ADMIN_PW (valores de prueba por omisión).
set -u
OUT=${SEAM_OUT:-/out}
mkdir -p "$OUT"
export DEBIAN_FRONTEND=noninteractive
MPW=${SEAM_MARIADB_PW:-SeamRoot.2026}
APW=${SEAM_ADMIN_PW:-SeamAdmin.2026}
SLOG=/var/log/tlania/module-sync.log
pass=0; fail=0
ok()  { pass=$((pass + 1)); echo "PASS: $*"; }
bad() { fail=$((fail + 1)); echo "FAIL: $*"; }
finish() { echo "tests: pass=$pass fail=$fail"; [ "$fail" -eq 0 ]; exit $?; }
say() { echo "== $(date +%T) $*"; }

# todo paquete binario de un directorio de repositorio, sin el metapaquete
pkgs_of() {
    local f
    for f in "$1"/*.deb; do dpkg-deb -f "$f" Package; done | sort -u | grep -vx tlania
}
installed_tlania() { dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' 'tlania*' 2>/dev/null | awk '$1 != "un" {print $2}'; }
modules() { ls /var/lib/tlania/modules/*.version 2>/dev/null | sed 's|.*/||; s|\.version$||'; }

set_source() { # REPO
    printf 'deb [trusted=yes] file:%s ./\n' "$1" > /etc/apt/sources.list.d/seam.list
    # el código de salida también cuenta las otras fuentes (una vez instalado tlania-release, su
    # entrada tlania.sources); lo que importa aquí es que apt vea los paquetes de REPO
    apt-get update > "$OUT/apt-update.log" 2>&1 || echo "note: apt-get update exits $? (see apt-update.log: $(grep -E '^(Err|E):' "$OUT/apt-update.log" | grep -v "file:$1" | head -n 2 | xargs))"
    apt-cache madison tlania-framework | grep -q "file:$1"
}

phase_fslist() {
    local name=$1
    find / -xdev \( -path /proc -o -path /sys -o -path /dev -o -path /run -o -path /tmp \
        -o -path /var/tmp -o -path /var/log -o -path /var/cache -o -path /var/lib/apt/lists \
        -o -path /var/lib/systemd -o -path /var/lib/dpkg -o -path /var/lib/mysql \
        -o -path /var/lib/php/sessions -o -path /var/lib/php/session-asterisk -o -path /w \
        -o -path "$OUT" -o -path /repo1 -o -path /repo2 -o -path /etc/apt/sources.list.d/seam.list \) \
        -prune -o -printf '%y %p\n' 2>/dev/null | sort > "$OUT/fs-$name.txt"
    find /var/lib/mysql -mindepth 1 -maxdepth 1 -type d -printf 'mysql-db %f\n' 2>/dev/null | sort >> "$OUT/fs-$name.txt"
    dpkg-query -W -f='${db:Status-Abbrev} ${Package} ${Version}\n' | sort > "$OUT/dpkg-$name.txt"
    ok "file list $name: $(wc -l < "$OUT/fs-$name.txt") entries, $(grep -c '^ii' "$OUT/dpkg-$name.txt") packages"
}

phase_install() {
    local repo=$1 p st
    pkgs_of "$repo" > "$OUT/pkgs.txt"
    say "apt source $repo, $(wc -l < "$OUT/pkgs.txt") packages"
    set_source "$repo" || { bad "apt-get update with $repo (see apt-update.log)"; finish; }
    say "one apt-get install of the whole set"
    if apt-get install -y $(cat "$OUT/pkgs.txt") > "$OUT/install.log" 2>&1; then
        ok "one apt-get install of $(wc -l < "$OUT/pkgs.txt") packages exits 0"
    else
        bad "apt-get install exits non-zero (tail of install.log below)"; tail -n 30 "$OUT/install.log"
    fi
    [ -f "$SLOG" ] && cp "$SLOG" "$OUT/module-sync.install.log"
    while read -r p; do
        st=$(dpkg-query -W -f='${db:Status-Abbrev}' "$p" 2>/dev/null)
        [ "$st" = "ii " ] || bad "$p status '$st' (want ii)"
    done < "$OUT/pkgs.txt"
    [ "$(installed_tlania | grep -cxf "$OUT/pkgs.txt")" = "$(wc -l < "$OUT/pkgs.txt")" ] && ok "every package ii"
    if grep -q 'trying to overwrite' "$OUT/install.log"; then bad "install.log: trying to overwrite"; grep 'trying to overwrite' "$OUT/install.log"
    else ok "install.log has no 'trying to overwrite'"; fi
    grep -E 'Errors were encountered|returned error exit status|^E: ' "$OUT/install.log" && bad "errors in install.log"
    [ -e /installamp ] && echo "note: /installamp present (install_amp deferred to first boot)"
}

phase_firstboot() {
    local s
    umask 077
    printf 'TLANIA_MARIADB_PASSWORD=%s\nTLANIA_ADMIN_PASSWORD=%s\n' "$MPW" "$APW" > /etc/tlania-firstboot.answers
    umask 022
    mkdir -p /run/systemd/system/tlania-firstboot.service.d
    printf '[Service]\nStandardInput=null\nStandardOutput=journal\nStandardError=journal\nTTYReset=no\nTTYVHangup=no\n' \
        > /run/systemd/system/tlania-firstboot.service.d/seam-no-tty.conf
    systemctl daemon-reload
    say "tlania-firstboot.service"
    timeout 900 systemctl start tlania-firstboot.service; s=$?
    journalctl -u tlania-firstboot.service --no-pager > "$OUT/firstboot.journal" 2>&1
    [ "$s" = 0 ] && ok "tlania-firstboot.service started and ended (rc 0)" || { bad "tlania-firstboot.service rc $s"; tail -n 30 "$OUT/firstboot.journal"; }
    [ -e /etc/tlania-firstboot.answers ] && bad "answers file still present" || ok "answers file consumed"
    for s in /var/lib/tlania-firstboot/pending /var/lib/tlania-firstboot/firewall-pending /installamp; do
        [ -e "$s" ] && bad "$s still present after first boot"
    done
    /usr/libexec/tlania-firstboot/tlania-firstboot --needed && bad "firstboot --needed still says there is work" || ok "nothing pending for first boot"
    for s in mariadb asterisk apache2 php8.4-fpm; do
        [ "$(systemctl is-active $s)" = active ] && ok "$s active" || bad "$s not active"
    done
    nft list table inet tlania > /dev/null 2>&1 && ok "nft table inet tlania loaded" || bad "no nft table inet tlania"
}

phase_gui() {
    local base=https://127.0.0.1 jar=$OUT/cookies.txt id code n=0 badn=0 body
    rm -f "$jar"
    curl -sk -c "$jar" -b "$jar" -o /dev/null "$base/index.php"
    # un inicio de sesión correcto responde 302 a index.php; -L lo sigue (GET) y la página no debe ser el formulario de inicio de sesión
    code=$(curl -skL -c "$jar" -b "$jar" -o "$OUT/login.html" -w '%{http_code}' \
        --data-urlencode input_user=admin --data-urlencode "input_pass=$APW" --data-urlencode submit_login=1 "$base/index.php")
    if [ "$code" = 200 ] && ! grep -q 'name="input_pass"' "$OUT/login.html"; then ok "admin login ($code)"
    else bad "admin login failed (HTTP $code)"; finish; fi
    : > "$OUT/gui-menus.txt"
    body=$(mktemp)
    for id in $(sqlite3 /var/www/db/menu.db 'select id from menu order by id'); do
        code=$(curl -sk -c "$jar" -b "$jar" -o "$body" -w '%{http_code}' "$base/index.php?menu=$id")
        n=$((n + 1))
        if [ "$code" != 200 ]; then badn=$((badn + 1)); echo "$id $code" >> "$OUT/gui-menus.txt"
        elif grep -q 'name="input_pass"' "$body"; then badn=$((badn + 1)); echo "$id $code login-form" >> "$OUT/gui-menus.txt"
        else echo "$id $code" >> "$OUT/gui-menus.txt"; fi
    done
    [ "$badn" = 0 ] && ok "all $n menu pages 200 and logged in" || { bad "$badn of $n menu pages not 200/logged in"; grep -v ' 200$' "$OUT/gui-menus.txt"; }
    code=$(curl -sk -c "$jar" -b "$jar" -o "$body" -w '%{http_code}' "$base/admin/config.php")
    cp "$body" "$OUT/admin-config.html"
    if [ "$code" = 200 ] && ! grep -qiE 'type="password"|name="password"' "$body"; then ok "/admin/config.php 200 without a separate login"
    else bad "/admin/config.php HTTP $code or login form"; fi
    code=$(curl -sk -o /dev/null -w '%{http_code}' "$base/admin/config.php?display=extensions")
    echo "note: /admin/config.php without a session answers $code"
    rm -f "$body"
}

dumps() { # DIR: volcados de menu.db y acl.db
    sqlite3 /var/www/db/menu.db .dump > "$1/menu.sql"; sqlite3 /var/www/db/acl.db .dump > "$1/acl.sql"
}

phase_onepass() {
    local m c t d1 d2 one=module
    [ -f "$OUT/module-sync.install.log" ] || { bad "no module-sync log from the install phase"; finish; }
    # líneas escritas durante la ejecución de instalación (el registro estaba vacío antes)
    cp "$OUT/module-sync.install.log" "$OUT/onepass.log"
    for m in $(modules); do
        c=$(awk -v p="$m" '$2 == p && ($3 == "install" || $3 == "update") && $4 == "ok"' "$OUT/onepass.log" | wc -l)
        t=$(awk -v p="$m" '$2 == p' "$OUT/onepass.log" | awk '{print $3 "=" $4}' | paste -sd, -)
        if [ "$c" = 1 ]; then ok "$m applied once ($t)"; else bad "$m applied $c times ($t)"; fi
    done
    [ "$(modules | wc -l)" -gt 0 ] || bad "no module records in /var/lib/tlania/modules"
    tlania-module-sync --check > "$OUT/check.txt" 2>&1; c=$?
    [ "$c" = 0 ] && ok "tlania-module-sync --check exits 0" || { bad "tlania-module-sync --check exits $c"; cat "$OUT/check.txt"; }
    one=$(modules | head -1)
    d1=$(mktemp -d); d2=$(mktemp -d); dumps "$d1"
    apt-get install -y --reinstall "$one" > "$OUT/reinstall.log" 2>&1 || bad "apt-get install --reinstall $one"
    dumps "$d2"
    if diff -r "$d1" "$d2" > "$OUT/reinstall.diff"; then ok "--reinstall $one: menu.db and acl.db identical"
    else bad "--reinstall $one changed menu.db/acl.db"; head -n 20 "$OUT/reinstall.diff"; fi
    rm -rf "$d1" "$d2"
}

phase_clash() {
    local repo=$1 f set=""
    for f in "$repo"/*.deb; do [ "$(dpkg-deb -f "$f" Package)" = tlania ] || set="$set $f"; done
    dpkg -i $set > "$OUT/dpkg-i.log" 2>&1 || echo "note: dpkg -i exit $? (see dpkg-i.log)"
    if grep -q 'trying to overwrite' "$OUT/dpkg-i.log"; then bad "dpkg -i of the whole set: trying to overwrite"; grep 'trying to overwrite' "$OUT/dpkg-i.log"
    else ok "dpkg -i of the whole set ($(echo $set | wc -w) files, metapackage left out): no 'trying to overwrite'"; fi
    grep -E 'returned error exit status|dependency problems' "$OUT/dpkg-i.log" && bad "dpkg -i of the whole set reported errors"
}

phase_snapshot() {
    local d=$OUT/snap/$1 f db
    rm -rf "$d"; mkdir -p "$d/sqlite" "$d/mysql"
    for f in /var/www/db/*.db; do sqlite3 "$f" .dump > "$d/sqlite/$(basename "$f").sql"; done
    cp "$d/sqlite/menu.db.sql" "$d/menus.sql"; cp "$d/sqlite/acl.db.sql" "$d/acl.sql"
    for db in $(mariadb -N -e 'show databases' | grep -vxE 'information_schema|performance_schema|sys|mysql'); do
        mariadb-dump --skip-dump-date --skip-extended-insert --order-by-primary --routines "$db" > "$d/mysql/$db.sql" 2>&1
    done
    mariadb -N -e "select user,host from mysql.user order by 1,2" > "$d/mysql/users.txt"
    systemctl list-unit-files --state=enabled --no-legend | awk '{print $1}' | sort > "$d/units-enabled.txt"
    systemctl list-units --state=active --no-legend --plain | awk '{print $1}' | grep -vE '^(session-|user@|run-|systemd-|dev-|sys-)' | sort > "$d/units-active.txt"
    nft list table inet tlania > "$d/nft.txt" 2>&1
    ls /var/lib/tlania/modules > "$d/module-state.txt"
    ok "snapshot $1: $(find "$d" -type f | wc -l) files"
}

phase_upgrade() {
    local repo=$1 p v
    set_source "$repo" || { bad "apt-get update with $repo"; finish; }
    [ -f "$SLOG" ] && wc -l < "$SLOG" > "$OUT/upgrade.slog-start"
    apt-get -y upgrade > "$OUT/upgrade.log" 2>&1 && ok "apt-get upgrade exits 0" || { bad "apt-get upgrade failed"; tail -n 30 "$OUT/upgrade.log"; }
    grep -qE 'kept back' "$OUT/upgrade.log" && bad "packages kept back" && sed -n '/kept back/,/^[0-9]/p' "$OUT/upgrade.log"
    while read -r p; do
        v=$(dpkg-query -W -f='${Version}' "$p")
        case $v in *+seam*) ;; *) bad "$p not upgraded ($v)" ;; esac
    done < "$OUT/pkgs.txt"
    ok "upgrade versions checked"
    # un conffile reemplazado por un symlink (logger.conf de tlaniaPBX) hizo que dpkg dejara *.dpkg-new
    local left
    left=$(find /etc -xdev \( -name '*.dpkg-new' -o -name '*.dpkg-dist' \) -printf '%p ' 2>/dev/null)
    [ -z "$left" ] && ok "no *.dpkg-new / *.dpkg-dist under /etc after the upgrade" || bad "left by the upgrade: $left"
    [ -f "$SLOG" ] && tail -n +"$(( $(cat "$OUT/upgrade.slog-start") + 1 ))" "$SLOG" > "$OUT/module-sync.upgrade.log"
    tlania-module-sync --check > "$OUT/check-upgrade.txt" 2>&1 && ok "--check 0 after upgrade" || bad "--check after upgrade: $(cat "$OUT/check-upgrade.txt")"
}

phase_purge_all() {
    apt-get purge -y --autoremove $(installed_tlania) > "$OUT/purge-all.log" 2>&1 && ok "apt-get purge --autoremove of the whole set exits 0" \
        || { bad "purge of the whole set failed"; tail -n 30 "$OUT/purge-all.log"; }
    grep -E 'returned error exit status|post-removal' "$OUT/purge-all.log" && bad "a maintainer script failed during purge"
    [ -z "$(installed_tlania)" ] && ok "no tlania package left" || bad "left: $(installed_tlania | xargs)"
    # apt purga en un orden propio; toda solicitud de purga de módulo se atiende de todos modos
    local left m on="" marks
    left=$(find /var/lib/tlania/modules -mindepth 1 -maxdepth 1 -printf '%f ' 2>/dev/null)
    [ -z "$left" ] && ok "D1: no module record, snapshot or purge request left in /var/lib/tlania/modules" \
        || bad "D1: left in /var/lib/tlania/modules: $left"
    # lo que tlania-framework activó en Apache y PHP se va con su purga (apache2 se queda)
    if command -v a2query > /dev/null; then
        for m in headers proxy proxy_fcgi rewrite socache_shmcb ssl; do
            a2query -q -m "$m" 2> /dev/null && on="$on $m"
        done
        [ -z "$on" ] && ok "D3: Apache modules of tlania-framework turned off" || bad "D3: still enabled:$on"
        marks=$(for m in headers proxy proxy_fcgi rewrite socache_shmcb ssl; do ls /var/lib/apache2/module/*/"$m" 2> /dev/null; done | xargs)
        [ -z "$marks" ] && ok "D3: no apache2 state marker of them" || bad "D3: markers left: $marks"
    fi
    marks=$(find /var/lib/php/modules /etc/php \( -name tlania -o -name tlania-timezone -o -name '*-tlania.ini' \
        -o -name '*-tlania-timezone.ini' \) -printf '%p ' 2> /dev/null)
    [ -z "$marks" ] && ok "D3: no PHP state of tlania/tlania-timezone" || bad "D3: PHP state left: $marks"
}

# Decisión en docs/release/updates.md ("Antes de la publicación"). Los errores de apt del
# archivo plano file: propio del seam (un "Read error ... Is a directory" transitorio que apt reintenta cuando sus
# listas ya existen) no son sobre tlania.sources: solo cuentan las otras líneas Err/E:.
apt_errors() { grep -E '^(Err|E):' | grep -v ' file:/'; }
phase_aptupdate() {
    local src=/etc/apt/sources.list.d/tlania.sources out rc got
    [ -f "$src" ] || { bad "$src installed (tlania-release)"; finish; }
    got=$(awk '/^Types:/ {t = $2} /^Suites:/ {s = $2} /^Enabled:/ {print t "/" s "=" $2}' "$src" | xargs)
    [ "$got" = "deb/tlania-13-testing=yes deb/tlania-13=no deb-src/tlania-13-testing=no" ] \
        && ok "shipped default: only tlania-13-testing enabled" || bad "tlania.sources channels: $got"
    out=$(apt-get update 2>&1); rc=$?
    echo "$out" > "$OUT/apt-update-installed.log"
    if [ "$rc" = 0 ] && [ -z "$(apt_errors <<< "$out")" ]; then
        ok "apt-get update exits 0 with the installed sources (repository published)"
        return
    fi
    echo "note: shipped sources: apt-get update exits $rc ($(apt_errors <<< "$out" | head -n 1)): repository not published yet"
    # la línea de updates.md para un sistema instalado antes de la publicación
    sed -i '/^Suites: tlania-13-testing$/,/^Enabled:/ s/^Enabled: yes/Enabled: no/' "$src"
    out=$(apt-get update 2>&1); rc=$?
    echo "$out" > "$OUT/apt-update-prepub.log"
    [ "$rc" = 0 ] && [ -z "$(apt_errors <<< "$out")" ] \
        && ok "apt-get update exits 0 with the installed sources after the pre-publication step" \
        || bad "apt-get update rc=$rc after the pre-publication step: $(apt_errors <<< "$out" | head -n 2 | xargs)"
}

phase_purge_order() {
    local how=$1 mods rest log=$OUT/purge-$1.log
    mods=$(for m in $(modules); do dpkg-query -W "$m" > /dev/null 2>&1 && echo "$m"; done | grep -vx tlania-framework | xargs)
    : > "$log"
    if [ "$how" = modules ]; then
        say "modules first: $mods"
        dpkg --purge --force-depends $mods >> "$log" 2>&1 || bad "dpkg --purge of the modules exits non-zero"
    else
        say "tlania-framework first"
        dpkg --purge --force-depends tlania-framework tlania-framework-themes-extra >> "$log" 2>&1 || bad "dpkg --purge tlania-framework exits non-zero"
        dpkg --purge --force-depends $mods >> "$log" 2>&1 || bad "dpkg --purge of the modules after the framework exits non-zero"
    fi
    rest=$(installed_tlania | xargs)
    apt-get purge -y --autoremove $rest >> "$log" 2>&1 || bad "apt-get purge of the rest ($rest) exits non-zero"
    if grep -E 'post-removal|returned error exit status|subprocess .* returned' "$log"; then bad "failed maintainer script ($how first)"
    else ok "purge $how first: no failed postrm"; fi
    [ -z "$(installed_tlania)" ] && ok "nothing tlania left installed" || bad "left: $(installed_tlania | xargs)"
    {
        echo "# remains after purge ($how first)"
        dpkg -l | awk '$1 == "rc" {print "rc " $2}'
        mariadb -N -e 'show databases' 2>/dev/null | grep -vxE 'information_schema|performance_schema|sys|mysql' | sed 's/^/mysql-db /'
        mariadb -N -e "select concat(user,'@',host) from mysql.user where user not in ('root','mysql','mariadb.sys','')" 2>/dev/null | sed 's/^/mysql-user /'
        for d in /var/www/db /var/www/html /var/lib/tlania /etc/tlania* /var/lib/asterisk /etc/asterisk /var/spool/asterisk /var/log/tlania /var/log/asterisk; do
            [ -e "$d" ] && echo "path $d ($(find "$d" 2>/dev/null | wc -l) entries)"
        done
        nft list table inet tlania > /dev/null 2>&1 && echo "nft table inet tlania still loaded"
        systemctl list-unit-files --no-legend 2>/dev/null | grep -iE 'tlania|asterisk' | sed 's/^/unit /'
    } > "$OUT/remains-$how.txt"
    cat "$OUT/remains-$how.txt"
}

[ "$(id -u)" = 0 ] || { bad "runs as root"; finish; }
[ -d /run/systemd/system ] || { bad "systemd is PID 1"; finish; }
phase=${1:-}; shift || true
case $phase in
    fslist) phase_fslist "${1:?NAME}" ;;
    install) phase_install "${1:?REPO}" ;;
    firstboot) phase_firstboot ;;
    gui) phase_gui ;;
    onepass) phase_onepass ;;
    clash) phase_clash "${1:?REPO}" ;;
    snapshot) phase_snapshot "${1:?NAME}" ;;
    upgrade) phase_upgrade "${1:?REPO}" ;;
    aptupdate) phase_aptupdate ;;
    purge-all) phase_purge_all ;;
    purge-order) phase_purge_order "${1:?modules|framework}" ;;
    *) sed -n '2,/^set /p' "$0" | sed '$d; s/^# \{0,1\}//' >&2; exit 2 ;;
esac
finish
