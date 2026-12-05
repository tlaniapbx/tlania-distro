# Informe ejecutivo de auditoría: licencias, copyright y autoría de los repositorios de Tlania

Fecha: 28 de noviembre de 2026. Rama auditada: `chore/license-compliance` (22 repositorios desde `debian13`; `tlania-distro` desde `main`). Versión técnica en inglés: `docs/legal/AUDIT-REPORT.md`.

**Este informe es un inventario técnico y un registro de control de ingeniería. No es una certificación jurídica de cumplimiento ni asesoría legal.** Un inventario técnicamente completo no equivale a una opinión jurídica (especificación S12). Cada afirmación sobre una licencia proviene del texto encontrado en los repositorios; cuando el texto no decide, el campo queda como NOASSERTION y el caso aparece en el registro de riesgos.

## 1. Resumen ejecutivo

- Se auditaron 23 repositorios y se clasificaron 9,566 archivos versionados (categorías A a M) con `tools/license-audit` en modo de simulación (dry-run).
- Cabeceras aplicadas: 21 commits, 1,236 archivos, 10,422 líneas agregadas y 0 líneas eliminadas. Solo se insertaron líneas de comentario. No se eliminó ningún copyright original, autor, aviso de licencia ni excepción.
- 20 textos de licencia distintos en `LICENSES/` de 22 repositorios; `REUSE.toml` en 22 repositorios (`tlania-distro` aún no lo tiene).
- 35 riesgos registrados: 2 críticos, 15 altos, 11 medios, 5 bajos y 2 informativos (`docs/legal/LEGAL-RISKS.md`).
- Preparación para publicación: 0 repositorios "Preparado para revisión", 3 "Preparado con observaciones", 6 "Requiere correcciones", 13 "Requiere revisión jurídica" y 1 "Bloqueado" (tlaniaPBX).
- Este informe no libera ningún repositorio para publicación. Publicar en GitHub sigue siendo una decisión del titular (S14).

## 2. Alcance y método

| Concepto | Valor |
|---|---|
| Repositorios | 23: tlaniaPBX, tlania-framework, tlania-pbx, tlania-control-panel, tlania-my_extension, tlania-agenda, tlania-reports, tlania-security, tlania-geoip, tlania-packetbl, tlania-portknock, tlania-email_admin, tlania-prosody-auth, tlania-endpointconfig2, tlania-extras, tlania-storage, tlania-system, tlania-firstboot, tlania-config_helpers, tlania-asterisk, tlania-sounds-es-mx, tlania-release, tlania-distro |
| Herramienta | `tools/license-audit/audit.py --dry-run` (Python 3, biblioteca estándar), 121 pruebas unitarias |
| Regla de licencia (S19) | El texto de la cabecera de cada archivo decide su identificador SPDX ("versión 2 ... cualquier versión posterior" equivale a GPL-2.0-or-later; "versión 2" sin cláusula posterior equivale a GPL-2.0-only). Sin cabecera no se asigna licencia (clase L o M), salvo por una decisión registrada del propietario (`docs/legal/LICENSE-POLICY.md` sección 6; D-B solo tras comparar con el origen). Las etiquetas de LICENSE, NOTICE, README y debian/copyright nunca prevalecen sobre una cabecera |
| Regla de edición (S18) | Solo cambian los comentarios de copyright y licencia; ningún token de código cambia |
| Exclusiones | Los repositorios de terceros y los upstream nunca se modifican |

## 3. Archivos analizados por categoría

A heredado sin modificar, B heredado y modificado, C original de Tlania, D de terceros incluido (vendored), E medios o binarios, F generado, G textos legales, H documentación, I datos, enlaces o vacíos, J empaquetado Debian, K metadatos del repositorio, L licencia u origen desconocido, M contradicción.

| A | B | C | D | E | F | G | H | I | J | K | L | M | Total |
|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|
| 92 | 648 | 1,120 | 1,204 | 2,133 | 69 | 473 | 430 | 46 | 241 | 151 | 2,930 | 29 | 9,566 |

