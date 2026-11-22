# Inventario de supuestos EL/RPM en los repositorios de Tlania (2026-11-21)

Fuente: exploración de solo lectura sobre los 22 repositorios en la rama `tlania` (entrada del plan v3, D22). Las rutas son relativas a la raíz del espacio de trabajo.

Exclusiones: `.git`, los árboles heredados `build/2.5|4.0|5.0|6.0`, pear, Smarty, `*/vendor/`, jquery, los archivos `.lang/.po` y `%changelog`.

Tipos usados abajo: **pkg** = scriptlet o cabecera de la spec, **run** = se ejecuta en el sistema instalado, **test**, **doc**, **ci**, **iso/docker** = instalador o pila de pruebas.

**Visión general:** el código PHP de la GUI y de AGI es en su mayoría portable. La mayor parte de los supuestos de EL está en los scriptlets de las specs, una docena de helpers de root y drop-ins de configuración, el instalador, la CI y las ~25 pruebas que comprueban el empaquetado. Debian 13 ayuda en tres puntos: trae PHP 8.4, MariaDB 11.8 y sox/mpg123/flite en main, así que desaparecen los malabarismos con AppStream/EPEL/Remi.

---

## 1. Gestor de paquetes en tiempo de ejecución

| repo | coincidencias (tipo) |
|---|---|
| tlania-system | 86 (run 21, pkg 6, test 44) |
| tlania-framework | 50 (run 6, pkg 9, test 21) |
| tlaniaPBX | 162 (run 6, sobre todo doc/test) |
| tlania-release | 38 (pkg 10, run 3) |
| tlania-distro | 840 (iso 88, docker 170, doc 484) |
| los otros 15 componentes | 19–26 cada uno: la misma línea `rpm -q` en `%pre` (una en la mayoría de las specs) más la CI y la prueba compartida `no_issabel` |

Puntos clave:
- `tlania-system/setup/usr/share/tlania/privileged/ryum:38` ejecuta `/usr/bin/dnf` para check-update, list, install y update.
- `.../privileged/betachannel:34` ejecuta `dnf config-manager --set-enabled|--set-disabled`. La GUI lo llama desde `tlania-system/modules/betachannel/libs/TlaniaBetaChannel.class.php:37-47`.
- `.../privileged/repoconfig:27` edita `/etc/yum.repos.d/`. Ni ryum ni repoconfig tienen llamador en la GUI; solo los usan las pruebas.
- `tlania-system/modules/backup_restore/index.php:800` usa `rpm -q --queryformat` para registrar las versiones de los paquetes en las copias de seguridad. `.../privileged/hardware_detector:155` ejecuta `rpm -q mISDN`.
- `tlania-framework/framework/html/modules/_tlaniautils/libs/tlaniautils.lib.php:67` ejecuta `rpm -qa` para el panel "Acerca de / versiones" (clases de paquetes en :55-65).
- `tlania-framework/framework/html/libs/misc.lib.php:659` gestiona la recuperación de bases de datos `.rpmsave`.
- `tlania-framework/tlania-framework.spec`:
  - `:180,255-259` instalan `tlania-add-yum-exclude`, borran `elastix.repo` y editan `CentOS-Base.repo`.
  - `:280` `rpm -q tlania` decide entre instalación y actualización para dbprocess.
- El `%pre` de cada spec de módulo escribe `rpm -q --queryformat … > preversion_<mod>.info`, por ejemplo `tlania-pbx.spec:127` y `tlania-system.spec:133`.
- `tlaniaPBX/framework/amp_conf/htdocs/admin/page.modules.php:15,1235` y `libtlaniapbx.install.php:1387` muestran el texto "modules are updated with dnf".
- `tlania-release/src/tlania.repo:8-29` usa `$releasever`, una baseurl `el10` y una clave de `/etc/pki/rpm-gpg`.

## 2. Nombres de servicios y unidades

| repo | run | pkg | test |
|---|---|---|---|
| tlania-system | 52 | 7 | 58 |
| tlania-firstboot | 34 | 3 | 52 |
| tlaniaPBX | 30 | 7 | 38 |
| tlania-framework | 27 | 42 | 13 |
| tlania-security | 24 | – | 61 |
| tlania-pbx | 11 | 8 | 1 |
| tlania-email_admin | 9 | 9 | 35 |
| tlania-endpointconfig2 | 7 | 5 | 8 |

