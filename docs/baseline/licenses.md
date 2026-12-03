# Inventario de licencias de los 22 componentes

Regenerado el 2026-11-29 a partir de `official/main` de los 22 componentes (obtenidos el mismo día y exportados con
`git archive`; tras el cambio de la rama de publicación, el `main` de cada componente tiene el mismo árbol que la punta de su rama `debian13`). La tabla del
2026-11-23 estaba desactualizada en 20 filas porque el trabajo de cabeceras SPDX añadió cabeceras `GPL-2+` y `other` a archivos que no tenían ninguna. Puntas leídas:
tlania-framework 3fba19916d, tlania-firstboot dd7865d612, tlania-config_helpers 771370cd07, tlaniaPBX 01b1d0ddf8, tlania-pbx 9e2bd68267, tlania-system 02211198fa, tlania-security b18a0fda26, tlania-email_admin c8161b51a6, tlania-reports aefa173d79, tlania-agenda d2a170c904, tlania-endpointconfig2 5d683aa62b, tlania-my_extension 6e431159fa, tlania-extras 34676fda2b, tlania-storage 29ac954022, tlania-geoip 932a66a1c2, tlania-packetbl b8bee298af, tlania-portknock 2948cb20f2, tlania-prosody-auth cc366985d2, tlania-control-panel 34ac5a51fa, tlania-asterisk bcf03726af, tlania-release 8f58840cdc, tlania-sounds-es-mx 33597a2e48.
Las cabeceras se cuentan en el código fuente propio (`.php .sh .py .pl .js .tpl .c .cpp .go .lua .agi`, sin `libs/`, `vendor/`,
`pear/`, `smarty/`, `build/` ni `debian/`) con `tools/legal/header_count.py <workspace-root>` (prueba:
`tools/legal/header_count_test.sh`); "Headers" indica las formas de cabecera encontradas y el número de archivos leídos; los archivos
sin cabecera son el resto. `LICENSE-file` es la línea del linaje FreePBX "License for all code of this module can be
found in the license file inside the module directory"; `other` es una cabecera no GPL (etiqueta SPDX, MIT/BSD/Apache, sobre todo
código de terceros incluido dentro de directorios propios, cada uno cubierto por THIRD_PARTY.md). El primer recuento (2026-11-21) leyó a mano las
bifurcaciones para AlmaLinux 10; las diferencias son archivos añadidos o reescritos desde entonces (pruebas, auxiliares de Debian) y la
forma "version 3 of the License, or later", que ahora se cuenta como GPL-3+. No se cambia la licencia de nada (se conservan las licencias y el código se publica): esta tabla solo
registra la evidencia y la expresión SPDX que cada paquete debe declarar.

Formas de cabecera encontradas:
- **Cabecera de Elastix/Issabel**: "The contents of this file are subject to the General Public License (GPL) Version 2 … http://www.opensource.org/licenses/gpl-license.php" (sin "or later") → se cuenta como GPL-2.
- **Cabecera de Issabel 4/5**: "GNU General Public License … either version 3 of the License, or (at your option) any later version" → GPL-3+.
- **issabelPBX** (linaje FreePBX): sobre todo "either version 2 … or any later version" → GPL-2+.

Los encabezados de la tabla se conservan en inglés porque `tools/legal/coherence.py` y `tools/legal/licenses_table_test.sh` los leen por nombre.