Lectura: 1,120 archivos son obra original de Tlania (C); de ellos, 588 ya tienen la cabecera de Tlania (418 dentro del archivo y 170 mediante archivo `.license`) y 532 están bloqueados por `needs-license-decision` (sección 8). Los 2,930 archivos de clase L no tienen licencia decidible y los 29 de clase M contradicen otra evidencia; ninguno recibe licencia automática. Los 2,133 medios o binarios (E) nunca reciben una licencia de código. Identificadores SPDX decididos por la herramienta a partir de cabeceras: GPL-3.0-or-later 477, GPL-2.0-or-later 357, GPL-2.0-only 346, AGPL-3.0-or-later 3, MIT 2 e ISC 1; 8,379 archivos no tienen ninguno. Una lectura errónea de la herramienta (`LGPL-2.6-only` en `tlaniaPBX/superfecta/includes/rain.tpl.class.php`) se registró como NOASSERTION.

## 4. Cabeceras aplicadas e identificadores SPDX

Contado con `git log --grep 'add Tlania' --numstat` en cada repositorio:

| Medida | Valor |
|---|--:|
| Repositorios con commit de cabeceras | 21 (ninguno en tlania-asterisk ni en tlania-sounds-es-mx, que no tienen archivos elegibles) |
| Commits de cabeceras | 21 |
| Archivos con cabecera agregada | 1,236 (tlaniaPBX 478, tlania-distro 361, framework 86, system 61, security 47, email_admin 31, reports 28, pbx 24, endpointconfig2 19, release 19, packetbl 16, agenda 15, config_helpers 13, geoip 10, control-panel 7, my_extension 6, portknock 6, extras 4, storage 3, firstboot 1, prosody-auth 1) |
| Líneas agregadas / eliminadas | 10,422 / 0 |
| Identificadores SPDX escritos en cabeceras | GPL-3.0-or-later 631, GPL-2.0-or-later 308, GPL-2.0-only 293, AGPL-3.0-or-later 3, ISC 1 (5 distintos) |
| Textos de licencia en `LICENSES/` | 20 distintos (AGPL-3.0-or-later, Apache-2.0, Autoconf-exception-generic, BSD-2-Clause, BSD-3-Clause, CC-BY-SA-3.0, FSFUL, GPL-2.0-only, GPL-2.0-or-later, GPL-3.0-or-later, HPND-sell-variant, ISC, LGPL-2.1-only, LGPL-3.0-only, LGPL-3.0-or-later, MIT, OFL-1.1, PHP-3.0, Zlib y LicenseRef-Tlania-Unresolved) en 22 repositorios |
| Documentos legales por repositorio | COPYRIGHT.md en 22, REUSE.toml en 22, `docs/legal/PROVENANCE.md` en 23, NOTICE en 23, debian/copyright (DEP-5) en 22 |
| Archivos heredados modificados (clase B) | 648 (`reports/license-audit/modified-files.csv`) |
| Cadenas de titulares de copyright distintas | 217 (`copyright-inventory.csv`) |

## 5. Auditorías de Debian, ISO y medios

- Debian: 33 paquetes auditados (`debian-packages.csv`); el responsable `Evert Daniel Romero Garrido <tlaniapbx@gmail.com>` figura en control y en los pies del changelog de 22 de 22 repositorios; 211 apariciones correctas del correo dentro de `debian/` y ninguna con la forma errónea `taniapbx@`. Solo se hizo revisión estructural de DEP-5 (lintian y cme no están disponibles sin red). Hallazgos F01 a F15 y F18.
- ISO: 45 filas (`iso-packages.csv`); no se construyó ninguna ISO para esta auditoría, por lo que el cierre de paquetes Debian es NOASSERTION. Brechas G1 a G11, principalmente la oferta de código fuente (G1, G2).
- Medios: 54 filas de inventario (`media-inventory.csv`), incidentes MED-01 a MED-14. A ningún medio se le asignó licencia GPL.
- Componentes de terceros: 121 (`third-party-inventory.csv`).

## 6. Pruebas y verificaciones realmente ejecutadas

Solo se ejecutaron estas para este informe (detalle en `reports/license-audit/validation-results.json`):