Puntos clave:
- `tlania-system/.../privileged/rchkconfig:39-49` tiene un mapa fijo que incluye `'httpd' => 'httpd.service'` y `'mysqld' => 'mariadb.service'`.
- `tlania-framework/additionals/etc/sudoers` permite `/sbin/service generic-cloexec …` y `/sbin/service tlaniadialer …`. Esto necesita `initscripts-service`, que la spec del framework trae (`tlania-framework.spec:15`).
- `tlania-system/.../privileged/dhcpconfig:47` usa `kea-dhcp4.service`. La unidad de Debian es `kea-dhcp4-server.service`.
- `tlania-system/setup/paloSantoNetwork.class.php:33` y el helper netconfig usan `nmcli`, y la spec requiere NetworkManager (`tlania-system.spec:58-59`). Un servidor Debian instalado con netinst usa ifupdown por defecto.
- `tlania-firstboot/generate_self_signed.sh:30` ejecuta `systemctl restart httpd`. `tlania-firstboot/tlania-firstboot.service:13-14` y `tlania-asterisk/sources/asterisk.service:3` se ordenan después de `mariadb.service`.
- `tlania-endpointconfig2.spec`: `tftp.socket`/`tftp.service` y un drop-in `setup/etc/systemd/tftp.service.d/`. Debian usa tftpd-hpa con `/etc/default/tftpd-hpa`.
- `tlania-pbx.spec:30,156-159` requiere vsftpd y edita `/etc/vsftpd/vsftpd.conf` (Debian: `/etc/vsftpd.conf`). `tlania-pbx/setup/etc/systemd/system/festival.service` es una unidad propia.
- `tlania-security/.../privileged/fwconfig:1140-1152` comprueba y desactiva `firewalld.service`.
- `tlania-framework.spec:250-251,370-371` habilita mariadb, httpd y php-fpm.

## 3. Rutas que cambian en Debian

| repo | run | pkg | test |
|---|---|---|---|
| tlania-framework | 11 | 39 | 15 |
| tlaniaPBX | 27 | 4 | 44 |
| tlania-system | 19 | – | 9 |
| tlania-endpointconfig2 | 8 | 18 | 7 |
| tlania-firstboot | 14 | 2 | 6 |
| tlania-security | 13 | 1 | 17 |
| tlania-email_admin | 4 | 2 | 9 |
| tlania-prosody-auth | 4 | – | 4 |
| tlania-packetbl | 3 | 2 | 2 |
| tlania-geoip | 2 | 2 | 6 |
| tlania-storage | 1 | 1 | 4 |

Puntos clave:
- **Configuración de httpd:** archivos instalados en `/etc/httpd/conf.d/` por framework (`tlania.conf`, `tlania-htaccess.conf`), pbx (`wstunnel-asterisk.conf`), email_admin (`zz-tlania-webmail.conf`) y endpointconfig2. Debian necesita `/etc/apache2/conf-available` más `a2enconf`.
- **Configuración de PHP:** `/etc/php.d/tlania.ini` y `timezone.ini` (`tlania-framework.spec:142,154,327,355`; `tlania-system/.../privileged/dateconfig:51`). El pool de php-fpm `/etc/php-fpm.d/www.conf` se edita con sed (`tlania-framework.spec:364-368,428-431`). Debian: `/etc/php/8.4/{fpm,cli}/conf.d`, `/etc/php/8.4/fpm/pool.d/www.conf`.
- **TLS:**
  - `/etc/pki/tls/{certs,private}/localhost.*` en `tlania-firstboot/generate_self_signed.sh:6-17` y `tlania-security/.../privileged/ssl_certbot:48-54`. ssl_certbot también apunta a `/etc/httpd/conf.d/ssl.conf`, y `sec_letsencrypt/index.php:39` lee ese mismo archivo.
  - `/etc/pki/prosody/tlania.*` en `tlania-prosody-auth/setup/etc/prosody/conf.d/tlania.cfg.lua:16-17`.
  - `/etc/pki/rpm-gpg` en tlania-release.
