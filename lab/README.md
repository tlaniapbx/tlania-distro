# lab/ — Laboratorio Proxmox de Tlania y scripts de QEMU local

Herramientas de desarrollo que controlan el laboratorio de pruebas Proxmox (`<lab-host>`,
reglas en `docs/proxmox-lab.md` y `~/github/proxmox/CLAUDE.md`) y los invitados
QEMU locales que se usan como segundo entorno. Lea esos archivos de reglas antes de usar nada de
este directorio. Todos los scripts están en inglés, usan `bash -euo pipefail` y comparten `lib.sh`.

## Reglas estrictas (de los documentos del laboratorio, aplicadas por los scripts)

- Solo VMIDs de prueba `200–249`; no tocar nunca las VMs `100–199` ni los CTs `9000–9001`.
- Intocables: la PBX de producción `<production-pbx>`, el gateway `<gateway>` y la VM de
  referencia retirada.
- Los invitados creados por estos scripts llevan la etiqueta `tlania-test`; las acciones de ciclo
  de vida sobre un invitado existente necesitan `--force-owned`, así que nunca se modifica nada
  que no lleve esta etiqueta.
- Los datos de acceso (token de la API, claves SSH, direcciones de los invitados) viven en
  `<home>/`, fuera de todos los repositorios; los secretos nunca llegan a argv, a los logs
  ni a un commit.
- Los scripts leen ese directorio de `TLANIA_LAB` (sin valor por defecto: sin `TLANIA_LAB` ni
  `TLANIA_PVE_ENV` fallan con un mensaje) y los almacenamientos de Proxmox de
  `PVE_TEST_STORAGE_DISK` y `PVE_TEST_STORAGE_ISO` del archivo `pve.env`.
- Nunca llamadas a la PSTN sin el número y el visto bueno del usuario.

## Scripts

| Script | Propósito |
|---|---|
| `lib.sh` | helpers compartidos de la API (se cargan con `source`, nunca se ejecutan) |
| `build-preseed-iso.sh` | ISO netinst desatendida de Debian 13 (preseed + clave del laboratorio) |
| `pve-create-vm.sh` | instala una VM Debian 13 desde la ISO preseed, snapshot `clean` |
| `pve-create-ct.sh` | crea un LXC Debian 13 desde la plantilla de Proxmox |
| `pve-guest.sh` | ciclo de vida de un invitado existente: `status`, `start`, `stop`, `snapshot`, `rollback`, `exec` (VMs), `destroy` |
| `bootstrap-builder.sh` | convierte la VM constructora limpia (220) en la máquina de construcción de paquetes Debian |
| `qemu-deb13.sh` | invitados Debian 13 locales sin interfaz gráfica que prueban la afirmación x86-64-v1/v2 |
| `iso-answers.sh` | directorio de ejecución y medio de respuestas `TLANIAANS` para una instalación de prueba de la ISO (T17.5) |
| `pve-iso-install.sh` | instalación desatendida de la ISO en una VM nueva del laboratorio Proxmox, primer arranque y `iso/lib/guest-checks.sh` |
| `pve-battery.sh` | una pasada de las baterías desde el snapshot `installed` de una VM del laboratorio (T19.2): rollback, arranque, túnel SSH y `qemu-iso-stages.sh` en `DIR/pass-N/`, VM detenida al final |
| `pve-deferred-checks.sh` | verificaciones diferidas de la Fase 3 en un invitado instalado (T19.2d): páginas de módulos, Noticias sin conexión, sipsettings, mapa GeoIP sin conexión y SOAP; resumen PASS/FAIL en `DIR/deferred-N/summary` |
| `pve-apt-upgrade.sh` | `apt upgrade` de un paquete reconstruido desde una suite de staging o un repositorio local, sin escribir en `/etc/apt` (T19.3); `DIR/upgrade-<VMID>-<snapshot>.txt` |
| `make-upgrade-repo.sh` | reconstruye un paquete de la rc con una versión mayor (`+rc1.upgN`) en un repositorio local firmado con una clave desechable; imprime los argumentos `--local-repo/--keyring/--package/--version` de `pve-apt-upgrade.sh` |
| `pve-egress.sh` | consultas DNS de un invitado instalado durante la batería (T19.3, la comprobación de T3.13): captura en el invitado, consultas de control, comparación con `egress-allow-t19.3.txt`, `DIR/egress.txt` con VMID, snapshot y PASS/FAIL |
| `qemu-iso-install.sh` | lo mismo en QEMU/KVM local (BIOS, UEFI o UEFI con Secure Boot y las claves de Microsoft; el firmware UEFI es siempre el OVMF de Debian que `iso/fetch-ovmf.sh` deja en `OVMF_SB_DIR` (`OVMF_DIR` para otro directorio; `OVMF_CODE` y `OVMF_VARS` eligen otros archivos, p. ej. el OVMF de Arch, que se cuelga con `--cpu qemu64`); sin red durante la instalación, red restringida al anfitrión en el primer arranque) cuando el laboratorio no está disponible; `--stages "checks pages funca funcb battery"` reinicia el invitado con salida a la red y ejecuta las baterías |
| `qemu-iso-stages.sh` | baterías GUI (`docker/tests/gui_*.sh` por `docker-over-ssh`) y batería real-server de tlaniaPBX contra un invitado instalado desde la ISO; fuentes tomadas de referencias de git; lista en `stages.txt` los cambios hechos en el invitado solo para las pruebas |
| `guest-online-sources.sh` | se ejecuta en el invitado antes de las baterías: desactiva solo las fuentes de APT cuyas URIs apuntan a Tlania (repositorio en línea sin publicar; nunca el pool del medio ni las fuentes de Debian) y agrega un mirror de Debian solo si el invitado no tiene ninguno habilitado |
| `qemu-iso-attended.py` | instalación atendida por consola en QEMU local: lee la pantalla (QMP screendump + tesseract spa) y responde con las teclas; comprueba que se piden las preguntas obligatorias y ninguna de las preconfiguradas (`apt-setup/no_mirror` entre ellas) y mide el tiempo hasta el inicio de sesión web |