| Verificación | Resultado |
|---|---|
| `python3 -m pytest tools/license-audit/tests` | 121 pruebas aprobadas |
| `python3 -m pytest rename/tests` | 47 aprobadas, 1 omitida |
| `audit.py --dry-run` en 23 repositorios | 0 cambios planificados; 532 bloqueados |
| Compuerta de fuentes `no_issabel` por repositorio | 20 repositorios la tienen: los 20 aprueban (0 hallazgos) sobre el estado commiteado, tras agregar la regla de excepción de procedencia en `rename/keep.txt` y reexportar las copias de la compuerta (primero falló en 16 repositorios porque COPYRIGHT.md, `docs/legal/PROVENANCE.md` y `REUSE.toml` nombran al upstream; corregido, R-018); distro conserva sus 27,319 hallazgos de línea base (modo reporte, sin cambio); asterisk y release no tienen compuerta |
| Commits de cabeceras solo con adiciones (numstat) | 21 commits, +10,422 / -0 |
| Búsqueda del correo erróneo | 25 apariciones de `taniapbx@gmail.com` siguen en archivos versionados, todas en lugares permitidos (registros de tlania-distro, herramienta de reescritura de historial y sus pruebas, pruebas de tools/license-audit, una prueba de actualización de tlaniaPBX); `tools/rewrite-history.sh:45,58` lo usa como valor por defecto funcional y se deja sin cambio a propósito (S18) |
| `REUSE.toml` presente | 22 de 23 |

Aprobar REUSE no equivale a resolver licencias: los 22 resultados dependen de una anotación general `LicenseRef-Tlania-Unresolved` que cubre unos 5,800 archivos (por ejemplo 1,849 de 2,626 en tlania-framework), y tlania-distro necesitó su propio REUSE.toml. No se ejecutaron en esta tarea del informe y por lo tanto quedan como NOASSERTION: lintian/cme, el verificador independiente T11 y la comparación de tokens (S18), que `validate.py` ejecutó al aplicar (0 líneas borradas, 0 fallos de sintaxis, 0 cambios de modo según el registro de la tarea) pero no se repitió. `reuse lint` (REUSE 6.3.0, ejecutado por el orquestador en un entorno virtual temporal) aprobó en 22 de 22 repositorios; tlania-distro aún no tiene REUSE.toml (R-030).

## 7. Tabla por repositorio

Las columnas A a M son las categorías del dry-run; "Bloq. C" son archivos originales de Tlania sin cabecera retenidos para una decisión de licencia; "Cab." son los archivos que recibieron cabecera en un commit.

