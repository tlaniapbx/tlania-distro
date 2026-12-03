# Cumplimiento de licencias de medios (activos que no son código)

Alcance: imágenes, logotipos, iconos, arte de la mascota, fuentes tipográficas y audio versionados en los 23 repositorios de Tlania, más los activos de publicación de `tlania-sounds-es-mx`. Fecha de la auditoría: 2026-11-28. Auditoría de solo lectura: no se cambió ningún activo, cabecera ni licencia.

Este documento es un inventario técnico de evidencia, no una certificación legal de cumplimiento. El detalle legible por máquina está en `reports/license-audit/media-inventory.csv` (54 filas, columnas `repo,path_or_glob,type,count,origin,license_evidence,license,holder,redistribution_ok,notes`).

## Método y reglas aplicadas

- Fuente de verdad: `git ls-files` por repositorio, `debian/copyright`, `NOTICE`, `THIRD_PARTY.md`, `ATTRIBUTION.md`, `LICENSE.md` junto a los activos, comentarios de los SVG, el historial de git y (en solo lectura, fuera de los 23 repositorios) el proyecto generador `~/github/APBX`.
- Sin acceso a la red: no se pudieron obtener las sumas de verificación del origen, los textos de licencia del origen ni los términos de los proveedores. Todo lo que los requiere se marca como no verificado.
- Ningún activo se declara GPL por defecto. Una licencia se registra solo cuando un archivo, un aviso o una declaración del titular la establece. Un párrafo general `Files: *` con GPL en `debian/copyright` se considera evidencia insuficiente para medios. La evidencia insuficiente produce `NOASSERTION` más un incidente pendiente de revisión.
- El copyright de un activo y los derechos de marca de Tlania son cuestiones separadas (ver "Uso de marca").

## Resumen del inventario (medios versionados)

| Grupo | Cantidad (aprox.) | Estado de la evidencia |
|---|---|---|
| Fuentes incluidas con los temas (Inter, Space Grotesk, IBM Plex Mono, Vazirmatn, Glyphicons, Font Awesome 4.4.0, Entypo) | 18 + 4 + 20 + 8 + 4 archivos | Licencias declaradas; texto OFL y avisos incompletos (MED-09, MED-13) |
| Marca y logotipo de Tlania en SVG y PNG (`tlania-release/src/branding`, copias en los temas) | 4 SVG + 14 ráster en release; 16 SVG + 4 PNG en framework | El titular declara GPL-3.0-or-later; contradicción en framework (MED-10) |
| Mascota Tania, arte de grecas, logotipo del README | 36 imágenes de temas + 15 grecas + 46 copias del README + 4 divisores | Sin procedencia ni licencia por activo: NOASSERTION (MED-01) |
| Iconos de módulos derivados de Font Awesome Free | 195 (temas) + 24 (docs) | Atribución CC-BY-4.0 presente salvo en el tema `tania` (MED-11) |
| Imágenes de interfaz, banderas y fondos de teléfono heredados de Issabel/Elastix | unos 2,500 archivos ráster en 14 repositorios | Solo licencia general: NOASSERTION por archivo (MED-12, MED-08) |
| Audio de avisos, tlaniaPBX | 108 archivos de avisos + 5 pistas de música CC-BY-SA | Avisos: sin evidencia (MED-06); música: CC-BY-SA-3.0 declarada |
| Audio de música, tlania-pbx | 3 WAV | Sin evidencia (MED-07) |
| Audio, tlania-sounds-es-mx (activos de publicación, no están en git) | 598 avisos básicos + 1,344 adicionales, 4 formatos cada uno | CC-BY-SA-3.0 declarada; evidencia débil de los términos de ElevenLabs (MED-03, MED-04) |

Repositorios sin medios aparte de los dos `webp` del README: tlania-config_helpers, tlania-firstboot, tlania-geoip, tlania-packetbl, tlania-portknock, tlania-prosody-auth, tlania-asterisk (descarga sonidos CC-BY-SA durante la compilación).

## Hallazgos por familia de activos

### 1. Fuentes tipográficas

