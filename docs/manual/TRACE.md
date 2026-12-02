# Trazabilidad del manual

Archivo para desarrolladores (no enlazado desde el índice). Una fila por comando en bloque de
código y por hecho comprobable del manual, con la evidencia que lo respalda. Estados:

- **trazado**: ejecutado en las fases 15-19 (ISO, netinstall, batería, pruebas de los paquetes),
  con la referencia indicada (`docs/installer/results.md`, una línea `Lnn` del registro de
  `odd/tasks/tlania-debian13.md`, una prueba o un spike);
- **ejecutado (T20.1)**: ejecutado tal como está escrito el 2026-11-23 durante T20.1, fuera del
  laboratorio (ver «Ejecuciones de T20.1» al final); la salida observada va en la fila;
- **código**: tomado del código fuente o de `--help`, sin una ejecución registrada;
- **pendiente: <ejecución>**: falta la ejecución indicada (laboratorio, ronda 6 de la ISO, T19.x);
- **T20.7**: se completa con la publicación (marcador de T20.7 entre dobles corchetes angulares en la página).

Hechos actuales de la versión: Tlania 0.1.0-alpha.3, ISO `tlania-0.1.0-alpha.3-amd64.iso`,
Debian 13 "trixie", Asterisk 24 (`tlania-asterisk` 24.0.0-11), PHP 8.4 (`php8.4-fpm` 8.4.28),
MariaDB 11.8 (`mariadb-server` 11.8.9) — `~/.cache/isom6/iso-out/packages.tsv` de la ronda 5
(`docs/installer/results.md`, «ISO builds»).

Los bloques de código con etiqueta `text` o `ini` son contenido de archivos (preseed, archivo de
respuestas, dialplan), no órdenes; tienen su fila igualmente.

## README.md (índice)

| Hecho | Evidencia | Estado |
|---|---|---|
| Debian 13 + Asterisk 24 LTS, frase sobre Debian | `odd/tasks/tlania-debian13.md` D22, D23 | trazado |
| Versión `0.1.0-alpha.3`, canal `tlania-13-testing` | `docs/release/notes-0.1.0-alpha.md:3-4`; `tlania-release/src/tlania.sources`; `/etc/apt/sources.list.d/tlania.sources` en el contenedor (E1) | trazado |
| Interfaz en español por defecto, menús traducidos | `tlania-config_helpers/tlania-change-language:63-65`; `tlania-framework/framework/html/lang/es.lang`; pages 84/0 en las rondas 4-5 | trazado |
| Nombres de servicios de Debian | `tlania-config_helpers/platform/platform.d/debian13.conf:11-36`; `iso/lib/guest-checks.sh:78-81` (43/0, rondas 4-5) | trazado |
| `bash tools/manual-pdf/build.sh --check` | `tools/manual-pdf/README.md`; `tests/manual-pdf/manual_pdf_test.sh` (17 de 17); construcción real con `--check` en la prueba de la interfaz web (`odd/tasks/tlania-manual-ui.md`, L3) | trazado |
| La guía ilustrada de la interfaz web (`ui/`): figuras con cuadros rojos numerados, registro de fallas y ramas de reparación | `odd/tasks/tlania-manual-ui.md` (L4-L9); `tests/docs/failures_register_test.sh`, `tests/docs/test_report_test.sh` y `tests/docs/manual_shots_test.sh` | trazado |

## 01-requisitos.md

| Hecho | Evidencia | Estado |
|---|---|---|
| x86-64-v1 o más reciente; tabla de tipos de CPU de QEMU | `docs/installer/results.md` rondas 5 y 6: filas `*-qemu64-*` «CPU row v1: no level above the baseline» y `*-nehalem-*` «x86-64-v2 supported, v3 not» (6 corridas cada una por ronda), todas GREEN, en BIOS, UEFI y UEFI-SB; ronda 7b (`~/.cache/isom9/runs/*/checks.txt`, `grep -h 'CPU row' \| sort \| uniq -c`: 6 y 6, L164); `host`: todas las etapas (pages, func-a, func-b, batería) en las mismas rondas; D27 | trazado (solo CPU emuladas en QEMU; sin fila de hardware real: D-L163, L163) |
| 2 vCPU, 4 GB, 20 GB (medido en QEMU) | `lab/qemu-iso-install.sh:70` (`memory=4096`), `:143` (`-smp 2`), `:194` (disco 20G); todas las corridas GREEN de las rondas 4-7b | trazado |
| Unos 3 GB de `MemAvailable` de 4 GB con la central en marcha y durante 30 minutos de llamadas | `~/.cache/soak197/run1/soak-20261124T011124Z-3285676/soak.tsv` (columna `mem_avail_kb`: 3200164 al inicio, 3189680 al final, 7 muestras, 173 llamadas, `SOAK: PASS`), L170; invitado UEFI con los 4096 MB por defecto del arnés | trazado |
| Disco virtual: 3,46 GiB tras instalar y primer arranque; 3,92 GiB tras las pruebas y 30 min de llamadas | `qemu-img info -U ~/.cache/p17q/att-uefi/disk.qcow2` («disk size: 3.46 GiB», instalación atendida de L145); `qemu-img info -U ~/.cache/soak197/run1/disk.qcow2` («disk size: 3.92 GiB», L170); espacio asignado en el archivo qcow2, cota superior del espacio usado | ejecutado (T20.1, 2026-11-23) |
| Tabla de puertos | `nft list table inet tlania` en el contenedor (E1): cada puerto de la tabla está aceptado | ejecutado (T20.1); ISO: pendiente: ronda 6 |
| Fila en un procesador físico x86-64-v2 en el laboratorio, en verde sobre rc2 (BIOS y UEFI, CPU `host`); la versión candidata se probó también en el laboratorio | `docs/installer/results.md` sección «rc rows (T19.6): `tlania-0.1.0-alpha.3-rc2`» (VM 206 UEFI y VM 202 BIOS, `host` (real v2), GREEN; anfitrión x86-64-v2); `odd/tasks/tlania-debian13.md` L192 (`rc-evidence.sh` «T19.6: PASS (4 lab row(s), 1 QEMU row(s), all GREEN, no copied row)»); antes: L181 (D-L181, sustituye a D-L163), L183 (ensayo con alpha.2 en la VM 202 con CPU `host`: comprobaciones 45/0, `CPU row v2: x86-64-v2 supported, v3 not`, páginas 84/0; no es evidencia de rc) | ejecutado (T19.6 sobre rc2, L192); redacción final: T20.7 |
| Sin DAHDI en 0.1.0 alpha (tarjetas sin probar) | D33; `docs/debian/spikes/S-DAHDI.md`; `docs/release/known-limits-0.1.0-alpha.3.md` K1 | trazado; con tarjeta: pendiente: laboratorio (T19.4) |

