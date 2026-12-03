# Oferta escrita de código fuente de la ISO y plan para cerrar las brechas de código fuente (BORRADOR para revisión legal)

Estado: BORRADOR preparado el 2026-11-28. No está en vigor, no ha sido revisado por un asesor legal y no es asesoría legal. Propone un texto y un plan de ingeniería para cerrar las brechas 1 a 8 de `ISO-LICENSE-COMPLIANCE.md` (sección 7) y los riesgos de `LEGAL-RISKS.md` sobre la oferta de código fuente y el firmware no libre. Para este borrador no se modificó ni se construyó ningún script de construcción, prueba ni ISO; la sección 6 lista los cambios necesarios, con archivo y función, para que el titular pueda autorizarlos.

Los hechos que siguen provienen de archivos abiertos el 2026-11-28 en `~/github/Tlania/tlania-distro/` (las rutas son relativas a ese directorio). Todo lo que no se pueda derivar de los repositorios es `NOASSERTION` o "por proporcionar por el titular".

## 1. Lo que existe hoy

| Elemento | Evidencia |
|---|---|
| Oferta escrita (en español) solo en el repositorio | `LEGAL.md` (sección «Oferta de código fuente»; el texto de la oferta está en esa sección): vigente "at least three years" desde la última distribución, "at a cost not exceeding the cost of physically performing the distribution", solicitud mediante el gestor de incidencias de `https://github.com/tlaniapbx/tlania-distro` y una referencia a los lugares listados en `SOURCES.md` |
| Archivos en el nivel superior de la ISO | `iso/build-iso.sh` (función `do_iso()`, arreglo `top`): `/tlania /LICENSE /NOTICE /SOURCES.md /packages.tsv /netinst-packages.tsv` (más `/LAB-ONLY.txt` en las construcciones de laboratorio); las copias están en la misma función |
| Generador de `SOURCES.md` | `iso/sources-list.sh` (comentario de cabecera `:9-15`: la oferta escrita "is not part of this file"); las filas de Debian enlazan a sources.debian.org y snapshot.debian.org (`:50-60`); texto solo en español |
| Nota del snapshot del archivo en `SOURCES.md` | `sources_archive_note()` en `iso/lib/iso-build.sh:143-159` |
| Columnas de `packages.tsv` | nombre, versión, origen (`debian`, `debian-security`, `tlania`), sha256 del `.deb`, paquete fuente, versión del paquete fuente (`iso/sbom.sh:6-8`; las produce `deb_row()` en `iso/lib/iso-build.sh:335-345`, que lee el campo `Source:` de cada `.deb`) |
| Columnas de `netinst-packages.tsv` | solo nombre, versión, arquitectura (`packages_rows()` `iso/lib/iso-build.sh:521-537`, `netinst_list()` `:547-563`) |
| Fuentes de Debian de la construcción | trixie y trixie-security, componentes `main non-free-firmware`, desde snapshot.debian.org en la marca de tiempo de la construcción (`debian_sources()` `iso/lib/iso-build.sh:132-141`, `debian_uri()` `:122-125`) |
| Licencias del SBOM | `licenseConcluded`, `licenseDeclared` y `copyrightText` todos en NOASSERTION (`iso/sbom.sh:74-76`) |
| Non-free-firmware en la ISO | la netinst trae `/firmware`; el microcódigo se lista de forma explícita en `iso/packages/installer-extras.list:38-39`, con su justificación en `:9-10` |
| Pruebas que fijan la estructura | `iso/tests/iso_layout_test.sh:58-61` (lista de archivos agregados), `iso/tests/sbom_test.sh`, `iso/tests/closure_test.sh` |

## 2. Texto borrador de la oferta escrita (en inglés, para acompañar al texto existente en español)

Los elementos entre corchetes son decisiones del titular o del asesor legal. El asesor legal debe confirmar que esta redacción satisface la sección 3 de la GPLv2 y la sección 6 de la GPLv3 para la forma en que se distribuye la ISO (descarga, medio físico, comercial o no), y si una sola oferta puede cubrir ambas. El texto propuesto de la oferta se conserva en inglés, tal como se publicaría junto con el texto en español.