| Familia | Dónde | Evidencia de licencia | Veredicto |
|---|---|---|---|
| Inter, Space Grotesk, IBM Plex Mono (WOFF2 latin y latin-ext de Google Fonts) | `tlania-framework/framework/html/themes/{tania,tania2,tania3}/fonts/tania/` | Tabla de `LICENSE.md`: OFL-1.1 con URL de origen; `debian/copyright` OFL-1.1 | OFL-1.1, redistribución permitida con condiciones. `LICENSE.md` enlaza la OFL pero no contiene su texto, los avisos de copyright por familia ni los Reserved Font Names. |
| Vazirmatn 33.003 | `themes/farsi_rtl/fonts/vazirmatn/` | Se incluye `OFL.txt` | OFL-1.1, completa. |
| Font Awesome 4.4.0 (fuente + CSS) | `framework/html/libs/font-icons/font-awesome/` | Cabecera del CSS: fuente SIL OFL 1.1, CSS MIT; `THIRD_PARTY.md:34` | OFL-1.1 (fuente) y MIT (CSS). Sin texto OFL en el directorio. |
| Entypo | `framework/html/libs/font-icons/entypo/` | Sin licencia en los archivos; `THIRD_PARTY.md:35,53-54` cita el origen: pictogramas CC-BY-SA-3.0, fuente OFL-1.1 | Lo declara Tlania; no verificable sin conexión. Cadena de atribución requerida: "Entypo pictograms by Daniel Bruce - www.entypo.com". |
| Glyphicons Halflings (Bootstrap 3.4.1) | `themes/*/fonts/glyphicons-halflings-regular.*` | `THIRD_PARTY.md:37`, MIT | MIT. |

Distinciones de licencia que deben mantenerse:

- Iconos de Font Awesome (glifos SVG/PNG de Font Awesome Free 5/6): CC-BY-4.0. Se usan solo como base de los 65 iconos de módulos (ver la sección 3).
- Fuentes de Font Awesome: OFL-1.1. El repositorio incluye las fuentes de FA 4.4.0, no las de FA Free 5/6; el `ATTRIBUTION.md` de los iconos dice expresamente que no se redistribuyen tipografías.
- Código de Font Awesome (CSS/JS): MIT.

No existe ningún archivo de Inter, Space Grotesk ni IBM Plex Mono fuera de los tres temas `tania*`. Los SVG del logotipo no contienen `<text>` ni `font-family`, así que no incrustan ninguna fuente.

### 2. Logotipos de Tlania, mascota Tania y arte decorativo

- SVG maestros del logotipo, la marca, el wordmark y el spinner: `tlania-release/src/branding/*.svg` (4); rásters generados por `render.sh` (13 PNG, 1 ICO). `debian/copyright:12-15` y el comentario de los SVG declaran GPL-3.0-or-later, obra original, copyright de Evert Daniel Romero Garrido. Es una declaración expresa del titular: se registra como GPL-3.0-or-later.
- Los mismos SVG se copian en los cuatro temas del framework (`themes/*/images/tlania/`, 16 archivos) y en `tlania_logo_pattern.png` (4). `tlania-framework/NOTICE:17-19` dice que el arte de Tlania está "bajo la licencia de este repositorio" (GPL-2.0-only en `debian/copyright`). Se afirman dos licencias para archivos idénticos: incidente MED-10.
- Mascota Tania (avatares, hero, busto, logotipo, marca, wordmark, banda de greca: 36 imágenes de temas), bordes y frisos de greca (15 en los temas, 4 divisores del README) y el logotipo del README `docs/images/tlania-logo.webp` (23 copias idénticas, prefijo SHA-256 `ae5d289f23d2`) más `cenefa-greca-escalonada-01.webp` (23 copias, `74a7097a48e3`): la única procedencia es la declaración del titular (`THIRD_PARTY.md:55-57`: "las imágenes de la mascota tania* son propias del tema"). No hay autor, herramienta, fecha de creación, archivo maestro ni script de generación, y no se indica si se usó IA generativa. El historial de git (`ce79b22`, `9df0ecd`) solo muestra quién las confirmó. Licencia: NOASSERTION; incidente MED-01.
- No se encontraron fotografías de fondo de origen Tlania. Los fondos heredados están en la sección 4.

