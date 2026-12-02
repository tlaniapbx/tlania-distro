<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Tema del manual en PDF

El PDF del manual conserva la temática de la interfaz web de Tlania (tema `tania3`, paleta
"MesoFuturismo Policromático"). Este archivo dice de dónde sale cada elemento y con qué licencia.
Todo sale del repositorio `tlania-framework` (rama `main` del fork, `framework/html/themes/tania3/`).

## Paleta

Valores tomados de `css/tania-tokens.css` (commit `8a564cb` de `tlania-framework`). La portada usa la
variante oscura (obsidiana); las páginas interiores usan la variante clara, para papel.

| Uso en el PDF | Color | Token de origen |
|---|---|---|
| Fondo de la portada | `#08131b` | `--tl-canvas` (oscuro, obsidiana) |
| Cinta de seis colores (portada y aperturas de capítulo) | `#12b8b0` `#c84032` `#ea753a` `#f2ae49` `#963fca` `#f7ebdd` | `--tl-turquoise`, `--tl-hematite`, `--tl-terracotta`, `--tl-ochre`, `--tl-violet`, `--tl-ivory` |
| Títulos de capítulo y números de página | `#086f6b` | `--tl-primary` (claro) |
| Títulos de sección, cabecera de tablas | `#12505a` | color de la marca `tlania-mark.svg` |
| Texto | `#13262a` / `#3f5450` / `#536763` | `--tl-text`, `--tl-text-2`, `--tl-text-3` (claro) |
| Bordes, fondo de código y tablas | `#c9d8d3` / `#eef3ef` | `--tl-border`, `--tl-surface-raised` (claro) |
| Aviso de cuidado (ocre) | `#f2ae49` sobre `#fdf5e6` | `--tl-ochre` |
| Aviso de peligro | `#c84032` sobre `#fbeeec` | `--tl-hematite` |
| Aviso correcto | `#14613a` | `--tl-success` (claro) |
| Etiqueta de capítulo | `#8a4f12` | `--tl-gold-text` (claro) |

## Tipografía

Las tres familias del tema, en los mismos archivos WOFF2 locales que usa la web
(`themes/tania3/fonts/tania/`, copias idénticas byte a byte, commit `ce79b22`). Licencia: SIL Open Font
License 1.1 (`LICENSES/OFL-1.1.txt`); titulares: The Inter Project Authors, The Space Grotesk Project
Authors e IBM Corp.

| Familia | Uso | Archivo (subconjunto `latin`) |
|---|---|---|
| Space Grotesk | títulos, cabeceras, números | `assets/fonts/space-grotesk-latin-4ecc7e.woff2` (variable, eje de peso 300-700) |
| Inter | texto | `assets/fonts/inter-latin-6ab57b.woff2` (variable, eje de peso 100-900) |
| IBM Plex Mono | código | `assets/fonts/ibm-plex-mono-latin-e5509a.woff2` (peso 500) |

El subconjunto `latin` cubre el español completo. Los símbolos que no trae (por ejemplo `→`) los toma
WeasyPrint de una fuente libre del sistema y quedan incrustados igual; la comprobación del PDF exige
que ninguna fuente quede sin incrustar.

## Marca

Se usan las marcas SVG de `tlania-branding` (`themes/tania3/images/tlania/`, commit `3fba199`), copias
idénticas: el logotipo de texto claro `tlania-wordmark-light.svg` en la portada (sobre fondo oscuro) y
`tlania-mark.svg` y `tlania-wordmark.svg` disponibles para versiones en fondo claro. Cada SVG lleva su
propia etiqueta SPDX (`GPL-2.0-or-later`) y dice "Part of tlania-branding, GPL-3.0-or-later" en su
comentario; ambas licencias son compatibles con la de este manual.

**No se usa el mascota** (`tania-logo.webp`, `docs/images/tlania-logo.webp`): `tlania-framework` lo
declara obra del titular sin licencia por activo (`LicenseRef-Tlania-Unresolved`, auditoría MED-01).
Cuando se le asigne una licencia puede ponerse en la portada.

## Qué se ve, por tipo de página

- **Portada:** fondo obsidiana a sangre, cinta de seis colores arriba y abajo, logotipo claro, "Manual de
  usuario", título, descripción, versión y fecha, y la nota de versión alfa cuando la versión la lleva.
- **Contenido:** índice de capítulos y secciones (nivel 2) con puntos guía y número de página.
- **Apertura de capítulo:** cinta de seis colores, etiqueta (`Capítulo N`), título en Space Grotesk y
  regla turquesa.
- **Interior:** cabecera con el capítulo en mayúsculas, pie con la versión y el número de página; secciones
  numeradas `N.M`; tablas con cabecera verde azulado; código con barra turquesa; avisos en turquesa, ocre o
  hematita según su primera palabra; figuras con el pie `Figura N.` y el texto alternativo.