## 02-descarga-y-verificacion.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| `gpg --show-keys tlania-archive-keyring.pgp` | E2: `A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A`, `[C] [caduca: 2031-11-20]`, subclave `[S] [caduca: 2028-11-20]`; T16.1 | ejecutado (T20.1) |
| `gpgv --keyring ./tlania-archive-keyring.pgp SHA256SUMS.asc SHA256SUMS` | E2: «Firma correcta», clave `F612214267D887A14FCB03FA8FB57350DD0CF4F7`, rc 0; `iso/build-iso.sh:549` (la misma orden en cada construcción) | ejecutado (T20.1) |
| `sha256sum -c SHA256SUMS` | E2: `tlania-0.1.0-alpha.2-amd64.iso: La suma coincide`, rc 0; `iso/build-iso.sh:547` (una sola línea, la ISO) | ejecutado (T20.1) |
| Huellas, algoritmo y vencimientos de la clave | `docs/release/key-rotation.md:12-16`; E2 | trazado |
| Huella en la cabecera de `tlania.sources` | E1 (`head -5`: «fingerprint A6D2 4829 … 9BC9 9E1A») | ejecutado (T20.1) |
| Archivos de la clave en la raíz del sitio | `docs/release/repository.md` («Estructura del árbol publicado») | código; sitio público: T20.7 |
| Nombre `tlania-0.1.0-alpha.3-amd64.iso`, unos 1,4 GB | `docs/installer/results.md` «ISO builds» (Output; 1457127424 bytes en las rondas 4 y 5) | trazado; tamaño exacto de la ISO publicada: T20.7 |
| URL de descarga | — | T20.7 |
| ISO híbrida grabable en USB; guía de Debian 4.3 | ISO = remaster del netinst oficial (D34, `iso/README.md`) | pendiente: arranque desde USB en hardware real (laboratorio) |
| Comprobación de integridad del medio desde el menú de d-i | componente estándar de d-i | pendiente: ejecución en QEMU (L121, «d-i integrity check») |

## 03-instalacion-iso.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| Entradas del menú, predeterminada, 10 s | `iso/preseed/boot/grub.cfg:39-51`, `iso/preseed/boot/isolinux.cfg` (`timeout 100`) | código; arranque de la entrada predeterminada: rondas 4-5 (trazado) |
| Secure Boot: cadena de Debian sin cambios | `docs/installer/results.md`: «firmware row uefi-sb: SecureBoot enabled» en 6 corridas GREEN de la ronda 5 | trazado |
| Valores propuestos es/MX/latam/America/Mexico_City | `iso/preseed/preseed.cfg` («Localisation»); L145: instalación atendida en consola sobre la ISO de la ronda 6 (UEFI QEMU), valores mostrados Español / México / Latinoamericano / Central; invitado con `America/Mexico_City`, `es_MX.UTF-8`, `latam` (`~/.cache/p17q/att-uefi/guest-check.txt`) | trazado |
| Orden y nombres de las pantallas (Select a language … Terminar la instalación); sin red: avisos de tarjeta e interfaz no detectadas; sin pregunta de dominio, método ni disco con un solo disco | `~/.cache/p17q/attended.log` y `att-uefi/screens.tsv` (L145): language, country, keyboard, no-nic-driver, no-nic, hostname, root-password ×2, user-fullname, user-name, user-password ×2, timezone, partman-lvm-confirm, partman-overview, partman-confirm, finish; textos en `att-uefi/screens/install-*.txt` | trazado (UEFI, un disco, sin red); BIOS (pregunta de GRUB) y dominio con red: código de d-i |
| LVM, todo en una partición, confirmaciones (propuesta *No*) | `iso/preseed/preseed.cfg` («Partitioning»: `lvm`, `atomic`); `lab/qemu-iso-attended.py` (cabecera: «the shown default is No»); L145 (confirmaciones de LVM, resumen y escritura pedidas); `iso/tests/preseed_test.sh` | trazado |
| Usuario en el grupo `sudo` | `iso/preseed/preseed.cfg:62` (FX-26) | código |
| Paquetes: estándar, SSH, `tlania`; sin espejo | `iso/preseed/preseed.cfg:65-66`; results.md («ISO only, 39 packages») | trazado |
| `safe-upgrade` con los paquetes del disco | `iso/preseed/preseed.cfg:72`; `iso/late/in-target.sh:85-86`; FX-90 (9d017ff), L124 | código; pendiente: ronda 6 de la ISO (results.md F2) |
| Debian de una fecha fija (snapshot), línea `# debian:` de `packages.tsv` | `iso/build-iso.sh:310`; `iso/lib/iso-build.sh:39` (`TLANIA_DEBIAN_SNAPSHOT`); `docs/release/repository.md` «ISO de la versión: snapshot de Debian fijado (FX-95)» (f7df503) | código; pendiente: ISO de la versión (T20.7) |
| 7-9 min de instalación desatendida, unos 2 min de primer arranque; atendida unos 10 min y unos 2 min hasta el acceso web; 2 vCPU / 4 GB / 20 GB sin red | results.md rondas 4-6: install 410-510 s, first boot 114-131 s; ronda 7b `~/.cache/isom9/runs/*/summary.txt`: install-end 460-512 s, ssh-up + firstboot-end 114-131 s (L164); L145: atendida 588 s, encendido → acceso web 121 s; `lab/qemu-iso-install.sh:70,143,194` y `-nic none` en la instalación | trazado |
| `debian.sources`; pool en `/var/lib/tlania/pool`; cdrom comentado; `/root/tlania-install.log` | `iso/late/in-target.sh:39-76`; `iso/late/late-di.sh:15-33`; `iso/lib/guest-checks.sh:26-33` (fuentes del pool, 43/0) | trazado |
| Medio `TLANIAANS`: `tlania-answers.cfg`, `firstboot.answers`, `late.sh` | `iso/preseed/early.sh`; `iso/tests/preseed_test.sh`; `lab/qemu-iso-install.sh:150` (answers.iso en cada corrida de las rondas 4-5) | trazado |
| Bloque `text`: ejemplo de `tlania-answers.cfg` (`d-i netcfg/enable boolean false` … `d-i finish-install/reboot_in_progress note`) | subconjunto de `lab/iso-answers.sh` (claves de prueba y de apagado omitidas), usado en las rondas 4-5 | trazado (como parte del archivo del arnés); el subconjunto exacto: código |
| `xorriso -as mkisofs -V TLANIAANS -J -r -o respuestas.iso respuestas/` | `lab/iso-answers.sh` (misma orden con `-quiet` y rutas del contenedor), rondas 4-5 | trazado |
| `openssl passwd -6` | `lab/iso-answers.sh` | trazado |
| «Failed to run preseeded command» | `iso/README.md`; `iso/preseed/preseed.cfg` (comentario de `late_command`) | código |