> **Written offer of source code**
>
> This disc image (Tlania [version], file [ISO file name], SHA-256 [value]) contains programs licensed under the GNU General Public License, the GNU Lesser General Public License and other licenses that require the distributor to provide the corresponding source code. Most of these programs are unmodified Debian 13 ("trixie") packages; the Tlania packages are listed in `packages.tsv` with origin `tlania`.
>
> For at least [three years] after the last date on which this version of Tlania is distributed [counsel: confirm duration, and whether "for as long as the product is supported" is needed for GPLv3 6(b)], the Tlania project will give any third party who asks, for a charge no greater than the cost of physically performing source distribution [counsel: confirm wording for commercial distribution; GPLv2 section 3(c) is limited to non-commercial distribution], a complete machine-readable copy of the corresponding source code of every program on this disc that is licensed under a license that requires it, on a medium customarily used for software interchange. The source corresponds to the exact package versions listed in `/packages.tsv` and `/netinst-packages.tsv` on this disc.
>
> To ask: open an issue at https://github.com/tlaniapbx/tlania-distro stating the name and version of this image, or write to tlaniapbx@gmail.com [owner: confirm the address to publish]. Postal address for physical requests: [to be provided by the owner].
>
> The same source can be obtained at no charge: for Debian packages from snapshot.debian.org at the build timestamp [value, from `SOURCES.md` section "Archivo de Debian"], and, for Tlania packages, from the `tlania-13-testing` suite (`deb-src`) and from the git repositories at tag [tag] listed in `SOURCES.md`. [Counsel: state whether this offer stands alone or only complements the retained source set of section 4.]
>
> Tlania is not Debian and is not endorsed by the Debian project. Licenses of each program are in `/usr/share/doc/<package>/copyright` of the installed system and in the packages on this disc.

Contraparte en español: reutilice el texto de `LEGAL.md` (sección «Oferta de código fuente»), alineado con los mismos hechos, y muéstrelo bajo el texto en inglés en cada ubicación de la sección 3.

## 3. Dónde debe estar el texto de la oferta (propuesto)

| Ubicación | Propósito | Cómo |
|---|---|---|
| `/LEGAL/WRITTEN-OFFER.txt` en la ISO (inglés y español) | La oferta viaja con los binarios | Archivo nuevo preparado en `do_iso()` de `iso/build-iso.sh` y agregado a `top=(...)` (`:425`) |
| Copia de `/LEGAL/SOURCES.md` o una sección dentro de `/SOURCES.md` | Un solo lugar para el mapeo y la oferta | Bloque END de `iso/sources-list.sh`, nuevo encabezado antes de "## Paquetes" |
| Instalador | Quien instala ve dónde está la oferta | Opción A: un mensaje en el texto del instalador del preseed (`iso/preseed/preseed.cfg` e `iso/preseed/debconf-product.cfg` son los archivos que llevan respuestas; aquí no se verificó si d-i puede mostrar un aviso de texto libre); opción B: la ruta del archivo impresa en el texto del menú de arranque (`iso/preseed/boot/grub.cfg`, `iso/preseed/boot/isolinux.cfg`) |
| Sistema instalado | Quien recibe el sistema instalado conserva la oferta | Instalar `WRITTEN-OFFER.txt` en `/usr/share/doc/tlania-release/` mediante el paquete `tlania-release` (el paquete que instala `/etc/tlania-release` y el mensaje de inicio de sesión, `LEGAL.md` (sección «Marcas»)), o desde `iso/late/in-target.sh` |
| Repositorio y página de publicación | Copia pública | Sección "Oferta de código fuente" de `LEGAL.md` (existe), notas de la publicación |

## 4. Mapeo de código fuente por paquete (a lo que apunta la oferta)

