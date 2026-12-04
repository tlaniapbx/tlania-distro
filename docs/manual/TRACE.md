# Trazabilidad del manual

Archivo para desarrolladores (no enlazado desde el índice). Una fila por comando en bloque de
código y por hecho comprobable del manual, con la evidencia que lo respalda. Estados:

- **trazado**: ejecutado durante la validación de la versión (ISO, netinstall, batería, pruebas de los paquetes),
  con la referencia indicada (`docs/installer/results.md`, el registro de una ejecución descrita en la
  propia fila, una prueba o una prueba de viabilidad en `docs/debian/spikes/`);
- **ejecutado (2026-11-23)**: ejecutado tal como está escrito el 2026-11-23 durante la revisión del manual, fuera del
  laboratorio (ver «Ejecuciones de la revisión del manual» al final); la salida observada va en la fila;
- **código**: tomado del código fuente o de `--help`, sin una ejecución registrada;
- **pendiente: <ejecución>**: falta la ejecución indicada (laboratorio, ronda 6 de la ISO, validación en laboratorio);
- **al publicar**: se completa con la publicación (marcador entre dobles corchetes angulares en la página).

Hechos actuales de la versión: Tlania 0.1.0-alpha.3, ISO `tlania-0.1.0-alpha.3-amd64.iso`,
Debian 13 "trixie", Asterisk 24 (`tlania-asterisk` 24.0.0-11), PHP 8.4 (`php8.4-fpm` 8.4.28),
MariaDB 11.8 (`mariadb-server` 11.8.9) — `~/.cache/isom6/iso-out/packages.tsv` de la ronda 5
(`docs/installer/results.md`, «ISO builds»).

Los bloques de código con etiqueta `text` o `ini` son contenido de archivos (preseed, archivo de
respuestas, dialplan), no órdenes; tienen su fila igualmente.

## README.md (índice)

| Hecho | Evidencia | Estado |
|---|---|---|
| Debian 13 + Asterisk 24 LTS, frase sobre Debian | decisión de adoptar Debian 13 y Asterisk 24 LTS (`docs/debian13-asterisk23-proposal.md`) y frase de atribución de `NOTICE` | trazado |
| Versión `0.1.0-alpha.3`, canal `tlania-13-testing` | `docs/release/notes-0.1.0-alpha.md:3-4`; `tlania-release/src/tlania.sources`; `/etc/apt/sources.list.d/tlania.sources` en el contenedor (E1) | trazado |
| Interfaz en español por defecto, menús traducidos | `tlania-config_helpers/tlania-change-language:63-65`; `tlania-framework/framework/html/lang/es.lang`; pages 84/0 en las rondas 4-5 | trazado |
| Nombres de servicios de Debian | `tlania-config_helpers/platform/platform.d/debian13.conf:11-36`; `iso/lib/guest-checks.sh:78-81` (43/0, rondas 4-5) | trazado |
| `bash tools/manual-pdf/build.sh --check` | `tools/manual-pdf/README.md`; `tests/manual-pdf/manual_pdf_test.sh` (17 de 17); construcción real con `--check` en la prueba de la interfaz web | trazado |
| La guía ilustrada de la interfaz web (`ui/`): figuras con cuadros rojos numerados, registro de fallas y ramas de reparación | `tests/docs/failures_register_test.sh`, `tests/docs/test_report_test.sh` y `tests/docs/manual_shots_test.sh` | trazado |

## 01-requisitos.md

| Hecho | Evidencia | Estado |
|---|---|---|
| x86-64-v1 o más reciente; tabla de tipos de CPU de QEMU | `docs/installer/results.md` rondas 5 y 6: filas `*-qemu64-*` «CPU row v1: no level above the baseline» y `*-nehalem-*` «x86-64-v2 supported, v3 not» (6 corridas cada una por ronda), todas GREEN, en BIOS, UEFI y UEFI-SB; ronda 7b (`~/.cache/isom9/runs/*/checks.txt`, `grep -h 'CPU row' \| sort \| uniq -c`: 6 y 6); `host`: todas las etapas (pages, func-a, func-b, batería) en las mismas rondas | trazado (solo CPU emuladas en QEMU; sin fila de hardware real en esas rondas; la fila de hardware real está en la fila siguiente) |
| 2 vCPU, 4 GB, 20 GB (medido en QEMU) | `lab/qemu-iso-install.sh:70` (`memory=4096`), `:143` (`-smp 2`), `:194` (disco 20G); todas las corridas GREEN de las rondas 4-7b | trazado |
| Unos 3 GB de `MemAvailable` de 4 GB con la central en marcha y durante 30 minutos de llamadas | `~/.cache/soak197/run1/soak-20261124T011124Z-3285676/soak.tsv` (columna `mem_avail_kb`: 3200164 al inicio, 3189680 al final, 7 muestras, 173 llamadas, `SOAK: PASS`; prueba de 30 minutos de llamadas sobre la ISO de la ronda 7b); invitado UEFI con los 4096 MB por defecto del arnés | trazado |
| Disco virtual: 3,46 GiB tras instalar y primer arranque; 3,92 GiB tras las pruebas y 30 min de llamadas | `qemu-img info -U ~/.cache/p17q/att-uefi/disk.qcow2` («disk size: 3.46 GiB», instalación atendida de la ronda 6); `qemu-img info -U ~/.cache/soak197/run1/disk.qcow2` («disk size: 3.92 GiB», prueba de 30 minutos); espacio asignado en el archivo qcow2, cota superior del espacio usado | ejecutado (2026-11-23) |
| Tabla de puertos | `nft list table inet tlania` en el contenedor (E1): cada puerto de la tabla está aceptado | ejecutado (2026-11-23); ISO: pendiente: ronda 6 |
| Fila en un procesador físico x86-64-v2 en el laboratorio, en verde sobre rc2 (BIOS y UEFI, CPU `host`); la versión candidata se probó también en el laboratorio | `docs/installer/results.md` sección «rc rows»: `tlania-0.1.0-alpha.3-rc2` (VM 206 UEFI y VM 202 BIOS, `host` (real v2), GREEN; anfitrión x86-64-v2); salida de `tools/release/rc-evidence.sh` para rc2: «T19.6: PASS (4 lab row(s), 1 QEMU row(s), all GREEN, no copied row)»; antes, tras decidir volver a usar el laboratorio Proxmox (en lugar de solo QEMU), un ensayo con alpha.2 en la VM 202 con CPU `host`: comprobaciones 45/0, `CPU row v2: x86-64-v2 supported, v3 not`, páginas 84/0 (no es evidencia de la versión candidata) | ejecutado (filas de CPU sobre rc2); redacción final: al publicar |
| DAHDI experimental: una tarjeta analógica detectada y configurada, sin llamadas | `docs/debian/spikes/S-DAHDI.md` «Seguimiento de la prueba con tarjeta (2026-12-02)»; `docs/release/known-limits-0.1.0-alpha.3.md` K1 | trazado; con tarjeta: VM 205 del laboratorio |

