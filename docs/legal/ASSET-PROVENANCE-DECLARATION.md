# Declaración de procedencia de los activos (a completar por el titular)

Estado: PLANTILLA preparada el 2026-11-28. Todos los campos están en blanco a propósito: los hechos que siguen solo puede darlos el titular (Evert Daniel Romero Garrido). Nada de lo que contiene se inventó ni se infirió. Una vez completada y firmada, es evidencia para el asesor legal (`LEGAL-REVIEW-DOSSIER.md`) y la base para elegir la licencia de cada activo. No es asesoría legal, y una declaración completada no establece por sí sola que los activos estén liberados de reclamos.

Indicaciones: responda "desconozco" donde no sepa; un "desconozco" honesto es más útil que una suposición. Adjunte o señale la evidencia (archivos, recibos, capturas de pantalla) donde se solicite. No pegue credenciales, tokens ni datos privados de cuentas; indique la fecha y el lugar donde se guarda la evidencia.

Lo que ya se sabe por los repositorios (para que no tenga que repetirlo):

- El logotipo del README `docs/images/tlania-logo.webp` (SHA-256 `ae5d289f23d2e44ade63734de1ff6013ea76ee1ea92d1e365821e388b980a651`) y la banda de greca `docs/images/cenefa-greca-escalonada-01.webp` (SHA-256 `74a7097a48e393cc84b8adacfdbd3aa4c3de0bb71c56256c9b8e82f0d65a6925`, valor completo en `reports/license-audit/media-inventory.csv`) son idénticos en 23 repositorios (véase `MEDIA-LICENSE-COMPLIANCE.md`).
- Imágenes de la mascota, de la greca y del logotipo en los temas del framework: `tlania-framework/framework/html/themes/{tania,tania2,tania3}/images/tania/` (por ejemplo `tania-avatar.webp`, `tania-hero.webp`, `tania-greca-band.png`, `tania-mark.png`).
- Marcas vectoriales y rásteres: `tlania-release/src/branding/` (`tlania-mark.svg`, `tlania-wordmark.svg`, `tlania-wordmark-light.svg`, `tlania-spinner.svg`, `render.sh` y los PNG/ICO que genera), declarados GPL-3.0-or-later (`tlania-release/debian/copyright:12-15`, `tlania-release/src/branding-README.md:3-4`); los mismos SVG se copian en los temas del framework, donde `tlania-framework/NOTICE:17-19` dice "license of this repository".
- Los repositorios no registran autor, herramienta, fecha, archivo maestro ni declaración sobre el uso de IA para el arte de la mascota y de la greca (`tlania-framework/THIRD_PARTY.md:57-62`).

## Parte 1. Activos visuales

Copie este bloque una vez por familia de activos: (A) imágenes de la mascota Tania, (B) arte y divisores de greca, (C) logotipo, marca y wordmark de Tlania, (D) imágenes del README, (E) iconos de módulos compuestos por usted (los iconos derivados de Font Awesome tienen su propia atribución en `ATTRIBUTION.md`; indique solo las partes originales), (F) otros.

Familia: [A / B / C / D / E / F]

