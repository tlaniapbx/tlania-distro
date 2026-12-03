# Expediente de revisión legal para un abogado calificado

Estado: BORRADOR preparado el 2026-11-28 para un abogado calificado y el propietario del proyecto. Rama `chore/license-compliance`.

Este documento es una entrega de ingeniería, no asesoría legal. Su autor no es abogado. Nada de lo que aquí se dice afirma que algún archivo, paquete, imagen, grabación o distribución esté legalmente liberado, cumpla o sea incompatible. Cada "recomendación de ingeniería" es una sugerencia técnica que el abogado o el propietario pueden aceptar, cambiar o rechazar. Cuando un hecho no pudo establecerse a partir de los repositorios, el texto dice `NOASSERTION` o "lo proporcionará el propietario".

Alcance: los riesgos de `docs/legal/LEGAL-RISKS.md` marcados "Revisión legal: Sí" (R-001..R-016, R-019..R-027, R-033 y los elementos masivos R-008..R-010). R-017 (higiene de tokens), R-018, R-024, R-028..R-032, R-034 y R-035 no son cuestiones legales y no se repiten aquí.

## 0. Cómo leer este expediente

- Las rutas son relativas a `~/github/Tlania/`; el primer componente de la ruta es el repositorio. Los números de línea se volvieron a verificar el 2026-11-28 contra los árboles de trabajo posteriores a los commits de cabeceras, por lo que algunos difieren de los números anteriores que muestra `LEGAL-RISKS.md`; cuando un número cambió se indica el nuevo.
- Reglas de decisión que el propietario ya aplicó (no este documento):
  - **No convertir licencias:** ninguna licencia original se convierte a otra sin autorización o fundamento jurídico documentado.
  - **El texto de la cabecera decide:** el texto de la propia cabecera de un archivo decide su identificador; las etiquetas de README, LICENSE, NOTICE y `debian/copyright` nunca lo sustituyen. Se denomina aquí "regla de la cabecera".
  - **Decisión sobre archivos originales de Tlania:** los archivos sin cabecera cuyo origen en Tlania está probado reciben GPL-2.0-or-later.
  - **Decisión sobre archivos heredados:** los archivos heredados de Issabel sin aviso propio toman la concesión que declara el README del origen, mediante `REUSE.toml`.
  - **Reescritura de textos derivados de un fixture de prueba:** una excepción deliberada, descrita en R-008.
  Constan en el registro de decisiones de la auditoría de licencias (ver la sección 9).
- "Hecho" enumera lo que ya está en los repositorios. Ninguna cabecera, texto de licencia ni código se cambió para resolver los elementos de este expediente (se conservan los copyrights originales, no se convierten licencias y solo se editan comentarios de cabecera); el único cambio de contenido fue el de los textos descriptivos de un fixture de prueba, documentado en R-008.
- Los archivos complementarios que se entregan están indexados en la sección 9.

### 0.1 Discrepancias encontradas al verificar la evidencia

El abogado debe saber que lo siguiente difiere del texto del registro:

1. `LEGAL-RISKS.md` R-013 cita `tlania-sounds-es-mx/docs/manual/15-limites-conocidos.md:15`. Ese archivo no está en el repositorio de sonidos; es `tlania-distro/docs/manual/15-limites-conocidos.md:15`.
2. R-002 dice que los archivos GPL-2.0-only están "dentro de módulos con un LICENSE GPLv3 o AGPL". Para `tlaniaPBX/accountcodepreserve`, `tlaniaPBX/extensionsettings` y `tlaniaPBX/phpinfo` no hay archivo `LICENSE` del módulo, y `module.xml` dice GPLv2, GPLv2 y GPLv2+ (`accountcodepreserve/module.xml:7`, `extensionsettings/module.xml:7`, `phpinfo/module.xml:7`). El `tlaniaPBX/LICENSE:2` de la raíz del repositorio es GPL versión 3. La cuestión de la combinación subsiste (mismo framework instalado, LICENSE raíz v3), pero la premisa es "mismo repositorio y mismo entorno PHP", no "mismo directorio de módulo".
3. `tlaniaPBX/trunkbalance/module.xml:6` dice `GPLv2+` y el directorio del módulo no tiene archivo `LICENSE`, mientras que `tlaniaPBX/trunkbalance/agi-bin/sqltrunkbal.php:14` lleva la etiqueta SPDX AGPL-3.0-or-later (añadida a partir del propio texto AGPL del archivo en `:26`). `tlaniaPBX/NOTICE:16-17` no incluye trunkbalance entre los módulos AGPL.
4. Las bibliotecas externas de `tlania-email_admin` no están ambas "sin especificar": `setup/usr/share/tlania/libs/email/cyradm.php:11-12` dice "either version 2 of the License, or (at your option) any later version"; `.../sieve-php.lib.php:6-8` dice solo "Released under the GNU General Public License" sin versión (cita a SquirrelMail).
5. phpqrcode: `tlania-pbx/modules/qr_batch/libs/phpqrcode/qrencode.php:10` dice "PHP QR Code is distributed under LGPL 3" y `:7` dice que se basa en libqrencode "distributed under LGPL 2.1"; `.../phpqrcode/LICENSE:2` es el texto de la LGPL v3.

---

## 1. Grupo A: módulos AGPL y código GPL-2.0 en el árbol de tlaniaPBX (R-001, R-002, R-003)

Hechos comunes: tlaniaPBX es la aplicación PHP de linaje FreePBX 2.x. Sus módulos se cargan en una sola petición del framework PHP (`tlania-distro/docs/legal/LICENSE-COMPATIBILITY-MATRIX.md` sección 2, modo M1; es la descripción de la auditoría, no una conclusión legal). Texto de licencia raíz: `tlaniaPBX/LICENSE:2` (GPL v3). NOTICE declara "GPL-2.0-or-later AND GPL-3.0-or-later AND AGPL-3.0-or-later AND AGPL-3.0-only" (`tlaniaPBX/NOTICE:13`).

### R-001 digium_phones: cuatro declaraciones de licencia distintas en un módulo (Crítico)

(a) Pregunta para el abogado: el módulo `digium_phones` declara GPL v2 en las cabeceras de sus archivos, cita la GNU Affero General Public License en el texto estándar de garantía de 10 archivos, dice GPLv2 en `module.xml` (con un enlace al texto de la GPL-3.0) e incluye un `LICENSE` GPL v3. ¿Qué concesión rige y puede distribuirse el módulo como GPL-2.0-only?

(b) Evidencia (releída del texto de los archivos el 2026-11-28; la redacción anterior del registro, según la cual estos archivos "llevan cabeceras AGPL", no tiene sustento):
- Frase de concesión en la cabecera: `tlaniaPBX/digium_phones/classes/digium_phones.php:11-12` ("This program is free software, distributed under the terms of the GNU General Public License Version 2."), autor Jason Parker, Digium. Por la regla de la cabecera esto se lee como GPL-2.0-only.
- Texto estándar que nombra a Affero: el párrafo de garantía y copia en `.../digium_phones.php:17,19` y `.../classes/digium_phones_firmware.php:17,19`; 10 de los 28 archivos PHP del módulo contienen la palabra "Affero" (`classes/digium_phones_firmware_conf.php`, `classes/digium_phones_firmware_manager.php`, `classes/digium_phones_firmware_package.php`, `conf/res_digium_phone_{firmware,general,applications,devices}.php`, `conf/digium_phones_contacts.php` y los dos anteriores). Es una inconsistencia interna de la cabecera, no una concesión.
- `tlaniaPBX/digium_phones/module.xml:9-10`: elemento de licencia "GPLv2" y un licenselink a `gpl-3.0.txt`.
- `tlaniaPBX/digium_phones/LICENSE:2`: "Version 3, 29 June 2007" (texto GPL v3).
- `tlaniaPBX/NOTICE:16-17` lista solo callforward, sipsettings, userman, iaxsettings y managersettings como módulos AGPL (digium_phones correctamente no está entre ellos).
- Registro: `tlania-distro/reports/license-audit/unresolved-licenses.csv` UL-018, UL-019; `compatibility-issues.csv` CI-001, CI-003 (su redacción sobre cabeceras AGPL en digium_phones está pendiente de corrección).

