# Política de licencias

No es asesoría legal. Regla operativa para asignar y conservar licencias.

## 1. Regla de decisión

Decisión confirmada: el mantenedor delegó la elección ("decide cual es lo mas adecuado para cabecera"). Fundamento: el aviso de cada archivo es la concesión (sección 9 de la GPL y la convención REUSE); una etiqueta a nivel de repositorio no puede ampliar ni restringir una concesión que el titular de los derechos escribió en el archivo. El texto de la cabecera propia de cada archivo decide la licencia de ese archivo. Las etiquetas de LICENSE, NOTICE, README y
`debian/copyright` nunca prevalecen sobre una cabecera.

| La cabecera dice | SPDX a registrar | Clase |
|---|---|---|
| "version 2 ... or (at your option) any later version" | `GPL-2.0-or-later` | B/C según el origen |
| "version 2" sin cláusula de versión posterior (por ejemplo, Issabel "GPL Version 2 ... may not use this file except in compliance") | `GPL-2.0-only` | B |
| "version 3 ... or later" | `GPL-3.0-or-later` | B/C |
| Otra licencia explícita (LGPL, AGPL, MIT, BSD, OFL, CC) | esa licencia, con su identificador literal | por archivo |
| Sin cabecera o sin declaración de licencia | ninguna asignada | L (desconocida) |
| La cabecera contradice a LICENSE/NOTICE/README u otra cabecera de la misma unidad | ninguna asignada | M (incidente) |

Notas:
- Los archivos de clase L y M no reciben licencia automática. Pasan al registro de incidentes con su evidencia (ruta:línea).
- Excepción registrada: un archivo sin cabecera (clase L) recibe licencia en `REUSE.toml` solo cuando una decisión del propietario de la sección 6 lo cubre y se cumplen sus condiciones, con la evidencia citada en el comentario de la anotación. En particular, D-B solo se aplica a un archivo después de compararlo con el historial completo del origen (contenido, ruta, nombre y similitud de texto) sin encontrar contraparte; un archivo que parece heredado pasa a D-A o D-C, o se queda sin licencia. Ninguna decisión asigna licencia por la sola ruta ni por una etiqueta del repositorio.
- Una etiqueta a nivel de repositorio (por ejemplo, NOTICE "GPL-2.0-only") es evidencia para el registro, no para la cabecera.
- Los archivos multimedia (imágenes, audio, tipografías) nunca reciben una licencia GPL de forma automática; se usa la licencia que indique su fuente o se registra un incidente. Excepción registrada: los medios heredados que cubre la decisión D-C de la sección 6.

## 2. Nunca

- Convertir una licencia (GPL-2.0-only a GPL-3.0-only, `-only` a `-or-later`, o cualquier licencia original a otra) sin autorización y fundamento legal documentado.
- Inventar una licencia o un identificador SPDX para un texto que no declara ninguno.
- Eliminar excepciones de licencia (por ejemplo, la excepción de enlazado/protocolos de Asterisk).
- Usar una etiqueta de README/NOTICE para reescribir una cabecera.

## 3. Archivos nuevos de Tlania y GPL-3.0-or-later

Los archivos nuevos e independientes de Tlania (categoría C) pueden llevar `GPL-3.0-or-later` solo cuando se cumplan todas estas condiciones:
- el archivo es obra original, no derivada de un archivo existente;
- no forma parte de una obra combinada cuya licencia rectora sea `GPL-2.0-only`, ni se enlaza con ella (GPL-2.0-only no es compatible con GPL-3.0-or-later dentro de una misma obra combinada);
- la decisión queda registrada en la matriz de compatibilidad.

En caso contrario, se usa una licencia compatible con la obra combinada y se documenta la decisión. En una obra combinada `GPL-2.0-only`, los archivos nuevos permanecen `GPL-2.0-only` (o `GPL-2.0-or-later` cuando los archivos circundantes lo permitan).

## 4. Obligaciones de conservación