| Pregunta | Respuesta (titular) | Indicaciones |
|---|---|---|
| Archivos cubiertos (rutas o patrones glob) | | Liste las rutas exactas; el inventario es `reports/license-audit/media-inventory.csv`. |
| Autor o autores (nombres, o "yo") | | Personas físicas que crearon la obra. Si participó un artista contratado o un colaborador, indique el nombre y el acuerdo (¿por escrito? ¿fecha?). |
| ¿El autor es el titular, un empleado, un freelancer, un colaborador de la comunidad? | | Si no es el titular, indique si los derechos se cedieron o se licenciaron al proyecto, por escrito, y dónde está ese documento. |
| Fecha de creación (primera versión) y revisiones posteriores | | Basta con el año y el mes; los commits de git `ce79b22` y `9df0ecd` solo muestran quién confirmó los archivos. |
| Herramientas usadas (software, plugins, tipografías, bibliotecas de stock) | | Nombre y versión, si se conocen. |
| ¿Se usó IA generativa en alguna etapa (concepto, generación de imágenes, escalado, relleno, vectorización, referencia de texto a imagen)? | [sí / no / en parte / desconozco] | Si es así: qué herramienta y versión, el plan de la cuenta, la fecha, la versión de los términos de servicio a esa fecha, los prompts, y si usted aportó imágenes de referencia propias. |
| Si se usó IA: ¿qué dicen los términos de la herramienta sobre la titularidad y el uso comercial de lo generado? | | Cite la cláusula e indique la fecha en que la leyó, o "no verificado". El asesor legal indicará qué derechos existen sobre un resultado asistido por IA; no consigne aquí una conclusión jurídica. |
| Archivos fuente (maestros PSD/AI/SVG/Blender/otros) y dónde están | | Ruta o lugar de almacenamiento. Si no hay maestros, indíquelo. |
| Elementos de terceros dentro de la obra (imágenes de stock, texturas, tipografías, iconos, fotos de referencia, otros personajes) | | Para cada uno: nombre, fuente, licencia y comprobante. Las siluetas de Font Awesome Free son CC-BY-4.0 y están registradas en `ATTRIBUTION.md`; indique si existe algún otro elemento. |
| ¿La obra representa o se parece a un personaje, persona o marca existente? | | Si se imita el rostro o la voz de una persona real, indíquelo. |
| ¿Alguna parte se heredó del arte de Issabel, Elastix o FreePBX? | | Si es así, el origen debe conservarse tal cual; indique qué archivos. |
| Evidencia disponible (enlaces, recibos, registros de chat, archivos) | | Liste con fechas; no adjunte secretos. |

Licencia que el titular elige conceder para esta familia (marque una; el asesor legal y la política de marca pueden cambiar el efecto):

- [ ] GPL-3.0-or-later, como el código. Consecuencia: cualquiera puede copiar, modificar y redistribuir el arte bajo la GPL; la política de marca (`TRADEMARK-POLICY-DRAFT.md`) pasa a ser el único control sobre el uso del nombre y de la mascota; la concesión GPL no puede limitarse a uso no comercial ni a uso sin modificaciones.
- [ ] CC-BY-SA-4.0. Consecuencia: atribución y compartir igual para el arte derivado; la licencia no está diseñada para software; no se asume su compatibilidad con la GPL.
- [ ] CC-BY-4.0. Consecuencia: solo atribución; los derivados pueden relicenciarse.
- [ ] Todos los derechos reservados, con permiso bajo solicitud (véase `TRADEMARK-POLICY-DRAFT.md`, sección 5). Consecuencia: el arte tendría que retirarse de los paquetes GPL y de la ISO, o marcarse por separado en ellos, si no se otorga un permiso por escrito; hoy los repositorios dicen "original work under the license of the repository", lo cual cambiaría.
- [ ] Otra (descríbala): ____________________
- [ ] Sin decidir; que el asesor legal oriente.

Declaración de autoría (el titular firma si es cierta; no firme algo que no pueda sustentar): "Declaro que los hechos anteriores son ciertos a mi leal saber y entender. Nombre: ______ Fecha: ______ Firma: ______"

Nota para el titular: los activos de `tlania-release/src/branding/` y de los temas del framework deberían terminar con una sola licencia, no con dos; la elección que se haga aquí decide cuál.

## Parte 2. Conjunto de voces en español `tlania-sounds-es-mx`

Lo que los repositorios ya dicen (como referencia, no como prueba): `tlania-sounds-es-mx/debian/copyright:11-22` (CC-BY-SA-3.0, modelo de ElevenLabs `eleven_v4`, "paid plan whose terms grant commercial use and redistribution", "confirmed by the project owner, 2026-11-23"); `tlania-sounds-es-mx/README.md:71-75,94-95` ("a partir de una voz propia del proyecto"); `tlania-sounds-es-mx/debian/control:23,39` dice "recorded with the voice of Tania" mientras que otros archivos dicen "generated"; el generador es `~/github/APBX/scripts/generar_voces.py`; la publicación `v1.0.0` es privada (`sources/get-orig.sh:20`).

### 2.1 Cuenta y plan