### 3. Iconos

- 65 iconos de módulos por tema en `tania`, `tania2` y `tania3` (195 PNG): siluetas derivadas de los SVG sólidos de Font Awesome Free, compuestas en emblemas originales de Tlania. `tania2` y `tania3` llevan `images/tania/icons/ATTRIBUTION.md` (CC-BY-4.0, Fonticons Inc., con la lista de modificaciones). El tema `tania` tiene los mismos 65 archivos y no tiene archivo de atribución: incidente MED-11. No se indica la versión de FA Free.
- `tlania-distro/docs/images/icons/` y `tlaniaPBX/docs/images/icons/` contienen cada uno 12 de esos iconos más el mismo `ATTRIBUTION.md`, que todavía dice "65 iconos" (discrepancia de texto, baja).
- La licencia CC-BY-4.0 cubre las formas de glifos derivadas de FA; la licencia de las composiciones de emblemas de Tlania no está declarada (NOASSERTION).
- famfamfam Silk Icon Set (CC-BY-2.5, Mark James): `tlaniaPBX/framework/README.md:34` lo atribuye. Nombres de archivo como `user_add.png`, `application_link.png`, `telephone_key.png` en `tlania-framework/framework/html/images/` (11 coincidencias de nombre) y `resultset_*.png`, `cog.png` en tlaniaPBX (17 coincidencias) coinciden con el conjunto Silk. La coincidencia de nombres no es prueba; no hay atribución en `tlania-framework/debian/copyright`: incidente MED-08.
- 14 SVG de banderas redondas (`tlaniaPBX/framework/amp_conf/htdocs/admin/images/*.svg`) y 248 PNG de banderas en los cuatro temas no tienen aviso de origen (NOASSERTION).

### 4. Imágenes de interfaz heredadas

Unas 494 imágenes de los temas del framework (fondos, botones, medidores, la fuente en capas `icons.psd` en cada listado de tema) y unos 1,900 iconos y capturas de ayuda en los repositorios de módulos (agenda 42, control-panel 26, email_admin 64, endpointconfig2 26, extras 3, my_extension 5, reports 93, security 94, storage 8, system 187, pbx 62 + 40 PNG de caché de phpqrcode, tlaniaPBX unas 110) descienden de Issabel, Elastix y FreePBX. Su única evidencia de licencia es el párrafo `Files: *` a nivel de repositorio. Como no se declara GPL por defecto, son NOASSERTION por archivo (MED-12). Observaciones:

- El tema "Neon" de Envato se eliminó (`LEGAL.md` (sección «Componentes de terceros eliminados antes de publicar»), `tests/theme_licensing_test.php`), pero la prueba revisa nombres y palabras, no los píxeles de las imágenes; no puede descartarse algún residuo.
- `tlania-endpointconfig2/setup/tftpboot/backgrounds/` (3 BMP de Fanvil, 1 JPG de Grandstream, confirmados en 2018 por el usuario `root`) pueden mostrar marcas de los fabricantes.
- `tlania-security/modules/sec_geoip_map/images/{explosion,stars,twinkling}.png`, `misil.svg`: origen desconocido; `gota-tlania.png` tiene nombre de Tlania (propietario declarado, sin documentar).
- `tlania-pbx/modules/qr_batch/libs/phpqrcode/cache/*.png` (40) son archivos de caché de la biblioteca versionados en git; no los cubre `THIRD_PARTY.md`.

### 5. Audio

#### 5.1 tlania-sounds-es-mx (juego de voz es-MX de Tania)

Hechos (todos tomados de archivos, no de memoria):

