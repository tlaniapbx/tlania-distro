# Trazabilidad del manual

Archivo para desarrolladores (no enlazado desde el índice). Una fila por comando en bloque de
código y por hecho comprobable del manual, con la evidencia que lo respalda. Estados:

- **trazado**: ejecutado o leído en el código o en una prueba, con la referencia indicada;
- **código**: tomado del código fuente o de `--help`, sin una ejecución registrada en un sistema
  instalado desde la ISO;
- **laboratorio**: espera las ejecuciones en las máquinas virtuales del laboratorio (instalación
  atendida y desatendida, batería del servidor real, tabla de CPU);
- **T20.7**: se completa con la publicación (marcador `<<T20.7: …>>` en la página).

La comprobación automática (cada comando de los bloques `sh`/`bash` tiene una fila aquí) está al
final.

## README.md (índice)

| Hecho | Evidencia | Estado |
|---|---|---|
| Debian 13 + Asterisk 24 LTS, frase sobre Debian | `odd/tasks/tlania-debian13.md` D22, D23 | trazado |
| Versión `0.1.0-alpha.2`, canal `tlania-13-testing` | `docs/release/notes-0.1.0-alpha.md:3-4`; `tlania-release/src/tlania.sources` | trazado |
| Interfaz en español por defecto, menús traducidos | `tlania-config_helpers/tlania-change-language:63-65` (escribe `settings.language`); `tlania-framework/framework/html/lang/es.lang` | código |
| Nombres de servicios de Debian | `tlania-config_helpers/platform/platform.d/debian13.conf:11-36` | trazado |

## 01-requisitos.md

| Hecho | Evidencia | Estado |
|---|---|---|
| x86-64 sin nivel mínimo (v1 o más reciente); Asterisk sin instrucciones nativas | `odd/tasks/tlania-debian13.md` D27, L75 (binarios compilados arrancan en `qemu64` con TCG) | trazado (emulado); tabla de hardware real: laboratorio (T19.6) |
| 2 vCPU, 4 GB, 20 GB | receta de VM de `phase-19-validation.md` T19.2; `lab/qemu-iso-install.sh` (disco de 20 GB, `-smp 2`) | trazado como forma de prueba; cifras medidas: laboratorio (T17.5/T19.2) |
| Tabla de puertos | `tlania-security/setup/db/install/iptables/1_schema.sql:38-56`; 8088-8089 y 5281: `version_sql/5_*`; 587: `version_sql/7_*`; 587 en Postfix: `tlania-email_admin/setup/usr/lib/tlania-email/tlania-email-config:210` | código; comparación con `nft list ruleset`: laboratorio (T19.2) |
| DAHDI opcional y experimental | D33; `docs/debian/spikes/S-DAHDI.md` | trazado; resultado con tarjeta: laboratorio (T19.4) |

## 02-descarga-y-verificacion.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| `gpg --show-keys tlania-archive-keyring.pgp` | `phase-16-apt-repo-release.md` T16.1 (pruebas de `tlania-archive-keyring`) | trazado |
| `gpgv --keyring ./tlania-archive-keyring.pgp SHA256SUMS.asc SHA256SUMS` | `iso/build-iso.sh` (verificación con solo la clave pública); `phase-17-installer.md` T17.1/T17.2 Evidencia (50a92f3: verificado, archivo alterado rc 1) | trazado |
| `sha256sum -c SHA256SUMS` | ídem | trazado |
| Huellas, algoritmo y vencimientos de la clave | `docs/release/key-rotation.md:12-16`; `docs/release/notes-0.1.0-alpha.md:188-189` | trazado |
| Archivos de la clave en la raíz del sitio | `docs/release/repository.md` («Estructura del árbol publicado») | trazado; sitio público: T20.7 |
| Nombre, tamaño y URL de la ISO | — | T20.7 |
| ISO híbrida grabable en USB; guía de Debian 4.3 | ISO = remaster del netinst oficial (D34, `iso/README.md`); página de Debian consultada el 2026-11-23 | sin ejecución en hardware: laboratorio |
| Comprobación de integridad del medio desde el menú de d-i | componente estándar de d-i | no ejecutada (T17.1/T17.2 «Abierto») |