- **`/usr/libexec`:** tlaniapbx (`tlaniaPBX/framework/install_amp:24`), `tlania-firstboot.service:20-21`, `tlania-f2b-nft`, el lanzador de portknock, geoip y storage. La política de Debian prefiere `/usr/lib/<pkg>`, pero la ruta funciona tal cual.
- **`/usr/lib64/asterisk/modules`:** `tlania-system/.../backupengine:2804`, `tlania-firstboot/tlania-admin-passwords:1420`, `tlania-security/.../anonymoussip:48`, `tlania-asterisk.spec:4,154`. Varios de ellos recurren a `/usr/lib` como alternativa. `libtlaniapbx.install.php:1476,1484` busca `libmaodbc.so` y la ruta del socket de MariaDB.
- **SASL y Cyrus:** `/etc/sasl2/sasldb2` en `tlania-email_admin/.../privileged/email_account:215`, `imapd.settings:22` y `backupengine:270,2984`. El valor por defecto de Debian es `/etc/sasldb2`. Los datos de Cyrus en `/var/spool/imap` y `/var/lib/imap` (`backupengine:297`) están en `/var/spool/cyrus` y `/var/lib/cyrus` en Debian.
- **Otros:**
  - `/etc/sysconfig/packetbl` (`packetbl.service:9`; spec :80) y `/etc/sysconfig/clock` (`backupengine:1575`).
  - `/tftpboot` (spec de endpointconfig2 :111-165; Debian usa `/srv/tftp`).
  - `/var/lib/php/session-asterisk` (`tlania-framework.spec:109`).
  - `/var/log/httpd/error_log` (`tlaniaPBX/framework/amp_conf/bin/tlaniapbx_engine:859`).
  - `/etc/init.d/generic-cloexec` y `/etc/init.d/dahdi` (`tlaniaPBX/dahdiconfig/install.php:182`).
- Sin coincidencias para `/etc/locale.conf` ni `/etc/vconsole.conf`. La hora se gestiona con `timedatectl` (11 coincidencias en tlania-system) y `/etc/localtime`, que también existen en Debian.

## 4. Usuarios y grupos

- La pila web se ejecuta como `asterisk`. La spec del framework elimina con sed `User/Group apache` de `httpd.conf` (`tlania-framework.spec:263-264`) y fija en el pool de php-fpm `user/group = asterisk` con `listen.acl_users = asterisk,apache` (`:365-366`). `additionals/etc/httpd/conf.d/tlania.conf` fija `User asterisk / Group asterisk`.
- **Grupo `apache`** (Debian: `www-data`):
  - `tlania-asterisk.spec:201-205` y `%triggerin -- httpd-filesystem` (:226) añaden asterisk al grupo apache.
  - `tlania-email_admin/setup/usr/lib/tlania-email/tlania-webmail-config:96,149,179` ejecuta `chown root:apache` y `usermod -a -G apache`.
  - `tlaniaPBX/.../tlaniapbx_conf.class.php:62-63` usa apache como valor por defecto de `AMPDEVUSER/GROUP`.
- **Grupo `mail`:** `tlania-firstboot/tlania-admin-passwords:590` ejecuta `chgrp sasldb mail`; el archivo sysusers de correo añade postfix a mail. Cyrus se ejecuta como `cyrus:mail` (backupengine:297).
- **Usuario asterisk:** se crea con `useradd` en `tlania-framework.spec:%pre` (L210-230). `tlania-asterisk/sources/asterisk.sysusers:5` tiene un uid fijo 990.
- **wheel:** solo en el kickstart de pruebas (`tlania-distro/iso/test-install.sh:91`).
- Los nombres de grupo de jails de fail2ban `'apache'` y `'cyrus'` (`tlania-security/setup/installer.php:118`, `TlaniaF2Bservice.class.php:25`) son etiquetas, no usuarios.

## 5. SELinux (sustituir por AppArmor, o eliminar)

| repo | pkg | run | test |
|---|---|---|---|
| tlania-framework | 18 | 1 | 10 |
| tlania-endpointconfig2 | 8 | – | 5 |
| tlania-storage | – | 5 | 8 |
| tlania-system | 1 | 4 | 2 |
| tlania-asterisk | 4 | – | 1 |
| tlaniaPBX | – | 2 | 11 |
| tlania-email_admin | – | 1 | – |

Qué protege cada pieza:
- **`tlania-framework/additionals/usr/share/tlania/selinux/tlania.cil`**, cargado por `tlania-framework.spec:335-345` y eliminado en :415-425:
  - permite que `httpd_t` se conecte a php-fpm ejecutándose como `unconfined_service_t`;
  - permite que prosody lea `httpd_sys_content_t`;
  - define un tipo `tlania_f2b_exec_t` para que fail2ban pueda ejecutar `/usr/libexec/tlania-f2b-nft` sin confinar;
  - reetiqueta `/usr/bin/php-fpm` y `/usr/bin/asterisk` como `bin_t`, de modo que ambos se ejecutan sin confinar.
- `tlania-endpointconfig2.spec:161-165,195-196` asigna `tftpdir_rw_t` a `/tftpboot`.
- `tlania-asterisk.spec:218-221` ejecuta `restorecon` sobre los directorios de Asterisk.
- Llamadas a `restorecon` en tiempo de ejecución tras reescribir archivos: `tlania-system/.../netconfig:492`, `tlania-storage/.../storage:180,235,266`, `tlania-webmail-config:99`.
- `tlaniaPBX/framework/install_amp:1621` comprueba `getenforce`.
- `tlania-distro/iso/lib/guest-checks.sh:15,65` exige Enforcing y cero AVC.