## 02-descarga-y-verificacion.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| `gpg --show-keys tlania-archive-keyring.pgp` | E2: `A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A`, `[C] [caduca: 2031-11-20]`, subclave `[S] [caduca: 2028-11-20]` | ejecutado (2026-11-23) |
| `gpgv --keyring ./tlania-archive-keyring.pgp SHA256SUMS.asc SHA256SUMS` | E2: «Firma correcta», clave `F612214267D887A14FCB03FA8FB57350DD0CF4F7`, rc 0; `iso/build-iso.sh:549` (la misma orden en cada construcción) | ejecutado (2026-11-23) |
| `sha256sum -c SHA256SUMS` | E2: `tlania-0.1.0-alpha.2-amd64.iso: La suma coincide`, rc 0; `iso/build-iso.sh:547` (una sola línea, la ISO) | ejecutado (2026-11-23) |
| Huellas, algoritmo y vencimientos de la clave | `docs/release/key-rotation.md:12-16`; E2 | trazado |
| Huella en la cabecera de `tlania.sources` | E1 (`head -5`: «fingerprint A6D2 4829 … 9BC9 9E1A») | ejecutado (2026-11-23) |
| Archivos de la clave en la raíz del sitio | `docs/release/repository.md` («Estructura del árbol publicado») | código; sitio público: al publicar |
| Nombre `tlania-0.1.0-alpha.3-amd64.iso`, unos 1,4 GB | `docs/installer/results.md` «ISO builds» (Output; 1457127424 bytes en las rondas 4 y 5) | trazado; tamaño exacto de la ISO publicada: al publicar |
| URL de descarga | — | al publicar |
| ISO híbrida grabable en USB; guía de Debian 4.3 | ISO = remaster del netinst oficial (`iso/README.md`) | pendiente: arranque desde USB en hardware real (laboratorio) |
| Comprobación de integridad del medio desde el menú de d-i | componente estándar de d-i | pendiente: ejecución en QEMU («d-i integrity check») |

