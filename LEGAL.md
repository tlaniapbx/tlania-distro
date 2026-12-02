# Aviso legal de Tlania

## English summary

- **What Tlania is:** a free software PBX distribution derived from Issabel (itself derived from
  Elastix), built on Debian 13. Modernization and Tlania distribution: Evert Daniel Romero Garrido.
- **Licenses:** every component keeps its original license; nothing was relicensed. Issabel/Elastix
  code is GPL-2.0-only and GPL-3.0-or-later (per file header), tlaniaPBX is GPL-2.0-or-later and
  GPL-3.0-or-later (FreePBX 2.x lineage) with five AGPL-3.0 modules (callforward, sipsettings,
  userman, iaxsettings, managersettings), Asterisk is GPL-2.0-only with the Asterisk linking and
  protocols exception, new Tlania code is GPL-3.0-or-later. The license text of each repository is
  in its `LICENSE`/`COPYING` file; every package states its licenses in `debian/copyright`.
- **Removed before publication:** third-party code without a license that allows redistribution
  with source (the Neon admin theme, the IRANSans font, GSAP, amCharts 4, jqueryTooltip.js) was
  removed or replaced by free alternatives; the three FreePlay Music on-hold tracks, licensed for
  use with Asterisk only, were removed.
- **Trademarks:** Tlania is distributed with packages of Debian 13. Tlania is not Debian and is not
  endorsed by the Debian project. Debian is a registered United States trademark of Software in the
  Public Interest, Inc. Asterisk is a trademark of Sangoma US Inc. Issabel and Elastix belong to
  their respective owners. Tlania is not affiliated with any of them.
- **Source code:** every Tlania binary package has its source package (`.dsc` and tarballs) in the
  same signed APT suite (`apt-get source <package>`), and the source of every Tlania component is in
  its public Git repository. Debian packages keep Debian's own source offer; for the Debian binaries
  included in the ISO, Tlania makes the written offer below.
- **No warranty:** Tlania is provided "as is", without any warranty, as stated in the GNU GPL.

El texto en español que sigue es el aviso completo.

## Qué es Tlania

Tlania es una distribución de central telefónica (PBX) de software libre basada en Issabel, que a
su vez deriva de Elastix, construida sobre Debian 13. Modernización y distribución Tlania: Evert
Daniel Romero Garrido. La primera versión, Tlania 0.1.0 alpha, es una prueba de concepto, no apta
para producción.

## Linaje

| Proyecto | Titular | Relación |
|---|---|---|
| Elastix | PaloSanto Solutions S.A. | Origen de Issabel |
| Issabel | Issabel Foundation y colaboradores | Origen de Tlania |
| FreePBX 2.x | sus respectivos autores | Origen de issabelPBX (hoy `tlaniaPBX`) |
| Debian 13 | Software in the Public Interest, Inc. (titular de la marca); proyecto Debian | Sistema operativo con el que se distribuye Tlania: paquetes de Debian sin modificar |
| Asterisk | Sangoma US Inc. | Motor de telefonía, empaquetado como `tlania-asterisk` |

Los créditos y avisos de copyright originales se conservan en las cabeceras de cada archivo, en el
historial de Git y en el `debian/changelog` de cada paquete. El texto de linaje está en `NOTICE`.

## Licencias

Ningún archivo se cambió de licencia. Cada repositorio conserva sus textos de licencia (`LICENSE`,
`COPYING`, `NOTICE`, `THIRD_PARTY.md`), y cada paquete declara sus licencias, con identificadores
SPDX, en `debian/copyright` (instalado como `/usr/share/doc/<paquete>/copyright`).