## 04-netinstall.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| `apt-get install -y wget` | paquete estándar de Debian | pendiente: ejecución de T20.7 fuera del laboratorio |
| `wget https://raw.githubusercontent.com/tlaniapbx/tlania-distro/v0.1.0-alpha.3/netinstall/tlania-netinstall.sh` | — | T20.7 |
| `bash tlania-netinstall.sh` | results.md «Netinstall (QEMU)»: run 1 exit 0, 300 s, 910 paquetes; run 2 exit 0, 3 s (`fx10/out-run2`), L108 | trazado contra un repositorio de prueba (`--repo`); contra el repositorio publicado: T20.7 |
| `bash tlania-netinstall.sh --yes --reboot` | `netinstall/tests/test-netinstall.sh:368,417` (`--yes` con `--repo`) | `--yes` trazado; `--reboot`: código |
| Opciones, mensajes, registro, código 1 sin cambios | `netinstall/tlania-netinstall.sh` (`usage`, `refuse`, `die`); `netinstall/tests/preconditions_test.sh` | trazado |
| Tiempos (300 s / 910 paquetes desde una base de 251; 4549 s / 838 paquetes; segunda ejecución 3-6 s; primer arranque 22 s / unos 80 s); QEMU 4 vCPU / 6 GB | results.md «Netinstall (QEMU)»; `~/.cache/fx10/logs/qemu-2.log:126` (`251`, `dpkg-query` de la base); `netinstall/tests/test-netinstall.sh:168` (`QEMU_SMP` 4, `QEMU_MEM` 6144); fila del contenedor: commit `0c8d589` (T17.4, la página 04 de entonces; el registro de esa ejecución no se conservó) | trazado; fila del contenedor: solo el commit |
| URL oficial del repositorio | `tlania-release/src/tlania.sources`; E1 | ver «Hallazgos» |