## 03-instalacion-iso.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| Entradas del menú, predeterminada, 10 s | `iso/preseed/boot/grub.cfg:39-51`, `iso/preseed/boot/isolinux.cfg` (`timeout 100`) | código; arranque de la entrada predeterminada: rondas 4-5 (trazado) |
| Secure Boot: cadena de Debian sin cambios | `docs/installer/results.md`: «firmware row uefi-sb: SecureBoot enabled» en 6 corridas GREEN de la ronda 5 | trazado |
| Valores propuestos es/MX/latam/America/Mexico_City | `iso/preseed/preseed.cfg` («Localisation»); instalación atendida en consola sobre la ISO de la ronda 6 (UEFI QEMU), valores mostrados Español / México / Latinoamericano / Central; invitado con `America/Mexico_City`, `es_MX.UTF-8`, `latam` (`~/.cache/p17q/att-uefi/guest-check.txt`) | trazado |
| Orden y nombres de las pantallas (Select a language … Terminar la instalación); sin red: avisos de tarjeta e interfaz no detectadas; sin pregunta de dominio, método ni disco con un solo disco | `~/.cache/p17q/attended.log` y `att-uefi/screens.tsv` (instalación atendida de la ronda 6): language, country, keyboard, no-nic-driver, no-nic, hostname, root-password ×2, user-fullname, user-name, user-password ×2, timezone, partman-lvm-confirm, partman-overview, partman-confirm, finish; textos en `att-uefi/screens/install-*.txt` | trazado (UEFI, un disco, sin red); BIOS (pregunta de GRUB) y dominio con red: código de d-i |
| LVM, todo en una partición, confirmaciones (propuesta *No*) | `iso/preseed/preseed.cfg` («Partitioning»: `lvm`, `atomic`); `lab/qemu-iso-attended.py` (cabecera: «the shown default is No»); la instalación atendida de la ronda 6 (confirmaciones de LVM, resumen y escritura pedidas); `iso/tests/preseed_test.sh` | trazado |
| Usuario en el grupo `sudo` | `iso/preseed/preseed.cfg:62` | código |
| Paquetes: estándar, SSH, `tlania`; sin espejo | `iso/preseed/preseed.cfg:65-66`; results.md («ISO only, 39 packages») | trazado |
| `safe-upgrade` con los paquetes del disco | `iso/preseed/preseed.cfg:72`; `iso/late/in-target.sh:85-86`; corrección en el commit 9d017ff (las instalaciones ejecutan `safe-upgrade` desde los pools del disco y la construcción se detiene si un paquete base quedaría más antiguo) | código; pendiente: ronda 6 de la ISO (results.md F2) |
| Debian de una fecha fija (snapshot), línea `# debian:` de `packages.tsv` | `iso/build-iso.sh:310`; `iso/lib/iso-build.sh:39` (`TLANIA_DEBIAN_SNAPSHOT`); `docs/release/repository.md` «ISO de la versión: snapshot de Debian fijado» (f7df503) | código; pendiente: ISO de la versión (al publicar) |
| 7-9 min de instalación desatendida, unos 2 min de primer arranque; atendida unos 10 min y unos 2 min hasta el acceso web; 2 vCPU / 4 GB / 20 GB sin red | results.md rondas 4-6: install 410-510 s, first boot 114-131 s; ronda 7b `~/.cache/isom9/runs/*/summary.txt`: install-end 460-512 s, ssh-up + firstboot-end 114-131 s; ronda 6 atendida: 588 s, encendido → acceso web 121 s; `lab/qemu-iso-install.sh:70,143,194` y `-nic none` en la instalación | trazado |
| `debian.sources`; pool en `/var/lib/tlania/pool`; cdrom comentado; `/root/tlania-install.log` | `iso/late/in-target.sh:39-76`; `iso/late/late-di.sh:15-33`; `iso/lib/guest-checks.sh:26-33` (fuentes del pool, 43/0) | trazado |
| Medio `TLANIAANS`: `tlania-answers.cfg`, `firstboot.answers`, `late.sh` | `iso/preseed/early.sh`; `iso/tests/preseed_test.sh`; `lab/qemu-iso-install.sh:150` (answers.iso en cada corrida de las rondas 4-5) | trazado |
| Bloque `text`: ejemplo de `tlania-answers.cfg` (`d-i netcfg/enable boolean false` … `d-i finish-install/reboot_in_progress note`) | subconjunto de `lab/iso-answers.sh` (claves de prueba y de apagado omitidas), usado en las rondas 4-5 | trazado (como parte del archivo del arnés); el subconjunto exacto: código |
| `xorriso -as mkisofs -V TLANIAANS -J -r -o respuestas.iso respuestas/` | `lab/iso-answers.sh` (misma orden con `-quiet` y rutas del contenedor), rondas 4-5 | trazado |
| `openssl passwd -6` | `lab/iso-answers.sh` | trazado |
| «Failed to run preseeded command» | `iso/README.md`; `iso/preseed/preseed.cfg` (comentario de `late_command`) | código |

## 04-netinstall.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| `apt-get install -y wget` | paquete estándar de Debian | pendiente: ejecución al publicar, fuera del laboratorio |
| `wget https://raw.githubusercontent.com/tlaniapbx/tlania-distro/v0.1.0-alpha.3/netinstall/tlania-netinstall.sh` | — | al publicar |
| `bash tlania-netinstall.sh` | results.md «Netinstall (QEMU)»: run 1 exit 0, 300 s, 910 paquetes; run 2 exit 0, 3 s (`fx10/out-run2`; el destino se construye con el kernel y el initrd verificados del netinst de Debian 13.8 y el preseed descargado por `url=`; ejecución desde cero: 16 correctas, 0 fallidas, 738 s) | trazado contra un repositorio de prueba (`--repo`); contra el repositorio publicado: al publicar |
| `bash tlania-netinstall.sh --yes --reboot` | `netinstall/tests/test-netinstall.sh:368,417` (`--yes` con `--repo`) | `--yes` trazado; `--reboot`: código |
| Opciones, mensajes, registro, código 1 sin cambios | `netinstall/tlania-netinstall.sh` (`usage`, `refuse`, `die`); `netinstall/tests/preconditions_test.sh` | trazado |
| Tiempos (300 s / 910 paquetes desde una base de 251; 4549 s / 838 paquetes; segunda ejecución 3-6 s; primer arranque 22 s / unos 80 s); QEMU 4 vCPU / 6 GB | results.md «Netinstall (QEMU)»; `~/.cache/fx10/logs/qemu-2.log:126` (`251`, `dpkg-query` de la base); `netinstall/tests/test-netinstall.sh:168` (`QEMU_SMP` 4, `QEMU_MEM` 6144); fila del contenedor: commit `0c8d589` (la página 04 de entonces; el registro de esa ejecución no se conservó) | trazado; fila del contenedor: solo el commit |
| URL oficial del repositorio | `tlania-release/src/tlania.sources`; E1 | ver «Hallazgos» |