Entrada: `packages.tsv` (una fila por binario: nombre, versión, origen, sha256, fuente, versión de la fuente) y `netinst-packages.tsv`. Filas de salida (para ampliar `SOURCES.md`):

| Origen | Archivos del paquete fuente de `<src>` en `<srcver>` | Dónde | Notas |
|---|---|---|---|
| `debian` | `<src>_<srcver>.dsc`, `.orig.tar.*`, `.debian.tar.*` (o `.diff.gz`) | snapshot.debian.org en la marca de tiempo de la construcción: `https://snapshot.debian.org/archive/debian/<stamp>/pool/main/<prefix>/<src>/` (el esquema de rutas es la estructura del pool de Debian; verifíquelo con acceso a la red antes de confiar en él); `apt-get source <src>=<srcver>` con una línea `deb-src` del mismo snapshot | `iso/sources-list.sh` (rama `debian` del programa awk) ya enlaza sources.debian.org y snapshot.debian.org por paquete |
| `debian-security` | igual, archivo de seguridad | `https://snapshot.debian.org/archive/debian-security/<stamp>/pool/updates/main/<prefix>/<src>/` (verificar) | `debian_uri()` construye las URI de binarios de `debian-security` en la marca de tiempo |
| `tlania` | `.dsc` y tarballs | suite `tlania-13-testing` (`deb-src` en `Enabled: no` por defecto, `docs/release/repository.md` (sección «Cambio de canal») según la auditoría) y etiqueta git `TLANIA_TAG` por repositorio | `iso/sources-list.sh` (rama `tlania` del programa awk) |
| contenido netinst (`/firmware`, udebs) | igual que las filas de Debian | requiere la columna de fuente en `netinst-packages.tsv` (brecha 4) | la netinst es la imagen oficial de Debian, verificada contra `SHA512SUMS.sign` (`verify_netinst()`, `iso/lib/iso-build.sh:58`) |

Versiones exactas: las cadenas de versión son las del manifiesto de construcción fijado `packages.tsv`, generado al construir. En el repositorio no se guarda un `packages.tsv` real de ninguna publicación (brecha 8; solo la prueba exploratoria de 36 filas `iso/deb13/packages.tsv`), por lo que aquí no puede producirse una tabla de versiones por paquete: por proporcionar por el titular tras una construcción de publicación. Las fuentes fijadas de Asterisk 24 sí se conocen: `asterisk-24.0.0.tar.gz`, `pjproject-2.17.tar.bz2`, `asterisk-core-sounds-en-gsm-1.6.1.tar.gz`, `asterisk-moh-opsound-wav-2.03.tar.gz`, con su SHA-256 en `tlania-asterisk/sources/tlania-asterisk.sha256`.

### 4.1 Qué contendría una ISO de código fuente o un conjunto de tarballs de código fuente

Por cada publicación, conservado al menos durante el período de la oferta:

1. Para cada par distinto (`source`, `source version`) de `packages.tsv` y `netinst-packages.tsv` con origen Debian: el archivo `.dsc` y cada archivo que lista (tarballs orig y debian), descargados de la misma marca de tiempo del snapshot y verificados contra los hashes del `.dsc`, que están firmados mediante el índice Sources del archivo.
2. Para las fuentes de Tlania: el `.dsc` y los tarballs de la suite, más tarballs de `git archive` de cada repositorio en `TLANIA_TAG`.
3. Las entradas del índice `Sources` (o `Sources.xz`) usadas y la marca de tiempo del snapshot, para que el conjunto pueda verificarse más adelante.
4. `packages.tsv`, `netinst-packages.tsv`, `SOURCES.md`, el SBOM SPDX, `build.log` y `WRITTEN-OFFER.txt`.
5. Un manifiesto `SHA256SUMS` de todo lo anterior, firmado con la clave de publicación.
6. Opcionalmente, una segunda ISO (ISO de código fuente) con los puntos 1 a 5, para que quienes reciban medios físicos puedan obtenerla; o un área de descargas con el mismo árbol.

