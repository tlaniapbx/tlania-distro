# Instalador de Tlania: ISO, preseed, netinstall y prueba de instalación

Guía para desarrolladores del instalador de Debian 13 de Tlania 0.1.0 alpha. Los resultados de las
corridas están en [results.md](results.md). Los detalles internos de la ISO (estructura, etapas,
preseed) también se describen en [../../iso/README.md](../../iso/README.md).

Los archivos grandes nunca se guardan en un repositorio: el netinst, la ISO, la caché de trabajo,
los discos de las máquinas virtuales, los directorios de ejecución y los registros viven fuera de
todo árbol de trabajo.

## Resumen

- **ISO** (`iso/build-iso.sh`): el `debian-13.x.y-amd64-netinst.iso` oficial se reproduce con
  `xorriso -boot_image any replay`. Shim, GRUB, el kernel, `efi.img` y los initrds del netinst se
  conservan idénticos byte a byte, de modo que Secure Boot sigue funcionando. Se agregan: `/tlania/`
  (dos repositorios firmados como archivos tar, el llavero de Tlania, un initrd adicional con el
  preseed y la segunda etapa del preseed), `LICENSE`, `NOTICE`, `SOURCES.md`, `packages.tsv` y
  `netinst-packages.tsv`. Se reemplazan: `boot/grub/grub.cfg`, `isolinux/isolinux.cfg` y
  `md5sum.txt`. Etiqueta de volumen: `TLANIA-<VERSIÓN>-AMD64`, derivada de la versión de
  `tlania-release` (`0.1.0~beta1` → `TLANIA-0-1-0-BETA-1-AMD64`). La instalación no necesita red.
- **Instalación** (`iso/preseed/`, `iso/late/`): debian-installer se ejecuta sin modificaciones. La
  ruta predeterminada es atendida (es_MX / latam / America/Mexico_City preseleccionados; se
  preguntan nombre de host, contraseñas, disco y cada confirmación de particionado). Un medio de
  respuestas (`TLANIAANS`) la vuelve desatendida.
- **Netinstall** (`netinstall/tlania-netinstall.sh`): convierte un Debian 13 amd64 limpio y en
  ejecución en Tlania a través de la red, con el mismo conjunto de paquetes
  (`apt-get install tlania`).
- **Prueba de instalación**: `lab/qemu-iso-install.sh` (QEMU/KVM local) y `lab/pve-iso-install.sh`
  (laboratorio Proxmox) instalan la ISO con un medio de respuestas y ejecutan las verificaciones y
  baterías en el invitado.

## Archivos