- Conserve el `LICENSE`/`COPYING`, el `NOTICE`, el `THIRD_PARTY.md` y el `debian/copyright` de cada repositorio; concílielos, nunca los recree ni los reemplace.
- Conserve el bloque de cabecera original completo en cada archivo heredado, incluidos los descargos de garantía.
- Conserve los archivos LICENSE por módulo (por ejemplo, los módulos AGPL de tlaniaPBX).
- Conserve los textos de licencia del código de terceros incluido (*vendored*) junto con ese código.
- Al distribuir binarios (paquetes, ISO), el código fuente correspondiente y los textos de licencia deben estar disponibles; véase la auditoría de distribución.

## 5. Incidentes

Las contradicciones, las licencias desconocidas y los textos faltantes se registran; no se corrigen en silencio. Cada entrada incluye: repositorio, ruta:línea, evidencia, clases involucradas, acción propuesta y responsable de la decisión.

## 6. Decisiones del propietario (UL-058)

Registro de las respuestas del propietario a las preguntas cerradas de `AUDIT-REPORT.md` (secciones 13.4 y 13.6) para el incidente UL-058 (archivos bajo el marcador `LicenseRef-Tlania-Unresolved`). Fecha de las respuestas: 2026-12-04. Las respuestas se citan literalmente. Son decisiones de ingeniería del titular, sujetas a revisión legal y reversibles, porque se aplican en `REUSE.toml` y no en los archivos. `tlaniaPBX` queda fuera de estas decisiones (revisión módulo por módulo, R-010).