## Instalación de la ISO en el laboratorio (T17.5c, `pve-iso-install.sh`)

Necesita `TLANIA_LAB` (o `TLANIA_PVE_ENV`) con `PVE_TEST_STORAGE_DISK` y `PVE_TEST_STORAGE_ISO`
en `pve.env`, un directorio de ejecución hecho con `iso-answers.sh` y la ISO y el medio de
respuestas ya subidos al almacenamiento de ISOs (`--iso` y `--answers` son VOLIDs). Además de
`--firmware bios|uefi|uefi-sb`, `--cpu`, `--memory` y los tiempos límite:

- `--stages "pages funca funcb battery"`: después de los checks en verde ejecuta esas baterías
  con `qemu-iso-stages.sh` a través de un túnel SSH en `127.0.0.1` (puerto 28000+VMID).
- `--snapshot NOMBRE`: apaga el invitado y toma el snapshot `NOMBRE` con la VM apagada; se omite
  (y el invitado queda encendido para inspeccionarlo) si los checks o una batería fallan. Sin
  `--snapshot` la VM queda encendida; `lab/pve-guest.sh VMID --force-owned destroy` la borra.
- `--offline-apt "PKG ..."`: comprueba la instalación sin red (T19.3). Después del primer arranque
  y todavía con el enlace caído, a través del agente del invitado: `iso/lib/guest-checks.sh` (el
  script y la contraseña de admin entran por stdin, nunca en una línea de órdenes) en
  `DIR/checks-offline.txt`, la prueba de que no hay ruta por defecto y `apt-get install -y PKG`
  de cada paquete desde los pools del disco, cada uno en `DIR/offline-apt-PKG.txt`. El resumen va
  en `DIR/offline.txt` y se repite en `summary.txt`; si sale en rojo, el resultado es RED y se
  omiten `--stages` y `--snapshot`.

Una fila del rc (UEFI, CPU x86-64-v2, batería de páginas y snapshot `installed`):

    lab/iso-answers.sh run-206
    lab/pve-iso-install.sh 206 --run-dir run-206 --iso VOLID --answers VOLID \
        --firmware uefi --cpu Nehalem --stages pages --snapshot installed

