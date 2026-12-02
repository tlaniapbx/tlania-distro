# Matriz de compatibilidad de licencias

Estado: análisis técnico de los 23 repositorios de Tlania, generado el 2026-11-28 a partir de los inventarios de `reports/license-audit/`. Es un documento de control de ingeniería. No es asesoría legal ni una certificación de cumplimiento legal; un inventario técnicamente completo no es un dictamen jurídico. Cada celda marcada `R` y cada caso de la sección 5 requiere la revisión de un asesor legal calificado antes de cualquier afirmación de publicación.

## 1. Cómo leer este documento

La compatibilidad es una propiedad de la forma en que se combinan dos obras, no de dos nombres de licencia. El mismo par de licencias puede ser aceptable como dos programas en una misma imagen y un problema como un único binario enlazado. En todo el documento se aplican dos reglas:

- Entregar dos licencias en una ISO, un paquete o un repositorio no es, por sí solo, un conflicto. Un conflicto solo puede surgir cuando una obra es derivada o combinada de la otra, o cuando no se cumplen las condiciones propias de una licencia (oferta de código fuente, avisos, compartir igual, cláusula de red).
- Que ambas licencias sean de código abierto no es, por sí solo, compatibilidad. GPL-2.0-only, Apache-2.0 y PHP-3.0 son todas de código abierto y aun así no se combinan libremente.

Las decisiones por archivo siguen la regla de licencias del proyecto (el texto de la cabecera propia del archivo decide su identificador; nada se convierte). Esta matriz nunca cambia una cabecera; indica a quienes revisan dónde una combinación requiere una decisión.

## 2. Modos de integración

| Modo | Significado | ¿La mezcla de licencias restringe al conjunto? |
|---|---|---|
| M1 Misma obra combinada | Un programa o una obra derivada: enlace estático, mismo espacio de direcciones, `include`/`require` de PHP en una misma petición, código copiado, archivo modificado | Sí. El resultado debe satisfacer todas las licencias a la vez (matriz de la sección 4). |
| M2 Biblioteca enlazada | Enlace dinámico o carga en tiempo de ejecución de una biblioteca en el programa | Normalmente sí para GPL/AGPL (la postura de la FSF es que el enlace dinámico sigue formando una sola obra); LGPL, MIT, BSD y Zlib lo permiten bajo sus propios términos. Requiere revisión caso por caso. |
| M3 Programa separado | Ejecutables distintos que se inician entre sí, con su propio proceso y su propia licencia | No. Cada programa conserva su propia licencia; solo aplican los avisos y las ofertas de código fuente de cada programa. |
| M4 IPC / protocolo de red | Sockets, tuberías, AMI, AGI, HTTP, D-Bus entre programas independientes | No por sí solo. Se convierte en M1 si las estructuras intercambiadas se comparten íntimamente o si un programa es inútil sin las partes internas del otro (revisión). La sección 13 de la AGPL agrega una obligación de código fuente por red solo al programa AGPL. |
| M5 Agregación de distribución | Varias obras independientes en un mismo medio (ISO, pool de `.deb`, repositorio) | No. "Agregado" según GPLv2 s.2 y GPLv3 s.5: las licencias de las demás obras no se extienden. Las obligaciones de código fuente de cada obra siguen aplicando. |
| M6 Dependencia de construcción | Una herramienta usada para construir (compilador, generador, arnés de pruebas) que no forma parte de la salida | No, salvo que la salida de la herramienta incruste su código (runtime, plantillas), que entonces es M1. |
| M7 Multimedia | Tipografías, imágenes, audio, iconos junto al código | El copyright del material multimedia es independiente. Una licencia GPL de código no licencia el material multimedia, y una licencia del material multimedia no obliga al código, salvo que el material se incruste en una obra combinada (por ejemplo, una tipografía compilada dentro de un binario; revisión). Nunca se asigna una licencia de código a archivos multimedia. |
| M8 Documentación | Manuales, README, páginas de manual | Obra separada. La documentación CC-BY-SA junto al código GPL normalmente es M5. La documentación incrustada como comentarios en el código sigue al código. |

