# Fase 17 — Instalador: ISO, primer arranque, netinstall, prueba de instalación automatizada
Índice: [../tlania-debian13.md](../tlania-debian13.md) · Specs: S7, S12, S14 · Ruta: en línea + workers por acción para las construcciones de la ISO y las ejecuciones de QEMU · Depende de: costura de la Fase 15 (T15.5), Fase 16 T16.1-T16.2

Objetivo: una ISO de Tlania firmada e instalable sin conexión, construida a partir de la netinst oficial de Debian 13 (cadena de arranque intacta, Secure Boot conservado), un primer arranque que no necesita red, un script de netinstall para un Debian 13 existente y una prueba automatizada que instala y comprueba el resultado en BIOS, UEFI y Secure Boot, y en CPU x86-64-v1/v2, el motivo del cambio de base. Sustituye a la Fase 9 (ISO con kickstart); se reutiliza su arnés de pruebas.

Reutilizado de la Fase 9: la estructura de `iso/test-install.sh` y `iso/lib/guest-checks.sh` (portados), las baterías de la GUI tomadas de referencias de git, la descarga de OVMF, la idea del disco de respuestas (etiqueta `TLANIAKS` → `TLANIAANS`), la compuerta de ShellCheck, la organización de `docs/installer/`.

## Archivo por archivo: portado, sustituido, eliminado (estado en la etiqueta `el10-final`; tlania-distro en `main`, tlania-firstboot en `debian13`)

| Archivo | Destino | Qué sobrevive / qué ocupa su lugar |
|---|---|---|
| `iso/build-iso.sh` (279 líneas) | sustituido, mismo esqueleto | se conserva: el analizador de opciones y `--help` desde la cabecera, la reejecución de sí mismo en un contenedor con cada ruta montada en el mismo lugar, `step`/`die`, el directorio de trabajo con `mktemp`, el `GNUPGHOME` desechable destruido por la trampa EXIT (`gpg.conf` con SHA-512), la comprobación de huella fijada `key_fpr()`, "primero la firma, la suma de verificación se toma solo del texto firmado" (paso 1), "cada paquete de un origen aceptado o la construcción muere" (paso 4), `packages.tsv`, `SOURCES.md`, la extracción del menú y sus aserciones (paso 7), `SHA256SUMS` + `.asc` verificados solo con la clave pública. Sustituido: clausura de dnf `--installroot` → chroot de apt (T17.1b); `rpmsign`/`rpmkeys`/`createrepo_c`/fusión de comps → aptly; `mkksiso`/imagen de actualizaciones/`implantisomd5`/nodos loop/`--privileged` → replay de xorriso + `md5sum.txt` |
| `iso/Containerfile` (`tlania/isobuild:alma10`) | eliminado | `tlania/deb-build:13` de T13.2 (aptly, xorriso, gnupg); las herramientas que falten las agrega allí su responsable, no aquí |
| `iso/fetch-rpms.sh`, `iso/lists/rpm-sources.list` | eliminados | los paquetes de Tlania vienen del árbol firmado de aptly de T16.2 (`--repo`); el conjunto de componentes es el metapaquete `tlania` (T16.1) |
| `iso/tlania.ks` | sustituido | `iso/preseed.cfg` (T17.2); la sonda de etiqueta de `%pre` → `preseed/early_command`; `%post` (exclusión de dnf, CRB) no tiene equivalente en Debian y se elimina; las líneas `selinux`/`firewall`/`services` se eliminan (AppArmor tal como se distribuye, D32; nftables en el primer arranque; Debian arranca y habilita los servicios desde los paquetes) |
| `iso/installer/updates/` (`.buildstamp`, perfil de Anaconda), `--brand-artwork` | eliminados | d-i se ejecuta sin modificar (D23/D34); la marca se limita a los títulos del menú de arranque |
| `iso/lists/installer-packages.list` | sustituido | `iso/lists/installer-extras.list`: lo que d-i agrega por su cuenta además de `tasksel` + `tlania` (cargador de arranque, herramientas de almacenamiento, firmware, agentes de invitado), leído del registro de instalación de S-ISO |
| `iso/lists/pinned-packages.list` y sus copias | eliminados | trixie distribuye un solo PHP (8.4) y un solo MariaDB (11.8): no hay nada que fijar por nombre |
| `iso/lists/component-names.conf` | portado | mismas claves, valores de las fuentes de `debian13`: `/etc/tlania-firstboot.answers`, `TLANIA_MARIADB_PASSWORD`, `TLANIA_ADMIN_PASSWORD`, `/var/lib/tlania-firstboot/{pending,firewall-pending}`, `/installamp`, `inet tlania`, `/etc/tlania.conf`, `/etc/tlania-docker.env`; sigue siendo el único lugar del que el arnés lee los nombres |
| `iso/tests/lists_test.sh` | portado | se eliminan las comprobaciones de copias fijadas; conserva "ningún nombre previo al renombre en los scripts del instalador"; agrega las comprobaciones de listas de T17.1a |
| `iso/fetch-ovmf.sh` | portado | misma idea (código y variables de una misma compilación, claves de Microsoft inscritas), origen = paquete `ovmf` de Debian |
| `iso/test-install.sh` (305 líneas) | portado | T17.5a |
| `iso/lib/guest-checks.sh` (42 comprobaciones) | portado | T17.5b, comprobación por comprobación |
| `iso/lib/docker-over-ssh`, `iso/lib/battery-web.sh` | reutilizados sin cambios | ninguno de los dos supone EL |
| `iso/prototypes/` | eliminado de `main` | recuperable en `el10-final` (`docs/el10-archive.md`) |
| `netinstall/tlania-netinstall.sh`, `netinstall/tests/test-netinstall.sh` | sustituidos, mismo esqueleto | T17.4 |
| `docs/installer/README.md`, `results.md` | reescritos | T17.6, T17.5d; `prototypes.md` y `almalinux-question.md` se eliminan de `main` (registro de EL10, en `el10-final`) |
| tlania-firstboot `tlania-firstboot`, `tlania-firstboot.service`, `amportal-reload.service`, `change-passwords`, `compat-dbscripts/` | conservados | contrato sin cambios; el traspaso de firewalld ya lo redujo T14.6 |
| tlania-firstboot `tlania-admin-passwords` (1515 líneas) | portado en su sitio | T17.3 (líneas 566, 590, 628, 1420, 1441 y las funciones de root de MariaDB) |
| tlania-firstboot `generate_self_signed.sh` | reescrito | T17.3 (rutas según T14.5; sin editar el `openssl.cnf` del sistema) |
| tlania-firstboot `tlania-firstboot.spec`, `build/{2.5,4.0,5.0}` | el spec lo sustituye `debian/` en T15.4 W2; los árboles heredados no se tocan | esta fase solo agrega la prueba de dependencias |