## 03-instalacion-iso.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| Entradas del menú, predeterminada, 10 s | `iso/preseed/boot/grub.cfg` (`set timeout=10`), `iso/preseed/boot/isolinux.cfg` (`timeout 100`) | código |
| Secure Boot: shim/GRUB/núcleo de Debian sin cambios | `iso/README.md` («Qué produce»); D34; spike S-ISO | trazado en S-ISO; no repetido con la ISO final (T17.1/T17.2 «Abierto») |
| Valores propuestos es/MX/latam/America/Mexico_City (`seen false`) | `iso/preseed/preseed.cfg` («Localisation») | código; pantallas observadas: laboratorio (T17.5c, instalación atendida) |
| Orden de las preguntas | orden estándar de d-i con `iso/preseed/preseed.cfg` | laboratorio (instalación atendida sin ejecutar) |
| LVM, todo en una partición (`atomic`), confirmaciones preguntadas | `iso/preseed/preseed.cfg` («Partitioning»); `iso/tests/preseed_test.sh` | código |
| Usuario en el grupo `sudo` | `iso/preseed/preseed.cfg` (`passwd/user-default-groups`, FX-26) | código |
| Paquetes: estándar, SSH, `tlania`; sin espejo | `iso/preseed/preseed.cfg` («Packages», `apt-setup/no_mirror`) | trazado (instalaciones desatendidas BIOS/UEFI, L32) |
| ~36 min sin atención | `phase-17-installer.md` T17.1/T17.2 Evidencia (BIOS 2181 s, UEFI 2171 s) | trazado (versión alpha.1); tiempos de la versión: laboratorio |
| `debian.sources` (trixie, -updates, -security); pool en `/var/lib/tlania/pool`; cdrom comentado; `/root/tlania-install.log` | `iso/late/in-target.sh:39-76`; `iso/late/late-di.sh:15-33`; `iso/preseed/55tlania-pool` | código; pool trazado (L32) |
| Medio `TLANIAANS`: `tlania-answers.cfg`, `firstboot.answers`, `late.sh`; sin cfg = atendida | `iso/preseed/early.sh`; `iso/README.md` («Medio de respuestas»); `iso/tests/preseed_test.sh` | trazado (preseed_test 24/0, instalaciones desatendidas) |
| Ejemplo de `tlania-answers.cfg` | subconjunto de `lab/iso-answers.sh` (claves de prueba y de apagado omitidas) | código |
| `xorriso -as mkisofs -V TLANIAANS -J -r -o respuestas.iso respuestas/` | `lab/iso-answers.sh` (misma orden con `-quiet` y rutas del contenedor) | trazado |
| `openssl passwd -6` | `lab/iso-answers.sh` | trazado |
| «Failed to run preseeded command» | `iso/README.md`; `iso/preseed/preseed.cfg` (comentario de `late_command`) | código |

## 04-netinstall.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| `apt-get install -y wget` | paquete estándar de Debian | sin traza propia |
| `wget <<T20.7: URL pública de tlania-netinstall.sh>>` | — | T20.7 |
| `bash tlania-netinstall.sh` | `netinstall/tlania-netinstall.sh`; `netinstall/tests/test-netinstall.sh`; T17.4 (contenedor y QEMU) | trazado contra un repositorio de prueba; contra el repositorio publicado: T20.7 |
| `bash tlania-netinstall.sh --yes --reboot` | cabecera y analizador de opciones del script | código |
| Opciones, mensajes, registro, código 1 sin cambios | `netinstall/tlania-netinstall.sh` (`usage`, `refuse`, `die`); `netinstall/tests/preconditions_test.sh` | trazado |
| Tiempos (322 s / 910 paquetes; 4549 s / 838 paquetes; segunda ejecución 3-6 s) | `netinstall/tests/test-netinstall.sh` (`out/timings.txt`); `phase-17-installer.md` T17.4 | trazado |
| URL oficial del repositorio | `tlania-release/src/tlania.sources`; `docs/release/repository.md` | ver «Hallazgos» |