## 06-primer-arranque.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| Primer arranque: `Installing TlaniaPBX, please wait...`, después 4 diálogos «Tlania password configuration (Screen N of 4)» (MariaDB ×2, `admin` ×2), idioma; sin pregunta de controlador SIP | `tlania-firstboot/tlania-admin-passwords:1598` (estado), `:526,544,722` (títulos), `action_initPasswords` (instala la PBX antes de pedir contraseñas); L145 `~/.cache/p17q/att-uefi/screens.tsv` (firstboot 604 s estado, 660-694 s los 4 diálogos); diálogo de idioma: `tlania-config_helpers/tlania-change-language` (`--radiolist`, propone `es`); `tlania-change-sip:52-57` (FX-63) | trazado (contraseñas); diálogo de idioma: código, no registrado por el arnés de L145 |
| Bloque `text`: `TLANIA_MARIADB_PASSWORD=…`, `TLANIA_ADMIN_PASSWORD=…` | `lab/iso-answers.sh` (`firstboot.answers`), primer arranque de cada corrida de las rondas 4-5 (first boot 114-131 s); `docker/README.md` «Primer arranque en el contenedor» (E1) | trazado |
| `tlania-admin-passwords --cli init` | `tlania-firstboot/README.md` («Sin consola»); `tests/admin_passwords_test.php` | trazado (prueba) |
| Marcadores, reintentos, certificado, tabla temporal | `tlania-firstboot/README.md`; L48; `iso/lib/guest-checks.sh:63-66` (marcadores y archivo de respuestas borrados, 43/0) | trazado |
| `asterisk -rx 'core show settings' \| grep 'Default language'` | E1: `Default language: es`; T15.7 | ejecutado (T20.1) |
| `asterisk -rx 'core show sound vm-intro'` | E1: `Language es: alaw, g722, gsm, ulaw` | ejecutado (T20.1) |
| `systemctl is-system-running` | E1: `running` | ejecutado (T20.1); ISO: pendiente: ronda 6 (no está en `guest-checks.sh`) |
| `systemctl --failed` | `iso/lib/guest-checks.sh:83` (rondas 4-5, 43/0); E1: `0 loaded units listed.` | trazado |
| `systemctl is-active asterisk apache2 php8.4-fpm mariadb cyrus-imapd postfix` (+ `fail2ban prosody tlania-firewall`) | `iso/lib/guest-checks.sh:78-81` (todas salvo `tlania-firewall`, rondas 4-5); E1: nueve `active` | trazado; `tlania-firewall`: ejecutado (T20.1) |
| `nft list table inet tlania` | `iso/lib/guest-checks.sh:87` (rondas 4-5); E1 | trazado |
| `cat /sys/module/apparmor/parameters/enabled` | `iso/lib/guest-checks.sh:97` («AppArmor enabled» = `Y`, rondas 4-5) | trazado (en el contenedor da `N`, ver página 10) |
| `ls /var/lib/tlania-firstboot/` | `iso/lib/guest-checks.sh:63`; E1: vacío | trazado |
| Menú **Sistema → Preferencias → Idioma** | `tlania-framework/framework/menu.xml` (`preferences`, `language`); `es.lang` | código |
| 598 + 1344 locuciones | `tlania-sounds-es-mx` | código |

## 07-migracion-desde-issabel.md

La página lleva además su propia tabla «Fuentes» (T20.1c).

| Comando | Evidencia | Estado |
|---|---|---|
| `tlania-export --output /root/tlania-export --dry-run` | `tests/migration/rehearse.sh:165` (`--output $EXP --dry-run`); `tlania-framework/tests/tlania_export_test.sh` (88/0 en centos:7, rockylinux:8, almalinux:10, L118); `docs/migration/known-limits.md` «Medidas» | trazado (ensayo T18.5 y prueba) |
| `tlania-export --output /root/tlania-export` | `rehearse.sh:165`; known-limits «Medidas» (27 s, 71 MB) | trazado |
| `tlania-export --output /root/tlania-export --passphrase-file /root/frase-export` | `tlania_export_test.sh:428-437` (cifra y descifra con gpg); `rehearse.sh:161-165` (`EXPORT_PASSPHRASE_FILE`), `rehearse_test.sh:44` (con stubs) | trazado (prueba); ensayo cifrado: pendiente: T18.6 (casilla 18-246) |
| `(cd /root/tlania-export && sha256sum -c SHA256SUMS)` | `rehearse.sh:168,199` (`cd $EXP && sha256sum -c --quiet SHA256SUMS`, en los dos lados) | trazado |
| `scp -rp /root/tlania-export <usuario>@<servidor>:` | `rehearse.sh` copia con `ssh`/`tar` como `root` (`mig_put`), no con `scp` a un usuario normal | pendiente: T18.6 (copia como usuario normal) |
| `tlania-import --dry-run /home/<usuario>/tlania-export` | `rehearse.sh:40` (`import-dry`); L118 (dry-run sobre (b): 72/72 elementos) | trazado; con un directorio de otro usuario: `tlania_import_test.sh` (109/0, L118) |
| `tlania-import /home/<usuario>/tlania-export` | `rehearse.sh:41`; L118 (11/11 pasos); known-limits «Medidas» (59 s) | trazado |
| `tlania-import --passphrase-file /root/frase-export /home/<usuario>/tlania-export/tlania-export-<UTC>.tar.gpg` | `rehearse.sh:226-227`; `tlania_import_test.sh:206,260-263` | trazado (prueba) |
| `tlania-import --status`, `--rollback` (en línea) | `tlania_import_test.sh:215-219`; E1: `no import recorded on this system`, rc 0; `--rollback`: known-limits «Medidas» (62 de 62) | trazado |
| Copia de `tlania-export` a `/usr/local/sbin/` en el origen | E1: `/usr/bin/tlania-export` existe en Tlania (`tlania-framework` 5.0.0.44); `/usr/local/sbin` está en el `PATH` de `root` en CentOS 7 / Rocky 8 | código; corregido en T20.1 (antes `/root/`, que chocaba con `--output /root/tlania-export`) |
| `timedatectl` (en línea) | `docs/migration/known-limits.md` L12 | código |

## 08-respaldo-restauracion.md

| Hecho | Evidencia | Estado |
|---|---|---|
| Menú Respaldar/Restaurar | `tlania-system/menu.xml:102`; `modules/backup_restore/lang/es.lang` | código |
| `/var/www/backup`; nombre `tlaniabackup-<YmdHis>-xx.tar`; subida `-up.tar`; 3 GB | `tlania-system/modules/backup_restore/index.php:566-567,1045`; `libs/backupFiles.lib.php:56,100`; L109 (respaldo y subida en la imagen de HEAD) | trazado |
| Restauración (separada, con estado) | L102 (restauración en las rondas de la ISO: STATE ok, tablas idénticas); FX-64 | trazado |
| Restauración de `issabelbackup-*.tar` | `tlania-system/tests/backup_issabel5_restore_test.php` | trazado (prueba) |
| `/etc/sasldb2` en el respaldo | `backupengine:277-279`; `debian13.conf:85` | código; pendiente: respaldo → restauración en otra VM (T19.7) |
| Respaldos programados y borrado por antigüedad | `index.php:272-289` (`automatic_backup`, `createCronFile`) | código |