- El repositorio git contiene solo el empaquetado (28 archivos versionados, 2 webp). El audio está en ocho activos de la publicación `v1.0.0`, fijados por `sources/tlania-sounds-es-mx.sha256` (básico y adicional por gsm, ulaw, alaw, g722). `sources/get-orig.sh` indica que la publicación es privada.
- Se compararon los dos tarballs GSM locales de `~/github/APBX/dist/` con los hashes fijados: el básico `e1e3a9fa...` y el adicional `ca6553f7...` coinciden. El GSM básico contiene 598 archivos y el adicional 1,344, de acuerdo con los inventarios `voces-es/inventario-core-24.csv` (598 filas: 415 ok, 136 nuevos, 30 solo en español, 17 sin voz) e `inventario-extra-24.csv` (1,344 filas: 1,340 nuevos, 4 sin voz). 21 archivos son tonos o silencios copiados sin cambios de los sonidos básicos en español del origen.
- Generación: `APBX/scripts/generar_voces.py` (API de ElevenLabs, modelo `eleven_v4`, id de voz `dDJkKxQsJztk8WtH6HIX`, parámetros de estabilidad y similitud, masters en mp3 convertidos a 6 formatos; 4 se empaquetan). Textos: columna `texto_es` adaptada de los textos en inglés de los avisos de Asterisk (columna `texto_en`) y, en 527 filas del conjunto básico, de un texto de referencia oficial en español (`texto_es_referencia`).
- Licencia declarada en `tlania-sounds-es-mx/debian/copyright`: `Files: *` CC-BY-SA-3.0 (2026 Evert Daniel Romero Garrido, proyecto de voz APBX); tonos y silencios: CC-BY-SA-3.0, Sangoma Technologies (Digium); `debian/*`: GPL-2.0-only. El `LICENSE` de la raíz del repositorio es GPL-2.0 y, según `NOTICE` y `README`, cubre solo el empaquetado. Las dos licencias se aplican a archivos distintos y no se combinan en una sola obra; CC-BY-SA-3.0 no es compatible con la GPL, por lo que deben seguir así.
- Términos de ElevenLabs: la única evidencia es la frase de `debian/copyright` según la cual el plan de pago concede uso comercial y redistribución, "confirmado por el propietario del proyecto, 2026-11-23" (repetida en `README.md` y `docs/manual/15-limites-conocidos.md`). No se guarda el nivel del plan, la versión o fecha de los términos, ninguna factura ni captura, y "voz propia" no aclara si la voz es diseñada, de biblioteca o clonada.

Juicio: la redistribución bajo CC-BY-SA-3.0 es plausible y está declarada por el titular, pero tres puntos no están demostrados (MED-03, MED-04, MED-05).

#### 5.2 Otro audio

- `tlaniaPBX/tgzassets/moh/*.wav` (5 pistas de opsound.org): CC-BY-SA-3.0 con créditos nominales en `debian/copyright:24-32`. `tlania-asterisk` descarga las mismas pistas y los sonidos básicos en inglés durante la compilación (`debian/copyright:41,46`; NOTICE:14).
- Avisos de módulos de `tlaniaPBX` (108 archivos: `core/sounds`, `dictate`, `directory` incluido `fr`, `ivr`, `pbdirectory` y `speeddial` en en, en_GB, fr, it, ja, es, `framework/amp_conf/sounds`): sin crédito de grabación ni licencia, cubiertos solo por el párrafo `Files: *` GPL-2.0-or-later. Una grabación de voz no es software; declararla GPL no tiene sustento en el repositorio: NOASSERTION, MED-06.
- `tlania-pbx/setup/asterisk/moh/` (3 WAV, commit de 2017 "New and original moh :)" del mantenedor de Issabel): sin compositor ni licencia; MED-07. Las pistas `fpm-*.wav` de FreePlay Music se eliminaron en 5.0.0.23 (`debian/changelog:31`, `LEGAL.md` (sección «Componentes de terceros eliminados antes de publicar»)) porque su licencia permite el uso "solo con el software Asterisk"; a estas tres les aplica la misma clase de riesgo.
- `tlania-framework/tests/fixtures/.../*.wav` (4): fixtures de prueba de origen desconocido (MED-14).

## Uso de marca (aparte del copyright de los activos)