## 06-primer-arranque.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| Diálogos: MariaDB, `admin`, idioma, controlador SIP | `tlania-firstboot/tlania-admin-passwords` (`--init`: `action_initPasswords`, `action_changeLanguage`, `action_changeSip`); `tlania-config_helpers/tlania-change-sip:52-55` | código |
| `tlania-admin-passwords --cli init` | `tlania-firstboot/README.md` («Sin consola»); `tests/admin_passwords_test.php` | trazado |
| Marcadores, reintentos, certificado, tabla temporal | `tlania-firstboot/README.md`; T17.3 Evidencia (L48) | trazado |
| `asterisk -rx 'core show settings' \| grep 'Default language'` | `tlania-asterisk` 24.0.0-6 (`defaultlanguage = es`); T15.7 | trazado |
| `asterisk -rx 'core show sound vm-intro'` | `tlania-sounds-es-mx` (paquetes `-core-es`, `-extra-es`) | trazado |
| `systemctl is-system-running` | `iso/lib/guest-checks.sh` | laboratorio |
| `systemctl --failed` | `iso/lib/guest-checks.sh` | laboratorio |
| `systemctl is-active asterisk apache2 php8.4-fpm mariadb cyrus-imapd postfix` | `debian13.conf:11-36`; netinstall en QEMU con `guest-checks.sh` 43 PASS (T17.4) | trazado (netinstall); ISO: laboratorio |
| `nft list table inet tlania` | `tlania-security/tests/deb_lifecycle_test.sh:88-89` (L39) | trazado |
| `cat /sys/module/apparmor/parameters/enabled` | `docs/debian/spikes/S-APPARMOR.md:33-34` | trazado |
| `ls /var/lib/tlania-firstboot/` | T17.3 Evidencia (marcadores borrados) | trazado |
| Menú **Sistema → Preferencias → Idioma** | `tlania-framework/framework/menu.xml` (`preferences`, `language`); `es.lang` | código |

## 07-migracion-desde-issabel.md

La página lleva su propia tabla «Fuentes» (T20.1c). Comandos en línea: `tlania-export`,
`tlania-import` (`--dry-run`, `--status`, `--rollback`, `--passphrase-file`), `sha256sum -c`, `scp`,
`timedatectl`: ver esa tabla y `tests/migration/rehearse.sh`. Pendiente: `scp` como usuario normal,
`--passphrase-file` y `--status` no constan en los registros del ensayo (T18.6, casilla 18-246).

## 08-respaldo-restauracion.md

| Hecho | Evidencia | Estado |
|---|---|---|
| Menú Respaldar/Restaurar | `tlania-system/menu.xml:102`; `modules/backup_restore/lang/es.lang` | código |
| `/var/www/backup`; nombre `tlaniabackup-<YmdHis>-xx.tar`; subida `-up.tar`; 3 GB | `tlania-system/modules/backup_restore/index.php:566-567,1045`; `libs/backupFiles.lib.php:56,100` | código |
| Restauración de `issabelbackup-*.tar` | `tlania-system/tests/backup_issabel5_restore_test.php` | trazado (prueba) |
| `/etc/sasldb2` en el respaldo | `backupengine:277-279` (ruta de la capa de plataforma); `debian13.conf:85` | código; respaldo → restauración en otra VM: laboratorio (T19.7) |
| Respaldos programados y borrado por antigüedad | `index.php:272-289` (`automatic_backup`, `createCronFile`) | código |

## 09-firewall-fail2ban-portknock.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| Puertos por defecto de una instalación nueva | `1_schema.sql:38-56` y reglas `INPUT` del mismo archivo; `tlania-module-sync` (instalación nueva = solo `install/`) | código |
| 587 y 8088-8089 no abiertos en una instalación nueva | `version_sql/5_*`, `7_*` solo se aplican al actualizar (`tlania-module-sync:8-10`) | código; ver «Hallazgos» |
| `systemctl is-active tlania-firewall` | `tlania-security/tests/deb_lifecycle_test.sh:86-89` (L39) | trazado |
| `fail2ban-client -t` | ídem | trazado |
| `fail2ban-client set sshd banip 192.0.2.10` | `docs/debian/spikes/S-F2B.md:40-62` | trazado |
| `fail2ban-client status sshd` | ídem | trazado |
| `fail2ban-client set sshd unbanip 192.0.2.10` | ídem | trazado |
| Jaulas, 5 intentos, 43200 s, `ignoreip` | `tlania-security/setup/etc/fail2ban/jail.d/tlania.conf:8-120` | código |
| Menús en español | `tlania-security/menu.xml:10-75`; `es.lang` | código |
| Interfaz `ens18` | `docs/debian/spikes/S-NET.md:40-41` | trazado |
| Bloques ejecutados en un sistema de la ISO, etapas de port knock | — | laboratorio (T19.2) |