## Unidades paralelas (D39), después de los criterios de entrada

| Unidad | Tareas | Redactor | Verificador |
|---|---|---|---|
| U-A construcción de la ISO + preseed | T17.1a-c, T17.2 | un redactor (el preseed, las listas y el remasterizado son un solo comportamiento) | evaluación escalada (ítem 5); su prueba independiente es la matriz de T17.5 ejecutada por otro worker |
| U-B primer arranque | T17.3 | un redactor, repositorio tlania-firstboot | **verificador independiente** (ítem 2: contraseñas, archivo de respuestas, clave privada) después de la suite del repositorio |
| U-C netinstall | T17.4 | un redactor | ninguno (su prueba es la evidencia) |
| U-D arnés | T17.5a-b | un redactor | ninguno |

### Superficies de edición permitidas
`iso/build-iso.sh`, `iso/preseed.cfg`, `iso/lists/installer-extras.list`, `iso/lists/debconf-product.cfg`, `iso/tests/**` — U-A (también borra los archivos marcados como eliminados bajo `iso/`)
`tlania-firstboot/**` excepto `debian/**` — U-B (`debian/control` es de W2; U-B informa los Depends que necesita)
`netinstall/**` — U-C
`iso/test-install.sh`, `iso/lib/**`, `iso/fetch-ovmf.sh`, `iso/lists/component-names.conf` — U-D

### Invariantes que se comunican a cada redactor
- Los nombres del contrato del primer arranque se leen de `iso/lists/component-names.conf` (responsable U-D); ningún redactor vuelve a escribir a mano una ruta de marcador, una clave de respuestas o un nombre de tabla.
- El medio de respuestas tiene una sola definición (T17.2): etiqueta `TLANIAANS`, archivos `tlania-answers.cfg`, `firstboot.answers` opcional, `late.sh` opcional; U-A implementa el lector y U-D el escritor.
- Los secretos solo en el directorio de ejecución (0700/0600) o en un `GNUPGHOME` desechable; nunca en argv, en los registros, en la ISO ni en un repositorio. Ninguna dirección del laboratorio en ningún archivo.
- Ningún redactor ejecuta una construcción, un contenedor, QEMU ni el laboratorio; el orquestador es dueño de git, de `docs/installer/**`, de las construcciones de la ISO, del laboratorio y de los VMID; una comprobación de costura al final: `iso/tests/*.sh`, ShellCheck sobre `iso/` y `netinstall/`, la suite de tlania-firstboot.

## Criterios de entrada
- [x] Instalación de costura de T15.5 en verde — L121: L49 (2cdb588: 33 packages exit 0, all ii, 84 pages) and L51 (149f666, lab CT 230)
- [x] Spike S-ISO registrado (T13.3)
  - Evidencia: `docs/debian/spikes/S-ISO.md` (D34 confirmada, tres instalaciones sin red: BIOS, UEFI, UEFI + Secure Boot); L14.
- [x] `docs/debian/spikes.md` S-ISO responde las seis preguntas sobre las que se construye esta fase: entrega del preseed (archivo en el CD frente a anexarlo a ambos `initrd.gz`), cómo se encuentra un volumen por su etiqueta dentro de d-i, la forma de URL de `apt-setup/local0/repository` que se resuelve dentro de `/target`, el tratamiento del bug #1110957, si d-i impide el arranque de servicios en `/target`, el cambio de etiqueta del volumen; cualquier respuesta que falte vuelve a T13.3 antes de que empiece U-A — L125: answered in docs/debian/spikes/S-ISO.md "Respuestas para la Fase 17" (the spike index is docs/debian/README.md; no spikes.md exists): preseed delivery, label lookup (early.sh:38-61), local0 URL, #1110957, /target service starts (L32), volume label, each with file:line
  - Prueba pendiente: `S-ISO.md` responde la entrega del preseed (cpio concatenado al initrd), la forma del repositorio (pools como tar extraídos en `late_command`), #1110957 y la etiqueta del volumen; no registra cómo encuentra d-i un volumen por su etiqueta ni si impide arrancar servicios en `/target` (este último lo midió T17.1, L32).
- [x] S-DB, S-NET y S-KEY registrados (método de root de MariaDB, traspaso de NetworkManager, clave para firmar el pool)
  - Evidencia: `docs/debian/spikes/S-DB.md`, `S-NET.md`, `S-KEY.md`; D29, D35 confirmadas (L10) y el método de root de MariaDB de S-DB H1 aplicado en G3 (L22).
- [x] Paquetes de T16.1 (`tlania-archive-keyring`, `tlania-release`, `tlania`) y un árbol de aptly de T16.2 de `tlania-13-testing` disponibles por HTTP local — L121: L61: clean debian:13 installs tlania from the locally published signed suite; fx10 qemu-2.log: signed test tree 31 packages over HTTP
  - Prueba pendiente: los paquetes de T16.1 existen (tlania-release, run 45027005565) y T17.1 los puso en el pool del disco (12 filas `tlania` en `packages.tsv`, L32); no hay registro de un árbol de aptly de `tlania-13-testing` servido por HTTP local.

## Tareas

### T17.1 Script de construcción de la ISO
Riesgo: ítem 5 · repositorio tlania-distro · `iso/build-iso.sh --repo URL|DIR --out DIR --keys DIR [--netinst FILE] [--snapshot STAMP] [--stage input|closure|pool|iso]`, se ejecuta en `tlania/deb-build:13` sin privilegios