## 09-firewall-fail2ban-portknock.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| Puertos por defecto de una instalación nueva | E1: `nft list table inet tlania` acepta TCP 22, 25, 80, 110, 143, 443, 587, 993, 995, 4445, 5060, 5061, 5222, 5281, 8088-8089, 9090 y UDP 69, 67-68, 2727, 4569, 5004-5082, 5036, 10000-20000 (más DHCPv6 local, regla base); `1_schema.sql:38-56` + `version_sql/*` (3: DHCPD, 4: FOP2) | ejecutado (T20.1); filas DHCP y FOP2 agregadas en T20.1 |
| `systemctl is-active tlania-firewall` | `tlania-security/tests/deb_lifecycle_test.sh:86-89` (L39); E1: `active` | trazado |
| `nft list table inet tlania` | `iso/lib/guest-checks.sh:87-88` (rondas 4-5); E1 (12 cadenas y conjuntos) | trazado |
| `fail2ban-client -t` | `deb_lifecycle_test.sh` (L39); E1: `OK: configuration test is successful` | trazado |
| `fail2ban-client set sshd banip 192.0.2.10` | `docs/debian/spikes/S-F2B.md:40-62`; E1: `1` | trazado |
| `fail2ban-client status sshd` | ídem; E1: `Banned IP list: 192.0.2.10` | trazado |
| `fail2ban-client set sshd unbanip 192.0.2.10` | ídem; E1: `1`, lista vacía después | trazado |
| 16 jaulas, 5 intentos, 43200 s, `ignoreip` | `tlania-security/setup/etc/fail2ban/jail.d/tlania.conf:8-120`; E1 (`Number of jail: 16`) | trazado |
| Menús en español | `tlania-security/menu.xml:10-75`; `es.lang`; pages 84/0 (rondas 4-5) | trazado |
| Interfaz `ens18` | `docs/debian/spikes/S-NET.md:40-41` | trazado |
| Etapas de port knock en un sistema de la ISO | `tlaniaPBX/tests/real-server/portknock` | pendiente: batería de laboratorio (T19.2, etapa de port knock) |

## 10-apparmor.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| `cat /sys/module/apparmor/parameters/enabled` | `iso/lib/guest-checks.sh:97` (`Y`, rondas 4-5) | trazado |
| `aa-status` | `docs/debian/spikes/S-APPARMOR.md:22-69` (3 perfiles en enforce) | trazado (spike sobre Debian 13); ISO: pendiente: ronda 6 |
| `ps -eZ \| grep -E "apache2\|php-fpm\|mariadbd\|master"` | ídem | trazado (spike); con `tlania-asterisk`: pendiente: ronda 6 |
| `journalctl -k -b \| grep -i "apparmor.*DENIED"` | `iso/lib/guest-checks.sh:98-101` («AppArmor: 0 DENIED in this boot», rondas 4-5); `tlaniaPBX/tests/real-server/10_platform.sh:31-63` | trazado |
| Sin perfil de Tlania en enforce | D32 | trazado |
| Contenedor sin AppArmor | E1: `enabled` = `N` | ejecutado (T20.1) |
| Gestor de incidencias | `tlania-release/src/tlania.origins:3` (`Bugs:`) | código; URL pública: T20.7 |

## 11-correo.md

| Hecho | Evidencia | Estado |
|---|---|---|
| Cyrus 3.10 + Postfix `lmdb` + SASL; `/mail/` | `tlania-email_admin/README.md`; spike S-MAIL; `packages.tsv` ronda 5 (`cyrus-imapd` 3.10.2) | trazado |
| `cyrus-pop3d` obligatorio; desvío de `imapd.conf`/`cyrus.conf` | `tlania-email_admin/debian/control`; L45 | trazado |
| Roundcube por Recommends; `RCUBE_CONFIG_PATH` | T16.1; `tlania-email_admin/debian/control:30`; L115 (`roundcube-plugins` llega al pool por Recommends) | trazado |
| 587 con STARTTLS, jaula `postfix-sasl` | `tlania-email-config:210`; E1 (587 aceptado, jaula `postfix-sasl`) | trazado |
| Menús Dominios, Cuentas, SMTP Remoto, Webmail | `tlania-email_admin/menu.xml`; `es.lang`; pages 84/0 | trazado |
| Entrega, IMAP y webmail de extremo a extremo | L91 (FX-67: 451 → 250 de extremo a extremo); L127 (subida real a Roundcube, FX-89); func-b 459/0 en las rondas 4-5 | trazado |
| Pruebas de red de SpamAssassin apagadas (`dns_available no`, `skip_rbl_checks 1`); puntuación local activa | `tlania-email_admin/setup/etc/spamassassin/tlania-network-tests.cf`; `tlania-email_admin/tests/e2_spam_network_tests_off_test.sh` (lint, 0 consultas DNS, GTUBE marcado); FX-112 (consulta a `fresh.fmb.la` en el ensayo de egress de T19.3, VM 204) | trazado (prueba del paquete); en la VM: T19.3 de rc2 con 0 consultas a terceros (L192, `docs/baseline/deb13/egress-lab-rc2.md`) |
| `spamassassin --lint` | `tests/e2_spam_network_tests_off_test.sh` (con el archivo, en un contenedor Debian 13 con `spamassassin` 4.0.1) | trazado |
| `systemctl restart spamd` | `tlania-email_admin/setup/usr/share/tlania/privileged/spamconfig` (unidad `unit.spamd`) | código |
| Correo hacia Internet | — | sin probar (página 15) |