(c) Opciones y consecuencia:
1. Tratar la frase de concesión como determinante (regla de la cabecera): el módulo es GPL-2.0-only; la redacción Affero, el enlace de module.xml y el LICENSE v3 se documentan como inconsistencias; consecuencia: un módulo GPL-2.0-only en un árbol con módulos GPL-3 y AGPL plantea la cuestión de R-002, y no recae sobre este módulo ningún deber de la sección 13 de la AGPL.
2. Preguntar a los titulares (linaje Digium/Sangoma) qué licencia se pretendía: solo ellos pueden cambiar la concesión.
3. Eliminar o reemplazar el módulo: se pierde el aprovisionamiento de teléfonos Digium.
4. El abogado redacta una declaración de licencia agregada para el módulo.

(d) Recomendación de ingeniería: la opción 1 como postura documentada, sin editar cabeceras, porque la frase de concesión es la única declaración operativa escrita por el titular y un archivo LICENSE o una línea de metadatos no puede ampliarla ni reducirla. El elemento pasa de "deber de red AGPL incumplido" a "cuál de las cuatro declaraciones rige", que es una pregunta menor.

(e) Hecho: se registró el identificador basado en la cabecera; la inconsistencia está listada en `unresolved-licenses.csv`; no se editó ninguna cabecera, LICENSE ni module.xml.

(f) Desbloquea: una licencia única declarada para el módulo y su lugar en el análisis de R-002.

### R-002 Archivos GPL-2.0-only en la misma instalación que código GPLv3/AGPL (Crítico)

(a) Pregunta: ¿los archivos GPL-2.0-only (los que dicen "version 2" sin cláusula de versión posterior) distribuidos en el mismo paquete y entorno PHP que módulos GPL-3.0 o AGPL-3.0 forman una obra combinada, de modo que ninguna distribución pueda satisfacer ambas licencias, o pueden documentarse como obras separadas?

(b) Evidencia (cabeceras tal como se leyeron el 2026-11-28):
- `tlaniaPBX/accountcodepreserve/functions.inc.php:6` ("version 2."), `module.xml:7` GPLv2.
- `tlaniaPBX/extensionsettings/page.extensionsettings.php:8` ("version 2"), `module.xml:7` GPLv2.
- `tlaniaPBX/phpinfo/page.phpinfo.php:5` ("terms of version 2 the GNU General Public"), `module.xml:7` GPLv2+ (decide el texto de la cabecera, de modo que el identificador sigue la redacción de la cabecera).
- `tlaniaPBX/framework/amp_conf/htdocs/admin/libraries/php-asmanager.php:9-10` ("GNU Public License v2", copyright 2004 Matthew Asham, phpAGI); el framework lo incluye desde `tlaniaPBX/framework/amp_conf/htdocs/admin/bootstrap.php`.
- Código contraparte: los módulos etiquetados AGPL de R-003 (concesión por archivo LICENSE y metadatos del módulo, ver R-003), `tlaniaPBX/trunkbalance/agi-bin/sqltrunkbal.php:14` (el único archivo con etiqueta AGPL-3.0-or-later) y el `tlaniaPBX/LICENSE:2` raíz (v3). El módulo digium_phones (R-001) es GPL v2 por la frase de su cabecera.
- Filas del registro: UL-015, CI-002. Lectura de la matriz: `LICENSE-COMPATIBILITY-MATRIX.md` sección 4 (GPL-2.0-only con GPL-3.0/AGPL-3.0 es X "si es una sola obra") y sección 5, fila 2.

(c) Opciones:
1. Documentar cada archivo como obra separada (programa separado o cargado sin formar una obra derivada): consecuencia: cada uno conserva GPL-2.0-only y NOTICE lo declara; requiere el criterio del abogado sobre el `include` de PHP.
2. Pedir a los titulares una concesión "or later" o un cambio de licencia: consecuencia: solo los titulares pueden; phpAGI es de terceros (proyecto de sourceforge).
3. Reemplazar el archivo por uno equivalente con una licencia compatible (php-asmanager es un cliente del AMI de Asterisk): consecuencia: cambio de código y pruebas, fuera de la regla de modificar solo comentarios de cabecera.
4. Eliminar el módulo (accountcodepreserve, extensionsettings y phpinfo son módulos opcionales): consecuencia: pérdida de funciones.

(d) Recomendación: la opción 1 ahora como postura documentada, y evaluar la opción 3 solo para php-asmanager si el abogado concluye que hay una sola obra combinada. Razón: convertir a v3 está prohibido por la regla de no convertir licencias y los archivos son pequeños, aislados y reemplazables.

(e) Hecho: archivos identificados y sin cambios; `REUSE.toml` los asigna (`tlaniaPBX/REUSE.toml:34-36,182`); se escribieron la matriz y las filas del CSV.

(f) Desbloquea: si el paquete tlaniaPBX puede describirse con una sola licencia o debe dividirse en párrafos; si la publicación de la ISO queda bloqueada por tlaniaPBX.

### R-003 Módulos AGPL combinados con archivos GPL-2.0-or-later; etiquetas "only" basadas en evidencia de enlaces (Alto)

(a) Pregunta: la concesión AGPL de callforward, sipsettings, userman, iaxsettings y managersettings se declara mediante una referencia en el código fuente ("license file inside the module"), el `LICENSE` del módulo (AGPL v3) y `module.xml`, y no mediante un aviso por archivo; ¿es una concesión suficiente?, ¿pueden distribuirse estos módulos junto con código del framework GPL-2.0-or-later eligiendo la v3 para la combinación? y ¿es "AGPL-3.0-only" la lectura correcta para iaxsettings y managersettings cuando `callforward` y `sipsettings` dicen "AGPLv3+" en `module.xml`?

(b) Evidencia:
- Módulos AGPL y sus metadatos: `tlaniaPBX/callforward/module.xml:7-10` (AGPLv3+ y enlace agpl); `tlaniaPBX/sipsettings/module.xml:9-10` (AGPLv3+); `tlaniaPBX/iaxsettings/module.xml:7-8` y `tlaniaPBX/managersettings/module.xml:7-8` (AGPLv3, enlace agpl-3.0, sin redacción "or later"; `iaxsettings/LICENSE` y `managersettings/LICENSE` presentes); `tlaniaPBX/userman/LICENSE` presente (`userman` no tiene `module.xml` en este árbol).
- Texto operativo de la concesión en estos módulos: los archivos PHP no nombran una versión de licencia. Por ejemplo `tlaniaPBX/callforward/functions.inc.php:4` dice solo "License for all code of this TlaniaPBX module can be found in the license file inside the module"; ningún archivo PHP de callforward, sipsettings, userman, iaxsettings o managersettings contiene la palabra "Affero". La concesión descansa por tanto en el archivo `LICENSE` del módulo (`callforward/LICENSE:1-2`, `sipsettings/LICENSE`, `userman/LICENSE`, `iaxsettings/LICENSE`, `managersettings/LICENSE`: GNU Affero General Public License Version 3, 19 de noviembre de 2007) más `module.xml`. Las únicas etiquetas SPDX AGPL en los directorios de módulos están en dos cabeceras de traducción `.po` (`iaxsettings/i18n/sv_SE/LC_MESSAGES/iaxsettings.po:12`, `sipsettings/i18n/sv_SE/LC_MESSAGES/sipsettings.po:11`).
- Etiquetas de NOTICE: `tlaniaPBX/NOTICE:16-17`.
- Oferta de código fuente de la sección 13: `tlania-distro/LEGAL.md` (sección «Módulos AGPL y aviso de la sección 13») (enlace del pie; la ruta del archivo del pie se cita de LEGAL.md y no se volvió a verificar aquí).
- Registro: UL-017, UL-019, UL-020, CI-001, CI-003. `tlaniaPBX/callforward/module.xml:7-10` también lista un segundo elemento de licencia (GPLv2) con un enlace gpl-3.0 (UL-017).

(c) Opciones: (1) aceptar "AGPL-3.0-only" para iaxsettings y managersettings como la lectura conservadora y describir el agregado bajo los términos de la v3; (2) preguntar al origen (linaje FreePBX/Schmooze) qué versión pretendían; (3) registrar ambos como NOASSERTION con versión "AGPL-3.0" hasta que exista evidencia.

(d) Recomendación: la opción 1 ahora y la opción 2 si la versión importa a un usuario posterior, porque "only" es la lectura más estrecha y no puede ampliar una concesión.

(e) Hecho: identificadores por archivo según la regla de la cabecera; NOTICE ya documenta los cinco módulos; existe el texto de la sección 13 en LEGAL.md.

(f) Desbloquea: la frase de licencia agregada para tlaniaPBX y la lista exacta de módulos para la oferta de código fuente por red.

---

