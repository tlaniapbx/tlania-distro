# Auditoría de licencias del empaquetado Debian

Fecha: 2026-11-28. Alcance: `debian/` de los 22 repositorios de `~/github/Tlania/` que llevan
empaquetado, más `tlania-distro/docker/deb-build/hello/debian/`, que es solo de prueba (el repositorio
23, `tlania-distro`, no tiene un paquete fuente de Debian propio). Auditoría de solo lectura; no se
modificó ningún repositorio.

**Este es un inventario de ingeniería, no asesoría legal ni una certificación legal.** Cuando la
evidencia no decide una licencia, la respuesta es `NOASSERTION` y el punto se lista en "Requiere
revisión legal". Esta auditoría no asignó ninguna licencia.

Datos complementarios: `reports/license-audit/debian-packages.csv` (una fila por paquete binario,
33 filas; la columna `issues` contiene los identificadores de hallazgo F01 a F18 que se describen más
adelante). Línea base: el inventario inicial del 2026-11-28.

## 1. Método y límites

- Se analizó cada `debian/copyright` con un script (no incluido en el repositorio): campos de
  cabecera, campos de cada estrofa, cada nombre de `License:` contra un párrafo independiente o texto
  en línea, patrones `Files:` contra `git ls-files` y la propiedad de cada archivo versionado según la
  última estrofa coincidente.
