# Guía para desarrolladores de Tlania

Cómo está hecha Tlania, dónde vive cada pieza y cómo se construye y se prueba, desde un solo
paquete hasta la ISO completa. Las reglas para contribuir (ramas, commits, idioma, licencia) están
en [CONTRIBUTING.md](../CONTRIBUTING.md); las vulnerabilidades se reportan como dice
[SECURITY.md](../SECURITY.md).

## Ruta rápida: cambiar un componente

1. Clone el repositorio del componente y, junto a él (en el mismo directorio padre), los
   repositorios hermanos que su CI necesita: `tlania-config_helpers` y `tlania-framework` casi
   siempre, y los que liste `.github/ci/siblings`.
2. Escriba primero la prueba que falla en `tests/` y después el cambio.
3. Corra la CI completa del repositorio en un contenedor Debian 13, desde el directorio padre:

   ```sh
   docker run --rm --privileged -v "$PWD:/w" -w /w/<repositorio> debian:13 \
       bash .github/ci/deb13.sh
   ```

4. Revise `<repositorio>/ci-out/`: los `.deb`, el informe de lintian y la salida de las pruebas
   que fallaron. Todo en verde: abra el pull request.

## Arquitectura

Tlania es Debian 13 "trixie" amd64 sin modificar más los paquetes `tlania-*`, que llegan de un
repositorio APT firmado propio (en la ISO, de un pool firmado dentro del medio).

| Capa | Qué es | Repositorio |
|---|---|---|
| Sistema base | Debian 13 amd64; NetworkManager, nftables, fail2ban, AppArmor como lo distribuye Debian | (paquetes de Debian) |
| Telefonía | Asterisk 24 LTS con pjproject incluido, solo PJSIP, compilado sin instrucciones de un modelo de CPU | `tlania-asterisk` |
| Voces | Mensajes en español de México con la voz de Tania | `tlania-sounds-es-mx` |
| Pila web | Apache como `www-data` + pool de php-fpm `tlania` (PHP 8.4) como `asterisk` por `/run/php/tlania-fpm.sock` | `tlania-framework` |
| Datos | MariaDB 11.8 (configuración de la PBX, CDR) y bases SQLite en `/var/www/db/` (menús, permisos, ajustes de la interfaz) | varios |
| Interfaz web | `tlania-framework`: acceso, menús, permisos, temas, capa `paloDB` sobre PDO. `tlaniaPBX`: administrador de la PBX con PEAR DB + mysqli, que genera el dialplan en PHP | `tlania-framework`, `tlaniaPBX` |
| Módulos | Cada módulo es un `.deb` que se registra en la interfaz web por un activador de `tlania-framework` (`tlania-module-sync`) | `tlania-pbx`, `tlania-system`, `tlania-security` y los demás |
| Capa de plataforma | Rutas, nombres de servicios y comandos del sistema en un archivo de datos (`platform.d/debian13.conf`) que leen todos los componentes | `tlania-config_helpers` |
| Primer arranque | Contraseñas, idioma, firewall e instalación de la PBX (`install_amp`) en el primer inicio | `tlania-firstboot` |
| Producto | Versión del producto, anillo de claves, `tlania.sources`, metapaquete `tlania`, marca | `tlania-release` |
| Distribución | ISO, netinstall, repositorio APT, migración desde Issabel, manual, entorno Docker, laboratorio | `tlania-distro` |

Ayudantes privilegiados: los comandos que necesitan root viven en
`setup/usr/share/tlania/privileged/` de cada módulo y se llaman por sudo; trate su entrada como no
confiable.

## Mapa de repositorios y paquetes

