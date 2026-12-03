# Cierre de dependencias del sistema empaquetado

Ejecución del 2026-11-21 (área de trabajo `<home>/build-phase2/closure/`): `almalinux:10` nuevo, actualizado a 10.3 (`almalinux-release-10.3-15`), `epel-release-10-9.el10_3`, CRB habilitado, **sin Remi**. Una sola instalación con `dnf --installroot --releasever=10.3 --setopt=install_weak_deps=True install` de: cada RPM de componente construido a partir de los commits de la fase de empaquetado (19 paquetes más `issabel-framework-themes-extra`), `tlania-asterisk` 24.0.0-1 con `-moh`, `-sounds-core-en`, `-sounds-core-es`, más `selinux-policy-targeted` (presente en cualquier instalación real), `mariadb11.8-server` y los nombres `php8.4-*` (como lo hará el kickstart). Resultado: **se resuelve, 785 paquetes** (`closure.txt`, `NEVRA|repo`): appstream 438, baseos 266, epel 56, crb 2, local 23. (El desempaquetado de `--installroot` falló después en `/lib64` de `filesystem`: es un efecto de `tsflags=noscripts` en una raíz vacía, no un problema de dependencias; el mismo conjunto se instaló y funcionó en un contenedor con systemd, véase la evidencia de la prueba de instalación de la fase de empaquetado.)

## Bloqueo encontrado: GeoIP necesita Remi

`issabel-geoip` no se resuelve sin Remi: `nothing provides GeoIP` / `libGeoIP.so.1()(64bit)`. En la VM, GeoIP viene de Remi (`GeoIP-1.6.12-15.el10.remi`, etiqueta de proveedor `#StandWithUkraine`, sin `#NoAI`). AlmaLinux 10 y EPEL 10 no incluyen ni `GeoIP` ni `GeoIP-GeoLite-data`. Opciones para quien coordina y para la fase del instalador: reconstruir GeoIP (la biblioteca libGeoIP heredada 1.6.12, LGPL-2.1) desde su SRPM de Fedora/Remi dentro de `tlania-repo`, o quitar `issabel-geoip` del conjunto de la ISO (issabel-security solo tiene `Recommends: GeoIP`). Aquí no se decide.

## Paquetes consultados

| Paquete | EL10.3 + EPEL + CRB | Notas |
|---|---|---|
| kea | kea-3.0.3-1.el10_2 (baseos) | |
| libtiff-tools | 4.6.0-11.el10 (crb) | dependencia débil de issabelPBX, se instala |
| mariadb-server / 11.8 | mariadb-server 10.11.18 y mariadb11.8-server 11.8.8 (appstream) | los componentes aceptan cualquiera; nombrar 11.8 de forma explícita (si no, 10.11) |
| prosody >= 13.0 | 13.0.7-1.el10_4 (epel) | |
| lua-dbi | 0.7.5-1.el10_2 (epel) | |
| fail2ban-server >= 1.1, fail2ban-sendmail | 1.1.0-6.el10_0 (epel) | `fail2ban-selinux` se instala con selinux-policy |
| python3-daemon, -tempita, -paramiko, -mysqlclient | 3.1.0 / 0.6.0 / 3.5.1 / 2.2.4 (epel) | |
| flite | 2.2-10.el10_0 (epel) | débil, se instala |
| spamassassin | 4.0.1-5.el10_0 (epel) | débil, se instala |
| roundcubemail | 1.6.21-1.el10_3 (epel) | débil, se instala |
| certbot | 5.5.0-1.el10_3 (epel) | débil, se instala (con python3-certbot-apache) |
| dotconf | 1.3-37.el10 (appstream) | |
| GeoIP | **no disponible** | bloqueo descrito arriba |
| php-pecl-imap | **no disponible** (tampoco `php8.4-pecl-imap`) | dependencia débil (email_admin, system): ausente, documentado |
| php-pecl-geoip | **no disponible** | dependencia débil (security): ausente; la VM tiene `php-rlerdorf-geoip` de Remi |

Las dependencias débiles ausentes en EL10 siguen siendo débiles y simplemente se omiten (sin error de resolución): `php-simplepie` (endpointconfig2, system), `festival` y `picotts` (issabel-pbx), además de `php-pecl-imap` y `php-pecl-geoip` de arriba.