| Ruta | Qué es |
|---|---|
| `iso/README.md` | el detalle interno de la ISO (estructura, etapas, preseed) |
| `iso/build-iso.sh` | la construcción de la ISO: etapas `input`, `closure`, `pool`, `iso`; `--help` imprime su uso |
| `iso/lib/iso-build.sh` | funciones compartidas por la construcción y sus pruebas (huellas fijadas, verificación del netinst, verificaciones del cierre, filas de `packages.tsv`, `md5sum.txt`, versión del producto, `netinst-packages.tsv`, verificación de actualización del sistema base) |
| `iso/lib/tlania-archive-keyring.pgp` | llavero público de `tlania-archive-keyring` (llave de publicación fijada `A6D2…9E1A`); es la referencia contra la que comparan las verificaciones de `--lab-key` (keygrips) |
| `iso/lib/inventory-check.sh` | la regla de inventario de un sistema instalado: cada nombre=versión instalado está en `packages.tsv` o en `netinst-packages.tsv`, y en la versión del pool cuando el pool incluye el paquete; bash + awk, lo ejecuta `lab/qemu-iso-install.sh` en el host del laboratorio |
| `iso/packages/installer-extras.list` | paquetes que d-i agrega por sí mismo además del sistema base, tasksel y `tlania` (kernel, cadena del cargador de arranque, LVM, locales, agentes de invitado, microcódigo); se resuelven dentro del cierre |
| `iso/packages/installer-alternatives.list` | paquetes que entran en conflicto con `installer-extras.list` (por ejemplo `grub-pc`); cada uno se resuelve por separado con el sistema base |
| `iso/packages/dahdi.list` | lo que la instalación agrega al producto para DAHDI (`tlania-dahdi`): el `pkgsel/include` del preseed es `tlania` más estos nombres, y la construcción los resuelve dentro del cierre para que nada se descargue durante la instalación |
| `iso/packages/voice.list` | lo que la instalación agrega al producto para los mensajes de voz sintetizada: el módulo `tlaniapbx-module-ttsprompts`, el motor `tlania-piper` y las voces `tlania-piper-voices-es-mx`. El `pkgsel/include` es `tlania`, `dahdi.list` y estos nombres; el cierre trae sus dependencias de Debian (`python3-onnxruntime`, `python3-numpy` y sus recomendados), así que el módulo funciona sin red. El módulo heredado de texto a voz sigue fuera (`iso/lists/excluded-tlania.list`) |
| `iso/lists/component-names.conf` | nombres del contrato del primer arranque (archivo de respuestas y sus llaves, marcadores, tabla del firewall, archivos del producto); es el único lugar del que las pruebas los leen |
| `iso/lists/excluded-tlania.list` | paquetes de Tlania que el repositorio APT publica pero la ISO no lleva en su pool (hoy `tlania-extras`, el paquete de transición que retira Meet, EXT-001); `drop_excluded` de `iso/lib/iso-build.sh` los quita al reunir los paquetes |
| `iso/preseed/preseed.cfg` | el preseed, empaquetado como `/preseed.cfg` en el initrd adicional `/tlania/preseed.gz` |
| `iso/preseed/stage2.cfg` | segunda etapa del preseed, cargada desde `/cdrom/tlania/stage2.cfg` una vez montado el medio; ejecuta `early.sh cdrom` |
| `iso/preseed/early.sh` | `preseed/early_command`: búsqueda del medio de respuestas, instalación del generador de apt-setup, solución provisional del error #1110957 de Debian |
| `iso/preseed/55tlania-pool` | generador de apt-setup: copia los dos pools del medio a `/var/lib/tlania/pool` en el destino |
| `iso/preseed/94tlania-quiesce` | paso de finish-install (lo instala `early.sh`): antes de que d-i desmonte `/target` detiene los procesos que siguen en el sistema instalado, los anota en `/root/tlania-install.log` y ejecuta `sync`, para que el primer arranque no recupere el journal de ext4 |
| `iso/preseed/debconf-product.cfg` | respuestas de debconf de los paquetes; las incluye el preseed y se incrusta en el netinstall |
| `iso/preseed/boot/grub.cfg`, `iso/preseed/boot/isolinux.cfg` | menús de arranque UEFI y BIOS de la ISO |
| `iso/late/late-di.sh` | `preseed/late_command` en el ramdisk de d-i: entrega del medio de respuestas y después `in-target.sh` |
| `iso/late/in-target.sh` | la parte de `late_command` que se ejecuta dentro del sistema instalado; hace fallar la instalación cuando algún paquete sigue siendo más antiguo que los pools |
| `iso/sbom.sh` | SBOM SPDX 2.3 en JSON a partir de `packages.tsv` |
| `iso/sources-list.sh` | `SOURCES.md` a partir de `packages.tsv` |
| `iso/fetch-ovmf.sh` | OVMF de Debian para las pruebas con QEMU (con y sin Secure Boot, con las llaves de Microsoft inscritas) |
| `iso/lib/guest-checks.sh` | verificaciones que se ejecutan como root en un invitado instalado después del primer arranque; termina con `RESUMEN: PASS=n FAIL=m` |
| `iso/lib/docker-over-ssh`, `iso/lib/battery-web.sh` | adaptadores para que las baterías de la interfaz gráfica y la batería del servidor real se ejecuten contra un invitado |
| `iso/tests/*.sh` | pruebas de la construcción; véase [Pruebas](#pruebas) |
| `iso/deb13/` | registro de un estudio previo de la ISO; no se usa para construir |
| `lab/iso-answers.sh` | directorio de ejecución y medio de respuestas `TLANIAANS` para una instalación de prueba |
| `lab/qemu-iso-install.sh` | instalación desatendida en QEMU/KVM local, primer arranque, verificaciones y etapas opcionales |
| `lab/qemu-iso-stages.sh` | baterías de la interfaz gráfica y del servidor real contra un invitado instalado |
| `lab/guest-online-sources.sh` | cambios a las fuentes APT del invitado, solo para pruebas, antes de las etapas con red |
| `lab/qemu-iso-attended.py` | instalación atendida conducida desde la consola (captura de pantalla por QMP + tesseract) |
| `lab/pve-iso-install.sh` | instalación desatendida en una máquina virtual nueva del laboratorio Proxmox (fila de laboratorio de la matriz) |
| `lab/preseed/trixie-minimal.cfg` | preseed, solo para pruebas, de una instalación mínima de Debian 13 en el laboratorio (se borra todo el primer disco); `netinstall/tests/test-netinstall.sh` lo sirve por HTTP al destino QEMU con un hash de root desechable y su propio `late_command`; `lab/build-preseed-iso.sh` lo incrusta en un netinst de laboratorio |
| `lab/preseed/lab-late.sh` | comodidades de laboratorio que se ejecutan con `in-target` al final de esa instalación (nombre de host tomado del número de serie SMBIOS, SSH solo con llave, consola serie); nada específico de Tlania |
| `lab/preseed/grub.cfg` | menú de arranque UEFI del netinst de laboratorio construido por `lab/build-preseed-iso.sh` |
| `lab/build-preseed-iso.sh` | solo para pruebas: el netinst oficial con `lab/preseed/trixie-minimal.cfg`, una llave SSH y `lab-late.sh` agregados al initrd (solo UEFI; borra el primer disco) |
| `tests/install/qemu_harness_test.sh` | el arnés de QEMU sin iniciar un invitado (uso, rechazos, reglas de pantalla, análisis del resumen, la verificación de inventario sobre los fixtures de la ronda 5 de la ISO, la verificación de pool del invitado con un stub de apt-get) |
| `tests/install/preseed_bootloader_test.sh` | `iso/preseed/preseed.cfg` fija `grub-installer/bootdev` para que una instalación con BIOS no se detenga a preguntar el disco de GRUB |
| `tests/install/fixtures/inventory/*` | `packages.tsv` y `netinst-packages.tsv` de la ronda 5 de la ISO y la salida de `dpkg-query -W` de un invitado, que lee `qemu_harness_test.sh` |
| `tests/install/guest_checks_mode_test.sh` | `iso/lib/guest-checks.sh` rechaza un valor desconocido de `TLANIA_GUEST_CHECKS` (rc 2, sin `RESUMEN`) |
| `tests/install/guest_checks_container_test.sh` | el modo contenedor de `iso/lib/guest-checks.sh` con una raíz temporal y sustitutos |
| `tests/install/battery_web_test.sh` | `iso/lib/battery-web.sh` vuelve a iniciar sesión tras el 302 vacío de una sesión expirada |
| `tests/install/resilience_battery_log_test.sh` | `lab/resilience.sh` conserva el registro de la batería de cada evento y nombra las primeras líneas FAIL de una batería que falla |
| `tests/install/backup_restore_test.sh`, `tests/install/soak_test.sh` | arneses de validación (`lab/backup-restore.sh`, `lab/soak.sh`, `lab/resilience.sh`) con sustitutos; viven aquí pero no son archivos del instalador |
| `tests/install/installer_docs_test.sh` | las tablas de este archivo contra el árbol: cada ruta existe y cada archivo versionado bajo `iso/`, `netinstall/` y `tests/install/` tiene una fila |
| `netinstall/tlania-netinstall.sh` | instalación por red sobre un Debian 13 existente |
| `netinstall/tests/preconditions_test.sh` | los rechazos del netinstall y su copia incrustada de `debconf-product.cfg`, con stubs |
| `netinstall/tests/test-netinstall.sh` | netinstall de extremo a extremo sobre un Debian 13 limpio (destino docker, QEMU, SSH o LXC) |
| `netinstall/tests/lib/qemu-preseed.sh` | construye el preseed de prueba del destino QEMU a partir de `lab/preseed/trixie-minimal.cfg` (paquetes de Debian desde `--snapshot`) |
| `netinstall/tests/qemu_preseed_test.sh` | ese preseed sin iniciar un invitado |

Un `<archivo>.license` junto a un archivo de esta tabla (las listas, los archivos del preseed, los
menús de arranque) es su archivo auxiliar de REUSE: contiene el copyright y la licencia SPDX de un
archivo cuyo formato no admite encabezado. No es una entrada del instalador y no tiene fila propia;
`tests/install/installer_docs_test.sh` lo cubre a través del archivo junto al que está.

Los archivos del instalador de AlmaLinux 10 (su contenedor de construcción, el descargador de RPM,
el archivo de respuestas, la marca de Anaconda, los prototipos, las listas de paquetes y el antiguo
script de prueba con QEMU) se retiraron de `main`; permanecen en la etiqueta `el10-final`
(`docs/el10-archive.md`). `iso/deb13/` es el registro de un estudio previo de la ISO y se conserva
como verificación local rápida con QEMU.

## Entradas de la construcción

| Entrada | Opción | Cómo se establece la confianza |
|---|---|---|
| netinst de Debian | `--netinst debian-13.x.y-amd64-netinst.iso` con `SHA512SUMS` y `SHA512SUMS.sign` en el mismo directorio | primero se verifica la firma de `SHA512SUMS` contra la llave fijada de los CD de Debian `DF9B9C49EAA9298432589D76DA87E80D6294BE9B` (de `--cd-keyring`, o del paquete `debian-keyring` obtenido con apt); el sha512 de la ISO se lee solo de ese archivo firmado |
| Paquetes de Tlania | `--repo DIR\|URL`: un directorio de archivos `.deb` (se omiten `*-dbgsym_*`), un árbol aptly publicado con `dists/tlania-13-testing`, o su URL | debe contener `tlania-archive-keyring`, cuya llave primaria debe ser `A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A`; apt obtiene y verifica un árbol; cualquier paquete cuyo nombre no sea `tlania*`/`tlaniapbx*` detiene la construcción |
| Archivo de Debian | `--snapshot YYYYMMDDTHHMMSSZ` (snapshot.debian.org; obligatorio para una construcción de publicación, véase [Regla del snapshot de Debian](#regla-del-snapshot-de-debian)); `--no-snapshot-dev` o una construcción de laboratorio: deb.debian.org en el momento | apt verifica el `InRelease` firmado contra `debian-archive-keyring` (`Check-Valid-Until: no` solo en la fuente del snapshot de `trixie-security`); cada archivo descargado se compara con el sha256 del índice firmado |
| Llave de firma | `--keys DIR` con `tlania-signing-subkey-secret.asc` y `passphrase.txt` | se lee solo en el host, dentro de un `GNUPGHOME` desechable (preferencias SHA-512) que se destruye al salir; nunca se monta en un contenedor ni aparece en una línea de comandos; subllave `F612214267D887A14FCB03FA8FB57350DD0CF4F7` |
| Conjunto del producto | `--install "PKG..."` (predeterminado `tlania`) | se validan los nombres de paquete; se registra en el encabezado de `packages.tsv` |

La versión del producto proviene del paquete `tlania-release` de `--repo`: `0.1.0~alpha3` produce
`tlania-0.1.0-alpha.3-amd64.iso` y el `--tag v0.1.0-alpha.3` predeterminado.

## Construcción de la ISO

```sh
DOCKER="sudo docker" iso/build-iso.sh \
    --repo DIR|URL --out DIR --keys DIR \
    --netinst /path/to/debian-13.x.y-amd64-netinst.iso \
    --snapshot 20261123T160000Z [--snapshot-dev-override] | --no-snapshot-dev \
    [--cd-keyring FILE] [--install "tlania"] \
    [--stage input|closure|pool|iso] [--work DIR] [--tag TAG] [--no-container] \
    [--lab-key KEYRING]
```

Las opciones son las de `iso/build-iso.sh --help` (su sinopsis:
`iso/build-iso.sh --repo DIR|URL --out DIR --keys DIR --netinst FILE [options]`).

Los pasos que necesitan herramientas de Debian se ejecutan en `tlania/deb-build:13` (sin
privilegios, con el uid de quien invoca y cada ruta montada en el mismo lugar; `IMAGE` reemplaza la
imagen); la firma se ejecuta en el host. `--no-container` ejecuta todo donde se invoque (pruebas y CI
dentro de esa imagen). `--stage input` y `--stage closure` no necesitan `--keys`. `--work`
(predeterminado `<out>/.work`) se conserva entre ejecuciones como caché de descargas.

Salidas en `--out`: `tlania-<version>-amd64.iso`, `SHA256SUMS`, `SHA256SUMS.asc` (separada, SHA-512,
verificada solo con la llave pública), `packages.tsv`, `netinst-packages.tsv`, `SOURCES.md`,
`tlania-<version>-amd64.spdx.json`, `tlania-archive-keyring.asc`, `build.log`. Una ejecución fallida
no deja ISO ni `SHA256SUMS` en `--out`.

### Regla del snapshot de Debian

Una construcción de publicación (sin `--lab-key`) se rechaza sin `--snapshot`, para cualquier
`--stage` y antes de escribir nada: el espejo vivo cambia todos los días, de modo que una ISO
construida desde él no puede reconstruirse (las rondas 4 y 5 de [results.md](results.md) sí
lo fueron). La publicación usa la marca fijada en `iso/lib/iso-build.sh`:

```sh
iso/build-iso.sh ... --snapshot "$(sed -n 's/^TLANIA_DEBIAN_SNAPSHOT=//p' iso/lib/iso-build.sh)"
```

`TLANIA_DEBIAN_SNAPSHOT` se cambia con un commit antes de etiquetar el release candidate, de modo
que la etiqueta lo congela; la etapa 8 de `lab/from-zero.sh` lee la misma línea
(`fz_rc_snapshot`) y construye con ella la ISO del laboratorio. `--no-snapshot-dev` construye una
ISO en modo de publicación desde deb.debian.org solo para desarrollo; no puede combinarse con
`--snapshot` y ningún flujo de trabajo puede pasarlo (`tests/release/snapshot_guard_test.sh`).
Una construcción de publicación también rechaza un `--snapshot` distinto del fijado (el entorno no
puede cambiar la marca fijada: `iso/lib/iso-build.sh` la asigna). `--snapshot-dev-override`
construye con otra marca para desarrollo; se rechaza sin `--snapshot` o con la marca fijada misma,
ningún flujo de trabajo puede pasarlo, y cada registro dice entonces «differs from the rc pin PIN:
development build, not a release build». Una construcción de laboratorio (`--lab-key`) puede seguir
omitiendo `--snapshot` o usar otra marca.

Elección de la marca:

1. Tome una hora posterior a la versión puntual del `--netinst` (y posterior a cualquier
   actualización de seguridad que la ISO deba incluir), en UTC, con formato `YYYYMMDDTHHMMSSZ`.
   Se rechaza una marca en el futuro o una que no sea una hora real (`20261131T000000Z`): hasta
   que esa hora haya pasado, snapshot.debian.org aún serviría snapshots más recientes.
2. Compruebe a qué se resuelve (snapshot.debian.org sirve el snapshot más reciente igual o anterior
   a la marca):
   `curl -fsS https://snapshot.debian.org/archive/debian/STAMP/dists/trixie/InRelease | grep -E '^(Version|Date):'`
   debe mostrar la versión puntual del netinst (`Version: 13.8` para `debian-13.8.0`), y
   `.../archive/debian-security/STAMP/dists/trixie-security/InRelease` la fecha de seguridad
   deseada. Una marca anterior al netinst hace fallar la construcción en la verificación de
   actualización del sistema base.
3. Anote ambas líneas `Date:` en el comentario sobre `TLANIA_DEBIAN_SNAPSHOT`, haga el commit y
   etiquete el release candidate.

La marca queda registrada en `build.log` (`build-iso: Debian archive: snapshot.debian.org STAMP`),
en la línea de encabezado `# debian:` de `packages.tsv`, en la sección «Archivo de Debian» de
`SOURCES.md` y en el `creationInfo.comment` del SBOM SPDX; una construcción con `--no-snapshot-dev`
dice «no snapshot (development build, not reproducible)» en esos mismos cuatro lugares. Los
snapshots con más de una semana de antigüedad traen un `Valid-Until` vencido en `trixie-security`:
su fuente de snapshot establece `Check-Valid-Until: no` (el `Release` de `trixie` no tiene
`Valid-Until`, así que su fuente conserva el valor predeterminado de apt); la firma se sigue
verificando contra `debian-archive-keyring`. La caché de `--work` se reutiliza solo para archivos
cuyo sha256 coincide con el índice firmado del snapshot.

### ISO solo de laboratorio (`--lab-key`)

`--lab-key KEYRING` existe únicamente para la corrida del laboratorio desde cero (etapa 8, véase
[../lab/from-zero.md](../lab/from-zero.md)): el repositorio de esa corrida se firma con una llave
desechable creada en el constructor, que la subllave de publicación fijada no puede reemplazar. Con
esa opción, solo para esa construcción:

- KEYRING (el llavero público de la llave de laboratorio) debe contener una sola llave en la que
  ninguna llave primaria ni subllave sea una de publicación fijada (`A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A`,
  subllave `F612214267D887A14FCB03FA8FB57350DD0CF4F7`, ambas fijadas en `iso/lib/iso-build.sh`) y
  ninguna llave tenga el keygrip de una llave de `iso/lib/tlania-archive-keyring.pgp` (el llavero
  público de `tlania-archive-keyring` 0.1.0~alpha1, verificado contra ambas fijaciones; si falta o
  es distinto, se rechaza toda llave de laboratorio): el material de una llave de publicación
  incorporado a una llave de laboratorio se rechaza bajo cualquier huella. Todos los uid de la
  llave deben decir `LAB ONLY` con exactamente una dirección `<...>` en `.invalid` (la etapa 6 usa
  `Tlania LAB ONLY from-zero key, never for release <lab-only@tlania.invalid>`), la llave debe
  expirar en un máximo de 31 días y tener exactamente una subllave de firma; de lo contrario la
  construcción se detiene antes de firmar o leer algo.
- Los pools y `SHA256SUMS` se firman con esa subllave (su secreto proviene de `--keys` como de
  costumbre) y el disco incluye KEYRING como `/tlania/tlania-archive-keyring.pgp`; el paquete
  `tlania-archive-keyring` de `--repo` se incluye pero no se usa para la verificación.
- La ISO queda marcada: archivo `tlania-<version>-lab-only-amd64.iso`, volumen
  `TLANIA-LAB-ONLY-AMD64`, `/LAB-ONLY.txt` (también en `--out`, con ambas huellas); la verificación
  de estructura se ejecuta con el mismo `--lab-key`.
- Las salidas de laboratorio en `--out` nunca usan un nombre de publicación: `lab-only-SHA256SUMS`,
  `lab-only-SHA256SUMS.asc`, `lab-only-packages.tsv`, `lab-only-netinst-packages.tsv`,
  `lab-only-SOURCES.md`, `lab-only-build.log`, `tlania-lab-keyring.asc`. Una construcción de
  laboratorio rechaza un `--out` que contenga un artefacto de publicación (`SHA256SUMS`,
  `SHA256SUMS.asc`, `packages.tsv`, `netinst-packages.tsv`, `SOURCES.md`,
  `tlania-archive-keyring.asc`, una ISO de publicación); una construcción de publicación rechaza uno
  que contenga un artefacto de laboratorio.
- La fijación de la llave de los CD de Debian, las verificaciones del cierre y la verificación
  de estructura no cambian.

Solo la opción activa este modo (no hay variable de entorno; `--lab-key ''` es un error, no el modo
de publicación), y se rechaza cuando `GITHUB_ACTIONS` está definida o `CI=true` (en cualquier
combinación de mayúsculas): ningún flujo de trabajo puede construir una ISO de laboratorio
(`tests/release/lab_key_guard_test.sh`). Sin la opción, la subllave y la huella fijadas se exigen
exactamente como antes (`iso/tests/lab_key_test.sh`). Una ISO de laboratorio nunca es un artefacto
de publicación.

## Cómo se congela el cierre de dependencias

1. **Fuentes.** Una raíz de apt sin privilegios con `trixie` y `trixie-security` (`main`,
   `non-free-firmware`) desde snapshot.debian.org en `--snapshot` (deb.debian.org solo para
   `--no-snapshot-dev` o una construcción de laboratorio sin `--snapshot`), más un índice local con
   exactamente los archivos `.deb` de Tlania reunidos por `input`. Cualquier advertencia de
   `apt-get update` detiene la construcción.
2. **Resolución.** Cada paquete de prioridad required, important y standard, más `tasksel`,
   `tasksel-data`, `task-ssh-server` y `iso/packages/installer-extras.list`, con las
   recomendaciones tal como las instala d-i. `--install` más los nombres de
   `iso/packages/dahdi.list` y `iso/packages/voice.list` se resuelven por separado sobre ese conjunto (como los instala pkgsel
   sobre la base instalada); cada línea de `installer-alternatives.list` se resuelve solo con el
   conjunto base.
3. **Descarga y verificación.** Cada archivo se descarga y se compara con el sha256 del índice
   firmado; cualquier origen distinto de `debian`, `debian-security` o `tlania` detiene la
   construcción.
4. **Registro.** `packages.tsv`: una fila por cada `.deb` del disco, separada por tabuladores:
   nombre, versión, origen, sha256, paquete fuente, versión fuente. Su encabezado registra el
   archivo netinst y su sha512, la marca del snapshot y el `Date:` de ambos archivos `Release`,
   `--repo`, el conjunto de instalación y los nombres de los snapshots de aptly. Todo binario de
   Tlania está en el disco, haya sido necesario o no.
5. **Publicación.** Dos publicaciones de aptly: `Origin: Tlania`, suite `tlania-13-testing` (todos
   los binarios de Tlania) y `Origin: Tlania-ISO-Debian`, suite `trixie-tlania-iso` (el cierre de
   Debian). `InRelease` y `Release.gpg` se firman en el host (SHA-512) y se verifican con la llave
   pública; el pool debe contener exactamente tantos archivos `.deb` como filas tiene
   `packages.tsv`. Se entregan como `/tlania/tlania-pool.tar` y `/tlania/debian-pool.tar` (un árbol
   `dists/` firmado en el medio rompe `apt-cdrom`).

En el sistema instalado, los dos pools permanecen como fuentes APT locales y firmadas en
`/var/lib/tlania/pool`; la entrada `cdrom` queda comentada.

### El sistema base y los pools

d-i instala el sistema base y el kernel desde el propio netinst (debootstrap, base-installer), no
desde los pools, de modo que esos paquetes llegan en las versiones del netinst. Cuando los pools
incluyen una versión más reciente (una actualización de seguridad publicada después de la versión
puntual: en la ronda 5 de la ISO, krb5 `1.21.3-5+deb13u1` en el netinst y `+deb13u2` en el pool; el
kernel 6.12.117 / 6.12.118), la instalación debe terminar en la del pool:

- `input` escribe `netinst-packages.tsv` a partir de los índices `Packages` de binarios del netinst
  (nombre, versión, arquitectura; se excluyen los udeb). Se entrega junto a `packages.tsv`, en la
  ISO y en `--out`.
- El preseed responde `pkgsel/upgrade select safe-upgrade`: pkgsel ejecuta
  `apt-get --no-install-recommends upgrade --with-new-pkgs` contra las fuentes del medio antes de
  tasksel (sin red; un paquete de ABI de kernel nuevo se instala junto al del netinst).
- `pool` simula esa actualización (`upgrade_check`): todos los paquetes del netinst instalados y los
  pools firmados como únicas fuentes. Todo paquete del netinst que `packages.tsv` incluya en una
  versión más reciente debe actualizarse a ella; de lo contrario la construcción se detiene y lo
  nombra (`name old -> new`). Los paquetes del netinst que entran en conflicto entre sí (`grub-pc`,
  `grub-efi-*`) se simulan uno a la vez. Un paquete del netinst que `packages.tsv` incluye solo en
  versiones más antiguas también detiene la construcción y lo nombra
  (`name netinst-version (pool versions)`): safe-upgrade nunca baja de versión, de modo que el
  sistema instalado conservaría la versión del netinst e incumpliría la regla de inventario que se
  describe más adelante.
- `late/in-target.sh` repite la actualización (no hace nada después de pkgsel; conserva los archivos
  de configuración que la instalación cambió) y hace fallar la instalación cuando
  `apt-get -s dist-upgrade` contra los pools todavía encuentra algún paquete.
- En el sistema instalado, `iso/lib/guest-checks.sh` ejecuta la misma simulación solo contra las
  fuentes de los pools (listas y caché temporales) y `lab/qemu-iso-install.sh` verifica el
  inventario con `iso/lib/inventory-check.sh`: cada nombre=versión instalado es una fila de
  `packages.tsv` o de `netinst-packages.tsv` (el paquete de ABI de kernel antiguo del netinst e
  `installation-report` son propios del netinst), y todo paquete que los pools incluyen está en la
  versión del pool. Los pools y el netinst son solo amd64: una fila de otra arquitectura
  (`libc6:i386`) nunca coincide, y una lista con solo comentarios y líneas en blanco es un error,
  nunca un resultado aprobado.

El cierre es una fotografía de trixie en un momento dado: el mismo `--snapshot` resuelve los
mismos archivos en cualquier día posterior, mientras que una construcción sin él resuelve otras
versiones (de ahí la regla del snapshot anterior). Se construye una ISO por cada versión puntual de
Debian, a partir del netinst de esa versión y de un snapshot tomado después de ella.

## Reconstrucción para una versión puntual de Debian

1. Descargue el nuevo `debian-13.x.y-amd64-netinst.iso` con sus `SHA512SUMS` y `SHA512SUMS.sign`
   desde `https://cdimage.debian.org/debian-cd/13.x.y/amd64/iso-cd/` a un directorio fuera del
   árbol de trabajo. No se verifica nada a mano: `input` verifica la firma y el sha512.
2. Elija una nueva marca de `--snapshot` (`YYYYMMDDTHHMMSSZ`) en snapshot.debian.org posterior a la
   versión puntual, de modo que `trixie` y `trixie-security` la incluyan (pasos en
   [Regla del snapshot de Debian](#regla-del-snapshot-de-debian)), y regístrela con un commit como
   `TLANIA_DEBIAN_SNAPSHOT` en `iso/lib/iso-build.sh` antes de etiquetar el release candidate.
3. Reconstruya en un `--out` nuevo con el nuevo `--netinst` y `--snapshot` (el mismo `--repo`, o el
   árbol de Tlania de la versión que se construye). Ejecutar primero `--stage closure` es una forma
   económica de ver el conjunto resuelto antes de firmar nada.
4. Revise la diferencia de `packages.tsv` contra la construcción anterior, por ejemplo
   `diff <(grep -v '^#' OLD/packages.tsv | cut -f1-3) <(grep -v '^#' NEW/packages.tsv | cut -f1-3)`:
   cada paquete agregado, eliminado o modificado necesita una razón (actualización de la versión
   puntual, actualización de seguridad, nueva ABI de kernel, cambio de Tlania). Un cambio que nadie
   pueda explicar detiene la publicación.
5. Ejecute la matriz de instalación (más adelante) y exija dos corridas VERDES consecutivas en cada
   fila antes de publicar la ISO; registre los números en [results.md](results.md).

## Menú de arranque

Ambos menús (`iso/preseed/boot/grub.cfg` para UEFI, `iso/preseed/boot/isolinux.cfg` para BIOS)
conservan los argumentos del kernel del netinst. Tiempo de espera de 10 s; la primera entrada es la
predeterminada. `iso/build-iso.sh` reemplaza `@PRODUCT_TITLE@` por «Tlania PBX \<versión\>», con la versión
del paquete `tlania-release` (`0.1.0~alpha4+1` → «Tlania PBX 0.1.0 alpha.4»).

| # | Entrada | Kernel / initrd | Argumentos agregados a los del netinst |
|---|---|---|---|
| 1 (predeterminada) | Install Tlania PBX \<versión\> | `/install.amd/vmlinuz`, initrds `/install.amd/initrd.gz` + `/tlania/preseed.gz` | `preseed/file=/cdrom/tlania/stage2.cfg` |
| 2 | Install Tlania PBX \<versión\> (graphical) | `/install.amd/vmlinuz`, initrds `/install.amd/gtk/initrd.gz` + `/tlania/preseed.gz` | `preseed/file=/cdrom/tlania/stage2.cfg` |
| 3 | Rescue | `/install.amd/vmlinuz`, initrd `/install.amd/initrd.gz` | `rescue/enable=true` (sin preseed de Tlania) |

GRUB encuentra el medio por `/.disk/id` (el `EFI/debian/grub.cfg` del netinst), no por la etiqueta
del volumen.

## Medio de respuestas (instalación desatendida)

Un volumen con la etiqueta `TLANIAANS` (ISO 9660 o FAT) conectado durante el arranque. `early.sh` lo
busca justo después de leer `/preseed.cfg` y otra vez cuando el medio de instalación ya está
montado (segunda etapa), de modo que un dispositivo que aparece tarde también se encuentra.

| Archivo en el volumen | Efecto |
|---|---|
| `tlania-answers.cfg` (obligatorio) | se carga con `debconf-set-selections`; contiene lo que pregunta la ruta atendida: nombre de host, contraseñas de root y del usuario (cifradas), disco, confirmaciones de particionado y apagado al final |
| `firstboot.answers` (opcional) | se instala como `/etc/tlania-firstboot.answers` (root, 0600); llaves `TLANIA_MARIADB_PASSWORD`, `TLANIA_ADMIN_PASSWORD` |
| `late.sh` (opcional) | se ejecuta dentro del sistema instalado al final de `late_command` |

Sin el volumen, sin `tlania-answers.cfg` en él, o cuando el archivo no se carga, no cambia nada y la
instalación sigue siendo atendida. Un disco de respuestas en una unidad óptica se desconecta del
kernel después de leerse (el `apt-cdrom add` de apt-setup lo recorrería). `lab/iso-answers.sh`
escribe un medio de prueba.

**Riesgo:** toda máquina que arranque desde la ISO de Tlania con un volumen `TLANIAANS` conectado se
borra y se instala sin hacer preguntas. Limite esos medios a invitados de prueba desechables o a un
destino aislado.

## Pruebas

No existe un `test-install.sh`: su función la cumplen `lab/qemu-iso-install.sh` (QEMU/KVM local) y, para la fila de laboratorio, `lab/pve-iso-install.sh`. Cada línea de comandos siguiente es la sinopsis que imprime el `--help` del script,
excepto `netinstall/tests/test-netinstall.sh`, cuyo uso es el comentario de su encabezado (responde
a `--help` con `unknown option`).

### Pruebas de construcción y del arnés (sin invitado)

```sh
sudo docker run --rm -v "$PWD:/w:ro" -w /w tlania/deb-build:13 bash iso/tests/<test>.sh
bash tests/install/qemu_harness_test.sh
bash tests/install/installer_docs_test.sh
bash netinstall/tests/preconditions_test.sh
```

| Prueba | Qué verifica |
|---|---|
| `iso/tests/build_inputs_test.sh` | firma de `SHA512SUMS` antes de la suma; la manipulación, otra llave, un nombre ausente y un sha512 incorrecto fallan antes de descargar cualquier paquete |
| `iso/tests/closure_test.sh` | cierre de apt sin privilegios; un paquete ausente, un tercer origen y un sha256 incorrecto detienen la construcción y nombran el paquete |
| `iso/tests/lab_key_test.sh` | `--lab-key`: se acepta la forma de la llave de la etapa 6; se rechazan los llaveros que no son de laboratorio (uid, una dirección `.invalid`, expiración, subllave, dos llaves, una subllave o llave primaria de publicación de prueba incorporada en una llave de laboratorio, el mismo material incorporado bajo una huella nueva); un llavero de publicación ausente o que no sea la llave fijada rechaza toda llave de laboratorio; sin la opción se exige la subllave fijada y ninguna variable de entorno activa el modo de laboratorio; se rechazan un valor vacío, `GITHUB_ACTIONS` y `CI=true`; las salidas de laboratorio y de publicación nunca comparten nombres ni un `--out` |
| `iso/tests/snapshot_test.sh` | una construcción de publicación sin `--snapshot` se rechaza para cada `--stage` antes de escribir `--out`; `--no-snapshot-dev` pasa y se registra como no reproducible; se rechazan `--snapshot` con `--no-snapshot-dev` (en cualquier orden), una marca futura y una fecha imposible (`20260229T000000Z`, `20261122T235960Z`); se rechaza un `--snapshot` de publicación distinto del fijado, y `--snapshot-dev-override` lo deja pasar marcado en `build.log`, `SOURCES.md` y el SBOM; `TLANIA_DEBIAN_SNAPSHOT` en el entorno no mueve la fijación; forma de la URL del snapshot, `Check-Valid-Until: no` solo en `trixie-security`, solo el llavero del archivo de Debian; la marca en `build.log`, `SOURCES.md` y el SBOM; el `TLANIA_DEBIAN_SNAPSHOT` fijado es una marca pasada válida |
| `tests/release/snapshot_guard_test.sh` | ningún flujo de trabajo pasa `--no-snapshot-dev` ni `--snapshot-dev-override` ni ejecuta `build-iso.sh` sin `--snapshot`; existen el rechazo y la fijación única; la etapa 8 del laboratorio desde cero pasa la fijación |
| `tests/release/lab_key_guard_test.sh` | ningún flujo de trabajo nombra el modo de laboratorio; `build-iso.sh` lo establece solo desde `--lab-key` y nunca reasigna las fijaciones |
| `iso/tests/iso_layout_test.sh ISO NETINST [--lab-key KEYRING]` | cadena de arranque idéntica a la del netinst, solo cambian los menús y `md5sum.txt`, títulos y preseed en los menús, etiqueta, `md5sum -c`, firmas de ambos pools, `/netinst-packages.tsv` igual a los índices del netinst, nada secreto en el disco (también es la última verificación de la construcción); ISO de publicación: llavero fijado, sin `/LAB-ONLY.txt`; con `--lab-key`: volumen, marcador y llavero de laboratorio |
| `iso/tests/preseed_test.sh` | llaves del preseed obligatorias y prohibidas (un solo `pkgsel/upgrade`, `safe-upgrade`), `debconf-set-selections --checkonly`, `early.sh` con y sin medio de respuestas, los pasos de `in-target.sh` (verificación de actualización del pool con un stub de apt-get) |
| `iso/tests/upgrade_test.sh` | filas de `netinst-packages.tsv` a partir de `Packages(.gz)`; `upgrades_due` (krb5, kernel); `upgrade_check` sobre repositorios de prueba: pasa cuando la actualización alcanza cada versión del pool, detiene la construcción nombrando un paquete que la actualización retiene (dependencia ausente, `Breaks`, una versión ausente del índice del pool) y un pool que incluye un paquete del netinst solo en una versión más antigua |
| `iso/tests/lists_test.sh` | los nombres de `iso/packages/*.list` existen en trixie (red), ningún nombre de componente anterior al cambio de nombre en los scripts del instalador, una sola copia de las respuestas de debconf |
| `iso/tests/product_version_test.sh` | nombre del archivo ISO y etiqueta predeterminada a partir de la versión de `tlania-release` |
| `iso/tests/sbom_test.sh` | salida de `iso/sbom.sh` y de `iso/sources-list.sh` |
| `tests/release/iso_closure_ci_test.sh` | `.github/workflows/iso-closure.yml` y `.github/ci/iso-closure.sh`: sin secretos ni token, permisos de solo lectura, sin modo de laboratorio ni opciones de snapshot de desarrollo, disparadores (manual, semanal, `pull_request` limitado a `iso/**`), solo las etapas `input` y `closure` con el snapshot fijado y sin `--keys`, nada que etiquete o publique, acciones fijadas por SHA |

### Comprobación del cierre en CI (`iso-closure.yml`)

`.github/workflows/iso-closure.yml` ejecuta en GitHub Actions las etapas `input` y `closure` de
`iso/build-iso.sh` (por medio de `.github/ci/iso-closure.sh`), sin llaves y sin producir ISO:

- verifica el `debian-13.8.0-amd64-netinst.iso` oficial con la firma de `SHA512SUMS` (llave fijada
  de los CD de Debian) y su sha512;
- toma los paquetes de Tlania del árbol APT publicado (`https://tlaniapbx.github.io/tlania-repo/debian`,
  suite `tlania-13-testing`), cuya llave debe ser la fijada y cuyo `InRelease` verifica apt;
- resuelve el cierre de dependencias contra `TLANIA_DEBIAN_SNAPSHOT` de `iso/lib/iso-build.sh` y
  compara cada archivo descargado con el sha256 del índice firmado.

Se ejecuta a mano (`workflow_dispatch`), cada lunes a las 06:17 UTC y en cada `pull_request` hacia
`main` que cambie `iso/**` o los dos archivos de la comprobación. No lee secretos, tiene
`permissions: contents: read` y no etiqueta, publica ni empuja nada; deja como artefacto
`iso-closure` (7 días) `build.log`, `packages.tsv`, `netinst-packages.tsv` y `closure.uris`.

El netinst (~800 MB) y los `.deb` del cierre (~670 MB) se guardan en la caché de Actions (claves por
versión del netinst y por snapshot más el contenido de `iso/packages/` e `iso/lists/`); cada ejecución
los vuelve a verificar, de modo que la caché solo ahorra descargas. Con la caché llena tarda unos
minutos; la primera descarga del cierre desde snapshot.debian.org puede pasar de una hora (límite del
job: 180 minutos). Al cambiar `TLANIA_DEBIAN_SNAPSHOT` a otra versión puntual de Debian, cambie
también `netinst_version` en `.github/ci/iso-closure.sh`.

Prueba el árbol publicado, no la rama `main` de cada componente: es la entrada de una ISO de
publicación, está firmado y se descarga sin credenciales. Los artefactos de CI de los otros
repositorios (lo que usa el job `collect` de `release.yml`) se descargan por la API de GitHub con un
token, y esta comprobación no usa ninguno, ni siquiera el del job. En local, el mismo script en un contenedor `debian:13`:

```sh
sudo docker run --rm -v "$PWD:/w:ro" -v /ruta/netinst:/n -v /ruta/trabajo:/t -w /w debian:13 \
    sh -c 'bash .github/ci/iso-closure.sh tools && bash .github/ci/iso-closure.sh closure /n /t/work /t/out'
```

### Matriz de instalación (QEMU/KVM)

```sh
iso/fetch-ovmf.sh OVMF_DIR                     # once: Debian's OVMF, with and without Secure Boot
lab/iso-answers.sh RUN_DIR [--disk /dev/vda] [--hostname NAME] [--no-cfg]
OVMF_SB_DIR=OVMF_DIR lab/qemu-iso-install.sh --run-dir RUN_DIR --iso tlania-<version>-amd64.iso \
    [--firmware bios|uefi|uefi-sb] [--cpu TYPE] [--memory MB] [--ssh-port N] [--https-port N] \
    [--install-timeout S] [--firstboot-timeout S] \
    [--stages "checks pages funca funcb battery"] [--battery "setup 00 ..."] [--inventory DIR] \
    [--f8-retries N] [--f8-window S] [--cdrom-bus ahci|scsi]
```

Un directorio de ejecución por cada instalación. `qemu-iso-install.sh` instala sin ninguna NIC,
arranca el disco con una NIC en modo usuario restringida al host (SSH y HTTPS redirigidos a
`127.0.0.1`), espera el primer arranque, ejecuta `iso/lib/guest-checks.sh` y guarda el inventario
(`dpkg-query -W`, unidades habilitadas); después lo verifica con `iso/lib/inventory-check.sh` contra
el `packages.tsv` y el `netinst-packages.tsv` de la ISO (`RUN_DIR/inventory.txt`; se leen de
`--inventory DIR`, por omisión el directorio de la ISO, `lab-only-*` para una ISO de laboratorio;
sin ellos no inicia nada). Cuando `--stages` nombra `pages`, `funca`, `funcb` o `battery`, el
invitado se arranca de nuevo con una NIC sin restricciones y `lab/qemu-iso-stages.sh` las ejecuta.
Resultado: `RUN_DIR/summary.txt`, una línea por suite y `result GREEN` o `result RED`; sale con 0
solo cuando todo pasó. El invitado queda en ejecución; deténgalo con
`ssh -F none -i RUN_DIR/id_ed25519 -p PORT root@127.0.0.1 poweroff`. Valores predeterminados:
`--firmware uefi`, `--cpu host`, `--stages checks`; `--cpu qemu64` es la fila x86-64-v1 y
`--cpu Nehalem` la v2. Ejecute como máximo dos invitados a la vez.

Falla F8: el firmware a veces nunca inicia el instalador desde el DVD AHCI (OVMF/shim en el puerto
serie: `Unexpected return from initial read: Device Error, buffersize 0`,
`Failed to load image \EFI\BOOT\grubx64.efi: Device Error`, y luego
`BdsDxe: No bootable option or device was found`). Cada intento de instalación que muestre ese
texto, o cuyo `disk.qcow2` siga sin escribirse tras `--f8-window` segundos (300 por omisión; se
rechazan valores menores de 60), se detiene de inmediato, su registro serie se conserva como
`RUN_DIR/serial-install-f8-N.log` y se reintenta hasta `--f8-retries` veces (2 por omisión). Tras
el último, `summary.txt` dice `F8: firmware could not read the installer from the DVD`,
`failure class: harness/firmware (F8), not a product failure` y `result RED`, y el código de salida
es 3 (1 para cualquier otra falla): repita la fila, no dice nada sobre la ISO. Un disco que se
escribió y luego se detiene es una falla de instalación, nunca F8. Ctrl-C (SIGINT), SIGTERM o SIGHUP
durante la instalación detienen el QEMU de ese intento, conservan `disk.qcow2` y el registro serie,
anotan `install-interrupted` en `timings.txt` y salen con 128+señal.

`--cdrom-bus scsi` conecta la ISO y el disco de respuestas a un controlador virtio-scsi (`scsi-cd`,
la ISO en el id SCSI 0 con `bootindex=0` y sin `-boot order`, el disco de respuestas en el id 1).
Es el valor predeterminado desde la ronda 7b: AHCI produjo 19 de 100 fallas F8 de firmware en UEFI,
mientras que virtio-scsi produjo 0 de 100 más 0 de 18 en la ronda 7b en BIOS, UEFI y UEFI-SB.
`--cdrom-bus ahci` conserva los puertos AHCI anteriores con `-boot order=dc`; `summary.txt` nombra
un bus que no sea el predeterminado. Con virtio-scsi, OVMF lee el DVD mediante VirtioScsiDxe en
lugar del controlador AHCI, cuyo tiempo de espera de comandos termina en F8.

Las etapas a mano contra un invitado instalado:

```sh
lab/qemu-iso-stages.sh --run-dir RUN_DIR --ssh-port N [--stages "pages funca funcb battery"] \
    [--gui-ref REF] [--battery-ref REF] [--battery "setup 00 ..."]
```

Las fuentes de prueba provienen de referencias de git, nunca de los árboles de trabajo: las baterías
de la interfaz gráfica, de este repositorio en `--gui-ref` (por omisión `HEAD`); la batería del
servidor real, de tlaniaPBX en `--battery-ref` (por omisión `debian13`). Los cambios al invitado
hechos solo para pruebas se listan en `RUN_DIR/stages.txt`.

Filas de la matriz, tal como se ejecutaron y se registraron en [results.md](results.md) (directorios
de ejecución `runs/<firmware>-<cpu>-<n>/`, `uefisb` para `uefi-sb`; dos corridas VERDES consecutivas
por fila):

| Fila | `--firmware` | `--cpu` | Nivel de CPU comprobado en el invitado | `--stages` |
|---|---|---|---|---|
| 1 | `bios` | `host` | el del host de construcción | `checks pages funca funcb battery` |
| 2 | `bios` | `Nehalem` | x86-64-v2 (`CPU row v2`) | `checks` |
| 3 | `bios` | `qemu64` | x86-64-v1 (`CPU row v1`) | `checks` |
| 4 | `uefi` | `host` | el del host de construcción | `checks pages funca funcb battery` |
| 5 | `uefi` | `Nehalem` | x86-64-v2 | `checks` |
| 6 | `uefi` | `qemu64` | x86-64-v1 | `checks` |
| 7 | `uefi-sb` | `host` | el del host de construcción; `SecureBoot enabled` | `checks pages funca funcb battery` |
| 8 | `uefi-sb` | `Nehalem` | x86-64-v2; `SecureBoot enabled` | `checks` |
| 9 | `uefi-sb` | `qemu64` | x86-64-v1; `SecureBoot enabled` | `checks` |

Las filas con CPU emulada ejecutan solo la instalación y las verificaciones del invitado; allí
`checks` cuenta una verificación más que en `host` (la verificación de la fila de CPU). La décima
fila, una máquina virtual del laboratorio Proxmox sobre hardware x86-64-v2 real, no se ha ejecutado:
el host Proxmox no está disponible y QEMU sustituye al laboratorio en la versión 0.1.0 alpha, por
lo que es una limitación conocida de la versión. Su comando, para cuando el laboratorio vuelva a
estar disponible:

```sh
lab/pve-iso-install.sh VMID --run-dir RUN_DIR --iso VOLID --answers VOLID \
    [--firmware bios|uefi|uefi-sb] [--cpu TYPE] [--memory MB] \
    [--install-timeout S] [--firstboot-timeout S]
```

Instalación atendida, una vez por versión en una fila UEFI (valores predeterminados, se preguntan el
disco, las confirmaciones de LVM y la contraseña de root, y se mide el tiempo hasta el inicio de
sesión web):

```sh
lab/qemu-iso-attended.py --run-dir DIR --iso FILE [--firmware uefi|bios] [--ssh-port N] \
    [--https-port N] [--tessdata DIR] [--max-minutes N]
lab/qemu-iso-attended.py --classify TEXTFILE         # prints the rule a screen text matches
lab/qemu-iso-attended.py --attach --run-dir DIR ...  # drive an install this script started
```

## Netinstall

```sh
bash tlania-netinstall.sh                     # asks before changing anything
bash tlania-netinstall.sh --yes --reboot
bash tlania-netinstall.sh [--yes] [--reboot] [--repo URL] [--keyring-url URL --keyring-sha256 SUM]
```

Como root sobre un Debian 13 amd64 limpio. Verifica el sistema antes de escribir nada, descarga
`tlania-archive-keyring` y lo instala solo cuando su sha256 coincide con el valor fijado, agrega la
fuente de Tlania (deb822, `Signed-By` ese llavero), instala `tlania-release`, aplica la copia de
`iso/preseed/debconf-product.cfg` y ejecuta `apt-get install tlania`. No hay forma de omitir la
verificación de firma: un repositorio de prueba se pasa con su propio paquete de llavero y su suma.
Una segunda ejecución no cambia ningún paquete ni ningún archivo bajo `/etc/apt`. El primer arranque
se ejecuta después del reinicio. Registro: `/var/log/tlania-netinstall.log` (0600).

Prueba de extremo a extremo (sin `--help`; el uso es el encabezado del script):

```sh
netinstall/tests/test-netinstall.sh --debs DIR [--target docker|qemu|ssh|lxc] \
    [--dir WORK] [--prefix NAME] [--keep] [--netinst ISO] [--snapshot S|live] [--cd-keyring F] \
    [--host ADDR] [--vmid N] [--serve-ip IP] [--port PORT]
```

Construye un árbol APT de prueba a partir de `--debs`, firmado con una llave desechable (el paquete
del llavero se reconstruye con ella, de modo que se ejercita la ruta de confianza real), ejecuta el
netinstall dos veces sobre un destino limpio (la segunda ejecución no debe cambiar nada), completa
el primer arranque y verifica la interfaz web; el destino `docker` también ejecuta tres casos de
falla (repositorio inalcanzable, sha256 del llavero incorrecto, llavero que no firmó el
repositorio).