## 12-troncales.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| Campos de la troncal, pasarela, equivalencias | guía de laboratorio de la troncal GXW410x (tlaniaPBX, `11-troncal-gxw410x.md`) | trazado en la versión de desarrollo anterior; pendiente: troncal real (la pasarela está fuera de límites, D37) |
| Menús Conexiones → Líneas troncales / Rutas entrantes / Rutas Salientes | `tlaniaPBX/core/module.xml:37-40`; catálogos `es_ES`; pages 84/0 | trazado |
| `asterisk -rx "pjsip show endpoint trunk2" \| grep -E "context\|allow\|direct_media"` | E1 con el endpoint `sipp`: `allow : (ulaw\|alaw)`, `context : test`, `direct_media : false`; `tlaniaPBX/tests/real-server/01_extensions.sh:36` | ejecutado (T20.1, otro endpoint); con `trunk2`: pendiente: troncal real (D37) |
| `asterisk -rx "pjsip show aor trunk2" \| grep max_contacts` | E1 con `sipp`: sin salida (el endpoint de prueba no tiene AOR) | pendiente: troncal real (D37) |
| `asterisk -rx "pjsip show identify trunk2"` | E1 con `sipp`: la orden responde | pendiente: troncal real (D37) |
| `asterisk -rx "pjsip show contacts"` | `tlaniaPBX/tests/real-server/02_register.sh:12`, `06_transport.sh:14,26`, batería 187/0/1 en las rondas 4-5 | trazado |
| `asterisk -rx "pjsip show channelstats"` | E1: `No objects found.` (sin llamadas) | ejecutado (T20.1); durante una llamada: pendiente: troncal real |
| Bloque `ini`: contexto `[tlania-test-echo]` | E3: agregado a `extensions_custom.conf`, `dialplan show` = 1 extensión, 6 prioridades; una llamada `Local/` dejó una grabación `test-echo-*.wav` | ejecutado (T20.1) |
| `asterisk -rx "dialplan reload"` | E3: `Dialplan reloaded.`; `fax_td17.sh:71` | trazado |
| `asterisk -rx "channel originate PJSIP/trunk2/sip:<número>@<IP-de-la-pasarela>:5062 extension s@tlania-test-echo"` | E3 con `Local/s@tlania-test-echo` (contexto renombrado, `rename/map.tsv`) | pendiente: troncal real (D37) |

## 13-webrtc.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| Dispositivo «PJSIP WebRTC Device» con valores propuestos | `tlaniaPBX/tests/real-server/01_*.sh` (`mkext 7906 webrtcpjsip_generic`), batería 187/0/1 en las rondas 4-5 | trazado |
| `wss://<servidor>:8089/ws`, `transport=ws`, `*43` | `tlaniaPBX/tests/real-server/06_transport.sh:25-29`, rondas 4-5 | trazado |
| `asterisk -rx "pjsip show contacts"` | `06_transport.sh:26` (contacto `7906/` por WSS), rondas 4-5 | trazado |
| 8089 abierto por defecto | E1 (`tcp dport 8088-8089`) | ejecutado (T20.1) |
| Let's Encrypt | `tlania-security/menu.xml:75` | sin probar (página 15) |
| «abra `https://<servidor>:8089/` una vez» | práctica habitual con certificados autofirmados | pendiente: navegador real (laboratorio) |

## 14-actualizaciones.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| `apt update` | T16.1 Evidencia (`apt-get update` con el origen firmado); L95 (QEMU, actualización del conjunto) | trazado contra staging; repositorio publicado: pendiente: T19.3 |
| `apt full-upgrade` | L95 (QEMU: actualización viejo → nuevo con `apt full-upgrade` limpia) | trazado contra staging; repositorio publicado: pendiente: T19.3 |
| `apt-config dump \| grep 'Origins-Pattern::'` | E1: una línea, `origin=Debian,codename=${distro_codename}-security,label=Debian-Security`; T16.4 (28c886c, 8/0) | trazado |
| `apt-config dump \| grep -E 'Automatic-Reboot\|Package-Blacklist'` | E1: `Automatic-Reboot "false"` | ejecutado (T20.1) |
| `needrestart -b` | L106 (QEMU: lista `asterisk.service` tras una actualización de seguridad de una biblioteca; FX-21) | trazado (la imagen de docker no trae `needrestart`) |
| `asterisk -rx 'core show channels count'` | E1: `0 active channels`, `0 active calls` | ejecutado (T20.1) |
| `systemctl restart asterisk` | E1: después `active` | ejecutado (T20.1) |
| `apt list -a tlania-framework` | E1: `tlania-framework/now 5.0.0.44 all [installed,local]` (sin repositorio en el contenedor) | ejecutado (T20.1); varias versiones: pendiente: repositorio publicado (T19.3) |
| `apt install tlania-framework=<versión>` | `docs/release/updates.md:132` | pendiente: repositorio publicado con dos versiones (T19.3) |
| Prioridad 600, suites, `Enabled:`, `Signed-By` | `tlania-release/src/tlania.sources`, `src/tlania.pref`; E1 (tres estrofas: testing `yes`, `tlania-13` `no`, deb-src `no`) | trazado |
| **Sistema → Canal Beta** cambia `Enabled:` | `tlania-system/menu.xml:80`; `betachannel:27-35` | código |
| **Sistema → Actualizaciones → Paquetes** | `tlania-system/menu.xml:86-91`; pages 84/0 | trazado |
| Asterisk nunca se reinicia solo; `needrestart -b` lo informa | L106; `docs/release/updates.md:20,115-117` | trazado; corregido en T20.1 (el manual citaba una marca «reinicio pendiente» que no existe) |