En Debian, los perfiles de AppArmor de serie no confinan apache2, php-fpm ni asterisk, así que la mayor parte de esto pasa a no hacer nada, protegido con `command -v`. fail2ban y prosody tampoco tienen un perfil en enforce por defecto.

## 6. Scriptlets de las specs → scripts del mantenedor

| spec | scriptlets | acciones |
|---|---|---|
| framework | pre L210, post L240 (112 líneas), preun L415 | pre: preversión con `rpm -q`, `groupadd`/`useradd asterisk`. post: habilitar mariadb/httpd, limpieza de repos yum, sed sobre `httpd.conf`, `php.conf`, `www.conf` y `tlania.ini`, clave aleatoria de pbxapi, instalación/actualización con `tlania-dbprocess`, fila de versión en `sqlite3`, carga de SELinux, ini de zona horaria de PHP mediante timedatectl, reinicio de httpd, reubicación de sesiones, `tlania-menumerge`, `tlania-admin-passwords --ensure-jwt-secret`. preun: revierte los sed, elimina SELinux, borrado con dbprocess |
| tlaniaPBX | pretrans (Lua) L92, post, posttrans L115 | Lua borra el antiguo archivo de `/etc/cron.hourly`; posttrans ejecuta `install_amp` si Asterisk y MariaDB están en marcha, si no crea `/installamp`; después `sip2pjsip --upgrade` y los hooks posteriores a la instalación |
| firstboot | post L75, preun, postun, posttrans | habilita `tlania-firstboot` y `amportal-reload`, marcador `pending`, deja SQL de compatibilidad en el spool inspeccionando `/var/lib/mysql`, `cyrususerpwd` en `/etc/tlania.conf`; posttrans elimina el root remoto |
| security | pre, post L143, preun, postun | menumerge, dbprocess, `installer.php` como asterisk, chown/cuarentena de `jail.d`, limpieza de jail.local, anonymoussip, certificado asterisk de ssl_certbot, habilita tlania-firewall, portknock, fail2ban, recarga de fwconfig, `fb_client migrate` |
| email_admin | pre, post L139, triggerin roundcubemail, preun | `systemd-sysusers`, menumerge, dbprocess, `installer.php`, `tlania-email-config install/upgrade` (edita `main.cf`, `imapd.conf`, `cyrus.conf`; mapas lmdb; sasldb), habilita cyrus-imapd, postfix, rsyslog, `tlania-webmail-config` |
| pbx | pre, post L130, preun, postun | menumerge, dbprocess, installer.php, recarga del dialplan, sed de vsftpd, `tlania-menuremove`, desactiva festival |
| endpointconfig2 | pre, post L133, preun, postun | menumerge, dbprocess, semanage `/tftpboot`, habilita `tftp.socket`, recarga httpd |
| system, reports, agenda | pre, post, preun | preversión con `rpm -q`, menumerge, dbprocess (system además inicializa `/etc/dahdi/genconf_parameters` en L151) |
| control-panel, my_extension, extras, storage | post, preun | menumerge, más installer.php o systemctl |
| prosody-auth | post L53, postun | `Include conf.d` en `prosody.cfg.lua`, certificado autofirmado en `/etc/pki/prosody`, roster, habilita prosody |
| packetbl | post, preun, postun (`%systemd_*`) | limpieza de jail.local, RBL desactivado, sed sobre `/etc/sysconfig/packetbl`, recarga de fail2ban |
| geoip | post, preun, postun | systemctl (temporizador) |
| asterisk | pre, post, triggerin httpd-filesystem, preun, postun | sysusers, tmpfiles, restorecon, añadir al grupo apache |
| release | `tlania` pre/posttrans | marcador de primera instalación en `/var/lib/rpm-state`, luego `systemctl preset asterisk` |
| portknock, config_helpers | ninguno / vacío | – |

Un patrón que hay que tener en cuenta: las comprobaciones `$1 -eq 1/2` más `preversion.info` corresponden al `configure` de Debian con `$2` = versión anterior, así que `preinst` no necesita guardar la versión.

Requires distintos que necesitan nombres de Debian (* = solo Recommends):