## 10-apparmor.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| `aa-status` | `docs/debian/spikes/S-APPARMOR.md:22-69` | trazado |
| `ps -eZ \| grep -E "apache2\|php-fpm\|mariadbd\|master"` | ídem | trazado; con `tlania-asterisk`: laboratorio |
| `journalctl -k -b \| grep -i "apparmor.*DENIED"` | ídem; `tlaniaPBX/tests/real-server/10_platform.sh:31-63` | trazado; batería: laboratorio |
| Sin perfil de Tlania en enforce | D32 | trazado |
| Gestor de incidencias | `tlania-release/src/tlania.origins:3` (`Bugs:`) | código |

## 11-correo.md

| Hecho | Evidencia | Estado |
|---|---|---|
| Cyrus 3.10 + Postfix `lmdb` + SASL; `/mail/` | `tlania-email_admin/README.md`; spike S-MAIL | trazado |
| `cyrus-pop3d` obligatorio; desvío de `imapd.conf`/`cyrus.conf` | `tlania-email_admin/debian/control`; L45 | trazado |
| Roundcube por Recommends; `RCUBE_CONFIG_PATH` | T16.1 (metapaquete); `tlania-email_admin/debian/control:30`; L45 | trazado |
| 587 con STARTTLS, jaula `postfix-sasl` | `tlania-email-config:210`; `tlania-email_admin/README.md` | código |
| Menús Dominios, Cuentas, SMTP Remoto, Webmail | `tlania-email_admin/menu.xml`; `es.lang` | código |
| Entrega, IMAP y webmail de extremo a extremo en la ISO | `mail_e2e.py`, `webmail_e2e.py` | laboratorio (T19.2) |
| Correo hacia Internet | — | sin probar (página 15) |

## 12-troncales.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| Campos de la troncal, pasarela, equivalencias | guía de laboratorio de la troncal GXW410x (tlaniaPBX, `11-troncal-gxw410x.md`) | trazado en la versión de desarrollo anterior; independiente de la plataforma |
| Menús Conexiones → Líneas troncales / Rutas entrantes / Rutas Salientes; Aplicar Cambios | `tlaniaPBX/core/module.xml:37-40`; catálogos `es_ES` de tlaniaPBX | código |
| `asterisk -rx "pjsip show endpoint trunk2" \| grep -E "context\|allow\|direct_media"` | guía GXW410x | laboratorio (batería, etapas 05/06) |
| `asterisk -rx "pjsip show aor trunk2" \| grep max_contacts` | ídem | laboratorio |
| `asterisk -rx "pjsip show identify trunk2"` | ídem | laboratorio |
| `asterisk -rx "pjsip show contacts"` | ídem | laboratorio |
| `asterisk -rx "pjsip show channelstats"` | ídem | laboratorio |
| `asterisk -rx "dialplan reload"` | ídem | laboratorio |
| `asterisk -rx "channel originate PJSIP/trunk2/sip:<número>@<IP-de-la-pasarela>:5062 extension s@tlania-test-echo"` | ídem (contexto renombrado, `rename/map.tsv`) | laboratorio; la pasarela real está fuera de límites (D37) |

## 13-webrtc.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| Dispositivo «PJSIP WebRTC Device» con valores propuestos | `tlaniaPBX/tests/real-server/01_*.sh` (`mkext 7906 webrtcpjsip_generic`); `core/functions.inc.php:9332` | código; ejecución: laboratorio |
| `wss://<servidor>:8089/ws`, `transport=ws`, `*43` | `tlaniaPBX/tests/real-server/06_transport.sh:25-29` | laboratorio |
| `asterisk -rx "pjsip show contacts"` | ídem | laboratorio |
| 8089 no abierto por defecto | ver página 09 | código |
| Let's Encrypt | `tlania-security/menu.xml:75` | sin probar (página 15) |
| «abra `https://<servidor>:8089/` una vez» | práctica habitual con certificados autofirmados | sin traza |