## 2. Grupo B: código GPL-2.0-only con código GPL-3.0 y LGPL-3.0 en los paquetes de linaje Issabel (R-004, R-005, R-006, R-007)

Hechos comunes del grupo: la cabecera heredada de Issabel/Elastix dice `(GPL) Version 2 (the "License")` sin cláusula de versión posterior, así que por la regla de la cabecera esos archivos son GPL-2.0-only. Ejemplo: `tlania-agenda/modules/address_book/configs/default.conf.php:14,25` (etiqueta SPDX y texto de la cabecera). Lectura de la matriz: GPL-2.0-only con GPL-3.0, LGPL-3.0 o AGPL-3.0 es X "si es una sola obra" (`LICENSE-COMPATIBILITY-MATRIX.md` sección 4).

### R-004 tlania-framework: GPL-2.0-only, GPL-3.0-or-later y bibliotecas LGPL-3.0 en una misma petición PHP (Alto)

(a) Pregunta: ¿forman una obra combinada los archivos GPL-2.0-only del framework, los archivos GPL-3.0-or-later del Fat-Free Framework y las bibliotecas LGPL-3.0-or-later (Smarty, TCPDF) y, de ser así, cómo puede distribuirse?

(b) Evidencia:
- Declarado en `tlania-framework/NOTICE:11-13` ("GPL-2.0-only AND GPL-3.0-or-later"; "Elastix 'GPL Version 2' header are GPL-2.0-only") y `tlania-framework/debian/copyright:13-17`.
- Lado GPL-3: `tlania-framework/framework/html/pbxapi/lib/base.php:10,16,18` (texto GPL, Fat-Free Framework).
- Lado LGPL: `tlania-framework/framework/html/libs/smarty/LICENSE:5-6` ("either version 3.0 of the License, or (at your option) any later version"); `tlania-framework/framework/html/libs/tcpdf/LICENSE.TXT:6-7` ("either version 3 ... or any later version").
- Recuentos: GPL-2.0-only 211 archivos, GPL-3.0-or-later 83, LGPL 50 (registro R-004, de la ejecución en seco en `reports/license-audit/files.csv`).
- Registro: CI-004, UL-023, UL-024.

(c) Opciones: (1) tratar pbxapi (subárbol propio, punto de entrada propio) y cada biblioteca como obras con licencia separada y declarar los límites; (2) reemplazar o aislar Smarty/TCPDF detrás de una interfaz; (3) solicitar una concesión "or later" a los titulares de los archivos GPL-2.0-only (Elastix/PaloSanto, Issabel Foundation), únicos que pueden otorgarla; (4) distribuir el framework bajo una licencia agregada declarada que decida el abogado.

(d) Recomendación: la opción 1 para la documentación ahora, con un mapa de límites de bibliotecas (qué archivo PHP hace `include` de qué biblioteca) como insumo para el abogado. Razón: los hechos sobre cómo se cargan los archivos deciden el asunto; la auditoría no rastreó los includes de PHP.

(e) Hecho: identificadores por archivo; inventario de terceros en `tlania-framework/THIRD_PARTY.md`; sin cambios de etiquetas.

(f) Desbloquea: si el paquete deb del framework puede describirse con una sola licencia agregada, y la redacción de `debian/copyright`.

### R-005 phpqrcode (LGPL-3) usado desde código GPL-2.0-only (Alto)

(a) Pregunta: ¿`modules/qr_batch` de `tlania-pbx` forma una obra combinada con la biblioteca phpqrcode, de modo que una biblioteca LGPL-3.0 no pueda ser usada por código de módulo GPL-2.0-only?

(b) Evidencia: `tlania-pbx/modules/qr_batch/libs/phpqrcode/LICENSE:2` (texto v3); `.../phpqrcode/qrlib.php:14` (aviso LGPL); `.../phpqrcode/qrencode.php:7,10` ("Based on libqrencode ... LGPL 2.1"; "PHP QR Code is distributed under LGPL 3"); registro CI-005 (143 archivos GPL-2.0-only más 16 archivos de phpqrcode).

(c) Opciones: (1) aceptar el ascendente "LGPL 2.1 or later" solo si el origen confirma que el envoltorio PHP también ofrece la 2.1 (el archivo dice 3); (2) aislar la generación de QR tras un proceso separado o reemplazarla con un generador de licencia permisiva; (3) el abogado decide el límite del `include` de PHP; (4) eliminar qr_batch.

(d) Recomendación: la opción 3 y luego la opción 2 solo si el abogado dice que es una obra combinada. Razón: reemplazar un generador de QR pequeño es barato si hace falta.

(e) Hecho: se conservan el texto de licencia y los avisos; la biblioteca ya está aislada en `libs/phpqrcode`; el subdirectorio `tools` se elimina en el empaquetado (`tlania-pbx/debian/rules`, según la sección 5 de `DEBIAN-LICENSE-COMPLIANCE.md`, no reabierto aquí).

(f) Desbloquea: si `tlania-pbx` permanece en la ISO con una descripción de licencias mixtas.

### R-006 Scripts auxiliares GPL-2.0-only en paquetes etiquetados GPL-3.0-or-later (Alto)

(a) Pregunta: ¿puede distribuirse un script auxiliar separado, GPL-2.0-only, dentro de un paquete cuya declaración es GPL-3.0-or-later, si se ejecuta como programa propio (invocado mediante sudo), sin cambiarle la licencia?

(b) Evidencia:
- `tlania-firstboot/tlania-admin-passwords:16` (etiqueta SPDX GPL-2.0-only) y `:29` ("(GPL) Version 2 (the "License")"); declaración del paquete `tlania-firstboot/debian/copyright:12` (GPL-3.0-or-later).
- `tlania-prosody-auth/setup/usr/share/tlania/privileged/prosodygroup:15` y `:27` (misma redacción); `tlania-prosody-auth/debian/copyright` (GPL-3.0-or-later para el paquete).
- Registro: CI-006, CI-007, UL-007, UL-008; fila de la sección 5 de la matriz "script GPL-2.0-only en un paquete GPL-3.0-or-later".

(c) Opciones: (1) un párrafo separado en `debian/copyright` y una frase en NOTICE que declare que el archivo sigue siendo GPL-2.0-only; (2) dejarlo como está, si el abogado concuerda en que es "mera agregación"; (3) pedir a los titulares de Issabel la concesión or-later; (4) reescribir el script auxiliar (obra propia, cabecera nueva).

(d) Recomendación: la opción 1, porque no cambia nada en el archivo y hace explícito el ámbito.

(e) Hecho: archivos sin tocar; la auditoría no editó NOTICE ni el párrafo de `debian/copyright` (R-022 los lista).

(f) Desbloquea: párrafos correctos para dos paquetes.

### R-007 Redacción de la cabecera heredada "GPL Version 2" y etiquetas de README del lado equivocado (Alto)

(a) Pregunta: ¿la frase heredada "subject to the General Public License (GPL) Version 2" concede GPL-2.0-only (sin opción de versión posterior), como decidió el propietario con la regla de la cabecera, o podría leerse de otro modo?

(b) Evidencia: texto de la cabecera en `tlania-agenda/modules/address_book/configs/default.conf.php:25` y equivalentes en agenda, control-panel, endpointconfig2, extras, my_extension, email_admin, pbx, reports, security, system, storage, framework; etiquetas de README "GPLv2 o posterior" (`tlania-packetbl` y `tlania-portknock` todavía, según R-007/R-023; los demás ya corregidos); registro UL-001..UL-005, UL-023, UL-025..UL-030; `NOTICE:11-12` de cada repositorio.

(c) Opciones: (1) el abogado confirma GPL-2.0-only; (2) el abogado la lee como "GPL v2" genérica y recomienda preguntar a los titulares; (3) mantener la versión como NOASSERTION para estos archivos.

(d) Recomendación: la opción 1; cualquier lectura más amplia ampliaría una concesión que los titulares no escribieron (regla de no convertir licencias). Una confirmación no cuesta nada.

(e) Hecho: se registró la regla de la cabecera; los README que decían "or later" para estos repositorios se corrigieron salvo donde lo indica R-023.

(f) Desbloquea: el identificador de unos 346 archivos con cabecera (`LICENSE-COMPATIBILITY-MATRIX.md` sección 3) y la base de todas las conclusiones del Grupo B.

---

## 3. Grupo C: PHP-3.0, Apache-2.0 y bibliotecas de terceros dentro de árboles GPL (R-019, R-020, R-027)

