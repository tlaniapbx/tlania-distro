<!--
Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>

SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Compuerta de cumplimiento de licencias (CI)

`.github/workflows/license-compliance.yml` bloquea la deuda **nueva** de licencias y copyright. No
intenta corregir la deuda que ya existe: eso corresponde a la auditoría de cabeceras
(`tools/license-audit/`) y al registro de incidentes.

## Cómo funciona

El job se ejecuta en modo de solo lectura (`permissions: contents: read`, sin secretos,
`persist-credentials: false`) en el mismo contenedor `debian:13` fijado que usa `distro.yml`, en
pull requests, en pushes a `main` y a las ramas `chore/ feat/ fix/ docs/`, y en ejecución manual.
Nunca hace push ni escribe en el checkout. Pasos:

1. `reuse lint` (`reuse==6.3.0`, instalado desde PyPI en un entorno virtual desechable). **Informativo**:
   su salida se imprime, pero su código de salida no hace fallar el job, porque el repositorio aún
   tiene archivos sin cabecera.
2. Las pruebas propias de la herramienta (`python3 -m pytest tools/license-audit/tests`).
3. `python3 -I tools/license-audit/ci/check.py`, la compuerta. Salida 0 = nada nuevo, 1 = infracciones
   nuevas, 2 = error de uso o de git.

### Reglas de `check.py`

Las reglas de árbol comparan el árbol de HEAD con `tools/license-audit/ci/baseline.json` (deuda aceptada):

| Regla | Infracción |
|---|---|
| d | archivo versionado sin `SPDX-License-Identifier` en un comentario inicial, no cubierto por un archivo auxiliar `<archivo>.license`, una anotación de `REUSE.toml` o `.reuse/dep5` |
| e | la dirección con error ortográfico (`tania` + `pbx@gmail.com`, sin la `l`) en un archivo versionado fuera de la lista de excepciones |
| f | la línea de copyright/SPDX de Tlania, o una línea SPDX idéntica, repetida en una misma cabecera |

Las reglas de diferencias comparan `git merge-base <base> HEAD` con HEAD (`--base`; los PR usan
`origin/<rama base>`, los pushes usan la punta anterior) y **nunca** las absorbe la línea base:

| Regla | Infracción |
|---|---|
| a | un archivo cuya versión base tenía un identificador SPDX en un comentario inicial ya no lo tiene |
| b | una línea eliminada que es un aviso de copyright o de licencia (`Copyright`, `(C)`, `SPDX-*`, "This program is free software", "Licensed under", frases de licencias GNU, ...) y no se vuelve a agregar sin cambios en el mismo archivo; no aplica a un archivo borrado por completo, que ya no se distribuye |
| c | desapareció un identificador SPDX de la base en el archivo (por ejemplo, `GPL-2.0-only` -> `MIT`); agregar un identificador junto al original es válido |
| e | la dirección con error ortográfico en una línea agregada fuera de la lista de excepciones |

Lista de excepciones de la regla e (archivos que hablan de la dirección incorrecta a propósito):
`tools/license-audit/**`, `tools/rewrite-history.sh`, `tests/release/rewrite_history_test.sh`,
`docs/legal/**`, `docs/release/**`, `odd/**`.

Sin una base utilizable (ejecución manual, primer push de una rama) solo se ejecutan las reglas de
árbol y el registro lo indica.

### Línea base

`baseline.json` enumera las infracciones de árbol aceptadas el día en que se escribió (claves
`regla|ruta`). Una infracción que no esté en la lista hace fallar el job. Las entradas que ya no
aplican se reportan ("reducir con `--update-baseline`") pero no hacen fallar. Solo una persona
ejecuta `--update-baseline`, de forma local, y revisa en el PR la diferencia de `baseline.json`:
solo debe reducirse, nunca crecer, salvo por una decisión documentada.

```
python3 -I tools/license-audit/ci/check.py --base origin/main      # lo que hace CI
python3 -I tools/license-audit/ci/check.py --update-baseline       # reescribe la línea base desde HEAD
```

## Adopción en los demás repositorios (seguimiento, no realizado aquí)

Para cada repositorio, en su propia rama y PR:

1. Copie `tools/license-audit/ci/` (script) y el workflow; apunte el workflow al contenedor y a los
   pines propios del repositorio, y conserve `fetch-depth: 0` y los permisos de solo lectura. Use el
   mismo estilo de fijación por SHA de las acciones que usan los demás workflows del repositorio.
2. Ejecute primero la auditoría (`audit.py`) para que existan cabeceras donde las reglas lo permiten;
   después ejecute `check.py --update-baseline` una vez para registrar la deuda restante y haga commit
   de `baseline.json` (con su archivo auxiliar `.license`).
3. Ajuste la lista de excepciones de la regla e en `check.py` si el repositorio tiene herramientas de
   reescritura de historial.
4. Mantenga una sola copia canónica de `check.py` (este repositorio) y sincronice las demás, como se
   sincronizan los archivos de CI de el10 entre los forks.

## Elevar el estándar

- Reduzca la línea base en cada PR que agregue una cabecera o un archivo auxiliar a un archivo
  listado: vuelva a ejecutar `--update-baseline` y haga commit del archivo más pequeño.
- Cuando `reuse lint` esté limpio en un repositorio, elimine su alternativa `|| echo` para que bloquee.
- Cuando la línea base esté vacía, la regla d protege todos los archivos. Más adelante pueden
  agregarse reglas más estrictas (por ejemplo, exigir `SPDX-FileCopyrightText`), cada una con su prueba.

Un "comentario inicial" es cualquiera de las primeras 80 líneas que empieza con un delimitador de
comentario (`#`, `//`, `/*`, `*`, `--`, `;`, `<!--`, `{*`, `%`, `REM`), más cada línea dentro de un
bloque `<!-- ... -->` de varias líneas, que es el formato de cabecera de los archivos Markdown, HTML y
XML.

## Lo que NO garantiza

- Solo lee cabeceras. No detecta código copiado de otro proyecto, procedencia errónea ni una cabecera
  que diga algo incorrecto; un archivo cuya cabecera ya era errónea le resulta invisible.
- Un archivo sin cabecera es deuda en la línea base, no una decisión sobre su licencia (que la
  compuerta pase no lo licencia).
- Un comentario inicial con una etiqueta SPDX se acepta tal como está escrito; la etiqueta no se
  compara con el texto del aviso.
- La regla b es textual: un aviso eliminado que se reformula y se vuelve a agregar con otro texto
  solo pasa si la línea es idéntica; un cambio de nombre con muchas ediciones puede ocultarse a la
  detección de renombrados de git.
- No es una certificación legal. `reuse lint` y `check.py` aprueban o rechazan condiciones
  mecánicas; una persona decide el cumplimiento. La instalación de `reuse` desde PyPI se fija por
  versión, no por hash.

## Solución de problemas (hallazgos al ejecutar los pasos del workflow en un contenedor `debian:13` limpio)

- `reuse lint` necesita el paquete `file` (o el extra `charset-normalizer`) para detectar codificaciones. Sin él, la herramienta falla con `NoEncodingModuleError`; el job instala `file` y el paso falla si el reporte no tiene una sección `# SUMMARY`, de modo que una falla no pueda pasar como "deuda informativa".
- Un job que termina con "The job was not started because recent account payments have failed or your spending limit needs to be increased" nunca ejecutó ningún paso: es un asunto de facturación o de límite de gasto de la cuenta de GitHub, no un resultado de esta compuerta. Mientras no se resuelva, ejecute los mismos pasos de forma local o en un contenedor, como se describe arriba.