| Nombre RPM | Nombre Debian (verificar) |
|---|---|
| httpd, mod_ssl | apache2 (mod_ssl forma parte de él) |
| php, php-fpm, php-cli, php-pdo, php-mysqlnd, php-xml, php-gd, php-mbstring, php-soap, php-process, php-curl* | nombres php8.4-*; `php-process` no tiene paquete, está integrado en php8.4-cli/fpm |
| php-pear | php-pear |
| php-pecl-imap* | sin equivalente: `php8.4-imap` no existe en Debian (verificado en research §2); los llamadores dejan de usar `imap_*` (T14.4) |
| php-pecl-geoip* | ninguno |
| php-simplepie* | php-simplepie |
| mariadb-server(-any), mariadb-any, `/usr/bin/mysql` | mariadb-server, mariadb-client |
| mariadb-connector-odbc, unixODBC | odbc-mariadb, unixodbc |
| cronie | cron |
| chrony, at, kea, NetworkManager | iguales; kea-dhcp4-server para DHCP |
| nftables | nftables |
| fail2ban-server, fail2ban-sendmail | fail2ban |
| cyrus-imapd, cyrus-imapd-utils | cyrus-imapd, cyrus-admin |
| cyrus-sasl, cyrus-sasl-plain, `/usr/sbin/saslpasswd2` | sasl2-bin, libsasl2-modules |
| postfix, postfix-lmdb, rsyslog, roundcubemail*, spamassassin* | postfix, postfix-lmdb, rsyslog, roundcube, spamassassin |
| prosody, lua-dbi | prosody, lua-dbi-mysql |
| vsftpd, tftp-server | vsftpd, tftpd-hpa |
| sox, mpg123, flite*, festival*, picotts*, ghostscript*, libtiff-tools* | sox, mpg123, flite, festival, libttspico-utils, ghostscript, libtiff-tools |
| certbot*, python3-certbot-apache* | certbot, python3-certbot-apache |
| python3-daemon, python3-mysqlclient, python3-paramiko, python3-tempita | python3-daemon, python3-mysqldb, python3-paramiko, python3-tempita |
| perl-libwww-perl, perl-LWP-Protocol-https, perl-URI, perl-Digest-MD5, perl(…)* | libwww-perl, liblwp-protocol-https-perl, liburi-perl, perl, los lib*-perl correspondientes |
| sudo, dialog, sqlite, cracklib, kbd, hdparm, lshw, parted, dosfstools, e2fsprogs, rsync, nmap, GeoIP* | nombres parecidos (sqlite → sqlite3, cracklib → cracklib-runtime) |
| procps-ng, iproute, iputils, shadow-utils, util-linux, coreutils, device-mapper, systemd-udev, liberation-sans-fonts | procps, iproute2, iputils-ping, passwd, util-linux, coreutils, dmsetup, udev, fonts-liberation |
| policycoreutils(-python-utils) | eliminar |
| chkconfig, initscripts-service, rpm, dnf, dnf-plugins-core, epel-release | eliminar o sustituir por apt / init-system-helpers |

BuildRequires (asterisk, packetbl, portknock, geoip): los paquetes `*-dev` correspondientes. Tener en cuenta `libnetfilter-queue-dev`, `libldns-dev`, `libdotconf-dev`, `libspandsp-dev`, `liburiparser-dev`, `libsrtp2-dev`, y `systemd-rpm-macros` → `dh-sequence`/debhelper.

## 7. Firewall, red y logs

- **Solo nftables**, sin iptables en tiempo de ejecución (tlania-security run 92, pkg 10, test 128): tabla `inet tlania` construida por `.../privileged/fwconfig`, `tlania-firewall.service`, la acción de fail2ban `setup/etc/fail2ban/action.d/nftables-tlania.conf` → `/usr/libexec/tlania-f2b-nft`. packetbl añade una chain nfqueue (`packetbl.service:13-17`, `modprobe nfnetlink_queue`). El nombre SQLite `iptables.db` es una etiqueta heredada.
- **Traspaso desde firewalld:** `tlania-firstboot/tlania-firstboot:17-22,113-139` instala una tabla de protección, carga las reglas y luego desactiva firewalld. El kickstart habilita firewalld (`tlania.ks:23`) y netinstall usa `firewall-cmd` (`tlania-netinstall.sh:173-175`). Debian 13 no trae firewalld por defecto, así que la mayor parte de esta lógica puede desaparecer.
- **Port knock:** `tlania-portknock/udp-portknock.c` (libpcap, registra en `/var/log/udp-portknock.log`), arrancado por `tlania-security/setup/usr/libexec/tlania-portknock-launcher` a partir de `iptables.db`.
- **fail2ban** `setup/etc/fail2ban/jail.d/tlania.conf`: las jails de Tlania (asterisk, asterisk-ami, tlania-gui) usan `/var/log/asterisk/messages` y `/var/log/tlania/audit.log`. Las jails `sshd`, `postfix`, `postfix-sasl` y `apache-*` no fijan `logpath` y dependen del archivo de rutas de la distribución de fail2ban (`paths-fedora.conf` aquí; en trixie sshd se lee de journald por `jail.d/defaults-debian.conf`, observado en S-F2B). El valor por defecto de Debian debería funcionar, pero hay que volver a probar las jails sshd y postfix.
- **Las estadísticas de correo** leen `/var/log/maillog` (`tlania-email_admin/setup/usr/share/tlania/email/postfix_stats.php:54`; spec :49). Debian 13 no trae rsyslog por defecto y usa `mail.log` cuando rsyslog está instalado. `/var/log/secure` y `/var/log/messages` no tienen coincidencias en tiempo de ejecución.