| Repositorio | Paquetes binarios |
|---|---|
| `tlania-asterisk` | `tlania-asterisk`, `tlania-asterisk-dev`, `tlania-asterisk-odbc`, `tlania-asterisk-dahdi`, `tlania-asterisk-sounds-core-en`, `tlania-asterisk-moh` |
| `tlania-sounds-es-mx` | `tlania-asterisk-sounds-core-es`, `tlania-asterisk-sounds-extra-es` |
| `tlania-config_helpers` | `tlania-config-helpers` |
| `tlania-framework` | `tlania-framework`, `tlania-framework-themes-extra` |
| `tlaniaPBX` | `tlaniapbx` |
| `tlania-firstboot` | `tlania-firstboot` |
| `tlania-release` | `tlania-release`, `tlania-archive-keyring`, `tlania`, `tlania-branding` |
| `tlania-pbx`, `tlania-system`, `tlania-security`, `tlania-reports`, `tlania-agenda`, `tlania-my_extension`, `tlania-control-panel`, `tlania-email_admin`, `tlania-endpointconfig2`, `tlania-extras`, `tlania-geoip`, `tlania-packetbl`, `tlania-portknock`, `tlania-prosody-auth`, `tlania-storage` | un paquete cada uno, con el nombre del repositorio en minúsculas y `-` en lugar de `_` (`tlania-my-extension`, `tlania-email-admin`) |
| `tlania-distro` | ninguno: scripts de construcción, pruebas de integración y documentación |

`tlania-asterisk` y `tlania-sounds-es-mx` son paquetes `3.0 (quilt)`: su
`.github/ci/prebuild` descarga las fuentes originales y las comprueba con las sumas de
`sources/*.sha256`. Los demás son paquetes nativos.

## Construir y probar un repositorio

La CI de cada repositorio es `.github/workflows/deb13.yml`, que corre `.github/ci/deb13.sh` (el
mismo archivo en todos los repositorios) en un contenedor `debian:13`:

1. construye el paquete fuente y los `.deb` con `dpkg-buildpackage` (dependencias de construcción
   de `debian/control`);
2. pasa lintian: los errores fallan, los avisos se informan;
3. instala los paquetes construidos;
4. corre las pruebas de `tests/` como usuario sin privilegios: `*_test.php`, `*_test.sh`,
   `check-*.sh`, `check_*.sh`, `test_*.py`, `*_test.lua`.

Cada repositorio ajusta la CI con archivos opcionales de `.github/ci/`:

| Archivo | Para qué |
|---|---|
| `deps` | paquetes extra que necesitan las pruebas |
| `skip` | pruebas que no corren en la CI, con el motivo (necesitan una PBX real o systemd como PID 1) |
| `siblings` | repositorios hermanos que se construyen e instalan antes |
| `prebuild` | prepara el árbol de un paquete quilt |
| `noinstall` | paquetes que se construyen pero no se instalan en la CI |
| `standins` | paquetes vacíos que sustituyen a los que esta CI no construye (por ejemplo `tlania-asterisk`) |
| `asroot` | pruebas que corren como root |
| `timeouts` | límite de tiempo por prueba (600 s por omisión) |

El mismo workflow corre gitleaks sobre toda la historia. Los artefactos de la CI (`.deb`, paquete
fuente y `SHA256SUMS`) son la entrada de la publicación.

Pruebas que la CI no corre:

| Prueba | Dónde corre |
|---|---|
| `tests/deb_lifecycle_test.sh` (instalar, arrancar, actualizar, purgar) | contenedor `tlania/base:deb13` con systemd como PID 1 |
| piuparts (instalación limpia, purga, actualización desde la versión anterior) | `tlania/deb-build:13`; ver la [guía de empaquetado, §8](debian/packaging-guide.md#8-política-de-lintian-y-piuparts) |
| Baterías de la interfaz web y del servidor real | `docker/tests/gui_*.sh` y `tlaniaPBX/tests/real-server/` contra una instalación completa |
| Migración desde Issabel | `tests/migration/` de este repositorio ([README](../tests/migration/README.md)) |

La compuerta de nombres (`tests/no_issabel_test.sh` de cada repositorio, reglas en
`rename/keep.txt`) falla si aparece un nombre del proyecto original fuera de los créditos y las
licencias.

## Construir toda la distribución

Hoy son seis pasos; cada uno tiene su script.

| Paso | Cómo | Resultado |
|---|---|---|
| 1. Imágenes de construcción | `docker build -t tlania/deb-build:13 docker/deb-build`; `docker build --target clean -t tlania/base:deb13-clean docker/base-deb13` | herramientas de empaquetado (debhelper, lintian, piuparts, aptly, xorriso) y base de pruebas |
| 2. Asterisk | `.github/ci/deb13.sh` en `tlania-asterisk` (la compilación más larga) | `.deb` de `tlania-asterisk` |
| 3. El resto de los paquetes | `make -C docker debs DOCKER="sudo docker" ASTERISK_DEBS=<dir>` (`docker/deb/build-debs.sh`: cada repositorio hermano desde su `HEAD` confirmado) | `docker/deb/repo/` con su índice `Packages` |
| 4. Prueba en contenedor | `make -C docker deb`, `make up` con `PBX_IMAGE=tlania/pbx:deb13` y `make smoke` ([detalle](../docker/README.md#pila-de-pruebas-sobre-los-deb-t155-tlaniapbxdeb13)) | la central completa instalada con un solo `apt-get install` |
| 5. ISO | `iso/build-iso.sh --repo <dir> --out <dir> --keys <dir> --netinst <netinst de Debian 13>` ([detalle](../iso/README.md)) | ISO, `SHA256SUMS` firmado, `packages.tsv`, `SOURCES.md`, SBOM |
| 6. Instalación de prueba | `lab/iso-answers.sh` y `lab/qemu-iso-install.sh --iso <iso> --firmware bios\|uefi\|uefi-sb --stages "checks pages funca funcb battery"` ([detalle](../lab/README.md)) | instalación desatendida en QEMU con sus baterías |

La ISO se firma con la subclave del proyecto (`--keys`), que solo tienen los mantenedores.

## Publicar una versión

| Tema | Documento |
|---|---|
| Repositorio APT: suites, firma, estructura y flujo `release.yml` (`repo/collect.sh`, `repo/publish.sh`) | [release/repository.md](release/repository.md) |
| Canal de actualizaciones y comportamiento de `apt` en un sistema instalado | [release/updates.md](release/updates.md) |
| Clave de firma y su rotación | [release/key-rotation.md](release/key-rotation.md) |
| Notas de la versión | [release/notes-0.1.0-alpha.md](release/notes-0.1.0-alpha.md) |

Versiones: el producto usa [Versionado Semántico](https://semver.org/lang/es/) con etapas
(`0.1.0-alpha.3`, etiqueta git `v0.1.0-alpha.3`); en los paquetes la etapa lleva la tilde de Debian
(`0.1.0~alpha3`) para que la versión estable se instale como actualización. Cada paquete
`tlania-*` lleva su propia numeración en `debian/changelog`.

## Empaquetado

La [guía de empaquetado](debian/packaging-guide.md) es la referencia para tocar `debian/`:
nombres de dependencias de Debian 13 (§4), plantillas de `control`, `rules`, scripts del
mantenedor y `copyright` (§5), el activador de los módulos (§6), el contrato de la CI y de las
pruebas (§7) y la política de lintian y piuparts (§8).

## Otros documentos

| Documento | Qué tiene |
|---|---|
| [manual/](manual/README.md) | Manual del usuario (en español) |
| [installer/README.md](installer/README.md) | Instalador: preseed, matriz de pruebas, resultados |
| [migration/](migration/known-limits.md) | Migración desde Issabel: manifiesto, mapa de rutas, límites |
| [../docker/README.md](../docker/README.md) | Entorno Docker de pruebas |
| [../lab/README.md](../lab/README.md) | Laboratorio de pruebas y QEMU local |