## 15-limites-conocidos.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| Fallo único tras `install_amp` interrumpido | L48 | trazado |
| El primer arranque reintenta sin límite (Cyrus, contraseña web, scripts del spool; `install_amp` tras 3 intentos); el certificado solo avisa; firewall sin activar y archivo de respuestas en el disco mientras fallen las contraseñas; `journalctl -u tlania-firstboot`, `sudo tlania-admin-passwords --apply-spool`, `sudo change-passwords` solo con el primer arranque terminado | `odd/tasks/tlania-debian13/fixes.md` FX-116, FX-118; `tlania-firstboot/tlania-firstboot` (pasos 1-3 de la cabecera, `first_boot_done`), `tlania-admin-passwords` (`run_first_boot_init`, `run_generate_self_signed`, `--apply-spool`), `tlania-firstboot.service`; `debian/changelog` (5.0.0.15-5.0.0.19; la rc2 lleva 5.0.0.19, `lab/rc-commits.tsv` a43b0f7); `tests/firstboot_run_test.sh`, `tests/admin_passwords_test.php`; `docs/release/known-limits-0.1.0-alpha.3.md` K28 | trazado (prueba del paquete); en la VM: sin ensayar |
| Primer arranque a medias con 5.0.0.16 o anterior (solo sistemas de alpha.2 o antes): contraseña web sin fijar; `sudo change-passwords` | FX-118 (corregido en 5.0.0.17); `tlania-firstboot/debian/changelog` (5.0.0.17, 5.0.0.18); `tlania-admin-passwords` (`tlania_cli_mysql_passwd`); `debian/change-passwords.8`; `docs/release/known-limits-0.1.0-alpha.3.md` K29 | código |
| Actualizar desde alpha.2 o rc1: Roundcube a medio configurar; `tlania-email-admin` 5.0.0.38 y `sudo dpkg --configure -a` | `odd/tasks/tlania-debian13/fixes.md` FX-133; L191 (T19.3 de rc1 en rojo), L192 (T19.3 de rc2 `UPGRADE: PASS`); `tlania-email_admin/debian/changelog` (5.0.0.37, 5.0.0.38); `docs/release/known-limits-0.1.0-alpha.3.md` K31 | trazado (fila de actualización de rc2); la recuperación en un sistema afectado: código |
| XMPP (prosody) tras un arranque sin red: servidores raíz hasta reiniciarse; solo servidor a servidor | `odd/tasks/tlania-debian13/fixes.md` FX-111; L184 (VM 203 sin red); `tlania-prosody-auth/debian/changelog` (1.0.12) | código; arranque sin red con 1.0.12: pendiente: laboratorio (T19.3) |
| Sin actualización en sitio | A8, D22; `phase-18-migration.md:4` | trazado |
| Sin DAHDI en 0.1.0 alpha; `dahdi-dkms` de Debian compila y carga `wctdm24xxp` | D33; `docs/debian/spikes/S-DAHDI.md`; `docs/release/known-limits-0.1.0-alpha.3.md` K1 | trazado; tarjeta: pendiente: laboratorio (T19.4) |
| Archivos de DAHDI de `root` (salvo `system.conf`); la página DAHDI los escribe con `tlania-helper dahdiconfig` (`tlaniapbx` 2.12.0.37, `tlania-system` 5.0.0.39), que valida cada valor; `dahdi_cfg` por el asistente (`tlaniapbx` 2.12.0.41, `tlania-system` 5.0.0.42); aviso si rechaza o falla | `odd/tasks/tlania-debian13/fixes.md` FX-109, FX-110; L183, L184, L186; `tlaniaPBX/debian/changelog` (2.12.0.37, 2.12.0.41), `tests/dahdiconfig_privileged_test.php`; `tlania-system/debian/changelog` (5.0.0.39, 5.0.0.42), `tests/dahdiconfig_actions_test.php` | código; con tarjeta: pendiente: laboratorio (T19.4) |
| Validación de esta versión sobre la rc2: desde cero dos veces, instalación BIOS y UEFI con dos pasadas de la batería completa, páginas y pruebas funcionales, sin red, salida de red, actualización con `apt` desde un repositorio de prueba, migración, reinicios, respaldo y restauración, filas de CPU (física x86-64-v2 y emuladas); AppArmor sin denegaciones nuevas | L181 (D-L181); L192, L193; `docs/installer/results.md` («rc rows (T19.6)»); `docs/baseline/deb13/battery-lab-rc2.md`; `docs/baseline/deb13/egress-lab-rc2.md`; `docs/release/known-limits-0.1.0-alpha.3.md` K2, P12 | trazado (rc2); redacción final: T20.7 |
| Procesador físico x86-64-v1 sin probar; instalación atendida sin ejecutar con la ISO de rc2; llamadas a la red telefónica pública sin probar | `docs/release/known-limits-0.1.0-alpha.3.md` K2, K6, K8; L193 (T19.2: las dos instalaciones de rc2 con disco de respuestas) | trazado (sin probar) |
| Integración continua detenida: sin publicación de prueba, sin conclusión de CI de los commits de la versión, sin comparación de reproducibilidad | L189, L191, L192; `docs/release/known-limits-0.1.0-alpha.3.md` P11; `docs/release/verify-rc-handoff.md` (sección 5a, D1) | trazado (bloqueado: Actions) |
| Actualización con `apt` contra el repositorio publicado | `docs/release/known-limits-0.1.0-alpha.3.md` K15 | T20.7 |
| Ensayos generales en el laboratorio con una ISO de prueba (respaldo y restauración, migración, reinicios, instalación sin red, salida de red); no son resultado de la versión | L184, L185, L187 (ISO solo para el laboratorio, sha256 721c5f50…); `docs/release/known-limits-0.1.0-alpha.3.md` K2, P10 | trazado (ensayos, no evidencia de rc) |
| Prueba de resistencia de 24 horas con el generador SIPp en el mismo servidor que se prueba | L191 (D-L191 a); `docs/release/known-limits-0.1.0-alpha.3.md` K30; `odd/tasks/tlania-debian13/phase-19-validation.md` T19.7 | trazado; resultado: prueba de rc2 en laboratorio (T19.7, 2026-11-29T17:03Z a 2026-11-30T17:03Z; evidencia `<home>/d13/runs/rc2/t19.7/soak-20261129T170119Z-3879363`, fuera del repositorio) |
| Filtro antispam: pruebas de red apagadas, puntuación local activa, menos spam detectado; se pueden encender | `odd/tasks/tlania-debian13/fixes.md` FX-112; L187; `tlania-email_admin/debian/changelog` (5.0.0.32); `docs/release/known-limits-0.1.0-alpha.3.md` K27; `11-correo.md` («Filtro antispam (SpamAssassin)») | trazado (prueba del paquete); en la VM: T19.3 de rc2 con 0 consultas a terceros (L192, `docs/baseline/deb13/egress-lab-rc2.md`) |
| Issabel 4/5 de mejor esfuerzo | `docs/migration/known-limits.md`; notas de la versión | trazado |
| Fuera de alcance; sin servicios en línea | D14, D12 | trazado |
| Sesión de la interfaz web: vence tras 24 minutos sin actividad | L172 (D-L172); FX-107; `docs/release/known-limits-0.1.0-alpha.3.md` K12 | trazado |
| Lo que queda después de purgar | D40; `tests/deb/seam.sh` (`purge-all`, `purge-order`); L107 | trazado |
| `sudo mariadb -e "DROP DATABASE IF EXISTS asterisk; DROP DATABASE IF EXISTS asteriskcdrdb;` | E4: rc 0; después solo quedan `information_schema mysql performance_schema sys` | ejecutado (T20.1, sin la purga previa de los paquetes) |
| `sudo rm -f /etc/tlania.conf /etc/amportal.conf /etc/tlaniapbx.conf /etc/sasldb2` | E4: rc 0 | ejecutado (T20.1) |
| `sudo rm -rf /etc/ssl/tlania /etc/asterisk /var/lib/asterisk /var/spool/asterisk /var/log/asterisk` | E4: rc 0 | ejecutado (T20.1) |
| Lista final desde las condiciones de salida de la validación | `docs/release/known-limits-0.1.0-alpha.3.md` (lista final para rc2, L195; sección 7: dónde aparece cada punto) | trazado (rc2); resultado de la prueba de 24 horas: pendiente: laboratorio (T19.7) |