- Se comparó la redacción de la licencia en los primeros 4000 bytes de cada archivo versionado con la
  licencia de la estrofa a la que pertenece (solo la versión de GPL/LGPL/AGPL y la redacción "or
  later"; se omitieron `LICENSE`, `COPYING`, `NOTICE`, `README`, `debian/` y `*.md|txt|po|html`).
- Se leyeron `control`, `changelog`, `rules`, `source/format`, `patches/`, `*.docs`, `*.install` y
  `lintian-overrides`, además de `LICENSE`, `NOTICE`, `THIRD_PARTY.md` y `README.md` de cada
  repositorio.
- No se hizo: `lintian`, `cme check dpkg-copyright` y `licensecheck` no están instalados aquí, por
  lo que la validez de DEP-5 es una comprobación estructural, no un veredicto de herramienta. Sin
  red: los nombres de upstream de los repos de Issabel se toman de la lista de remotos del inventario
  inicial, y las afirmaciones sobre `common-licenses` de Debian (sin AGPL) son de memoria y no están
  verificadas. No se inspeccionaron metadatos incrustados en los archivos binarios (imágenes, audio,
  firmware). Las cabeceras se comprueban solo en los archivos que tienen alguna (véase la sección 4).
- El tarball de Asterisk 24.0.0 estaba disponible localmente (`~/tlania-lab/build-asterisk/dl/`); su
  SHA-256 coincide con `tlania-asterisk/sources/tlania-asterisk.sha256`. Se listó y se muestreó, no se
  escaneó por completo.

## 2. Resumen

| Verificación | Resultado |
|---|---|
| `debian/copyright` presente y URL de `Format:` correcta (22 + hello) | sí, todos (`debian/copyright:1`) |
| Las estrofas `Files:` tienen `Copyright` y `License`; cada licencia referenciada tiene un párrafo | sí, todos |
| Texto de licencia completo (texto íntegro o referencia a `/usr/share/common-licenses/`) | no: 5 párrafos en 2 repos (F05) |
| Los patrones `Files:` coinciden con archivos versionados | sí, salvo los patrones que solo existen en el tarball en asterisk y sounds-es-mx (F15) |
| Mantenedor `Evert Daniel Romero Garrido <tlaniapbx@gmail.com>` en `control` y en cada cierre de changelog | sí, 22/22 (hello usa `Tlania Project <packages@tlania.invalid>`, F12) |
| `Upstream-Contact` = misma identidad | sí, 22/22 |
| Correo incorrecto `taniapbx@` dentro de algún archivo de `debian/` | ninguno (211 apariciones correctas); permanece fuera de `debian/` (F13) |
| Formato de código fuente | 20 `3.0 (native)`, 2 `3.0 (quilt)` (asterisk, sounds-es-mx) |
| Parches | 1 parche en todo el conjunto: `tlania-asterisk/debian/patches/reproducible-build-h.patch` (F18) |
| Titulares originales (Issabel Foundation, PaloSanto, linaje de Elastix, FreePBX/Schmooze) conservados | sí como nombres colectivos; los titulares individuales y de terceros están incompletos en tlaniaPBX (F02, F08) |
| Discrepancias entre la licencia de la estrofa y las cabeceras de los archivos | 20 archivos en 3 repos (F03) |

Observaciones positivas: cada repositorio repite "Nothing was relicensed", un descargo del respaldo
de Debian y el linaje Issabel/Elastix en `NOTICE`; el changelog de `tlania-pbx` (33-43) y el de
`tlania-security` (36) registran la eliminación de componentes con licencia "Asterisk-only" o
desconocida y de material multimedia sin origen; `tlania-asterisk` y `tlaniaPBX` entregan los archivos
de licencia y créditos de upstream de los sonidos y la música en espera
(`tlania-asterisk/debian/rules:125-135`).

## 3. Tabla por repositorio

`std` = sin hallazgo estructural. Los identificadores de hallazgo están en la sección 4. La licencia y
los titulares son los declarados en la estrofa `Files: *`; las estrofas de terceros están en el CSV.

| Repo | Paquetes binarios | Declarado (`Files: *`) / otras estrofas | DEP-5 | Hallazgos |
|---|---|---|---|---|
| tlania-agenda | tlania-agenda | GPL-2.0-only / Expat, Apache-2.0 | ok | F06 F08 F10 F11 |
| tlania-asterisk | tlania-asterisk (+ -dev, -odbc, -dahdi, sounds-core-en, moh) | GPL-2.0-only con excepción de enlazado de protocolos de Asterisk / TU-Berlin-1.0, BSD-3-Clause, GPL-2.0-or-later (pjproject), CC-BY-SA-3.0 | ok | F09 F10 F11 F15 F18 |
| tlania-config_helpers | tlania-config-helpers | GPL-3.0-or-later | ok | F03 F06 F08 F10 F14 |
| tlania-control-panel | tlania-control-panel | GPL-2.0-only / Expat | ok | F06 F08 F10 F11 |
| tlania-distro (hello) | tlania-hello | GPL-2+ | ok (mínimo) | F12 |
| tlania-email_admin | tlania-email-admin | GPL-2.0-only AND GPL-3.0-or-later / Expat, nota de sieve-php | ok | F06 F08 F10 F11 |
| tlania-endpointconfig2 | tlania-endpointconfig2 | GPL-2.0-only / Expat | ok | F01 F06 F08 F10 F11 |
| tlania-extras | tlania-extras | GPL-2.0-only / Expat, GPL-2.0-or-later | ok | F06 F08 F10 F11 |
| tlania-firstboot | tlania-firstboot | GPL-3.0-or-later | ok | F03 F06 F08 F10 |
| tlania-framework | tlania-framework, -themes-extra | GPL-2.0-only AND GPL-3.0-or-later / 8 licencias más (LGPL, OFL, CC-BY-SA, Bitstream-Vera, BSD, Expat) | parcial | F05 F06 F08 F10 F11 F14 |
| tlania-geoip | tlania-geoip | GPL-2.0-or-later / ISC | ok | F08 F10 |
| tlania-my_extension | tlania-my-extension | GPL-2.0-only / Expat | ok | F06 F08 F10 F11 |
| tlania-packetbl | tlania-packetbl | GPL-2.0-or-later / FSFUL, HPND, excepción de Autoconf | ok | F07 F08 F10 |
| tlania-pbx | tlania-pbx | GPL-2.0-only AND GPL-3.0-or-later / LGPL-3.0-or-later, Apache-2.0, Expat | ok | F06 F08 F10 F11 |
| tlaniaPBX | tlaniapbx | GPL-2.0-or-later AND GPL-3.0-or-later / AGPL-3.0 (-only, -or-later), LGPL, BSD, PHP-3.0, CC-BY-SA-3.0, Expat | parcial | F02 F03 F05 F06 F08 F10 F11 F13 |
| tlania-portknock | tlania-portknock | GPL-3.0-or-later | ok | F03 F08 F10 |
| tlania-prosody-auth | tlania-prosody-auth | GPL-3.0-or-later / GPL-2.0-only (un auxiliar) | ok | F03 F06 F08 F10 |
| tlania-release | tlania-release, -archive-keyring, tlania, -branding | GPL-3.0-or-later | ok | F08 F10 F11 F14 |
| tlania-reports | tlania-reports | GPL-2.0-only AND GPL-3.0-or-later / Expat, Apache-2.0 | ok | F06 F08 F10 F11 |
| tlania-security | tlania-security | GPL-2.0-only AND GPL-3.0-or-later / Expat | ok | F06 F08 F10 F11 |
| tlania-sounds-es-mx | tlania-asterisk-sounds-core-es, -extra-es | CC-BY-SA-3.0 / GPL-2.0-only (debian/*) | ok | F04 F06 F10 F15 |
| tlania-storage | tlania-storage | GPL-2.0-only AND GPL-3.0-or-later / Expat | ok | F06 F08 F10 F11 |
| tlania-system | tlania-system | GPL-2.0-only AND GPL-3.0-or-later / Expat | ok | F03 F06 F08 F10 F11 |

## 4. Hallazgos por severidad

### Alta

**F01 - tlania-endpointconfig2 entrega firmware de fabricante y binarios de teléfonos bajo una GPL-2.0-only general.**
`debian/copyright:12` (`Files: *`, GPL-2.0-only) cubre `setup/tftpboot/` (16 archivos versionados):
`P0S3-08-8-00.zip` (5 archivos de 2007: `.bin`, `.sbn`, `.sb2`, `.loads`), `P0S3-08-4-00.loads/.sb2`,
`F0V00X600000.cfg`, `merlin2.pcm`, `RINGLIST.DAT`, `backgrounds/fanvil/*`, `backgrounds/grandstream/*`.
`debian/rules:21-22` descomprime e instala el zip. Los nombres sugieren firmware de teléfonos de
terceros (fabricante no verificado); ninguna fila de `THIRD_PARTY.md` ni de `NOTICE` los menciona.
Derecho de redistribución y titular: NOASSERTION. Se recomienda una estrofa dedicada (o retirarlos del
paquete) una vez que se conozca la procedencia.

**F02 - tlaniaPBX: titulares y archivos multimedia bajo una sola estrofa general.**
`tlaniaPBX/debian/copyright:17-22` lista solo a Evert, Issabel, PaloSanto y "FreePBX 2.x authors"
para todo lo que no aparece en otro lugar. Las cabeceras de los archivos nombran a otros titulares que
no tienen entrada (grep de los archivos versionados; los conteos de archivos son aproximados): Digium
(82 archivos la mencionan), Sangoma (38), Bandwidth.com (106), Mikael Carlsson (69), PostMet (51),
Asternic (26), Coalescent Systems (10), John Fawcett (9), Astrogen, Luke Morton, WeBRainstorm,
EllisLab, Igor Okunev, Magnus Ullberg, Rob Thomas. Además, 108 archivos de audio (por ejemplo
`core/sounds`, `dictate/sounds`, `directory/sounds`, `ivr/sounds/en`, `framework/amp_conf/sounds`)
quedan bajo `Files: *` GPL sin procedencia; 5 están cubiertos aparte como CC-BY-SA-3.0
(`tgzassets/moh/*`, `debian/copyright:24-33`). El conjunto `NOTICE`/`THIRD_PARTY.md` está en gran parte
reflejado en `debian/copyright` (una comprobación por nombre no encontró ninguna biblioteca incluida
que falte), por lo que la brecha son sobre todo módulos de apariencia propia que llevan cabeceras de
otros titulares.

**F03 - La licencia de la estrofa contradice la redacción de la licencia en la cabecera del archivo.**
La redacción de la cabecera es la evidencia primaria (la regla de licencias del proyecto), por lo que
estos casos no se resuelven con NOTICE ni README.
- `tlania-firstboot/tlania-admin-passwords:13-14` dice "(GPL) Version 2", sin "or later"; le
  corresponde `debian/copyright:12` (`Files: *`, GPL-3.0-or-later).
- `tlania-system/setup/usr/sbin/tlania_migration.sh:6` y `tlania_migration_fpbx.sh:6` dicen GPL 2 or
  later; les corresponde `debian/copyright:13-17` (GPL-2.0-only y GPL-3.0-or-later).
- tlaniaPBX: 16 archivos dicen GPL 2 sin "or later" bajo `debian/copyright:17` (GPL-2.0-or-later y
  GPL-3.0-or-later), por ejemplo `accountcodepreserve/functions.inc.php:5`,
  `digium_phones/classes/digium_phones.php:12`, `digium_phones/classes/digium_phones_firmware.php:12`;
  `trunkbalance/agi-bin/sqltrunkbal.php:12` dice AGPL-3 or later bajo la GPL general.
- `tlania-config_helpers`, `tlania-portknock`, `tlania-prosody-auth` y `tlania-firstboot` declaran
  GPL-3.0-or-later para `Files: *` (`debian/copyright:10,12,13,12`) mientras que la mayoría de sus
  archivos no tiene cabecera de licencia y su README cita el aviso original "GPLv2 or later"
  (`README.md:76,80,77` de esos repositorios; el `README.md:76-78` de tlania-portknock explica el cambio). La frase repetida
  "Nothing was relicensed" entra en conflicto con una declaración GPL-3.0-or-later sobre archivos cuyo
  propio texto calla o es más antiguo. Licencia por archivo de los archivos sin cabecera: NOASSERTION.

**F04 - tlania-sounds-es-mx: declaraciones contradictorias de licencia y procedencia para audio generado por IA.**
`debian/copyright:11-19` declara `Files: *` CC-BY-SA-3.0, titular "2026 Evert Daniel Romero Garrido
(APBX voice project)", y dice que los prompts son salida de texto a voz de un servicio de terceros
cuyos términos del plan de pago permiten la redistribución comercial "confirmed by the project owner,
2026-11-23" (`debian/changelog:3-5`). En el repositorio no se guarda ningún documento de términos, recibo
del plan ni versión del servicio (no verificado; sin red). `debian/control:22-24,37-40` describe los
sonidos como "recorded with the voice of Tania", lo que contradice "generated". `LICENSE` es el texto
de la GPL v2 y `tlania-sounds-es-mx/README.md:75` dice GPL v2; `NOTICE` no tiene ninguna declaración de licencia. El titular
Sangoma solo está en la estrofa de tonos (`copyright:22-27`) aunque los textos de los prompts son una
adaptación de los textos CC-BY-SA de Asterisk. Semejanza de voz de la mascota y términos del servicio:
NOASSERTION.

**F05 - Párrafos de licencia sin el texto completo.** DEP-5 y la sección 12.5 de la Política de Debian
esperan el texto completo en `debian/copyright`, salvo que la licencia esté en
`/usr/share/common-licenses/` (AGPL y OFL no lo están, de memoria, no verificado).
- `tlaniaPBX/debian/copyright:146-148` y `150-152` (AGPL-3.0-or-later, AGPL-3.0-only): el texto solo
  "ships as the LICENSE file of each module in /usr/src/tlaniaPBX".
- `tlaniaPBX/debian/copyright:53-56` (PHP-3.0): texto por referencia de ruta.
- Estrofa de `tlaniaPBX/debian/copyright:78`: "The header points to the license of the module it ships in".
- `tlania-framework/debian/copyright:175-178` (OFL-1.1): solo enlace y ruta.
- `tlania-framework/debian/copyright:541-546` (Bitstream-Vera): resumen, remite a "the full license
  text shipped with the fonts".

### Media

**F06 - El README contradice a NOTICE/debian sobre la licencia.** `README.md` dice "GPLv2 o posterior"
en agenda:83, control-panel:81, endpointconfig2:77, extras:81, my_extension:78, system:78,
firstboot:80, config_helpers:76, prosody-auth:77 (email_admin, framework, pbx, reports, security y
storage usan la misma línea) mientras que NOTICE/`debian/copyright` dicen GPL-2.0-only o
GPL-3.0-or-later. Otros casos: `tlaniaPBX/README.md:9,179` (solo GPL v3) frente a GPL-2+/3+/AGPL en
`debian/copyright:5-8`; `tlania-sounds-es-mx/README.md:75` (GPL v2) frente a CC-BY-SA-3.0 (F04).

**F07 - tlania-packetbl: tres declaraciones de licencia.** `LICENSE` es GPL v3 (conservado de Issabel),
`COPYING` es GPL v2, `debian/copyright:6-9` y `NOTICE:12-16` declaran GPL-2.0-or-later; las cabeceras
muestreadas (`packetbl.c:5-9`) dicen "version 2 ... or any later version". Es coherente en sus efectos,
pero la documentación del paquete apunta a dos textos completos distintos.

**F08 - `Files: *` general con titulares colectivos.** En la mayoría de los repositorios `Files: *`
nombra a "2026 Evert Daniel Romero Garrido", "Issabel Foundation and contributors" y "PaloSanto
Solutions S.A." para cada archivo no listado en otro lugar. Esto afirma un titular de 2026 para archivos
de upstream sin tocar y oculta a los titulares individuales de las cabeceras (por ejemplo,
`tlania-packetbl/packetbl.c:3-4`: Alvaro Cano 2017, Nicolas Gudino 2019; nombres de autores de la era
Elastix en los banners de cabecera). Los titulares originales están presentes, pero solo como nombres
colectivos. No debe agregarse ninguna afirmación por archivo sin evidencia; la decisión corresponde al
titular.

**F09 - tlania-asterisk: no está establecida la integridad del copyright.** `debian/copyright` lista
gsm, ilbc, pjproject, sonidos y música en espera. En el tarball 24.0.0 (2271 entradas) hay otras rutas
con licencia que no aparecen: `addons/ooh323c/COPYING` (su propio texto GPL-2), `codecs/ilbc/LICENSE_ADDENDUM`
(declaración de patente de Google), `main/md5.c:1-3` (dominio público), `codecs/gsm/COPYRIGHT`.
`third-party/jansson` y `libjwt` se descargan al construir, no se incluyen (`debian/rules:60`,
`--with-jansson-bundled=no`). No se verificó si `ooh323c` se construye o se entrega. Queda pendiente un
escaneo completo del tarball.

**F10 - Los nombres de licencia son de estilo SPDX, no nombres cortos de DEP-5.** Los párrafos usan
`GPL-2.0-only`, `LGPL-2.1-or-later`, `AND`/`and`, `with ... exception` (incluida la
`GPL-2.0-only with Asterisk-linking-protocols exception` propia del proyecto,
`tlania-asterisk/debian/copyright:18`) y `Expat or GPL-2.0-only`. Los nombres cortos de DEP-5 1.0 son
`GPL-2`, `GPL-2+`, `Expat`, etc. No se verificó su aceptación por las herramientas de Debian (aquí no
hay lintian/cme). No es un defecto legal; importa para el envío al archivo de Debian y para las
herramientas automáticas. El paquete hello usa `GPL-2+`.

**F11 - Imágenes, tipografías y audio quedan cubiertos por la licencia del código.** Conteos de archivos
multimedia versionados bajo una estrofa de licencia de código, por extensión, antes de cualquier
revisión de procedencia: framework 1196 imágenes bajo `GPL-2.0-only and GPL-3.0-or-later` (más 330 bajo
Expat, 12 bajo LGPL-2.1-or-later, 4 de audio), system 189, reports 96, security 96, email_admin 66, pbx
64 imágenes + 40 bajo LGPL-3.0-or-later + 3 de audio, agenda 44, control-panel 28, endpointconfig2 32
imágenes + 3 binarios + 1 de audio, tlaniaPBX 104 imágenes + 108 de audio, release 20 (identidad de
marca, descritos como arte original de Tlania, `tlania-release/src/branding-README.md:3-4`), asterisk 2,
otros 2-10. Aquí no se infiere ninguna licencia para estos archivos; licencia por archivo: NOASSERTION
hasta que se registre la procedencia. La adaptación de Font Awesome Free (CC BY 4.0,
`tlania-distro/README.md:204`) está documentada solo en `tlania-distro`, no en el `debian/copyright` de
ningún paquete.

### Baja

**F12 - Identidad del paquete hello.** `tlania-distro/docker/deb-build/hello/debian/control:3` y el
cierre de `changelog` usan `Tlania Project <packages@tlania.invalid>`, no al mantenedor oficial;
`copyright:1-5` no tiene `Upstream-Contact` ni `Source`, titular "2026 Tlania Project". Es un paquete
solo de prueba (no forma parte de la distribución), por lo que el impacto es bajo, pero los datos
difieren de la identidad oficial del mantenedor.

**F13 - Correo con error ortográfico residual fuera de `debian/`.** `taniapbx@gmail.com` permanece en
`tlaniaPBX/tests/upgrade/deb_upgrade_test.sh:72` y en 8 archivos de `tlania-distro` (por ejemplo
`docs/release/audit-0.1.0-alpha.3.md:19,170`, `tests/release/rewrite_history_test.sh:40`). Los
metadatos de autor de git en el historial también llevan el error (por ejemplo, el commit `e6da3db` de
`tlania-framework`); el último commit usa la dirección correcta. Los cierres de changelog son correctos.

**F14 - Faltantes de Homepage/Vcs en control.** `tlania-framework/debian/control:10` y
`tlania-config_helpers` no tienen campos `Vcs-*`; `tlania-release/debian/control:8` apunta `Homepage` a
tlania-distro mientras que `Vcs-*` apuntan a tlania-release.

**F15 - Patrones para tarballs orig.** `tlania-asterisk/debian/copyright:23-46` (`codecs/gsm/*`,
`pjproject/*`, `sounds-en/*`, `moh/*`) y `tlania-sounds-es-mx/debian/copyright:22` (tonos, `silence/*`)
no coinciden con ningún archivo versionado porque el contenido vive en los tarballs orig (archivos
SHA-256 en `sources/`). Es lo esperado, pero no se puede comprobar solo desde el repositorio.

**F18 - Licencia del parche.** El único parche, `tlania-asterisk/debian/patches/reproducible-build-h.patch`,
tiene una cabecera DEP-3 (`Author`, `Forwarded: not-needed`, `Last-Update`) pero ninguna línea de
licencia. Modifica `build_tools/make_build_h` de Asterisk (GPL-2.0-only en upstream) y queda bajo la
estrofa `debian/*` (`copyright:50-54`, GPL-2.0-only). No existe ningún parche en ningún otro repositorio
(se revisaron 22 árboles native/quilt).

## 5. Verificación de coherencia

- Mantenedor en `control`, `Upstream-Contact` y cada cierre de changelog: idénticos y correctos en 22
  repositorios; sin `Uploaders`.
- Cabeceras de código fuente frente a `debian/copyright`: véase F03; los archivos sin cabecera son
  comunes (aproximadamente la mitad o más de los archivos en los repos pequeños de Issabel), por lo que
  la licencia de la estrofa para ellos es heredada, no observada.
- `debian/copyright` frente a `NOTICE`/`LICENSE`: mismas declaraciones salvo F07; el `NOTICE` de
  tlania-sounds-es-mx no tiene línea de licencia.
- `debian/rules` elimina solo: archivos de demostración de static-http de Asterisk y árboles de
  construcción (`rules:44-50,110`), el zip de firmware tras descomprimirlo (`rules:22` de
  endpointconfig2), el directorio `phpqrcode/tools` (`tlania-pbx/debian/rules:18`) y el tema `farsi_rtl`
  (`tlania-framework/debian/rules:19`); este último se describe en NOTICE como obra original. Ninguno
  elimina archivos de licencia del contenido entregado.
- Solo `tlania-asterisk`, `geoip`, `packetbl`, `portknock` y `security` instalan `README.md` como
  documentación; ningún paquete instala `LICENSE`, `NOTICE` ni `THIRD_PARTY.md`, por lo que los avisos
  de terceros llegan a los usuarios solo a través de `debian/copyright`.

## 6. Correcciones recomendadas (para que decida el titular; ninguna aplicada)

1. Primero la procedencia de los archivos multimedia y el firmware de F01/F02/F04/F11; mientras no se
   conozca, registre `NOASSERTION` en una estrofa dedicada (o retire el archivo) en lugar de la licencia
   de código general.
2. Agregar el texto completo de las licencias (AGPL-3.0, OFL-1.1, PHP-3.0, Bitstream-Vera) en línea en
   el `debian/copyright` de `tlaniaPBX` y `tlania-framework` (F05).
3. Agregar las líneas de titulares faltantes de F02 a las estrofas de `tlaniaPBX` a las que pertenecen
   esos archivos, y separar las desviaciones de licencia de cabecera (F03) en estrofas explícitas.
4. Alinear README/NOTICE/`debian/copyright` después de que el titular confirme la declaración para los
   archivos sin cabecera (F03, F06, F07); eliminar o justificar "Nothing was relicensed" donde la
   declaración sea más nueva que los archivos.
5. Corregir la redacción de `tlania-sounds-es-mx/debian/control` ("recorded" frente a generado) y
   agregar al repositorio la evidencia de los términos (F04).
6. Completar el escaneo del tarball de Asterisk y agregar las entradas de ooh323c/md5.c/anexo de ILBC si
   se entregan (F09).
7. Reemplazar el correo con error ortográfico residual en pruebas y documentos (F13); decidir si el
   paquete hello debe usar la identidad oficial del mantenedor (F12).
8. Ejecutar `lintian` y `cme check dpkg-copyright` (o `licensecheck`) sobre las fuentes construidas
   para confirmar F10.

## 7. Requiere revisión legal

- Efecto legal de declarar GPL-3.0-or-later para archivos sin cabecera o con cabecera GPL-2 (F03) y de la
  declaración "Nothing was relicensed".
- Derechos de redistribución del firmware y los binarios de teléfonos en endpointconfig2 (F01).
- Derechos sobre el conjunto de voces generado por IA: términos del servicio, semejanza de voz de la
  mascota, relación de CC-BY-SA con los textos de los prompts de Asterisk (F04).
- Licencia por archivo de imágenes, tipografías y audio en todos los repositorios (F11), incluida la
  adaptación de Font Awesome (CC BY 4.0) fuera de cualquier paquete.
- Tratamiento de la excepción de "enlazado de protocolos" de Asterisk como nombre de licencia (F09, F10).
- Si las líneas de titulares colectivos de F08 bastan para el linaje Elastix, Issabel, Tlania.
- Archivos de activos y de código sin cabecera: NOASSERTION hasta que el titular o el asesor legal
  decidan.

Referencias no verificadas: el contenido de `common-licenses` de Debian (de memoria); los nombres de los
repositorios de upstream de Issabel en el CSV (de la lista de remotos del inventario inicial; las
asignaciones de `control-panel` y `tlaniaPBX` son inferidas); el fabricante del firmware `P0S3-*`; los
términos de ElevenLabs; la aceptación de nombres de estilo SPDX por parte de lintian en DEP-5.
