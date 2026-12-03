<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# tools/manual-pdf

Construye `docs/manual/Tlania-manual.pdf` desde las páginas Markdown de `docs/manual/` con la temática de
Tlania (ver `THEME.md`).

```sh
bash tools/manual-pdf/build.sh --check        # construye y verifica
bash tools/manual-pdf/build.sh --check-only docs/manual/Tlania-manual.pdf
bash tests/manual-pdf/manual_pdf_test.sh      # pruebas de la herramienta
```

Opciones: `--manual-dir DIR`, `--out FILE`, `--version V`, `--date AAAA-MM-DD`, `--audit-dir DIR`, y para
otra portada `--title`, `--kicker` (la línea sobre el título), `--subtitle` y `--footer` (la palabra del pie de
página). Sin ellas la portada es la del manual. La guía de capacitación se construye así:

```sh
bash tools/manual-pdf/build.sh --manual-dir docs/capacitacion --out docs/capacitacion/Tlania-capacitacion.pdf \
    --title "Guía de capacitación de Tlania" --kicker "Capacitación para usuarios" \
    --subtitle "Instalación y administración de la central telefónica, paso a paso y con imágenes." \
    --footer "Guía de capacitación" --check
```

## Qué páginas entran y en qué orden

1. `README.md` del manual, como capítulo "Presentación".
2. Las páginas enlazadas desde `README.md`, en el orden del índice (`TRACE.md` queda fuera).
3. Las páginas numeradas de `ui/` (`ui/NN-*.md`) que el índice no mencione, en orden de nombre.
4. `ui/FALLAS.md`, si existe, como último capítulo.

Cada capítulo toma su título del primer encabezado `#`. Los enlaces entre páginas pasan a enlaces internos
del PDF; los enlaces a rutas del repositorio fuera del manual pasan a texto. Las imágenes
(`![texto](ruta.png)`) se resuelven desde la carpeta de cada página y el build falla si falta alguna; las que
van solas en un párrafo se numeran como `Figura N.` con el texto alternativo como pie.

## Herramienta elegida y por qué

**WeasyPrint 70 + python-markdown**, fijados en `requirements.txt` e instalados una vez en un venv de caché
(`~/.cache/tlania-manual-pdf/venv`, o `$TLANIA_PDF_VENV`), sin tocar el sistema. Razones:

- Entiende CSS de impresión: cabeceras corrientes (`string-set`), índice con puntos guía y números de página
  (`target-counter`, `leader()`), marcadores del PDF (`bookmark-level`), páginas con nombre (la portada a
  sangre) y `@font-face` con fuentes WOFF2 locales.
- Incrusta las fuentes y produce un PDF etiquetado.
- Es reproducible (ver abajo) y se instala con `pip`, sin Chrome ni LaTeX.
- Alternativas vistas: `chromium --print-to-pdf` no calcula números de página en el índice (hacen falta dos
  pasadas); `pandoc`, `typst`, LaTeX y `wkhtmltopdf` no están instalados en la máquina de trabajo.

## Reproducibilidad

El mismo Markdown y la misma versión de herramienta dan el mismo PDF byte a byte: el identificador del
PDF se deriva del contenido, `SOURCE_DATE_EPOCH` se fija a la fecha de la portada (fontTools estampa la
fecha en las fuentes variables) y se siembra el generador de prefijos de subconjuntos de fuente de
WeasyPrint. La fecha por omisión es la del último commit (`git log -1 --format=%cs`), no la de hoy. Las
fuentes del sistema usadas para símbolos sueltos pueden cambiar de una máquina a otra y con ellas los bytes.

## Comprobaciones de `--check`

- número de páginas y título del PDF;
- marcadores (outline) presentes;
- todas las fuentes incrustadas (`pdffonts`);
- el texto del PDF (`pdftotext`) no contiene direcciones IPv4 de redes privadas (RFC 1918, 100.64/10,
  169.254/16) salvo documentación (RFC 5737) o valores ya revisados en la lista de permitidos, ni ninguna
  dirección que no esté en el Markdown;
- auditoría de datos personales (`tools/audit-personal-data.sh`) del texto: no puede tener más hallazgos por
  clase que el Markdown del que sale, y las clases del laboratorio (`LAB-IP`, `LAB-HOST`, `PVE`, `HOME`) deben
  ser cero. Solo se imprimen cantidades, nunca valores. Sin la lista de términos (`--audit-dir`,
  `$TLANIA_AUDIT_DIR` o `~/tlania-lab/audit`) la auditoría se omite y lo dice.

Necesita `poppler-utils` (`pdfinfo`, `pdffonts`, `pdftotext`, `pdfimages`).