| Repo | LICENSE file on `main` | EL spec `License:` (`el10-final`) | Headers (files) | Upstream license | SPDX for the spec | debian/copyright | Notes |
|---|---|---|---|---|---|---|---|
| framework | texto GPL-3.0 | GPL | GPL-2: 30, GPL-2+: 73, GPL-3+: 87, other: 10 (of 262 files) | IssabelFoundation/framework LICENSE GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-framework` · `GPL-2.0-only and GPL-3.0-or-later` | conflicto documentado (se conservan ambos textos) |
| firstboot | texto GPL-3.0 (añadido; antes no había) | GPL | GPL-2+: 11 (of 13 files) | same family (no file upstream) | `GPL-3.0-or-later` | `tlania-firstboot` · `GPL-3.0-or-later` | añadir LICENSE (GPLv3, como el resto de los repositorios de Issabel 5) |
| config_helpers | GPL-3.0 | GPL | other: 10 (of 11 files) | GPLv3 | `GPL-3.0-or-later` | `tlania-config_helpers` · `GPL-3.0-or-later` | — |
| issabelPBX (tlaniaPBX) | GPL-3.0 | GPL | GPL-2: 8, GPL-2+: 19, GPL-3+: 4, AGPL-3: 11, AGPL-3+: 1, LGPL: 2, LICENSE-file: 108, other: 148 (of 766 files) | IssabelFoundation/issabelPBX GPLv3; FreePBX 2.x GPL-2+ | `GPL-2.0-or-later AND GPL-3.0-or-later AND AGPL-3.0-or-later AND AGPL-3.0-only` | `tlaniaPBX` · `GPL-2.0-or-later and GPL-3.0-or-later` | las cabeceras de los módulos conservan la GPL-2+ de FreePBX; módulos AGPL: callforward, sipsettings, userman (AGPLv3+), iaxsettings, managersettings (AGPLv3); la sección 13 se cumple con el enlace al código fuente en el pie del administrador, con la versión del paquete (tlaniaPBX 5a31aee1); `debian/copyright` da a los cinco módulos AGPL sus propios párrafos `Files:`; `tgzassets/moh/*` (asterisk-moh-opsound-wav 2.03, idéntico byte a byte) es CC-BY-SA-3.0 en su propio párrafo `Files:` |
| pbx | GPL-3.0 | GPL | GPL-2: 23, GPL-2+: 19, other: 8 (of 82 files) | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-pbx` · `GPL-2.0-only and GPL-3.0-or-later` | conflicto documentado; las pistas de FreePlay Music `setup/asterisk/moh/fpm-*.wav` (con licencia "for use in conjunction with the Asterisk software only") se eliminaron en tlania-pbx 5.0.0.23; las tres pistas restantes las añadió el mantenedor de Issabel en 2017 ("New and original moh") y las cubre `Files: *` |
| system | GPL-3.0 | GPL | GPL-2: 42, GPL-2+: 30, other: 7 (of 125 files) | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-system` · `GPL-2.0-only and GPL-3.0-or-later` | conflicto documentado |
| security | GPL-3.0 | GPL | GPL-2: 27, GPL-2+: 32, other: 4 (of 97 files) | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-security` · `GPL-2.0-only and GPL-3.0-or-later` | conflicto documentado |
| email_admin | GPL-3.0 | GPL | GPL-2: 21, GPL-2+: 34 (of 75 files) | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-email_admin` · `GPL-2.0-only and GPL-3.0-or-later` | conflicto documentado |
| reports | GPL-3.0 | GPL | GPL-2: 25, GPL-2+: 19, other: 12 (of 88 files) | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-reports` · `GPL-2.0-only and GPL-3.0-or-later` | conflicto documentado |
| agenda | texto GPL-2.0 (añadido; antes no había) | GPL | GPL-2: 9, GPL-2+: 9 (of 33 files) | no file upstream | `GPL-2.0-only` | `tlania-agenda` · `GPL-2.0-only` | añadir LICENSE = texto GPLv2 (lo que declaran las cabeceras) |
| endpointconfig2 | texto GPL-2.0 (añadido; antes no había) | GPL | GPL-2: 11, GPL-2+: 25, other: 3 (of 87 files) | no file upstream | `GPL-2.0-only` | `tlania-endpointconfig2` · `GPL-2.0-only` | añadir el texto GPLv2; Ember incluido (MIT) en THIRD_PARTY |
| my_extension | texto GPL-2.0 (añadido; antes no había) | GPL | GPL-2: 4, GPL-2+: 9, other: 1 (of 18 files) | no file upstream | `GPL-2.0-only` | `tlania-my_extension` · `GPL-2.0-only` | añadir el texto GPLv2 |
| extras | texto GPL-2.0 (añadido; antes no había) | GPL | GPL-2: 2, GPL-2+: 10 (of 15 files) | no file upstream | `GPL-2.0-only` | `tlania-extras` · `GPL-2.0-only` | añadir el texto GPLv2 |
| storage | GPL-3.0 | GPL | GPL-2: 2, GPL-2+: 9, other: 1 (of 15 files) | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-storage` · `GPL-2.0-only and GPL-3.0-or-later` | conflicto documentado |
| geoip | texto GPL-2.0 (añadido; antes no había) | GPLv2 | other: 6 (of 7 files) | geoip-api-c LGPL-2.1+ bundled | `GPL-2.0-or-later AND ISC` | `tlania-geoip` · `GPL-2.0-or-later` | se añadió el texto GPLv2; la biblioteca C de GeoIP (LGPL-2.1-or-later) ya no se incluye (se usa `libgeoip` de Debian); el conversor `setup/src/geoip-csv-to-dat.cpp` es ISC (cabecera) y tiene su propio párrafo `Files:` |
| packetbl | texto GPL-3.0 + COPYING con texto GPL-2.0 (COPYING añadido) | GPL-2.0-or-later | GPL-2+: 2, other: 7 (of 11 files) | packetbl upstream GPL-2+ | `GPL-2.0-or-later` | `tlania-packetbl` · `GPL-2.0-or-later` | el archivo LICENSE es GPLv3 mientras que la especificación y las cabeceras dicen GPL-2+: se añade COPYING con GPLv2, se conserva el archivo GPLv3 y NOTICE lo explica |
| portknock | GPL-3.0 | GPL-3.0-or-later | other: 6 (of 8 files) | GPLv3 | `GPL-3.0-or-later` | `tlania-portknock` · `GPL-3.0-or-later` | — |
| prosody-auth | texto GPL-3.0 (añadido; antes no había) | GPL | GPL-2+: 9 (of 12 files) | no file upstream | `GPL-3.0-or-later` | `tlania-prosody-auth` · `GPL-3.0-or-later` | añadir LICENSE (GPLv3; ninguna cabecera dice otra cosa) |
| panel-issabel5 | texto GPL-2.0 (añadido; antes no había) | GPL | GPL-2: 3, GPL-2+: 17, other: 2 (of 26 files) | no file upstream | `GPL-2.0-only` | `tlania-control-panel` · `GPL-2.0-only` | añadir el texto GPLv2; Ember/Handlebars incluidos (MIT) en THIRD_PARTY |
| tlania-asterisk (nuevo) | texto GPL-2.0 (empaquetado) | — | none (of 8 files) | Asterisk `LICENSE`: GPL version 2 with the OpenSSL/OpenH323/UniMRCP/UW IMAP linking permission and the AMI/AGI/ARI statement | `GPL-2.0-only WITH Asterisk-linking-protocols-exception` | `tlania-asterisk` · `GPL-2.0-only with Asterisk-linking-protocols exception` (DEP-5 wording of the SPDX expression) | solo empaquetado: el código fuente son los tarballs originales sin cambios; pjproject GPL-2.0-or-later, códec GSM TU-Berlin-1.0, iLBC BSD-3-Clause, sonidos en inglés y música en espera CC-BY-SA-3.0, `debian/*` GPL-2.0-only, cada uno en su propio párrafo `Files:` |
| tlania-release (nuevo) | texto GPL-3.0 | — | other: 5 (of 6 files) | new Tlania code | `GPL-3.0-or-later` | `tlania-release` · `GPL-3.0-or-later` | el arte original de Tlania en `src/branding/` bajo la misma licencia |
| tlania-sounds-es-mx (nuevo) | texto GPL-2.0 (empaquetado) | — | none (of 7 files) | Spanish adaptation of the Asterisk prompt texts (CC-BY-SA-3.0) | `CC-BY-SA-3.0` | `tlania-sounds-es-mx` · `CC-BY-SA-3.0` | solo empaquetado: el código fuente son los tarballs de publicación del juego de voz; `debian/*` GPL-2.0-only en su propio párrafo `Files:` |

Regla para los repositorios sin archivo LICENSE: el texto de licencia que declaran las cabeceras del código fuente (GPLv2 donde las cabeceras dicen Version 2); donde no hay cabeceras (firstboot, prosody-auth), la licencia de la familia de los repositorios de Issabel 5 (GPLv3). No se cambia la licencia de ningún archivo; la redacción "or later" nunca se añade donde la cabecera no la tiene.

Repositorios nuevos (`tlania`, `tlania-release`, `tlania-asterisk`, `tlania-repo`): `tlania-asterisk` empaqueta Asterisk bajo su propia `GPL-2.0-only` (Asterisk es GPLv2 con el texto de excepción de Digium/Sangoma conservado del tarball); el código nuevo de Tlania (release, renombrador, scripts de construcción) va bajo `GPL-3.0-or-later`.

Aplicado: cada repositorio tiene el archivo LICENSE indicado arriba y su `debian/copyright` (DEP-5) usa identificadores
SPDX (`Expat` es el nombre DEP-5 de MIT). La columna "debian/copyright" nombra el repositorio y la licencia de
su párrafo `Files: *`; las licencias de la expresión que se mantienen en otros párrafos (módulos AGPL, el conversor de geoip,
componentes incluidos de Asterisk) tienen sus propios párrafos `Files:`. Verificación de coherencia: la licencia de cada `Files: *`
está en la expresión SPDX, cada licencia de la expresión aparece en un párrafo `Files:`, `NOTICE` declara la misma
expresión, cada ruta de `THIRD_PARTY.md` está cubierta por un párrafo `Files:` y cada nombre corto es un identificador SPDX
con su texto de licencia.
Se ejecuta con `tools/legal/coherence.py <workspace-root>` (se esperan 0 discrepancias; su prueba es `tools/legal/coherence_test.sh`).

## Regeneración (2026-11-23, puntas de `official/main`)
Espacio de trabajo: los 23 repositorios obtenidos de `official` y exportados con `git archive official/main` uno junto a otro
(recuento de cabeceras, coherencia); la compuerta de código fuente y gitleaks se ejecutan sobre clones desechables (`git clone --shared`) con checkout
de los mismos SHA, porque ambos leen git. No se editaron los clones de los componentes.
- `tools/legal/coherence.py <workspace-root>`: `repos=22 thirdparty_paths=151 discrepancies=0` (salida 0);
  `tools/legal/coherence_test.sh`: ALL PASS.
- `tools/legal/header_count.py <workspace-root>`: `total repos=22 files=1739 GPL-2: 207, GPL-2+: 24, GPL-3+: 91,
  AGPL-3: 11, AGPL-3+: 1, LGPL: 2, LICENSE-file: 108, other: 70 none=1225` (salida 0; las líneas por repositorio son la columna
  "Headers"); `tools/legal/header_count_test.sh`: ALL PASS. Los mismos recuentos que la ejecución de `debian13` (árboles idénticos).
- La licencia de `Files: *` de cada `debian/copyright` leída en `main` es igual a la columna "debian/copyright"; cada repositorio tiene
  su archivo LICENSE (tlania-packetbl también COPYING); cada fila nombra su licencia.
- Compuerta de código fuente: `bash tests/no_issabel_test.sh <clone>` (la copia propia de cada repositorio): `0 issabel hit(s) outside
  keep.txt`, salida 0, en los 20 repositorios renombrados. tlania-asterisk y tlania-release no llevan copia (repositorios
  nuevos; la copia del repositorio paraguas informa 5 y 3 coincidencias ahí: la atribución "deriva de Issabel" en
  `debian/copyright` y las pruebas que prohíben relaciones con `issabel`, todas intencionales); tlania-distro es el paraguas que
  contiene el inventario del renombrado y no es objetivo de la compuerta.
- Compuerta de secretos: `gitleaks git --redact -c .gitleaks.toml --log-opts=<main SHA> <clone>` (8.30.1; `.gitleaks.toml`
  idéntico byte a byte en los 23 repositorios): salida 0, "no leaks found" en los 23 (commits analizados: agenda 95,
  asterisk 28, config_helpers 63, control-panel 61, distro 426, email_admin 116, endpointconfig2 142, extras 72,
  firstboot 182, framework 491, geoip 67, my_extension 75, packetbl 62, pbx 304, tlaniaPBX 1980, portknock 53,
  prosody-auth 56, release 29, reports 136, security 216, sounds-es-mx 15, storage 47, system 318).
- Compuerta de paquetes: última ejecución sobre las puntas de `debian13` (20 paquetes compilados desde el código fuente, 27 `.deb`, más el conjunto
  tlania-asterisk / tlania-sounds-es-mx ya compilado, 8 `.deb`): `rename/gate/no_issabel_deb.sh *.deb` → 0 coincidencias; `lintian -L
  '>=info'`: ninguna etiqueta de copyright en nivel error ni advertencia. `main` tiene los mismos árboles; no se recompiló aquí.
- Compuerta de ejecución (en la VM de la validación del candidato de publicación): no forma parte de esta ejecución.
- GitHub Actions, última ejecución en `main` (`gh run list --branch main --limit 1`), conclusión y SHA de la punta, todos en la punta
  de `main` indicada arriba: tlania-agenda success `e435f87516`, tlania-asterisk success `6b63cef465`, tlania-config_helpers
  success `ee6623be5f`, tlania-control-panel success `51aec18eb2`, tlania-email_admin success `3c105f7fdb`,
  tlania-endpointconfig2 success `cd8a102aef`, tlania-extras success `ea5f4bb35f`, tlania-firstboot success
  `9911469865`, tlania-framework success `2472656f22`, tlania-geoip success `bef7bb73dc`, tlania-my_extension success
  `c44f5eab0e`, tlania-packetbl success `5d884624dc`, tlania-pbx success `b9b034d9d3`, tlania-portknock success
  `61c5055b38`, tlania-prosody-auth success `d84c8bcfb7`, tlania-release success `f4513bac5f`, tlania-reports success
  `b9a5acfe8c`, tlania-security success `ea836d7a17`, tlania-sounds-es-mx success `9313b98200` (workflow_dispatch),
  tlania-storage success `06d6f8e101`, tlania-system success `7bd68832b5`, tlaniaPBX success `e541469fe8`
  (workflow "Deb13 build and tests"); tlania-distro **failure** `edabdfde94` (workflow "distro", ejecución 45324642934, job `tests`: pass=50 fail=5 skip=3; fallan `tests/migration/rehearse_test.sh` ("VMID outside the lab range: exit 2"), `repo/tests/{client,collect,publish,rotation}_test.sh` (el árbol de fixtures firmado no se construyó); abierto, no se corrigió aquí).

## Eliminado antes de publicar (2026-11-21)
Código de terceros no libre o sin licencia que se eliminó o reemplazó: tema de administración Neon (licencia de Envato, sin redistribución con el código fuente), IRANSans (fuente comercial) → Vazirmatn (OFL-1.1), GSAP 1.9.3 (licencia gratuita revocable) → transiciones CSS, amCharts 4 (linkware con cláusula de prohibición de venta) → jsVectorMap 1.7.0 (MIT), jqueryTooltip.js (sin licencia) → jQuery UI Tooltip (MIT). Se añadieron los textos de licencia junto a cada componente MIT/Apache incluido que no tenía uno.