- Las licencias de copyright (GPL, CC-BY-SA, CC-BY) otorgan derechos sobre la expresión de un archivo. Ninguna otorga derechos de marca, y los textos de la GPL expresamente no lo hacen.
- La sección "Marcas" de `LEGAL.md` trata las marcas de terceros (Debian, Asterisk, Issabel, Elastix) y los avisos de no afiliación. No tiene política para el nombre Tlania, la marca Tlania ni el personaje Tania.
- Como la marca y el wordmark de Tlania están declarados GPL-3.0-or-later, cualquiera puede copiar y modificar los archivos, pero nada dice si puede usar el nombre "Tlania" o la imagen de Tania para identificar una distribución derivada. Decisión pendiente (MED-02): publicar una política de marca (por ejemplo, las distribuciones modificadas deben cambiar de nombre y retirar el logotipo y la mascota) y, si se desea, una licencia distinta para la imagen y la voz de la mascota que no sea GPL por defecto.
- Las marcas de terceros dentro de los medios (fondos de Fanvil y Grandstream, cualquier residuo de Issabel/Elastix) no están licenciadas a Tlania por los términos del copyright.

## Registro de incidentes (medios)

Severidad: alta = derecho de redistribución no demostrado para un activo incluido; media = brecha de atribución o de aviso, o contradicción; baja = informativa. Todos están pendientes de revisión; esta auditoría no resolvió ni alteró ninguno.

| ID | Sev. | Incidente | Evidencia de ruta | Qué se necesita para cerrarlo |
|---|---|---|---|---|
| MED-01 | alta | La mascota Tania y el arte pictórico de Tlania no tienen procedencia ni licencia por activo; no se declara ni se excluye el uso de IA | `tlania-framework/NOTICE:17-19`, `tlania-framework/THIRD_PARTY.md:55-57`, `*/docs/images/tlania-logo.webp` (23 idénticos), `themes/*/images/tania/*` | Declaración del titular sobre la creación (autor, herramienta, fecha), archivos maestros, licencia elegida para el arte |
| MED-02 | alta | No hay política de marca de Tlania; las concesiones de copyright de la GPL no cubren el nombre, el logotipo ni Tania | `tlania-distro/LEGAL.md` sección "Marcas" (solo marcas de terceros) | Documento de política de marca y decisión sobre el uso de la mascota |
| MED-03 | alta | Los derechos comerciales y de redistribución de ElevenLabs descansan en una confirmación del propietario; no se guarda el plan, la versión de los términos ni el origen de la voz | `tlania-sounds-es-mx/debian/copyright` (comentario de Files: *), `README.md`, `docs/manual/15-limites-conocidos.md:15` | Copia con fecha del plan y de los términos vigentes al generar el audio; origen del id de voz (diseñada, de biblioteca o clonada) con consentimiento si es clonada |
| MED-04 | media | Atribución CC-BY-SA incompleta: los textos se adaptaron de los avisos de Asterisk y de un texto de referencia oficial en español, pero solo se acredita a Sangoma/Digium; los tarballs de audio no llevan archivo LICENSE ni CREDITS | párrafos de `debian/copyright`; `APBX/voces-es/inventario-core-24.csv` columna `texto_es_referencia`; listado del tarball GSM básico | Lista de créditos de los locutores y traductores originales; texto de licencia y créditos dentro del directorio de audio empaquetado |
| MED-05 | media | GPL-2.0-only (empaquetado) y CC-BY-SA-3.0 (audio) mezcladas en un repositorio y paquete con un `LICENSE` raíz GPLv2 y una publicación privada que aloja las fuentes | `tlania-sounds-es-mx/LICENSE`, `NOTICE`, `sources/get-orig.sh` | Mantener explícitos los ámbitos; hacer obtenibles los tarballs originales para efectos de la oferta de código fuente |
| MED-06 | alta | 108 grabaciones de avisos en tlaniaPBX sin crédito de grabación ni licencia; la GPL-2.0-or-later general no tiene sustento | `tlaniaPBX/{core,dictate,directory,ivr,pbdirectory,speeddial,paging,findmefollow}/sounds/**`, `framework/amp_conf/sounds/*.gsm` | Evidencia de crédito del origen FreePBX/Issabel por conjunto, o eliminación o reemplazo |
| MED-07 | alta | 3 WAV de música en tlania-pbx sin compositor ni licencia | `tlania-pbx/setup/asterisk/moh/*.wav`, commit `188e3f7` | Evidencia de compositor o licencia, o eliminación (misma clase que las pistas de FreePlay eliminadas) |
| MED-08 | media | Probables archivos del Silk Icon Set (CC-BY-2.5) sin atribución en tlania-framework y en repositorios de módulos | `tlania-framework/framework/html/images/{user_add,application_link,clock_link,email_edit,telephone_key}.png`, `tlaniaPBX/digium_phones/images/resultset_*.png`; la atribución existe solo en `tlaniaPBX/framework/README.md:34` | Confirmar por suma de verificación contra Silk 1.3 y luego añadir la atribución a `debian/copyright` y NOTICE |
| MED-09 | media | No se incluyen el texto OFL ni los avisos con Inter, Space Grotesk, IBM Plex Mono y Font Awesome 4.4.0, aunque `debian/copyright` dice que el texto se incluye | `themes/*/fonts/tania/LICENSE.md`, `libs/font-icons/font-awesome/` | Añadir el texto OFL-1.1 y la línea de copyright de cada familia; corregir el comentario de `debian/copyright` |
| MED-10 | media | El branding SVG/PNG de Tlania lleva dos licencias (GPL-3.0-or-later en tlania-release, "licencia de este repositorio" = GPL-2.0-only en framework) | `tlania-release/debian/copyright:12-15`, `tlania-framework/NOTICE:17-19` | Decisión del titular; alinear ambos repositorios (contradicción de clase M) |
| MED-11 | media | El tema `tania` incluye 65 iconos derivados de FA sin `ATTRIBUTION.md`; la documentación dice 65 iconos pero se incluyen 12 | `themes/tania/images/tania/icons/`, `tlania-distro/docs/images/icons/ATTRIBUTION.md` | Añadir el archivo de atribución; corregir el texto del recuento; indicar la versión de FA Free |
| MED-12 | media | Unas 2,500 imágenes ráster heredadas, 262 banderas, fondos de teléfono y arte de geoip solo tienen evidencia de licencia general (NOASSERTION por archivo) | filas del CSV marcadas MED-12 | Verificación de procedencia por muestreo (origen Issabel) o aceptar la licencia general como heredada, documentada en PROVENANCE |
| MED-13 | baja | La licencia de Entypo se declara a partir del origen; los archivos incluidos no llevan ninguna | `tlania-framework/THIRD_PARTY.md:53-54` | Verificar la licencia del origen para la versión incluida e incorporar el texto |
| MED-14 | baja | WAV de fixtures de prueba de origen desconocido | `tlania-framework/tests/fixtures/export/root/**.wav` | Confirmar que los generan las pruebas y que se excluyen de los paquetes |