La fila sin red de T19.3 (paquetes instalados desde el disco con el enlace caído):

    lab/iso-answers.sh run-203
    lab/pve-iso-install.sh 203 --run-dir run-203 --iso VOLID --answers VOLID \
        --firmware uefi --cpu host --offline-apt "zerofree tlania-asterisk-dev" \
        --snapshot installed

## Pasadas desde el snapshot `installed` (T19.2, `pve-battery.sh`)

T19.2 pide cada línea de resumen con FAIL=0 dos veces seguidas desde el snapshot `installed`.
Cada llamada es una pasada sobre una VM (200-249, con la etiqueta del laboratorio) instalada con
`pve-iso-install.sh ... --snapshot installed`, con el mismo directorio de ejecución:

    lab/pve-battery.sh 206 --run-dir run-206 --pass 1
    lab/pve-battery.sh 206 --run-dir run-206 --pass 2

- Rollback a `installed`, arranque, espera del agente y dirección IPv4 por `lib/pve.sh` (la
  dirección no se imprime); túnel SSH `127.0.0.1:(28000+VMID)` → puerto 22 del invitado, como
  `pve-iso-install.sh --stages`; `qemu-iso-stages.sh` con `PSTN=0`; túnel cerrado (también por
  la trampa de salida) y VM detenida con `pve_ssh "qm stop VMID"`.
- `qemu-iso-stages.sh` añade líneas a `stages.txt`, así que cada pasada usa `DIR/pass-N/` (0700,
  no debe existir; sin `--pass`, el primer N libre) con una copia de las claves, contraseñas,
  `known_hosts` y `media/` del directorio de ejecución.
- `--stages` es la lista de etapas de `vm.sh` (por omisión `setup 00 01 02 03 04 05 06 11 10 09`);
  `--suites` las baterías de `qemu-iso-stages.sh` (por omisión `battery`; p. ej.
  `"pages funca funcb battery"`).
- Tras el SSH espera a que `asterisk -rx 'core show version'` responda (`LAB_ASTERISK_TIMEOUT`,
  300 s por omisión; si no, la pasada es RED) antes de lanzar las baterías.
- `DIR/pass-N/summary`: las líneas `NOMBRE: PASS|FAIL` de la pasada y `result GREEN|RED`; sale con
  1 si es RED (una batería en rojo o un paso del laboratorio fallido).

Las pruebas de la rc se ejecutan con `--tests-ref <etiqueta de la rc>` (en `pve-battery.sh`,
`pve-iso-install.sh --stages`, `pve-egress.sh`, `pve-apt-upgrade.sh` y `pve-deferred-checks.sh`): las
suites salen de ese commit y la primera línea de `stages.txt` (o del resumen) lo registra;
`tools/release/rc-evidence.sh` lo comprueba cuando `expected.env` define `TESTS_REF`.

## Salida a Internet durante la batería (T19.3, `pve-egress.sh`)

T19.3 pide "0 consultas DNS a issabel.*/terceros durante la batería", una consulta de control que
demuestre que la captura funciona y un archivo de resultados que nombre su VMID y su snapshot:

    lab/pve-egress.sh 204 --run-dir run-204 --suites "pages funca funcb battery"

- Mismo arranque que `pve-battery.sh` (rollback a `installed`, agente, SSH con la clave de la
  ejecución) y la misma copia de entradas, en `DIR/egress/` (0700; ni `egress/` ni `egress.txt`
  deben existir).
- La captura corre en el invitado, nunca en el puente del host: no ve el tráfico de otras VM ni
  necesita credenciales nuevas. Es un programa python3 (AF_PACKET, como root; `--print-sniffer` lo
  muestra) que escribe una línea por consulta DNS saliente (UDP/TCP 53, IPv4/IPv6) en el formato
  de `tcpdump -n`, porque la imagen instalada no trae tcpdump.
- Antes de la batería, la consulta de control `start.tlania-egress-control.invalid`; después,
  `end.tlania-egress-control.invalid`. Si falta alguna, la captura no está demostrada: FAIL.