| Repo | Archivos | A | B | C | D | E | F | G | H | I | J | K | L | M | Bloq. C | Cab. | Compuerta no_issabel | Preparación |
|---|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|---|---|
| tlania-agenda | 145 | 1 | 15 | 10 | - | 44 | 2 | 9 | 4 | - | 9 | 7 | 44 | - | 10 | 15 | aprueba | Requiere revisión jurídica |
| tlania-asterisk | 52 | - | - | - | - | 2 | - | 8 | 5 | - | 22 | 7 | 8 | - | 0 | 0 | sin compuerta | Preparado con observaciones |
| tlania-config_helpers | 47 | - | - | 13 | - | 2 | - | 11 | 5 | - | 9 | 5 | 2 | - | 0 | 13 | 0 hallazgos (aprueba) | Requiere revisión jurídica |
| tlania-control-panel | 119 | 1 | 7 | 39 | - | 28 | 1 | 9 | 4 | - | 8 | 8 | 14 | - | 39 | 7 | aprueba | Requiere revisión jurídica |
| tlania-distro | 831 | - | - | 362 | 3 | 17 | 2 | 144 | 254 | 25 | - | 9 | 15 | - | 1 | 361 | 27319 (línea base, modo reporte) | Requiere revisión jurídica |
| tlania-email_admin | 318 | 2 | 31 | 50 | - | 66 | - | 8 | 4 | - | 16 | 6 | 135 | - | 50 | 31 | aprueba | Preparado con observaciones |
| tlania-endpointconfig2 | 243 | 4 | 19 | 29 | 33 | 35 | 1 | 9 | 5 | 2 | 12 | 7 | 87 | - | 29 | 19 | aprueba | Requiere revisión jurídica |
| tlania-extras | 70 | - | 4 | 10 | - | 6 | 1 | 10 | 4 | - | 8 | 6 | 21 | - | 10 | 4 | 0 hallazgos (aprueba) | Requiere revisión jurídica |
| tlania-firstboot | 51 | - | 1 | 13 | - | 2 | - | 9 | 4 | - | 12 | 6 | 4 | - | 13 | 1 | 0 hallazgos (aprueba) | Requiere revisión jurídica |
| tlania-framework | 2,660 | 28 | 86 | 225 | 717 | 1225 | 12 | 25 | 14 | 7 | 22 | 7 | 292 | - | 225 | 86 | 0 hallazgos (aprueba) | Requiere revisión jurídica |
| tlania-geoip | 39 | - | 1 | 9 | - | 2 | - | 9 | 4 | - | 10 | 4 | - | - | 0 | 10 | 0 hallazgos (aprueba) | Requiere correcciones |
| tlania-my_extension | 66 | - | 6 | 10 | - | 7 | - | 9 | 4 | - | 8 | 8 | 14 | - | 10 | 6 | 0 hallazgos (aprueba) | Requiere revisión jurídica |
| tlania-packetbl | 70 | - | 3 | 13 | - | 2 | - | 15 | 4 | - | 10 | 5 | 18 | - | 0 | 16 | 0 hallazgos (aprueba) | Requiere correcciones |
| tlania-pbx | 796 | 8 | 24 | 25 | 425 | 67 | 6 | 13 | 6 | - | 11 | 7 | 204 | - | 25 | 24 | 0 hallazgos (aprueba) | Requiere revisión jurídica |
| tlania-portknock | 35 | - | - | 6 | - | 2 | - | 8 | 4 | - | 9 | 4 | 2 | - | 0 | 6 | 0 hallazgos (aprueba) | Requiere revisión jurídica |
| tlania-prosody-auth | 42 | - | 1 | 10 | - | 2 | - | 9 | 4 | - | 8 | 6 | 2 | - | 10 | 1 | 0 hallazgos (aprueba) | Requiere revisión jurídica |
| tlania-release | 74 | - | - | 19 | - | 16 | - | 18 | 5 | - | 9 | 7 | - | - | 0 | 19 | sin compuerta | Preparado con observaciones |
| tlania-reports | 477 | 6 | 28 | 21 | 6 | 95 | 9 | 10 | 9 | - | 8 | 7 | 278 | - | 21 | 28 | 0 hallazgos (aprueba) | Requiere correcciones |
| tlania-security | 399 | 4 | 47 | 42 | 4 | 95 | 9 | 9 | 6 | - | 13 | 6 | 164 | - | 42 | 47 | 0 hallazgos (aprueba) | Requiere correcciones |
| tlania-sounds-es-mx | 34 | - | - | - | - | 2 | - | 8 | 4 | - | 5 | 8 | 7 | - | 0 | 0 | 0 hallazgos (aprueba) | Requiere revisión jurídica |
| tlania-storage | 64 | 1 | 3 | 11 | - | 10 | - | 9 | 4 | - | 9 | 6 | 11 | - | 11 | 3 | 0 hallazgos (aprueba) | Requiere correcciones |
| tlania-system | 741 | 10 | 61 | 36 | - | 189 | 3 | 10 | 6 | - | 10 | 7 | 409 | - | 36 | 61 | 0 hallazgos (aprueba) | Requiere correcciones |
| tlaniaPBX | 2,193 | 27 | 311 | 167 | 16 | 217 | 23 | 104 | 67 | 12 | 13 | 8 | 1199 | 29 | 0 | 478 | 0 hallazgos (aprueba) | Bloqueado |
| **Total** | **9,566** | **92** | **648** | **1,120** | **1,204** | **2,133** | **69** | **473** | **430** | **46** | **241** | **151** | **2,930** | **29** | **532** | **1,236** | | |

## 8. Riesgos principales

35 riesgos en `docs/legal/LEGAL-RISKS.md`. Los que determinan la publicación:

- Críticos: conflicto de licencias en digium_phones (R-001) y unos 10 archivos GPL-2.0-only dentro de módulos GPLv3/AGPL de tlaniaPBX (R-002).
- Altos: GPL-2.0-only frente a bibliotecas GPL-3.0/LGPL-3 en framework y pbx (R-004, R-005); auxiliares GPL-2.0-only en paquetes v3 (R-006); redacción no estándar de la concesión heredada de Issabel y etiquetas de README (R-007); 532 archivos C bloqueados (R-008); 2,930 archivos de clase L (R-009); mascota y marca (R-011, R-012); términos de ElevenLabs (R-013); audio sin créditos (R-014); oferta de código fuente de la ISO (R-015); firmware de proveedor bajo una GPL general (R-016); y un token de acceso de alcance muy amplio compartido en el chat, que debe revocarse (R-017).
- Medios: compuerta `no_issabel` en rojo (R-018), PEAR bajo PHP-3.0 (R-019), paquetes Apache-2.0 (R-020), CC-BY-SA junto a GPL (R-021) y faltantes de atribución.