| Parte | Licencia |
|---|---|
| Módulos de Issabel/Elastix (framework, pbx, system, security, email_admin, reports, storage...) | GPL-2.0-only (cabeceras de Elastix) y GPL-3.0-or-later (cabeceras de Issabel 4/5), según cada archivo |
| tlaniaPBX (linaje FreePBX 2.x) | GPL-2.0-or-later y GPL-3.0-or-later; módulos `callforward`, `sipsettings` y `userman` AGPL-3.0-or-later; `iaxsettings` y `managersettings` AGPL-3.0-only (ver abajo); la música en espera de `tgzassets/moh/` (la de opsound.org que publica Asterisk) CC-BY-SA-3.0 |
| agenda, endpointconfig2, my_extension, extras, panel de operador | GPL-2.0-only |
| geoip | GPL-2.0-or-later; el conversor `geoip-csv-to-dat.cpp`, ISC. La biblioteca GeoIP ya no se incluye: se usa la de Debian |
| packetbl | GPL-2.0-or-later |
| firstboot, config_helpers, portknock, prosody-auth | GPL-3.0-or-later |
| Asterisk (`tlania-asterisk`) | GPL-2.0-only con la excepción de Asterisk (enlace con OpenSSL, OpenH323, UniMRCP y UW IMAP; protocolos AMI, AGI y ARI), según el `LICENSE` del paquete original; pjproject GPL-2.0-or-later; códec GSM TU-Berlin-1.0; iLBC BSD-3-Clause; sonidos en inglés y música en espera CC-BY-SA-3.0; empaquetado (`debian/*`) GPL-2.0-only |
| Voz en español de México (`tlania-sounds-es-mx`) | CC-BY-SA-3.0 |
| Código nuevo de Tlania (tlania-release, renombrador, scripts de construcción) | GPL-3.0-or-later |
| Bibliotecas incluidas de terceros (Smarty, PEAR, Ember, Handlebars...) | Su propia licencia, conservada junto al código incluido (`THIRD_PARTY.md` y un párrafo `Files:` en `debian/copyright`) |
| Paquetes de Debian | Su propia licencia (`/usr/share/doc/<paquete>/copyright` de cada paquete) |

La tabla completa, con la evidencia por repositorio y la columna `debian/copyright`, está en
`docs/baseline/licenses.md`.

### Módulos AGPL y aviso de la sección 13

Cinco módulos de tlaniaPBX conservan la licencia GNU Affero General Public License versión 3 de su
origen: `callforward`, `sipsettings` y `userman` (AGPL-3.0-or-later), `iaxsettings` y
`managersettings` (AGPL-3.0-only). La sección 13 de la AGPL obliga a ofrecer el código fuente a
quien usa el programa a través de la red. Tlania lo cumple con el enlace "Código fuente / Source
code" del pie de página de cada página del administrador de la PBX, que apunta al repositorio
público `https://github.com/tlaniapbx/tlaniaPBX` e indica la versión del paquete instalado. Si
modifica esos módulos y ofrece la interfaz a otras personas por la red, debe ofrecerles también el
código fuente de su versión modificada.

### Componentes de terceros eliminados antes de publicar

Se eliminaron o reemplazaron los componentes de terceros cuya licencia no permite redistribuirlos
junto con el código fuente o que no tenían licencia:

| Componente eliminado | Motivo | Reemplazo |
|---|---|---|
| Tema de administración Neon (base de los temas `tania*`) | Licencia de Envato: no permite redistribuirlo con el código fuente | Bootstrap 3.4.1 (MIT) con CSS propio de Tlania |
| Fuente IRANSans (tema `farsi_rtl`) | Fuente comercial | Vazirmatn (OFL-1.1) |
| GSAP 1.9.3 | Licencia gratuita revocable | Transiciones CSS |
| amCharts 4 (mapa GeoIP) | Licencia con enlace obligatorio y cláusula que prohíbe la venta | jsVectorMap 1.7.0 (MIT) |
| `jqueryTooltip.js` (reportes) | Sin licencia | jQuery UI Tooltip (MIT) |
| Música en espera de FreePlay Music (`fpm-*.wav` de tlania-pbx) | Licencia "for use in conjunction with the Asterisk software only" | Ninguno: se eliminaron (tlania-pbx 5.0.0.23); quedan las otras tres pistas del módulo |

