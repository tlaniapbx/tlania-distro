# Copyright

Este documento no constituye asesoría legal ni una certificación de cumplimiento legal. Los datos
provienen de `NOTICE`, de `LEGAL.md`, de `docs/legal/PROVENANCE.md`, de `reports/license-audit/` y
de las cabeceras de los archivos; los valores desconocidos se escriben `NOASSERTION`.

Tlania PBX es un proyecto independiente de código abierto basado en Issabel 5. Los avisos de
copyright originales se conservan sin cambios en cada archivo (el origen de este repositorio está
descrito en `docs/legal/PROVENANCE.md`). El titular del crédito de Tlania es Evert Daniel Romero
Garrido <tlaniapbx@gmail.com>; se registra solo para modificaciones propias verificadas o para
archivos originales, nunca para código de origen externo (*upstream*).

## Titulares por componente

| Componente | Dónde | Titular | Licencia | Origen |
|---|---|---|---|---|
| Archivos con cabecera SPDX de Tlania (herramientas, pruebas, flujos de trabajo, scripts) | este repositorio | 2026 Evert Daniel Romero Garrido | GPL-3.0-or-later (según la cabecera de cada archivo) | Original de Tlania |
| `docker/tests/browser/vendor/jquery-migrate-3.6.0.js` | este repositorio | OpenJS Foundation and other contributors | MIT (aviso propio; `LICENSE-jquery-migrate.txt`) | Recurso de prueba de terceros, sin modificar |
| Arte e iconos de `docs/images/` | este repositorio | 2026 Evert Daniel Romero Garrido; Fonticons, Inc. para los iconos derivados de Font Awesome Free (`docs/images/icons/ATTRIBUTION.md`) | CC-BY-SA-4.0 el arte de marca (decisión D-D); CC-BY-4.0 los iconos de `docs/images/icons/` (decisión D-G, `REUSE.toml`, `LICENSES/CC-BY-4.0.txt`) | Original de Tlania; iconos derivados de Font Awesome Free |
| Documentación, inventarios, datos de prueba y metadatos de CI sin cabecera | este repositorio | no se afirma por archivo | no determinada (`LicenseRef-Tlania-Unresolved`) | NOASSERTION |

## Original y trabajo de Tlania

- **Original:** los archivos con cabecera SPDX de Tlania son trabajo original de Tlania; el recurso de prueba de jQuery Migrate es de terceros y está sin modificar.
- `REUSE.toml` asigna solo los archivos que no llevan etiqueta SPDX; una etiqueta dentro de un archivo siempre prevalece. No se asigna ninguna licencia a un archivo solo por el `LICENSE`, el `NOTICE` o el `LEGAL.md` del repositorio.
- Los avisos de copyright, los autores, los titulares y los avisos de licencia originales se conservan sin cambios; no se quitó ni se reemplazó ninguno.
- El crédito de Tlania se añade solo para modificaciones verificadas o archivos originales, nunca para código heredado.
- El texto de la cabecera de cada archivo determina su licencia; las etiquetas de `LICENSE`, `NOTICE`, `README.md` y `debian/copyright` no la sustituyen.
- Los componentes de terceros conservan sus propios titulares y licencias (ver `THIRD_PARTY.md`).

## Archivos sin licencia determinada

`LicenseRef-Tlania-Unresolved` significa que la licencia no está determinada y que no concede ni implica ninguna licencia. El registro de casos pendientes está en `reports/license-audit/unresolved-licenses.csv`.

La distribución Tlania deriva de Issabel (Issabel Foundation and contributors), que a su vez deriva
de Elastix (PaloSanto Solutions S.A.); issabelPBX deriva de FreePBX 2.x. El linaje se conserva en
`NOTICE`. El nombre y el logotipo de Tlania, como marca, no están licenciados por la concesión de
derechos de autor.

El linaje y el inventario de terceros están en `NOTICE`, `LEGAL.md` y `docs/legal/PROVENANCE.md`.