## 06-primer-arranque.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| Primer arranque: `Installing TlaniaPBX, please wait...`, después 4 diálogos «Tlania password configuration (Screen N of 4)» (MariaDB ×2, `admin` ×2), idioma; sin pregunta de controlador SIP | `tlania-firstboot/tlania-admin-passwords:1598` (estado), `:526,544,722` (títulos), `action_initPasswords` (instala la PBX antes de pedir contraseñas); instalación atendida de la ronda 6, `~/.cache/p17q/att-uefi/screens.tsv` (firstboot 604 s estado, 660-694 s los 4 diálogos); diálogo de idioma: `tlania-config_helpers/tlania-change-language` (`--radiolist`, propone `es`); `tlania-change-sip:52-57` | trazado (contraseñas); diálogo de idioma: código, no registrado por el arnés de la instalación atendida |
| Bloque `text`: `TLANIA_MARIADB_PASSWORD=…`, `TLANIA_ADMIN_PASSWORD=…` | `lab/iso-answers.sh` (`firstboot.answers`), primer arranque de cada corrida de las rondas 4-5 (first boot 114-131 s); `docker/README.md` «Primer arranque en el contenedor» (E1) | trazado |
| `tlania-admin-passwords --cli init` | `tlania-firstboot/README.md` («Sin consola»); `tests/admin_passwords_test.php` | trazado (prueba) |
| Marcadores, reintentos, certificado, tabla temporal | `tlania-firstboot/README.md`; `iso/lib/guest-checks.sh:63-66` (marcadores y archivo de respuestas borrados, 43/0) | trazado |
| `asterisk -rx 'core show settings' \| grep 'Default language'` | E1: `Default language: es` | ejecutado (2026-11-23) |
| `asterisk -rx 'core show sound vm-intro'` | E1: `Language es: alaw, g722, gsm, ulaw` | ejecutado (2026-11-23) |
| `systemctl is-system-running` | E1: `running` | ejecutado (2026-11-23); ISO: pendiente: ronda 6 (no está en `guest-checks.sh`) |
| `systemctl --failed` | `iso/lib/guest-checks.sh:83` (rondas 4-5, 43/0); E1: `0 loaded units listed.` | trazado |
| `systemctl is-active asterisk apache2 php8.4-fpm mariadb cyrus-imapd postfix` (+ `fail2ban prosody tlania-firewall`) | `iso/lib/guest-checks.sh:78-81` (todas salvo `tlania-firewall`, rondas 4-5); E1: nueve `active` | trazado; `tlania-firewall`: ejecutado (2026-11-23) |
| `nft list table inet tlania` | `iso/lib/guest-checks.sh:87` (rondas 4-5); E1 | trazado |
| `cat /sys/module/apparmor/parameters/enabled` | `iso/lib/guest-checks.sh:97` («AppArmor enabled» = `Y`, rondas 4-5) | trazado (en el contenedor da `N`, ver página 10) |
| `ls /var/lib/tlania-firstboot/` | `iso/lib/guest-checks.sh:63`; E1: vacío | trazado |
| Menú **Sistema → Preferencias → Idioma** | `tlania-framework/framework/menu.xml` (`preferences`, `language`); `es.lang` | código |
| 598 + 1344 locuciones | `tlania-sounds-es-mx` | código |

## 07-migracion-desde-issabel.md

La página lleva además su propia tabla «Fuentes».

| Comando | Evidencia | Estado |
|---|---|---|
| `tlania-export --output /root/tlania-export --dry-run` | `tests/migration/rehearse.sh:165` (`--output $EXP --dry-run`); `tlania-framework/tests/tlania_export_test.sh` (88/0 en centos:7, rockylinux:8, almalinux:10); `docs/migration/known-limits.md` «Medidas» | trazado (ensayo de migración y prueba) |
| `tlania-export --output /root/tlania-export` | `rehearse.sh:165`; known-limits «Medidas» (27 s, 71 MB) | trazado |
| `tlania-export --output /root/tlania-export --passphrase-file /root/frase-export` | `tlania_export_test.sh:428-437` (cifra y descifra con gpg); `rehearse.sh:161-165` (`EXPORT_PASSPHRASE_FILE`), `rehearse_test.sh:44` (con stubs) | trazado (prueba); ensayo cifrado: pendiente: ensayo de migración cifrado |
| `(cd /root/tlania-export && sha256sum -c SHA256SUMS)` | `rehearse.sh:168,199` (`cd $EXP && sha256sum -c --quiet SHA256SUMS`, en los dos lados) | trazado |
| `scp -rp /root/tlania-export <usuario>@<servidor>:` | `rehearse.sh` copia con `ssh`/`tar` como `root` (`mig_put`), no con `scp` a un usuario normal | pendiente: ensayo con copia como usuario normal |
| `tlania-import --dry-run /home/<usuario>/tlania-export` | `rehearse.sh:40` (`import-dry`); prueba en contenedores: dry-run sobre la fuente (b) lista 72/72 elementos | trazado; con un directorio de otro usuario: `tlania_import_test.sh` (109/0) |
| `tlania-import /home/<usuario>/tlania-export` | `rehearse.sh:41`; prueba en contenedores (11/11 pasos); known-limits «Medidas» (59 s) | trazado |
| `tlania-import --passphrase-file /root/frase-export /home/<usuario>/tlania-export/tlania-export-<UTC>.tar.gpg` | `rehearse.sh:226-227`; `tlania_import_test.sh:206,260-263` | trazado (prueba) |
| `tlania-import --status`, `--rollback` (en línea) | `tlania_import_test.sh:215-219`; E1: `no import recorded on this system`, rc 0; `--rollback`: known-limits «Medidas» (62 de 62) | trazado |
| Copia de `tlania-export` a `/usr/local/sbin/` en el origen | E1: `/usr/bin/tlania-export` existe en Tlania (`tlania-framework` 5.0.0.44); `/usr/local/sbin` está en el `PATH` de `root` en CentOS 7 / Rocky 8 | código; corregido en la revisión del manual (antes `/root/`, que chocaba con `--output /root/tlania-export`) |
| `timedatectl` (en línea) | `docs/migration/known-limits.md` (límite L12) | código |

## 08-respaldo-restauracion.md

| Hecho | Evidencia | Estado |
|---|---|---|
| Menú Respaldar/Restaurar | `tlania-system/menu.xml:102`; `modules/backup_restore/lang/es.lang` | código |
| `/var/www/backup`; nombre `tlaniabackup-<YmdHis>-xx.tar`; subida `-up.tar`; 3 GB | `tlania-system/modules/backup_restore/index.php:566-567,1045`; `libs/backupFiles.lib.php:56,100`; prueba sobre una imagen construida con los paquetes de HEAD (respaldo y subida) | trazado |
| Restauración (separada, con estado) | restauración en las rondas de la ISO (`STATE ok`, tablas idénticas); la restauración se hace en segundo plano (desacoplada de la petición) | trazado |
| Restauración de `issabelbackup-*.tar` | `tlania-system/tests/backup_issabel5_restore_test.php` | trazado (prueba) |
| `/etc/sasldb2` en el respaldo | `backupengine:277-279`; `debian13.conf:85` | código; pendiente: respaldo → restauración en otra VM |
| Respaldos programados y borrado por antigüedad | `index.php:272-289` (`automatic_backup`, `createCronFile`) | código |