## 14-actualizaciones.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| `apt update` | `docs/release/updates.md:105-106`; T16.1 Evidencia (`apt-get update` con el origen firmado) | trazado contra staging; repositorio publicado: laboratorio (T19.3) |
| `apt full-upgrade` | `docs/release/updates.md:105-106` | laboratorio (T19.3) |
| `apt-config dump \| grep 'Origins-Pattern::'` | `docs/release/updates.md:26-43`; T16.4 Evidencia (28c886c, 8/0) | trazado |
| `apt-config dump \| grep -E 'Automatic-Reboot\|Package-Blacklist'` | ídem | trazado |
| `asterisk -rx 'core show channels count'` | `docs/release/updates.md:77-99` | código |
| `systemctl restart asterisk` | ídem | código |
| `apt list -a tlania-framework` | `docs/release/updates.md:131` | código |
| `apt install tlania-framework=<versión>` | `docs/release/updates.md:132` | código |
| Prioridad 600, suites, `Enabled:` | `tlania-release/src/tlania.sources`, `src/tlania.pref`; T16.1 | trazado |
| **Sistema → Canal Beta** cambia `Enabled:` de `tlania-13-testing` | `tlania-system/menu.xml:80`; `setup/usr/share/tlania/privileged/betachannel:27-35` | código |
| **Sistema → Actualizaciones → Paquetes** | `tlania-system/menu.xml:86-91` | código |

## 15-limites-conocidos.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| Fallo único tras `install_amp` interrumpido | L48 | trazado |
| Sin actualización en sitio | A8, D22; `phase-18-migration.md:4` | trazado |
| DAHDI | D33; `docs/debian/spikes/S-DAHDI.md` | trazado; tarjeta: laboratorio (T19.4) |
| Issabel 4/5 de mejor esfuerzo | `docs/migration/known-limits.md`; notas de la versión | trazado |
| Fuera de alcance; sin servicios en línea | D14, D12 | trazado |
| Lo que queda después de purgar | D40; `tests/deb/seam.sh` (`purge-all`, `purge-order`) | trazado |
| `sudo mariadb -e "DROP DATABASE IF EXISTS asterisk; DROP DATABASE IF EXISTS asteriskcdrdb;` | lista de bases y usuarios de la prueba de costura (T15.5) | código (no ejecutado tal cual) |
| `sudo rm -f /etc/tlania.conf /etc/amportal.conf /etc/tlaniapbx.conf /etc/sasldb2` | ídem | código |
| `sudo rm -rf /etc/ssl/tlania /etc/asterisk /var/lib/asterisk /var/spool/asterisk /var/log/asterisk` | ídem | código |
| Lista final desde las condiciones de salida de la validación | — | laboratorio (fase 19) |

## Hallazgos para otras tareas

- `netinstall/tlania-netinstall.sh` fija `OFFICIAL_REPO` en una URL distinta de la de
  `tlania-release/src/tlania.sources` (`https://tlaniapbx.github.io/tlania-repo/debian`); la página
  04 no cita la URL por defecto del script. Corregir el script antes de T20.7.
- Firewall: una instalación nueva no recibe las reglas de 587, 8088-8089 y 5281 (solo están en los
  scripts de actualización `version_sql/5_*` y `7_*`), aunque Postfix escucha en 587 y WebRTC usa
  8089. La página 09 indica cómo agregarlas; el arreglo de fondo es añadirlas a `1_schema.sql`.
- `tlania-change-sip` sigue ofreciendo `chan_sip`, que Asterisk 24 no tiene.

## Comprobación de comandos

Un script corto (fuera del repositorio; su salida va en la Evidencia de T20.1d) extrae la primera
línea de cada comando de los bloques `sh`/`bash` de las páginas, uniendo las continuaciones, y
comprueba que aparece entre comillas invertidas en una fila de este archivo.