#### T17.1a Entradas y listas
- [x] RED observado primero, `iso/tests/build_inputs_test.sh` ejecutando `--stage input` sobre fixtures pequeños: `SHA512SUMS` con una línea alterada, `SHA512SUMS.sign` hecho con otra clave, nombre de la ISO ausente de las sumas, sha512 incorrecto → cada caso termina con código distinto de cero antes de descargar ningún paquete; el fixture correcto pasa
- [x] Entrada: la `debian-13.x.y-amd64-netinst.iso` oficial (13.7.0 el 2026-11-21, investigación §1) con `SHA512SUMS` + `SHA512SUMS.sign`; la clave de firma de los CD de Debian se fija por su huella completa en el script después de confirmarla en debian.org/CD/verify (origen anotado en un comentario); la suma se lee solo después de `VALIDSIG` con esa huella (patrón del paso 1 de `build-iso.sh` en `el10-final`)
- [x] La clave pública de Tlania se toma de `tlania-archive-keyring` y su huella se compara con la fijada (resultado de S-KEY: la clave existente o su sustituta)
- [x] `iso/lists/installer-extras.list` escrita a partir del registro de S-ISO; decisión sobre firmware anotada en su cabecera (supuesto por confirmar en S-ISO: la netinst ya incluye `non-free-firmware`; el microcódigo y los agentes de invitado se listan aquí solo si el tratamiento del #1110957 elimina el paso propio de detección de hardware de d-i)
- [x] `iso/tests/lists_test.sh` portado: cada nombre de `iso/lists/*.list` existe en trixie (`apt-cache show` en la imagen de construcción), ningún nombre previo al renombre en `iso/` ni en `netinstall/`; las comprobaciones de copias fijadas se eliminan junto con el archivo
- [x] Verificar: `iso/tests/build_inputs_test.sh` y `iso/tests/lists_test.sh` → todo PASS, código de salida 0
Evidencia:

#### T17.1b Clausura de dependencias y pool en el disco
- [x] RED observado primero, `iso/tests/closure_test.sh` sobre un repositorio fixture: un paquete de un tercer origen, un `.deb` cuyo sha256 difiere del índice firmado, un paquete de Tlania ausente de la clausura → la construcción muere nombrando el paquete
- [x] Chroot limpio de trixie (variante por defecto de `debootstrap` = lo que deja la instalación base de d-i; confirmar la variante en S-ISO) con las fuentes `trixie` + `trixie-security` en la marca de tiempo `--snapshot` de snapshot.debian.org y el árbol de T16.2; supuesto: se incluye la suite de seguridad para que la ISO no distribuya la compilación de PHP ya reemplazada (investigación §2); solo `Signed-By`, con `debian-archive-keyring` y el anillo de claves de Tlania como las dos anclas de confianza
- [x] Clausura = `apt-get -y --print-uris install` de `tlania`, los paquetes de las tareas `standard` y `ssh-server` e `iso/lists/installer-extras.list`, con `APT::Install-Recommends` como lo usa d-i (confirmar en S-ISO); cada archivo se descarga y su sha256 se compara con el valor que imprimió apt (tomado de los índices firmados)
- [x] `packages.tsv` (nombre, versión, origen, sha256) con origen ∈ {`debian`, `debian-security`, `tlania`}; cualquier otro hace morir la construcción; cada binario de la suite de T16.2 está en el disco aunque nada lo requiera (regla del paso 4 en `el10-final`); la cabecera registra el archivo netinst, la marca de tiempo del snapshot y el nombre del snapshot de aptly
- [x] Pool publicado con aptly bajo `<ISO>/tlania/`, firmado con la subclave de Tlania en el `GNUPGHOME` desechable (SHA-512); los paquetes de Tlania y la clausura congelada de Debian en dos distribuciones con `Origin` distinto (supuesto: `Tlania` y `Tlania installation media`), de modo que la fijación por origen de `tlania-release` nunca dé más prioridad a un paquete de Debian congelado que a una actualización de seguridad de Debian
- [x] Verificar: en un contenedor `debian:13` sin red y solo con el anillo de claves público, `apt-get update` sobre el pool extraído no da ninguna advertencia y `apt-get -s install tlania` se resuelve; número de filas de `packages.tsv` = archivos del pool
Evidencia:

#### T17.1c Remasterizado y salidas
- [x] RED observado primero, `iso/tests/iso_layout_test.sh ISO NETINST` (extracción con xorriso, sin root): falla con la netinst sin modificar y pasa con la ISO del producto
- [x] Remasterizado con `xorriso -indev <netinst> -outdev <out> -boot_image any replay` (o la propia línea de comandos de `/.disk/mkisofs` de la netinst, la que haya registrado S-ISO); se agrega: `/tlania/` (pool), `/preseed.cfg` (o el anexo al initrd), `LICENSE`, `NOTICE`, `SOURCES.md`, `packages.tsv`; se edita: solo los archivos de menú (`boot/grub/grub.cfg`, `isolinux/*.cfg`, nombres confirmados en la netinst extraída) y `md5sum.txt`
- [x] Menú, BIOS y UEFI: "Install Tlania 0.1.0 alpha" (texto, por defecto), "Install Tlania 0.1.0 alpha (graphical)", "Rescue"; cada entrada de instalación lleva el argumento del preseed; por lo demás, los argumentos del kernel son los de la entrada de origen
- [x] Etiqueta del volumen `TLANIA-0-1-ALPHA-AMD64`; `/.disk/info` sin tocar (supuesto: apt-cdrom y el GRUB incrustado encuentran el disco por él; confirmar en S-ISO)
- [ ] `md5sum.txt` regenerado sobre el árbol final; la opción "check the integrity of the installation media" de d-i pasa con él
  - Prueba pendiente: solo se ejecutó `md5sum -c` (Abierto de T17.1/T17.2); falta la opción "check the integrity of the installation media" de d-i.
- [x] `iso_layout_test.sh` comprueba: el sha256 de cada archivo bajo `EFI/`, de `boot/grub/efi.img` y de cada `vmlinuz` igual al de la netinst (shim, GRUB y kernel idénticos byte a byte; la afirmación de Secure Boot la demuestra T17.5, no se supone); los tres títulos en ambos menús; por defecto = texto; la etiqueta; `md5sum -c md5sum.txt` limpio; el `InRelease` de ambas distribuciones del pool se verifica con la clave pública; ningún archivo llamado `*secret*`, `passphrase*` ni ningún bloque de clave privada en ninguna parte
- [x] `SOURCES.md` regenerado: recuentos por origen a partir de `packages.tsv`, fuentes de Debian en snapshot.debian.org para la marca de tiempo registrada, fuentes de Tlania (T16.5), la frase de D23; ninguna fila de AlmaLinux/EPEL
- [x] Salida `tlania-0.1.0-alpha.1-amd64.iso` + `SHA256SUMS` + `SHA256SUMS.asc` separado; `--keys` montado en solo lectura, el material de claves destruido al salir; camino de fallo: una frase de paso ausente o incorrecta no deja ninguna ISO ni ningún `SHA256SUMS` en `--out`
- [x] Verificar: tamaño de la ISO registrado; sumas de verificación y firma se verifican solo con la clave pública
Evidencia:

### T17.2 Preseed
Riesgo: ítems 5 y 2 (entrega del instalador; sin contraseña por defecto; un disco etiquetado borra la máquina sin atención) · repositorio tlania-distro · `iso/preseed.cfg`
- [x] RED observado primero, `iso/tests/preseed_test.sh`: claves obligatorias presentes, claves prohibidas ausentes, `debconf-set-selections --checkonly` limpio; falla con un archivo vacío
- [x] Localización como valores por defecto modificables (valor establecido y la pregunta se sigue mostrando: la forma `seen false`, confirmar en S-ISO): `debian-installer/locale` es_MX.UTF-8 con en_US.UTF-8 generado, `keyboard-configuration/xkb-keymap` latam, `time/zone` America/Mexico_City, `clock-setup/utc` true
- [x] Se preguntan en el camino atendido y, por tanto, no están en el archivo (lo comprueba la prueba): `netcfg/get_hostname`, `passwd/root-password*`, `passwd/user-password*`, `partman-auto/disk`, `partman/confirm`, `partman/confirm_nooverwrite`, `partman-lvm/confirm`, `partman-lvm/confirm_nooverwrite`, `partman/choose_partition`
- [x] Valores por defecto de particionado: `partman-auto/method` lvm, `partman-auto-lvm/guided_size` max, `partman-auto/choose_recipe` atomic
- [x] Paquetes: `tasksel/first` standard, ssh-server; `pkgsel/include` tlania; `pkgsel/upgrade` none; `popularity-contest/participate` false; `apt-setup/use_mirror` false, `apt-setup/local0/repository` = el pool del disco en la forma que registró S-ISO, `apt-setup/local0/key` = el archivo de clave pública de Tlania en el disco; ninguna clave `passwd/*-password` con valor en ninguna parte del archivo
- [x] Las respuestas de debconf de los paquetes que necesita el producto (por ejemplo, el tipo de servidor de correo de postfix), si las hay, viven en `iso/lists/debconf-product.cfg`, que incluye el preseed y aplica el netinstall; `lists_test.sh` comprueba que ambos usan ese único archivo
- [x] Solo `preseed/late_command`: `in-target systemctl enable tlania-firstboot.service amportal-reload.service`; la fuente APT sin conexión según la elección de S-ISO para el bug #1110957 (pool copiado a `/var/lib/tlania/pool` con su propio archivo `.sources`, o se conserva la entrada del cdrom); cuando el medio de respuestas está presente, `firstboot.answers` → `/target/etc/tlania-firstboot.answers` root 0600, después `late.sh` si existe; registro en `/target/root/tlania-install.log`, sin ningún secreto
- [x] Modo desatendido: `preseed/early_command` busca un volumen con la etiqueta `TLANIAANS` (ISO9660 o FAT) y carga `tlania-answers.cfg` con `debconf-set-selections`; sin él no cambia nada; documentado como función del producto con su riesgo (cualquier máquina arrancada con ese disco se instala sin atención)
- [ ] Caminos de fallo (preseed_test + una ejecución en QEMU): `TLANIAANS` sin `tlania-answers.cfg` → instalación atendida; `firstboot.answers` que no es 0600 en el destino → el primer arranque lo elimina sin usarlo y muestra los diálogos (regla existente de `read_answers()`)
  - Prueba pendiente: cubiertos solo por `iso/tests/preseed_test.sh` (24/0); falta la ejecución en QEMU (Abierto de T17.1/T17.2).
- [ ] Verificar: `debconf-set-selections --checkonly preseed.cfg`; instalaciones atendida y desatendida en QEMU
  - Prueba pendiente: `preseed_test.sh` (incluye `--checkonly`) y las instalaciones desatendidas BIOS/UEFI en QEMU pasaron (L32); falta la instalación atendida en QEMU.
Evidencia:
  Evidencia T17.1/T17.2 (2026-11-22, tlania-distro 50a92f3): RED build_inputs 9/7, closure 0/10, preseed y layout fallan sobre el spike; GREEN build_inputs 16/0, closure 10/0, preseed 24/0, lists 24/0, sbom 19/0, layout 44/0. Construcción: firma de la netinst 13.8.0 contra la clave de CD fijada, clave de Tlania `A6D2…9E1A` comprobada; clausura 400 archivos, `packages.tsv` 403 filas (391 debian, 12 tlania), pool 403 paquetes (281 MB) con dos Origins; ISO 1.087.635.456 bytes, sha512 `1ae750a6…11ac04`; `SHA256SUMS.asc` verificado con solo la clave pública (SHA-512), archivo alterado rc 1; frase errónea o ausente rc 1 sin salida. Instalaciones desatendidas sin red en QEMU: BIOS exit 0 (2181 s, 357 paquetes), UEFI exit 0 (2171 s, 366); ambos sistemas arrancan con los paquetes de Tlania del pool, `asterisk -V` 24.0.0, sin paquetes fuera de `ii`, `apt-get update` del pool correcto, `tlania-asterisk` con prioridad 600. Desviaciones aceptadas: preseed en `iso/preseed/` y listas en `iso/packages/`; clausura con un árbol de estado de apt sin privilegios en lugar de debootstrap (mismo resultado de dependencias); preseed por un initrd extra (los initrd oficiales quedan byte a byte); pools copiados a `/var/lib/tlania/pool` por un generador de apt-setup.
  Abierto: la opción de integridad del medio de d-i no se ejecutó (solo `md5sum -c`); caminos de fallo solo en pruebas unitarias; instalación atendida en QEMU sin correr; la comprobación de arranque llamaba a `gpgv` (no viene en trixie; corregido a `sqv`, sin volver a correr); Secure Boot no se repitió (probado en S-ISO); clausura completa de `tlania` y servicios de firstboot esperan la Fase 15.

### T17.3 Primer arranque en Debian
Riesgo: ítem 2 · repositorio tlania-firstboot
- [x] RED observado primero en `debian13` en un contenedor `debian:13`: `tests/depends_test.sh`, `tests/self_signed_test.sh` (nueva) y los casos portados de abajo fallan antes del cambio
- [x] El mismo contrato que hoy (marcadores, archivo de respuestas `/etc/tlania-firstboot.answers` 0600, diálogos en tty1 sin eco, rechazo de contraseñas vacías o comunes): root de MariaDB (hoy socket unix en Debian → se establece según S-DB), contraseña de admin, idioma de la PBX, controlador SIP; `install_amp` diferido + ganchos post-install-amp; certificado autofirmado por instalación en `/etc/ssl/tlania/`; tabla de nftables cargada
- [x] `tlania-admin-passwords`: `apply_mysql_root_password()` / `set_mysql_root_password()` (L504-562) usan la sentencia que registró S-DB y siguen escribiendo `mysqlrootpwd=` en `/etc/tlania.conf` mediante `atomic_write_file()`; `set_cyrus_password()` L566/L590 usan la ruta y el grupo de sasldb de S-MAIL; `cracklib-check` (L628) sigue rechazando una contraseña de diccionario; L1420 y L1441 leen el directorio de módulos y el certificado a través de la capa de plataforma (T14.5/T14.7), sin que quede ningún literal `/etc/httpd` ni `lib64`
  - Evidencia: tlania-firstboot 781183e: `ALTER USER root@localhost IDENTIFIED VIA unix_socket OR mysql_native_password` (S-DB H1) probado en un contenedor, contraseña ausente de 25 barridos de argv; sasldb de la capa primero; directorio de módulos y vhost SSL desde la capa; `tests/admin_passwords_test.php` (L22).
- [x] `generate_self_signed.sh`: ningún `sed` sobre el `openssl.cnf` del sistema (D26; hoy L3-6 editan `/etc/pki/tls/openssl.cnf`); uso extendido de clave pasado con `-addext`; idempotencia = la clave y el certificado existen; clave 0640 root:ssl-cert (T14.5); recarga del servidor web a través de la capa; instalado fuera de `/usr/local` (ruta acordada con W2)
  - Evidencia: tlania-firstboot 781183e (EKU con `-addext`, clave 0640 root:ssl-cert, reinicio de `unit.apache`, L22); instalado en `/usr/libexec/tlania-firstboot/` (`debian/tlania-firstboot.install`, W2 e30119a).
- [x] `tests/self_signed_test.sh`: dos ejecuciones en dos raíces temporales dan claves distintas; una segunda ejecución en la misma raíz no cambia nada; el certificado tiene serverAuth; no se modifica ningún archivo fuera de la raíz temporal
- [x] `policy-rc.d`/presets: los servicios que deben esperar al primer arranque no arrancan a medio configurar durante la instalación con d-i
- [x] Camino de d-i demostrado: con el arranque de servicios impedido en `/target` (confirmar en S-ISO que d-i lo hace), `apt-get install tlania` termina con todos los paquetes en `ii`, `/var/lib/tlania-firstboot/pending` e `/installamp` presentes, y el primer arranque completa el trabajo diferido sin red; camino de netinstall demostrado: los mismos paquetes en un sistema en marcha, servicios activos, los mismos marcadores
- [x] Depende de `openssl` (el hallazgo de EL10) y de cada herramienta que invoca: lo comprueba una prueba que extrae los comandos y los asocia con paquetes de `Depends`
- [x] `tests/depends_test.sh`: los comandos extraídos de `tlania-firstboot`, `tlania-admin-passwords`, `generate_self_signed.sh` (`openssl`, `dialog`, `cracklib-check`, `saslpasswd2`, `sqlite3`, `nft`, `mariadb`, `php`, `logger`, `stty`, `tlania-change-language`, `tlania-change-sip`, `amportal`) se resuelven cada uno con `dpkg -S` a un paquete que está en `Depends` del `.deb` construido o es Essential; un comando sin dueño hace fallar la prueba
- [x] Pruebas: el arnés de stubs existente portado; integración en la base de docker
- [x] Portados uno por uno: `tests/firstboot_run_test.sh` (58 comprobaciones, sobrescrituras `TLANIA_FIRSTBOOT_*`; el camino sin firewalld pasa a ser el caso por defecto, los casos de firewalld se quedan solo si T14.6 conservó ese código), `tests/firstboot_unit_test.sh` y `tests/no_patreon_dialog_test.sh` (leen el `.deb` construido en lugar del spec), `tests/admin_passwords_test.php` (37 comprobaciones), las dos compuertas sin cambios; integración en `tlania/base:deb13`: archivo de respuestas → `/etc/tlania.conf` tiene `mysqlrootpwd=`, los marcadores desaparecen, inicio de sesión web con la contraseña de las respuestas, un segundo arranque de la unidad se omite por `ExecCondition`
- [x] Verificar: suite del repositorio en `debian:13` todo PASS; ejecución de integración en `tlania/base:deb13` PASS; `gentle-ai review assess … --escalate-item 2`
Evidencia:

  - Evidencia (L48): tlania-firstboot 919ab59 + b8c0049 (revisión gentle-ai aprobada, escalada ítem 2; CI GitHub tras el push); depends_test y self_signed_test RED→GREEN; camino d-i con policy-rc.d 101 (todo ii, pending + /installamp), primer arranque sin red: marcadores borrados, HTTPS 200 con el certificado propio (SAN), login de admin, Asterisk reiniciado con pbx_config, tabla inet tlania; corte de luz a mitad de install_amp → reanudación desatendida con el archivo de respuestas conservado; netinstall con servicios activos completo; CI 10/10.
### T17.4 Netinstall
Riesgo: ítems 5 y 2 (se ejecuta como root en el sistema de un cliente; fija el ancla de confianza) · repositorio tlania-distro
- [x] RED observado primero: `netinstall/tests/preconditions_test.sh` (stubs de `os-release`, `dpkg`, `id`) falla contra el script de EL10 — L121: e83b3a3: preconditions_test RED 6/25 → 22/0; 22/0 again on 2026-11-23
- [x] `netinstall/tlania-netinstall.sh` para un Debian 13 amd64 limpio: comprobaciones de root y de versión, instala el anillo de claves a partir de una suma de verificación fijada, agrega `tlania.sources`, `apt-get install tlania`, segunda ejecución idempotente, archivo de registro; sin lógica de firewalld — L121: netinstall/tlania-netinstall.sh; fx10 qemu-2.log: run 1 exit 0 in 300 s, 910 packages, log 0600 root
- [x] Se conserva de `el10-final`: `--yes`, `--reboot`, `--repo URL`, `say`/`die`/`confirm`, registro `/var/log/tlania-netinstall.log` 0600, la advertencia de sistema no limpio (ahora `dpkg-query` para apache2, nginx, mariadb-server, asterisk, cualquier `php*-cli`; `/var/lib/mysql` no vacío; `/etc/asterisk`; una fuente PHP de terceros en `/etc/apt/sources.list.d`), "ya instalado → comprobar de nuevo cada paso" — L121: tlania-netinstall.sh:58-62 flags, :94-101 say/die/confirm, :106-123 dirty-host warning
- [x] Precondiciones: `ID=debian`, `VERSION_ID=13`, `dpkg --print-architecture` = amd64, uid 0; cada rechazo nombra lo que encontró; código de salida 1 sin tocar el sistema — L121: tlania-netinstall.sh:81-91; preconditions_test: Ubuntu, Debian 12, Alma 10, arm64, non-root each exit 1, named, nothing written
- [x] Confianza: se descarga `tlania-archive-keyring_<version>_all.deb`, se compara su sha256 con la constante del script y se instala con `dpkg -i`; si no coincide → no se instala nada, código de salida 1. `--key-url`/`--no-repo-gpgcheck` se sustituyen por `--keyring-url URL --keyring-sha256 SUM` (los repositorios de prueba también están firmados); nada de `trusted=yes`, nada en `trusted.gpg.d` — L121: tlania-netinstall.sh:142-154; test-netinstall.sh:378-392 (wrong sha, foreign key, trusted.gpg.d)
- [x] Fuente: `tlania-release` instalado desde el repositorio trae `tlania.sources`; con `--repo` se queda un `tlania-netinstall.sources` (deb822, `Signed-By` el anillo de claves) y se desactiva la entrada oficial; después `DEBIAN_FRONTEND=noninteractive apt-get -y install tlania` tras aplicar `iso/lists/debconf-product.cfg` — L121: tlania-netinstall.sh:165-214; fx10: tlania-netinstall.sources with Signed-By, official entries disabled; debconf answers = debconf-product.cfg
- [x] Se eliminan junto con sus comprobaciones: EPEL, CRB, la exclusión de PHP, el arreglo de paquetes fijados, el bucle de `systemctl enable`, los puertos de firewall-cmd, los mensajes de SELinux — L121: preconditions_test: no firewalld/EPEL/CRB/SELinux/dnf/rpm/trusted=yes logic
- [x] Segunda ejecución: código de salida 0, la salida de `dpkg-query -W` y el árbol de `/etc/apt` idénticos antes y después — L121: fx10 qemu-2.log: run 2 exit 0 in 3 s, dpkg-query -W identical (910), /etc/apt identical
- [ ] Prueba `netinstall/tests/test-netinstall.sh` en el snapshot `clean` del LXC/VM de Proxmox y en QEMU
- [ ] Base de QEMU: la netinst sin modificar arrancada con su kernel e initrd y un preseed solo de pruebas servido por el anfitrión (`url=`), guardada como `base.qcow2`; repositorio = el árbol de T16.2 por HTTP del anfitrión; se ejecuta dos veces, se coloca el archivo de respuestas, se reinicia y después `iso/test-install.sh --stages "noinstall checks"`; laboratorio: el LXC y la VM asignados por el orquestador se revierten a `clean` al terminar
- [ ] Verificar: ejecución 1 OK, ejecución 2 sin cambios, comprobaciones del invitado 0 FAIL en QEMU y en ambos destinos del laboratorio; ShellCheck rc 0
Evidencia:

### T17.5 Prueba de instalación automatizada
Riesgo: ninguno (código de pruebas; sirve de compuerta para los ítems 5 y 2 de T17.1-T17.3) · repositorio tlania-distro

#### T17.5a Port del arnés — `iso/test-install.sh --iso F --firmware bios|uefi|uefi-sb --cpu host|Nehalem|qemu64`
- [x] (L116: `iso/test-install.sh` removed, not ported; the harness is `lab/qemu-iso-install.sh` + `lab/qemu-iso-stages.sh`) `iso/test-install.sh` portado: matriz de QEMU BIOS, UEFI, UEFI Secure Boot (cadena firmada por Debian, claves de Microsoft inscritas) × CPU `host`, `Nehalem` (v2), `qemu64` (v1); comprobaciones del invitado (paquetes, servicios, nftables, ninguna denegación de AppArmor en el journal, ninguna unidad fallida), páginas, func A/B, batería desde referencias de git — L121: substituted per L116: lab/qemu-iso-install.sh + lab/qemu-iso-stages.sh cover bios/uefi/uefi-sb × host/Nehalem/qemu64 with every stage; isom5/isom6 summaries
- [x] Medio de respuestas: imagen ISO9660 con la etiqueta `TLANIAANS` hecha con xorriso (sin herramientas de FAT) que contiene `tlania-answers.cfg` (contraseña de root cifrada, usuario `usuario` en el grupo `sudo`, `partman-auto/disk` /dev/vda y las claves de confirmación, nombre del equipo, apagado al final, la clave de sin red que registró S-ISO), `firstboot.answers`, `late.sh` (clave SSH de root de la ejecución, marcador de finalización con el número de paquetes en el puerto serie) — L121: lab/iso-answers.sh:6-19,51-67 (xorriso ISO9660 TLANIAANS, SHA-512 crypt, sudo user, /dev/vda, power-off); summary: late marker TLANIA-LATE-DONE packages=932
- [x] Instalación con `-nic none`; primer arranque con `-nic user,restrict=on,hostfwd=…` (SSH accesible, el invitado no tiene ruta hacia fuera) hasta que desaparecen los marcadores; después un reinicio con la NIC sin restricciones para las baterías — L121: lab/qemu-iso-install.sh:116 (-nic none), :143 (restrict=on, hostfwd), steps at :14-23
- [x] Se conserva: directorio de ejecución 0700 con contraseñas aleatorias y una clave por ejecución, `ssh_config` + los shims de `ssh`/`scp`, `run_suite`/`result`/`summary.txt`, las etapas `checks pages funca funcb battery noinstall`, un reintento de firmware cuando el disco nunca se escribió (F8), fuentes desde referencias de git (`--battery-ref` por defecto `debian13` hasta T19.1); se elimina: `sso-workaround` (F1 corregido), `restorecon`, el grupo wheel — L121: iso-answers.sh:35-40 (0700 run dir, random passwords, run key); qemu-iso-stages.sh:56-77 (ssh_config + shims), :123 run_suite; install.sh:108-131 F8 retry; --battery-ref
- [x] `iso/fetch-ovmf.sh` portado: código + variables con las claves de Microsoft del paquete `ovmf` de Debian de una misma compilación (nombres de archivo confirmados en el paquete), descargado con apt en la imagen de construcción — L121: iso/fetch-ovmf.sh: one Debian ovmf .deb, CODE_4M.secboot + VARS_4M.ms, SOURCE.txt sha256
- [ ] Inventario: `dpkg-query -W` y las unidades habilitadas se guardan en cada ejecución; cada nombre=versión instalado está en `packages.tsv` o en la netinst
- [x] Los cambios en el invitado hechos solo para las pruebas se listan en el resumen (la fuente en línea de Tlania desactivada mientras no esté publicada, el archivo de entorno de la GUI mientras corren las baterías) — L121: isom6 bios-host-1 summary.txt lists the test-only guest changes (online source disabled, /etc/tlania-docker.env removed at the end)
- [x] Verificar: `--help` imprime el uso; ShellCheck rc 0; una ejecución `uefi`/`host` llega a `summary.txt` con una línea de resultado por suite — L121: qemu_harness_test 50/0 (--help); ShellCheck rc 0 on the harness; isom5/runs/uefi-host-1/summary.txt result GREEN, one line per suite
Evidencia:

#### T17.5b Port de las comprobaciones del invitado — `iso/lib/guest-checks.sh`, a partir de las 42 comprobaciones en `el10-final`
- [x] Se conservan tal cual: ningún marcador del primer arranque restante, archivo de respuestas eliminado, unidades de los componentes habilitadas, ninguna unidad fallida, `nft list table inet tlania` + regla de SSH, PHP 8.4, Asterisk 24, MariaDB 11.8, huella del certificado HTTPS, página de inicio de sesión con 200 y que dice Tlania, inicio de sesión de admin con la contraseña de las respuestas, contraseña incorrecta rechazada — L121: iso/lib/guest-checks.sh: markers, answers removed, nft+ssh, PHP 8.4, Asterisk 24, MariaDB 11.8, cert, login 200 + Tlania, admin login, wrong password refused
- [x] Servicios renombrados: `apache2`, `php8.4-fpm`, `ssh`, `chrony`, `cron`, más `asterisk mariadb postfix prosody cyrus-imapd fail2ban NetworkManager`; `rsyslog` solo si S-F2B lo conserva; `auditd` se elimina — L121: guest-checks.sh services loop apache2 … NetworkManager; rsyslog correctly absent (S-F2B.md:22)
- [ ] Sustituido: SELinux en enforcing → AppArmor habilitado; recuento de AVC → 0 líneas `apparmor="DENIED"` en `journalctl -k -b`; "cada RPM firmado" → la regla de inventario de T17.5a; firewalld inactivo → paquete firewalld no instalado; sin PHP 8.3 / sin Remi / exclusión de dnf → se eliminan
- [x] Agregado: `/etc/os-release` sigue con `ID=debian` y `/etc/tlania-release` presente (D23); `dpkg --audit` vacío y ningún paquete fuera del estado `ii`; no queda `/usr/sbin/policy-rc.d`; `apt-get check` limpio; el pool de php-fpm `tlania` corre como `asterisk` (D28); certificado bajo `/etc/ssl/tlania/`, clave no legible por todos; ninguna trampa `invalid opcode` en `journalctl -k` — L121: guest-checks.sh: os-release/tlania-release, dpkg --audit, all ii, no policy-rc.d, apt-get check, pool user asterisk, key mode, invalid opcode
- [x] Fila de CPU demostrada desde dentro del invitado: `ld.so --help` de glibc indica x86-64-v2 como soportado en `Nehalem` y no v3, y ningún nivel por encima de la base en `qemu64`; en `uefi-sb` la variable EFI `SecureBoot` se lee como habilitada (FAIL, no INFO, cuando la fila lo exigía) — L121: isom6 bios-nehalem-1 PASS CPU row v2; bios-qemu64-1 PASS CPU row v1; isom5 uefisb-host-1 SecureBoot=1 PASS
- [ ] Verificar: termina con `RESUMEN: PASS=n FAIL=0` en un contenedor de instalación de costura y en un invitado de la ISO; n registrado
Evidencia:

#### T17.5c Ejecuciones de la matriz (workers por acción; como máximo dos invitados de QEMU a la vez, F8 apareció con el anfitrión cargado)
| Fila | Firmware | CPU | Etapas |
|---|---|---|---|
| 1-3 | bios | host, Nehalem, qemu64 | checks pages funca funcb battery |
| 4-6 | uefi | host, Nehalem, qemu64 | checks pages funca funcb battery |
| 7-9 | uefi-sb | host, Nehalem, qemu64 | checks pages funca funcb battery |
| 10 | VM del laboratorio, firmware uefi | CPU del anfitrión del laboratorio (x86-64-v2 real) | checks pages funca funcb |
- [x] Filas 1-9 ejecutadas, un `summary.txt` cada una bajo el directorio del laboratorio `iso/test-runs/<stamp>-<firmware>-<cpu>/` — L127: round 5 (ISO sha256 6d91ecc8…, runs in ~/.cache/isom6/runs/<row>-<n>/ on the build host, not iso/test-runs/): 20 runs, one summary.txt each; rows 1-9 GREEN
- [ ] La misma instalación dirigida en el laboratorio Proxmox (VM 200-249 mediante las recetas de la API, ISO subida a `storage_isos`): hardware x86-64-v2 real
- [ ] Detalles de la fila del laboratorio: la ISO y la imagen `TLANIAANS` subidas a `storage_isos`, VMID asignado por el orquestador, tipo de CPU `host`, un solo agente en el laboratorio a la vez, VM destruida y la limpieza informada
- [x] Dos veces en verde seguidas en cada fila de la matriz (mantiene la regla de T9.8) — L115 (ronda 4, ISO sha256 772d4035…, ~/.cache/isom5/runs): bios/host 2/2 GREEN, uefi/host 2/2 GREEN (checks 43/0, pages 84/0, func-a 363/0, func-b 459/0, battery 187/0/1); uefi-sb, bios/Nehalem, uefi/qemu64 1/1 GREEN each; second runs pending — L127: round 5: rows 1-8 GREEN twice in a row; row 9 (uefi-sb/qemu64) run 2 RED from firmware F8 (harness), runs 3-4 GREEN back to back. Decision D-L127: emulated-CPU rows run install + guest checks (CPU row, invalid-opcode, services); host rows run every stage
- [ ] Instalación atendida una vez por consola en una fila UEFI: los valores por defecto mostrados son es_MX / latam / America/Mexico_City, se piden las confirmaciones de disco y LVM, se pide la contraseña de root, se registra el tiempo hasta el inicio de sesión web
- [ ] Verificar: 20 resúmenes terminan en `result GREEN`; una fila en rojo se corrige en la tarea que le corresponde y se repiten sus dos ejecuciones
Evidencia:

#### T17.5d Resultados
- [x] `docs/installer/results.md` reescrito con los números observados; diferencia de paquetes entre la instalación con la ISO y el netinstall explicada — L126: results.md rewritten with rounds 4-5 numbers; ISO-vs-netinstall difference by list diff
- [x] Contenido: tabla de construcción (entradas, snapshot, tamaño, sha256), la matriz con los segundos de instalación / primer arranque y los recuentos de cada suite por ejecución, hallazgos numerados de nuevo desde F1, la diferencia de paquetes ISO frente a netinstall a partir de los dos inventarios con un motivo por grupo — L126: build table, matrix seconds/counts, package difference grouped by reason (results.md)
- [x] Verificar: cada número del archivo tiene al lado su directorio de ejecución o su comando — L126: every number has its run dir or command next to it (checked by hand)
Evidencia:

### T17.6 Documentación del instalador para desarrolladores
Riesgo: ninguno · repositorio tlania-distro
- [x] `docs/installer/README.md`: entradas de la construcción, cómo se congela la clausura, cómo reconstruir para una versión puntual de Debian (la clausura deriva: una ISO por versión puntual), cómo probar — L121: docs/installer/README.md (2ff8804): build inputs, closure, point release, test sections
- [ ] Tabla de archivos que coincide con el árbol después de esta fase; las líneas de comandos exactas de `build-iso.sh`, `test-install.sh` y `test-netinstall.sh`; el formato del medio de respuestas y su riesgo; la tabla del menú de arranque; el procedimiento para una versión puntual en pasos numerados (nueva netinst + sumas, nuevo `--snapshot`, reconstrucción, diferencia de `packages.tsv` revisada, matriz dos veces en verde)
- [x] `docker/README.md` y las líneas del instalador del `CLAUDE.md` del espacio de trabajo ya no mencionan kickstart, mkksiso ni `tlania/isobuild:alma10` — L121: grep -cE 'kickstart|mkksiso|isobuild' = 0 in docker/README.md and Tlania/CLAUDE.md
- [x] Verificar: `grep -rnE 'kickstart|mkksiso|isobuild|TLANIAKS|x86_64\.iso' docs/installer iso netinstall` → ninguna coincidencia; cada ruta del README existe — L126: grep over docs/installer iso netinstall → 0 matches
Evidencia:

## Condiciones de salida
- [x] La ISO se instala sin conexión en BIOS/UEFI/Secure Boot y en una CPU v1 y una v2, dos veces en verde — L127: round 5: bios/uefi/uefi-sb × host/Nehalem(v2)/qemu64(v1) each GREEN twice in a row, -nic none during install
- [x] Netinstall idempotente — L121: fx10 qemu-2.log run 2 identical (as box 147)
- [x] Resultados documentados con las rutas de la evidencia — L137: docs/installer/results.md (24416e0) rounds 4-5 with every number next to its run dir or command; round 6 appended when it finishes

## Reversión
No se publica nada antes de T20.7.

## Notas para el orquestador
Resueltas por el orquestador el 2026-11-21 como las decisiones D40-D47 del índice (prevalecen cuando una nota y el esquema no coinciden); las notas que no cubren siguen abiertas para la tarea que nombran.
- `tlaniaPBX/tests/real-server/vm.sh:34` (rama `debian13`) todavía instala las herramientas de compilación de SIPp con `dnf`; la etapa `battery` de T17.5 no puede pasar hasta que una unidad de la Fase 14/15 lo porte. Hoy ninguna tarea se encarga de ello.
- Líneas de riesgo agregadas donde el esquema no tenía ninguna: T17.2 (5, 2) y T17.4 (5, 2); la lista de escalado del índice solo nombra T17.1 y T17.3, y su lista de verificadores no nombra T17.3, al que este archivo asigna un verificador (ítem 2).
- T17.1b: si el pool del disco se mantiene como fuente APT después de la instalación, una clausura congelada de Debian publicada con `Origin: Tlania` quedaría, por la fijación por origen de T16.1, por encima de las actualizaciones de seguridad de Debian; el archivo supone un segundo Origin, y la fijación de T16.1 debe coincidir solo con el primero.
- S-ISO, tal como está escrito en T13.3, no enumera las seis preguntas de los criterios de entrada; dos de ellas cambian el diseño (el preseed dentro del initrd; si el camino atendido puede mantener el idioma y el teclado como valores por defecto modificables).
- T14.5 mueve las rutas del certificado pero no menciona el `sed` sobre el `openssl.cnf` del sistema en `generate_self_signed.sh`; T17.3 lo cubre, y la ruta del script sale de `/usr/local/sbin` junto con W2 de T15.4.
- `tlania/deb-build:13` (T13.2) debe contener `debootstrap`, `aptly`, `xorriso`, `gnupg` y `shellcheck` para esta fase; la lista de T13.2 solo nombra una parte.
