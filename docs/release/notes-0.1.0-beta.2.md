<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Tlania 0.1.0 beta.2: notas de la versión

Fecha: `<<T20.7: fecha de publicación>>` · Versión: `<<T20.7: versión del producto>>` ·
Etiqueta: `<<T20.7: etiqueta>>` · Canal: `tlania-13-testing`

> **Tlania 0.1.0 beta.2 es una versión preliminar, no apta para producción.** Las funciones de la
> versión 0.1.0 ya están definidas, pero sigue en pruebas y corrección de errores. Úsela en
> laboratorio o en equipos de prueba. Tiene errores conocidos (ver [Límites conocidos](#límites-conocidos)).

Tlania es una distribución de central telefónica (PBX) de software libre basada en Issabel 5, con
Asterisk 24 LTS sobre Debian 13 "trixie" amd64. Estas notas cubren lo que cambió desde la última
versión publicada, la [0.1.0-alpha.3](notes-0.1.0-alpha.md) (las alpha.4 a alpha.7 y la beta.1
solo se compilaron como ISO de laboratorio y nunca se etiquetaron ni publicaron). Lo que no cambia
(nombres, migración desde Issabel, funciones de Issabel eliminadas, verificación de la ISO) sigue
descrito en las notas de la alpha.

Tlania se distribuye con paquetes de Debian 13; Tlania no es Debian ni está respaldada por el
proyecto Debian.

## Lo esencial

| Tema | Resumen |
|---|---|
| Mensajes de voz | Módulo nuevo de mensajes de texto a voz: genera el audio al guardar con el motor local Piper (voces de México) o, si el administrador lo activa, con ElevenLabs en la nube. Viene instalado de fábrica |
| Línea analógica | Una tarjeta DAHDI con puertos FXO (probada con una Digium TDM410) queda configurada de fábrica: llamadas salientes y entrantes reales por la línea, sin pasos manuales |
| Correcciones | Diez tandas de correcciones del recorrido completo de la interfaz web (buzón de voz, registros de llamadas, respaldo y restauración, permisos, SMTP remoto, reportes, clases de servicio, textos en español y vista en teléfonos móviles) y las de la validación de la beta.1 (ver [Correcciones de la validación de la beta.1](#correcciones-de-la-validación-de-la-beta1)) |
| Pruebas | Pasada final de regresión sobre una instalación nueva: 29 pruebas, 26 funcionan, 3 con nota, 0 fallas (ver [Cómo se probó](#cómo-se-probó)) |
| Tlania Meet | Ya no se incluye (EXT-001): abría sus salas en servidores públicos de terceros |
| Actualización | Desde una alfa con `sudo apt update && sudo apt full-upgrade` (sin probar en una máquina real); lea [Notas para actualizar](#notas-para-actualizar) |

## Versiones

La tabla siguiente se genera, no se escribe a mano, con `tools/release/version-table.py` sobre el
`packages.tsv` de la ISO publicada (ver [Marcadores pendientes](#marcadores-pendientes)).

<<T20.7: tabla de versiones>>

Cada paquete `tlania-*` lleva su propia numeración; la versión del producto es la del paquete
`tlania-release` (`0.1.0~beta2`). La etapa se escribe con tilde en los paquetes (`0.1.0~beta2` para
`0.1.0-beta.2`), así que `0.1.0~beta2` se instala como actualización de cualquier `0.1.0~alphaN` (o de la `0.1.0~beta1` interna) y la
versión estable `0.1.0` se instalará como actualización de la beta.

## Novedades

### Mensajes de voz con Piper y ElevenLabs

El módulo nuevo **Mensajes de texto a voz** (`tlaniapbx-module-ttsprompts`) reemplaza al módulo
heredado de texto a voz, que sintetizaba en cada llamada. Ahora el audio se genera **una vez, al
guardar** el mensaje, y queda registrado como una grabación del sistema: se usa como cualquier otra
grabación (ruta entrante, IVR, grupos, anuncios) y el plan de marcado solo la reproduce.

| Tema | Detalle |
|---|---|
| Motor local | Piper (`tlania-piper`), sin red. Voces de México (`tlania-piper-voices-es-mx`): `es_MX-claude-high` (predeterminada) y `es_MX-ald-medium`. No se incluyen voces de España |
| Motor en la nube | ElevenLabs, opcional: se usa solo si el administrador escribe su clave de API y solo al guardar un mensaje. La clave se guarda fuera del árbol web y nunca vuelve al formulario |
| Formato | `.wav` a 8 kHz y `.sln16` a 16 kHz con el mismo nombre; Asterisk elige el que menos conversión necesita |
| Caché | Si el texto, la voz y el modelo no cambian, el audio no se regenera |
| Errores | Piper ausente, voz faltante, texto vacío o fallo de la conversión se muestran en la página y no dejan una grabación a medias |
| Migración | Los mensajes del módulo antiguo se pueden importar y regenerar; el paso es reversible («Deshacer») y no borra los datos del módulo antiguo |
| ISO | La ISO instala de fábrica el módulo, Piper y las voces (la ISO crece unos 193 MiB). El módulo antiguo no viaja en la ISO. El metapaquete `tlania` no los instala: en un netinstall o una actualización se instalan aparte |

PR: tlaniaPBX [#111](https://github.com/tlaniapbx/tlaniaPBX/pull/111) y
[#112](https://github.com/tlaniapbx/tlaniaPBX/pull/112), tlania-distro
[#66](https://github.com/tlaniapbx/tlania-distro/pull/66). Lea los límites de las voces en
[Límites conocidos](#límites-conocidos).

### Línea analógica (DAHDI con puertos FXO) de fábrica

Una instalación nueva con una tarjeta DAHDI de puertos FXO queda lista para usar la línea sin pulsar
«Habilitar» ni editar archivos:

| Tema | Detalle |
|---|---|
| Contexto de las líneas | Los canales nacen en `from-analog`, así que el DID por canal funciona y la llamada entrante llega a su destino (DAHDI-03) |
| Cancelación de eco | `chan_dahdi.conf` de fábrica con `echocancel=yes` (128 taps); al arrancar se aplican los valores de `/etc/fxotune.conf` si existen, sin ejecutar la calibración; esto último sin probar con un archivo real (DAHDI-04) |
| Troncales | La primera troncal ya no queda atada a la ruta de fábrica `9_outside`; la troncal DAHDI nueva usa el grupo `g0` (DAHDI-05, DAHDI-07) |
| Servicio | `dahdi-service` usa la unidad real `tlania-dahdi.service` (DAHDI-02) |
| Interfaz | Textos en español en la configuración DAHDI; «Hardware digital» solo aparece si hay tramos digitales (DAHDI-06, DAHDI-08, DAHDI-09) |

Comprobado con una Digium Wildcard TDM410 (cuatro puertos FXO) en una máquina virtual del
laboratorio, instalada desde cero con la ISO, sin arreglos manuales: una llamada saliente real por
la línea llegó al teléfono de destino, y una llamada entrante real timbró en la extensión, se
contestó y mostró el número de quien llamaba.

PR: tlania-system [#51](https://github.com/tlaniapbx/tlania-system/pull/51) y
[#52](https://github.com/tlaniapbx/tlania-system/pull/52), tlania-release
[#22](https://github.com/tlaniapbx/tlania-release/pull/22), tlania-config_helpers
[#16](https://github.com/tlaniapbx/tlania-config_helpers/pull/16), tlaniaPBX
[#113](https://github.com/tlaniapbx/tlaniaPBX/pull/113) y
[#114](https://github.com/tlaniapbx/tlaniaPBX/pull/114).

### Correcciones por área

Salen del recorrido completo de la interfaz web sobre la alpha.6 y de las pasadas sobre cada ISO de
laboratorio de la alpha.7. Cada corrección se instaló y se comprobó en una máquina virtual antes de
fusionarse.

| Área | Qué cambia | PR |
|---|---|---|
| Buzón de voz y registro de llamadas | Los buzones nuevos se escriben en el contexto `default` (antes quedaban bajo secciones `[]` vacías); `cdr.conf` de fábrica ya no está vacío y registra las llamadas no contestadas y congestionadas | tlaniaPBX #103 |
| Respaldo y restauración | La restauración completa conserva los enlaces de `/etc/asterisk` y la contraseña de la base de datos (antes, tras reiniciar, no quedaban extensiones ni plan de marcado); conserva los permisos de los archivos y ya no escribe errores de `saslpasswd2` | tlania-system #49, #50 |
| Permisos y seguridad | Un usuario sin permiso ya no ve el administrador de la PBX; sin listados de directorios sin sesión; Configuraciones Avanzadas exige contraseñas de al menos 12 caracteres; `phpagi.conf` nace con la cuenta AMI correcta y en modo 0640 | tlaniaPBX #101, #102, #104, #105, #106; tlania-framework #60; tlania-security #42; tlania-firstboot #19 |
| Correo y SMTP remoto | Correcciones de las páginas de correo; en SMTP remoto: TLS implícito en el puerto 465; verificación con el almacén de autoridades del sistema; mensajes de error en español según la causa; el formulario conserva lo escrito sin repetir la contraseña; al deshabilitar se borran las credenciales; el directorio `/etc/postfix/sasl` conserva sus permisos | tlania-email_admin #23 a #28 |
| Reportes | Llamadas Perdidas sin códigos de función y con «OCUPADA» y «CONGESTIONADA»; Uso de Canales cuenta PJSIP; textos de selección en español en el Reporte CDR | tlania-reports #31 a #34 |
| Grabaciones | Tipo de grabación («Interna», «Conferencia»), confirmación de borrado con el número de grabaciones, textos de selección en español, exportación sin texto de la interfaz | tlania-pbx #36, #37, #38 |
| Módulos de la PBX | Validación de la lista de los grupos de timbrado; clases de servicio traducidas, con el botón Enviar funcionando y sin cambiar la base al guardar sin cambios; grupos de llamada y de captura al crear la extensión (`*8` funciona entre extensiones del mismo grupo) | tlaniaPBX #99, #100, #107 a #110 |
| Interfaz y tema | «Acerca de» muestra la versión del producto y el logotipo; pie «basado en Issabel» sin enlace; menú «Descargar», paginador, tablas anchas, calendario, Panel del Operador y vista a 390 px; filas seleccionadas legibles; al actualizar un paquete se vacía la caché de plantillas (antes una página podía salir vacía) | tlania-framework #58, #59, #61, #62, #63; tlania-theme #8 a #16 |
| Agenda, Mi extensión y Sistema | Calendario (eventos de día completo, diálogo con el tema) y libreta de direcciones; el calendario avisa en lugar de fallar en silencio si no puede programar un recordatorio por llamada; «Deshabilitado» en Mi extensión; DHCP, FTP, mes de las fechas en español y página de respaldos a 390 px | tlania-agenda #24, #25; tlania-my_extension #16; tlania-system #48 |

Antes del recorrido, las ISO de laboratorio alpha.4 a alpha.6 recogieron: metadatos de licencias, la
importación desde Issabel, el tema de Tlania, la zona de tonos `mx` de DAHDI, códigos de desvío de
llamadas, troncales PJSIP deshabilitadas, listas de colas y paginación del CDR (`tlania-release`,
`debian/changelog`, entradas `0.1.0~alpha4` a `0.1.0~alpha6+1`). El metapaquete `tlania` instala
además `tlania-acme-client` (aviso de certificados por Telegram), de `tlania-acme`
(tlania-release #15).

### Correcciones de la validación de la beta.1

La beta.1 no se publicó: se validó como ISO de laboratorio y sus hallazgos se corrigieron en `main`
antes de esta versión (PR fusionados el 2026-12-11).

| Área | Qué cambia | PR |
|---|---|---|
| Campos confidenciales | Contraseñas, PIN y claves de clientes, inventario y OpenCNAM quedan ocultos hasta enfocar el campo; el tema conserva ocultos los campos confidenciales de la PBX | tlaniaPBX #124, #125; tlania-theme #17 |
| Troncales y SIP | Guardar los ajustes PJSIP ya no pierde los valores guardados; la troncal PJSIP conserva el usuario escrito al cambiar la autenticación | tlaniaPBX #115, #126 |
| Interfaz de la PBX | Encabezados de tabla y globos de ayuda legibles; la barra de acciones se reubica al terminar de cargar la página; «Aplicar cambios» en los resultados de la carga masiva; ayuda en español en rutas dinámicas | tlaniaPBX #120, #121, #122, #123 |
| Grabaciones y destinos | Borrar una grabación borra su propio archivo de sonido, con los botones de archivo traducidos; la ruta de destino personalizado duplicada se explica y conserva lo escrito; la casilla «Probar todos los esquemas de CID» funciona | tlaniaPBX #116, #117, #118 |
| Libreta telefónica y carga masiva | La búsqueda por nombre encuentra por cualquier palabra y por sus tres primeras letras, con letras acentuadas; la plantilla de extensiones de ejemplo se importa como PJSIP | tlaniaPBX #119, #129, #130 |
| DAHDI | Diálogo de Sangoma traducido y títulos de los diálogos de edición | tlaniaPBX #127 |
| Seguridad (cortafuegos y Fail2Ban) | Todos los campos de las reglas se escapan en las tablas; los puertos nuevos son `ANY` al elegir TCP o UDP; la lista de Fail2Ban muestra solo los grupos de jaulas configurados; los mensajes largos de auditoría de acceso se ajustan a la tarjeta | tlania-security #43 a #47 |
| Correo | Antispam permite guardar con el filtro apagado y sin texto de asunto; fecha de fin de las respuestas de vacaciones y ejes de estadísticas en el idioma de la interfaz; al deshabilitar el SMTP remoto se restauran los valores anteriores de Postfix (A7G-01) | tlania-email_admin #29 a #33 |
| Reportes | El Reporte CDR conserva visible la columna de duración y exporta todas las columnas | tlania-reports #35 |
| Agenda | El calendario habla los recordatorios por llamada con Piper (AG-1, A7G-03); sin audio huérfano al fallar el guardado o al depurar; la libreta conserva el formulario completo tras un error de validación (AG-2) | tlania-agenda #26, #27, #28 |
| Mi extensión y Panel del Operador | Los campos de números de desvío son más anchos; el Panel cuenta las extensiones en línea y fuera de línea al dibujarse y ya no falla con extensiones no numéricas durante una llamada | tlania-my_extension #17; tlania-control-panel #18, #19 |
| Interfaz base y primer arranque | La ventana «Cambiar clave de Tlania» usa las clases del tema; el aviso de contraseña débil ya no repite el punto | tlania-framework #65; tlania-firstboot #20 |
| Licencias | Extensión D4 a las páginas con solo aviso de derechos de GPLv3 y a tres archivos del marco; páginas daynight y vmblast marcadas como sin resolver | tlaniaPBX #128, #131, #133; tlania-distro #67, #68 |

## Cómo se probó

Todo en máquinas virtuales del laboratorio, con ISO de laboratorio compiladas desde `main`:

| Prueba | Resultado |
|---|---|
| Pasada final de regresión (A7G) sobre una instalación nueva de la ISO alpha.7 build g, con teléfonos de software (baresip) por extensión y la interfaz web a 1440, 1366 y 390 px | 29 pruebas: 26 funcionan, 3 con nota, 0 fallas, 0 sin probar. Los 7 elementos nuevos desde la pasada anterior funcionan. Incluye llamadas internas, buzón, grupos, grabación, clases de servicio, SMTP remoto con un relay de prueba, permisos, caché de plantillas, respaldo, restauración y reinicio, y las 82 páginas sin errores antes y después del reinicio |
| Módulo de voz de fábrica, instalación sin red | Piper sintetiza con las dos voces sin conexión; con red, un mensaje guardado aparece en Grabaciones del sistema y se oye en una llamada |
| Módulo de voz con ElevenLabs (clave real, otra máquina) | La prueba de conexión lista las voces; una voz del catálogo guarda y se oye en una llamada; la clave nunca aparece en la página; migración desde el módulo antiguo y «Deshacer» dejan las tablas como estaban |
| Línea analógica con tarjeta TDM410 | Instalación nueva con la configuración DAHDI de fábrica; una llamada saliente real y tres entrantes reales por la línea (ver [Novedades](#línea-analógica-dahdi-con-puertos-fxo-de-fábrica)) |
| SMTP remoto contra un servidor real | Puerto 25 con STARTTLS y puerto 465 con TLS implícito entregan el correo, incluido un mensaje de buzón de voz con adjunto; deshabilitar no deja credenciales |
| Llamada a la red pública por una troncal IAX2 | Una llamada saliente contestada, registrada en el CDR |

La ISO de la beta se compila después de estas notas desde `main`, con los mismos componentes que la
alpha.7 build g más las correcciones fusionadas antes de etiquetar (las de la validación de la beta.1
incluidas). Su prueba de humo
(procedimiento `0.1.0-beta.2.md`, paso 10) se registra en
[Marcadores pendientes](#marcadores-pendientes).

Sin probar:

- Teléfonos SIP físicos: todas las pruebas usaron teléfonos de software.
- Puertos FXS (extensiones analógicas): la tarjeta del laboratorio solo tiene puertos FXO.
- El puerto 465 de SMTP remoto desde la red nueva del laboratorio (se probó desde la anterior).
- La actualización desde la alpha.4 en una máquina real.
- Audio en ambos sentidos por la línea analógica: en la llamada entrante solo se registró señal de la
  línea en los primeros 2 s.
- Voces clonadas de ElevenLabs (ver [Límites conocidos](#límites-conocidos)).

## Notas para actualizar

- **Línea analógica.** La configuración DAHDI nueva solo se aplica a instalaciones nuevas. En una
  central ya instalada, los canales siguen en el contexto `from-pstn` después de actualizar y
  reiniciar, porque `dahdi-channels.conf` no se regenera si ya hay tramos configurados (DAHDI-11), y la
  primera troncal sigue atada a la ruta `9_outside` si la base ya tenía esa fila (DAHDI-05). Revise
  la configuración DAHDI en la interfaz web y la ruta `9_outside` antes de conectar una línea.
- **SMTP remoto.** Si en una versión anterior habilitó y luego deshabilitó el SMTP remoto, `main.cf`
  de Postfix puede conservar `smtp_tls_CAfile` vacío y varios parámetros SASL/TLS explícitos. Revise
  `postconf -n` y devuelva `smtp_tls_CAfile = /etc/ssl/certs/ca-certificates.crt` si quedó vacío.
- **Tlania Meet.** Los sistemas que lo tenían reciben `tlania-extras` de transición, que quita su
  menú y sus archivos.
- **Módulo de voz.** El metapaquete `tlania` no depende del módulo nuevo: una central actualizada no
  lo recibe sola. Instálelo con `sudo apt install tlaniapbx-module-ttsprompts tlania-piper
  tlania-piper-voices-es-mx`.

## Límites conocidos

| ID | Gravedad | Descripción |
|---|---|---|
| A7G-02 | cosmética | Restaurar un respaldo deja una línea de error de cyrus-imapd en el diario: el motor de respaldos lo detiene a propósito. Sin efecto |
| A7G-05 | baja | Aviso de udev en cada arranque por la regla `60-dahdi.rules` del paquete DAHDI (`event_timeout`). Sin efecto visible |
| A7G-06 | cosmética | El buscador «Buscar en TLANIA» muestra «Grabaciones» dos veces |
| A7D-01 | baja | Primer arranque: tres líneas `saslpasswd2 … DB_NOTFOUND` en el diario, que escribe la biblioteca Cyrus SASL. Sin efecto |
| A7D-04 | — | El pie del administrador de la PBX dice «Código fuente (tlaniaPBX <versión>)»: es el aviso de código fuente de la AGPL y se conserva a propósito |
| DAHDI-01 | media | Avisos de interrupciones de la tarjeta en el arranque («Unable to service card…», «Host failed to service card interrupt…»); probablemente del paso directo PCI de la máquina virtual. Sin probar en un equipo físico |
| DAHDI-10 | baja | Avisos `Unknown signalling -1 ignored` de `chan_dahdi` en cada recarga |
| DAHDI-11 | media | Al actualizar, los canales DAHDI no pasan a `from-analog` (ver [Notas para actualizar](#notas-para-actualizar)) |
| T4-05 | baja | El texto de un mensaje de buzón de voz (`msgNNNN.txt`) se crea en modo 0666: lo fija Asterisk |
| Voces de Piper | — | Las dos voces es_MX no tienen una procedencia limpia documentada: `es_MX-ald-medium` no documenta el permiso del hablante y `es_MX-claude-high` no documenta sus datos de entrenamiento. Cada voz viaja con su tarjeta del modelo (MODEL_CARD) |
| ElevenLabs | — | Servicio de terceros: el texto de cada mensaje se envía a ElevenLabs al guardar. El uso comercial y las voces clonadas exigen un plan de pago: con la cuenta usada en las pruebas, el proveedor rechazó la voz clonada con su propio mensaje |
| Licencias | — | UL-058: parte de los archivos de los repositorios de componentes solo están cubiertos por el marcador `LicenseRef-Tlania-Unresolved` de `REUSE.toml` (riesgo R-009 de `docs/legal/LEGAL-RISKS.md`) |

## Créditos

Tlania está basada en Issabel 5 (y antes en Elastix y FreePBX 2.x). Tlania es desarrollada por
Evert Daniel Romero Garrido. Piper es software libre de la Open Home Foundation
(`OHF-Voice/piper1-gpl`, GPL-3.0-or-later). Licencias, marcas y oferta de código fuente:
[`LEGAL.md`](../../LEGAL.md).

## Fuentes

| Dato | Fuente |
|---|---|
| Módulo de voz: diseño, formatos, caché, errores, migración, motor en la nube, voces, licencias de las voces y de ElevenLabs, pruebas | registro de desarrollo del módulo de voz; tlaniaPBX #111, #112; tlania-distro #66 (`iso/packages/voice.list`) |
| Línea analógica: fallas DAHDI-01 a DAHDI-11, correcciones, instalación nueva con la TDM410, llamadas saliente y entrantes | registro de la prueba de la línea FXO; tlania-system #51, #52; tlania-release #22; tlania-config_helpers #16; tlaniaPBX #113, #114 |
| Correcciones por área y su comprobación en máquinas virtuales | registro del recorrido completo de la alpha.6 (tandas 1 a 10) y los PR citados en cada fila |
| Pasada final de regresión A7G y sus hallazgos | resultado y registro de fallas de la pasada A7G (ISO alpha.7 build g) |
| Cambios de las alpha.4 a alpha.6, `tlania-acme-client`, Tlania Meet (EXT-001) | `tlania-release/debian/changelog` (`0.1.0~alpha4` a `0.1.0~alpha7+2`); correcciones de la validación de la beta.1: los PR citados en la sección «Correcciones de la validación de la beta.1» |
| Esquema de versiones y orden de las actualizaciones | `docs/release/0.1.0-beta.2.md` («Datos de la versión»); `dpkg --compare-versions 0.1.0~beta1 lt 0.1.0~beta2` |
| UL-058 | `reports/license-audit/unresolved-licenses.csv`; `docs/legal/LEGAL-RISKS.md` (R-009) |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| «tabla de versiones», «versión del producto» y «etiqueta» | Al publicar, sin escribirlos a mano: `python3 tools/release/version-table.py packages.tsv --iso <ISO publicada> --run <directorio de la ejecución> --fill docs/release/notes-0.1.0-beta.2.md` |
| «fecha de publicación» | A mano, al publicar |
| Resultado de la prueba de humo de la ISO de la beta, URL de la ejecución de `release.yml` y suma SHA-256 de la ISO | Procedimiento `0.1.0-beta.2.md`, paso 12 |