## Recomendaciones (no se hizo ningún cambio)

1. Decidir el modelo de licencia del arte y la voz propiedad de Tlania (CC-BY-SA-4.0, CC-BY-4.0, o todos los derechos reservados con política de marca) y documentarlo en `docs/legal/PROVENANCE.md`; no usar GPL por defecto.
2. Añadir entradas `<archivo>.license` o de `REUSE.toml` solo cuando exista la evidencia anterior; `HEADER-STANDARD` ya prohíbe editar los bytes de los medios.
3. Para `tlania-sounds-es-mx`, guardar en el repositorio una captura de los términos de ElevenLabs y la declaración del origen de la voz, añadir créditos a los tarballs de audio en la próxima publicación y abrir los tarballs originales a quien solicite el código fuente.
4. Tratar MED-06 y MED-07 como candidatos a eliminación antes de publicar si no se encuentra evidencia; MED-01 y MED-03 condicionan cualquier afirmación de que los medios de la distribución están liberados.

## Comprobaciones ejecutadas

- Recuentos por extensión de `git ls-files` en cada uno de los 23 repositorios; recuentos por tema en `tlania-framework`; comparación SHA-256 del logotipo del README y de la greca en todos los repositorios; `sha256sum` de los tarballs GSM locales de APBX contra `sources/tlania-sounds-es-mx.sha256`; CSV releído con Python (55 líneas, 10 columnas cada una).
- No verificado: identidad byte a byte de las pistas moh con el origen, pertenencia a Silk por suma de verificación, residuos de Neon en píxeles, términos de ElevenLabs, y todos los recuentos marcados como aproximados.