## 9. Clasificación de preparación para publicación

Clases: Preparado para revisión / Preparado con observaciones / Requiere correcciones / Requiere revisión jurídica / Bloqueado. Criterio aplicado: Bloqueado cuando hay un riesgo crítico asociado; Requiere revisión jurídica cuando hay un riesgo alto con "revisión jurídica: sí"; Requiere correcciones cuando una verificación falla y tiene arreglo claro; Preparado con observaciones cuando solo quedan elementos medios o menores. Ningún repositorio se clasifica como "Preparado para revisión" porque T11 y `reuse lint` no se han ejecutado. La clasificación es un triaje de este inventario, no una aprobación.

| Clase | Repositorios |
|---|---|
| Bloqueado | tlaniaPBX |
| Requiere revisión jurídica | tlania-agenda, tlania-config_helpers, tlania-control-panel, tlania-distro, tlania-endpointconfig2, tlania-extras, tlania-firstboot, tlania-framework, tlania-my_extension, tlania-pbx, tlania-portknock, tlania-prosody-auth, tlania-sounds-es-mx |
| Requiere correcciones | tlania-geoip, tlania-packetbl, tlania-reports, tlania-security, tlania-storage, tlania-system |
| Preparado con observaciones | tlania-asterisk, tlania-email_admin, tlania-release |
| Preparado para revisión | ninguno |

Nota: los repositorios de "Requiere correcciones" también tienen puntos jurídicos de nivel medio (etiquetas de README y NOTICE); su clase refleja la compuerta fallida, el nivel corregible más bajo, no la ausencia de preguntas jurídicas.

## 10. Decisiones pendientes

1. Exactamente 532 archivos originales de Tlania están bloqueados con `needs-license-decision` en 15 repositorios (framework 225, email_admin 50, security 42, control-panel 39, system 36, endpointconfig2 29, pbx 25, reports 21 y otros siete repositorios): el titular decide entre GPL-3.0-or-later para cada obra separada y la licencia de la obra combinada (S6, S19). La bitácora de la tarea decía unos 1,060; el recuento actual no lo reproduce (R-035).
2. MED-01 (mascota Tania y arte pictórico: autoría, herramientas, licencia) y MED-02 (política de marca registrada y uso de marca).
3. Términos y evidencia del plan de ElevenLabs para el juego de voces es-MX (MED-03, G11).
4. Firmware y binarios de teléfonos en endpointconfig2 (F01, R-016) y firmware no libre en la ISO (G5).
5. Oferta de código fuente de la ISO: incluir el código o integrar la oferta escrita; validez de la oferta para medios físicos (G1 a G4).
6. Licencia agregada de los módulos de tlaniaPBX (digium_phones, módulos AGPL, archivos GPL-2.0-only).
7. Aviso del componente embebido de Chart.js (@kurkle/color), texto OFL de las tipografías incluidas y archivo de atribución del tema `tania`.
8. Revocar el token de alcance amplio entregado en el chat (R-017) y emitir uno de permisos mínimos.
9. Hecho: los archivos de procedencia están en la lista de excepciones de la compuerta `no_issabel` (R-018, cerrado).

## 11. Índice de evidencia

`docs/legal/`: LICENSE-POLICY, COPYRIGHT-POLICY, HEADER-STANDARD, PROVENANCE, THIRD-PARTY, DEBIAN-LICENSE-COMPLIANCE, ISO-LICENSE-COMPLIANCE, SOURCE-DISTRIBUTION-POLICY, MEDIA-LICENSE-COMPLIANCE, LICENSE-COMPATIBILITY-MATRIX, LEGAL-RISKS, AUDIT-REPORT. `reports/license-audit/`: summary.json, repositories.csv, files.csv, copyright-inventory.csv, modified-files.csv, validation-results.json, SBOM.spdx, license-inventory.csv, third-party-inventory.csv, media-inventory.csv, debian-packages.csv, iso-packages.csv, unresolved-licenses.csv, compatibility-issues.csv.

