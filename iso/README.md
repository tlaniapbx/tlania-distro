# ISO de instalación de Tlania (Debian 13)

Notas para desarrolladores sobre la construcción de la ISO y el preseed. La guía completa del
instalador (procedimiento por versión puntual, matriz de pruebas, resultados) está en
`docs/installer/README.md`.

## Qué produce

`iso/build-iso.sh` remasteriza el netinst oficial de Debian 13 con `xorriso -boot_image any
replay`: shim, GRUB, kernel, `efi.img` y los initrd del netinst quedan idénticos byte a
byte, así que Secure Boot se conserva. Se añaden:

| Ruta en la ISO | Contenido |
|---|---|
| `/tlania/tlania-pool.tar` | repositorio firmado `Origin: Tlania`, suite `tlania-13-testing`: los binarios Tlania de `--repo`, salvo los de `iso/lists/excluded-tlania.list` |
| `/tlania/debian-pool.tar` | repositorio firmado `Origin: Tlania-ISO-Debian`, suite `trixie-tlania-iso`: el cierre congelado de Debian |
| `/tlania/tlania-archive-keyring.pgp` | clave pública de Tlania (la del paquete `tlania-archive-keyring`, huella fijada) |
| `/tlania/preseed.gz` | initrd adicional: `/preseed.cfg`, `/debconf-product.cfg` y los scripts `/tlania-di/*` |
| `/tlania/stage2.cfg` | segunda etapa de la preseed (se carga cuando el medio ya está montado) |
| `/LICENSE`, `/NOTICE`, `/SOURCES.md`, `/packages.tsv` | licencia, avisos, fuentes de cada binario, lista de paquetes |

La ISO no lleva Tlania Meet: `tlania-extras`, el paquete de transición que retira Meet de las centrales
existentes al actualizar (falla EXT-001), se publica en el repositorio APT pero queda fuera del pool
(`iso/lists/excluded-tlania.list`, aplicada en el paso `input`). Una instalación nueva tampoco lo necesita:
el metapaquete `tlania` ya no depende de él.

Se reemplazan solo `boot/grub/grub.cfg`, `isolinux/isolinux.cfg` y `md5sum.txt`. Los menús se
generan desde las plantillas de `iso/preseed/boot/` (marcador `@PRODUCT_TITLE@`) con el título
«Tlania PBX <versión>» (`0.1.0~beta1` → «Install Tlania PBX 0.1.0 beta.1»). La etiqueta de volumen
también sale de la versión de `tlania-release`: `TLANIA-<VERSIÓN>-AMD64` (`0.1.0~beta1` →
`TLANIA-0-1-0-BETA-1-AMD64`, a lo más 32 caracteres); la ISO de laboratorio usa `TLANIA-LAB-ONLY-AMD64`. Los repositorios viajan como tar porque `apt-cdrom` de d-i
recorre todo el medio y falla con árboles `dists/` firmados.

Salida en `--out`: `tlania-<versión>-amd64.iso`, `SHA256SUMS`, `SHA256SUMS.asc` (firma
separada, SHA-512), `packages.tsv`, `SOURCES.md`, `tlania-<versión>-amd64.spdx.json`,
`tlania-archive-keyring.asc` y `build.log`. Si algo falla no queda ISO ni `SHA256SUMS`.
`<versión>` es la versión del producto que lleva el paquete `tlania-release` de `--repo`, escrita
como las etiquetas de publicación (`0.1.0~alpha3` → `tlania-0.1.0-alpha.3-amd64.iso`; la
etiqueta por defecto de `--tag` es `v0.1.0-alpha.3`); lo comprueba `iso/tests/product_version_test.sh`.

## Uso

```sh
DOCKER="sudo docker" iso/build-iso.sh \
    --repo DIR|URL --out DIR --keys DIR \
    --netinst debian-13.x.y-amd64-netinst.iso \
    [--cd-keyring FILE] [--snapshot 20261121T000000Z] [--install "tlania"] \
    [--stage input|closure|pool|iso] [--work DIR] [--tag v0.1.0-alpha.3] [--no-container]
```

- `--repo`: directorio de `.deb` de Tlania (se omiten los `*-dbgsym_*`), árbol publicado por
  aptly (`dists/tlania-13-testing`) o su URL. Debe incluir `tlania-archive-keyring`.
- `--keys`: `tlania-signing-subkey-secret.asc` y `passphrase.txt`. Solo se leen en el host, en un
  `GNUPGHOME` temporal que se destruye (`shred`) al salir; nunca entran a un contenedor ni a la
  línea de órdenes.