### R-019 Archivos PEAR PHP-3.0 en tlaniaPBX (Medio)

(a) Pregunta: ¿pueden distribuirse archivos PEAR bajo la PHP License 3.0 (DB, XML_Serializer/XML_Unserializer, XML_Parser) como archivos con licencia separada en un paquete que por lo demás es GPL-2.0-or-later y GPL-3.0-or-later, y afecta al producto la restricción de nombre de la PHP License?

(b) Evidencia: `tlaniaPBX/framework/amp_conf/htdocs/admin/libraries/pear/DB.php:12-13` y `tlaniaPBX/core/XML_Unserializer.php:13-14` (referencian `php.net/license/3_0.txt`); `tlaniaPBX/debian/copyright:87,833` (License: PHP-3.0); `tlania-distro/reports/license-audit/third-party-inventory.csv`; nota de la sección 4 de la matriz (PHP-3.0 con GPL es X como una sola obra).

(c) Opciones: (1) conservarlos sin modificar con sus avisos como archivos separados (estado actual); (2) reemplazarlos por una capa de base de datos o XML compatible con la GPL; (3) obtener la postura del proyecto PEAR. (d) Recomendación: la opción 1 y un dictamen del abogado; reemplazar solo si el abogado dice que el include forma una sola obra, ya que DB.php es la capa central de base de datos (cambio grande). (e) Hecho: archivos sin modificar; texto en `debian/copyright`. (f) Desbloquea: si tlaniaPBX necesita un párrafo dividido y una declaración.

### R-020 Paquetes Apache-2.0 de pdfmake/Roboto en repositorios GPL-2.0-only (Medio)

(a) Pregunta: ¿el sistema de archivos virtual de pdfmake con fuentes Roboto (Apache-2.0) que corre en el navegador, servido por HTTP, es una obra separada del código de servidor GPL-2.0-only?

(b) Evidencia: `tlania-pbx/modules/monitoring/themes/default/js/vfs_fonts.LICENSE.txt:1-3` (texto Apache) y `.../2_vfs_fonts.js`; `tlania-reports/modules/graphic_report/themes/default/js/vfs_fonts.LICENSE.txt` y `.../vfs_fonts.js`; `tlania-reports/modules/channelusage/themes/default/js/vfs_fonts.js`; `tlania-reports/LICENSES/Apache-2.0.txt`; `tlania-agenda/LICENSES/Apache-2.0.txt` (en esta revisión no se localizó el archivo de agenda que realmente contiene código Apache: lo proporcionará el responsable de la auditoría); fila de la sección 5 de la matriz "Apache-2.0 en un repositorio GPL-2.0-only".

(c) Opciones: (1) aceptarlo como obra separada del lado del navegador, conservando texto y NOTICE; (2) reemplazar el paquete por una compilación sin fuentes o con otra licencia; (3) eliminar la exportación a PDF de esos módulos. (d) Recomendación: la opción 1 más la confirmación del abogado; la postura de la FSF de que Apache-2.0 es incompatible con GPL-2.0-only se refiere a una sola obra combinada. (e) Hecho: se incluye el texto de licencia; fila de la matriz. (f) Desbloquea: la redacción de NOTICE para tres repositorios.

### R-027 Bibliotecas externas de concesión poco clara (email_admin) y la excepción de enlace de asterisk (Medio)

(a) Pregunta: ¿qué licencia rige `sieve-php.lib.php` (que dice solo "GNU General Public License") y se manejan correctamente la excepción de enlace de Asterisk y el enlace con OpenSSL desde Debian?

(b) Evidencia: `tlania-email_admin/setup/usr/share/tlania/libs/email/sieve-php.lib.php:6-8`; `.../cyradm.php:11-12`; `tlania-email_admin/debian/copyright:19,28` (párrafos y comentarios); `tlania-asterisk/debian/copyright:13,18-21,56` (excepción, "Asterisk is distributed under the GNU GPL version 2 with the exceptions"); `tlania-asterisk/NOTICE`; registro CI-008, CI-011, UL-032, F09.

(c) Opciones: para sieve-php: (1) conservarlo como GPL (versión sin especificar), con la versión como NOASSERTION; (2) identificar la versión del origen y su licencia; (3) reemplazarlo. Para Asterisk: (1) conservar el texto de la excepción textualmente y listar las bibliotecas enlazadas; (2) análisis del abogado de OpenSSL (paquete de Debian 13) frente a GPL-2.0-only con la excepción de Asterisk. (d) Recomendación: aplicar ahora ambas opciones "conservar"; la (2) para sieve-php es una verificación rápida del origen por el propietario. (e) Hecho: los párrafos preservan los avisos; no se añadió cabecera a los archivos de asterisk (ningún archivo tiene cabecera, UL-032). (f) Desbloquea: el párrafo del paquete Asterisk y las cuestiones de elegibilidad para el archivo de Debian del Grupo G.

---

## 4. Grupo D: archivos sin aviso, contradicciones y decisiones tomadas por el propietario (R-008, R-009, R-010)

### R-008 Los 532 archivos originales de Tlania sin cabecera (Alto; estado en el registro: Cerrado, quedan marcas legales)

(a) Pregunta: ¿es aceptable que los archivos nuevos de Tlania dentro de un repositorio que contiene código GPL-2.0-only lleven GPL-2.0-or-later, que los archivos heredados sin aviso tomen la concesión del README del origen "GPLv2 or Later" como GPL-2.0-or-later con el titular "Issabel Foundation and contributors" mediante la asignación en `REUSE.toml`, y que se hayan reescrito los textos descriptivos del fixture `asterisk.sql` para eliminar texto derivado?

(b) Evidencia: las decisiones de la auditoría de licencias sobre los archivos originales de Tlania, sobre los archivos heredados y sobre la reescritura del fixture; `reports/license-audit/originality-verdicts.csv` (531 veredictos con la evidencia), `reports/license-audit/unclear-resolution.csv` (142 revisados archivo por archivo); el cambio del fixture es un commit en `tlania-system` (archivo reescrito `tests/fixtures/issabel5/asterisk.sql`); el `REUSE.toml` de cada repositorio.

(c) Opciones: (1) aceptar las decisiones del propietario tal como están documentadas; (2) el abogado aconseja otro identificador para los archivos nuevos (por ejemplo, GPL-3.0-or-later no puede combinarse con la obra GPL-2.0-only, así que las alternativas son GPL-2.0-only o dejar la licencia a nivel de repositorio); (3) pedir al origen la confirmación de la concesión del README para los archivos heredados; (4) eliminar o reescribir los archivos cuyo origen es solo "heredado, sin evidencia".

(d) Recomendación: la opción 1 con una solicitud de confirmación al origen sobre la concesión del README (opción 3), porque una frase de README es evidencia más débil que un aviso en el archivo y la asignación está en `REUSE.toml`, no en los archivos, por lo que es reversible.

(e) Hecho: 466 archivos con cabecera; 64 de 65 asignados por `REUSE.toml`; el último archivo se resolvió con la reescritura del fixture; `unclear-resolution.csv` conserva la evidencia por archivo; ningún archivo perdió un aviso original.

(f) Desbloquea: la eliminación de la familia de marcadores "needs-license-decision" en 15 repositorios.

### R-009 Archivos masivos sin cabecera (Alto)

(a) Pregunta: para los archivos de texto versionados que no llevan cabecera de licencia o solo una línea de copyright (2,930 archivos de clase L en `files.csv`), ¿puede el proyecto no afirmar nada (NOASSERTION) y apoyarse en declaraciones a nivel de repositorio, o debe el propietario obtener primero la procedencia?

(b) Evidencia: `reports/license-audit/files.csv` (categoría L); `unresolved-licenses.csv` UL-022, UL-035..UL-046 (recuentos por repositorio); tlaniaPBX: 395 archivos solo con línea de copyright y 904 sin cabecera (UL-022).

(c) Opciones: (1) mantener NOASSERTION con el marcador `LicenseRef-Tlania-Unresolved` (actual); (2) procedencia por directorio mediante el historial de git y comparación con el origen, como se hizo para los archivos originales de Tlania; (3) aceptar por escrito la declaración a nivel de repositorio como declaración de concesión del propietario (solo de sus propios archivos). (d) Recomendación: la opción 2 para los directorios más grandes y entretanto la opción 1. (e) Hecho: texto del marcador `LicenseRef-Tlania-Unresolved` y registro de incidentes. (f) Desbloquea: una declaración de publicación defendible por repositorio.