| Pregunta | Respuesta (titular) | Indicaciones |
|---|---|---|
| Nombre del titular de la cuenta de ElevenLabs (persona o empresa) | | La cuenta que generó el audio. |
| Nombre y nivel del plan al momento de la generación | | Por ejemplo, el plan que aparece en la factura; los planes "free" normalmente difieren en los términos de uso comercial, así que indíquelo con exactitud. |
| Fecha de inicio y de término de la suscripción (si terminó) | | De la factura o de la página de la cuenta. |
| Fechas en que se generó el audio | | Rango; los inventarios son `~/github/APBX/voces-es/inventario-core-24.csv` y `inventario-extra-24.csv`. |
| ¿El plan estaba activo en cada fecha de generación? | [sí / no / desconozco] | Un hueco importa si los términos difieren según el plan. |
| Evidencia guardada (factura, captura de la página del plan, correo) y su ubicación | | Guarde una copia en un lugar privado e indíquelo aquí. |

### 2.2 Términos vigentes

| Pregunta | Respuesta (titular) | Indicaciones |
|---|---|---|
| Versión o fecha de los Términos de Servicio vigentes al generar | | Guarde una copia con fecha (PDF o archivo web). Los repositorios no contienen ninguna. |
| Versión o fecha de cualquier término comercial o de contenido por separado, o de la política de uso de voces | | |
| ¿Esos términos permiten el uso comercial del audio generado? Cite la cláusula | | |
| ¿Permiten la redistribución y la sublicencia del audio a terceros? Cite la cláusula | | |
| ¿Permiten licenciar lo generado bajo CC-BY-SA-3.0, incluido compartir igual y el derecho de los destinatarios a redistribuir y crear derivados? | [sí / no / poco claro] | CC-BY-SA permite que cada destinatario copie, adapte y redistribuya, incluso con fines comerciales. Indique qué permiten los términos; el asesor legal decide qué significa eso. |
| ¿La atribución al servicio es obligatoria, restringida o está prohibida? | | |
| ¿Los términos limitan el uso de lo generado para entrenar otros modelos, o exigen divulgar que el audio fue generado por IA? | | |
| ¿Quién es la parte a la que los términos hacen responsable del contenido? | | |

### 2.3 Origen de la voz y consentimiento

| Pregunta | Respuesta (titular) | Indicaciones |
|---|---|---|
| Origen de la voz | [voz de catálogo o biblioteca, voz diseñada, clon de voz instantáneo, clon de voz profesional, otro] | El identificador de voz que usa el generador está registrado en `~/github/APBX/scripts/generar_voces.py`; aquí se pregunta el origen de ese identificador en la cuenta de ElevenLabs. |
| Si es una voz de biblioteca: nombre de la voz y licencia de la entrada de la biblioteca de voces | | Las voces de biblioteca pueden tener sus propios términos. |
| Si es un clon: ¿de quién es la voz clonada? | | Indique el nombre de la persona. |
| Si es un clon: consentimiento por escrito de esa persona (fecha y alcance: uso comercial, redistribución, publicación con licencia abierta, voz de IA) y dónde se guarda | | Sin consentimiento por escrito, indique "ninguno". |
| Si es un clon: ¿la persona aceptó que lo generado se licencie al público bajo CC-BY-SA-3.0? | | |
| Si es un clon profesional: registro de verificación del servicio (captcha de voz, grabación de consentimiento) | | |
| ¿La voz pretende representar al personaje ficticio Tania, y se puede identificar a alguna persona real a partir de ella? | | |
| Política de semejanza de la voz: ¿pueden otros usar la voz de Tania en audio nuevo? | | Vincúlelo con `TRADEMARK-POLICY-DRAFT.md`, sección 5, punto 3. |

### 2.4 Fuentes de los textos

| Pregunta | Respuesta (titular) | Indicaciones |
|---|---|---|
| Textos en inglés de los prompts *core* y *extra* de Asterisk usados como base (versión) | | El repositorio fija `asterisk-core-sounds-en-gsm-1.6.1` en `tlania-asterisk/sources/tlania-asterisk.sha256`; confirme qué textos se adaptaron. Estos textos y grabaciones son CC-BY-SA-3.0 (Sangoma). |
| Texto de referencia en español usado para 527 filas *core* (columna `texto_es_referencia`) | | Nombre la fuente (por ejemplo, los prompts oficiales de Asterisk en español), su licencia y si puede adaptarla. Si es el conjunto de sonidos en español de upstream, registre sus créditos. |
| Quién tradujo o adaptó los demás textos (usted, un colaborador, una herramienta de traducción automática) | | Si se usó una herramienta automática o IA para traducir, nómbrela. |
| ¿Se usó alguna grabación de los prompts originales de Asterisk como audio (no solo como texto)? | [sí / no] | Los 21 tonos y silencios se copian sin cambios de los sonidos *core* en español de upstream (`debian/copyright:23-30`). |
| Lista de créditos de los grabadores o traductores originales que CC-BY-SA exige conservar | | Enlace a los archivos de créditos de upstream. |