| Id | Grupo | Respuesta del propietario | Regla que se aplica |
|---|---|---|---|
| D-A | Texto heredado sin aviso propio (605 archivos, `AUDIT-REPORT.md` 13.4) | «Adoptar en los 14 (Recomendado)» | Se adopta el texto de decisión de la sección 13.4 (abajo): los archivos de texto heredados de un repositorio de IssabelFoundation sin aviso propio, en los 14 repositorios cuyo README de origen dice «GPLv2 or Later», se anotan como `GPL-2.0-or-later` con el titular del origen, citando el commit del README del origen |
| D-B | Archivos con historial solo de Tlania (unos 1,497, incluidos 248 de los temas tania sin contraparte en el origen) | «Licencia del repo (Recomendado)» | `REUSE.toml` les asigna la licencia del repositorio (`decided_original_license`, `GPL-2.0-or-later`, o `GPL-3.0-or-later` en los repositorios GPL-3) con el titular `Evert Daniel Romero Garrido <tlaniapbx@gmail.com>` y los años de sus commits, solo después de comprobar contra el historial del origen que no son heredados; los que parecen heredados pasan a D-A o D-C |
| D-C | Medios heredados (859 fuera de tlaniaPBX y 552 medios de los temas idénticos al origen) | «Misma regla que el texto» | `GPL-2.0-or-later` con el titular del origen, citando el README del origen, igual que D-A y con sus mismas exclusiones |
| D-D | Logotipo y cenefa de Tlania (`docs/images`, MED-01) | «Tlania, CC-BY-SA-4.0» | Titular `Evert Daniel Romero Garrido <tlaniapbx@gmail.com>`, `CC-BY-SA-4.0` (texto en `LICENSES/CC-BY-SA-4.0.txt` de cada repositorio que lo use) |
| D-E | jscalendar (DHTML Calendar de Mihai Bazon, 74 archivos de tlania-framework) | «LGPL-2.0-or-later (Recomendado)» | `LGPL-2.0-or-later` (la LGPL permite elegir cualquier versión cuando el programa no la indica); se corrige `debian/copyright` de tlania-framework, que decía `LGPL-2.1-or-later` |
| D-F | Datos de la fuente DejaVu en TCPDF (`dejavusans.z`, `dejavusans.ctg.z`) | «LicenseRef-DejaVu-Fonts (Recomendado)» | `LicenseRef-DejaVu-Fonts`, con el texto íntegro del `LICENSE` de la publicación de DejaVu en `LICENSES/LicenseRef-DejaVu-Fonts.txt` (se cita su URL) |
| D-G | Iconos derivados de Font Awesome Free (195 en `themes/*/images/tania/icons/` de tlania-framework y los de `docs/images/icons/` de tlania-distro) | «CC-BY-4.0 con atribución (Recomendado)» | `CC-BY-4.0`, titular «Fonticons, Inc.» y, por la recoloración y el emblema que agregó Tlania, `2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>`; atribución en `THIRD_PARTY.md` (o `COPYRIGHT.md`) y `debian/copyright`, texto en `LICENSES/CC-BY-4.0.txt`. Solo se aplica a los iconos cuya forma coincide con un icono de Font Awesome Free; los demás conservan el marcador |
| D-H | `tlania_logo_pattern.png` de los temas de tlania-framework (4 archivos, MED-10) | «Sí, CC-BY-SA-4.0 (Recomendado)» | `CC-BY-SA-4.0`, titular `2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>`, igual que D-D; se corrige la declaración distinta de tlania-release: el arte de `src/branding/` (SVG, PNG e ICO) pasa de `GPL-3.0-or-later` a `CC-BY-SA-4.0` (el script `render.sh` sigue `GPL-3.0-or-later`) |
| D-I | Archivos heredados sin aviso de tlania-control-panel (34), tlania-packetbl (16) y tlania-geoip (1), cuyos orígenes no tienen la concesión «GPLv2 or Later» de D-A | «Licencia del LICENSE del origen (Recomendado)» | La licencia del `LICENSE` o `COPYING` del repositorio de origen, solo si existe y concuerda con el paquete; titular del origen al estilo de D-A (y además el de Tlania cuando el archivo difiere del origen). Si el origen no tiene ese archivo, el marcador se conserva |
| E-1 | Copias modificadas de terceros sin aviso propio: `facebox.css` (tlania-system), `flags.css` (tlania-security) y `bootstrap-datetimepicker.min.js` (tlania-agenda) | «Licencia del origen (Recomendado)» | La licencia del proyecto de origen con su titular, citando la publicación de la que deriva: facebox e4e7aac, `MIT` (Chris Wanstrath); msDropdown 4.0.0, `MIT OR GPL-2.0-only` (Marghoob Suleman); smalot/bootstrap-datetimepicker cf5963a, `Apache-2.0` (Stefan Petre y autores de las mejoras, más Tlania por el parche de jQuery 3) |
| E-2 | `jquery2.javascript.js` de `backup_restore` (tlania-system): cabecera de Interface Elements (Stefan Petre) sobre código del módulo del origen | «Licencia del origen (Recomendado)» | `GPL-2.0-or-later` con el titular del origen (D-A), sin tocar la cabecera; se corrige `debian/copyright`, que decía `Expat or GPL-2.0-only` |
| E-3 | `sieve-php.lib.php` de tlania-email_admin (R-027): aviso original reescrito al portarlo; la cabecera dice «GNU Public License» y el `COPYING` de sieve-php 0.1.0 es la LGPL versión 2 | «Restaurar aviso, LGPL-2.0 (Recomendado)» | Se restituye el aviso original de sieve-php 0.1.0 byte por byte, con el bloque de Tlania del modelo 1.1 de `HEADER-STANDARD.md`, y se registra `LGPL-2.0-or-later` (titulares Dan Ellis, The SquirrelMail Project Team y Tlania) |
| E-4 | `setup/tftpboot/**` de tlania-endpointconfig2 (R-016): firmware SIP de Cisco, tono, fondos de Fanvil y Grandstream y plantillas, sin licencia | «Retirar ambos (Recomendado)» | Se retiran del repositorio y del paquete el firmware, el tono, los fondos y las plantillas que solo los nombraban; las cuatro plantillas pequeñas que quedan se reescriben como archivos de Tlania (`GPL-2.0-or-later`); el README explica cómo obtener los archivos del fabricante |
| E-5 | Música en espera de tlania-pbx (R-014, 3 archivos sin autor ni licencia) | «Reemplazar por libre (Recomendado)» | Se reemplaza por música con licencia libre verificable con los mismos nombres y formato: tres piezas de Kevin MacLeod (incompetech.com), `CC-BY-3.0`, de Wikimedia Commons; atribución en `THIRD_PARTY.md`, `debian/copyright` y `REUSE.toml` |
| E-6 | Scripts AGI de terceros de tlania-pbx (6: cinco sin aviso e `imap.agi` con «GNU Public License» sin versión) | «Retirar ambos (Recomendado)» | Se retiran los seis; ningún plan de marcado ni código los usa |
| D-A (extensión) | Los 33 archivos heredados de tlania-control-panel cuyo origen, github.com/ISSABELPBX/panel-issabel5, sí tiene «GPLv2 or Later» en su README (D-I no los resolvió) | «Sí, GPL-2.0-or-later (Recomendado)» | `GPL-2.0-or-later` con el titular del origen (y el de Tlania en los 7 que difieren del origen), citando `README.md:22` del origen (commit 25255fa). `control_panel/images/loading.gif` (facebox) queda fuera |
| E-7 | `docs/baseline/vm-2026-11/sqlite-schema.txt` de tlania-distro: volcado de los esquemas SQLite de la VM de referencia | «Reemplazar o reescribir (Recomendado)» | Se comprobó que es un volcado generado por Tlania (salida de `sqlite3 .schema` de las 20 bases de `/var/www/db`, sin texto copiado de terceros) y se registra como documentación propia de Tlania con la licencia del repositorio: `GPL-3.0-or-later`, titular `2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>` |
| E-8 | `themes/*/images/flags/en.png` de tlania-framework (4) y `datatables.uk.json` de tlania-pbx y tlania-reports (2) | «Reemplazar o reescribir (Recomendado)» | `en.png` se reemplaza, con el mismo nombre, por la bandera `flags/en.png` de languageicons (la misma imagen que `en2.png`, `GPL-2.0-or-later`); `datatables.uk.json` se reemplaza por `i18n/uk.json` oficial de DataTables/Plugins (commit 7d5b0c7), `MIT` con el titular SpryMedia Limited |