## Ejecuciones de T20.1

Ejecutadas el 2026-11-23 sin laboratorio y sin QEMU. Las salidas completas quedaron en la máquina
de desarrollo bajo `~/.cache/t201b/` (`checks.out`, `echo.out`, `purge.out`, `p02/p02.out`).

- **E1** — contenedor desechable de `tlania/pbx:deb13` (paquetes de HEAD, FX-93: `tlania-framework`
  5.0.0.44, `tlania-asterisk` 24.0.0-11, `tlania-release` 0.1.0~alpha2) con systemd y `NET_ADMIN`,
  después de su primer arranque (`systemctl is-system-running` = `running`): las órdenes de las
  páginas 06, 09, 12, 14 tal como están escritas (con el endpoint de prueba `sipp` en lugar de
  `trunk2`), `tlania-import --status`, la cabecera de `tlania.sources` y la lista de puertos de
  `nft list table inet tlania`. `needrestart` no está en la imagen (rc 127).
- **E2** — las tres órdenes de la página 02, tal como están escritas, en un directorio con el
  `SHA256SUMS`, el `SHA256SUMS.asc` y la ISO de la ronda 5 (`~/.cache/isom6/iso-out/`, sha256
  `6d91ecc8…`) y la clave `/usr/share/keyrings/tlania-archive-keyring.pgp` del contenedor E1;
  GnuPG con un `GNUPGHOME` vacío. Las tres terminaron con rc 0.
- **E3** — en el mismo contenedor: el bloque `ini` de la página 12 agregado a
  `/etc/asterisk/extensions_custom.conf`, `dialplan reload`, y una llamada
  `channel originate Local/s@tlania-test-echo application Wait 4`, que dejó una grabación.
- **E4** — el bloque «Para borrarlo todo» de la página 15 en el mismo contenedor, al final (sin la
  purga previa de los paquetes).

## Hallazgos para otras tareas

- `netinstall/tlania-netinstall.sh:39` fija `OFFICIAL_REPO` en la URL antigua de una cuenta
  personal, distinta de la de `tlania-release/src/tlania.sources` (`https://tlaniapbx.github.io/tlania-repo/debian`,
  E1); la página 04 no cita la URL por defecto del script. Corregir el script antes de T20.7 (FX-52).
- La imagen `tlania/pbx:deb13` no trae `needrestart` (solo afecta a las pruebas en docker).

## Comprobación de comandos

`bash tests/docs/manual_trace_test.sh` toma la primera línea de cada comando de los bloques `sh`,
`bash`, `console` y sin etiqueta de cada página (las líneas sangradas o que siguen a una `\`
continúan el comando; se quita el comentario final ` # …`) y comprueba que aparece entre comillas
invertidas en la primera celda de una fila de la sección `## <página>` de este archivo. Termina con
código 1 si falta alguna fila.
