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

Texto de decisión de la sección 13.4 adoptado por D-A, literal:

> Decisión (extensión de R-008): los archivos de texto heredados de un repositorio de IssabelFoundation que no llevan aviso propio se anotan en `REUSE.toml` como `GPL-2.0-or-later`, titular «Issabel Foundation and contributors» (y además el titular de Tlania cuando el historial muestre una modificación sustantiva de Tlania), con base en la sección License del README de su repositorio de origen («GPLv2 or Later», commit citado en la tabla 13.4). Se aplica a tlania-agenda, config_helpers, email_admin, endpointconfig2, firstboot, framework, my_extension, pbx, portknock, prosody-auth, reports, security, storage y system. No se aplica a medios (imágenes, audio, tipografías), a archivos que el origen tomó de terceros, ni a tlania-packetbl, tlania-geoip y tlania-control-panel, que no tienen esa concesión. Es una conclusión de ingeniería sujeta a revisión legal y reversible, porque vive en `REUSE.toml`.

D-C amplía esa regla a los medios heredados («Misma regla que el texto»); la frase «No se aplica a medios» del texto de 13.4 queda sustituida por D-C para los medios.

Criterios de aplicación:

- Heredado: el archivo tiene un commit de un autor que no es de Tlania, o su contenido es idéntico a un archivo de cualquier commit del origen, o su ruta existió en el origen (con el nombre de marca del origen), o su texto se parece (similitud >= 0.6) a un archivo del origen con el mismo nombre, o el origen tiene un archivo con el mismo nombre del que el de Tlania deriva.
- Titular de Tlania en D-A: se agrega cuando el archivo no es idéntico a ninguno del origen y Tlania tiene commits en él; los años salen de esos commits. Los idénticos llevan solo el titular del origen.
- Exclusiones de D-A y D-C (conservan el marcador y se informan): archivos que el origen tomó de terceros (por ejemplo FullCalendar, DataTables, facebox, jQuery UI, Chosen, sprites de banderas, el icono del Silk Icon Set, scripts AGI comunitarios, el ejemplo de configuración de vsftpd), firmware y archivos de fabricantes de teléfonos (R-016), la música en espera sin crédito (R-014) y los repositorios sin la concesión en el README del origen (tlania-packetbl, tlania-geoip, tlania-control-panel).
- D-B no se aplica a archivos de terceros que Tlania agregó (por ejemplo, los iconos derivados de Font Awesome de `docs/images/icons` de tlania-distro) ni a capturas de contenido del origen.