Texto de decisión de la sección 13.4 adoptado por D-A, literal:

> Decisión (extensión de R-008): los archivos de texto heredados de un repositorio de IssabelFoundation que no llevan aviso propio se anotan en `REUSE.toml` como `GPL-2.0-or-later`, titular «Issabel Foundation and contributors» (y además el titular de Tlania cuando el historial muestre una modificación sustantiva de Tlania), con base en la sección License del README de su repositorio de origen («GPLv2 or Later», commit citado en la tabla 13.4). Se aplica a tlania-agenda, config_helpers, email_admin, endpointconfig2, firstboot, framework, my_extension, pbx, portknock, prosody-auth, reports, security, storage y system. No se aplica a medios (imágenes, audio, tipografías), a archivos que el origen tomó de terceros, ni a tlania-packetbl, tlania-geoip y tlania-control-panel, que no tienen esa concesión. Es una conclusión de ingeniería sujeta a revisión legal y reversible, porque vive en `REUSE.toml`.

D-G, D-H y D-I se respondieron el mismo 2026-12-04, después de aplicar D-A a D-F; su aplicación está en `AUDIT-REPORT.md`, sección 13.9. E-1 a E-6 y la extensión de D-A se respondieron también el 2026-12-04, sobre el borrador de decisiones de los terceros que siguieron con el marcador (`AUDIT-REPORT.md`, sección 13.8); su aplicación está en la sección 13.10. E-7 y E-8 se respondieron el mismo 2026-12-04; su aplicación está en la sección 13.11.

D-C amplía esa regla a los medios heredados («Misma regla que el texto»); la frase «No se aplica a medios» del texto de 13.4 queda sustituida por D-C para los medios.

Criterios de aplicación:

- Heredado: el archivo tiene un commit de un autor que no es de Tlania, o su contenido es idéntico a un archivo de cualquier commit del origen, o su ruta existió en el origen (con el nombre de marca del origen), o su texto se parece (similitud >= 0.6) a un archivo del origen con el mismo nombre, o el origen tiene un archivo con el mismo nombre del que el de Tlania deriva.
- Titular de Tlania en D-A: se agrega cuando el archivo no es idéntico a ninguno del origen y Tlania tiene commits en él; los años salen de esos commits. Los idénticos llevan solo el titular del origen.
- Exclusiones de D-A y D-C (conservan el marcador y se informan): archivos que el origen tomó de terceros (por ejemplo FullCalendar, DataTables, facebox, jQuery UI, Chosen, sprites de banderas, el icono del Silk Icon Set, scripts AGI comunitarios, el ejemplo de configuración de vsftpd), firmware y archivos de fabricantes de teléfonos (R-016), la música en espera sin crédito (R-014) y los repositorios sin la concesión en el README del origen (tlania-packetbl, tlania-geoip, tlania-control-panel).
- D-B no se aplica a archivos de terceros que Tlania agregó (por ejemplo, los iconos derivados de Font Awesome de `docs/images/icons` de tlania-distro) ni a capturas de contenido del origen.


### 6.1 Decisiones del propietario sobre las licencias de los módulos de tlaniaPBX (UL-058 / R-010)

Respuestas del propietario del 2026-12-04 a las preguntas cerradas D1 a D7 de la revisión por módulo de tlaniaPBX (79 módulos; evidencia en `AUDIT-REPORT.md`, sección 14). Las respuestas se citan literalmente. Son decisiones de ingeniería del propietario, no un dictamen legal; donde la tabla lo dice, un abogado debe confirmarlas.

