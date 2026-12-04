# Auditoría de cumplimiento de licencias de la ISO (inventario de solo lectura)

Alcance: la ISO de instalación de Tlania (`iso/build-iso.sh`, `iso/lib/iso-build.sh`, `iso/sources-list.sh`, `iso/sbom.sh`), el repositorio `tlania-release` y la documentación del instalador, de las publicaciones y de Debian (`docs/installer`, `docs/release`, `docs/debian`). Forma parte de la auditoría de cumplimiento de licencias del proyecto.

Es un inventario técnico. No es una certificación legal de cumplimiento. Los campos que no pudieron derivarse de los repositorios son `NOASSERTION`. Para esta auditoría no se construyó ninguna ISO, por lo que en el árbol no existe un `packages.tsv` real de una publicación (solo el de la prueba exploratoria `iso/deb13/packages.tsv`, con 36 filas, y los datos de prueba en `tests/*/fixtures`).

Archivos complementarios: `docs/legal/SOURCE-DISTRIBUTION-POLICY.md`, `reports/license-audit/iso-packages.csv`.

## 1. Cómo se construye la ISO

| Aspecto | Evidencia | Hallazgo |
|---|---|---|
| Base | `iso/README.md:9-12`, `iso/build-iso.sh` (comentario de cabecera, paso `iso`) | La netinst oficial de Debian 13 se remasteriza con `xorriso -boot_image any replay`. La cadena de arranque, el kernel y el initrd permanecen idénticos byte a byte; solo se reemplazan `boot/grub/grub.cfg`, `isolinux/isolinux.cfg` y `md5sum.txt`. La netinst se verifica contra `SHA512SUMS.sign` de Debian con una clave de CD fijada. |
| Contenido agregado | `iso/build-iso.sh` (función `do_iso()`) | `/tlania/tlania-pool.tar` (binarios de Tlania, salvo los de `iso/lists/excluded-tlania.list`: `tlania-extras` no entra a la ISO), `/tlania/debian-pool.tar` (cierre de Debian congelado), llavero de claves, preseed, `LICENSE`, `NOTICE`, `SOURCES.md`, `packages.tsv`, `netinst-packages.tsv`. |
| Fuentes de paquetes | `iso/lib/iso-build.sh` (funciones `debian_uri()` y `debian_sources()`), `iso/build-iso.sh` (comentario de cabecera, paso `closure`) | Debian `trixie` y `trixie-security`, componentes `main non-free-firmware`, desde snapshot.debian.org en `--snapshot` (deb.debian.org en vivo solo para construcciones de desarrollo). Cualquier origen distinto de `debian`, `debian-security`, `tlania` detiene la construcción. Cada `.deb` se compara con el sha256 del índice firmado (`iso/lib/iso-build.sh:340-360`). Por tanto, los paquetes de Debian no están modificados. |
| Paquetes de Tlania | `repo/components.list:4-25`, `../tlania-release/debian/control:39-68` | 22 repositorios de código fuente; el metapaquete `tlania` depende de los componentes, además de `unattended-upgrades` y `needrestart`; Recommends `roundcube`, `spamassassin`, `certbot`. |
| Adiciones en la instalación | `iso/packages/installer-extras.list:12-39`, `installer-alternatives.list` | kernel, cadena GRUB/shim, LVM, sudo, agentes de invitado, `intel-microcode`, `amd64-microcode`; alternativa: `grub-pc`. |
| Metadatos entregados | `iso/sources-list.sh`, `iso/sbom.sh` | `SOURCES.md` (en español; una fila por binario con paquete fuente y enlaces) y un SBOM SPDX 2.3 con `licenseConcluded`, `licenseDeclared` y `copyrightText` todos en `NOASSERTION` (`iso/sbom.sh:74-76`). |

## 2. Inventario de origen de los paquetes

Las filas por paquete están en `reports/license-audit/iso-packages.csv` (45 filas). El cierre completo de Debian no se puede enumerar sin una construcción, por lo que las filas de Debian se agrupan (paquetes nombrados de `installer-extras.list`, firmware, netinst) y todo lo demás es una fila agregada.

| Origen | Cantidad | Base de la licencia | Disponibilidad del código fuente |
|---|---|---|---|
| Repositorio de Tlania (`tlania`) | 22 repos de código fuente, binarios según `packages.tsv` | `debian/copyright` de cada repo (`docs/baseline/licenses.md:20-48`) | `.dsc` + tarballs en la suite `tlania-13-testing`; etiqueta git `TLANIA_TAG` (`iso/sources-list.sh` (comentario de cabecera)) |
| Archivo de Debian, main (`debian`, `debian-security`) | NOASSERTION (al construir) | Archivo de copyright de Debian de cada paquete | De terceros: sources.debian.org / snapshot.debian.org; oferta escrita (`LEGAL.md`, sección «Oferta de código fuente») |
| Debian `non-free-firmware` | NOASSERTION; al menos `intel-microcode` y `amd64-microcode`, nombrados en `installer-extras.list:38-39` | Licencias propietarias redistribuibles por paquete | Solo paquetes fuente de Debian; los blobs no tienen código fuente correspondiente |
| Contenido netinst de Debian (`/firmware`, udebs) | listado en `netinst-packages.tsv` (nombre, versión, arquitectura) | NOASSERTION | Las herramientas de Tlania no lo mapean a paquetes fuente |

