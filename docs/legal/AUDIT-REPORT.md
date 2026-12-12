# Informe de auditoría: licencias, copyright y autoría de los repositorios de Tlania

Fecha: 2026-11-28. Rama auditada: `chore/license-compliance` (22 repositorios desde `debian13`; `tlania-distro` desde `main`). Versión ejecutiva en español: `reports/license-audit/AUDIT-REPORT.md`.

**Este informe es un inventario técnico y un registro de control de ingeniería. No es una certificación legal de cumplimiento ni asesoría legal.** Un inventario técnicamente completo no es un dictamen jurídico. Toda afirmación sobre una licencia se deriva del texto hallado en los repositorios; cuando el texto no la determina, el campo es NOASSERTION y el caso está en el registro de riesgos.

## 1. Resumen

- 23 repositorios auditados; 9,566 archivos versionados clasificados (A-M) por `tools/license-audit` en simulación (*dry-run*).
- Cabeceras aplicadas: 21 commits, 1,236 archivos, 10,422 líneas agregadas, 0 líneas eliminadas. Solo se insertaron líneas de comentario. No se eliminaron los copyrights, autores, avisos ni excepciones originales.
- 20 textos de licencia en `LICENSES/` en 22 repositorios; `REUSE.toml` en 22 repositorios (`tlania-distro` aún no lo tiene).
- 35 riesgos registrados: 2 críticos, 15 altos, 11 medios, 5 bajos, 2 informativos (`docs/legal/LEGAL-RISKS.md`).
- Preparación para publicar: 0 repositorios "Listos para revisión", 3 "Listos con observaciones", 6 "Requieren correcciones", 13 "Requieren revisión legal", 1 "Bloqueado" (tlaniaPBX).
- Este informe no libera ningún repositorio para su publicación. Publicar en GitHub sigue siendo decisión del titular.

## 2. Alcance y método

| Elemento | Valor |
|---|---|
| Repositorios | 23: tlaniaPBX, tlania-framework, tlania-pbx, tlania-control-panel, tlania-my_extension, tlania-agenda, tlania-reports, tlania-security, tlania-geoip, tlania-packetbl, tlania-portknock, tlania-email_admin, tlania-prosody-auth, tlania-endpointconfig2, tlania-extras, tlania-storage, tlania-system, tlania-firstboot, tlania-config_helpers, tlania-asterisk, tlania-sounds-es-mx, tlania-release, tlania-distro |
| Herramienta | `tools/license-audit/audit.py --dry-run` (biblioteca estándar de Python 3), 121 pruebas unitarias |
| Regla de licencias | El texto de la cabecera propia de cada archivo decide su identificador SPDX ("version 2 ... any later version" es GPL-2.0-or-later; "version 2" sin cláusula posterior es GPL-2.0-only). Sin cabecera no hay licencia asignada (clase L o M). Las etiquetas de LICENSE, NOTICE, README y debian/copyright nunca prevalecen sobre una cabecera |
| Regla de edición | Solo cambian los comentarios de cabecera de copyright y licencia; ningún token de código cambia |
| Excluido | Los repositorios de upstream y de terceros nunca se modifican |

## 3. Archivos analizados por categoría

A heredado sin modificar, B heredado y modificado, C original de Tlania, D incluido de terceros (*vendored*), E multimedia/binario, F generado, G textos legales, H documentación, I datos/enlace simbólico/vacío, J empaquetado Debian, K metadatos del repositorio, L licencia u origen desconocido, M contradicción.

| A | B | C | D | E | F | G | H | I | J | K | L | M | Total |
|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|
| 92 | 648 | 1,120 | 1,204 | 2,133 | 69 | 473 | 430 | 46 | 241 | 151 | 2,930 | 29 | 9,566 |

Lectura del resultado: 1,120 archivos son obra original de Tlania (C); de ellos, 588 ya llevan la cabecera de Tlania (418 dentro del archivo, 170 mediante un archivo auxiliar `.license`) y 532 están bloqueados por `needs-license-decision` (sección 10). 2,930 archivos (clase L) no tienen una licencia determinable y 29 (clase M) contradicen otra evidencia; ninguno recibe una licencia automática. Los 2,133 archivos multimedia/binarios (E) nunca reciben una licencia de código. Identificadores SPDX a nivel de cabecera decididos por la herramienta: GPL-3.0-or-later 477, GPL-2.0-or-later 357, GPL-2.0-only 346, AGPL-3.0-or-later 3, MIT 2, ISC 1; 8,379 archivos no tienen ninguno. (Una lectura errónea de la herramienta, `LGPL-2.6-only` en `tlaniaPBX/superfecta/includes/rain.tpl.class.php`, se registra como NOASSERTION.)

## 4. Cabeceras aplicadas e identificadores SPDX

Contados con `git log --grep 'add Tlania' --numstat` en cada repositorio:

| Medida | Valor |
|---|--:|
| Repositorios con un commit de cabeceras | 21 (ninguno en tlania-asterisk ni en tlania-sounds-es-mx: no hay archivos elegibles) |
| Commits de cabeceras | 21 |
| Archivos con cabecera agregada | 1,236 (tlaniaPBX 478, tlania-distro 361, framework 86, system 61, security 47, email_admin 31, reports 28, pbx 24, endpointconfig2 19, release 19, packetbl 16, agenda 15, config_helpers 13, geoip 10, my_extension 6, portknock 6, extras 4, storage 3, firstboot 1, prosody-auth 1, control-panel 7) |
| Líneas agregadas / eliminadas | 10,422 / 0 |
| Identificadores SPDX escritos en cabeceras | GPL-3.0-or-later 631, GPL-2.0-or-later 308, GPL-2.0-only 293, AGPL-3.0-or-later 3, ISC 1 (5 distintos) |
| Textos de licencia en `LICENSES/` | 20 distintos (AGPL-3.0-or-later, Apache-2.0, Autoconf-exception-generic, BSD-2-Clause, BSD-3-Clause, CC-BY-SA-3.0, FSFUL, GPL-2.0-only, GPL-2.0-or-later, GPL-3.0-or-later, HPND-sell-variant, ISC, LGPL-2.1-only, LGPL-3.0-only, LGPL-3.0-or-later, MIT, OFL-1.1, PHP-3.0, Zlib, LicenseRef-Tlania-Unresolved) en 22 repositorios |
| Documentos legales por repositorio | COPYRIGHT.md en 22, REUSE.toml en 22, `docs/legal/PROVENANCE.md` en 23, NOTICE en 23, debian/copyright (DEP-5) en 22 |
| Archivos heredados modificados registrados (clase B) | 648 (`reports/license-audit/modified-files.csv`) |
| Cadenas de titulares de copyright distintas halladas | 217 (`copyright-inventory.csv`) |

## 5. Auditorías de Debian, de la ISO y de multimedia

- Debian: 33 paquetes auditados de 22 repositorios de código fuente (`debian-packages.csv`); mantenedor `Evert Daniel Romero Garrido <tlaniapbx@gmail.com>` en control y en los cierres de changelog de 22 de 22; 211 apariciones de la dirección correcta dentro de `debian/`, ninguna de la forma incorrecta `taniapbx@`. Solo verificación estructural de DEP-5 (lintian y cme no están disponibles sin conexión). Los hallazgos sobre el empaquetado Debian están en `DEBIAN-LICENSE-COMPLIANCE.md`.
- ISO: 45 filas (`iso-packages.csv`); para esta auditoría no se construyó ninguna ISO, por lo que el cierre de Debian es NOASSERTION. Las brechas identificadas están en `ISO-LICENSE-COMPLIANCE.md` (sección 7), principalmente la oferta de código fuente.
- Multimedia: 54 filas de inventario (`media-inventory.csv`); los incidentes están en `MEDIA-LICENSE-COMPLIANCE.md`. A ningún archivo multimedia se le asignó una licencia GPL.
- Terceros: 121 componentes (`third-party-inventory.csv`).

## 6. Pruebas y verificaciones realmente ejecutadas

Solo se ejecutaron estas para este informe (detalle completo en `reports/license-audit/validation-results.json`):

| Verificación | Resultado |
|---|---|
| `python3 -m pytest tools/license-audit/tests` | 121 aprobadas |
| `python3 -m pytest rename/tests` | 47 aprobadas, 1 omitida |
| `audit.py --dry-run` sobre 23 repos | 0 cambios planeados; 532 bloqueados |
| Compuerta de código `no_issabel` por repo | 20 repos la tienen: los 20 aprueban (0 coincidencias) sobre el estado confirmado tras agregar la regla de excepción de procedencia en `rename/keep.txt` y volver a exportar las copias de la compuerta (al principio falló en 16 repos porque COPYRIGHT.md, `docs/legal/PROVENANCE.md` y `REUSE.toml` nombran al upstream; se corrigió); distro conserva sus 27,319 coincidencias de línea base (modo de reporte, sin cambios); asterisk y release no tienen compuerta |
| Commits de cabeceras solo con adiciones (numstat) | 21 commits, +10,422 / -0 |
| Búsqueda del correo incorrecto | quedan 25 apariciones de `taniapbx@gmail.com` en archivos versionados, todas en lugares permitidos (registros de tlania-distro, herramientas de reescritura de historial y sus pruebas, pruebas de tools/license-audit, una prueba de actualización de tlaniaPBX); `tools/rewrite-history.sh:45,58` lo usa como valor predeterminado funcional y se deja sin cambios a propósito |
| `REUSE.toml` presente | 22 de 23 |

Una aprobación de REUSE no es una resolución de licencias: las 22 aprobaciones dependen de una anotación comodín `LicenseRef-Tlania-Unresolved` que cubre unos 5,800 archivos (por ejemplo, 1,849 de 2,626 en tlania-framework), y el propio tlania-distro necesitó su propio REUSE.toml. No se ejecutaron en esta tarea del informe y por tanto son NOASSERTION: lintian/cme, la verificación independiente y la comparación de igualdad de tokens, que `validate.py` ejecutó al aplicar los cambios (0 líneas eliminadas, 0 fallas de sintaxis, 0 cambios de modo según el registro de la tarea) pero no se repitió. `reuse lint` (REUSE 6.3.0, ejecutado por el orquestador en un entorno virtual temporal) aprobó en 22 de 22 repositorios; tlania-distro aún no tiene REUSE.toml.

## 7. Tabla por repositorio

Las columnas A-M son las categorías de la simulación (*dry-run*); "C bloqueados" son archivos originales de Tlania sin cabecera retenidos a la espera de una decisión de licencia; "Archivos con cabecera" son los archivos que recibieron un commit de cabecera.