El tamaño y el alojamiento de este conjunto no se estiman aquí (no hay construcción): por proporcionar por el titular tras una construcción de publicación.

## 5. Inventario de non-free-firmware y de avisos (brechas 5, 6 y 7)

Campos que se recopilan por paquete al construir (filas para los paquetes `non-free-firmware` nombrados en `packages.tsv`, `installer-extras.list` y el árbol `/firmware` de netinst):

| Campo | Fuente |
|---|---|
| paquete, versión, arquitectura | `packages.tsv` / `netinst-packages.tsv` |
| componente (`main`, `non-free-firmware`) | `Section` del índice Packages o ruta en el archivo |
| paquete fuente y versión | campo `Source:` |
| licencia(s) según su declaración | `/usr/share/doc/<package>/copyright` dentro del `.deb` (líneas `License:` de DEP-5); copie el texto, no lo parafrasee |
| términos de redistribución | citados de ese archivo de copyright (por ejemplo, condiciones de redistribución en forma binaria, sin modificación, conservación del aviso); el asesor legal lee el texto citado |
| archivo de copyright presente y sin modificar (sí/no) | verificación de cierre de la sección 6 |
| lista de archivos de firmware | `dpkg-deb -c` del `.deb` (los blobs no tienen código fuente correspondiente; indíquelo) |
| notas | el microcódigo (`intel-microcode`, `amd64-microcode`) se nombra en `iso/packages/installer-extras.list:38-39`; otros paquetes de firmware: NOASSERTION hasta que exista una construcción |

Resultado: un archivo `/LEGAL/NONFREE-FIRMWARE.txt` (generado), referenciado desde la oferta escrita y desde `LEGAL.md`. No se puede descartar, sin un `packages.tsv` construido, que entren paquetes de `contrib` o `non-free` por Recommends: NOASSERTION (`ISO-LICENSE-COMPLIANCE.md`, sección 2); el mismo inventario debería registrar el `component` de cada fila para resolverlo.

## 6. Cambios necesarios en `iso/` (no realizados)