## 8. DAHDI y hardware de telefonía

tlaniaPBX tiene 222 coincidencias en tiempo de ejecución (módulo `dahdiconfig/`: `/etc/dahdi/system.conf`, `/etc/modprobe.d/dahdi.conf`, `/etc/init.d/dahdi` en `install.php:182-230`) y lleva `tlaniaPBX/patches/dahdi-3.4.0-modern-kernels/` (parches del kernel, incluido uno para EL10). tlania-system tiene 102: `.../privileged/dahdiconfig:39`, `hardware_detector` (`rpm -q mISDN`), `/usr/sbin/switch_wanpipe_media`, backupengine y el applet TelephonyHardware del panel. `tlania-framework.spec:44-50` declara conflicto con `kernel-module-dahdi/wanpipe`. En EL10, DAHDI es opcional y no está empaquetado (`tlania-system.spec:89,148-153`). Debian entrega DAHDI como paquetes DKMS (`dahdi-dkms`, `dahdi`), así que podría pasar a estar soportado, pero hay que comprobarlo.

## 9. Detección del sistema operativo y cadenas de versión

- `tlania-framework/framework/html/libs/misc.lib.php:312-321` lee `/etc/centos-release` o `/etc/redhat-release` para elegir el tema. En Debian no existe ninguno, así que `$output` queda sin definir (aviso de PHP).
- `_tlaniautils/libs/tlaniautils.lib.php:31` analiza redhat-release; `tlaniaPBX/dashboard/phpsysinfo/distros.ini` es genérico.
- Condicionales de las specs: `%if 0%{?rhel}` en `tlania-framework.spec:13` y `tlania-firstboot.spec:3`.
- `tlania-release.spec:3-4` deja `/etc/os-release` intacto a propósito y escribe `/etc/tlania-release` y `/etc/dnf/vars/tlaniarelease`.
- Supuestos de x86_64: `tlania-admin-passwords:1420`, los nombres de la ISO, los globs `.el10.` en `iso/fetch-rpms.sh:54-57`. Sin `lsb_release` y sin análisis de os-release en tiempo de ejecución.

## 10. Instalador y primer arranque

- **tlania-firstboot:** una unidad systemd en tty1 con `ExecCondition --needed` y tres marcadores (`pending`, `firewall-pending`, `/installamp`).
  1. `tlania-admin-passwords` ejecuta el `install_amp` diferido y fija las contraseñas de root de MariaDB y de admin, con diálogos o desde `/etc/tlania-firstboot.answers` (0600).
  2. Cambia firewalld por la tabla de nftables.
  3. `generate_self_signed.sh` escribe el certificado localhost de `/etc/pki/tls` y reinicia httpd.
  4. `amportal-reload.service`.
- **ISO (`tlania-distro/iso`):** `build-iso.sh` se ejecuta en un contenedor AlmaLinux. Verifica la ISO de arranque, firma los RPM de Tlania, resuelve el cierre de dependencias con `dnf --installroot` (@minimal-environment + grupo tlania + `lists/installer-packages.list` + `pinned-packages.list` con php8.4 y mariadb11.8), comprueba las firmas de los proveedores (AlmaLinux, EPEL, Tlania), ejecuta `createrepo_c` con comps y construye con `mkksiso` más un updates.img para la marca. `tlania.ks` fija el locale (es_MX, teclado latam), `selinux --enforcing`, los puertos de firewalld, los servicios habilitados (L24) y, en `%post`, fija `excludepkgs=php*-8.3.*` y habilita CRB. `test-install.sh` y `lib/guest-checks.sh` hacen instalaciones en QEMU y comprobaciones por SSH. Equivalentes en Debian: simple-cdd/debian-cd con preseed, `reprepro`/`aptly`, pinning de apt.
- **netinstall/tlania-netinstall.sh:** comprueba AlmaLinux 10, x86_64 y root; importa la clave fijada; habilita EPEL y CRB; instala tlania-release, el grupo tlania y php8.4; fija PHP; habilita servicios; abre puertos de firewalld.
- **tlania-release:** `tlania.repo`, `RPM-GPG-KEY-Tlania`, issue/motd, marca, `90-tlania.preset` (`enable asterisk.service`) y el metapaquete `tlania`, que requiere el conjunto completo de componentes y `epel-release`. Debian: un archivo en `sources.list.d` con `signed-by` y un paquete de anillo de claves, un metapaquete y `deb-systemd-helper` en lugar de presets.