Además se añadieron los textos de licencia que faltaban junto a cada componente MIT o Apache
incluido.

## Marcas

- Tlania se distribuye con paquetes de Debian 13; Tlania no es Debian ni está respaldada por el
  proyecto Debian.
- Debian es una marca registrada en los Estados Unidos de Software in the Public Interest, Inc.
- Asterisk es una marca de Sangoma US Inc.
- Issabel y Elastix pertenecen a sus respectivos titulares.
- Tlania no está afiliada a Software in the Public Interest, al proyecto Debian, a Sangoma, a la
  Issabel Foundation ni a PaloSanto Solutions.

Uso de las marcas en la distribución:

| Punto | Cómo se cumple |
|---|---|
| Nombre | El producto se llama Tlania; ningún nombre de paquete, de producto ni de repositorio contiene "Debian". "Issabel" solo aparece en créditos, avisos de copyright, historiales y en el código que migra instalaciones y respaldos de Issabel |
| Sistema operativo | Paquetes de Debian 13 sin modificar, del archivo de Debian (la ISO lleva copias idénticas); Tlania no reconstruye ni copia paquetes de Debian en su repositorio, que solo contiene paquetes propios. `/etc/os-release` (de Debian) no se toca y sigue diciendo Debian |
| Identidad propia | `tlania-release` instala `/etc/tlania-release`, `/etc/dpkg/origins/tlania` (`Vendor: Tlania`, `Parent: Debian`), el mensaje de inicio de sesión `/etc/motd.d/tlania` con la frase de arriba y `/etc/issue.d/tlania.issue` (nombre de la versión y dirección de la interfaz web); el anillo de claves de Tlania es un paquete propio (`tlania-archive-keyring`), no un cambio del de Debian |
| Instalador | La ISO es la netinst oficial de Debian remasterizada: el instalador de Debian (d-i), el cargador de arranque firmado, el núcleo y los initrd de la netinst se conservan idénticos byte a byte; de los archivos de la netinst solo se sustituyen los dos menús de arranque y `md5sum.txt` (lo comprueba la prueba de la ISO), y se añaden `/tlania/` y los archivos de la raíz descritos en "Oferta de código fuente". La marca de Tlania se limita al título del menú BIOS ("Tlania 0.1.0 alpha") y a dos entradas del menú de arranque ("Install Tlania 0.1.0 alpha", "Install Tlania 0.1.0 alpha (graphical)"; la tercera es "Rescue"). Lo registrado en la instalación atendida son pantallas del instalador de Debian con valores por defecto preseleccionados (español de México, teclado latinoamericano, zona horaria de la Ciudad de México) que piden el nombre del equipo, las contraseñas y cada confirmación de disco y de LVM |
| Logotipos | Los logotipos de Issabel se reemplazan por los de Tlania; los paquetes de Tlania no incluyen el logotipo de Debian ni el de Asterisk (el instalador de Debian muestra el suyo tal como Debian lo distribuye) |
| Incidencias | Tlania tiene su propio gestor de incidencias: `https://github.com/tlaniapbx/tlania-distro` |

## Oferta de código fuente

- **Paquetes fuente en la suite:** cada paquete binario que publica Tlania tiene su paquete fuente
  (`.dsc` y tarballs) en la misma suite firmada del repositorio APT
  `https://tlaniapbx.github.io/tlania-repo/debian` (suites `tlania-13-testing` y `tlania-13`). Con
  la entrada de fuentes de `/etc/apt/sources.list.d/tlania.sources` en `Enabled: yes`,
  `apt-get source <paquete>` (por ejemplo `apt-get source tlania-framework`) lo descarga y apt
  comprueba sus sumas contra el índice firmado.