| Repo | Archivos | A | B | C | D | E | F | G | H | I | J | K | L | M | C bloqueados | Archivos con cabecera | Compuerta no_issabel | Preparación |
|---|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|---|---|
| tlania-agenda | 145 | 1 | 15 | 10 | - | 44 | 2 | 9 | 4 | - | 9 | 7 | 44 | - | 10 | 15 | aprobada | Requiere revisión legal |
| tlania-asterisk | 52 | - | - | - | - | 2 | - | 8 | 5 | - | 22 | 7 | 8 | - | 0 | 0 | no tiene | Lista con observaciones |
| tlania-config_helpers | 47 | - | - | 13 | - | 2 | - | 11 | 5 | - | 9 | 5 | 2 | - | 0 | 13 | 0 coincidencias (la compuerta aprueba) | Requiere revisión legal |
| tlania-control-panel | 119 | 1 | 7 | 39 | - | 28 | 1 | 9 | 4 | - | 8 | 8 | 14 | - | 39 | 7 | aprobada | Requiere revisión legal |
| tlania-distro | 831 | - | - | 362 | 3 | 17 | 2 | 144 | 254 | 25 | - | 9 | 15 | - | 1 | 361 | 27319 (línea base, modo de reporte) | Requiere revisión legal |
| tlania-email_admin | 318 | 2 | 31 | 50 | - | 66 | - | 8 | 4 | - | 16 | 6 | 135 | - | 50 | 31 | aprobada | Lista con observaciones |
| tlania-endpointconfig2 | 243 | 4 | 19 | 29 | 33 | 35 | 1 | 9 | 5 | 2 | 12 | 7 | 87 | - | 29 | 19 | aprobada | Requiere revisión legal |
| tlania-extras | 70 | - | 4 | 10 | - | 6 | 1 | 10 | 4 | - | 8 | 6 | 21 | - | 10 | 4 | 0 coincidencias (la compuerta aprueba) | Requiere revisión legal |
| tlania-firstboot | 51 | - | 1 | 13 | - | 2 | - | 9 | 4 | - | 12 | 6 | 4 | - | 13 | 1 | 0 coincidencias (la compuerta aprueba) | Requiere revisión legal |
| tlania-framework | 2,660 | 28 | 86 | 225 | 717 | 1225 | 12 | 25 | 14 | 7 | 22 | 7 | 292 | - | 225 | 86 | 0 coincidencias (la compuerta aprueba) | Requiere revisión legal |
| tlania-geoip | 39 | - | 1 | 9 | - | 2 | - | 9 | 4 | - | 10 | 4 | - | - | 0 | 10 | 0 coincidencias (la compuerta aprueba) | Requiere correcciones |
| tlania-my_extension | 66 | - | 6 | 10 | - | 7 | - | 9 | 4 | - | 8 | 8 | 14 | - | 10 | 6 | 0 coincidencias (la compuerta aprueba) | Requiere revisión legal |
| tlania-packetbl | 70 | - | 3 | 13 | - | 2 | - | 15 | 4 | - | 10 | 5 | 18 | - | 0 | 16 | 0 coincidencias (la compuerta aprueba) | Requiere correcciones |
| tlania-pbx | 796 | 8 | 24 | 25 | 425 | 67 | 6 | 13 | 6 | - | 11 | 7 | 204 | - | 25 | 24 | 0 coincidencias (la compuerta aprueba) | Requiere revisión legal |
| tlania-portknock | 35 | - | - | 6 | - | 2 | - | 8 | 4 | - | 9 | 4 | 2 | - | 0 | 6 | 0 coincidencias (la compuerta aprueba) | Requiere revisión legal |
| tlania-prosody-auth | 42 | - | 1 | 10 | - | 2 | - | 9 | 4 | - | 8 | 6 | 2 | - | 10 | 1 | 0 coincidencias (la compuerta aprueba) | Requiere revisión legal |
| tlania-release | 74 | - | - | 19 | - | 16 | - | 18 | 5 | - | 9 | 7 | - | - | 0 | 19 | no tiene | Lista con observaciones |
| tlania-reports | 477 | 6 | 28 | 21 | 6 | 95 | 9 | 10 | 9 | - | 8 | 7 | 278 | - | 21 | 28 | 0 coincidencias (la compuerta aprueba) | Requiere correcciones |
| tlania-security | 399 | 4 | 47 | 42 | 4 | 95 | 9 | 9 | 6 | - | 13 | 6 | 164 | - | 42 | 47 | 0 coincidencias (la compuerta aprueba) | Requiere correcciones |
| tlania-sounds-es-mx | 34 | - | - | - | - | 2 | - | 8 | 4 | - | 5 | 8 | 7 | - | 0 | 0 | 0 coincidencias (la compuerta aprueba) | Requiere revisión legal |
| tlania-storage | 64 | 1 | 3 | 11 | - | 10 | - | 9 | 4 | - | 9 | 6 | 11 | - | 11 | 3 | 0 coincidencias (la compuerta aprueba) | Requiere correcciones |
| tlania-system | 741 | 10 | 61 | 36 | - | 189 | 3 | 10 | 6 | - | 10 | 7 | 409 | - | 36 | 61 | 0 coincidencias (la compuerta aprueba) | Requiere correcciones |
| tlaniaPBX | 2,193 | 27 | 311 | 167 | 16 | 217 | 23 | 104 | 67 | 12 | 13 | 8 | 1199 | 29 | 0 | 478 | 0 coincidencias (la compuerta aprueba) | Bloqueada |
| **Total** | **9,566** | **92** | **648** | **1,120** | **1,204** | **2,133** | **69** | **473** | **430** | **46** | **241** | **151** | **2,930** | **29** | **532** | **1,236** | | |

## 8. Riesgos

35 riesgos en `docs/legal/LEGAL-RISKS.md`. Los que deciden la publicación:

- Críticos: conflicto de licencias de digium_phones y unos 10 archivos GPL-2.0-only dentro de módulos GPLv3/AGPL en tlaniaPBX.
- Altos: GPL-2.0-only frente a bibliotecas GPL-3.0/LGPL-3 en framework y pbx; auxiliares GPL-2.0-only en paquetes v3; redacción no estándar de la concesión de Issabel y etiquetas de README; 532 archivos C bloqueados; 2,930 archivos de clase L; la mascota y la marca; los términos de ElevenLabs; audio sin créditos; la oferta de código fuente de la ISO; firmware de fabricante bajo una GPL general; un token de acceso de alcance amplio pegado en un chat que debe revocarse.
- Medios: compuerta `no_issabel` en rojo, PHP-3.0 de PEAR, paquetes con Apache-2.0, CC-BY-SA junto a GPL y brechas de atribución.

## 9. Preparación para publicar

Clases: Listo para revisión / Listo con observaciones / Requiere correcciones / Requiere revisión legal / Bloqueado. Regla aplicada: Bloqueado cuando hay un riesgo crítico asociado; Requiere revisión legal cuando hay un riesgo alto asociado con "revisión legal: sí"; Requiere correcciones cuando una verificación fallida tiene una solución clara; Listo con observaciones cuando solo quedan elementos medios o menores; ningún repositorio se clasifica "Listo para revisión" porque la verificación independiente y `reuse lint` no se han ejecutado. La clase es un triaje de este inventario, no una aprobación.

| Clase | Repositorios |
|---|---|
| Bloqueado | tlaniaPBX |
| Requiere revisión legal | tlania-agenda, tlania-config_helpers, tlania-control-panel, tlania-distro, tlania-endpointconfig2, tlania-extras, tlania-firstboot, tlania-framework, tlania-my_extension, tlania-pbx, tlania-portknock, tlania-prosody-auth, tlania-sounds-es-mx |
| Requiere correcciones | tlania-geoip, tlania-packetbl, tlania-reports, tlania-security, tlania-storage, tlania-system |
| Listo con observaciones | tlania-asterisk, tlania-email_admin, tlania-release |
| Listo para revisión | ninguno |

Salvedad: los repositorios de "Requiere correcciones" también tienen puntos legales de nivel medio (etiquetas de README/NOTICE); su clase refleja la verificación fallida, el nivel corregible más bajo, no la ausencia de preguntas legales.

## 10. Decisiones pendientes

1. Exactamente 532 archivos originales de Tlania están bloqueados por `needs-license-decision` en 15 repositorios (framework 225, email_admin 50, security 42, control-panel 39, system 36, endpointconfig2 29, pbx 25, reports 21 y siete repositorios más): el titular decide entre GPL-3.0-or-later para cada obra separada y la licencia de la obra combinada. El registro de la aplicación decía unos 1,060; el nuevo recuento no lo reproduce.
2. La mascota Tania y el arte pictórico (autoría, herramientas, licencia) y la política de marca.
3. Términos de ElevenLabs y evidencia del plan para el conjunto de voces es-MX.
4. Firmware y binarios de teléfonos en endpointconfig2; non-free-firmware en la ISO.
5. Oferta de código fuente de la ISO: entregar el código fuente o incorporar la oferta escrita; validez de la oferta para medios físicos.
6. Licencia agregada de los módulos de tlaniaPBX (digium_phones, módulos AGPL, archivos GPL-2.0-only).
7. Aviso del componente Chart.js incluido (@kurkle/color), texto OFL de las tipografías incluidas, archivo de atribución del tema `tania`.
8. Revocar el token de alcance amplio entregado en el chat y emitir uno de permisos finos.
9. Hecho: los archivos de procedencia están en la lista de excepciones de la compuerta `no_issabel`.

## 11. Índice de evidencia

`docs/legal/`: LICENSE-POLICY, COPYRIGHT-POLICY, HEADER-STANDARD, PROVENANCE, THIRD-PARTY, DEBIAN-LICENSE-COMPLIANCE, ISO-LICENSE-COMPLIANCE, SOURCE-DISTRIBUTION-POLICY, MEDIA-LICENSE-COMPLIANCE, LICENSE-COMPATIBILITY-MATRIX, LEGAL-RISKS, AUDIT-REPORT. `reports/license-audit/`: summary.json, repositories.csv, files.csv, copyright-inventory.csv, modified-files.csv, validation-results.json, SBOM.spdx, license-inventory.csv, third-party-inventory.csv, media-inventory.csv, debian-packages.csv, iso-packages.csv, unresolved-licenses.csv, compatibility-issues.csv.

## 12. Resolución de los archivos bloqueados por `needs-license-decision`

Actualización posterior al informe anterior, que es una instantánea de la simulación previa a este paso. Método: cinco agentes de solo lectura compararon cada archivo bloqueado con el upstream público de IssabelFoundation (ruta con el mapa de renombrado inverso, similitud de contenido >= 0.6, historial local) y escribieron un veredicto por archivo (`reports/license-audit/originality-verdicts.csv`, con la evidencia). Después se volvió a comprobar cada fila ORIGINAL contra el historial de git (solo commits de Tlania, primer commit el 2026-11-14 o después) y contra los créditos del texto del archivo.