## 09-firewall-fail2ban-portknock.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| Puertos por defecto de una instalación nueva | E1: `nft list table inet tlania` acepta TCP 22, 25, 80, 110, 143, 443, 587, 993, 995, 4445, 5060, 5061, 5222, 5281, 8088-8089, 9090 y UDP 69, 67-68, 2727, 4569, 5004-5082, 5036, 10000-20000 (más DHCPv6 local, regla base); `1_schema.sql:38-56` + `version_sql/*` (3: DHCPD, 4: FOP2) | ejecutado (2026-11-23); filas DHCP y FOP2 agregadas en esa revisión |
| `systemctl is-active tlania-firewall` | `tlania-security/tests/deb_lifecycle_test.sh:86-89`; E1: `active` | trazado |
| `nft list table inet tlania` | `iso/lib/guest-checks.sh:87-88` (rondas 4-5); E1 (12 cadenas y conjuntos) | trazado |
| `fail2ban-client -t` | `deb_lifecycle_test.sh`; E1: `OK: configuration test is successful` | trazado |
| `fail2ban-client set sshd banip 192.0.2.10` | `docs/debian/spikes/S-F2B.md:40-62`; E1: `1` | trazado |
| `fail2ban-client status sshd` | ídem; E1: `Banned IP list: 192.0.2.10` | trazado |
| `fail2ban-client set sshd unbanip 192.0.2.10` | ídem; E1: `1`, lista vacía después | trazado |
| 16 jaulas, 5 intentos, 43200 s, `ignoreip` | `tlania-security/setup/etc/fail2ban/jail.d/tlania.conf:8-120`; E1 (`Number of jail: 16`) | trazado |
| Menús en español | `tlania-security/menu.xml:10-75`; `es.lang`; pages 84/0 (rondas 4-5) | trazado |
| Interfaz `ens18` | `docs/debian/spikes/S-NET.md:40-41` | trazado |
| Etapas de port knock en un sistema de la ISO | `tlaniaPBX/tests/real-server/portknock` | pendiente: etapa de port knock de la batería de laboratorio |

## 10-apparmor.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| `cat /sys/module/apparmor/parameters/enabled` | `iso/lib/guest-checks.sh:97` (`Y`, rondas 4-5) | trazado |
| `aa-status` | `docs/debian/spikes/S-APPARMOR.md:22-69` (3 perfiles en enforce) | trazado (prueba de viabilidad sobre Debian 13); ISO: pendiente: ronda 6 |
| `ps -eZ \| grep -E "apache2\|php-fpm\|mariadbd\|master"` | ídem | trazado (prueba de viabilidad); con `tlania-asterisk`: pendiente: ronda 6 |
| `journalctl -k -b \| grep -i "apparmor.*DENIED"` | `iso/lib/guest-checks.sh:98-101` («AppArmor: 0 DENIED in this boot», rondas 4-5); `tlaniaPBX/tests/real-server/10_platform.sh:31-63` | trazado |
| Sin perfil de Tlania en enforce | decisión de diseño: AppArmor tal como lo trae Debian, sin perfil propio | trazado |
| Contenedor sin AppArmor | E1: `enabled` = `N` | ejecutado (2026-11-23) |
| Gestor de incidencias | `tlania-release/src/tlania.origins:3` (`Bugs:`) | código; URL pública: al publicar |

## 11-correo.md

| Hecho | Evidencia | Estado |
|---|---|---|
| Cyrus 3.10 + Postfix `lmdb` + SASL; `/mail/` | `tlania-email_admin/README.md`; `docs/debian/spikes/S-MAIL.md`; `packages.tsv` ronda 5 (`cyrus-imapd` 3.10.2) | trazado |
| `cyrus-pop3d` obligatorio; desvío de `imapd.conf`/`cyrus.conf` | `tlania-email_admin/debian/control` | trazado |
| Roundcube por Recommends; `RCUBE_CONFIG_PATH` | `tlania-email_admin/debian/control:30`; ronda 4 de la ISO (`roundcube-plugins` llega al pool por Recommends) | trazado |
| 587 con STARTTLS, jaula `postfix-sasl` | `tlania-email-config:210`; E1 (587 aceptado, jaula `postfix-sasl`) | trazado |
| Menús Dominios, Cuentas, SMTP Remoto, Webmail | `tlania-email_admin/menu.xml`; `es.lang`; pages 84/0 | trazado |
| Entrega, IMAP y webmail de extremo a extremo | corrección de la entrega (de 451 a 250 de extremo a extremo: los mapas de Postfix se construyen en un espacio de nombres de red privado cuando no hay interfaz); ronda 5 de la ISO (subida real a Roundcube); func-b 459/0 en las rondas 4-5 | trazado |
| Pruebas de red de SpamAssassin apagadas (`dns_available no`, `skip_rbl_checks 1`); puntuación local activa | `tlania-email_admin/setup/etc/spamassassin/tlania-network-tests.cf`; `tlania-email_admin/tests/e2_spam_network_tests_off_test.sh` (lint, 0 consultas DNS, GTUBE marcado); hallazgo: una consulta a `fresh.fmb.la` en el ensayo de salida de red, VM 204 | trazado (prueba del paquete); en la VM: ensayo de salida de red de rc2 con 0 consultas a terceros (`docs/baseline/deb13/egress-lab-rc2.md`) |
| `spamassassin --lint` | `tests/e2_spam_network_tests_off_test.sh` (con el archivo, en un contenedor Debian 13 con `spamassassin` 4.0.1) | trazado |
| `systemctl restart spamd` | `tlania-email_admin/setup/usr/share/tlania/privileged/spamconfig` (unidad `unit.spamd`) | código |
| Correo hacia Internet | — | sin probar (página 15) |