- Los nombres salen con `fz_dns_names` y se comparan con `fz_egress_check`
  (`lib/from-zero-stages.sh`) contra `egress-allow-t19.3.txt` (espejos de Debian, el pool NTP de
  Debian y el repositorio de Tlania; `--allow` cambia la lista). El nombre propio del invitado es
  `own-host`; las consultas inversas de direcciones privadas, de bucle local o de enlace local solo
  se cuentan (`local-reverse N`), porque llevan direcciones del laboratorio.
- `DIR/egress.txt`: `vmid N`, `snapshot installed`, las líneas de la batería, `battery
  GREEN|RED`, las consultas de control (`seen|missing`), `name NOMBRE allowed|own-host|OUTSIDE`,
  `outside N` y `result PASS|FAIL` (el resultado de salida; una batería en rojo no lo cambia, pero
  el script sale con 1). La captura y los nombres quedan en `DIR/egress/dns-capture.txt` y
  `dns-names.txt`.

## La VM constructora (T13.2, `bootstrap-builder.sh`)

La VM 220 `tl13-builder220` es la máquina en la que debe poder ejecutarse desde cero toda la
construcción de Tlania (S15): Debian 13 mínimo instalado con `pve-create-vm.sh`, snapshot
`clean` = estado original, sin cadena de herramientas.

    lab/pve-guest.sh 220 --force-owned rollback clean
    lab/pve-guest.sh 220 --force-owned start
    lab/bootstrap-builder.sh 220 --force-owned

El bootstrap instala la cadena de herramientas de empaquetado (el conjunto de paquetes de
`docker/deb-build` más los `Build-Depends` de Asterisk de `docs/debian/research-2026-11-21.md`)
con apt, solo desde los mirrors de Debian: no se copia nada desde la máquina de desarrollo. Es
idempotente; volver a ejecutarlo no instala nada nuevo. Después de cualquier experimento de
construcción, restaurar el estado original con `rollback clean` + `start`.

El acceso git a los repositorios privados de `tlaniapbx` se prueba (y después se usa) sin
guardar ninguna credencial: el token llega por stdin, lo usa una sola vez un helper de
credenciales de git transitorio en el invitado y nunca se escribe en el disco del invitado ni en
su gitconfig:

    printf '%s\n' "$GITHUB_API_KEY" | lab/bootstrap-builder.sh 220 --force-owned git-check

## Invitados QEMU locales (T13.2, `qemu-deb13.sh`)

La afirmación de hardware de D22 (la ISO se instala y el sistema funciona en CPUs x86-64-v1 y
x86-64-v2) se prueba en local con la imagen oficial genericcloud de Debian 13: `v1` =
`-cpu qemu64`, `v2` = `-cpu Nehalem`. Todo se guarda en `<home>/d13/qemu-spike/` (nunca
dentro de un repositorio). El script usa `-accel tcg` por defecto: con KVM el modelo de CPU solo
enmascara CPUID y el host sigue ejecutando instrucciones v2 (control medido en
`docs/debian/spikes/S-AST.md`); `TLANIA_QEMU_ACCEL=kvm` arranca más rápido, pero no prueba el nivel
de CPU.

    lab/qemu-deb13.sh download        # image + SHA512SUMS (checksum over HTTPS; no detached
                                       #   signature exists for genericcloud), seed ISOs
    lab/qemu-deb13.sh run v2          # fresh overlay guest, headless, 768 MB, ssh 127.0.0.1:22023
    lab/qemu-deb13.sh cpu v2          # CPU model + v1/v2 flags of the running guest
    lab/qemu-deb13.sh hello v1 ../docker/deb-build/out/tlania-hello_5.0.0.1_all.deb
    lab/qemu-deb13.sh stop v2

Los invitados son desechables (el overlay se borra con `stop`), usan un usuario de cloud-init
desechable `spike` con la clave SSH del laboratorio (sin ninguna contraseña) y solo son accesibles
por red en modo usuario sobre `127.0.0.1`, nunca en puente con la red del laboratorio. Los recursos
son modestos (1 vCPU, 768 MB) porque otros trabajos de construcción e instalación comparten este
host; solo se envían señales a los procesos qemu que haya arrancado este script (con sus propios
pidfiles).