| Id | Pregunta | Respuesta del propietario | Regla que se aplica |
|---|---|---|---|
| D1 | ¿Bajo qué licencia se registra `digium_phones`? | «GPL-2.0-only (Recomendado)» | `GPL-2.0-only`, la única concesión de su autor original, Digium, Inc. («GNU General Public License Version 2»; `module.xml` dice GPLv2). El `LICENSE` GPLv3 que FreePBX agregó en 2014 no obliga al código de Digium. Cierra la pregunta de UL-018 |
| D2 | ¿Cómo se tratan los 3 PHP de Issabel Foundation 2021 en `tts` («General Public License (GPL) Version 2»)? | «Mixto (Recomendado)» | Se registran como `GPL-2.0-only`, según su cabecera, mientras la Issabel Foundation responde a la petición de una concesión «or later» |
| D3 | ¿Qué se hace con los 17 PHP GPL-2.0-only que se ejecutan junto con el framework GPL-3.0-or-later (`digium_phones` 10, `tts` 3, `accountcodepreserve`, `extensionsettings`, `phpinfo`, `php-asmanager.php`)? | «Mixto (Recomendado)» | Se reescriben o reemplazan los pequeños (`phpinfo`, `accountcodepreserve`, `extensionsettings`) y `php-asmanager.php` (por una biblioteca AMI con licencia compatible); se pide permiso «or later» a Sangoma (`digium_phones`) y a la Issabel Foundation (`tts`); mientras tanto esos módulos pasan a un paquete opcional. Un abogado debe confirmar el criterio de obra combinada en módulos PHP. Mientras tanto los 17 archivos se registran como `GPL-2.0-only` |
| D4 | ¿Puede `REUSE.toml` asignar a los archivos sin aviso la licencia del `module.xml` y del `LICENSE` de su módulo? | «Solo si coinciden (Recomendado)» | Solo a los archivos que existen también en el mismo módulo de issabelPBX `0f77edaa`, cuando el `<license>` de `module.xml` y el texto `LICENSE` concuerdan entre sí y son idénticos a los del origen. Titular `NOASSERTION`. Los demás conservan el marcador |
| D5 | ¿Qué se hace con las 108 grabaciones de voz sin licencia? | «Reemplazarlas (Recomendado)» | Se retiran y se reemplazan por grabaciones propias (tlaniapbx/tlaniaPBX#47: 100 nuevas; 8 que nadie reproduce se retiran sin reemplazo). Los metadatos de licencia van en ese mismo cambio, junto con los archivos |
| D7 | ¿«AGPLv3» sin «+» en `iaxsettings` y `managersettings` es `-only`? | «AGPL-3.0-only (Recomendado)» | `AGPL-3.0-only`. Un archivo con aviso propio conserva el suyo (las traducciones sv_SE dicen «or later») |
| D8 | ¿Bajo qué licencia se distribuyen las 100 grabaciones propias que reemplazan a las de D5 (sintetizadas con eSpeak NG a partir de textos de Tlania)? | «CC-BY-SA-4.0 (Recomendado)» | `CC-BY-SA-4.0`, titular `2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>`, en `REUSE.toml` y `debian/copyright` de tlaniaPBX, con `LICENSES/CC-BY-SA-4.0.txt`. eSpeak NG es una herramienta de generación: no se distribuye y su licencia (GPL-3.0-or-later) no se extiende a las grabaciones. Los textos (`docs/sounds/prompts.tsv`) y el generador siguen `GPL-3.0-or-later` por su cabecera |
| D4 (extensión) | ¿La extendemos a los archivos heredados cuyo único aviso es "Copyright Issabel Foundation" sin licencia? Aplicaría cuando existen en el origen de issabelPBX y su `module.xml` y su `LICENSE` dicen GPLv3 | «si extiende D4» | `GPL-3.0-or-later` para el archivo heredado que cumple todo esto: su único aviso es una o varias líneas de copyright sin licencia; su ruta existe en el mismo módulo de issabelPBX `0f77edaa`; el `<license>` de su `module.xml` y su `LICENSE` dicen GPLv3 y son idénticos a los del origen. El aviso original se conserva tal cual. No cubre los archivos sin ningún aviso de `framework`, que siguen excluidos de D4, ni los módulos cuya licencia no es GPLv3 |
| D4 (extensión a framework) | ¿Los marco como "sin resolver", como dicta la política actual, o extiende D4 también a esos tres archivos para dejarlos en GPL-3.0-or-later? (sobre `framework/amp_conf/htdocs/admin/libraries/components.class.php`, `framework/amp_conf/htdocs/admin/views/header.php` y `framework/amp_conf/htdocs/admin/views/menu.php`, sin ningún aviso en el origen) | «si extiende D4 tambien a framework» | `GPL-3.0-or-later` para esos tres archivos, que existen en issabelPBX `0f77edaa` y cuyo módulo `framework` declara `GPLv3+` en `module.xml` con el `LICENSE` GPL v3, ambos idénticos al origen. Solo esos tres: el resto de los archivos sin aviso de `framework` sigue excluido de D4 salvo nueva decisión |

D8 se preguntó después de D1 a D7, el mismo 2026-12-04, cuando ya existían las grabaciones de reemplazo.

La extensión de D4 se preguntó y se respondió el 2026-12-11, después de que tlaniapbx/tlaniaPBX#128 dejó con el marcador dos archivos cuyo único aviso es «Copyright 2022 Issabel Foundation». Su aplicación está en `AUDIT-REPORT.md`, sección 14.1. La segunda extensión, a tres archivos de `framework`, se preguntó y se respondió también el 2026-12-11; su aplicación está en la misma sección.

Aplicación en tlaniaPBX: tlaniapbx/tlaniaPBX#48 registra las decisiones por módulo (D1, D2/D3, D4, D6, D7). Cada cambio de código lleva los metadatos de licencia de los archivos que agrega o retira, para que los cambios se puedan fusionar en cualquier orden: #45 (paquetes opcionales de `tts` y `digium_phones`), #46 (reescritura de `accountcodepreserve` y `extensionsettings`, retiro de `phpinfo`), #47 (grabaciones, D5 y D8) y #49 (reemplazo de `php-asmanager.php`).

D6 (restaurar los avisos originales que alteró el renombrado) no fue una pregunta al propietario: lo exige la regla «el aviso original nunca se edita» (`HEADER-STANDARD.md`, sección 3; reglas inquebrantables de `README.md`). Se corrigió como defecto; véase `AUDIT-REPORT.md`, sección 14.