- `--netinst`: junto a la ISO deben estar `SHA512SUMS` y `SHA512SUMS.sign`. Primero se verifica
  la firma con la clave de CD de Debian fijada por huella
  (`DF9B 9C49 EAA9 2984 3258 9D76 DA87 E80D 6294 BE9B`, confirmada en
  https://www.debian.org/CD/verify); solo después se lee el sha512 de ese archivo firmado.
- `--cd-keyring`: llavero con esa clave. Sin él se toma del paquete `debian-keyring`, descargado
  con apt (verificado por la firma del archivo de Debian).
- `--snapshot`: marca de tiempo de snapshot.debian.org para congelar el cierre. Sin ella se
  usa deb.debian.org y las fechas de sus `Release` quedan en la cabecera de `packages.tsv`.
- `--install`: lo que el cierre debe poder instalar sin red; por omisión `tlania`. Mientras
  falten componentes se pasa la lista de paquetes que existen.
- Las etapas que usan herramientas de Debian corren en `tlania/deb-build:13` con el uid del
  usuario y las rutas montadas en el mismo lugar; la firma corre en el host. Con
  `--no-container` todo corre donde se invoca (pruebas y CI dentro de esa imagen).

Etapas: `input` (netinst y claves) → `closure` (apt resuelve required + important + standard,
tasksel `ssh-server`, `iso/packages/installer-extras.list`, `installer-alternatives.list`,
`--install` y los nombres de `iso/packages/dahdi.list` y `iso/packages/voice.list` (lo que la
instalación agrega para DAHDI y para los mensajes de voz sintetizada con Piper), con recomendados como d-i; cada `.deb` se compara con el sha256 del índice
firmado; cualquier origen distinto de `debian`, `debian-security` o `tlania` detiene la
construcción) → `pool` (dos publicaciones aptly, firma SHA-512 de `InRelease` y `Release.gpg`) →
`iso` (remaster y `iso/tests/iso_layout_test.sh` como compuerta). `--work` (por omisión
`<out>/.work`) se conserva entre corridas como caché de descargas.

`packages.tsv`: una fila por `.deb` del disco, separadas por tabulador: nombre, versión, origen
(`debian`, `debian-security`, `tlania`), sha256, paquete fuente, versión fuente. Lo leen
`iso/sbom.sh` e `iso/sources-list.sh`.

## Instalación desde la ISO

Archivos: `iso/preseed/` (preseed, segunda etapa, respuestas de paquetes, menús de arranque,
`early.sh`, generador de apt-setup) e `iso/late/` (`late_command`).

- El camino por omisión es **atendido**: idioma, teclado y zona horaria aparecen con es_MX /
  latam / America/Mexico_City preseleccionados (`seen false`); se preguntan el nombre de equipo,
  las contraseñas, el disco y todas las confirmaciones de particionado. La preseed nunca contiene
  esas respuestas (`iso/tests/preseed_test.sh` lo comprueba).
- Sin red: apt-setup copia los dos repositorios del medio a `/var/lib/tlania/pool`
  (generador `55tlania-pool`) y los añade como `apt-setup/local0` y `local1` con `Signed-By`;
  tasksel instala `standard` y `ssh-server` y pkgsel instala `tlania` desde ahí. El sistema
  instalado conserva esa fuente local; la entrada `cdrom` queda comentada.
- `late_command` (`iso/late/late-di.sh`): comprueba la fuente local, instala el agente de
  virtualización o el microcódigo que correspondan (lo que haría `08hw-detect`, retirado por el
  bug #1110957), habilita `tlania-firstboot.service` y `amportal-reload.service`, y deja
  `/root/tlania-install.log` (0600, sin secretos). Cualquier fallo detiene la instalación con
  «Failed to run preseeded command». También enmascara `systemd-ssh-generator` (sshd por
  AF_VSOCK, que Tlania no usa y que en una VM sin vsock imprime errores en la consola).
- Paso de finish-install `94tlania-quiesce` (`iso/preseed/`, instalado por `early.sh`): antes de
  que d-i desmonte `/target`, detiene los procesos que siguen en el sistema instalado, anota cuáles
  en `/root/tlania-install.log` y ejecuta `sync`. Sin él, un proceso con archivos abiertos deja la
  raíz sucia y el primer arranque se detiene en «recovering journal».

### Medio de respuestas (instalación desatendida)

Un volumen ISO 9660 o FAT con etiqueta `TLANIAANS` que contenga `tlania-answers.cfg` convierte
la instalación en desatendida: `early.sh` lo busca al arrancar y otra vez cuando el medio de
instalación ya está montado, y carga el archivo con `debconf-set-selections`. Archivos
opcionales: `firstboot.answers` (se copia a `/etc/tlania-firstboot.answers`, root 0600) y
`late.sh` (se ejecuta dentro del sistema instalado al final). Sin `tlania-answers.cfg` en el
volumen no cambia nada y la instalación sigue atendida.

**Riesgo:** cualquier máquina que arranque esta ISO con un volumen `TLANIAANS` conectado se
borra e instala sin preguntar. Úselo solo en laboratorio o con el equipo destino aislado.

## Pruebas

```sh
sudo docker run --rm -v "$PWD:/w:ro" -w /w tlania/deb-build:13 bash iso/tests/<prueba>.sh
```

| Prueba | Qué comprueba |
|---|---|
| `build_inputs_test.sh` | firma de `SHA512SUMS` antes que la suma; manipulación, otra clave, nombre ausente y sha512 erróneo fallan antes de descargar paquetes |
| `closure_test.sh` | cierre con apt sin privilegios; paquete faltante, tercer origen y sha256 distinto detienen la construcción nombrando el paquete |
| `iso_layout_test.sh ISO NETINST` | cadena de arranque idéntica, solo menús y `md5sum.txt` cambiados, títulos y preseed en los menús, etiqueta, `md5sum -c`, firmas de ambos repositorios, nada secreto en el disco (falla con el netinst sin modificar) |
| `preseed_test.sh` | claves requeridas y prohibidas, `debconf-set-selections --checkonly`, comportamiento de `early.sh` con y sin medio de respuestas |
| `excluded_test.sh` | `tlania-extras` sigue en `repo/components.list` (el repositorio APT lo publica) pero no entra a la ISO: `drop_excluded` lo borra en el paso `input` y ningún script del instalador lo pide |
| `lists_test.sh` | nombres de `iso/packages/*.list` existentes en trixie (requiere red), ningún nombre anterior al cambio de marca |

Prueba local en QEMU: `iso/deb13/qemu-install-test.sh` con `SPIKE=<scratch>`,
`ANSWERS=<answers.iso>` e `INSTALL_MARKER`/`END_MARKER`/`OK_MARKER` (ver su cabecera). La matriz
automatizada es `lab/qemu-iso-install.sh` (ver `docs/installer/README.md`).

`iso/deb13/` es el registro de un estudio previo de la ISO y no se usa para construir.