| # | Archivo y función | Cambio | Cierra la brecha |
|---|---|---|---|
| 1 | `iso/build-iso.sh`, `do_iso()` (`:405-`) | preparar `LEGAL/WRITTEN-OFFER.txt` (desde un archivo fuente nuevo en `iso/` o generado desde una plantilla con versión, nombre de la ISO, SHA y marca de tiempo) en `$st`; agregar `/LEGAL` a `top=(...)` en `:425` | 2 |
| 2 | `iso/build-iso.sh`, comentario de cabecera (`:81-82`) y bloque final de copia (`:571-575`) | documentar y copiar los archivos nuevos al directorio de salida junto a `SOURCES.md` | 2 |
| 3 | `iso/sources-list.sh`, bloque END (`:36-70`) | agregar una sección "Oferta escrita / Written offer" y una referencia a `/LEGAL/WRITTEN-OFFER.txt`; agregar encabezados en inglés junto a los de español (brecha 9); actualizar el comentario de cabecera (`:14-15`) que dice que la oferta no forma parte del archivo | 2, 9 |
| 4 | `iso/lib/iso-build.sh`, `packages_rows()` (`:521-537`) y `netinst_list()` (`:547-563`) | emitir las columnas `Source:` y versión de la fuente para los paquetes de netinst (analizar `Source:` en el bloque awk; por defecto, el nombre del paquete) | 4 |
| 5 | `iso/sources-list.sh` | aceptar las filas de `netinst-packages.tsv` con las columnas nuevas y emitirlas (sección aparte "netinst / firmware") | 4 |
| 6 | función nueva en `iso/lib/iso-build.sh` (por ejemplo, `source_set()`), invocada desde `do_pool_check`/`do_iso` en `iso/build-iso.sh` | descargar el `.dsc` y los archivos de cada fuente distinta de `packages.tsv` desde la marca de tiempo del snapshot, verificarlos y escribir el manifiesto de la sección 4.1; indicador opcional `--no-source-set` para construcciones de desarrollo | 1, 3 |
| 7 | función nueva en `iso/lib/iso-build.sh` (por ejemplo, `firmware_inventory()`) | leer `/usr/share/doc/*/copyright` de los `.deb` del cierre y escribir `/LEGAL/NONFREE-FIRMWARE.txt` según la sección 5 | 5 |
| 8 | `iso/lib/iso-build.sh`, cerca de `check_closure()` (`:363-391`) | verificación nueva: cada `.deb` del cierre entrega `usr/share/doc/<pkg>/copyright`; falla nombrando el paquete; además, confirmar que ningún `path-exclude` de `dpkg.cfg` elimina la documentación en el destino instalado (`iso/late/in-target.sh`, `iso/preseed/preseed.cfg`) | 7 |
| 9 | `iso/sbom.sh` (`:74-76`) | completar `licenseDeclared` y `copyrightText` desde los archivos de copyright solo donde sean legibles por máquina y no ambiguos; en los demás casos, conservar NOASSERTION; `iso/tests/sbom_test.sh` espera la salida actual y tendría que actualizarse | 6 |
| 10 | `iso/tests/iso_layout_test.sh` (`:58-61`) | agregar `LEGAL/WRITTEN-OFFER.txt` (y cualquier otro archivo nuevo) a la lista de archivos agregados; agregar una verificación de contenido de que la oferta nombre la ISO | 2 |
| 11 | prueba nueva en `iso/tests/` | fijar el manifiesto del conjunto de código fuente y la verificación de archivos de copyright | 1, 3, 7 |
| 12 | `iso/late/in-target.sh` o el paquete `tlania-release` (`../tlania-release/debian/`) | instalar la oferta en `/usr/share/doc/tlania-release/` del sistema instalado | 2 |
| 13 | `iso/preseed/boot/grub.cfg`, `iso/preseed/boot/isolinux.cfg` o el texto del instalador | mencionar el archivo de la oferta en el texto del menú de arranque; cualquier texto visible en el instalador debe verificarse primero en d-i | 2 |

No es un cambio en `iso/` pero se necesita: los puntos de la política de repositorio de la sección 4 de `SOURCE-DISTRIBUTION-POLICY.md` (conservación durante tres años, `deb-src` por defecto para la suite de Tlania) y el texto en inglés de `LEGAL.md`.

Restricciones al hacer estos cambios (para que la ISO siga siendo la que describe la auditoría): la cadena de arranque de la netinst y sus archivos permanecen idénticos byte a byte, salvo los tres archivos reemplazados (`iso/build-iso.sh`; `iso/tests/iso_layout_test.sh:50-52` lo fija); agregar un directorio de nivel superior cambia `md5sum.txt` solo mediante el paso existente `md5sum_update`.

## 7. Preguntas que este borrador deja al asesor legal y al titular

1. ¿Basta una oferta más enlaces a un archivo de terceros (snapshot.debian.org), o el proyecto debe conservar él mismo el código fuente (sección 4.1)?
2. Duración y redacción de la oferta; diferencias entre GPLv2 3(c) y GPLv3 6(b); distribución comercial.
3. ¿Aplica el acceso equivalente por red (GPLv3 6(d)) a la descarga de la ISO, y qué deben decir las indicaciones?
4. Términos de redistribución de los paquetes de firmware una vez inventariados (sección 5) y del árbol `/firmware` de la netinst.
5. Información de reenlazado LGPL para las bibliotecas del cierre.
6. Idioma: texto en español más inglés, y cuál prevalece.
7. La redacción de la declaración de independencia respecto de Debian (`NOTICE:8-9`) frente a la declaración propuesta en `TRADEMARK-POLICY-DRAFT.md`.
8. Aportaciones del titular: dirección de contacto, dirección postal si la hay, lugar y costo de conservación, y quién firma la oferta.