| Repo | ORIGINAL (cabecera asignada) | HEREDADO | POCO CLARO |
|---|---:|---:|---:|
| tlania-framework | 116 | 52 | 57 |
| tlania-email_admin | 49 | 0 | 1 |
| tlania-control-panel | 32 | 0 | 7 |
| tlania-security | 27 | 0 | 15 |
| tlania-system | 19 | 0 | 17 |
| tlania-endpointconfig2 | 17 | 0 | 12 |
| tlania-reports | 19 | 0 | 2 |
| tlania-pbx | 14 | 0 | 11 |
| tlania-extras | 10 | 0 | 0 |
| tlania-storage | 9 | 1 | 1 |
| tlania-firstboot | 8 | 0 | 5 |
| tlania-prosody-auth | 6 | 0 | 4 |
| tlania-agenda | 5 | 0 | 5 |
| tlania-my_extension | 5 | 0 | 5 |
| **Total** | **336** | **53** | **142** |

- Los archivos ORIGINAL recibieron la cabecera de Tlania ("Based on Issabel 5") y el identificador SPDX `GPL-2.0-or-later`: es compatible con la obra combinada GPL-2.0-only, no reduce la concesión propia de Tlania y sigue la preferencia "or later" de Tlania. Esta elección de licencia es decisión del mantenedor y requiere revisión legal.
- Los HEREDADOS (53, de los cuales 52 están en tlania-framework: temas copiados de upstream) y los POCO CLAROS (142) quedan **sin licencia** (clase L). 6 archivos de terceros incluidos (Firebase JWT, Glyphicons) pasaron de ORIGINAL a POCO CLARO porque Tlania no puede licenciarlos.
- Límite de la evidencia: para tlania-control-panel no existe el repositorio público `IssabelFoundation/panel-issabel5`, por lo que sus 39 veredictos usaron como sustituto las referencias `upstream/*` descargadas localmente del espacio de trabajo archivado.
- Un archivo más, `tools/rewrite-history.sh` de tlania-distro, estaba bloqueado solo por un falso positivo en la detección de titulares; recibió una cabecera normal de Tlania GPL-3.0-or-later.
- Verificaciones por repo tras aplicar los cambios: 0 líneas eliminadas, 0 fallas de sintaxis, 0 cambios de modo, compuerta `no_issabel` con 0 coincidencias, `reuse lint` con código de salida 0 (se agregó el texto de `LICENSES/GPL-2.0-or-later.txt`), y una segunda ejecución de la herramienta no planea cambios.
- Puntos que siguen abiertos: 195 archivos sin licencia (53 heredados, 142 poco claros) necesitan evidencia de upstream o una decisión del mantenedor; el riesgo de los archivos bloqueados queda cerrado para los 336 resueltos y abierto para esos 195.

### 12.1 Segunda pasada: los 142 archivos POCO CLAROS, uno por uno

Cuatro revisores de solo lectura leyeron cada uno de los 142 archivos y clasificaron cada mención de Issabel, Elastix o paloSanto como funcional (nombre de clase, ruta, patrón, afirmación de ausencia, cadena de datos de prueba), crédito o texto copiado (`reports/license-audit/unclear-resolution.csv`, con las líneas clave). Después se revisaron las filas ORIGINAL en busca de líneas similares a un crédito (4 coincidencias, todas la frase "written by tlania-export", que no es un crédito de autoría).

| Resultado | Archivos | Tratamiento |
|---|---:|---|
| ORIGINAL | 130 | Cabecera de Tlania con "Based on Issabel 5" y el identificador SPDX `GPL-2.0-or-later`, aplicada en 13 repos |
| DERIVADO | 5 | Sin licencia de Tlania: `tlania.ini` (4 directivas y el primer comentario adaptados del `issabel.ini` de upstream), tres `login.tpl` idénticos (la frase del crédito del pie coincide con la de upstream) y los datos de prueba `tests/fixtures/issabel5/asterisk.sql` (esquema y textos de configuración de IssabelPBX/FreePBX) |
| TERCEROS | 7 | Sin cabecera de Tlania: Firebase php-jwt v7.2.1 (2 archivos, asignados a BSD-3-Clause), Glyphicons Halflings de Bootstrap 3.4.1 (4 SVG idénticos, MIT según la licencia de bootstrap incluida) y el archivo de idioma inglés estándar de DataTables |

Estado resultante de los 531 archivos bloqueados inicialmente por la decisión de licencia: 466 llevan ahora una cabecera de Tlania (336 + 130), 53 heredados y 5 derivados no tienen licencia de Tlania porque Tlania no es su titular, y 7 archivos de terceros no son de Tlania para licenciarlos: los 2 archivos Firebase php-jwt se asignan a la licencia de su componente `BSD-3-Clause` en `REUSE.toml`, y los 4 SVG de Glyphicons ya se asignan a `MIT` (dist de Bootstrap 3.4.1; corrección: una versión anterior de este párrafo decía por error que seguían bajo el marcador de posición). La sección 12.2 resuelve el resto. Verificaciones por repo: 0 líneas eliminadas, 0 fallas de sintaxis, 0 cambios de modo, compuerta `no_issabel` con 0 coincidencias, `reuse lint` con código de salida 0, y una segunda ejecución de la herramienta no planea cambios.

### 12.2 Los 65 archivos restantes (53 heredados, 5 derivados, 7 de terceros)

Estos archivos no son obra de Tlania, por lo que la resolución es atribuirlos a su titular y licencia reales, con evidencia, y no darles una licencia de Tlania. Licencia efectiva por archivo, leída con `reuse spdx` (`reports/license-audit/inherited-derived-third-party-resolution.csv`):

| Grupo | Archivos | Licencia efectiva | Fundamento |
|---|---:|---|---|
| Heredados, sin aviso | 50 | `GPL-2.0-or-later`, titular "Issabel Foundation and contributors" | README de IssabelFoundation/framework (57989dd) y de IssabelFoundation/storage (feb237d), sección License: "GPLv2 or Later", que cita "either version 2 of the License, or (at your option) any later version". Su archivo `LICENSE` es el texto de la GPL v3, que esa concesión permite. |
| Heredados, con aviso propio | 3 | `MIT` | `loadingoverlay.js` (Gaspare Sganga) declara MIT en su propia cabecera; la herramienta no había reconocido ese estilo de cabecera |
| Adaptados por Tlania | 4 | `GPL-2.0-or-later` | La concesión de upstream se aplica al texto derivado; Tlania también es titular del copyright de sus propias modificaciones |
| De terceros | 7 | 2 `BSD-3-Clause` (Firebase php-jwt), 4 `MIT` (Glyphicons de Bootstrap 3.4.1), 1 `MIT` (archivo de idioma inglés de DataTables, titular SpryMedia Limited) | Licencias de los componentes y el `LICENSE-bootstrap.txt` incluido; la asignación de DataTables sigue a THIRD_PARTY.md y se lista para revisión legal |
| Sin resolver | 1 | `LicenseRef-Tlania-Unresolved` | `tests/fixtures/issabel5/asterisk.sql` en tlania-system: IssabelPBX tiene un texto de `LICENSE` v3 pero ninguna concesión por proyecto ni aviso en el SQL, por lo que no hay evidencia |

Así, 64 de los 65 se resolvieron en este paso y el último en la sección 12.3. La atribución de los archivos heredados es una conclusión de ingeniería a partir del README de upstream, no asesoría legal, y se marca para revisión legal.

### 12.3 Último archivo abierto: `tests/fixtures/issabel5/asterisk.sql` (tlania-system)

Se resolvió eliminando lo derivado y conservando lo funcional. Los datos de prueba imitan un volcado de base de datos de Issabel 5 para la prueba de restauración. Su estructura de tablas y los identificadores de configuración (palabras clave, valores, opciones) son la interfaz con la que debe coincidir la restauración; los textos descriptivos (nombres de configuración, descripciones, categorías, mensajes de notificación) provenían de IssabelPBX/FreePBX y se reemplazaron por redacción propia de Tlania en un commit aparte. `backup_issabel5_restore_test.php` produce la misma salida antes y después del cambio de textos y después de la cabecera (diferencia normalizada idéntica). El archivo lleva ahora la cabecera de Tlania con `GPL-2.0-or-later`, compuerta `no_issabel` con 0 coincidencias, `reuse lint` con código de salida 0. Si la mera estructura de tablas y los identificadores son expresión protegible es una cuestión legal; esta conclusión es de ingeniería y pasa a revisión legal. Con esto, los 531 archivos bloqueados inicialmente por la decisión de licencia quedan resueltos: 467 llevan una cabecera de Tlania y 64 se atribuyen a su titular y licencia reales.

## 13. UL-058: procedencia por directorio de los archivos con el marcador `LicenseRef-Tlania-Unresolved`

Recuento del 2026-12-04 con `reuse spdx` (reuse 6.3.0) sobre `git archive origin/main` de los 23 repositorios: 5,248 archivos solo tenían el marcador (la fila UL-058 decía 5,254). Método: para cada directorio se buscó un aviso de licencia en el propio archivo (los primeros 6,000 bytes), los textos de licencia del componente incluido, `files.csv` (categoría, commits de Tlania y de otros autores) y el repositorio de origen. Solo se resolvió lo que tiene evidencia clara y coherente; nada recibió una licencia por su ruta ni por una etiqueta a nivel de repositorio.

### 13.1 Resuelto

| PR | Archivos | Licencia | Evidencia |
|---|---:|---|---|
| tlaniapbx/tlania-framework#32 | 163 | `GPL-2.0-only` (titulares copiados de cada cabecera) | Cabecera propia «subject to the General Public License (GPL) Version 2», sin «or later» (archivos `.lang` y `libs/paloSanto*.class.php`, `REST_Resource.class.php`); S19 y la tabla de LICENSE-POLICY |
| tlaniapbx/tlania-framework#32 | 16 | `GPL-3.0-or-later`, 2018 Issabel Foundation | Cabecera propia de `pbxapi/controllers/*.php` y `pbxapi/readme.php`: «either version 3 of the License, or (at your option) any later version» |
| tlaniapbx/tlania-framework#32 | 18 | `OFL-1.1` | `themes/*/fonts/tania/LICENSE.md`; la anotación ya existía, pero usaba `{a,b}`, que REUSE.toml no admite |
| tlaniapbx/tlania-pbx#19 | 407 | `LGPL-3.0-or-later`, 2010 Dominik Dzienia | README de PHP QR Code 1.1.4 («either version 3 of the License, or any later version»); el origen distribuye la misma caché en `lib/full/cache` |

Total resuelto: 604 archivos. Quedan 4,644 (tlania-framework 1,422; tlania-pbx 164; el resto sin cambios).

### 13.2 Pendiente: falta de evidencia y decisión del propietario (una línea por grupo)