## 11. Resolución de los archivos bloqueados por `needs-license-decision` (S20)

Actualización posterior al informe anterior, que es una foto del dry-run previo a este paso. Método: cinco agentes de solo lectura compararon cada archivo bloqueado contra el upstream público de IssabelFoundation (ruta con el mapa de renombre inverso, similitud de contenido >= 0.6 e historial local) y escribieron un veredicto por archivo (`reports/license-audit/originality-verdicts.csv`, con evidencia). El orquestador revisó cada fila ORIGINAL contra el historial de git (solo commits de Tlania, primer commit desde 2026-11-14) y contra créditos en el texto del archivo.

| Repo | ORIGINAL (cabecera asignada) | HEREDADO | DUDOSO |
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

- Los archivos ORIGINAL recibieron la cabecera de Tlania ("Based on Issabel 5") y the SPDX identifier `GPL-2.0-or-later`: es compatible con la obra combinada GPL-2.0-only, no estrecha la concesión propia de Tlania y sigue la preferencia "or later". Esta elección de licencia es decisión del mantenedor (S20) y requiere revisión jurídica.
- Los HEREDADOS (53, de ellos 52 en tlania-framework: temas copiados del upstream) y los DUDOSOS (142) quedan **sin licencia** (clase L). 6 archivos de terceros incluidos (Firebase JWT, Glyphicons) pasaron de ORIGINAL a DUDOSO porque Tlania no puede licenciarlos.
- Límite de la evidencia: para tlania-control-panel no existe el repositorio público `IssabelFoundation/panel-issabel5`, así que sus 39 veredictos usaron como sustituto las referencias `upstream/*` ya descargadas del espacio de trabajo archivado.
- Un archivo más, `tools/rewrite-history.sh` de tlania-distro, estaba bloqueado solo por un falso positivo de detección de titular; recibió una cabecera normal GPL-3.0-or-later de Tlania.
- Comprobaciones por repositorio tras aplicar: 0 líneas borradas, 0 fallos de sintaxis, 0 cambios de modo, compuerta `no_issabel` en 0, `reuse lint` con salida 0 (se agregó el texto `LICENSES/GPL-2.0-or-later.txt`) y la segunda corrida de la herramienta planifica 0 cambios.
- Pendiente: 195 archivos sin licencia (53 heredados y 142 dudosos) requieren evidencia del upstream o una decisión del mantenedor; R-008 se cierra para los 336 archivos resueltos y sigue abierto para esos 195.

### 11.1 Segunda pasada: los 142 archivos DUDOSOS, uno por uno

Cuatro revisores de solo lectura leyeron cada uno de los 142 archivos y clasificaron cada mención de Issabel, Elastix o paloSanto como funcional (nombre de clase, ruta, patrón, aserción de ausencia, cadena de prueba), crédito o texto copiado (`reports/license-audit/unclear-resolution.csv`, con las líneas clave). El orquestador volvió a revisar las filas ORIGINAL en busca de líneas con aspecto de crédito (4 coincidencias, todas la frase "written by tlania-export", que no es un crédito de autoría).

| Resultado | Archivos | Tratamiento |
|---|---:|---|
| ORIGINAL | 130 | Cabecera de Tlania con "Based on Issabel 5" y el identificador SPDX `GPL-2.0-or-later`, aplicada en 13 repositorios |
| DERIVADO | 5 | Sin licencia de Tlania: `tlania.ini` (4 directivas y el primer comentario adaptados de `issabel.ini` del upstream), tres `login.tpl` idénticos (la frase de crédito del pie coincide con la del upstream) y el fixture `tests/fixtures/issabel5/asterisk.sql` (esquema y textos de ajustes de IssabelPBX/FreePBX) |
| TERCEROS | 7 | Sin cabecera de Tlania: Firebase php-jwt v7.2.1 (2 archivos, mapeados a BSD-3-Clause), Glyphicons Halflings de Bootstrap 3.4.1 (4 SVG idénticos, MIT según la licencia de bootstrap incluida) y el archivo estándar de idioma inglés de DataTables |

