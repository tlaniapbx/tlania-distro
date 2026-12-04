<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Matriz de pruebas de la guía (Tlania 0.1.0-alpha.4)

Cada fila es una opción de Tlania probada en la central de laboratorio (máquina virtual con tarjeta
analógica TDM410P y una línea FXO). La guía solo enseña lo que aquí dice **funciona**; lo que dice
**falla** aparece en la guía como aviso **Importante.** y en el
[registro de fallos](../manual/15-limites-conocidos.md).

Resultados: **funciona**, **falla**, **no disponible** (Tlania no lo trae), **pendiente** (aún no
probado). La evidencia es una imagen de la guía, un registro de llamadas (CDR), una grabación o la
salida de la consola.

## 1. Pruebas de funcionamiento

| # | Prueba | Tarea | Resultado | Fecha | Evidencia |
|---|---|---|---|---|---|
| 1 | Instalación desde la ISO, modo texto, con red | T3 | funciona | 2026-12-03 | `01-instalacion/` (22 pasos); 2074 s |
| 2 | Primer arranque: contraseñas, idioma y dirección web | T3 | funciona | 2026-12-03 | `02-primer-arranque/` (9 pasos); 574 s hasta el acceso web |
| 3 | Aviso de certificado y entrada a la interfaz web | T4 | funciona | 2026-12-03 | `img/web/00-aviso-certificado.png`, `01-inicio-sesion.png` |
| 4 | Cambiar la clave de admin desde el menú del usuario | T4 | falla | 2026-12-03 | El botón «Actualizar» queda escondido; con clave incorrecta avisa bien (`03-interfaz-web/04-salir.md`). Falla F-002, reparada en la rama `fix/ui-change-password-dialog` de `tlania-framework` |
| 5 | Cerrar sesión y volver con «Atrás» | T4 | funciona | 2026-12-03 | Pide otra vez el inicio de sesión |
| 6 | Extensión PJSIP registrada en un teléfono de software | T6, T8 | funciona | 2026-12-04 | 103 y 104 registradas con baresip (`pjsip show contacts`: Avail); 101 registrada con Linphone 5.0.2 y llamada a la 103 contestada (canal Up, colgado limpio); pasos en `img/pasos/ext-101-*` y `img/pasos/linphone-*` |
| 7 | Extensión WebRTC: hablar desde el navegador | T6, T8 | funciona | 2026-12-04 | La 102 (`transport-wss`, `media_encryption=dtls`) se registró desde Chrome por `wss://<central>:8089/ws` y llamó a `*43`: oferta `UDP/TLS/RTP/SAVPF`, ICE y DTLS conectados, SRTP AES128, PCMU, 349 paquetes de vuelta con pico 0,71 (el tono del micrófono simulado devuelto por el eco). Cliente SIP mínimo de prueba, porque Tlania no trae página de teléfono web |
| 8 | Llamada interna entre dos extensiones | T8, T10 | funciona | 2026-12-03 | CDR 103 → 104 ANSWERED 14 s; la 104 recibió 13,9 s de audio |
| 9 | Troncal DAHDi de la línea analógica (puerto FXO) | T9 | funciona | 2026-12-03 | Troncal `g0`: salta los puertos 1, 2 y 4 (sin línea, Red Alarm) y usa el 3; `img/pasos/troncal-*` |
| 10 | Llamada saliente por la línea analógica (solo al número de prueba) | T10 | funciona | 2026-12-03 | CDR 103 → número de prueba por `DAHDI/3-1`, 21 s; la línea no avisa la contestación (marca ANSWERED al marcar). El usuario confirmó que su teléfono sonó (2026-12-04) |
| 11 | Llamada entrante por la línea analógica (sesión con una persona) | T10 | pendiente |  |  |
| 12 | IVR «Menú principal» (llamada interna al menú) | T10 | funciona | 2026-12-03 | Llamada metida a `ivr-1` desde la 104: al marcar 1 sonó y contestó la 103; `img/pasos/ivr-*`, `ruta-ent-*`. La ruta entrante con una llamada real de la línea es la fila 11, todavía pendiente |
| 13 | Condición horaria «Horario de oficina» | T10 | funciona | 2026-12-03 | A las 23:45 (fuera de horario) la llamada fue al «Aviso cerrado» (14 s) y después al buzón 300; `img/pasos/horario-*`, `condicion-*`, `anuncio-*`. La rama en horario (al IVR) no se vio a través de la condición; el IVR se probó solo (fila 12) |
| 14 | Grupo de timbrado «Sonar todos» | T10 | funciona | 2026-12-03 | 103 → 600: sonó y contestó la 104; `img/pasos/grupo-*` |
| 15 | Cola «Soporte» con música de espera | T10 | funciona | 2026-12-03 | 103 → 400: la cola llamó al agente 104 y contestó; `img/pasos/cola-*`. La música de espera no se escuchó porque el agente estaba libre |
| 16 | Correo de voz: dejar y escuchar un mensaje | T10 | funciona | 2026-12-04 | Dejar: `300/INBOX/msg0000.wav` tras el aviso de cerrado. Escuchar: desde la 103, `*98`, buzón 300 y su clave: anunció «un mensaje nuevo» y lo reprodujo |
| 17 | Correo de voz enviado por correo electrónico | T10 | funciona | 2026-12-04 | Buzón 300 → `recepcion@oficina.example`: postfix lo entregó a Cyrus con el audio adjunto y se vio en el Webmail. El texto salía en inglés con `AMPWEBADDRESS` (PBA-012, reparada) |
| 18 | Sala de conferencia 800 | T10 | funciona | 2026-12-03 | 103 → 800: pidió el PIN, aceptó 4321 y entró a la sala (`confbridge list`: 800, 1 usuario); `img/pasos/conferencia-*`. El aviso de entrada de la sala salía en inglés: falla PBA-008, reparada en la rama `fix/pbx-spanish-defaults` de `tlaniaPBX` y verificada |
| 19 | Grabación de llamadas y su escucha | T10 | funciona | 2026-12-04 | `*1` en una llamada 103 → 104: pitido y archivo `exten-104-103-….wav`, que se escucha y descarga en *PBX › Grabaciones*. Requisitos: *Grabación a Demanda* en *Habilitar* en la extensión y la reparación de PBA-010 (en la alpha.4 `*1` no graba). Falta probar la grabación «Siempre» |
| 20 | Reporte de llamadas (CDR) | T10 | funciona | 2026-12-04 | Llamadas internas, al buzón y por la línea analógica aparecen con duración y estado. La gráfica salía en fondo blanco (REP-009, reparada en la rama `fix/ui-cdr-chart-dark`, todavía no incluida en la ISO) |
| 21 | Códigos de función: desvío, no molestar, captura, estacionamiento | T10 | funciona | 2026-12-04 | No molestar `*78`/`*79` y desvío `*72300`/`*73` en la 104. Captura dirigida: la 103 llamó a la 105 y la 104 contestó con `**105` (CDR: contestada por `PJSIP/104`). Estacionamiento: la 104 marcó `##70` (posición 71) y la 105 la recogió marcando `71`. Con un tercer teléfono baresip (105) |
| 22 | Transferencia de llamadas | T10 | funciona | 2026-12-04 | Transferencia ciega: en una llamada 103 → 104, la 104 marcó `##300` y la 103 pasó al buzón 300 (`Started DTMF blind transfer`) |
| 23 | Lista de bloqueo | T10 | funciona | 2026-12-04 | Se agregó `5551234` desde la página. Una llamada entrante simulada con ese número oyó `ss-noservice` y colgó; una del `5559999` llegó al aviso de fuera de horario. Contexto de prueba temporal, ya quitado |
| 24 | Conjunto de PIN para llamadas salientes | T10 | funciona | 2026-12-04 | Ruta de prueba hacia extensiones internas (troncal `Local/$OUTNUM$@from-internal`): PIN equivocado y solo `#` rechazados; PIN correcto pasa y queda como código de cuenta en el CDR |
| 25 | Sígueme (follow me) | T10 | funciona | 2026-12-04 | Lista de la 104: `104` y `105`, `ringallv2`, 20 s. La 103 llamó a la 104: sonaron la 104 y la 105 y contestó la 105. El número externo con `#` no se probó |
| 26 | Eco de la línea analógica y ajuste (`fxotune`) | T9 | funciona | 2026-12-04 | `fxotune -i 4` con Asterisk detenido: los 4 puertos FXO de la TDM410P quedaron en `0,0,0,0,0,0,0,0,0` (los valores de fábrica eran los mejores); `oslec` activo; DAHDI lo aplica al arrancar (`span_config.d/20-fxotune`) |
| 27 | Panel del operador | T7 | funciona | 2026-12-04 | Llamada 103 → 105 contestada: el panel mostró las dos ocupadas con tiempo y número; también colas, conferencia, estacionamiento y troncales. Textos en inglés (PBX-001, reparada en `fix/ui-control-panel-spanish`) |
| 28 | Agenda y calendario | T7 | funciona | 2026-12-04 | Contacto externo «Papelería del Centro» y evento «Reunión de ventas» creados y visibles. Calendario en inglés (AGE-001, reparada en `fix/agenda-calendar-spanish`; verificada en la central); recordatorio por llamada no probado |
| 29 | Servidor de correo: cuentas y correo web | T7 | funciona | 2026-12-04 | Dominio `oficina.example`, cuentas `recepcion@` y `prueba@` creadas y editadas; entrega local por postfix a Cyrus; lectura en el Webmail con adjunto. SMTP remoto y listas no probados (listas no disponibles, COR-001) |
| 30 | Respaldo y restauración | T11 | funciona | 2026-12-04 | Respaldo con todos los componentes (`tlaniabackup-…-b2.tar`, 39 MB); se borró la ruta `Prueba_PIN` y la restauración con todos los componentes la devolvió (`backupengine --restore-status`: STATE ok); Asterisk, Apache y MariaDB activos después. Avisos inofensivos: `asteriskrealtime.sql not found` y «kept existing file» de los archivos web |
| 31 | Cortafuegos, Fail2ban y Port Knocking | T11 | funciona | 2026-12-04 | Cortafuegos: desde otra máquina 443, 8089, 5060 y 22 abiertos; 3306 y 5038 (AMI escucha en 0.0.0.0) cerrados. Fail2ban: 5 registros SIP fallidos desde el host Proxmox → bloqueo de 12 h (SIP y web sin respuesta); desbloqueo desde la interfaz. Golpeo: interfaz ens18 protegida → web bloqueada para todos; toque válido desde la LAN → HTTPS abierto solo para esa IP; desprotegida y autorización revocada. Fallas SEG-009 (reparada en rama), SEG-010 y SEG-011 |
| 32 | Cambio de parámetros de red | T11 | funciona | 2026-12-04 | Se agregó el DNS secundario: llegó a NetworkManager y a `resolv.conf`; luego se quitó. Solo con las correcciones de SIS-011 (sin ellas no se puede guardar) y SIS-012 (`hostname -f` respondía `localhost`), rama `fix/system-network-fqdn`; Asterisk y Postfix siguieron activos con 4 teléfonos registrados; `img/pasos/red-*` |
| 33 | Reinicio y apagado desde la interfaz | T11 | funciona | 2026-12-04 | Reiniciar: el aviso sale y la central reinicia al minuto; volvió en ~1 min con Asterisk, Apache, Postfix, MariaDB y Fail2ban activos, la tarjeta TDM410P sin alarma y la web en 200. Apagar: la máquina virtual quedó detenida; al encenderla desde Proxmox, los 4 teléfonos se registraron de nuevo y el puerto 3 siguió con línea; `img/pasos/apagar-*` |
| 34 | Extensión analógica (puerto FXS) | T6 | no disponible |  | La tarjeta del laboratorio (TDM410P) tiene 4 puertos FXO y ninguno FXS |
| 35 | Nombre de ruta saliente con espacios | T9 | falla | 2026-12-03 | «El nombre de la ruta no es válido»: solo `[a-zA-Z0-9_-]` (`core/page.routing.php:841`); la guía usa `Celulares_y_nacionales` |
| 36 | Zona de tonos de la línea analógica | T9 | falla | 2026-12-03 | `system.conf` trae `loadzone = us`; en el laboratorio se cambió a `mx` y se aplicó con `dahdi_cfg`. Falla PBA-007: falta decidir el valor por omisión |
| 37 | Idioma de Texto a Voz en un anuncio nuevo | T6 | falla | 2026-12-03 | Proponía `en-US`. Falla PBA-009, reparada en la rama `fix/pbx-spanish-defaults` de `tlaniaPBX` y verificada |
| 38 | Categoría propia de música en espera con un audio subido | T6 | funciona | 2026-12-04 | Categoría `promociones` con `promocion-tono.wav` (440, 523 y 659 Hz); llamada a la 103 con esa música: el teléfono recibió los tres tonos en orden. Falla PBZ-008 (botón del archivo ilegible), corregida en rama; `img/pasos/moh-*` |
| 39 | Interruptor día/noche «Cierre manual» con `*280` | T6 | funciona | 2026-12-04 | `*280` desde la 105 cambió DAY → NIGHT y de regreso; registro de Asterisk: en DAY la llamada a `app-daynight` pasó por `timeconditions`, en NIGHT fue directo a `app-announcement-1`. Falla PBA-014 («encencido»), corregida en rama; `img/pasos/diaynoche-*` |
| 40 | Grupo de voceo «Bodega» (450) | T6 | funciona | 2026-12-04 | La 105 marcó 450; Asterisk unió la 103 a la sala de voceo (`ConfBridge`) y la 103 contestó sola y recibió el tono de la 105 durante los 14 s de la llamada; `img/pasos/voceo-*` |
| 41 | Llamada saliente por troncal SIP hacia la pasarela (solo al número de prueba) | T10 | funciona | 2026-12-04 | Segundo laboratorio (VM 110, sin tarjeta): troncal PJSIP `trunk2` (Registro «Recibir», Autenticación «Entrante») y ruta `Por_pasarela`; la Grandstream GXW4104 se registró por su cuenta 2. Asterisk marcó por `PJSIP/trunk2`, el número de prueba sonó a los 3 s y contestó a los 9 s; el usuario confirmó que su teléfono sonó. `08-llamadas-salientes/13-…`, `img/pasos/gxw-*`, `troncal-sip-*`, `ruta-sip-*` |
| 42 | Colgar desde el número externo en una llamada por la pasarela | T10 | falla | 2026-12-04 | El usuario colgó en el destino y la llamada siguió abierta en Tlania (`PJSIP/trunk2` activo hasta colgarlo a mano). La pasarela tiene los tonos de Norteamérica (ocupado 480+620 Hz); el de México es de 425 Hz, así que no reconoce el colgado. Es configuración de la pasarela, no de Tlania |