## 12-troncales.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| Campos de la troncal, pasarela, equivalencias | guía de laboratorio de la troncal GXW410x (tlaniaPBX, `11-troncal-gxw410x.md`) | trazado en la versión de desarrollo anterior; pendiente: troncal real (la pasarela está fuera de límites) |
| Menús Conexiones → Líneas troncales / Rutas entrantes / Rutas Salientes | `tlaniaPBX/core/module.xml:37-40`; catálogos `es_ES`; pages 84/0 | trazado |
| `asterisk -rx "pjsip show endpoint trunk2" \| grep -E "context\|allow\|direct_media"` | E1 con el endpoint `sipp`: `allow : (ulaw\|alaw)`, `context : test`, `direct_media : false`; `tlaniaPBX/tests/real-server/01_extensions.sh:36` | ejecutado (2026-11-23, otro endpoint); con `trunk2`: pendiente: troncal real |
| `asterisk -rx "pjsip show aor trunk2" \| grep max_contacts` | E1 con `sipp`: sin salida (el endpoint de prueba no tiene AOR) | pendiente: troncal real |
| `asterisk -rx "pjsip show identify trunk2"` | E1 con `sipp`: la orden responde | pendiente: troncal real |
| `asterisk -rx "pjsip show contacts"` | `tlaniaPBX/tests/real-server/02_register.sh:12`, `06_transport.sh:14,26`, batería 187/0/1 en las rondas 4-5 | trazado |
| `asterisk -rx "pjsip show channelstats"` | E1: `No objects found.` (sin llamadas) | ejecutado (2026-11-23); durante una llamada: pendiente: troncal real |
| Bloque `ini`: contexto `[tlania-test-echo]` | E3: agregado a `extensions_custom.conf`, `dialplan show` = 1 extensión, 6 prioridades; una llamada `Local/` dejó una grabación `test-echo-*.wav` | ejecutado (2026-11-23) |
| `asterisk -rx "dialplan reload"` | E3: `Dialplan reloaded.`; `fax_td17.sh:71` | trazado |
| `asterisk -rx "channel originate PJSIP/trunk2/sip:<número>@<IP-de-la-pasarela>:5062 extension s@tlania-test-echo"` | E3 con `Local/s@tlania-test-echo` (contexto renombrado, `rename/map.tsv`) | pendiente: troncal real |

## 13-webrtc.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| Dispositivo «PJSIP WebRTC Device» con valores propuestos | `tlaniaPBX/tests/real-server/01_*.sh` (`mkext 7906 webrtcpjsip_generic`), batería 187/0/1 en las rondas 4-5 | trazado |
| `wss://<servidor>:8089/ws`, `transport=ws`, `*43` | `tlaniaPBX/tests/real-server/06_transport.sh:25-29`, rondas 4-5 | trazado |
| `asterisk -rx "pjsip show contacts"` | `06_transport.sh:26` (contacto `7906/` por WSS), rondas 4-5 | trazado |
| 8089 abierto por defecto | E1 (`tcp dport 8088-8089`) | ejecutado (2026-11-23) |
| Let's Encrypt | `tlania-security/menu.xml:75` | sin probar (página 15) |
| «abra `https://<servidor>:8089/` una vez» | práctica habitual con certificados autofirmados | pendiente: navegador real (laboratorio) |

## 14-actualizaciones.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| `apt update` | prueba de `apt-get update` con el origen firmado; prueba en QEMU de actualización del conjunto | trazado contra staging; repositorio publicado: pendiente: ensayo de actualización |
| `apt full-upgrade` | prueba en QEMU: actualización del conjunto viejo al nuevo con `apt full-upgrade` limpia (menús, ACL, unidades, esquemas y usuarios idénticos) | trazado contra staging; repositorio publicado: pendiente: ensayo de actualización |
| `apt-config dump \| grep 'Origins-Pattern::'` | E1: una línea, `origin=Debian,codename=${distro_codename}-security,label=Debian-Security`; prueba del commit 28c886c (8/0) | trazado |
| `apt-config dump \| grep -E 'Automatic-Reboot\|Package-Blacklist'` | E1: `Automatic-Reboot "false"` | ejecutado (2026-11-23) |
| `needrestart -b` | prueba local en QEMU: lista `asterisk.service` tras una actualización de seguridad de una biblioteca asignada en memoria (Asterisk sigue en marcha, PID sin cambio, 0 reinicios; sin el override de needrestart se reinicia) | trazado (la imagen de docker no trae `needrestart`) |
| `asterisk -rx 'core show channels count'` | E1: `0 active channels`, `0 active calls` | ejecutado (2026-11-23) |
| `systemctl restart asterisk` | E1: después `active` | ejecutado (2026-11-23) |
| `apt list -a tlania-framework` | E1: `tlania-framework/now 5.0.0.44 all [installed,local]` (sin repositorio en el contenedor) | ejecutado (2026-11-23); varias versiones: pendiente: repositorio publicado |
| `apt install tlania-framework=<versión>` | `docs/release/updates.md:132` | pendiente: repositorio publicado con dos versiones |
| Prioridad 600, suites, `Enabled:`, `Signed-By` | `tlania-release/src/tlania.sources`, `src/tlania.pref`; E1 (tres estrofas: testing `yes`, `tlania-13` `no`, deb-src `no`) | trazado |
| **Sistema → Canal Beta** cambia `Enabled:` | `tlania-system/menu.xml:80`; `betachannel:27-35` | código |
| **Sistema → Actualizaciones → Paquetes** | `tlania-system/menu.xml:86-91`; pages 84/0 | trazado |
| Asterisk nunca se reinicia solo; `needrestart -b` lo informa | prueba local en QEMU de needrestart (ver arriba); `docs/release/updates.md:20,115-117` | trazado; corregido en la revisión del manual (el manual citaba una marca «reinicio pendiente» que no existe) |