Estado de lo no libre: la ISO sí incluye non-free-firmware (las fuentes de apt lo habilitan, el microcódigo se lista de forma explícita y la netinst trae `/firmware`; `iso/packages/installer-extras.list:9-10`). No habilita `contrib` ni `non-free`; `docs/debian/packaging-guide.md:334,417` registra `libttspico-utils` (non-free) solo como `Suggests`, y el cierre se limita a `main` y `non-free-firmware`. No se puede descartar, sin un `packages.tsv` construido, que entren paquetes de `contrib` o `non-free` mediante recomendaciones: NOASSERTION.

No queda ningún componente de Tlania que no sea redistribuible: `LEGAL.md` (sección «Componentes de terceros eliminados antes de publicar») lista el tema Neon, IRANSans, GSAP, amCharts 4, `jqueryTooltip.js` y FreePlay Music como eliminados o reemplazados (no se volvió a verificar en esta auditoría).

## 3. Obligaciones por familia de licencia (aplicadas a la ISO)

| Familia | Dónde | Obligación | Estado |
|---|---|---|---|
| GPL-2.0 (base de Debian, Asterisk, módulos de Issabel) | muchos | Entregar el código fuente correspondiente con los binarios o una oferta escrita válida (GPLv2 s3); conservar los avisos | Existe una oferta escrita (`LEGAL.md`, sección «Oferta de código fuente»); no hay código fuente en la ISO. Véanse las brechas 1 a 3 de la sección 7 |
| GPL-3.0 (código de Tlania, parte de Debian) | muchos | s6: código fuente en el medio, u oferta escrita para medios físicos (6b), o acceso equivalente por red (6d) | Igual que arriba; la condición 6(d) (acceso igual de cómodo, indicaciones claras) no se ha probado |
| LGPL (bibliotecas del cierre de Debian) | NOASSERTION | Oferta de código fuente, permitir el reenlazado, conservar los avisos | Cubierto solo por la misma oferta escrita |
| AGPL-3.0 (5 módulos de tlaniaPBX) | `LEGAL.md` (sección «Módulos AGPL y aviso de la sección 13») | Oferta de código fuente por red (s13) | Enlace en el pie de la interfaz de administración (`tlaniaPBX/.../footer_content.php:32`, según `LEGAL.md`); no forma parte de la obligación a nivel de la ISO |
| CC-BY-SA-3.0 (sonidos de Asterisk, música en espera, voz es-MX) | `tlania-asterisk`, `tlania-sounds-es-mx` | Atribución, enlace a la licencia, compartir igual en las adaptaciones | `debian/copyright` la incluye; los términos de ElevenLabs no están verificados |
| Permisivas (BSD, MIT, ISC, Expat, TU-Berlin) | componentes de Asterisk, bibliotecas incluidas (*vendored*) | Conservar el texto del aviso en las copias | `THIRD_PARTY.md` + `debian/copyright` por repo |
| Firmware no libre | Debian `non-free-firmware` | Términos de licencia del fabricante (redistribución sin modificación, aviso) | No inventariado; véase la brecha 5 |
| Marcas | `NOTICE:8-9`, `LEGAL.md` (sección «Marcas») | No implicar el respaldo de Debian ni de Asterisk | Véase la sección 5 |

## 4. Modificaciones y parches

- Paquetes de Debian: ninguna (sha256 verificado contra el índice firmado). Netinst: solo se reemplazan tres archivos.
- Componentes de Tlania: derivados de Issabel/Elastix/FreePBX; las modificaciones son el port a Debian 13 / PHP 8.5 y el cambio de marca; los originales se conservan en las cabeceras y en el historial de git (`LEGAL.md`).
- Asterisk: tarballs de upstream sin cambios (`tlania-asterisk/sources/tlania-asterisk.sha256`); un único parche quilt, `debian/patches/reproducible-build-h.patch` (`build_tools/make_build_h`, autor Evert Daniel Romero Garrido, `Forwarded: not-needed`); el pjproject incluido se parcha con el propio `third-party/apply_patches` de Asterisk (`debian/rules:48-52`).

## 5. Archivos de copyright, marca e independencia

