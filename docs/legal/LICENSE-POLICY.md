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
- Una etiqueta a nivel de repositorio (por ejemplo, NOTICE "GPL-2.0-only") es evidencia para el registro, no para la cabecera.
- Los archivos multimedia (imágenes, audio, tipografías) nunca reciben una licencia GPL de forma automática; se usa la licencia que indique su fuente o se registra un incidente.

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