## 3. Familias de licencias encontradas

Fuentes: `license-inventory.csv` (126 filas), el directorio `LICENSES/` de cada repo (20 textos distintos: AGPL-3.0-or-later, Apache-2.0, Autoconf-exception-generic, BSD-2-Clause, BSD-3-Clause, CC-BY-SA-3.0, FSFUL, GPL-2.0-only, GPL-2.0-or-later, GPL-3.0-or-later, HPND-sell-variant, ISC, LGPL-2.1-only, LGPL-3.0-only, LGPL-3.0-or-later, MIT, OFL-1.1, PHP-3.0, Zlib y `LicenseRef-Tlania-Unresolved`), `third-party-inventory.csv` (121 filas) y `media-inventory.csv` (54 filas).

| Familia | Dónde aparece (evidencia) | Cantidad en cabeceras (simulación, 23 repos) |
|---|---|--:|
| GPL-3.0-or-later | Código original de Tlania (631 cabeceras insertadas), tlania-release, config_helpers, firstboot, portknock, `pbxapi/lib` de framework (Fat-Free Framework, `framework/html/pbxapi/lib/base.php:11`) | 477 archivos decididos |
| GPL-2.0-or-later | tlaniaPBX (linaje de FreePBX), tlania-geoip, tlania-packetbl | 357 |
| GPL-2.0-only | Cabeceras "(GPL) Version 2" de Issabel/Elastix en agenda, control-panel, endpointconfig2, extras, my_extension, framework (211), pbx (143), system (348) | 346 |
| AGPL-3.0 (only y or-later) | Módulos de tlaniaPBX callforward, sipsettings, userman, iaxsettings, managersettings, digium_phones, trunkbalance | 3 cabeceras insertadas por Tlania; 10 heredadas en digium_phones |
| LGPL-2.1 / LGPL-3.0 | Smarty 5.8.5 y TCPDF 6.11.4 (`tlania-framework/framework/html/libs/`), phpqrcode en `tlania-pbx/modules/qr_batch` (16 archivos) | 50 en framework |
| MIT / Expat | jQuery 3.7.1, jQuery UI 1.14.2, Chart.js 4.6.1 (incluye @kurkle/color, "(c) 2023 Jukka Kurkela"), adaptadores de chartjs en reports | 41 en framework |
| BSD-2 / BSD-3 | Firebase PHP-JWT, Services_JSON (la cabecera dice solo "BSD"), scripts de construcción de packetbl | NOASSERTION (no se cuenta) |
| Apache-2.0 | sistema de archivos virtual de pdfmake con tipografías Roboto (`tlania-pbx/modules/monitoring/themes/default/js/vfs_fonts.LICENSE.txt`, `cdrreport` de reports), `tlania-distro/docker/tests/browser/package-lock.json` | 3 repos entregan el texto |
| MPL-2.0 | No se encontró como texto de licencia; aparece una redacción de "estilo MPL" en la cabecera heredada de Issabel ("subject to the General Public License (GPL) Version 2") y no es MPL | 0 |
| CC-BY-4.0 | Siluetas de Font Awesome Free en 65 iconos derivados por tema (`themes/tania2`, `tania3`, `ATTRIBUTION.md`) | multimedia |
| CC-BY-SA-3.0 | Sonidos y música en espera de Asterisk, pistas de música de tlaniaPBX (5), audio de tlania-sounds-es-mx | multimedia |
| OFL-1.1 | Archivos de las tipografías Inter, Space Grotesk, IBM Plex Mono, Vazirmatn y Font Awesome 4.4.0 | multimedia |
| PHP-3.0 | PEAR DB 1.12.3 (`tlaniaPBX/framework/amp_conf/htdocs/admin/libraries/pear/DB.php`), PEAR XML_Serializer/XML_Parser (`tlaniaPBX/core/XML_Unserializer.php`) | NOASSERTION (no se cuenta) |
| Zlib | `tlania-pbx/LICENSES/Zlib.txt` | 1 repo |
| ISC | `tlania-geoip/setup/src/geoip-csv-to-dat.cpp` | 1 |
| Otras / personalizadas | Excepción de Autoconf (`config.guess` de packetbl), FSFUL, HPND-sell-variant, Bitstream-Vera (tipografías DejaVu en TCPDF), TU-Berlin-1.0 (Asterisk), blobs de non-free-firmware de Debian, `LicenseRef-Tlania-Unresolved` para archivos sin licencia determinable | véanse los registros |

