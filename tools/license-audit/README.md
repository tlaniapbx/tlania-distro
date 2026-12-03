# license-audit

Auditoría de licencias y derechos de autor, solo de encabezados, para los repositorios de Tlania.
Usa únicamente la biblioteca estándar de Python 3 (PyYAML es opcional; incluye un analizador de un
subconjunto de YAML). Pruebas: `python3 -m pytest tools/license-audit/tests`.

```
python3 -I tools/license-audit/audit.py [--config FILE] [--patch-dir DIR] [--report-dir DIR]
                                         [--apply] [--allow-dirty] REPO [REPO ...]
```

Por omisión es una corrida en seco: no se escribe nada dentro de un repositorio. `--patch-dir`
escribe un `<repo>.patch` por repositorio (formato git, se verifica con `git apply --check`);
`--report-dir` escribe `<repo>.json`, `.csv` y `.spdx.json` (inventario SPDX 2.3, no una
certificación legal). Se rechazan los directorios de salida dentro de un repositorio analizado.
`--apply` escribe solo las categorías elegibles (B y C), rechaza un repositorio con cambios sin
confirmar en archivos versionados y nunca hace commit.

## Reglas (la herramienta las aplica; las pruebas fijan cada una)

- El texto del propio encabezado de un archivo decide su licencia: «version 2 ... any later
  version» es `GPL-2.0-or-later`; «version 2» sin cláusula posterior es `GPL-2.0-only`; sin texto
  corresponde la clase L (o M si hay conflicto) y no se asigna licencia. Las licencias nunca se
  convierten.
- Los avisos originales nunca se eliminan ni se reescriben. Un cambio es una inserción pura de
  líneas de comentario después del prólogo (BOM, shebang, línea de codificación, etiqueta de
  apertura de PHP, declaración XML, doctype, `@charset`, directivas de Dockerfile, directivas de
  YAML, front matter). `validate.py` rechaza cualquier otra cosa: bytes cambiados o movidos,
  inserción que no sea comentario, diferencia de tokens tras quitar los comentarios, encabezado
  duplicado, saltos de línea mezclados, BOM modificado.
- Las fechas provienen de git (fecha de autoría de los commits de la identidad de Tlania); sin
  fechas verificadas, el cambio se bloquea y nunca se rellena con un valor provisional. No se
  escribe la versión de Tlania.
- Los formatos sin sintaxis segura de comentarios (json, `*.conf` desconocidos, ...) reciben un
  archivo auxiliar `.license`, y solo cuando son archivos originales de Tlania (C). A los medios
  (imágenes, audio) nunca se les asigna una licencia.
- Idempotente: un archivo que ya trae el encabezado SPDX de Tlania es `already-compliant`.
- Se conserva el modo del archivo (escritura en sitio); nunca se tocan enlaces simbólicos ni
  submódulos, y los binarios se omiten.

## Categorías

A heredado sin modificar, B heredado y modificado (elegible), C original de Tlania (elegible), D de
terceros incluido en el repositorio, E medios/binarios, F generado, G textos legales, H
documentación, I datos/enlace simbólico/vacío, J empaquetado de Debian, K metadatos del
repositorio, L licencia u origen desconocidos, M contradicción.
C requiere: ningún aviso en el archivo, solo commits de Tlania, el archivo agregado por Tlania y un
repositorio cuyo historial sea de confianza (`repos.<nombre>.trust_history`). La licencia de los
archivos C es `GPL-3.0-or-later`, salvo que el repositorio contenga código `GPL-2.0-only` (entonces
`blocked: needs-license-decision`), o se defina `original_license` por repositorio.

## Flujo de decisiones

Los archivos sin encabezado que solo Tlania ha confirmado son de clase C, pero en un repositorio que
contiene código `GPL-2.0-only` permanecen `blocked: needs-license-decision`. Un archivo de veredictos
por repositorio los desbloquea:

```
<DIR>/<repo-dir-name>.verdict.tsv      # TSV, header: path<TAB>verdict<TAB>evidence<TAB>upstream_path
```

`verdict` es `ORIGINAL`, `INHERITED` o `UNCLEAR` (sin distinguir mayúsculas; cualquier otro valor es
un error, salida 2). Reglas (sin `--decisions` no cambia nada):

- Solo se consulta, por ruta exacta, un archivo que actualmente es C, no tiene encabezado y está
  bloqueado por `needs-license-decision`. `ORIGINAL` lo vuelve elegible; `INHERITED` / `UNCLEAR` lo
  mantienen bloqueado con el motivo `inherited-upstream` / `originality-unclear` (categoría L, se
  informa, nunca se parcha). Una ruta sin fila permanece bloqueada, una fila de cualquier otra ruta
  se ignora (se cuenta como `ignored-rows`) y una ruta listada dos veces con veredictos distintos es
  `UNCLEAR`.
- El encabezado es `templates/original_decided.txt`: el rótulo de Tlania, `Based on Issabel 5` solo
  para los repositorios de `issabel_derived_repos`, `Copyright (C)` y `SPDX-FileCopyrightText` con
  los años del primer y del último commit de Tlania, el aviso breve de la licencia y
  `SPDX-License-Identifier:` = la llave de configuración `decided_original_license`
  (`GPL-2.0-or-later`; el aviso está en `templates/notice-<id>.txt`, y una licencia sin plantilla de
  aviso bloquea el archivo). Ese identificador se usa únicamente para los archivos desbloqueados de
  esta forma. La colocación sigue las reglas habituales de cada lenguaje; el bloque permanece
  contiguo y pegado a cualquier comentario inicial existente, de modo que la línea
  `Based on Issabel 5` queda en el primer bloque de comentarios (verificación del repositorio
  `no_issabel_check.py`). Los formatos sin comentarios reciben un archivo auxiliar `.license` con el
  mismo identificador.
- `validate.py` verifica el cambio desbloqueado como cualquier otro (inserción pura de comentarios,
  comparación de tokens, avisos conservados, sin encabezado duplicado) y además que el identificador
  insertado sea el decidido.
- La segunda corrida encuentra el encabezado de Tlania y planea 0 cambios.

```
python3 -I tools/license-audit/audit.py --decisions /path/to/verdicts --patch-dir /tmp/p REPO        # dry-run
python3 -I tools/license-audit/audit.py --decisions /path/to/verdicts --apply REPO                  # writes, never commits
```

Extracción de titulares: una línea `(c)` cuenta como titular de derechos de autor solo cuando le
sigue un año, o un nombre con inicial mayúscula y un año a menos de 12 caracteres; las líneas
`Copyright` y `©` son titulares como antes (un elemento de lista como
`(c) commit count per ref unchanged; ...` no lo es).

## Módulos

`audit.py` CLI y planeación, `classify.py` categorías, `provenance.py` historial de git (los
renombrados se siguen con `-M`; `follow_history` es la referencia de `--follow`), `headers.py`
detección y generación por lenguaje (php js ts css scss c cpp java python bash perl sql lua html xml
yaml ini apache nginx systemd asterisk makefile dockerfile markdown debian smarty po),
`validate.py` verificaciones de seguridad, `report.py` JSON/CSV/SPDX, `config.py` + `config.yaml`,
`templates/*.txt` texto de los encabezados.

## Límites

El historial se reescribió una vez antes de esta auditoría; un archivo cuyo historial original se
perdió por compactación parece original. Revise los motivos de la categoría C antes de usar
`--apply`. Los archivos de Debian (J), la documentación (H) y los textos legales (G) se informan pero
no se parchan. Los avisos que no son comentarios (docstrings) pasan a L y no se editan.