## 15-limites-conocidos.md

| Comando o hecho | Evidencia | Estado |
|---|---|---|
| Fallo único tras `install_amp` interrumpido | observado al matar `install_amp` a mitad de la ejecución: `tlaniapbx_settings` queda vacía y la ejecución siguiente falla una vez (`Unknown Setting`, código de salida 10); el reintento tiene éxito (corrección pendiente en tlaniaPBX) | trazado |
| El primer arranque reintenta sin límite (Cyrus, contraseña web, scripts del spool; `install_amp` tras 3 intentos); el certificado solo avisa; firewall sin activar y archivo de respuestas en el disco mientras fallen las contraseñas; `journalctl -u tlania-firstboot`, `sudo tlania-admin-passwords --apply-spool`, `sudo change-passwords` solo con el primer arranque terminado | `tlania-firstboot/tlania-firstboot` (pasos 1-3 de la cabecera, `first_boot_done`), `tlania-admin-passwords` (`run_first_boot_init`, `run_generate_self_signed`, `--apply-spool`), `tlania-firstboot.service`; `debian/changelog` (5.0.0.15-5.0.0.19; la rc2 lleva 5.0.0.19, `lab/rc-commits.tsv` a43b0f7); `tests/firstboot_run_test.sh`, `tests/admin_passwords_test.php`; `docs/release/known-limits-0.1.0-alpha.3.md` K28 | trazado (prueba del paquete); en la VM: sin ensayar |
| Primer arranque a medias con 5.0.0.16 o anterior (solo sistemas de alpha.2 o antes): contraseña web sin fijar; `sudo change-passwords` | corregido en 5.0.0.17; `tlania-firstboot/debian/changelog` (5.0.0.17, 5.0.0.18); `tlania-admin-passwords` (`tlania_cli_mysql_passwd`); `debian/change-passwords.8`; `docs/release/known-limits-0.1.0-alpha.3.md` K29 | código |
| Actualizar desde alpha.2 o rc1: Roundcube a medio configurar; `tlania-email-admin` 5.0.0.38 y `sudo dpkg --configure -a` | ensayo de actualización de rc1 (en rojo) y de rc2 (`UPGRADE: PASS`); `tlania-email_admin/debian/changelog` (5.0.0.37, 5.0.0.38); `docs/release/known-limits-0.1.0-alpha.3.md` K31 | trazado (fila de actualización de rc2); la recuperación en un sistema afectado: código |
| XMPP (prosody) tras un arranque sin red: servidores raíz hasta reiniciarse; solo servidor a servidor | ensayo de arranque sin red en la VM 203; `tlania-prosody-auth/debian/changelog` (1.0.12) | código; arranque sin red con 1.0.12: pendiente: laboratorio |
| Sin actualización en sitio | la ruta de migración desde el sistema original es exportar e importar sobre una instalación nueva (`docs/migration/`) | trazado |
| DAHDI experimental; `dahdi-dkms` de Debian compila y carga `wctdm24xxp`; `tlania-dahdi` lo prepara en el arranque | `docs/debian/spikes/S-DAHDI.md` «Seguimiento de la prueba con tarjeta (2026-12-02)»; `docs/release/known-limits-0.1.0-alpha.3.md` K1 | trazado; tarjeta: VM 205 del laboratorio |
| Archivos de DAHDI de `root` (salvo `system.conf`); la página DAHDI los escribe con `tlania-helper dahdiconfig` (`tlaniapbx` 2.12.0.37, `tlania-system` 5.0.0.39), que valida cada valor; `dahdi_cfg` por el asistente (`tlaniapbx` 2.12.0.41, `tlania-system` 5.0.0.42); aviso si rechaza o falla | `tlaniaPBX/debian/changelog` (2.12.0.37, 2.12.0.41), `tests/dahdiconfig_privileged_test.php`; `tlania-system/debian/changelog` (5.0.0.39, 5.0.0.42), `tests/dahdiconfig_actions_test.php` | código; con tarjeta: pendiente: laboratorio |
| Validación de esta versión sobre la rc2: desde cero dos veces, instalación BIOS y UEFI con dos pasadas de la batería completa, páginas y pruebas funcionales, sin red, salida de red, actualización con `apt` desde un repositorio de prueba, migración, reinicios, respaldo y restauración, filas de CPU (física x86-64-v2 y emuladas); AppArmor sin denegaciones nuevas | `docs/installer/results.md` («rc rows»); `docs/baseline/deb13/battery-lab-rc2.md`; `docs/baseline/deb13/egress-lab-rc2.md`; `docs/release/known-limits-0.1.0-alpha.3.md` K2, P12 | trazado (rc2); redacción final: al publicar |
| Procesador físico x86-64-v1 sin probar; instalación atendida sin ejecutar con la ISO de rc2; llamadas a la red telefónica pública sin probar | `docs/release/known-limits-0.1.0-alpha.3.md` K2, K6, K8; las dos instalaciones de rc2 de la batería usaron disco de respuestas | trazado (sin probar) |
| Integración continua detenida: sin publicación de prueba, sin conclusión de CI de los commits de la versión, sin comparación de reproducibilidad | `docs/release/known-limits-0.1.0-alpha.3.md` P11; `docs/release/verify-rc-handoff.md` (sección 5a) | trazado (bloqueado: Actions) |
| Actualización con `apt` contra el repositorio publicado | `docs/release/known-limits-0.1.0-alpha.3.md` K15 | al publicar |
| Ensayos generales en el laboratorio con una ISO de prueba (respaldo y restauración, migración, reinicios, instalación sin red, salida de red); no son resultado de la versión | ensayos previos al candidato con una ISO solo para el laboratorio (sha256 721c5f50…); `docs/release/known-limits-0.1.0-alpha.3.md` K2, P10 | trazado (ensayos, no evidencia de rc) |
| Prueba de resistencia de 24 horas con el generador SIPp en el mismo servidor que se prueba | `docs/release/known-limits-0.1.0-alpha.3.md` K30 | trazado; resultado: prueba de rc2 en laboratorio (2026-11-29T17:03Z a 2026-11-30T17:03Z; evidencia `<home>/d13/runs/rc2/t19.7/soak-20261129T170119Z-3879363`, fuera del repositorio) |
| Filtro antispam: pruebas de red apagadas, puntuación local activa, menos spam detectado; se pueden encender | `tlania-email_admin/debian/changelog` (5.0.0.32); `docs/release/known-limits-0.1.0-alpha.3.md` K27; `11-correo.md` («Filtro antispam (SpamAssassin)») | trazado (prueba del paquete); en la VM: ensayo de salida de red de rc2 con 0 consultas a terceros (`docs/baseline/deb13/egress-lab-rc2.md`) |
| Issabel 4/5 de mejor esfuerzo | `docs/migration/known-limits.md`; notas de la versión | trazado |
| Fuera de alcance; sin servicios en línea | decisiones de alcance: callcenter, asistente de IA, complementos y control de LED quedan fuera; el producto no consulta servicios de terceros | trazado |
| Sesión de la interfaz web: vence tras 24 minutos sin actividad | la sesión caduca por la limpieza de sesiones de PHP de Debian (`session.gc_maxlifetime` 1440 s = 24 minutos; se conserva el valor de Debian); `docs/release/known-limits-0.1.0-alpha.3.md` K12 | trazado |
| Lo que queda después de purgar | `tests/deb/seam.sh` (`purge-all`, `purge-order`); prueba de purga del conjunto completo limpia | trazado |
| `sudo mariadb -e "DROP DATABASE IF EXISTS asterisk; DROP DATABASE IF EXISTS asteriskcdrdb;` | E4: rc 0; después solo quedan `information_schema mysql performance_schema sys` | ejecutado (2026-11-23, sin la purga previa de los paquetes) |
| `sudo rm -f /etc/tlania.conf /etc/amportal.conf /etc/tlaniapbx.conf /etc/sasldb2` | E4: rc 0 | ejecutado (2026-11-23) |
| `sudo rm -rf /etc/ssl/tlania /etc/asterisk /var/lib/asterisk /var/spool/asterisk /var/log/asterisk` | E4: rc 0 | ejecutado (2026-11-23) |
| DAHDI con alpha.4: una línea en el puerto 3 de la TDM410P; llamada saliente a un celular por una troncal DAHDI creada en la interfaz web; `fxotune` deja los cuatro puertos en los valores de fábrica | laboratorio de la guía de capacitación (VM 205, Proxmox, tarjeta pasada por PCI), 2026-12-03/04: CDR por `DAHDI/3-1`, el usuario confirmó que su teléfono sonó; `docs/capacitacion/PRUEBAS.md` filas 9, 10 y 26 | trazado (alpha.4, laboratorio) |
| La línea analógica no avisa la contestación: la llamada se da por contestada al terminar de marcar | misma prueba: el CDR marcó `ANSWERED` desde el marcado; `PRUEBAS.md` fila 10 | trazado (alpha.4, laboratorio) |
| API REST `pbxapi`: las escrituras fallan en PHP 8 | laboratorio alpha.4, 2026-12-03: `PUT /extensions` 500, `POST /trunks` 409, `POST /inboundroutes` 500; `docs/manual/ui/fallas/transversales.md` F-004 | trazado (alpha.4, laboratorio) |
| Falta el aviso `pls-try-call-later` | `macro-outisbusy` en `/etc/asterisk/extensions_additional.conf` y búsqueda en `/var/lib/asterisk/sounds` (2026-12-04); F-005 | trazado (alpha.4, laboratorio) |
| Lista final desde las condiciones de salida de la validación | `docs/release/known-limits-0.1.0-alpha.3.md` (lista final para rc2; sección 7: dónde aparece cada punto) | trazado (rc2); resultado de la prueba de 24 horas: pendiente: laboratorio |

## Ejecuciones de la revisión del manual

Ejecutadas el 2026-11-23 sin laboratorio y sin QEMU. Las salidas completas quedaron en la máquina
de desarrollo bajo `~/.cache/t201b/` (`checks.out`, `echo.out`, `purge.out`, `p02/p02.out`).

- **E1** — contenedor desechable de `tlania/pbx:deb13` (paquetes de HEAD: `tlania-framework`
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
  E1); la página 04 no cita la URL por defecto del script. Corregir el script antes de publicar.
- La imagen `tlania/pbx:deb13` no trae `needrestart` (solo afecta a las pruebas en docker).

## Comprobación de comandos

`bash tests/docs/manual_trace_test.sh` toma la primera línea de cada comando de los bloques `sh`,
`bash`, `console` y sin etiqueta de cada página (las líneas sangradas o que siguen a una `\`
continúan el comando; se quita el comentario final ` # …`) y comprueba que aparece entre comillas
invertidas en la primera celda de una fila de la sección `## <página>` de este archivo. Termina con
código 1 si falta alguna fila.