## 11. CI

- **`.github/workflows/el10.yml`:** contenedor privilegiado `almalinux:10`, matriz de PHP `appstream-8.4` y `remi-8.5`, descarga los repositorios hermanos con claves de despliegue.
- **`.github/ci/el10.sh`:** instala EPEL, CRB y Remi; `dnf builddep`; empaqueta el árbol en un tarball; `rpmbuild -bb`; ejecuta `*_test.php|sh`, `check-*.sh`, `test_*.py` y `*_test.lua` como el usuario `ci`, salvo las entradas de `asroot`.
- **Archivos por repositorio:**
  - deps: control-panel `nodejs`, endpointconfig2 `python3-tempita`, framework y tlaniaPBX `logrotate`, prosody-auth `lua`, system `php-pear`.
  - skip: solo tlaniaPBX (`tests/real-server/`, `tests/sipp/`).
  - asroot: framework `tests/logrotate_test.sh`, tlaniaPBX `framework/tests/dahdiconfig_hook_test.sh`.
  - asterisk y release usan `build.sh` en su lugar.

Pruebas que comprueban detalles de RPM/EL (archivos de prueba con coincidencias / total de archivos de prueba):

| repo | cantidad | archivos principales |
|---|---|---|
| tlaniaPBX | 14/82 | `tests/upgrade/rpm_upgrade_test.sh`, `install_amp_posttrans_test.sh` |
| framework | 11/30 | `selinux_policy_test.sh`, `etc_files_owned_test.sh`, `php_timezone_test.sh`, `no_el8_repos_test.sh` |
| system | 5/16 | `packaging_test.sh`, `time_maint_test.php` (repoconfig) |
| reports, pbx, security, firstboot | 4 cada uno | `*packaging_test.sh` |
| email_admin, agenda, control-panel, storage | 3 cada uno | `*packaging_test.sh` |
| asterisk | 2 | `rpm_metadata_test.sh` |
| release | 1 | `rpm_test.sh` |
| packetbl, portknock | 2 cada uno | `check_spec.sh`, `check-packaging.sh` |

El resto de los componentes tiene 2 cada uno (prueba de empaquetado más `no_external_endpoints`). La mayoría lee directamente el texto de la `.spec`: fijaciones de Release, Requires, contenido de `%post`.

## 12. Pila de pruebas Docker

`tlania-distro/docker/base/Dockerfile`:
- construye `FROM almalinux/10-init` (systemd como PID 1, `CMD /sbin/init`) e instala EPEL, CRB y, opcionalmente, PHP de Remi más `mariadb11.8`;
- crea el usuario `asterisk` (uid/gid 5000);
- modifica con sed `httpd.conf` y `/etc/php-fpm.d/www.conf`;
- habilita httpd, php-fpm y mariadb.

Cada capa (framework, tlaniapbx, pbxmodule, …) tiene una etapa `rpmbuild` y luego `dnf install` de los RPM noarch (pbxmodule usa `tsflags=noscripts`), más unidades de primer arranque `tlania-*-init.service`, y enmascara `dnf-makecache.timer`. La imagen de asterisk se construye con `--libdir=/usr/lib64`.

## Código compilado frente a noarch

- **Compilados (sin BuildArch: noarch):**
  - `tlania-asterisk` (paquete principal; sounds y moh son noarch);
  - `tlania-packetbl` (`packetbl.c`, `pbl_core.c`, autotools; necesita libnetfilter_queue y ldns);
  - `tlania-portknock` (`udp-portknock.c`, libpcap);
  - `tlania-geoip` (libGeoIP incluido de `geoip-api-c-main` porque EL10 no trae ninguno; `gcc-c++`).
- **Solo noarch:** las otras 17 specs.

## RPM de terceros procedentes de EPEL