8,379 de los 9,566 archivos analizados no llevan ninguna licencia en su cabecera (categorías E multimedia, G textos legales, L desconocidos, etc.); a estos no se les asigna una licencia.

## 4. Matriz: misma obra combinada (modo M1)

Leyenda: `C` compatible en una misma obra combinada (existe una distribución que satisface ambas; la licencia resultante del conjunto está en las notas siguientes). `X` incompatible en la misma obra (ninguna distribución del conjunto satisface ambos textos, o solo lo hace incumpliendo uno de ellos). `R` requiere revisión (depende de la redacción de la versión, de excepciones, de cómo se combinan los archivos o de hechos que no están en el repositorio). La matriz es simétrica: responde si el código bajo la licencia de la fila y el código bajo la licencia de la columna pueden fusionarse en una obra, no quién puede relicenciar a quién. Es genérica; el caso de la sección 5 es el que decide.

| Fila / Col | GPL-2.0-only | GPL-2.0-or-later | GPL-3.0 (only/or-later) | LGPL-2.1 | LGPL-3.0 | AGPL-3.0 | MIT | BSD-2/3 | Apache-2.0 | MPL-2.0 | CC-BY-4.0 | CC-BY-SA-3.0 | OFL-1.1 | PHP-3.0 | Zlib | personalizada |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **GPL-2.0-only** | C | C | X | C | X | X | C | C | X | R | R | X | R | X | C | R |
| **GPL-2.0-or-later** | C | C | C | C | C | C | C | C | C | R | R | X | R | X | C | R |
| **GPL-3.0 (only/or-later)** | X | C | C | C | C | C | C | C | C | R | R | X | R | X | C | R |
| **LGPL-2.1** | C | C | C | C | R | R | C | C | R | R | R | X | R | R | C | R |
| **LGPL-3.0** | X | C | C | R | C | C | C | C | C | R | R | X | R | R | C | R |
| **AGPL-3.0** | X | C | C | R | C | C | C | C | C | R | R | X | R | X | C | R |
| **MIT** | C | C | C | C | C | C | C | C | C | C | C | R | R | C | C | R |
| **BSD-2/3** | C | C | C | C | C | C | C | C | C | C | C | R | R | C | C | R |
| **Apache-2.0** | X | C | C | R | C | C | C | C | C | C | R | R | R | R | C | R |
| **MPL-2.0** | R | R | R | R | R | R | C | C | C | C | R | R | R | R | C | R |
| **CC-BY-4.0** | R | R | R | R | R | R | C | C | R | R | C | R | R | R | C | R |
| **CC-BY-SA-3.0** | X | X | X | X | X | X | R | R | R | R | R | C | R | R | R | R |
| **OFL-1.1** | R | R | R | R | R | R | R | R | R | R | R | R | C | R | R | R |
| **PHP-3.0** | X | X | X | R | R | X | C | C | R | R | R | R | R | C | C | R |
| **Zlib** | C | C | C | C | C | C | C | C | C | C | C | R | R | C | C | R |
| **personalizada** | R | R | R | R | R | R | R | R | R | R | R | R | R | R | R | R |

Notas que fijan las celdas no evidentes:

- GPL-2.0-only con GPL-3.0, LGPL-3.0 o AGPL-3.0 es `X`: la GPLv2 prohíbe restricciones adicionales y la GPLv3 agrega condiciones; "only" no puede relajarse a v3. GPL-2.0-or-later con GPL-3.0 es `C` porque la concesión "or later" permite ofrecer la combinación solo bajo v3 (el archivo GPL-2.0-or-later sigue siendo GPL-2.0-or-later; la obra combinada se distribuye bajo GPL-3.0).
- LGPL-2.1 con GPL-2.0-only es `C` mediante la sección 3 de la LGPL-2.1 (conversión a GPL v2 o a cualquier versión posterior). La LGPL-3.0 es la GPL-3.0 más permisos adicionales, por lo que en esta matriz sigue a la GPL-3.0.
- AGPL-3.0 con GPL-3.0 es `C` mediante la sección 13 de cada licencia; la obra combinada lleva la obligación de código fuente por red de la AGPL.
- Apache-2.0 con GPL-2.0-only es `X` según la FSF (las condiciones de terminación de patentes y de indemnización son restricciones adicionales bajo la GPLv2); con GPL-3.0 y con GPL-2.0-or-later (eligiendo v3) es `C`. Es una postura publicada, no una resolución judicial: trátese como asunto de revisión legal.
- MPL-2.0 es `R` con la familia GPL: es compatible mediante el mecanismo de "Licencia Secundaria" (sección 3.3), salvo que el archivo MPL esté marcado "Incompatible With Secondary Licenses"; debe revisarse cada archivo.
- CC-BY-4.0 con GPL-3.0 es unidireccional según la FSF; no está diseñada para software, por lo que es `R`. CC-BY-SA-3.0 es `X` con la familia GPL en una misma obra (compartir igual exige CC-BY-SA o una licencia explícitamente compatible, y la GPL no está en la lista de la versión 3.0); por eso Tlania mantiene el audio como datos separados (modos M5/M7).
- OFL-1.1 es `R` con todo: permite incluir e incrustar la tipografía con el software, pero prohíbe vender la tipografía por sí sola y exige las reglas del Nombre de Fuente Reservado para las versiones modificadas.
- PHP-3.0 es `X` con la familia GPL: la licencia de PHP restringe el uso del nombre "PHP" en los nombres de los productos derivados y exige un reconocimiento específico, condiciones adicionales que la GPL no permite. Por tanto, los archivos de PEAR marcados PHP-3.0 deben permanecer como archivos separados y obras separadas, o reemplazarse.
- BSD-4-clause (cláusula de publicidad) no está presente en los repositorios y no se cubre aquí.

## 5. Casos concretos de Tlania

Las filas de evidencia están en `reports/license-audit/compatibility-issues.csv` y `unresolved-licenses.csv`. Ninguno de estos casos se declara incompatible. Cada uno se clasifica según lo que muestra la evidencia y se marca con "revisión legal: sí" donde hay una decisión abierta.