### R-010 Archivos de clase M: la cabecera contradice otra evidencia (Alto)

(a) Pregunta: para los 29 archivos de clase M de tlaniaPBX, ¿qué declaración prevalece: la cabecera del archivo o los metadatos del módulo y el LICENSE?

(b) Evidencia: `reports/license-audit/files.csv` (filas con categoría M; 29 filas contadas el 2026-11-28); UL-013..UL-016 relacionados (LICENSE del core y de módulos frente a las cabeceras: `tlaniaPBX/core/LICENSE:2` v3 frente a `core/etc/http.conf` y `rtp.conf` "or later" en las líneas 11-12; `customcontexts/LICENSE:2`, `queues/LICENSE:2`, `superfecta/LICENSE:2` v2 frente a cabeceras "any later version").

(c) Opciones: (1) rige el texto de la cabecera (práctica actual; gana la cabecera más generosa "or later" porque es la concesión del titular en el archivo); (2) obtener la confirmación del titular; (3) el abogado decide por archivo. (d) Recomendación: la opción 1 documentada y la opción 3 para los 29. (e) Hecho: ninguna licencia automática. (f) Desbloquea: se cierra la lista de la clase M.

---

## 5. Grupo E: medios, mascota, marca y audio generado con IA (R-011, R-012, R-013, R-014, R-021, R-025)

### R-011 Mascota Tania, arte de grecas, logotipo del README: sin procedencia (Alto)

(a) Pregunta: ¿con qué fundamento puede Tlania distribuir y licenciar la mascota Tania, el ornamento de greca y el logotipo del README, dado que la autoría, las herramientas (incluida cualquier IA generativa) y las fechas de creación no están documentadas, y qué licencia puede otorgar el propietario?

(b) Evidencia:
- `tlania-framework/NOTICE:17-19` ("the Tlania artwork are original work under the license of this repository").
- `tlania-framework/THIRD_PARTY.md:57-62` (imágenes de la mascota, `favicon.ico` y greca "declaradas como obra propia del titular", sin documentar autor, herramienta ni fecha; MED-01).
- Archivos: `tlania-framework/docs/images/tlania-logo.webp` (SHA-256 `ae5d289f23d2e44ade63734de1ff6013ea76ee1ea92d1e365821e388b980a651`), `.../cenefa-greca-escalonada-01.webp` (`74a7097a48e393cc84b8adacfdbd3aa4c3de0bb71c56256c9b8e82f0d65a6925`), copias idénticas en 23 repositorios (MED-01); imágenes de tema en `tlania-framework/framework/html/themes/tania/images/tania/` (`tania-avatar.webp`, `tania-hero.webp`, `tania-greca-band.png`, ...).
- MED-10: las marcas SVG de `tlania-release/src/branding/` están declaradas GPL-3.0-or-later (`tlania-release/debian/copyright:12-15`, `tlania-release/src/branding-README.md:3-4`) mientras que el mismo arte en framework está bajo "la licencia de este repositorio" (declaración GPL-2.0-only).
- Complemento: `MEDIA-LICENSE-COMPLIANCE.md` sección "Logotipos de Tlania, mascota Tania y arte decorativo"; `media-inventory.csv`.

(c) Opciones: (1) el propietario declara la autoría y otorga una licencia (GPL-3.0-or-later como el código; CC-BY-SA-4.0; CC-BY-4.0; o todos los derechos reservados con una política de permisos); (2) si se usó IA generativa, el abogado aconseja sobre la protegibilidad y los términos de la herramienta, y luego se elige la concesión; (3) reemplazar el arte por arte de origen documentado; (4) retirarlo de los paquetes.

(d) Recomendación: completar primero `ASSET-PROVENANCE-DECLARATION.md` (hechos que solo el propietario conoce). Si el arte se va a reservar, no usar GPL para la mascota y el logotipo; mantener GPL en el código y publicar la política de marca (R-012). Razón: una concesión GPL permite a cualquiera modificar y redistribuir el arte, lo que choca con el control de la marca.

(e) Hecho: inventario, incidentes MED-01 y MED-10, plantilla de declaración, ningún activo editado; no se asignó licencia por defecto a ningún medio.

(f) Desbloquea: la asignación de licencia para unas 36 imágenes de temas, 15 archivos de greca, 46 copias del README y 4 divisores (tabla resumen de `MEDIA-LICENSE-COMPLIANCE.md`).

### R-012 Sin política de marca (Alto)

(a) Pregunta: ¿qué reglas de uso de marca deben aplicarse a los nombres Tlania, Tlania PBX, Tania y al logotipo, y basta una política sin registro de marca?

(b) Evidencia: `tlania-distro/LEGAL.md` (sección «Marcas») ("Marcas": solo marcas de terceros y no afiliación); `docs/legal/MEDIA-LICENSE-COMPLIANCE.md` sección "Uso de marca" (MED-02).

(c) Opciones: publicar `TRADEMARK-POLICY-DRAFT.md` tal como está; editarlo; no publicarlo y apoyarse en los términos de la GPL; registrar las marcas (no se asume). (d) Recomendación: el abogado revisa el borrador, el propietario lo aprueba y luego se publica en `LEGAL.md` y en el README. (e) Hecho: borrador escrito, sin vigencia. (f) Desbloquea: la elección de concesión de R-011 y las reglas de nombres para derivados.

### R-013 Juego de voz en español generado con ElevenLabs (Alto)

(a) Pregunta: ¿los términos vigentes cuando se generó el audio permiten la redistribución comercial y el sublicenciamiento del resultado bajo CC-BY-SA-3.0, y están debidamente documentados el origen de la voz (de catálogo, diseñada o clonada) y el consentimiento?

(b) Evidencia: `tlania-sounds-es-mx/debian/copyright:11-22` (Files: * CC-BY-SA-3.0; comentario: "speech generated with ElevenLabs text to speech (model eleven_v4) from the project's own voice"; "confirmed by the project owner, 2026-11-23"); `tlania-sounds-es-mx/README.md:71-75,94-95`; `tlania-sounds-es-mx/debian/changelog:3-5`; `tlania-sounds-es-mx/debian/control:23,39` ("recorded with the voice of Tania"); `tlania-distro/docs/manual/15-limites-conocidos.md:15`; hashes fijados de la publicación `tlania-sounds-es-mx/sources/tlania-sounds-es-mx.sha256`; la publicación es privada (`tlania-sounds-es-mx/sources/get-orig.sh:20`). Generador e inventarios fuera de los 23 repositorios: `~/github/APBX/scripts/generar_voces.py`, `~/github/APBX/voces-es/inventario-core-24.csv`, `inventario-extra-24.csv` (existen; su contenido no se volvió a auditar aquí, ver la sección 5.1 de `MEDIA-LICENSE-COMPLIANCE.md`). No se guarda plan, versión de los términos, factura ni registro del origen de la voz.

(c) Opciones: (1) el propietario aporta una captura con fecha de los términos, prueba del plan y evidencia del origen de la voz; el abogado confirma que CC-BY-SA-3.0 está permitida; (2) cambiar la licencia del audio por otra que los términos permitan; (3) volver a grabar o regenerar con derechos documentados; (4) retirar el audio de la ISO.

(d) Recomendación: la opción 1 usando la sección de ElevenLabs de `ASSET-PROVENANCE-DECLARATION.md`; mantener la GPL fuera del audio. Razón: la declaración le cuesta minutos al propietario y decide si la reclamación de share-alike puede sostenerse.

(e) Hecho: se documentó la separación de ámbitos (empaquetado GPL frente a audio CC-BY-SA); hashes SHA-256 fijados; el texto de control "recorded" frente a "generated" está señalado en F04 pero no se cambió.

(f) Desbloquea: la declaración sobre la licencia del audio, la redacción de `debian/control` y la inclusión del juego en la ISO.

### R-014 Audio sin crédito ni licencia: 108 avisos (tlaniaPBX) y 3 WAV de música (tlania-pbx) (Alto)

(a) Pregunta: ¿pueden redistribuirse estas grabaciones, dado que no tienen crédito ni licencia y que hay el precedente de que las pistas de FreePlay Music se eliminaron porque su licencia era solo para Asterisk?

(b) Evidencia: `tlaniaPBX/core/sounds`, `dictate`, `directory`, `ivr`, `pbdirectory`, `speeddial`, `framework/amp_conf/sounds` (MED-06); `tlania-pbx/setup/asterisk/moh/` tres WAV: `do_tlania_dream_of_electric_sheep.wav`, `la_terminal.wav`, `little_tlania.wav`; `tlania-pbx/debian/changelog` (eliminación de FreePlay) y `tlania-distro/LEGAL.md` (lista de componentes eliminados, alrededor de las líneas 90-110); MED-06, MED-07.