`iso/lists/` no nombra directamente ningún paquete de EPEL; llegan mediante Requires. Tomados de `tlania-distro/docs/baseline/vm-2026-11/closure.txt` (56 paquetes de EPEL), los que hay que comprobar en Debian:
- **Existe, con otro nombre:** `python3-mysqlclient` (→ python3-mysqldb), `roundcubemail` (→ roundcube), `fail2ban-server`/`fail2ban-sendmail`/`fail2ban-selinux` (→ fail2ban), `lua-dbi` (→ lua-dbi-mysql), `php8.4-sodium` (integrado en PHP en Debian), `spandsp` (→ libspandsp2), `libdb`, `pie`.
- **Mismo nombre, disponible:** prosody, certbot y python3-certbot-apache, flite, sox, spamassassin, python3-daemon/paramiko/tempita, composer, uriparser.
- **No existe en EL10 (hoy viene de Remi), puede faltar en Debian:** GeoIP / libGeoIP 1.6 (las notas del cierre dicen que EL10 no trae ninguno) y `php-pecl-geoip`.

---

## Los 15 riesgos principales de la migración (de mayor a menor esfuerzo/riesgo)

1. **Reescribir cada scriptlet de las specs como scripts del mantenedor** (solo el %post del framework tiene 112 líneas; dbprocess/menumerge/installer.php en 12 specs; pretrans en Lua y posttrans con install_amp). Evidencia: `tlania-framework.spec:240-414`, `tlaniaPBX.spec:92-175`.
2. **Organización de la pila web:** conf-available/a2enconf de apache2, sed del pool de php8.4-fpm, ini en `/etc/php/8.4`, grupo `www-data` frente a `apache`. Evidencia: `tlania-framework.spec:263-267,364-368`; `tlania-webmail-config:96,179`; `tlania-asterisk.spec:201-226`.
3. **Reescritura del instalador** (mkksiso/kickstart/comps/cierre con dnf → simple-cdd/preseed y un repositorio apt). Evidencia: `tlania-distro/iso/build-iso.sh:22-37`, `tlania.ks:20-77`.
4. **CI y pila Docker reconstruidas sobre imágenes de Debian y dpkg-buildpackage.** Evidencia: `.github/ci/el10.sh:32-60`, `docker/base/Dockerfile:1-40`.
5. **Unas 25 pruebas de empaquetado que analizan la `.spec`.** Evidencia: `tlania-system/tests/packaging_test.sh`, `tlaniaPBX/tests/upgrade/rpm_upgrade_test.sh`.
6. **GUI de paquetes y actualizaciones más helpers basados en dnf/rpm** (ryum, betachannel, repoconfig, panel con `rpm -qa`, manifiesto de copias de seguridad). Evidencia: `privileged/betachannel:34`, `tlaniautils.lib.php:67`, `backup_restore/index.php:800`.
7. **Rutas y usuarios de Cyrus, SASL y Postfix** (ubicación de sasldb2, `/var/spool/imap` → `/var/spool/cyrus`, ediciones de imapd/cyrus.conf, mapas lmdb). Evidencia: `email_account:215`, `backupengine:270,297`, `tlania-email-config:4`.
8. **Configuración de red mediante nmcli** frente al ifupdown por defecto de Debian (traer NetworkManager o reescribir netconfig). Evidencia: `paloSantoNetwork.class.php:33`, `tlania-system.spec:58`.
9. **Mapa de nombres de unidades y sudo `/sbin/service`, `/etc/init.d/generic-cloexec`, nombre de la unidad de kea.** Evidencia: `rchkconfig:39-49`, `additionals/etc/sudoers`, `dhcpconfig:47`.
10. **Rutas TLS `/etc/pki/tls` y plugin apache de certbot sobre `/etc/httpd/conf.d/ssl.conf`.** Evidencia: `generate_self_signed.sh:6-17`, `ssl_certbot:48-54`, `sec_letsencrypt/index.php:39`.
11. **Eliminación de SELinux o decisión sobre AppArmor** (módulo CIL, fcontexts, llamadas a restorecon, comprobaciones del invitado). Evidencia: `tlania-framework.spec:329-345`, `tlania.cil`, `guest-checks.sh:15`.
12. **Los cuatro paquetes compilados** necesitan compilaciones para Debian; GeoIP va incluido. Evidencia: `tlania-geoip.spec:28-53,125`, `tlania-packetbl.spec:21-51`.
13. **libdir de Asterisk `/usr/lib64` fijo en varios sitios.** Evidencia: `tlania-admin-passwords:1420`, `backupengine:2804`, `anonymoussip:48`, `tlania-asterisk.spec:154`.
14. **Fuentes de logs** (maillog, error_log de httpd, rutas por defecto de fail2ban con journald). Evidencia: `postfix_stats.php:54`, `tlaniapbx_engine:859`, `jail.d/tlania.conf:83-99`.
15. **Detección del sistema operativo y metadatos de versión** (selección de tema por redhat-release, `/etc/dnf/vars`, archivo de preset, traspaso de firewalld en firstboot). Evidencia: `misc.lib.php:312-321`, `tlania-release.spec:100-131`, `tlania-firstboot:17-22`.