- **ISO:** la raíz de la ISO incluye `LICENSE`, `NOTICE`, `SOURCES.md` y `packages.tsv` (además de
  `netinst-packages.tsv`, la lista de paquetes de la netinst de Debian).
  `packages.tsv` lista cada paquete de la ISO con su versión, su origen (`debian`,
  `debian-security` o `tlania`) y su paquete fuente; `SOURCES.md` indica dónde está el código
  fuente de cada uno: los paquetes de Debian en sources.debian.org y snapshot.debian.org para esa
  versión exacta, los de Tlania en la suite y en su repositorio Git en la etiqueta de la versión.
- **Oferta escrita para los binarios de Debian incluidos en la ISO:**

  > **Oferta escrita de código fuente.** Durante al menos tres años desde la última distribución de
  > esta versión de Tlania, el publicador de Tlania facilitará a cualquier tercero que lo solicite,
  > por un coste no superior al de realizar físicamente la distribución, una copia completa en
  > formato legible por máquina del código fuente correspondiente de cada programa incluido en la
  > ISO que esté sujeto a la licencia GNU GPL versión 2 (sección 3, apartado b) u otra licencia que
  > lo exija, en un soporte habitual para el intercambio de software. La solicitud se hace a través
  > del gestor de incidencias de https://github.com/tlaniapbx/tlania-distro indicando la versión de
  > la ISO. El código fuente de esos programas también está disponible sin coste, para la versión
  > exacta incluida, en los lugares indicados en `SOURCES.md`.

- **Repositorios Git públicos:**

| Repositorio | URL |
|---|---|
| Distribución (ISO, repositorio APT, documentación) | `https://github.com/tlaniapbx/tlania-distro` |
| Repositorio APT | `https://tlaniapbx.github.io/tlania-repo` |
| Framework web | `https://github.com/tlaniapbx/tlania-framework` |
| tlaniaPBX | `https://github.com/tlaniapbx/tlaniaPBX` |
| Asterisk | `https://github.com/tlaniapbx/tlania-asterisk` |
| Voz en español de México | `https://github.com/tlaniapbx/tlania-sounds-es-mx` |
| Paquete de identidad y anillo de claves | `https://github.com/tlaniapbx/tlania-release` |
| Primer arranque | `https://github.com/tlaniapbx/tlania-firstboot` |
| Utilidades de configuración | `https://github.com/tlaniapbx/tlania-config_helpers` |
| Módulos | `https://github.com/tlaniapbx/tlania-pbx`, `tlania-system`, `tlania-security`, `tlania-email_admin`, `tlania-reports`, `tlania-storage`, `tlania-agenda`, `tlania-endpointconfig2`, `tlania-my_extension`, `tlania-extras`, `tlania-control-panel` (todos bajo `https://github.com/tlaniapbx/`) |
| Servicios auxiliares | `tlania-geoip`, `tlania-packetbl`, `tlania-portknock`, `tlania-prosody-auth` (bajo `https://github.com/tlaniapbx/`) |

## Privacidad

Tlania no envía datos a Issabel ni a terceros: se eliminaron el registro en la nube, el
identificador de instalación del actualizador de módulos y las consultas a servidores de Issabel.
Las funciones que consultan servicios externos (noticias, detección de IP pública, listas RBL)
están desactivadas o apuntan a valores configurables.

## Garantía

Tlania se distribuye con la esperanza de que sea útil, pero **sin ninguna garantía**, ni siquiera
la garantía implícita de comerciabilidad o de idoneidad para un propósito particular. Ver la GNU
General Public License.

## Fuentes de este aviso

