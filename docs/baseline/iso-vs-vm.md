# Instalación nueva desde ISO y netinstall frente a la VM de referencia

Nombre del producto: Tlania 0.1.0 alpha (decidido el 2026-11-21). Línea base: `vm-2026-11/packages.txt` (1226
nombres de RPM) y `vm-2026-11/units.txt` (68 archivos de unidad habilitados) de la VM de referencia <retired reference VM>
(no se tocó para esta comparación). Sistemas nuevos: `iso/test-install.sh` se ejecuta sobre la ISO construida con
los artefactos de CI del 2026-11-21 (ejecución BIOS `f1-bios`, ejecución UEFI `d2-uefi`) y sobre la ejecución de netinstall de
`netinstall/tests/test-netinstall.sh`. Las listas de cada ejecución están en `<home>/iso/test-runs/<run>/`
(`rpm-only-iso.txt`, `rpm-only-vm.txt`, `units-only-*.txt`). Los nombres se comparan como nombres de RPM;
los componentes todavía llevan sus nombres anteriores al cambio de nombre en ambos lados, por lo que no hizo falta ninguna correspondencia de nombres.

| Sistema | Nombres de RPM | solo en el sistema nuevo | solo en la VM | unidades habilitadas solo en el nuevo / solo en la VM |
|---|---|---|---|---|
| ISO, BIOS (`f1-bios`, después de la batería) | 966 | 29 | 289 | 2 / 17 |
| ISO, UEFI (`d2-uefi`, después de la batería) | 1010 | 45 | 261 | 3 / 13 |
| netinstall sobre AlmaLinux 10.3 mínimo, UEFI (antes de cualquier batería) | 995 | 42 | 273 | 1 / 12 |

## Solo en el sistema nuevo (todo explicado)

| Paquetes | Motivo |
|---|---|
| `php8.4`, `php8.4-{cli,common,enchant,fpm,gd,intl,ldap,mbstring,mysqlnd,opcache,pdo,pecl-zip,process,soap,xml}`, `libzip`, `gd` | Decisión revisada: se usa PHP 8.4 de AppStream en lugar de PHP 8.5 de Remi (la VM tiene `php-*` 8.5 de Remi, `remi-libzip`, `gd3php`, `oniguruma5php`, `remi-release`) |
| `tlania-asterisk`, `tlania-asterisk-moh`, `tlania-asterisk-sounds-core-en` | Decisión: Asterisk 24.0.0 como RPM; en la VM Asterisk se compiló desde el código fuente (sin paquete) |
| `tlania`, `tlania-release`, `tlania-branding` | Paquetes propios de la distribución, que todavía no están instalados en la VM |
| `glibc-langpack-en`, `langpacks-*-en`, `hunspell-en` | el kickstart añade soporte de inglés junto a `es_MX` |
| Solo UEFI: `shim-x64`, `grub2-efi-x64`, `grub2-tools-extra`, `efibootmgr`, `efi-filesystem`, `efivar-libs`, `mokutil`, `fwupd`, `fwupd-efi`, `libjcat`, `libdrm`, `libpciaccess`, `mtools`, `ntfs-3g*` | Arranque UEFI y el actualizador de firmware que el instalador añade en UEFI (la VM arranca con BIOS: tiene `grub2-pc` en su lugar) |
| (ninguno proviene de las pruebas) | `vm.sh setup` instala las dependencias de compilación de SIPp (`cmake`, `libpcap-devel`, `ncurses-devel`, `openssl-devel`...) en los sistemas nuevos; la VM las tiene del mismo paso, así que no aparecen en ninguna columna después de la batería |
| unidades: `rpmdb-migrate.service`, `rpmdb-rebuild.service` (marcadores de instalación nueva), `fwupd-refresh.timer` (UEFI) | comportamiento estándar de AlmaLinux en una instalación nueva |

## Solo en la VM (todo explicado)

| Paquetes / unidades | Motivo |
|---|---|
| PHP 8.5 de Remi (`php`, `php-*`, `remi-*`, `php-rlerdorf-geoip`, `php-pecl-imap`, `php-sodium`) | la VM conserva Remi 8.5; las instalaciones nuevas usan AppStream 8.4 |
| Dependencias del árbol de compilación de Asterisk (`*-devel`, `autoconf`, `automake`, `bison`, `flex`, `libtool`, `rpm-build`, `spandsp-devel`, `jansson-devel`, `libsrtp-devel`, `kernel-devel`...) | compilación manual de Asterisk desde el código fuente en la VM (fila 8 del mapa de pasos de instalación); el RPM no necesita ninguna |
| Entorno "Server" de AlmaLinux: `cockpit*`, `podman`/`buildah`/contenedores, `sssd-*`, `PackageKit`, `tuned`, `smartmontools`, `sos`, `plocate`, `setroubleshoot-server`, `iscsi-initiator-utils`, `device-mapper-multipath`, `libstoragemgmt`, `mcelog`, `udisks2-*`, `bash-completion`, `vim-enhanced`, `tcpdump`, `strace`... | la VM se instaló con el entorno Server; la ISO instala `@^minimal-environment` + `@tlania` (decisión del instalador). Sus unidades (`cockpit.socket`, `iscsid.socket`, `iscsi-*`, `multipathd`, `libstoragemgmt`, `mcelog`, `nvmefc-boot-connections`, `plocate-updatedb.timer`, `smartd`, `tuned`) son las 12 a 17 unidades habilitadas solo en la VM |
| `GeoIP`, `GeoIP-devel`, `GeoIP-GeoLite-data`, `libmaxminddb` | instalados a mano en la VM para la compilación antigua de GeoIP; `issabel-geoip` incluye su propia biblioteca |
| `grub2-pc`, `grub2-pc-modules` | VM con BIOS (también en la instalación BIOS de la ISO) |
| `qemu-guest-agent`, `bluez`/`bluetooth.service`, `mdmonitor`, `raid-check.timer`, `udisks2` (ejecución BIOS de la ISO) | dependen del hardware o del hipervisor (VM de Proxmox con agente invitado; prueba QEMU sin canal de agente en la ejecución BIOS) |

## Servicios y estado funcional

Todos los servicios del conjunto en ejecución de la VM están activos en los sistemas nuevos (comprobaciones en el invitado, 42/42 en cada
ejecución): asterisk, httpd, php-fpm, mariadb (MariaDB 11.8), postfix, prosody, cyrus-imapd, fail2ban,
sshd, chronyd, crond, NetworkManager, rsyslog, auditd; las unidades de componentes de la línea base
(`issabel-firewall`, `issabel-firstboot`, `issabel-portknock`, `amportal-reload`, `storage.path`,
`issabel-geoip-update.timer`) están habilitadas; la tabla nftables del producto `inet issabel` reemplazó a
firewalld después del primer arranque; SELinux en modo enforcing con 0 denegaciones AVC; sin unidades fallidas (la VM tiene
`logrotate.service` fallido, un defecto previo de la línea base).

Diferencias funcionales: ver [../installer/results.md](../installer/results.md) (en las instalaciones nuevas falta el
archivo de inicio de sesión único de la web, así que las páginas de tlaniaPBX piden su propio
inicio de sesión; todo lo demás coincide con la batería de la VM).