### 2.5 Audio entregado y lista de hashes

Ocho activos de publicación están fijados en `tlania-sounds-es-mx/sources/tlania-sounds-es-mx.sha256` (*core* y *extra*, formatos gsm, ulaw, alaw, g722). El titular confirma a continuación que los hashes corresponden al audio que realmente se generó, y agrega los hashes de los maestros y de cualquier otro formato entregado (por ejemplo, existen tarballs `sln16` y `wav` en `~/github/APBX/dist/` que no están en la lista fijada).

| Activo | SHA-256 registrado en el repositorio | Confirmado por el titular (sí/no, fecha) | Hash y ubicación del maestro (mp3/wav) |
|---|---|---|---|
| apbx-core-sounds-es-gsm-current.tar.gz | e1e3a9fa3fb2abae0ee40ff4de13f2aa488494efa7c89e05841491e073f4cd3e | | |
| apbx-core-sounds-es-ulaw-current.tar.gz | 3c119761d51f84df704135aac1e09c7421b362648cc89a5d275a34b0372f47a8 | | |
| apbx-core-sounds-es-alaw-current.tar.gz | 5f72f23c6822d4b9ebfcaadf83f16eef4a3f219b1d2e57f1f8ca5674862ef117 | | |
| apbx-core-sounds-es-g722-current.tar.gz | cfa1be802442dec6bfcda44e82193de7f62f3a591b5aaa283467c6c04bb00aca | | |
| apbx-extra-sounds-es-gsm-current.tar.gz | ca6553f7959db26c2f549b3159f7bb0ed99f619016db88bb6ec3b6cf1bf69e31 | | |
| apbx-extra-sounds-es-ulaw-current.tar.gz | 196c4189f62a266a2f8484dc07506bd5966148142ed6c4609c70064aae50b10f | | |
| apbx-extra-sounds-es-alaw-current.tar.gz | f71d395f37c219fa21e229eecb9b6d0feb7cfa80c3efdc41beda25d7a3683166 | | |
| apbx-extra-sounds-es-g722-current.tar.gz | df51c0c1594ad2a5c956845a5c9dacd9df2ac69446f96441272b0443723d9f06 | | |
| Lista de hashes por archivo (598 prompts *core* + 1,344 *extra*, por formato) | no está en el repositorio | | Genérela con `sha256sum` sobre el audio extraído y guarde la lista con la evidencia. |

Una auditoría previa comparó los tarballs GSM locales de `~/github/APBX/dist/` con los hashes GSM fijados de *core* y *extra* y los encontró iguales (`MEDIA-LICENSE-COMPLIANCE.md`, sección 5.1); los otros seis hashes fijados no se compararon allí.

### 2.6 Decisión del titular sobre la licencia del audio

- [ ] Mantener CC-BY-SA-3.0 como está declarada (requiere que 2.2 y 2.3 la respalden).
- [ ] Otra licencia permitida por los términos del servicio: ____________________
- [ ] Retirar el conjunto de la ISO hasta que exista la evidencia.
- [ ] Sin decidir; que el asesor legal oriente.

Declaración (titular): "Las respuestas de la Parte 2 son ciertas a mi leal saber y entender y la evidencia enumerada existe. Nombre: ______ Fecha: ______ Firma: ______"

## Parte 3. Destino de las respuestas

Una vez completa la declaración y con los comentarios del asesor legal, el mantenedor responsable de los documentos legales registra el resultado en `docs/legal/PROVENANCE.md`, agrega entradas de `REUSE.toml` o archivos auxiliares `.license` para los activos (nunca editando los bytes de los archivos multimedia; véase `HEADER-STANDARD.md`), corrige el `debian/copyright` de los repositorios afectados y actualiza `LEGAL-RISKS.md`.