| Dato | Fuente |
|---|---|
| Linaje, créditos, frase sobre Debian | `NOTICE:1-12`; decisión del proyecto de declarar el linaje y la frase sobre Debian en `NOTICE` |
| Titular de la marca Debian, aviso de no respaldo, nombre sin "Debian" | política de marcas de Debian, https://www.debian.org/trademark |
| Repositorio solo con paquetes propios, anillo de claves propio, `Parent: Debian`, gestor de incidencias propio | directrices para derivadas de Debian, https://wiki.debian.org/Derivatives/Guidelines; decisión del proyecto de distribuirse como derivada de Debian |
| Titular de la marca Asterisk | `LICENSE` de Asterisk 24.0.0 ("trademarks owned by Sangoma US Inc"); `tlania-asterisk/debian/copyright:16`; https://docs.asterisk.org/About-the-Project/License-Information/ |
| Licencias por repositorio y columna `debian/copyright` (regenerada el 2026-11-23) | `docs/baseline/licenses.md:3,21-44`; componentes de Asterisk: `docs/baseline/licenses.md:42`; música de opsound.org en tlaniaPBX: `docs/baseline/licenses.md:26` |
| Excepción de Asterisk | `LICENSE` de Asterisk 24.0.0; `tlania-asterisk/debian/copyright`; https://spdx.org/licenses/Asterisk-linking-protocols-exception.html |
| `/etc/tlania-release`, `/etc/dpkg/origins/tlania`, `/etc/os-release` sin tocar | decisión del proyecto de identificarse como derivada sin alterar `/etc/os-release`; `tlania-release/src/tlania.origins:1-4`; `tlania-release/debian/rules:20,30` |
| Mensaje de inicio de sesión y `/etc/issue.d` | `tlania-release/src/tlania.motd:2-4`; `tlania-release/src/tlania.issue:1-2`; `tlania-release/debian/rules:36-37` |
| Anillo de claves propio | `tlania-release/debian/control:29,36` |
| Instalador sin modificar, marca solo en el menú de arranque | decisión del proyecto de conservar el instalador de Debian sin cambios; `docs/installer/README.md:13-18,19,283-293`; `iso/tests/iso_layout_test.sh`; `iso/preseed/boot/isolinux.cfg:8,14,19,23`; `iso/preseed/boot/grub.cfg:41,46,51` |
| Pantallas registradas en la instalación atendida | registro de la instalación atendida de la ISO en `docs/installer/README.md:19-21` |
| Logotipos de Tlania | decisión del proyecto de reemplazar los logotipos heredados por los de Tlania |
| Lista de excepciones del nombre Issabel | criterio del renombrado: el nombre solo permanece en créditos, avisos, historiales y código de migración |
| Suites, URL del repositorio APT | `docs/release/repository.md:12,15` |
| Paquetes fuente en la suite, `apt-get source`, `SOURCES.md`, `packages.tsv` | `docs/release/repository.md:274-289` |
| Texto de la oferta escrita | `docs/release/repository.md:292-300` |
| `LICENSE`/`NOTICE`/`SOURCES.md`/`packages.tsv`/`netinst-packages.tsv` en la ISO | `iso/build-iso.sh:417-420,426`; `docs/installer/README.md:15-17` |
| Módulos AGPL y enlace de la sección 13 | `docs/baseline/licenses.md:26,52`; `tlaniaPBX/framework/amp_conf/htdocs/admin/libraries/utility.functions.php:18,34-39`; `tlaniaPBX/framework/amp_conf/htdocs/admin/views/footer_content.php:32`; `tlaniaPBX/debian/rules:23` |
| Componentes eliminados y reemplazos | `docs/baseline/licenses.md:96`; registro de la ejecución del renombrado (reemplazo de temas, fuentes y bibliotecas) |
| Pistas de FreePlay Music eliminadas | `docs/baseline/licenses.md:27`; `tlania-pbx/debian/changelog:3-4` |
| URL de los repositorios Git | campo `Source:` de `debian/copyright` de cada repositorio de componente; tlania-asterisk y tlania-distro (cuyo `Source:` no es su repositorio o que no tienen `debian/copyright`): `README.md:144-170`; URL del repositorio APT: `docs/release/repository.md:15` |
| Prueba de concepto | decisión del proyecto de publicar 0.1.0 alpha como prueba de concepto no apta para producción |
| Sin llamadas a Issabel | eliminación de todas las conexiones externas a servidores del proyecto original (registro en la nube, actualizador de módulos, noticias); ver "Privacidad" |