(c) Opciones: (1) evidencia de procedencia del origen FreePBX/Issabel; (2) el propietario declara grabaciones propias; (3) reemplazar por los avisos CC-BY-SA de Asterisk; (4) eliminar. (d) Recomendación: la opción 2 para los tres WAV con nombre de Tlania (el propietario lo sabe), y la opción 1 y luego la 3 para los avisos. (e) Hecho: solo inventario. (f) Desbloquea: la lista de medios de la ISO.

### R-021 Audio CC-BY-SA junto a un LICENSE raíz GPLv2 (Medio)

(a) Pregunta: ¿basta la declaración de ámbitos (GPL-2.0-only para el empaquetado, CC-BY-SA-3.0 para el audio) dado un `LICENSE` raíz con texto GPL v2?
(b) Evidencia: `tlania-sounds-es-mx/LICENSE`, `NOTICE`, `README.md:71-75`, `debian/copyright:11,23,31`; CI-010, MED-04, MED-05, UL-031.
(c) Opciones: (1) texto de ámbito por conjunto de archivos más LICENSE/CREDITS dentro de los tarballs de audio; (2) renombrar el archivo de licencia raíz; (3) revisión del abogado. (d) Recomendación: la opción 1 con lectura del abogado. (e) Hecho: ámbitos documentados en `debian/copyright` y en el README. (f) Desbloquea: los créditos de la próxima publicación de audio.

### R-025 Unas 2,500 imágenes ráster heredadas, archivos probables de Silk Icon y doble licencia del branding (Medio)

(a) Pregunta: ¿basta una declaración general de que las imágenes de interfaz heredadas provienen de las distribuciones Issabel/Elastix?, y ¿los archivos que coinciden con el Silk Icon Set (CC-BY-2.5) necesitan atribución?
(b) Evidencia: `tlaniaPBX/framework/README.md:34` (atribución del Silk Icon Set CC-BY-2.5); archivos con nombres de Silk en `tlania-framework/framework/html/images/` (p. ej. `user_add.png`, `telephone_key.png`); `tlania-release/debian/copyright:12-15`; MED-08, MED-10, MED-12.
(c) Opciones: (1) comparación de sumas de verificación con Silk 1.3 y luego atribución; (2) aceptar por escrito la declaración general; (3) reemplazar. (d) Recomendación: la opción 1 (barata, sin conexión una vez que se tenga el archivo de Silk) y luego la 2 para el resto. (e) Hecho: inventario. (f) Desbloquea: las líneas de atribución en `debian/copyright` y NOTICE.

---

## 6. Grupo F: obligaciones de código fuente de la ISO, firmware y avisos (R-015, R-016, R-026)

### R-015 La ISO no incluye código fuente; la oferta escrita está fuera de la ISO (Alto)

(a) Pregunta: ¿basta, para la sección 3 de la GPLv2 y la sección 6 de la GPLv3, una oferta escrita para los binarios de Debian (válida por tres años) publicada en `LEGAL.md` y enlazada a fuentes de terceros, pero no almacenada en la ISO, cuando la ISO se distribuye como medio físico o descargado?

(b) Evidencia: `tlania-distro/LEGAL.md` (sección «Oferta de código fuente») (el texto de la oferta está en esa sección); `tlania-distro/iso/sources-list.sh` (comentario de cabecera) (la cabecera dice que la oferta no es parte de SOURCES.md); la lista de archivos de la raíz de la ISO `tlania-distro/iso/build-iso.sh` (función `do_iso()`, arreglo `top`) (`/tlania /LICENSE /NOTICE /SOURCES.md /packages.tsv /netinst-packages.tsv`, sin oferta ni código fuente); `tlania-distro/iso/build-iso.sh` (función `do_iso()`) copia LICENSE, NOTICE y los archivos TSV; `tlania-distro/iso/sources-list.sh` (rama de origen del programa awk) (las filas de Debian apuntan a sources.debian.org y snapshot.debian.org); `docs/release/repository.md` (sección «Cambio de canal») (`deb-src` deshabilitado por defecto, según la auditoría; archivo no reabierto aquí); G1, G2, G3.

(c) Opciones: (1) incluir el texto de la oferta (inglés más español) en la ISO y en `SOURCES.md`; (2) enviar una ISO de código fuente o un conjunto de tarballs de código fuente por paquete para las versiones exactas; (3) ambas; (4) apoyarse en el acceso por red (6(d)) con acceso equivalente documentado. Ver `ISO-SOURCE-OFFER-DRAFT.md`.

(d) Recomendación: la opción 3 en dos pasos: primero incluir la oferta (pequeño, en `iso/build-iso.sh`) y luego conservar un conjunto de código fuente por versión. Razón: el texto de la oferta debe estar donde está el binario; los archivos de terceros no están bajo el control del proyecto.

(e) Hecho: el texto de la oferta existe en `LEGAL.md`; SOURCES.md asigna cada binario a su paquete fuente y versión; la compilación está fijada a snapshot.debian.org (`iso/lib/iso-build.sh:114-120,132-141`); la auditoría no compiló ni cambió nada.

(f) Desbloquea: la publicación de cualquier ISO o candidata de publicación.

### R-016 Firmware de fabricantes y binarios de teléfonos bajo una GPL-2.0-only general (Alto)

(a) Pregunta: ¿cuáles son los términos de redistribución del firmware y los binarios de `tlania-endpointconfig2/setup/tftpboot/`, y pueden listarse como GPL-2.0-only?

(b) Evidencia: `tlania-endpointconfig2/debian/copyright:12` (Files: *, párrafo general); `tlania-endpointconfig2/debian/rules:20-22` (instala `setup/tftpboot/` y descomprime `P0S3-08-8-00.zip`); 16 archivos versionados en `setup/tftpboot/` (`P0S3-08-8-00.zip`, `P0S3-08-4-00.loads`, `P0S3-08-4-00.sb2`, `F0V00X600000.cfg`, `merlin2.pcm`, `RINGLIST.DAT`, `backgrounds/`...); F01 en `DEBIAN-LICENSE-COMPLIANCE.md`. Fabricante y titular: NOASSERTION (los nombres sugieren firmware de teléfonos, no verificado).

(c) Opciones: (1) el propietario o el origen identifica al fabricante y los términos; párrafo dedicado; (2) eliminarlo del paquete y que el usuario lo obtenga; (3) reemplazar con solo configuraciones generadas. (d) Recomendación: la opción 1; si no se encuentran los términos, la opción 2. Razón: un binario sin código fuente no puede ser GPL por etiqueta. (e) Hecho: solo auditoría. (f) Desbloquea: el párrafo de endpointconfig2 y su inclusión en la ISO.

### R-026 Redistribución de non-free-firmware, asignación de la netinst, licencias del SBOM, preservación de archivos de copyright (Medio)

(a) Pregunta: ¿qué avisos e inventario de licencias deben acompañar a los paquetes `non-free-firmware` de Debian y al contenido `/firmware` de la netinst en la ISO, y bastan los archivos `/usr/share/doc/*/copyright` de Debian?

(b) Evidencia: `tlania-distro/iso/lib/iso-build.sh:132-141` (Components: main non-free-firmware); `tlania-distro/iso/packages/installer-extras.list:9-10,38-39` (intel-microcode, amd64-microcode); `tlania-distro/iso/lib/iso-build.sh:544-562` (`netinst_list` escribe solo nombre, versión y arquitectura); `tlania-distro/iso/sbom.sh:74-76` (licenseConcluded, licenseDeclared y copyrightText todos NOASSERTION); no hay prueba de preservación del copyright en `tlania-distro/iso/tests/` (listadas: build_inputs, closure, iso_layout, lab_key, lists, preseed, product_version, sbom, snapshot, upgrade); G4..G7.

(c) Opciones: inventariar las licencias del firmware a partir de `/usr/share/doc/*/copyright`; añadir una verificación de cierre; incluir un archivo de avisos. Ver la sección 5 de `ISO-SOURCE-OFFER-DRAFT.md`. (d) Recomendación: inventario más verificación, porque los datos están disponibles al compilar. (e) Hecho: texto de política en `SOURCE-DISTRIBUTION-POLICY.md`; ningún script cambió. (f) Desbloquea: un inventario real de licencias por publicación.