PHP: los nombres genéricos se resuelven a **PHP 8.3** (`dnf install php-fpm php-cli` elige `php-fpm-8.3.36` por nombre exacto), así que las instalaciones deben nombrar `php8.4-*` (estos paquetes hacen `Provides: php-*`; con ellos instalados, cada `Requires: php-*` de los componentes se satisface con 8.4 y ningún paquete de 8.3 entra en el cierre). `php8.4-sodium` viene de EPEL (8.4.21), el resto de AppStream (8.4.27). `php-pear` 1.10.14 (appstream) funciona con php8.4-cli. issabelPBX no tiene `Requires: asterisk` (install_amp comprueba el Asterisk en ejecución), así que el `Provides: asterisk` de tlania-asterisk no se ejercita en la resolución.

## Comparación con la VM (`packages.txt`, 1225 paquetes)

Mismo nombre en ambos: 761 (643 con NEVRA idéntico). Diferencias, cada una explicada por su clase:

- **Solo la versión (118):** 19 paquetes de componentes son las versiones más nuevas de las fases posteriores (por ejemplo framework 5.0.0-26 → 27, firstboot 6 → 7, issabelPBX 22 → 23, email_admin 15 → 16, security 17 → 18); 91 líneas `perl-*` difieren solo en cómo se imprime la época (`0:` en la VM); 8 son actualizaciones de AlmaLinux/EPEL publicadas después de instalar la VM (curl/libcurl 8.12.1-9, expat 2.7.3-2.el10_3.8, krb5-libs 1.21.3-11.el10_3.2, kernel-headers 264.17.1, nginx-filesystem, composer 2.11.2, roundcubemail 1.6.21).
- **Solo en el cierre (24):** `php8.4-*` (17) más `php8.4-pecl-zip`, `gd`, `libzip` (PHP 8.4 de AppStream en lugar de Remi 8.5); `tlania-asterisk` y sus 3 subpaquetes noarch (Asterisk como RPM en lugar de `make install`); `glibc-minimal-langpack` (base del contenedor en lugar de los paquetes de idioma del instalador).
- **Solo en la VM (464):**
  - Remi (28): la pila PHP 8.5 (`php-*-8.5.13`, `php-pecl-zip`, `php-pecl-imap`, `php-rlerdorf-geoip`, `oniguruma5php`, `gd3php`, `libicu78`, `icu-tzdata`, `remi-libzip`, `libc-client`, `remi-release`), sustituida por AppStream 8.4 en las instalaciones nuevas (la VM actualizada conserva Remi); la pila GeoIP (`GeoIP`, `GeoIP-GeoLite-data`, `GeoIP-devel`), el bloqueo descrito arriba.
  - EPEL (12): `gsl`, `gsl-devel`, `spandsp-devel`, `uriparser-devel` (dependencias de construcción del Asterisk compilado desde las fuentes); `libaom`, `libavif`, `libdav1d`, `libimagequant`, `libvmaf`, `svt-av1-libs`, `cpuinfo` (códecs de imagen que trae `gd3php` de Remi; el `gd` de AppStream no los necesita); `epel-release` (en la ISO viene de `tlania-release`).
  - No empaquetado por Issabel (1): `issabel-geoip-1.6.12-6` (fuera de la resolución, véase el bloqueo).
  - AlmaLinux (423): la instalación del sistema operativo, que ningún componente trae: kernel, firmware, grub2, dracut, NetworkManager-tui, openssh-server, sssd, cockpit, podman/buildah/containers, tuned, firewalld (que el primer arranque desactiva de todos modos), `iptables-nft`/`ipset`, langpacks/hunspell-es, páginas del manual, editores; y 43 paquetes `-devel` más autoconf, automake, bison, flex, cmake, libtool, rpm-build, `speexdsp`, `libmaxminddb` (compilaciones desde las fuentes de Asterisk y de los componentes en la VM). La lista de paquetes del kickstart decide la parte del sistema operativo; las herramientas de construcción no deben estar en la ISO.

Ninguna dependencia de los componentes falta en el cierre, salvo GeoIP.