| Caso | Modo y evidencia | Lectura de la matriz | Clasificación | Siguiente paso |
|---|---|---|---|---|
| digium_phones: metadatos del módulo GPLv2, LICENSE GPLv3, 10 archivos cuya cabecera concede "GNU General Public License Version 2" pero cita la licencia Affero en su texto de garantía/copia (corrección: una versión anterior decía que eran cabeceras AGPL); NOTICE no lista digium_phones entre los módulos AGPL (`tlaniaPBX/digium_phones/module.xml`, `tlaniaPBX/digium_phones/LICENSE`) | M1: los módulos se incluyen (`include`) en una misma petición del framework PHP | Las tres etiquetas no pueden ser todas ciertas para un mismo conjunto de archivos. Si las cabeceras AGPL son la concesión, el módulo es AGPL; combinado con archivos GPL-2.0-or-later es `C` solo bajo los términos de v3 con la oferta de la sección 13 de la AGPL; con cualquier archivo GPL-2.0-only es `X` | Requiere revisión, crítico | El asesor legal decide la licencia agregada; corregir NOTICE para listar el módulo (solo documentación, sin cambio de cabecera); confirmar el enlace al código fuente de la sección 13 para el módulo |
| Archivos GPL-2.0-only dentro de módulos GPLv3/AGPL (unos 10 archivos, por ejemplo `phpinfo`, `accountcodepreserve`, `extensionsettings`, `php-asmanager.php` en tlaniaPBX) | M1 si el código del módulo incluye el archivo; M3/M4 si es un script separado | GPL-2.0-only con GPL-3.0/AGPL-3.0/LGPL-3.0 es `X` si es una sola obra | Requiere revisión, crítico | Documentar si cada archivo es una obra separada o aislarlo; nunca convertirlo a v3 |
| Módulos AGPL de tlaniaPBX y archivos GPL-2.0-or-later | M1 | GPL-2.0-or-later con AGPL-3.0 es `C` (eligiendo v3) | Compatible con condiciones | Mantener la oferta de la sección 13; las etiquetas de NOTICE "AGPL-3.0-only" para iaxsettings y managersettings solo se sustentan en enlaces, confirmarlas |
| PEAR con PHP-3.0 en un árbol GPL (`pear/DB.php`, `core/XML_Unserializer.php`) | M1 (`include` de PHP) o biblioteca incluida (*vendored*) | PHP-3.0 con cualquier GPL es `X` como una sola obra | Requiere revisión, alto | Mantener los archivos de PEAR sin modificar con sus avisos, como archivos con licencia propia y separados; confirmar que no hay relicenciamiento ni uso de "PHP" en el nombre del producto; reemplazarlos si el asesor legal lo aconseja |
| Bibliotecas LGPL-3.0 (Smarty, TCPDF, phpqrcode) frente a código GPL-2.0-only (framework: 211 archivos GPL-2.0-only más 50 LGPL; `tlania-pbx/modules/qr_batch`: 16 archivos phpqrcode frente a 143 archivos GPL-2.0-only) | M2: `include`/biblioteca de PHP, mismo proceso | LGPL-3.0 con GPL-2.0-only es `X` como una sola obra. LGPL-3.0-or-later no es compatible con GPLv2; LGPL-2.1 sería `C` | Requiere revisión, alto | Verificar la versión exacta del aviso de cada biblioteca (2.1 frente a 3); si es solo v3, tratar la biblioteca como una obra separada invocada mediante una interfaz u obtener la opinión del asesor legal sobre el límite del `include` de PHP |
| Script GPL-2.0-only en un paquete GPL-3.0-or-later (`tlania-admin-passwords:14` de firstboot, `setup/usr/share/tlania/privileged/prosodygroup:13` de prosody-auth) | M5 dentro de un paquete, normalmente M3 (script separado ejecutado con sudo) | GPL-2.0-only con GPL-3.0 es `X` como una sola obra; como programas separados es aceptable | Compatible si son programas separados; requiere revisión para confirmarlo | NOTICE indica que el archivo sigue siendo GPL-2.0-only; confirmar que no se enlaza con el código v3 |
| Apache-2.0 en un repo GPL-2.0-only (tipografías Roboto de `vfs_fonts` de pdfmake, `tlania-pbx/modules/monitoring/themes/default/js/2_vfs_fonts.js`; agenda y reports entregan el texto de `Apache-2.0`) | Sobre todo M7 (datos de tipografía dentro de un paquete JS) y una biblioteca JS servida al navegador (M4 sobre HTTP, no enlazada con el PHP) | Apache-2.0 con GPL-2.0-only es `X` como una sola obra | Requiere revisión, medio | Conservar el texto de Apache y NOTICE; el paquete del lado del navegador es una obra separada del código del servidor; el asesor legal lo confirma |
| Audio CC-BY-SA-3.0 junto al empaquetado GPL (`tlania-sounds-es-mx`: LICENSE GPLv2, `debian/*` GPL-2.0-only, audio CC-BY-SA-3.0; 5 pistas de música de tlaniaPBX) | M5/M7: paquete de datos, sin enlace | CC-BY-SA-3.0 con cualquier GPL es `X` como una sola obra, pero el audio y el empaquetado son obras separadas | Compatible como agregación; requiere revisión el `LICENSE` raíz (cubriría erróneamente el audio) y los términos de ElevenLabs | No poner un aviso GPL en el audio; indicar los alcances por conjunto de archivos; los términos de ElevenLabs son una decisión aparte |
| Firmware y binarios de teléfonos en endpointconfig2 bajo una GPL-2.0-only general (hallazgo F01 de `DEBIAN-LICENSE-COMPLIANCE.md`) | M7 / M5: firmware de fabricante entregado como datos | No es un par de licencias: un blob sin código fuente no puede ser GPL por etiquetado | Requiere revisión, alto | Confirmar los términos de redistribución del fabricante; quitar la etiqueta general de esos archivos en `debian/copyright` |
| GPL-2.0-only heredada más GPL-3.0-or-later en un mismo framework de interfaz | M1 en una misma petición PHP | GPL-2.0-only con GPL-3.0 es `X` si los archivos forman una sola obra | Requiere revisión, alto | Decidir si los archivos v3 (por ejemplo `pbxapi/lib`, Fat-Free Framework) son una obra separada; sin cambios de cabecera |
| `LICENSE` GPLv3 de packetbl más `COPYING` GPLv2 más cabeceras GPL-2.0-or-later | Un demonio en C | GPL-2.0-or-later con GPL-3.0 es `C` (eligiendo v3) | Compatible | Conservar ambos textos; explicarlo en NOTICE |
| tlania-geoip GPL-2.0-or-later con convertidor ISC | M1 en un paquete | GPL-2.0-or-later con ISC (permisiva) es `C` | Compatible | Conservar el aviso de ISC |
| Asterisk GPL-2.0-only con excepción de enlazado incorporado en el binario | M2 (módulos cargados) | La excepción cubre los protocolos listados, no código arbitrario solo GPLv3 | Requiere revisión, medio | Conservar las excepciones; listar las bibliotecas enlazadas; el asesor legal revisa el caso de OpenSSL en Debian 13 (véanse los puntos de revisión legal de `ISO-LICENSE-COMPLIANCE.md`) |
| Siluetas CC-BY-4.0 de Font Awesome Free en iconos originales | M7 | CC-BY-4.0 con código es irrelevante (multimedia); la obligación de CC-BY es la atribución | Compatible con atribución | Agregar `ATTRIBUTION.md` al tema `tania` |
| Tipografías OFL-1.1 | M7 | OFL con código es `R` solo si la tipografía está incrustada en un solo archivo | Compatible con condiciones | Entregar el texto de OFL y los avisos por familia |

## 6. Lo que la matriz no decide

- No decide si un `include` de PHP, una carga dinámica o un intercambio IPC en particular crea una obra derivada; es una cuestión legal sobre los hechos de cada caso.
- No cubre los paquetes de Debian de la distribución base (sus licencias están en el `debian/copyright` de cada paquete; las obligaciones a nivel de la ISO están en `ISO-LICENSE-COMPLIANCE.md` y `SOURCE-DISTRIBUTION-POLICY.md`).
- El uso de marcas y de la identidad de marca (Tlania, Tania, Asterisk, Debian) es independiente del copyright.
- Los términos de patentes se anotan solo donde una licencia los nombra (Apache-2.0, sección 11 de la GPLv3).

Relacionados: `LEGAL-RISKS.md` (registro de riesgos), `AUDIT-REPORT.md` (informe ejecutivo), `LICENSE-POLICY.md`, `THIRD-PARTY.md`.