---

## 7. Grupo G: párrafos de debian/copyright y etiquetas de paquetes (R-022, R-023, R-033)

### R-022 Las licencias de los párrafos contradicen las cabeceras de los archivos; medios bajo licencias de código (Medio)

(a) Pregunta: ¿cómo debe describir `debian/copyright` los archivos cuya cabecera difiere de la licencia del párrafo (20 archivos en 3 repositorios) y las imágenes, fuentes y audio cubiertos hoy por párrafos con licencia de código?
(b) Evidencia: F03 y F11 en `DEBIAN-LICENSE-COMPLIANCE.md`; `tlania-firstboot/tlania-admin-passwords:29` frente a `tlania-firstboot/debian/copyright:12`; 16 archivos "version 2" de tlaniaPBX frente a `tlaniaPBX/debian/copyright:17`; `tlaniaPBX/trunkbalance/agi-bin/sqltrunkbal.php:14` frente al párrafo general GPL; recuentos de medios en F11 (framework, 1,196 imágenes bajo el párrafo de código).
(c) Opciones: acotar los patrones de `Files:` y dividir los párrafos de medios hacia `NOASSERTION` o su propia licencia; dejar el párrafo general con una salvedad. (d) Recomendación: dividir los párrafos después de que el abogado responda los Grupos A y B. (e) Hecho: solo auditoría. (f) Desbloquea: archivos de copyright con calidad para el archivo de Debian.

### R-023 README, NOTICE y LICENSE no coinciden (Medio; algunos puntos requieren al abogado)
(a) Pregunta: ¿qué texto declara la licencia de un paquete sin cabeceras (config_helpers, firstboot, prosody-auth, geoip, portknock, packetbl, sounds-es-mx) y puede declararse "GPL-3.0-or-later" sobre archivos que no llevan aviso? (b) Evidencia: `tlania-config_helpers/debian/copyright:10`, `tlania-firstboot/debian/copyright:12`, líneas 76-80 del README (config_helpers), 80 (firstboot), 77 (prosody-auth) según F03/F06; `tlania-packetbl/LICENSE:2` (v3), `tlania-packetbl/COPYING:2` (v2), `tlania-packetbl/packetbl.c:5-9`; UL-006..UL-011. (c) Opciones: declarar por archivo según la evidencia; declarar la licencia elegida por el propietario solo para sus archivos originales; dejar NOASSERTION. (d) Recomendación: solo archivos originales propios, nunca sobre texto heredado. (e) Hecho: cabeceras según la regla de la cabecera para los archivos elegibles. (f) Desbloquea: correcciones de README.

### R-033 Titulares colectivos en párrafos generales; titulares de tlaniaPBX incompletos (Bajo, marca legal F02)
(a) Pregunta: ¿bastan las líneas de titulares colectivos ("Issabel Foundation and contributors", "PaloSanto Solutions S.A.", "FreePBX 2.x authors") o deben listarse los titulares individuales nombrados en las cabeceras (Digium, Sangoma, Bandwidth.com, Mikael Carlsson, PostMet, Asternic y otros)? (b) Evidencia: `tlaniaPBX/debian/copyright:17-34` (titulares listados: Digium, Sangoma, Bandwidth.com, Astrogen, PostMet, Asternic, Mikael Carlsson, Coalescent, John Fawcett, Luke Morton, WeBRainstorm, Igor Okunev, Magnus Ullberg); F02 (los recuentos por nombre están en `DEBIAN-LICENSE-COMPLIANCE.md`). Nota: ahora se listan más titulares de los que F02 registró, por lo que F02 debe volver a ejecutarse. (c) Opciones: completar solo a partir de las cabeceras; mantener lo colectivo con una cláusula "y otros colaboradores". (d) Recomendación: completar a partir de las cabeceras, nunca inventar. (e) Hecho: las líneas anteriores. (f) Desbloquea: la lista final de titulares.

---

## 8. Lista de preguntas para el abogado (una página)

1. digium_phones (R-001): cuatro declaraciones (cabecera GPL v2, texto estándar de Affero, module.xml GPLv2, LICENSE v3); cuál rige y si puede distribuirse como GPL-2.0-only.
2. Archivos GPL-2.0-only con código GPL-3/AGPL en tlaniaPBX (R-002, R-003): obras separadas o una sola obra; si una concesión por referencia al archivo LICENSE basta para los módulos AGPL, y si "AGPL-3.0-only" es la lectura correcta para iaxsettings y managersettings.
3. Combinación del framework (R-004): si las bibliotecas GPL-2.0-only, GPL-3.0-or-later y LGPL-3.0 (Smarty, TCPDF) son una sola obra.
4. phpqrcode (R-005): LGPL-3 bajo código de módulo GPL-2.0-only.
5. Scripts auxiliares GPL-2.0-only en paquetes v3 (R-006): redacción del párrafo y de NOTICE.
6. Cabecera "(GPL) Version 2" (R-007): confirmar GPL-2.0-only.
7. Decisiones sobre archivos originales de Tlania y heredados (R-008): GPL-2.0-or-later para archivos de originalidad verificada; concesión del README para archivos heredados; reescritura del fixture.
8. Archivos sin cabecera y de clase M (R-009, R-010): tratamiento aceptable.
9. PEAR PHP-3.0 (R-019) y paquetes Apache-2.0 (R-020): obras separadas; cualquier restricción de nombre.
10. Bibliotecas externas y excepción de Asterisk con OpenSSL (R-027).
11. Mascota, greca, logotipo (R-011): elección de licencia y efecto del uso de IA generativa.
12. Política de marca (R-012): revisar `TRADEMARK-POLICY-DRAFT.md`.
13. Voz de ElevenLabs (R-013): términos, sublicenciamiento bajo CC-BY-SA-3.0, consentimiento de la voz.
14. Audio sin crédito (R-014) y ámbitos CC-BY-SA frente a GPL (R-021); imágenes heredadas y Silk (R-025).
15. Suficiencia de la oferta de código fuente (R-015): validez, duración, uso comercial, acceso equivalente 6(d); revisar `ISO-SOURCE-OFFER-DRAFT.md`.
16. Firmware (R-016, R-026): términos del fabricante; avisos de non-free-firmware.
17. Párrafos de Debian (R-022, R-023, R-033): dividir los medios; listas de titulares.
18. Redacción de independencia respecto de Debian (`NOTICE:8-9`).

Acciones del propietario que preceden o acompañan al abogado: completar `ASSET-PROVENANCE-DECLARATION.md`; aprobar o editar `TRADEMARK-POLICY-DRAFT.md`; aprobar la política de distribución de código fuente (`SOURCE-DISTRIBUTION-POLICY.md` sección 4).

## 9. Índice de archivos de evidencia que se entregan

En `tlania-distro/docs/legal/`: `LEGAL-RISKS.md`, `LICENSE-COMPATIBILITY-MATRIX.md`, `MEDIA-LICENSE-COMPLIANCE.md`, `ISO-LICENSE-COMPLIANCE.md`, `SOURCE-DISTRIBUTION-POLICY.md`, `DEBIAN-LICENSE-COMPLIANCE.md`, `THIRD-PARTY.md`, `PROVENANCE.md`, `AUDIT-REPORT.md`, `LICENSE-POLICY.md`, `HEADER-STANDARD.md`; y los borradores `TRADEMARK-POLICY-DRAFT.md`, `ASSET-PROVENANCE-DECLARATION.md`, `ISO-SOURCE-OFFER-DRAFT.md`.

En `tlania-distro/reports/license-audit/`: `unresolved-licenses.csv`, `compatibility-issues.csv`, `files.csv`, `license-inventory.csv`, `third-party-inventory.csv`, `media-inventory.csv`, `iso-packages.csv`, `debian-packages.csv`, `originality-verdicts.csv`, `unclear-resolution.csv`, `inherited-derived-third-party-resolution.csv`, `copyright-inventory.csv`, `modified-files.csv`, `repositories.csv`, `SBOM.spdx`, `summary.json`, `validation-results.json`.

Decisiones del propietario: las citadas en la sección 0 y en R-008 constan en el registro de decisiones de la auditoría de licencias del proyecto, que se entregará junto con este expediente.

Por repositorio: `LICENSE`, `NOTICE`, `COPYRIGHT.md`, `REUSE.toml`, `debian/copyright`, `THIRD_PARTY.md` (donde exista) de tlaniaPBX, tlania-framework, tlania-pbx, tlania-firstboot, tlania-prosody-auth, tlania-email_admin, tlania-endpointconfig2, tlania-asterisk, tlania-sounds-es-mx, tlania-release, tlania-reports, tlania-agenda.