Estado resultante de los 531 archivos bloqueados al inicio por la decisión de licencia: 466 llevan ahora cabecera de Tlania (336 + 130), 53 heredados y 5 derivados no tienen licencia de Tlania porque Tlania no es su titular, y 7 archivos de terceros no son de Tlania para licenciar: los 2 de Firebase php-jwt se mapean a la licencia de su componente `BSD-3-Clause` en `REUSE.toml`, y los 4 SVG de Glyphicons ya se mapean a `MIT` (distribución de Bootstrap 3.4.1; corrección: una versión anterior de este párrafo decía por error que seguían bajo el marcador). La sección 11.2 resuelve el resto. Comprobaciones por repositorio: 0 líneas borradas, 0 fallos de sintaxis, 0 cambios de modo, compuerta `no_issabel` en 0, `reuse lint` con salida 0 y la segunda corrida de la herramienta planifica 0 cambios.

### 11.2 Los 65 archivos restantes (53 heredados, 5 derivados, 7 de terceros)

Estos archivos no son obra de Tlania, así que la resolución es atribuirlos a su titular y licencia reales, con evidencia, y no asignarles una licencia de Tlania. Licencia efectiva por archivo, leída con `reuse spdx` (`reports/license-audit/inherited-derived-third-party-resolution.csv`):

| Grupo | Archivos | Licencia efectiva | Base |
|---|---:|---|---|
| Heredados, sin aviso | 50 | `GPL-2.0-or-later`, titular "Issabel Foundation and contributors" | README de IssabelFoundation/framework (57989dd) y IssabelFoundation/storage (feb237d), sección License: "GPLv2 or Later", que cita "either version 2 of the License, or (at your option) any later version". Su archivo `LICENSE` es el texto de la GPL v3, que esa concesión permite. |
| Heredados, con aviso propio | 3 | `MIT` | `loadingoverlay.js` (Gaspare Sganga) declara MIT en su propia cabecera; la herramienta no había reconocido ese estilo de cabecera |
| Adaptados por Tlania | 4 | `GPL-2.0-or-later` | La concesión del upstream aplica al texto derivado; Tlania además tiene el copyright de sus propias modificaciones |
| Terceros | 7 | 2 `BSD-3-Clause` (Firebase php-jwt), 4 `MIT` (Glyphicons de Bootstrap 3.4.1), 1 `MIT` (archivo de idioma inglés de DataTables, titular SpryMedia Limited) | Licencias de los componentes y el `LICENSE-bootstrap.txt` incluido; el mapeo de DataTables sigue THIRD_PARTY.md y queda para revisión jurídica |
| Sin resolver | 1 | `LicenseRef-Tlania-Unresolved` | `tests/fixtures/issabel5/asterisk.sql` en tlania-system: IssabelPBX tiene un texto `LICENSE` v3 pero ninguna concesión por proyecto ni aviso en el SQL, así que no hay evidencia |

Así, 64 de los 65 se resolvieron en este paso y el último en la sección 11.3. La atribución de los heredados es una conclusión técnica a partir del README del upstream, no asesoría legal, y queda marcada para revisión jurídica (decisión S21).

### 11.3 Último archivo abierto: `tests/fixtures/issabel5/asterisk.sql` (tlania-system)

Se resolvió quitando lo derivado y conservando lo funcional. El fixture imita un volcado de base de datos de Issabel 5 para la prueba de restauración. Su estructura de tablas y los identificadores de ajustes (claves, valores, opciones) son la interfaz que la restauración debe respetar; los textos descriptivos (nombres de ajustes, descripciones, categorías, mensajes de notificación) venían de IssabelPBX/FreePBX y se reemplazaron por redacción propia de Tlania en un commit aparte. `backup_issabel5_restore_test.php` da la misma salida antes y después del cambio de textos y de la cabecera (diferencia normalizada vacía). El archivo ya lleva la cabecera de Tlania con `GPL-2.0-or-later` (decisión S22), la compuerta `no_issabel` en 0 y `reuse lint` con salida 0. Si la estructura de tablas y los identificadores son expresión protegible es una cuestión jurídica; esta conclusión es técnica y pasa a revisión jurídica. Con esto quedan resueltos los 531 archivos bloqueados al inicio por la decisión de licencia: 467 llevan cabecera de Tlania y 64 están atribuidos a su titular y licencia reales.