| Grupo | Archivos (aprox.) | Falta de evidencia | Decisión necesaria |
|---|---:|---|---|
| Archivos con historial solo de Tlania (metadatos, `.github/`, `debian/`, documentación, `tests/no_issabel/keep.txt`; en tlania-framework, además, los temas tania/tania2/tania3 renombrados) | 1,497 | Sin cabecera; S19 prohíbe asignar por ruta, y como el historial se reescribió, en los temas lo heredado parece original (857 de ellos están en tlania-framework) | Autorizar que `REUSE.toml` asigne la licencia decidida (`decided_original_license`, o GPL-3.0-or-later en los repositorios GPL-3) solo a los archivos sin contraparte en el origen, previa comparación con el origen de los temas |
| `docs/images/` (logotipo y cenefa de Tlania, MED-01) | 59 | No hay autor ni licencia documentados para el arte | Declarar el autor y la licencia del arte de marca (y la política de marca) |
| Medios heredados (PNG, GIF, JPG y SVG de temas, módulos y ayuda; WAV y SLN) fuera de tlaniaPBX | 859 | Ningún medio lleva aviso; LICENSE-POLICY prohíbe aplicar la GPL a medios por defecto | Decidir si la concesión del README del origen («GPLv2 or Later», R-008) cubre los medios, o pedir la confirmación al origen |
| Texto heredado sin aviso, o con historial mixto, en los módulos (tpl, js, css, sql, hlp) | 702 | No hay aviso en el archivo; la única concesión es la del README del origen, verificada solo para framework y storage | Extender la decisión de R-008 a cada repositorio tras verificar la sección de licencia del README de su origen |
| jscalendar (DHTML Calendar de Mihai Bazon) en tlania-framework | 74 | El aviso dice «GNU Lesser General Public License» sin versión | Fijar la versión de la LGPL con el texto COPYING de la versión 1.0 del origen, o aceptar NOASSERTION |
| Entypo (Daniel Bruce) en tlania-framework | 10 | Los archivos incluidos no traen licencia; los términos del origen no están verificados | Verificar los términos del origen (OFL o CC BY-SA) y su versión |
| Extras de TCPDF (`fonts/dejavusans.*`, `sRGB.icc`, `VERSION`, `README.tlania`) | 6 | La licencia de DejaVu y Bitstream Vera no tiene un identificador SPDX exacto; el perfil ICC no tiene aviso | Decidir el LicenseRef de la licencia de las fuentes DejaVu y el origen del perfil ICC |
| tlaniaPBX (módulos de FreePBX: `amp_conf`, `superfecta/sources`, sonidos, vistas y assets) | 1,443 | `module.xml`, `LICENSE` y las cabeceras se contradicen por módulo (clase M, R-010); los sonidos no tienen licencia; los 10 PHP de digium_phones dicen «GPL Version 2», pero la auditoría los marcó como ambiguos | Revisión legal módulo por módulo (R-010), empezando por digium_phones (GPL-2.0-only según la cabecera) |
| `tlania-sounds-es-mx`: `**/*.gsm` y similares (hoy sin coincidencias), y `docs/images` | 2 | Igual que `docs/images` | Igual que `docs/images` |

### 13.3 Segunda ronda (2026-12-04): evidencia de fuentes primarias

Recuento repetido con `reuse spdx` (reuse 6.3.0) sobre `git archive` de cada repositorio, con tlania-framework#32 y tlania-pbx#19 ya aplicados. Solo se resolvió lo que una fuente primaria del origen fija (archivo, licencia y versión); lo demás queda con el marcador y una pregunta cerrada para el propietario (13.6). Esta sección actualiza las filas de jscalendar, Entypo, extras de TCPDF y texto heredado de la tabla 13.2. Total resuelto en esta ronda: 13 archivos; quedan 4,631.