No verificado en esta revisión (sin red, no abierto): textos de licencia y términos de fabricantes del origen; términos de ElevenLabs; sumas de verificación del Silk Icon Set; el archivo del pie de la interfaz de administración citado por `LEGAL.md`; `docs/release/repository.md` (sección «Cambio de canal»); el archivo de agenda que contiene código Apache-2.0; si algún `include` de PHP une las bibliotecas nombradas en los Grupos A a C.

## Anexo: texto original en inglés de las opciones evaluadas

Cada pregunta de este expediente tiene un apartado "(c) Opciones" cuyo contenido ya está redactado en español en el cuerpo del documento. Las líneas siguientes son el texto original en inglés de esos apartados y se conservan literalmente porque la compuerta de licencias del repositorio (`tools/license-audit/ci/check.py`) trata toda línea que empieza con "(c)" como un aviso de copyright y no admite que se modifique ni se elimine. No aportan información adicional a la del cuerpo.

(c) Options and consequence:

(c) Options:

(c) Options: (1) accept "AGPL-3.0-only" for iaxsettings and managersettings as the conservative reading and describe the aggregate under v3 terms; (2) ask upstream (FreePBX/Schmooze lineage) which version they intended; (3) record both as NOASSERTION version "AGPL-3.0" until evidence exists.

(c) Options: (1) treat pbxapi (own subtree, own entry point) and each library as separately licensed works and state the boundaries; (2) replace or isolate Smarty/TCPDF behind an interface; (3) request an "or later" grant from holders of the GPL-2.0-only files (Elastix/PaloSanto, Issabel Foundation), who are the only ones who can give it; (4) distribute the framework under a stated aggregate license decided by counsel.

(c) Options: (1) accept the "LGPL 2.1 or later" ancestry only if upstream confirms the PHP wrapper also offers 2.1 (the file says 3); (2) isolate qr generation behind a separate process or replace with a permissively licensed generator; (3) counsel decides the PHP `include` boundary; (4) remove qr_batch.

(c) Options: (1) separate stanza in `debian/copyright` and a NOTICE sentence stating the file remains GPL-2.0-only; (2) keep as is, if counsel agrees "mere aggregation"; (3) ask the Issabel holders for or-later; (4) rewrite the helper (own work, new header).

(c) Options: (1) counsel confirms GPL-2.0-only; (2) counsel reads it as "GPL v2" generically and recommends asking the holders; (3) keep NOASSERTION version for these files.

(c) Options: (1) keep unmodified with notices as separate files (current state); (2) replace with a GPL-compatible database/XML layer; (3) obtain the PEAR project's view. (d) Recommendation: option 1 and a counsel opinion; replace only if counsel says the include forms one work, since DB.php is the core database layer (large change). (e) Done: files unmodified; text in `debian/copyright`. (f) Unlocks: whether tlaniaPBX needs a split stanza and a statement.

(c) Options: (1) accept as separate browser-side work, keep text and NOTICE; (2) replace the bundle with a font-free or differently licensed build; (3) remove the PDF export from those modules. (d) Recommendation: option 1 plus counsel confirmation; the FSF position that Apache-2.0 is incompatible with GPL-2.0-only concerns one combined work. (e) Done: license text shipped; matrix row. (f) Unlocks: NOTICE wording for three repos.

(c) Options: for sieve-php: (1) keep as GPL (version unspecified), NOASSERTION version; (2) identify the upstream release and its license; (3) replace. For Asterisk: (1) keep the exception text verbatim and list linked libraries; (2) counsel analysis of OpenSSL (Debian 13 package) against GPL-2.0-only with the Asterisk exception. (d) Recommendation: do both "keep" options now; (2) for sieve-php is a quick upstream check by the owner. (e) Done: stanzas preserve the notices; no header added to asterisk files (no file has a header, UL-032). (f) Unlocks: the Asterisk package stanza and Debian archive eligibility questions in Group G.

(c) Options: (1) accept the owner's decisions as documented; (2) counsel advises a different identifier for the new files (for example GPL-3.0-or-later cannot be combined with the GPL-2.0-only work, so the alternatives are GPL-2.0-only or leaving the repository-level license); (3) ask upstream for confirmation of the README grant for inherited files; (4) remove or rewrite files whose origin is only "inherited, no evidence".

(c) Options: (1) keep NOASSERTION with `LicenseRef-Tlania-Unresolved` placeholder (current); (2) per-directory provenance by git history and upstream comparison, as done for S20; (3) accept the repository-level declaration in writing as the owner's statement of grant (his own files only). (d) Recommendation: option 2 for the largest directories, option 1 meanwhile. (e) Done: placeholder `LicenseRef-Tlania-Unresolved` text and incident register. (f) Unlocks: a defensible per-repository publication statement.

(c) Options: (1) S19 header text controls (current practice; the more generous "or later" header wins because it is the holder's grant in the file); (2) obtain holder confirmation; (3) counsel decides per file. (d) Recommendation: option 1 documented, option 3 for the 29. (e) Done: no automatic license. (f) Unlocks: the class M list closes.

(c) Options: (1) owner declares authorship and grants a license (GPL-3.0-or-later like the code; CC-BY-SA-4.0; CC-BY-4.0; or all rights reserved with a permission policy); (2) if generative AI was used, counsel advises on protectability and terms of the tool, then choose the grant accordingly; (3) replace the artwork with documented-origin art; (4) remove it from packages.

(c) Options: publish `TRADEMARK-POLICY-DRAFT.md` as is; edit it; do not publish and rely on GPL terms; register marks (not assumed). (d) Recommendation: counsel reviews the draft, owner approves, then publish in `LEGAL.md` and README. (e) Done: draft written, not in force. (f) Unlocks: R-011 grant choice and derivative-naming rules.

(c) Options: (1) owner supplies dated terms snapshot, plan proof and voice-origin evidence; counsel confirms CC-BY-SA-3.0 is permitted; (2) relicense the audio under a different license the terms allow; (3) re-record or regenerate with documented rights; (4) withdraw the audio from the ISO.

(c) Options: (1) provenance evidence from upstream FreePBX/Issabel; (2) owner declares own recordings; (3) replace with Asterisk CC-BY-SA prompts; (4) remove. (d) Recommendation: option 2 for the three Tlania-named WAV (owner knows), option 1 then 3 for prompts. (e) Done: inventory only. (f) Unlocks: ISO media list.

(c) Options: (1) per-file-set scope text plus LICENSE/CREDITS inside the audio tarballs; (2) rename root license file; (3) counsel review. (d) Recommendation: option 1 with counsel read. (e) Done: scopes documented in `debian/copyright` and README. (f) Unlocks: next audio release credits.

(c) Options: (1) checksum comparison with Silk 1.3 then attribution; (2) accept blanket in writing; (3) replace. (d) Recommendation: option 1 (cheap, offline once the Silk archive is available) then 2 for the rest. (e) Done: inventory. (f) Unlocks: attribution lines in `debian/copyright`/NOTICE.

(c) Options: (1) embed the offer text (English plus Spanish) in the ISO and in `SOURCES.md`; (2) ship a source ISO or per-package source tarball set for the exact versions; (3) both; (4) rely on network access (6(d)) with documented equal access. See `ISO-SOURCE-OFFER-DRAFT.md`.

(c) Options: (1) owner/upstream identifies vendor and terms; dedicated stanza; (2) remove from the package and let the user fetch; (3) replace with generated configs only. (d) Recommendation: option 1; if terms are not found, option 2. Reason: a binary with no source cannot be GPL by label. (e) Done: audit only. (f) Unlocks: endpointconfig2 stanza and ISO inclusion.

(c) Options: inventory firmware licenses from `/usr/share/doc/*/copyright`; add a closure check; ship a notices file. See `ISO-SOURCE-OFFER-DRAFT.md` section 5. (d) Recommendation: inventory plus check, because the data is available at build time. (e) Done: policy text in `SOURCE-DISTRIBUTION-POLICY.md`; no script changed. (f) Unlocks: a real per-release license inventory.

(c) Options: narrow `Files:` globs and split media stanzas to `NOASSERTION`/own license; leave blanket with disclaimer. (d) Recommendation: split stanzas after counsel answers Groups A and B. (e) Done: audit only. (f) Unlocks: Debian-archive-grade copyright files.
