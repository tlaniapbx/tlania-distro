#!/bin/bash
# Runs inside the systemd AlmaLinux 10 container started by obsoletion_red.sh.
# Phases (argument 1):
#   install            install the Issabel RPMs of the VM baseline the way the VM was installed
#                      (install-el10/04..10), with MariaDB, Asterisk, install_amp, passwords,
#                      modules and the Issabel firewall active
#   snapshot NAME      write the comparable state to /out/snap/NAME/
#   stubs              build one "renamed" stub per installed issabel package (tlania-<x>,
#                      Obsoletes + Provides issabel-<x>, no payload: every old path is a %ghost,
#                      so the old files stay on disk and only scriptlet damage shows)
#   obsolete           dnf install the stubs (the obsoleting transaction)
#   erase "PKG ..."    dnf remove these packages (plain erase, T7.2 pin)
# Layout: /rpms (input RPMs), /t (this directory), /out (results), /stubs (built stubs).
set -u
OUT=/out
say() { echo "== $(date +%T) $*"; }

dbpw() { sed -n 's/^mysqlrootpwd=//p' /etc/issabel.conf 2>/dev/null | head -1; }

phase_install() {
    local PHP="php php-cli php-common php-enchant php-fpm php-gd php-intl php-ldap php-mbstring php-mysqlnd php-pdo php-pecl-imap php-pecl-zip php-process php-rlerdorf-geoip php-soap php-sodium php-xml php-pear"
    say "repositories: EPEL + CRB (image), Remi, module php:remi-8.5 (as install-el10/01)"
    dnf -y -q install https://rpms.remirepo.net/enterprise/remi-release-10.rpm > $OUT/dnf-remi.log 2>&1 || { echo "remi-release failed"; return 1; }
    dnf -y -q module enable php:remi-8.5 >> $OUT/dnf-remi.log 2>&1 || { echo "module enable failed"; return 1; }
    say "base: MariaDB 11.8, PHP 8.5, tlania-asterisk, framework, firstboot, config_helpers (04-base)"
    dnf -y install mariadb11.8-server $PHP /rpms/tlania-asterisk-*.rpm \
        /rpms/issabel-framework-*.rpm /rpms/issabel-firstboot-*.rpm /rpms/issabel-config_helpers-*.rpm \
        > $OUT/dnf-base.log 2>&1 || { echo "base install failed"; tail -20 $OUT/dnf-base.log; return 1; }
    systemctl enable --now mariadb asterisk php-fpm httpd > /dev/null 2>&1
    sleep 5; systemctl is-active mariadb asterisk php-fpm httpd | paste -sd' '
    say "issabelPBX with Asterisk and MariaDB running: %posttrans runs install_amp (05-issabelpbx)"
    dnf -y install /rpms/issabelPBX-*.rpm > $OUT/dnf-issabelpbx.log 2>&1 || { echo "issabelPBX install failed"; return 1; }
    grep -E 'perform installation|skipped|Generating AMP configs' $OUT/dnf-issabelpbx.log | head -5
    test -e /installamp && echo "WARNING: /installamp left (install_amp deferred)"
    say "passwords: issabel-admin-passwords --cli init (06-contrasenas)"
    ( umask 077; gen() { tr -dc 'A-Za-z0-9' < /dev/urandom | head -c 20; }
      export ISSABEL_MARIADB_PASSWORD=$(gen) ISSABEL_ADMIN_PASSWORD=$(gen)
      /usr/bin/issabel-admin-passwords --cli init > $OUT/passwords.log 2>&1; echo "passwords rc=$?" )
    systemctl --no-block start issabel-firstboot.service > /dev/null 2>&1 || :
    say "modules (07-modulos), one transaction"
    dnf -y install $(ls /rpms/issabel-*.rpm | grep -v -e issabel-framework -e issabel-firstboot -e issabel-config_helpers) \
        > $OUT/dnf-modules.log 2>&1 || { echo "modules install failed"; tail -20 $OUT/dnf-modules.log; return 1; }
    grep -iE 'warning|error' $OUT/dnf-modules.log | grep -v 'Header V' | head -10
    say "Issabel firewall active (10-firewall: the GUI action = fwconfig --load + tmp_execute flag)"
    systemctl disable --now firewalld > /dev/null 2>&1 || :
    /usr/bin/issabel-helper fwconfig --load > $OUT/fwconfig.log 2>&1; echo "fwconfig rc=$?"
    sqlite3 /var/www/db/iptables.db "update tmp_execute set first_time = 0, exec_in_sys = 1"
    systemctl start issabel-firewall fail2ban > /dev/null 2>&1 || :
    rpm -qa --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\n' 'issabel*' issabelPBX 'tlania*' | sort > $OUT/installed-issabel.txt
    wc -l < $OUT/installed-issabel.txt | sed 's/^/component packages installed: /'
}