- `/usr/share/doc/*/copyright`: ningún `path-exclude`, `dpkg.cfg` ni paso de construcción en `iso/`, `docs/installer` o `lab/` elimina la documentación, por lo que se espera que los archivos de Debian se instalen tal como se entregan. Esta auditoría no lo verificó en un sistema instalado (NOASSERTION hasta que se agregue una verificación de cierre). Los paquetes de Tlania entregan su propio `debian/copyright` (DEP-5), todos con el problema del correo electrónico incorrecto, que ya está registrado.
- Declaración de independencia: está presente en `NOTICE:8-9` ("Tlania is distributed with packages of Debian 13. Tlania is not Debian and is not endorsed by the Debian project."), en el encabezado del `SOURCES.md` generado (`iso/sources-list.sh`), en `LEGAL.md` y en el mensaje de inicio de sesión `/etc/motd.d/tlania` (tabla de `LEGAL.md`). La redacción solicitada, "an independent distribution based on Debian", no se usa textualmente; la redacción existente es equivalente en sus efectos. Decidir si se alinea la redacción corresponde al titular.
- Marca de Debian: los menús de arranque llevan solo "Tlania 0.1.0 alpha"; el instalador de Debian muestra la imagen de marca propia de Debian tal como se distribuye. `/etc/os-release` no se modificó. El origen de `dpkg` es `Vendor: Tlania`, `Parent: Debian`.
- Marca de Asterisk: Sangoma US Inc.; `tlania-asterisk/debian/copyright` lo indica. No se entrega ningún logotipo de Asterisk.

## 6. Fuente de construcción fijada de Asterisk 24

`tlania-asterisk/sources/tlania-asterisk.sha256` fija: `asterisk-24.0.0.tar.gz` (`ece42a75...da1af9`), `pjproject-2.17.tar.bz2` (`04b2eb1f...3a112b7`), `asterisk-core-sounds-en-gsm-1.6.1.tar.gz` (`d79c3d20...a24f2d`), `asterisk-moh-opsound-wav-2.03.tar.gz` (`449fb810...cb538`). `sources/get-orig.sh` verifica con `sha256sum --check --strict` antes de escribir nada; formato `3.0 (quilt)`. Las descargas provienen de downloads.asterisk.org y github.com/asterisk/third-party. El código fuente del paquete está disponible como `.dsc` en la suite de Tlania. El paquete DAHDI se construye contra `dahdi-source` de Debian (GPL); no se entregan los drivers de kernel.

## 7. Brechas y puntos para revisión legal

| Brecha | Descripción | Evidencia |
|---|---|---|
| 1 | La ISO no incluye código fuente; el código fuente GPL de casi todos los binarios de Debian depende de la oferta escrita más sitios de terceros (snapshot/sources.debian.org). Enlazar a upstream no satisface por sí solo la GPL; solo lo hace la oferta escrita, y su validez (3 años, GPLv2 3(b); 3(c) es solo para uso no comercial) requiere al asesor legal | `LEGAL.md` (sección «Oferta de código fuente»), `iso/sources-list.sh` (comentario de cabecera) |
| 2 | La oferta escrita está en `LEGAL.md` (repositorio, en español), no dentro de la ISO; la ISO incluye solo `LICENSE`, `NOTICE` y `SOURCES.md`. `SOURCES.md` no contiene el texto de la oferta (`iso/sources-list.sh` (comentario de cabecera)) | `iso/build-iso.sh` (función `do_iso()`), `iso/sources-list.sh` (comentario de cabecera) |
| 3 | No hay ISO de código fuente ni paquete `deb-src` para los paquetes de Debian; `deb-src` para Tlania está en `Enabled: no` por defecto | `docs/release/repository.md:251` |
| 4 | `netinst-packages.tsv` tiene nombre, versión y arquitectura, pero no el paquete fuente; `SOURCES.md` cubre solo `packages.tsv`, por lo que los paquetes de netinst y `/firmware` no tienen mapeo a su código fuente | `iso/lib/iso-build.sh` (funciones `netinst_indexes()` y `netinst_list()`), `iso/build-iso.sh` (función `do_iso()`) |
| 5 | El non-free-firmware (microcódigo, `/firmware`) se redistribuye sin un inventario de licencias ni un aviso en `LEGAL.md` | `iso/lib/iso-build.sh:131-133`, `iso/packages/installer-extras.list:38-39` |
| 6 | El SBOM declara todas las licencias como `NOASSERTION`; no se produce un inventario de licencias por paquete del cierre de Debian | `iso/sbom.sh:74-76` |
| 7 | La conservación de `/usr/share/doc/*/copyright` se supone, no se prueba | no hay prueba en `iso/tests/` |
| 8 | `packages.tsv` / `SOURCES.md` / SPDX de una publicación son artefactos construidos que no se guardan en el repositorio; esta auditoría no pudo enumerar paquetes reales | `iso/deb13/packages.tsv` es una prueba exploratoria |
| 9 | `SOURCES.md` y `LEGAL.md` están solo en español | `LEGAL.md` |
| 10 | Contradicciones de licencia (clase M) heredadas de la auditoría inicial de cabeceras: packetbl, sounds-es-mx, tlaniaPBX core/callforward, varios README | registro de incidentes de la auditoría de licencias |
| 11 | Los derechos sobre la voz de ElevenLabs los afirma solo el titular; no hay evidencia contractual en el repositorio | `tlania-sounds-es-mx/debian/copyright` |

Requieren revisión legal: la brecha 1 (suficiencia de la oferta, acceso equivalente 6(d)), la brecha 5 (términos del firmware no libre), la brecha 11, la excepción de enlazado de Asterisk frente a OpenSSL en Debian 13, la oferta de código fuente por red AGPL para los cinco módulos, y la redacción de la declaración de independencia respecto de Debian.