| Grupo | Archivos | Evidencia primaria | Resultado |
|---|---:|---|---|
| jscalendar (DHTML Calendar 1.0) | 74 | Archivo `jscalendar-1.0.zip` de SourceForge (https://downloads.sourceforge.net/project/jscalendar/jscalendar/1.0/jscalendar-1.0.zip, sha256 `36798cd0…dec31`, 94 archivos del 2005-03-07; 69 de los 74 archivos incluidos son idénticos a los suyos): no trae `COPYING` ni texto de licencia; `README:7-11`, `calendar.js:10-11`, `index.html:324`, `doc/html/reference.html:218` y `doc/reference.pdf` (sección 1.3) dicen solo «GNU Lesser General Public License» con el enlace `http://www.gnu.org/licenses/lgpl.html`; `ChangeLog` (2003-10-28) «LGPL license, forever». La ficha del proyecto en SourceForge dice «LGPLv2», pero es un metadato del sitio, no del autor | Sin versión de la LGPL demostrable: se mantiene NOASSERTION (marcador). `debian/copyright` de tlania-framework lo lee como `LGPL-2.1-or-later`, lectura que el origen no respalda |
| Entypo (Daniel Bruce) | 10 | Repositorio del autor https://github.com/danielbruce/entypo (f94e077, 2012-11-11) `README.md:18-22`: iconos «CC BY-SA» con enlace a `licenses/by-sa/3.0/`, fuente «SIL» con enlace a la página de la OFL, que en 2013 publicaba la versión 1.1 (https://web.archive.org/web/20130105010624/http://scripts.sil.org/cms/scripts/page.php?site_id=nrsi&id=OFL); https://github.com/fontello/entypo (324560d) `config.yml` (meta: `license: SIL`, `copyright: Copyright (C) 2012 by Daniel Bruce`). Los archivos incluidos son una exportación de Fontello de 2013 (metadato del SVG «Copyright (C) 2013 by original authors @ fontello.com»): `css/animation.css` es idéntico a `support/font-templates/css/animation.css` de https://github.com/fontello/fontello (71330f5) y los otros 5 CSS salen de las plantillas `css*.ejs` de ese repositorio, bajo MIT (`LICENSE`: «Copyright (C) 2011 by Vitaly Puzrin») | Resuelto en tlaniapbx/tlania-framework#34: 4 archivos de fuente `OFL-1.1 AND CC-BY-SA-3.0` (2012 Daniel Bruce); 6 CSS `MIT` (2011 Vitaly Puzrin, Fontello) |
| Extras de TCPDF | 6 | https://github.com/tecnickcom/TCPDF etiqueta 6.11.4: los 5 archivos incluidos son idénticos byte a byte (sha256) a los de la etiqueta. `README.md` de la etiqueta: «PHP metadata files under fonts are covered by the TCPDF license (GNU LGPL v3)», `dejavu*` bajo «Bitstream/DejaVu terms», y «TCPDF includes `sRGB.icc` from the Debian `icc-profiles-free` package» (commit 5ec5211b82). El `sRGB.icc` es idéntico al de icc-profiles-free 2.0.1+dfsg-1.1 (https://sources.debian.org/src/icc-profiles-free/2.0.1%2Bdfsg-1.1/), cuyo `debian/copyright` lo asigna a `Zlib` (Kai-Uwe Behrmann, Marti Maria y otros); su etiqueta `cprt` dice «no copyright, use freely». SPDX tiene `Bitstream-Vera`, pero no un identificador para las partes Arev (Tavmjong Bah) ni para los cambios de dominio público de DejaVu | Resuelto en tlaniapbx/tlania-framework#34: `VERSION` y `fonts/dejavusans.php` `LGPL-3.0-or-later`, `include/sRGB.icc` `Zlib`. Quedan 3: `dejavusans.z` y `dejavusans.ctg.z` (falta decidir el identificador) y `README.tlania` (archivo de Tlania, grupo de historial solo de Tlania) |
| Texto heredado sin aviso en los módulos | 605 | Sección License del README de cada repositorio de origen (tabla 13.4) | Sin cambios: LICENSE-POLICY no autoriza asignar por README; se propone la decisión de 13.4 |
| Temas tania, tania2 y tania3 de tlania-framework | 977 | Comparación con todo el historial de https://github.com/IssabelFoundation/framework (57989dd, 385 commits; solo existieron los temas `tenant` y `farsi_rtl`) | Recuento en 13.5; sin cambios |

### 13.4 Texto heredado sin aviso en los módulos: evidencia por repositorio

Método: archivos de texto que `reuse spdx` deja solo con el marcador y que tienen al menos un commit de un autor que no es de Tlania (historial del origen o mixto), sin jscalendar, Entypo ni TCPDF. Da 605 archivos (13.2 decía unos 702 con otro criterio de selección). La sección License de cada README cita la GPL «either version 2 of the License, or (at your option) any later version».

| Repositorio | Archivos | Origen (rama, commit) | Sección License del README | `LICENSE` del origen |
|---|---:|---|---|---|
| tlania-system | 109 | IssabelFoundation/system (master, 5aba2dc) | `README.md:22` «GPLv2 or Later» | GPL v3 |
| tlania-framework | 87 | IssabelFoundation/framework (master, 57989dd) | `README.md:22` «GPLv2 or Later» | GPL v3 |
| tlania-pbx | 84 | IssabelFoundation/pbx (master, 253809d) | `README.md:22` «GPLv2 or Later» | GPL v3 |
| tlania-reports | 80 | IssabelFoundation/reports (master, a3e476a) | `README.md:22` «GPLv2 or Later» | GPL v3 |
| tlania-security | 76 | IssabelFoundation/security (master, 4559a08) | `README.md:22` «GPLv2 or Later» | GPL v3 |
| tlania-email_admin | 49 | IssabelFoundation/email_admin (master, da1e8fe) | `README.md:22` «GPLv2 or Later» | GPL v3 |
| tlania-endpointconfig2 | 40 | IssabelFoundation/endpointconfig2 (master, cd6040d) | `README.md:22` «GPLv2 or Later» | no tiene |
| tlania-agenda | 31 | IssabelFoundation/agenda (master, 16871eb) | `README.md:22` «GPLv2 or Later» | no tiene |
| tlania-packetbl | 15 | IssabelFoundation/packetbl (master, 38632ec) | sin sección License (bifurcación de Zevenet/Russell Miller) | GPL v3 |
| tlania-control-panel | 9 | no existe un repositorio público de origen | no hay | no hay |
| tlania-my_extension | 8 | IssabelFoundation/my_extension (master, a0dce4c) | `README.md:22` «GPLv2 or Later» | no tiene |
| tlania-storage | 6 | IssabelFoundation/storage (master, feb237d) | `README.md:22` «GPLv2 or Later» | GPL v3 |
| tlania-firstboot | 4 | IssabelFoundation/firstboot (master, 19865a6) | `README.md:24` «GPLv2 or Later» | no tiene |
| tlania-portknock | 3 | IssabelFoundation/portknock (master, cef9270) | `README.md:22` «GPLv2 or Later» | no tiene |
| tlania-prosody-auth | 2 | IssabelFoundation/prosody-auth (master, 56bdaa7) | `README.md:22` «GPLv2 or Later» | no tiene |
| tlania-config_helpers | 1 | IssabelFoundation/config_helpers (main, 94d6b7c) | `README.md:23` «GPLv2 or Later» | GPL v3 |
| tlania-geoip | 1 | IssabelFoundation/geoip (master, a1110a2) | sin sección License | no tiene |

LICENSE-POLICY (sección 1) dice que un archivo sin cabecera es clase L y no recibe licencia automática, y R-008 aplicó la concesión del README solo a los 50 archivos heredados de framework y storage de la sección 12.2. Por eso no se aplicó nada. Texto de decisión propuesto para el propietario:

> Decisión (extensión de R-008): los archivos de texto heredados de un repositorio de IssabelFoundation que no llevan aviso propio se anotan en `REUSE.toml` como `GPL-2.0-or-later`, titular «Issabel Foundation and contributors» (y además el titular de Tlania cuando el historial muestre una modificación sustantiva de Tlania), con base en la sección License del README de su repositorio de origen («GPLv2 or Later», commit citado en la tabla 13.4). Se aplica a tlania-agenda, config_helpers, email_admin, endpointconfig2, firstboot, framework, my_extension, pbx, portknock, prosody-auth, reports, security, storage y system. No se aplica a medios (imágenes, audio, tipografías), a archivos que el origen tomó de terceros, ni a tlania-packetbl, tlania-geoip y tlania-control-panel, que no tienen esa concesión. Es una conclusión de ingeniería sujeta a revisión legal y reversible, porque vive en `REUSE.toml`.

### 13.5 Temas tania, tania2 y tania3 de tlania-framework

Los tres temas se agregaron en ce79b22 (2026-11-19, «built on tenant»). Cada archivo se comparó con los temas `tenant` y `farsi_rtl` de todo el historial del origen (contenido idéntico en cualquier ruta; misma ruta con el nombre de marca del origen y similitud de texto >= 0.6; o ninguna contraparte).

| Resultado | Archivos | Con marcador | Ya anotados |
|---|---:|---:|---:|
| Idéntico a un archivo del origen | 591 | 552 (549 medios, 3 texto) | 39 |
| Modificado a partir del origen | 42 | 0 | 42 |
| Misma ruta, contenido reemplazado (`_common/help.tpl`, `images/tlania_logo_pattern.png`) | 6 | 3 (los PNG) | 3 |
| Sin contraparte en el origen (mascota, iconos, fuentes, CSS y JS de Tlania) | 338 | 248 (246 medios, 2 texto) | 90 |
| **Total** | **977** | **803** | **174** |

Los 552 idénticos son heredados (medios, que LICENSE-POLICY excluye de la GPL automática) y los 248 sin contraparte entran en la decisión del grupo «historial solo de Tlania» y en la del arte de marca (13.2).

### 13.6 Decisiones del propietario que siguen pendientes

Resueltas el 2026-12-04: las respuestas del propietario están en LICENSE-POLICY.md, sección 6 (D-A a D-F), y su aplicación en 13.7.

1. jscalendar (74 archivos): el origen dice «GNU Lesser General Public License» sin versión. ¿Se mantiene NOASSERTION (marcador) o se registra `LGPL-2.0-or-later`, apoyándose en la cláusula de la LGPL que permite elegir cualquier versión cuando el programa no la indica? En cualquier caso, ¿se corrige `debian/copyright` de tlania-framework, que hoy dice `LGPL-2.1-or-later`?
2. Datos de la fuente DejaVu de TCPDF (`dejavusans.z`, `dejavusans.ctg.z`): ¿se registra `LicenseRef-DejaVu-Fonts` con el texto íntegro de `fonts/dejavu-fonts-ttf-2.34/LICENSE` en `LICENSES/`, se registra solo `Bitstream-Vera` (sin las partes Arev y de dominio público) o se mantiene NOASSERTION?
3. Texto heredado sin aviso (605 archivos de 14 repositorios con concesión en el README): ¿se adopta el texto de decisión de 13.4 tal como está, se adopta solo para tlania-framework y tlania-storage (los repositorios de la decisión R-008 original) o se pide antes la confirmación a IssabelFoundation?
4. Temas tania de tlania-framework: ¿los 552 medios idénticos a los del tema `tenant` del origen siguen la decisión sobre medios heredados de 13.2 (sí o no), y los 248 archivos sin contraparte en el origen (mascota, iconos y fuentes de Tlania) siguen la decisión sobre archivos con historial solo de Tlania y arte de marca (sí o no)?

### 13.7 Aplicación de las decisiones del propietario (2026-12-04)

Cada archivo con el marcador se comparó con todo el historial del origen (contenido idéntico, ruta equivalente, similitud de texto >= 0.6, contraparte con el mismo nombre, autores no Tlania en git) antes de aplicarle D-A, D-C o D-B. Los años de Tlania salen de sus commits (2026). tlaniaPBX queda fuera (revisión por módulo aparte). Cuentas con `reuse spdx` (reuse 6.3.0) sobre `origin/main` y sobre la rama del PR; un PR por repositorio, sin fusionar.

| Repositorio | PR | D-A | D-C | D-B | D-D | Otras | Marcador antes → después |
|---|---|---:|---:|---:|---:|---|---:|
| agenda | tlania-agenda#15 | 28 | 27 | 23 | 2 | | 85 → 5 |
| asterisk | tlania-asterisk#10 | | | | 2 | | 2 → 0 |
| config_helpers | tlania-config_helpers#11 | 3 | | 21 | 2 | | 26 → 0 |
| control-panel | tlania-control-panel#13 | | | 22 | 2 | | 58 → 34 |
| distro | tlania-distro#50 | | | 260 | 4 | | 277 → 13 |
| docs | tlania-docs#6 | | | 18 | | | 16 → 0 |
| email_admin | tlania-email_admin#15 | 50 | 44 | 29 | 2 | | 126 → 1 |
| endpointconfig2 | tlania-endpointconfig2#12 | 70 | 25 | 25 | 2 | | 139 → 17 |
| extras | tlania-extras#12 | | | 19 | 2 | | 21 → 0 |
| firstboot | tlania-firstboot#14 | 5 | | 24 | 2 | | 31 → 0 |
| framework | tlania-framework#36 y #37 | 98 | 645 | 112 | 2 | D-E 74, D-F 2 | 1,409 → 476 |
| geoip | tlania-geoip#9 | | | 20 | 2 | | 23 → 1 |
| my_extension | tlania-my_extension#12 | 8 | 4 | 22 | 2 | | 36 → 0 |
| packetbl | tlania-packetbl#9 | | | 21 | 2 | | 39 → 16 |
| pbx | tlania-pbx#22 | 66 | 44 | 27 | 2 | | 164 → 25 |
| portknock | tlania-portknock#10 | 3 | | 19 | 2 | | 24 → 0 |
| prosody-auth | tlania-prosody-auth#10 | 3 | | 20 | 2 | | 25 → 0 |
| release | tlania-release#12 | | | | 2 | | 2 → 0 |
| reports | tlania-reports#19 | 66 | 66 | 27 | 2 | | 180 → 19 |
| security | tlania-security#25 | 80 | 79 | 27 | 2 | | 192 → 4 |
| sounds-es-mx | tlania-sounds-es-mx#9 | | | | 2 | | 2 → 0 |
| storage | tlania-storage#12 | 7 | 1 | 22 | 2 | | 39 → 7 |
| system | tlania-system#25 | 107 | 138 | 26 | 2 | | 288 → 15 |
| **Total** | | **594** | **1,073** | **784** | **46** | **76** | **3,204 → 633** |

D-B también cubre archivos de Tlania que no tenían el marcador pero sí una anotación de repositorio sin titular (por eso tlania-docs suma 18 y no 16). En tlania-docs, el PR además corrige `reuse lint` (1314/1316 → 1316/1316).

Siguen con el marcador 633 archivos, porque ninguna decisión los cubre:

- Terceros incluidos con otra licencia o sin evidencia suficiente: banderas de países de los temas de framework (248), iconos Silk de Mark James (CC-BY-2.5, MED-08; framework 17, agenda), imágenes de facebox (MIT; framework 11, storage 7, system), Parsedown, fullcalendar y bootstrap-datetimepicker (agenda), traducciones de DataTables y `7_time-elapsed-dhms.js` (reports, pbx), banderas y `chosen-sprite.png` y el mapa de jsvectormap (security), imágenes de jQuery UI y `jquery2.javascript.js` de Stefan Petre (system), `sieve-php.lib.php` (email_admin, R-027), `setup/tftpboot/**` (endpointconfig2, R-016), música en espera (pbx, R-014), scripts AGI de terceros (pbx).
- Iconos derivados de Font Awesome Free (CC-BY-4.0, Fonticons, Inc.): 195 en `themes/*/images/tania/icons/` de framework y los de `docs/images/icons/` de distro. Requieren una decisión aparte (CC-BY-4.0 con atribución o redibujarlos).
- `tlania_logo_pattern.png` de los temas de framework (4): MED-10, la marca tiene otra licencia declarada en tlania-release; falta alinearla con D-D.
- Repositorios heredados sin concesión en el README del origen (control-panel 34, packetbl 16, geoip 1): D-A y D-C no se aplican fuera de los 14 repositorios.
- `docs/baseline/vm-2026-11/sqlite-schema.txt` de distro: volcado de esquema de terceros.

### 13.8 Terceros incluidos (2026-12-04)

Criterio: un archivo de terceros recibe la licencia de su origen solo si es idéntico byte a byte a una publicación del origen, o si lleva su propio aviso y el texto de licencia del origen lo confirma. Cada grupo se comparó con el historial completo del repositorio del origen o con su archivo de publicación (hash de git o sha256). Las anotaciones nuevas van al final de `REUSE.toml` y prevalecen sobre el marcador; no se borró ninguna línea de aviso. Cuentas con `tests/reuse_annotations_test.sh` de cada repositorio; un PR por repositorio, sin fusionar.

| Grupo | Repositorio y PR | Archivos | Evidencia | Licencia |
|---|---|---:|---|---|
| Silk Icon Set 1.3 (Mark James) | framework#39 (17), agenda#16 (1) | 18 | Idénticos a `icons/*.png` de `famfamfam_silk_icons_v013.zip` (copia de web.archive.org, sha256 `a79becb9…0c4f9a59`); cinco están renombrados (`core_add` = `add`, `queue_link` = `application_link`, …). `readme.txt`: «Creative Commons Attribution 2.5 License» | `CC-BY-2.5` |
| Imágenes de facebox | framework#39 (11), storage#13 (7), system#26 (9) | 27 | Idénticas a `b.png`, `bl.png`, `br.png`, `tl.png`, `tr.png`, `closelabel.gif` y `src/loading.gif` del historial de https://github.com/defunkt/facebox; `LICENSE` MIT (2007-2010 Chris Wanstrath, Kyle Neath) | `MIT` |
| Parsedown | framework#39 | 1 | Idéntico a `Parsedown.php` de la etiqueta 1.8.0 de https://github.com/erusev/parsedown; su cabecera remite al `LICENSE`, MIT («2013-2018 Emanuil Rusev») | `MIT` |
| Banderas de idioma de los temas | framework#39 | 244 | 61 de los 62 PNG de cada tema son idénticos a `flags/*.png` del módulo languageicons de Drupal (https://git.drupalcode.org/project/languageicons; 60 en la etiqueta 7.x-1.1; `br`, `cn` y `en2` son `pt-br`, `zh-hans` y `en`). La publicación 6.x-2.1 trae `LICENSE.txt` (GPL v2) y https://www.drupal.org/about/licensing: «GPL version 2 or later». `en.png` (16x16, 4 archivos) no tiene contraparte | `GPL-2.0-or-later` |
| FullCalendar 1.6.4 | agenda#16 | 2 | Aviso propio «(c) 2013 Adam Shaw», «Docs & License: http://arshaw.com/fullcalendar/»; `license.txt` de `fullcalendar-1.6.4.zip` (sha256 `276a45fb…4e9a928068`) es MIT. El CSS lleva dos reglas de Issabel y el JS el parche de Tlania para jQuery 3 | `MIT` |
| Imágenes del tema base de jQuery UI | system#26 | 2 | Idénticas a `themes/base/images/ui-bg_glass_*` de `jquery-ui-1.8.24.zip` (sha256 `22e4d594…8436f0f8`): «Dual licensed under the MIT or GPL Version 2 licenses», con `MIT-LICENSE.txt` y `GPL-LICENSE.txt` | `MIT OR GPL-2.0-only` |
| Chosen | security#26 | 1 | `chosen-sprite.png` idéntico al de las etiquetas v0.9.4 y v0.9.5 de https://github.com/harvesthq/chosen; `LICENSE.md` MIT (2011 Harvest) | `MIT` |
| Mapa `world` de jsVectorMap | security#26 | 1 | Idéntico a `dist/maps/world.js` de `jsvectormap-1.7.0.tgz` de npm (sha256 `111f6d1f…459685db`); `LICENSE` y `package.json` MIT (2020 Mustafa Omar) | `MIT` |
| Sprite de banderas de msDropdown | security#26 | 1 | `flagssprite_small.png` idéntico a `dist/images/icons/flagssprite_small.png` de https://github.com/marghoobsuleman/ms-Dropdown (v4.0.0): `MIT-LICENSE.txt` y `GPL-LICENSE.txt` (v2); las banderas son de famfamfam.com | `MIT OR GPL-2.0-only` |
| Traducciones de DataTables | pbx#23 (12), reports#20 (12) | 24 | `datatables.{br,ca,cn,da,de,es,fa,fr,it,ja,ru,sr}.json` son idénticos a `i18n/*.lang` de https://github.com/DataTables/Plugins (commits de 2012 a 2020) salvo el comentario de cabecera, que JSON no admite; `License.txt` MIT (SpryMedia Limited). Los traductores de cada cabecera quedan como titulares | `MIT` |
| `7_time-elapsed-dhms.js` | pbx#23 (1), reports#20 (1) | 2 | Idéntico a `sorting/time-elapsed-dhms.js` del commit 7c6bfd5 (2016-12-22, caochenghua) de DataTables/Plugins | `MIT` |
| **Total** | | **323** | | |

Marcador antes → después: framework 476 → 203, pbx 25 → 12, reports 19 → 6, system 15 → 4, agenda 5 → 2, security 4 → 1, storage 7 → 0 (se retira `LICENSES/LicenseRef-Tlania-Unresolved.txt`, que quedó sin uso). Total de UL-058 fuera de tlaniaPBX: 633 → 310.

Siguen con el marcador, por falta de evidencia suficiente, 37 archivos de terceros de esta ronda. El borrador de decisiones del propietario (E-1 a E-8, con opciones y recomendación) está en `~/tlania-lab/legal/ul058-remaining-decisions.md` (fuera del repositorio):

- E-1, copias modificadas sin aviso propio: `facebox.css` de system (facebox e4e7aac más 8 líneas), `flags.css` de security (msDropdown 4.0.0 modificado) y `bootstrap-datetimepicker.min.js` de agenda (smalot cf5963a con el parche de jQuery 3).
- E-2, `jquery2.javascript.js` de system: cabecera de Interface Elements (Stefan Petre, «MIT and GPL» sin versión) sobre código del módulo del origen (clase M).
- E-3, `sieve-php.lib.php` de email_admin (R-027): la cabecera de sieve-php 0.1.0 dice «GNU Public License», pero su `COPYING` es la LGPL 2.0; además, el aviso original se reescribió al portarlo.
- E-4, `setup/tftpboot/**` de endpointconfig2 (R-016, 16): firmware SIP de Cisco, tono, fondos de Fanvil y Grandstream y plantillas, sin licencia.
- E-5, música en espera de pbx (R-014, 3): sin autor ni licencia.
- E-6, scripts AGI de pbx (6): cinco sin aviso; `imap.agi` con «GNU Public License» sin versión.
- E-7, `docs/baseline/vm-2026-11/sqlite-schema.txt` de distro: volcado de esquemas de los módulos.
- E-8, `themes/*/images/flags/en.png` de framework (4, sin contraparte en languageicons) y `datatables.uk.json` de pbx y reports (2, agregados por el origen en 2024 y distintos de DataTables).

Fuera de esta ronda siguen con el marcador los iconos derivados de Font Awesome, `tlania_logo_pattern.png`, los repositorios sin la concesión del README (control-panel 34, packetbl 16, geoip 1) y otros terceros sueltos: `select2.png`, `modalbox_bg.png`, las imágenes de ordenamiento de DataTables, `audioplayer.css` de AmplitudeJS, `vsftpd.conf`, `RSS.png` y `twitter-icon.png`.

### 13.9 Aplicación de las decisiones D-G, D-H y D-I (2026-12-04)

Respuestas del propietario en LICENSE-POLICY.md, sección 6. Cuentas con `reuse lint` y `tests/reuse_annotations_test.sh` de cada repositorio sobre `origin/main` y sobre la rama del PR; un PR por repositorio, sin fusionar.

**D-G (Font Awesome Free).** Método: se descargaron las publicaciones `@fortawesome/fontawesome-free` 6.7.2 y 5.15.4 del registro de npm (carpetas `svgs/solid`, `regular` y `brands`, 3,671 iconos), se rasterizó cada SVG y se comparó su silueta con la del pictograma de cada PNG (máscara del glifo claro dentro del emblema, recortada y normalizada a 48 x 48; intersección sobre unión, IoU). Después se revisó a la vista cada icono junto a sus tres mejores candidatos.

| Iconos | Archivos | Resultado | Licencia |
|---|---:|---|---|
| `themes/tania2/images/tania/icons/*.png` y `themes/tania3/images/tania/icons/*.png` (tlania-framework; los dos temas son idénticos byte a byte) | 130 | Los 65 pictogramas coinciden con un icono sólido de Font Awesome Free 6 (IoU de 0.76 a 0.96; por ejemplo `key`, `circle-info`, `puzzle-piece`, `voicemail`, `headset`, `tower-broadcast`, `comment-sms`, `lock`); la revisión visual confirmó los 65 | `CC-BY-4.0`, Fonticons, Inc. y Tlania (tlaniapbx/tlania-framework#38) |
| `docs/images/icons/*.png` (tlania-distro) | 12 | Versiones de 64 px del mismo diseño; los 12 coinciden (IoU de 0.66 a 0.94, revisión visual) | `CC-BY-4.0`, Fonticons, Inc. y Tlania (tlaniapbx/tlania-distro#52) |
| `themes/tania/images/tania/icons/*.png` (tlania-framework) | 65 | Ilustraciones en 3D de otro diseño (sin `ATTRIBUTION.md` en su carpeta): ninguna reproduce la forma de un icono de Font Awesome Free (IoU máximo de 0.41 a 0.81, sin coincidencia visual de forma; `contenedores.png` dibuja una ballena parecida al logotipo de Docker) | Conservan el marcador. `debian/copyright` de tlania-framework ya no los declara CC-BY-4.0 |

**D-H (marca de Tlania, MED-10).** Los 4 `tlania_logo_pattern.png` (idénticos en los cuatro temas) pasan a `CC-BY-SA-4.0` con el titular de Tlania (tlaniapbx/tlania-framework#38). En tlania-release (tlaniapbx/tlania-release#13), el arte de `src/branding/` (4 SVG con etiqueta propia y 14 PNG e ICO) pasa de `GPL-3.0-or-later` a `CC-BY-SA-4.0` en las etiquetas SVG, `REUSE.toml`, `debian/copyright`, `COPYRIGHT.md`, `THIRD_PARTY.md` y `src/branding-README.md`; `render.sh` sigue `GPL-3.0-or-later`. Queda abierto: las 16 copias SVG de la marca en `themes/*/images/tlania/` de tlania-framework conservan su etiqueta propia `GPL-3.0-or-later` (y una cabecera con texto «version 2 or later»); cambiarlas toca la cabecera de esos archivos y requiere un cambio aparte.

**D-I (licencia del `LICENSE` del origen).**

| Repositorio | Origen | `LICENSE` o `COPYING` del origen | Resultado |
|---|---|---|---|
| tlania-packetbl | IssabelFoundation/packetbl (master, 38632ec) | `LICENSE`: texto de la GPL versión 3, sin declaración «or later»; concuerda con el paquete (las cabeceras de `packetbl.c` y `pbl_core.c` permiten la versión 3, y el spec del origen dice «GPL») | 15 archivos `GPL-3.0-only`, titular «Issabel Foundation and contributors» (más Tlania en los 14 que difieren del origen; `AUTHORS` es idéntico); `debian/copyright` actualizado (tlaniapbx/tlania-packetbl#10). `aclocal.m4` conserva el marcador: contiene la macro ACX_PTHREAD del GNU Autoconf Macro Archive (tercero) |
| tlania-control-panel | ISSABELPBX/panel-issabel5 (main, 25255fa; el remoto IssabelFoundation/panel-issabel5 ya no existe) | No hay `LICENSE` ni `COPYING`; su `README.md` dice «GPLv2 or Later» | Sin cambios: los 33 archivos heredados conservan el marcador (el 34.º, `images/loading.gif`, es de facebox, tercero). La concesión del README existe, pero D-A no incluye este repositorio: hace falta otra decisión del propietario |
| tlania-geoip | IssabelFoundation/geoip (master, a1110a2) | No hay `LICENSE` ni `COPYING` propios (el `COPYING` de `geoip-api-c-main/` es de la biblioteca de MaxMind incluida; el spec dice «GPLv2») | Sin cambios: `README.md` conserva el marcador |

Marcador antes → después: tlania-framework 476 → 342, tlania-distro 13 → 1, tlania-packetbl 16 → 1; tlania-control-panel (34) y tlania-geoip (1) sin cambios.

### 13.10 Aplicación de las decisiones E-1 a E-6 y de la extensión de D-A (2026-12-04)

Respuestas del propietario en LICENSE-POLICY.md, sección 6. Cuentas con `reuse lint` y `tests/reuse_annotations_test.sh` de cada repositorio sobre `origin/main` y sobre la rama del PR; un PR por repositorio, sin fusionar. Cada prueba de anotaciones se amplió primero (rojo) y pasa después (verde).

| Decisión | Repositorio y PR | Archivos | Aplicación | Licencia |
|---|---|---:|---|---|
| E-1 | tlania-system#27 | 1 | `backup_restore/.../css/facebox.css`: `diff` contra `facebox.css` de https://github.com/defunkt/facebox, commit e4e7aac: 5 rutas `url()` y 2 reglas CSS del origen | `MIT` (2007, 2008 Chris Wanstrath) |
| E-1 | tlania-security#27 | 1 | `sec_fb_banned/.../css/flags.css`, derivado de `dist/css/flags.css` de msDropdown 4.0.0; se retira `LICENSES/LicenseRef-Tlania-Unresolved.txt`, sin uso | `MIT OR GPL-2.0-only` (2009 Marghoob Suleman) |
| E-1 | tlania-agenda#17 | 1 | `calendar/.../js/bootstrap-datetimepicker.min.js`, derivado de smalot/bootstrap-datetimepicker cf5963a con el parche de jQuery 3; titulares de la cabecera de `js/bootstrap-datetimepicker.js` del origen y Tlania | `Apache-2.0` |
| E-2 | tlania-system#27 | 1 | `backup_restore/.../js/jquery2.javascript.js`: D-A (IssabelFoundation/system 5aba2dc, `README.md:22`), cabecera sin cambios; `debian/copyright` ya no dice `Expat or GPL-2.0-only` | `GPL-2.0-or-later` (titular del origen) |
| E-3 | tlania-email_admin#16 | 1 | Aviso original de `sieve-php.lib.php` restituido byte por byte (líneas 2 a 23 de `sieve-php-0.1.0.tar.gz`, sha256 `dbcb4c4f…99e0`; la prueba compara su sha256) tras el bloque de Tlania 1.1; solo cambian comentarios (tokens PHP idénticos); `LICENSES/LGPL-2.0-or-later.txt`; se retira el texto del marcador, sin uso | `LGPL-2.0-or-later` (Dan Ellis, The SquirrelMail Project Team, Tlania) |
| E-4 | tlania-endpointconfig2#13 | 16 | Retirados 12: firmware de Cisco (`P0S3-08-4-00.loads`, `.sb2`, `P0S3-08-8-00.zip`), `merlin2.pcm`, `RINGLIST.DAT`, 4 fondos, `F0V00X600000.cfg`, `f0X4hw1.100.cfg` y `797x_template.cnf.xml` (ningún código lo usa). Reescritos como archivos de Tlania: `XMLDefault.cnf.xml`, `DialTemplate.xml`, `dialplan.xml`, `syncinfo.xml`. Fanvil y Grandstream GXP2160 anuncian el fondo solo si el administrador lo copió a `/srv/tftp`; `debian/rules` ya no desempaqueta firmware y `debian/control` deja `unzip`; README con la sección «Firmware y archivos de los fabricantes» | Retirados; las 4 plantillas `GPL-2.0-or-later` (Tlania) |
| E-5 | tlania-pbx#24 | 3 | Mismos nombres y formato (WAV PCM de 16 bits, mono, 8000 Hz), convertidos con ffmpeg desde Wikimedia Commons (SHA-1 de Commons comprobado): `do_tlania_dream_of_electric_sheep.wav` = «Dream Catcher» (https://commons.wikimedia.org/wiki/File:Kevin_MacLeod_-_Dream_Catcher_(cc-by)_(incompetech).ogg), `la_terminal.wav` = «Backed Vibes Clean» (https://commons.wikimedia.org/wiki/File:Kevin_MacLeod_-_Backed_Vibes_Clean.ogg), `little_tlania.wav` = «Clean Soul» (https://commons.wikimedia.org/wiki/File:Kevin_MacLeod_-_Clean_Soul.ogg); `LICENSES/CC-BY-3.0.txt` | `CC-BY-3.0` (Kevin MacLeod, incompetech.com) |
| E-6 | tlania-pbx#24 | 6 | Retirados `festival-script.pl`, `festival-weather-script.pl`, `weather.agi`, `wakeconfirm.agi`, `wakeup.php` e `imap.agi`. `git grep` en los 24 repositorios: fuera de las pruebas e inventarios, solo el contexto de ejemplo `[weather-wakeup]` de `framework/amp_conf/astetc/extensions_custom.conf.sample` de tlaniaPBX, que ningún contexto incluye; `hotelwakeup` usa sus propios scripts | Retirados |
| D-A (extensión) | tlania-control-panel#14 | 33 | Origen https://github.com/ISSABELPBX/panel-issabel5 (main, 25255fa), `README.md:22` «GPLv2 or Later». 26 idénticos al origen (24 imágenes, `faq.css`, `style.css`) con el titular del origen; 7 modificados (`README.md`, `help/en.hlp`, `help/es.hlp`, `AGI_AsteriskManager2.class.php`, `javascript.js`, `jquery.faq.js`, `panel.tpl`) también con el de Tlania | `GPL-2.0-or-later` |
| **Total** | | **63** | | |

Marcador antes → después (entradas de REMAINING): control-panel 34 → 1, endpointconfig2 17 → 1, pbx 12 → 3, system 4 → 2, agenda 2 → 1, email_admin 1 → 0, security 1 → 0. Total de entradas fuera de tlaniaPBX: 82 → 19 (algunas son patrones, por ejemplo las 4 `en.png` y los iconos del tema tania de framework).

Siguen con el marcador:

- Pendientes de decisión: E-7 (`docs/baseline/vm-2026-11/sqlite-schema.txt` de distro) y E-8 (`flags/en.png` de framework y `datatables.uk.json` de pbx y reports).
- Terceros fuera de esta ronda: `select2.png` (agenda), `modalbox_bg.png` (endpointconfig2), las 5 imágenes de ordenamiento de DataTables (reports), `audioplayer.css` de AmplitudeJS y `setup/etc/vsftpd.conf` (pbx), `RSS.png` y `twitter-icon.png` (system), `loading.gif` de facebox (control-panel, en otro cambio) y `aclocal.m4` (packetbl).
- Sin concesión del origen: `README.md` de geoip (D-I) y los iconos 3D del tema tania de framework (D-G).

Pendiente fuera del registro de licencias: los sistemas ya instalados conservan en `/srv/tftp` el firmware que copió la versión anterior de tlania-endpointconfig2 (la actualización no borra datos del administrador).

### 13.11 Aplicación de las decisiones E-7 y E-8 y terceros sueltos (2026-12-04)

Respuestas del propietario en LICENSE-POLICY.md, sección 6 (E-7 y E-8, respuesta literal «Reemplazar o reescribir (Recomendado)»). Mismo criterio que 13.8 para los terceros sueltos: bytes idénticos a una publicación del origen, o aviso propio más el texto de licencia del origen. Cuentas con `reuse lint` y `tests/reuse_annotations_test.sh` de cada repositorio; cada prueba se amplió primero (rojo) y pasa después (verde), y fija el sha256 de los archivos reemplazados. Un PR por repositorio, sin fusionar.

| Decisión o grupo | Repositorio y PR | Archivos | Aplicación y evidencia | Licencia |
|---|---|---:|---|---|
| E-7 | tlania-distro (este cambio) | 1 | `docs/baseline/vm-2026-11/sqlite-schema.txt` (a5825a6) es la salida de `sqlite3 .schema` de las 20 bases de `/var/www/db` de la VM de referencia: solo encabezados `## /var/www/db/<base>.db` y 62 sentencias `CREATE` que SQLite ejecuta sin error, más la línea interna `CREATE TABLE sqlite_sequence(name,seq);` que solo escribe SQLite; no contiene texto copiado de terceros. Ya nada usa el marcador en distro, así que se retira `LICENSES/LicenseRef-Tlania-Unresolved.txt` | `GPL-3.0-or-later` (2026 Tlania) |
| E-8 | tlania-framework#40 | 4 | `themes/*/images/flags/en.png` (16x16, sin contraparte) se reemplaza, con el mismo nombre, por `flags/en.png` de https://git.drupalcode.org/project/languageicons (etiquetas 6.x-1.0 a 8.x-1.0-beta3, incluida 7.x-1.1; sha256 `57ea54a1…d332ffea`), la misma imagen que `en2.png`. languageicons no tiene `gb.png`: su bandera del Reino Unido es `en.png`. Ningún código usa las banderas por tamaño | `GPL-2.0-or-later` (colaboradores de languageicons) |
| E-8 | tlania-pbx#25, tlania-reports#21 | 2 | `lang/datatables.uk.json` se reemplaza por `i18n/uk.json` de https://github.com/DataTables/Plugins, commit 7d5b0c7 (2023-02-03), idéntico byte a byte (sha256 `85e5aa8b…54cda179`; `License.txt` MIT, SpryMedia Limited). Es la última versión con las claves de DataTables 1.x. Los módulos lo cargan con `language.url`; DataTables 1.10.24 pasa la respuesta por `_fnLanguageCompat` y `_fnCamelToHungarian`, así que no hace falta convertirlo. Frente al archivo anterior faltan `infoPostFix` (vacía por omisión) y `select.rows`, que se mostrarán en inglés | `MIT` (SpryMedia Limited y colaboradores de DataTables/Plugins) |
| Imágenes de ordenamiento de DataTables | tlania-reports#21 | 5 | `sort_asc`, `sort_asc_disabled`, `sort_both` y `sort_desc` son idénticas a `media/images/` de la etiqueta 1.10.21 de https://github.com/DataTables/DataTables (`license.txt` MIT, «2008-2015 SpryMedia Limited»). `sort_desc_disabled.png` era la página HTML de GitHub «DataTables/sort_desc_disabled.png at master» guardada como .png; se reemplaza por la imagen de esa etiqueta. Ningún código las referencia. reports queda sin archivos con el marcador y retira su texto de `LICENSES/` | `MIT` |
| **Total** | | **12** | | |

Entradas de REMAINING fuera de tlaniaPBX: 19 → 10.

Siguen con el marcador, por falta de evidencia suficiente (comparación con el historial completo del origen; descargas en un directorio temporal, fuera del repositorio):

- `select2.png` (agenda): no coincide con ninguno de los dos `select2.png` del historial de https://github.com/select2/select2.
- `modalbox_bg.png` (endpointconfig2): https://github.com/okonet/modalbox no tiene esa imagen en su historial.
- `audioplayer.css` (pbx): parecido (similitud 0.69) a `examples/single-song/css/app.css` de https://github.com/521dimensions/amplitudejs, pero no idéntico y sin aviso propio. Además carga `play.svg` y `pause.svg` desde 521dimensions.com.
- `setup/etc/vsftpd.conf` (pbx): traducción al español del archivo de ejemplo de vsftpd, sin aviso. Ya no son los bytes del origen.
- `RSS.png` y `twitter-icon.png` (system): origen no identificado; el segundo es un logotipo de marca de terceros.
- `aclocal.m4` (packetbl): solo contiene la macro ACX_PTHREAD con la URL de ac-archive y sin aviso. Las 8 versiones de `m4/acx_pthread.m4` del historial de https://github.com/autoconf-archive/autoconf-archive (2007 a 2009) difieren en 50 líneas: es una versión anterior.
- Sin cambios en esta ronda: `loading.gif` de facebox (control-panel), `README.md` de geoip (D-I) y los iconos 3D del tema tania de framework (D-G).

## 14. tlaniaPBX: licencias por módulo (UL-058 / R-010)

Revisión de los 79 módulos de tlaniaPBX en `origin/main` `a75d45fc` (2026-12-04). Las preguntas D1 a D7 tuvieron respuesta del propietario ese mismo día; el registro literal de las respuestas está en `LICENSE-POLICY.md`, sección 6.1. Se aplicaron en tlaniapbx/tlaniaPBX#48. Origen comparado: issabelPBX `0f77edaade296e929f2159f3165ceecc7f74b267`, cuyo árbol es idéntico al del último commit del origen en tlaniaPBX (`d9622c51`, árbol `b27ff6c9`).

| Decisión | Qué se aplicó en tlaniaPBX | Archivos |
|---|---|---:|
| D1 «GPL-2.0-only (Recomendado)» | `digium_phones` registrado `GPL-2.0-only` en `REUSE.toml` y `debian/copyright`: 10 PHP con aviso de Digium, Inc. (2011), `functions.inc.php` (Digium 2011 y Schmooze 2013) y 26 archivos del origen sin aviso propio. Las 4 imágenes siguen `CC-BY-2.5` | 37 |
| D2/D3 «Mixto (Recomendado)» | Los 17 PHP GPL-2.0-only quedan registrados como tales (se agregan los 3 de `tts`, titular Issabel Foundation 2021). La reescritura, el reemplazo de `php-asmanager.php` y el paquete opcional van en otros cambios (tlaniaPBX#45, #46 y #49), cada uno con los metadatos de los archivos que cambia. Las peticiones de permiso «or later» a Sangoma y a la Issabel Foundation están redactadas y no se han enviado | 17 |
| D4 «Solo si coinciden (Recomendado)» | Archivos sin aviso (sin copyright ni licencia en los primeros 6,000 bytes) que existen con la misma ruta en issabelPBX, en módulos cuyo `module.xml` y `LICENSE` concuerdan y son idénticos al origen: `GPL-3.0-or-later` 333, `GPL-2.0-or-later` 101, `AGPL-3.0-or-later` 22, `AGPL-3.0-only` 9. Titular `NOASSERTION` | 465 |
| D5 «Reemplazarlas (Recomendado)» | Se aplica en tlaniaPBX#47, no en #48: retira las 108 grabaciones y agrega 100 propias con sus metadatos (D8). Mientras #47 no se fusione, `debian/copyright` las sigue cubriendo con `Files: *` y `REUSE.toml` con el marcador | 108 |
| D8 «CC-BY-SA-4.0 (Recomendado)» | Las 100 grabaciones propias son `CC-BY-SA-4.0`, titular `2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>`, en `REUSE.toml` y `debian/copyright`, con `LICENSES/CC-BY-SA-4.0.txt` (tlaniaPBX#47; lo comprueba `tests/own_voice_prompts_test.sh`) | 100 |
| D6 (defecto, sin decisión) | Se restauraron byte por byte, desde el blob anterior a `8bfeeeba`, 85 avisos «License for all code of this IssabelPBX module…», las 4 líneas del aviso AGPL de `trunkbalance/agi-bin/sqltrunkbal.php` y 69 `<publisher>` (68 «Issabel Foundation» y 1 «IssabelPBX»). Los 85 PHP que Tlania modificó reciben el bloque 1.1 de HEADER-STANDARD. Los `module.xml` no llevan cabecera: ningún `module.xml` del repositorio la tiene | 155 archivos, 158 líneas |
| D7 «AGPL-3.0-only (Recomendado)» | `iaxsettings` y `managersettings` son `AGPL-3.0-only`; se agrega `LICENSES/AGPL-3.0-only.txt` (`reuse lint` lo pedía). Las traducciones sv_SE conservan su propio aviso «or later» | 11 |

Resultado: en tlaniaPBX, los archivos que solo tienen el marcador `LicenseRef-Tlania-Unresolved` bajan de 1,443 a 848 (`reuse spdx` 6.3.0).

Diferencia con el recuento de 526 de la pregunta D4. Ese recuento incluía los 23 archivos de los 4 módulos sin licencia de módulo (`bosssecretary`, `customerdb`, `dialplaninjection`, `inventorydb`) y los de `hotelwakeup` y `trunkbalance`, que no tienen `LICENSE`. La condición «Solo si coinciden» los excluye. También se excluyeron:

- los archivos cuya ruta cambió con el renombrado;
- los que ya tenían otra anotación;
- el código de terceros: 5 copias de SortableJS, que quedan MIT como dice `THIRD_PARTY.md`; 4 temas de jsTree 1.0; `cdr/assets/css/daterangepicker.css`; y `recordings/assets/js/webrecord.js`, de origen sin verificar.

Gate `no_issabel`: los avisos y los `<publisher>` restaurados contienen el nombre del origen. Se agregaron tres líneas explícitas a `rename/keep.txt`: el aviso del módulo en `**/*.php`, los 69 `module.xml` nombrados uno por uno y las 4 líneas de `sqltrunkbal.php`. La copia `tests/no_issabel/keep.txt` de tlaniaPBX es igual a la sección de componentes de esa fuente. El renombrador sigue cambiando a «Tlania» el `<publisher>` de cualquier `module.xml` nuevo, como pide la prueba `test_vendor_and_publisher_become_tlania`. Nota: esa regla del renombrador decía «we distribute/publish, they become Tlania»; la restauración de los 69 `<publisher>` la sustituye solo para esos archivos.

Sigue pendiente:

- respuesta de Sangoma (digium_phones) y de la Issabel Foundation (tts);
- confirmación de un abogado del criterio de obra combinada;
- fusión de tlaniaPBX#47 (grabaciones, D5 y D8) y de los reemplazos de los PHP GPL-2.0-only pequeños (#46) y de `php-asmanager.php` (#49).

Otras alteraciones del renombrado dentro de bloques de comentarios con aviso no se tocaron:

- títulos de las plantillas `.po` («IssabelPBX language template…»): 402 líneas, la mayoría en `.po`;
- la línea de descripción «IssabelPBX Digium Phones Config Module» de los 10 PHP de digium_phones;
- «Dynamic Route Module for IssabelPBX» en dynroute.

Esas líneas no son el texto de la concesión. Se registran aquí para una decisión posterior.

### 14.1 Extensión de D4 a los archivos con solo una línea de copyright (2026-12-11)

Pregunta al propietario, literal: «¿La extendemos a los archivos heredados cuyo único aviso es "Copyright Issabel Foundation" sin licencia? Aplicaría cuando existen en el origen de issabelPBX y su `module.xml` y su `LICENSE` dicen GPLv3». Respuesta, literal: «si extiende D4». Registro en `LICENSE-POLICY.md`, sección 6.1, fila «D4 (extensión)».

Criterio, que se comprueba archivo por archivo:

1. el archivo es heredado: su ruta existe en el mismo módulo de issabelPBX `0f77edaa` (árbol idéntico al de `d9622c51` en tlaniaPBX);
2. su único aviso en el origen es una o varias líneas de copyright, sin licencia ni mención de la GPL en todo el archivo;
3. el `<license>` del `module.xml` del módulo dice GPLv3 (`GPLv3+`) y su `LICENSE` es la GPL versión 3, ambos idénticos a los del origen.

Si se cumple todo, el archivo es `GPL-3.0-or-later`; el aviso original no se toca y los titulares del origen se copian tal cual en `SPDX-FileCopyrightText`. No cubre: los archivos sin ningún aviso de `framework`, que siguen excluidos de D4 (salvo los tres de la segunda extensión, abajo); los módulos cuya licencia no es GPLv3.

| Archivo de tlaniaPBX | Aviso del origen | `module.xml` / `LICENSE` | Resultado |
|---|---|---|---|
| `daynight/page.daynight.php` | «Copyright 2022 Issabel Foundation» | `GPLv3+` / GPL v3, idénticos | Pasa de `LicenseRef-Tlania-Unresolved` (tlaniaPBX#128) a `GPL-3.0-or-later`; se retira su anotación en `REUSE.toml` |
| `vmblast/page.vmblast.php` | «Copyright 2022 Issabel Foundation» | `GPLv3+` / GPL v3, idénticos | Igual que el anterior |
| `core/page.trunks.php` | 4 líneas: Greg MacLellan 2004, Coalescent Systems 2004, Schmooze 2006-2014, Nicolas Gudino 2020 | `GPLv3+` / GPL v3, idénticos | Ya declaraba `GPL-3.0-or-later` (tlaniaPBX#35); ahora lo respalda esta extensión. Sin cambios |
| `recordings/page.recordings.php` | 2 líneas: Issabel Foundation 2023, Coalescent Systems 2004 | `GPLv3+` / GPL v3, idénticos | Ya declaraba `GPL-3.0-or-later`; ahora lo respalda esta extensión. Sin cambios |
| `queues/page.queues.php` | 2 líneas: Coalescent Systems 2004, Issabel Foundation 2022 | `GPLv2+` / GPL v2, idénticos | Fuera de la extensión (el módulo no es GPLv3). Conserva `GPL-2.0-or-later` |
| `dahdiconfig/page.dahdi.php` | ninguno | `GPLv3+` / GPL v3, idénticos | Fuera de la extensión: no tiene aviso, así que lo cubre D4 tal cual. Conserva `GPL-3.0-or-later` |

La compuerta `tests/license_decisions_test.sh` de tlaniaPBX comprueba los cuatro archivos cubiertos: licencia `GPL-3.0-or-later`, ninguna anotación de `REUSE.toml` con el marcador que los nombre y el aviso original presente.

Segunda extensión, también del 2026-12-11. Pregunta al propietario, literal: «¿Los marco como "sin resolver", como dicta la política actual, o extiende D4 también a esos tres archivos para dejarlos en GPL-3.0-or-later?», sobre `framework/amp_conf/htdocs/admin/libraries/components.class.php`, `framework/amp_conf/htdocs/admin/views/header.php` y `framework/amp_conf/htdocs/admin/views/menu.php`. Respuesta, literal: «si extiende D4 tambien a framework».

| Archivo de tlaniaPBX | Aviso del origen | `module.xml` / `LICENSE` | Resultado |
|---|---|---|---|
| `framework/amp_conf/htdocs/admin/libraries/components.class.php` | ninguno | `GPLv3+` / GPL v3, idénticos | `GPL-3.0-or-later`; su bloque de Tlania ya lo declaraba desde tlaniaPBX#35. Sin cambios en el archivo |
| `framework/amp_conf/htdocs/admin/views/header.php` | ninguno | `GPLv3+` / GPL v3, idénticos | Igual que el anterior |
| `framework/amp_conf/htdocs/admin/views/menu.php` | ninguno | `GPLv3+` / GPL v3, idénticos | Igual que el anterior |

La extensión se limita a esos tres archivos: el resto de los archivos sin aviso de `framework` sigue excluido de D4 salvo nueva decisión. `tests/license_decisions_test.sh` de tlaniaPBX comprueba que los tres son `GPL-3.0-or-later` y que ninguna anotación de `REUSE.toml` con el marcador los nombra.