## 2. Páginas del menú

Recorrido automático del menú (`tools/manual-shots/shots.py crawl`, solo navegación) del 2026-12-03:
76 páginas, ninguna con errores PHP o JavaScript. «abre» significa que la página carga
sin errores; la prueba de sus opciones está en la sección 1 o en la página de la guía que la explica.

| Menú | Página | Resultado |
|---|---|---|
| Sistema | Dashboard (`sysdash`) | abre |
| Sistema | Apagar (`shutdown`) | abre |
| Sistema | Detector de Hardware (`hardware_detector`) | abre |
| Sistema | Canal Beta (`betachannel`) | abre |
| Sistema | Respaldar/Restaurar (`backup_restore`) | abre |
| Sistema | Almacenamiento (`storage`) | abre |
| Sistema | Dashboard (`dashboard`) | abre |
| Sistema | Administrador de Applets (`applet_admin`) | abre |
| Sistema | Red (`network`) | abre |
| Sistema | Parámetros de Red (`network_parameters`) | abre |
| Sistema | Servidor DHCP (`dhcp_server`) | abre |
| Sistema | Lista de Clientes DHCP (`dhcp_clientlist`) | abre |
| Sistema | Asignar Dirección IP a Host (`dhcp_by_mac`) | abre |
| Sistema | Ping & Tracepath (`ping`) | abre |
| Sistema | Usuarios (`usermgr`) | abre |
| Sistema | Usuarios (`userlist`) | abre |
| Sistema | Grupos (`grouplist`) | abre |
| Sistema | Permisos de Grupo (`group_permission`) | abre |
| Sistema | Preferencias (`preferences`) | abre |
| Sistema | Idioma (`language`) | abre |
| Sistema | Fecha/Hora (`time_config`) | abre |
| Sistema | Temas (`themes_system`) | abre |
| Sistema | Moneda (`currency`) | abre |
| Agenda | Calendario (`calendar`) | abre |
| Agenda | Libreta de Direcciones (`address_book`) | abre |
| Correo Electrónico | Dominios (`email_domains`) | abre |
| Correo Electrónico | Cuentas (`email_accounts`) | abre |
| Correo Electrónico | Relay (`email_relay`) | abre |
| Correo Electrónico | Webmail (`webmail`) | abre |
| Correo Electrónico | Antispam (`antispam`) | abre |
| Correo Electrónico | SMTP Remoto (`remote_smtp`) | abre |
| Correo Electrónico | Listas de Correo (`email_list`) | abre |
| Correo Electrónico | Estadísticas (`email_stats`) | abre |
| Correo Electrónico | Vacaciones (`vacations`) | abre |
| PBX | Configuración PBX (`pbxadmin`) | abre |
| PBX | Panel del Operador (`control_panel`) | abre |
| PBX | Correo de Voz (`voicemail`) | abre |
| PBX | Grabaciones (`monitoring`) | abre |
| PBX | Conferencia (`conference`) | abre |
| PBX | Configurador de Endpoint (`endpoint_configurator`) | abre |
| PBX | Configuración por Lotes (`endpoints`) | abre |
| PBX | Lote de Extensiones (`extensions_batch`) | abre |
| PBX | Configuraciones QR (`qr_batch`) | abre |
| PBX | Herramientas (`tools`) | abre |
| PBX | Asterisk-Cli (`asterisk_cli`) | abre |
| PBX | Editor Archivos Asterisk (`file_editor`) | abre |
| PBX | Festival (`festival`) | abre |
| PBX | Grabaciones (`recordings`) | abre |
| Reportes | Reporte CDR (`cdrreport`) | abre |
| Reportes | Uso de Canales (`channelusage`) | abre |
| Reportes | Logs de Asterisk (`asterisk_log`) | abre |
| Reportes | Reporte Gráfico (`graphic_report`) | abre |
| Reportes | Resumen (`summary_by_extension`) | abre |
| Reportes | Llamadas Perdidas (`missed_calls`) | abre |
| Reportes | Facturación (`billing`) | abre |
| Reportes | Tarifas (`billing_rates`) | abre |
| Reportes | Reporte de Facturación (`billing_report`) | abre |
| Reportes | Distribución de Destinos (`dest_distribution`) | abre |
| Reportes | Configuración de Facturación (`billing_setup`) | abre |
| Extras | Tlania Meet (`meet`) | abre |
| Mi extensión | Ajustes (`myex_config`) | abre |
| Seguridad | Cortafuegos (`sec_firewall`) | abre |
| Seguridad | Auditoría (`sec_accessaudit`) | abre |
| Seguridad | Claves Débiles (`sec_weak_keys`) | abre |
| Seguridad | Configuraciones Avanzadas (`sec_advanced_settings`) | abre |
| Seguridad | Certificado HTTPS (Let's Encrypt) (`sec_letsencrypt`) | abre |
| Seguridad | Reglas del Cortafuegos (`sec_rules`) | abre |
| Seguridad | Definir Puertos (`sec_ports`) | abre |
| Seguridad | Interfaces Golpeo de Puertos (`sec_portknock_if`) | abre |
| Seguridad | Usuarios Golpeo de Puertos (`sec_portknock_users`) | abre |
| Seguridad | Lista Blanca (`sec_whitelist`) | abre |
| Seguridad | GeoIP KEY (`sec_geoip_key`) | abre |
| Seguridad | Mapa GeoIP (`sec_geoip_map`) | abre |
| Seguridad | Fail2Ban (`fail2ban`) | abre |
| Seguridad | Administrador (`sec_fb_admin`) | abre |
| Seguridad | IPs Bloqueadas (`sec_fb_banned`) | abre |

## 3. Módulos de la configuración PBX

69 módulos de **PBX › Configuración PBX**, recorridos el 2026-12-03.

| Módulo | Resultado |
|---|---|
| Administración de Buzones de Voz (`voicemail`) | abre |
| Administración de módulos (`modules`) | abre |
| Administrar clases de servicio (`customcontextsadmin`) | abre |
| Anuncios (`announcement`) | abre |
| Aplicaciones varias (`miscapps`) | abre |
| Archivos de registro de Asterisk (`logfiles`) | abre |
| Balanceo de troncal (`trunkbalance`) | abre |
| BBDD de clientes (`customerdb`) | abre |
| Búsqueda DUNDi (`dundicheck`) | abre |
| CID Superfecta (`superfecta`) | abre |
| Clase de servicio (`customcontexts`) | abre |
| Colas (`queues`) | abre |
| Condiciones horarias (`timeconditions`) | abre |
| Conferencias (`conferences`) | abre |
| Config Hardware DAHDi (`dahdi`) | abre |
| Configuración  PHPAGI (`phpagiconf`) | abre |
| Configuración Asterisk Manager (`managersettings`) | abre |
| Configuración avanzada (`advancedsettings`) | abre |
| Configuración de archivos de registro (`logfiles_settings`) | abre |
| Configuración de extensiones (`extensionsettings`) | abre |
| Configuración de Fax (`fax`) | abre |
| Configuración IAX (`iaxsettings`) | abre |
| Configuración PJSIP (`pjsipsettings`) | abre |
| Configuración SIP (`sipsettings`) | abre |
| Conjunto de PIN (`pinsets`) | abre |
| Control de flujo de llamadas (`daynight`) | abre |
| Correo de Voz Masivo (`vmblast`) | abre |
| Códigos de función (`featurecodeadmin`) | abre |
| Destinos personalizados (`customdests`) | abre |
| Destinos varios (`miscdests`) | abre |
| Detección de contraseñas débiles (`weakpasswords`) | abre |
| Devolución de llamada (`callback`) | abre |
| DIDs de canales DAHDI (`dahdichandids`) | abre |
| Directorio (`directory`) | abre |
| DISA (`disa`) | abre |
| Escribir en Queue Log (`writequeuelog`) | abre |
| Establecer CallerID (`setcid`) | abre |
| Estado del sistema de TlaniaPBX (`index`) | abre |
| Extensiones (`extensions`) | abre |
| Extensiones personalizadas (`customextens`) | abre |
| Fuentes de CallerID (`cidlookup`) | abre |
| Funcionalidades dinámicas (`dynamicfeatures`) | abre |
| Grabaciones del sistema (`recordings`) | abre |
| Grabación de LLamadas (`callrecording`) | abre |
| Grupos de extensiones (`ringgroups`) | abre |
| Grupos horarios (`timegroups`) | abre |
| Idiomas (`languages`) | abre |
| Imprimir extensiones (`printextensions`) | abre |
| Información sobre Asterisk (`asteriskinfo`) | abre |
| Informe PHP (`phpinfo`) | abre |
| Intercom y Voceo (`paging`) | abre |
| Inventory (`inventorydb`) | abre |
| Inyección de dialplan (`dialplaninjection`) | abre |
| IVR (`ivr`) | abre |
| Jefe Secretaria (`bosssecretary`) | abre |
| Lista de bloqueo (`blacklist`) | abre |
| Líneas troncales (`trunks`) | abre |
| Mensajes de Ruta Congestionada (`outroutemsg`) | abre |
| Motores de texto al habla (`ttsadmin`) | abre |
| Música en espera (`music`) | abre |
| Parqueo (`parking`) | abre |
| Prioridades de Cola (`queueprio`) | abre |
| QueueMetrics (`queuemetrics`) | abre |
| Reinicio de Teléfonos (`restart`) | abre |
| Rutas Dinámicas (`dynroute`) | abre |
| Rutas entrantes (`did`) | abre |
| Rutas salientes (`routing`) | abre |
| Sígueme (`findmefollow`) | abre |
| Texto al habla (`tts`) | abre |