phase_snapshot() {
    local S=$OUT/snap/$1 db t pw
    rm -rf "$S"; mkdir -p "$S/sqlite"
    pw=$(dbpw)
    # SQLite: list of files, per-table row counts, full dumps of menu and ACL
    ls /var/www/db/ > "$S/sqlite-files.txt" 2>&1
    # samples.db is excluded: the dashboard sampler cron writes it every few minutes (noise)
    for db in $(ls /var/www/db/*.db | grep -v '/samples\.db$'); do
        for t in $(sqlite3 "$db" "select name from sqlite_master where type='table' order by name"); do
            printf '%s\t%s\t%s\n' "$(basename "$db")" "$t" "$(sqlite3 "$db" "select count(*) from \"$t\"")"
        done
    done > "$S/sqlite-rowcounts.txt"
    sqlite3 /var/www/db/menu.db "select id, IdParent, Name from menu order by id" > "$S/menu-rows.txt" 2>&1
    for t in acl_resource acl_group_permission acl_user_permission acl_module_privileges acl_module_group_permissions acl_module_user_permissions; do
        sqlite3 /var/www/db/acl.db "select * from $t order by 1" 2>/dev/null | sed "s/^/$t|/"
    done > "$S/acl-rows.txt"
    # MariaDB: databases, tables with exact row counts
    export MYSQL_PWD="$pw"
    mariadb -uroot -N -e "show databases" > "$S/mariadb-databases.txt" 2>&1
    mariadb -uroot -N -e "select concat('select ''',table_schema,''',''',table_name,''',count(*) from \`',table_schema,'\`.\`',table_name,'\`;') from information_schema.tables where table_type='BASE TABLE' and table_schema not in ('mysql','information_schema','performance_schema','sys') order by 1" 2>/dev/null \
        | mariadb -uroot -N 2>/dev/null | sort > "$S/mariadb-rowcounts.txt"
    unset MYSQL_PWD
    # systemd, firewall, SELinux
    systemctl list-unit-files --state=enabled --no-legend 2>/dev/null | awk '{print $1}' | sort > "$S/units-enabled.txt"
    for u in issabel-firewall issabel-portknock fail2ban festival packetbl storage.path issabel-geoip-update.timer \
             issabel-firstboot amportal-reload asterisk mariadb httpd php-fpm prosody postfix cyrus-imapd tftp.socket; do
        printf '%s %s\n' "$u" "$(systemctl is-active "$u" 2>&1)"
    done > "$S/units-active.txt"
    nft list tables > "$S/nft-tables.txt" 2>&1
    nft list ruleset 2>/dev/null | grep -c . | sed 's/^/ruleset lines: /' >> "$S/nft-tables.txt"
    { selinuxenabled 2>/dev/null && echo "selinux: enabled" || echo "selinux: disabled (container on a non-SELinux host)"
      semodule -l 2>/dev/null | grep -i issabel; semanage fcontext -l -C 2>/dev/null | grep -E 'php-fpm|asterisk|f2b|tftpboot'; } > "$S/selinux.txt"
    # config lines the framework scriptlets patch and revert
    { grep -nE '^#?(User|Group) ' /etc/httpd/conf/httpd.conf
      grep -n 'session.save_path' /etc/httpd/conf.d/php.conf
      grep -nE '^(user|group|listen.acl_users) =|^php_value\[session.save_path\]' /etc/php-fpm.d/www.conf; } > "$S/config-lines.txt" 2>&1
    ls /etc/cron.d > "$S/cron.d.txt"
    # files (path + md5) under the trees the components own or write
    find /var/www /etc/asterisk /etc/issabel* /etc/fail2ban /etc/sudoers.d /usr/share/issabel /var/lib/asterisk/agi-bin \
        /var/lib/issabel* /var/spool/issabel-mysqldbscripts /etc/cron.d /etc/httpd/conf.d /etc/php-fpm.d \
        -xdev \( -type f -o -type l \) -print0 2>/dev/null | xargs -0 md5sum 2>/dev/null | awk '{print $2, $1}' | grep -v '^/var/www/db/samples\.db ' | sort > "$S/files.txt"
    ls /var/spool/issabel-mysqldbscripts/ > "$S/firstboot-spool.txt" 2>&1
    # modified %config files of the components (they become .rpmsave when their path is renamed)
    rpm -Va --nodeps --noscripts $(rpm -qa 'issabel*' issabelPBX) 2>/dev/null | awk '$2=="c" && $1 ~ /5/ {print $3}' | sort > "$S/config-modified.txt"
    find / -xdev \( -name '*.rpmsave' -o -name '*.rpmnew' \) 2>/dev/null | sort > "$S/rpmsave.txt"
    say "snapshot $1: $(wc -l < "$S/menu-rows.txt") menu rows, $(wc -l < "$S/acl-rows.txt") acl rows, $(wc -l < "$S/mariadb-databases.txt") databases, $(wc -l < "$S/units-enabled.txt") enabled units, $(wc -l < "$S/files.txt") files"
}

phase_stubs() {
    dnf -y -q install rpm-build python3 > /dev/null 2>&1
    rm -rf /stubs; mkdir -p /stubs ~/rpmbuild/SPECS
    python3 /t/make_stub_specs.py ~/rpmbuild/SPECS || return 1
    local s ok=0 bad=0
    for s in ~/rpmbuild/SPECS/*.spec; do
        if rpmbuild -bb "$s" > "$OUT/stub-build-$(basename "$s" .spec).log" 2>&1; then ok=$((ok+1)); else bad=$((bad+1)); echo "stub build FAIL $s"; fi
    done
    find ~/rpmbuild/RPMS -name '*.rpm' -exec cp {} /stubs/ \;
    say "stubs built: $ok ok, $bad failed"
}

phase_obsolete() {
    local t0=$(date +%s)
    dnf -y install /stubs/*.rpm > $OUT/dnf-obsolete.log 2>&1; local rc=$?
    say "obsoleting transaction rc=$rc in $(( $(date +%s) - t0 ))s"
    grep -E '^ *(Obsoleting|Installing|Removing|Upgrading)|Obsoleting' $OUT/dnf-obsolete.log | head -5
    rpm -qa --qf '%{NAME}-%{VERSION}-%{RELEASE}\n' 'issabel*' issabelPBX 'tlania*' | sort > $OUT/installed-after.txt
    return $rc
}

phase_erase() {
    local t0=$(date +%s)
    # shellcheck disable=SC2086
    dnf -y remove $1 > $OUT/dnf-erase.log 2>&1; local rc=$?
    say "erase of $1: rc=$rc in $(( $(date +%s) - t0 ))s"
    grep -E '^ *Erasing' $OUT/dnf-erase.log | head -10
    return $rc
}

case "${1:-}" in
    install) phase_install ;;
    snapshot) phase_snapshot "$2" ;;
    stubs) phase_stubs ;;
    obsolete) phase_obsolete ;;
    erase) phase_erase "$2" ;;
    *) echo "usage: $0 install|snapshot NAME|stubs|obsolete|erase PKGS"; exit 2 ;;
esac
