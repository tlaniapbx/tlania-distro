<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Mapa de la interfaz web de Tlania

Recorrido del 2026-12-02 sobre la ISO con DAHDI: 8 menús, 76 páginas de menú y 69 páginas de módulos de la PBX. Las rutas son relativas al sitio. La descripción es inicial: cada área la confirma al probar su página y la corrige en su página del manual. La columna «A revisar» marca las páginas que el recorrido encontró sin encabezado o sin formularios ni tablas.

## Sistema

Página de la categoría: `index.php?menu=sysdash`

| Página | Ruta | Repositorio | Descripción | A revisar |
|---|---|---|---|---|
| Apagar | `index.php?menu=shutdown` | tlania-system | Apaga o reinicia el servidor de forma controlada desde la web. |  |
| Detector de Hardware | `index.php?menu=hardware_detector` | tlania-system | Detecta y lista las tarjetas de telefonía (DAHDI/TDM410) y otros dispositivos del servidor. |  |
| Canal Beta | `index.php?menu=betachannel` | tlania-system | Activa o desactiva el canal de actualizaciones beta de Tlania. |  |
| Respaldar/Restaurar | `index.php?menu=backup_restore` | tlania-system | Crea, descarga, programa y restaura respaldos de la configuración de la central. |  |
| Almacenamiento | `index.php?menu=storage` | tlania-storage | Estado y administración del almacenamiento: discos, particiones, espacio usado y ubicación de grabaciones. |  |

### Dashboard

| Página | Ruta | Repositorio | Descripción | A revisar |
|---|---|---|---|---|
| Dashboard | `index.php?menu=sysdash` | tlania-system | Panel principal del sistema: estado de la central, recursos del servidor, servicios y accesos rápidos. |  |
| Dashboard | `index.php?menu=dashboard` | tlania-system | Panel de resumen con applets configurables (CPU, memoria, discos, llamadas, últimos eventos). |  |
| Administrador de Applets | `index.php?menu=applet_admin` | tlania-system | Elige y ordena los applets que se muestran en el panel principal por usuario. |  |

### Red

| Página | Ruta | Repositorio | Descripción | A revisar |
|---|---|---|---|---|
| Red | `index.php?menu=network` | tlania-system | Acceso al grupo de páginas de red del servidor. |  |
| Parámetros de Red | `index.php?menu=network_parameters` | tlania-system | Configura nombre del equipo, DNS, puerta de enlace y las interfaces de red. |  |
| Servidor DHCP | `index.php?menu=dhcp_server` | tlania-system | Configura el servidor DHCP interno: rangos, puerta de enlace y opciones para teléfonos. |  |
| Lista de Clientes DHCP | `index.php?menu=dhcp_clientlist` | tlania-system | Lista los clientes que tienen una dirección asignada por el servidor DHCP. |  |
| Asignar Dirección IP a Host | `index.php?menu=dhcp_by_mac` | tlania-system | Reserva una dirección IP fija para un equipo según su dirección MAC. |  |
| Ping & Tracepath | `index.php?menu=ping` | tlania-system | Herramientas de diagnóstico de red: ping y tracepath hacia un destino. |  |

### Usuarios

| Página | Ruta | Repositorio | Descripción | A revisar |
|---|---|---|---|---|
| Usuarios | `index.php?menu=usermgr` | tlania-system | Acceso al grupo de páginas de usuarios de la interfaz web. |  |
| Usuarios | `index.php?menu=userlist` | tlania-email_admin, tlania-framework, tlania-pbx, tlania-system | Crea, edita y elimina los usuarios de la interfaz web y asigna su grupo. |  |
| Grupos | `index.php?menu=grouplist` | tlania-framework | Crea y administra los grupos de usuarios de la interfaz. |  |
| Permisos de Grupo | `index.php?menu=group_permission` | tlania-framework | Define a qué menús y páginas puede entrar cada grupo. |  |

### Preferencias

| Página | Ruta | Repositorio | Descripción | A revisar |
|---|---|---|---|---|
| Preferencias | `index.php?menu=preferences` | tlania-system | Acceso al grupo de preferencias del sistema. |  |
| Idioma | `index.php?menu=language` | tlania-framework | Cambia el idioma de la interfaz web. |  |
| Fecha/Hora | `index.php?menu=time_config` | tlania-system | Configura fecha, hora, zona horaria y servidor de hora (NTP). |  |
| Temas | `index.php?menu=themes_system` | tlania-framework | Elige el tema visual de la interfaz. |  |
| Moneda | `index.php?menu=currency` | tlania-system | Define el símbolo de moneda que usan los reportes de facturación. |  |

## Agenda

Página de la categoría: `index.php?menu=calendar`

| Página | Ruta | Repositorio | Descripción | A revisar |
|---|---|---|---|---|
| Calendario | `index.php?menu=calendar` | tlania-agenda | Calendario de eventos del usuario con avisos y recordatorios por llamada. |  |
| Libreta de Direcciones | `index.php?menu=address_book` | tlania-agenda | Libreta de direcciones interna y externa, con marcación rápida desde la web. |  |

## Correo Electrónico

Página de la categoría: `index.php?menu=email_domains`

| Página | Ruta | Repositorio | Descripción | A revisar |
|---|---|---|---|---|
| Dominios | `index.php?menu=email_domains` | tlania-email_admin | Alta y administración de los dominios de correo que atiende el servidor. |  |
| Cuentas | `index.php?menu=email_accounts` | tlania-email_admin | Crea y administra las cuentas de correo de cada dominio y su cuota. |  |
| Relay | `index.php?menu=email_relay` | tlania-email_admin | Configura a qué servidores se permite retransmitir correo. |  |
| Webmail | `index.php?menu=webmail` | tlania-email_admin | Acceso al correo web integrado para leer y enviar mensajes. |  |
| Antispam | `index.php?menu=antispam` | tlania-email_admin | Configura el filtro antispam del servidor de correo. |  |
| SMTP Remoto | `index.php?menu=remote_smtp` | tlania-email_admin | Configura un servidor SMTP remoto (relé externo) para enviar el correo saliente. |  |
| Listas de Correo | `index.php?menu=email_list` | tlania-email_admin | Crea y administra listas de distribución de correo. |  |
| Estadísticas | `index.php?menu=email_stats` | tlania-email_admin | Estadísticas de uso del servidor de correo: mensajes, tamaño y cuentas. |  |
| Vacaciones | `index.php?menu=vacations` | tlania-email_admin | Configura respuestas automáticas de vacaciones por cuenta. |  |

## PBX

Página de la categoría: `index.php?menu=pbxadmin`

| Página | Ruta | Repositorio | Descripción | A revisar |
|---|---|---|---|---|
| Configuración PBX | `index.php?menu=pbxadmin` | tlania-pbx | Configuración de la central telefónica: extensiones, troncales, rutas, IVR, colas y demás módulos (se abre en un marco interno). |  |
| Panel del Operador | `index.php?menu=control_panel` | tlania-control-panel, tlania-pbx | Panel del operador: estado en vivo de extensiones, troncales y llamadas, con acciones de transferencia y captura. |  |
| Correo de Voz | `index.php?menu=voicemail` | tlania-pbx | Escucha y administra los mensajes del correo de voz de las extensiones. |  |
| Grabaciones | `index.php?menu=monitoring` | tlania-pbx | Busca, escucha, descarga y elimina las grabaciones de llamadas. |  |
| Conferencia | `index.php?menu=conference` | tlania-pbx | Crea y supervisa salas de conferencia: participantes, silencio y expulsión. |  |
| Configurador de Endpoint | `index.php?menu=endpoint_configurator` | tlania-endpointconfig2, tlania-pbx | Descubre y provisiona teléfonos IP con plantillas por marca y modelo. |  |

### Configuración por Lotes

| Página | Ruta | Repositorio | Descripción | A revisar |
|---|---|---|---|---|
| Configuración por Lotes | `index.php?menu=endpoints` | tlania-pbx | Acceso al grupo de configuración por lotes de teléfonos y extensiones. |  |
| Lote de Extensiones | `index.php?menu=extensions_batch` | tlania-pbx | Alta y modificación de extensiones por lotes desde un archivo. |  |
| Configuraciones QR | `index.php?menu=qr_batch` | tlania-pbx | Genera códigos QR de configuración para clientes softphone. |  |

### Herramientas

| Página | Ruta | Repositorio | Descripción | A revisar |
|---|---|---|---|---|
| Herramientas | `index.php?menu=tools` | tlania-pbx | Acceso al grupo de herramientas de administración de Asterisk. |  |
| Asterisk-Cli | `index.php?menu=asterisk_cli` | tlania-pbx | Consola de comandos de Asterisk dentro de la web. |  |
| Editor Archivos Asterisk | `index.php?menu=file_editor` | tlania-pbx | Edita los archivos de configuración de Asterisk desde la web. |  |
| Festival | `index.php?menu=festival` | tlania-pbx | Configura la síntesis de voz Festival para mensajes hablados. |  |
| Grabaciones | `index.php?menu=recordings` | tlania-pbx | Administra las grabaciones de sistema (avisos y mensajes) en formato de audio. |  |

## Reportes

Página de la categoría: `index.php?menu=cdrreport`

| Página | Ruta | Repositorio | Descripción | A revisar |
|---|---|---|---|---|
| Reporte CDR | `index.php?menu=cdrreport` | tlania-reports | Reporte de registros de llamadas (CDR) con filtros por fecha, origen, destino y duración. |  |
| Uso de Canales | `index.php?menu=channelusage` | tlania-reports | Uso de canales por troncal y por período. |  |
| Logs de Asterisk | `index.php?menu=asterisk_log` | tlania-reports | Muestra el registro de Asterisk con filtros y búsqueda. |  |
| Reporte Gráfico | `index.php?menu=graphic_report` | tlania-reports | Reportes gráficos de llamadas por hora, día y destino. |  |
| Resumen | `index.php?menu=summary_by_extension` | tlania-reports | Resumen de llamadas entrantes y salientes por extensión. |  |
| Llamadas Perdidas | `index.php?menu=missed_calls` | tlania-reports | Lista las llamadas perdidas por extensión y período. |  |

### Facturación

| Página | Ruta | Repositorio | Descripción | A revisar |
|---|---|---|---|---|
| Facturación | `index.php?menu=billing` | tlania-reports | Acceso al grupo de páginas de facturación. |  |
| Tarifas | `index.php?menu=billing_rates` | tlania-reports | Administra las tarifas por destino y prefijo. |  |
| Reporte de Facturación | `index.php?menu=billing_report` | tlania-reports | Reporte de costo de llamadas según las tarifas definidas. |  |
| Distribución de Destinos | `index.php?menu=dest_distribution` | tlania-reports | Distribución de llamadas y costo por destino. |  |
| Configuración de Facturación | `index.php?menu=billing_setup` | tlania-reports | Configura los parámetros generales de la facturación. |  |

## Extras

Página de la categoría: `index.php?menu=meet`

| Página | Ruta | Repositorio | Descripción | A revisar |
|---|---|---|---|---|
| Tlania Meet | `index.php?menu=meet` | tlania-extras | Tlania Meet: videoconferencia integrada y su configuración. |  |

## Mi extensión

Página de la categoría: `index.php?menu=myex_config`

| Página | Ruta | Repositorio | Descripción | A revisar |
|---|---|---|---|---|
| Ajustes | `index.php?menu=myex_config` | tlania-my_extension | Ajustes personales de la extensión del usuario: desvíos, no molestar y contraseña de voz. |  |

## Seguridad

Página de la categoría: `index.php?menu=sec_firewall`

| Página | Ruta | Repositorio | Descripción | A revisar |
|---|---|---|---|---|
| Auditoría | `index.php?menu=sec_accessaudit` | tlania-security | Auditoría de accesos a la interfaz web y a la central. |  |
| Claves Débiles | `index.php?menu=sec_weak_keys` | tlania-security | Detecta extensiones y usuarios con contraseñas débiles. |  |
| Configuraciones Avanzadas | `index.php?menu=sec_advanced_settings` | tlania-security | Opciones avanzadas de seguridad de la central. |  |
| Certificado HTTPS (Let's Encrypt) | `index.php?menu=sec_letsencrypt` | tlania-security | Solicita y renueva el certificado HTTPS con Let's Encrypt. |  |

### Cortafuegos

| Página | Ruta | Repositorio | Descripción | A revisar |
|---|---|---|---|---|
| Cortafuegos | `index.php?menu=sec_firewall` | tlania-security | Acceso al grupo de páginas del cortafuegos. |  |
| Reglas del Cortafuegos | `index.php?menu=sec_rules` | tlania-security | Reglas del cortafuegos: permitir o bloquear por puerto, protocolo y origen. |  |
| Definir Puertos | `index.php?menu=sec_ports` | tlania-security | Define los puertos y servicios con nombre que usan las reglas. |  |
| Interfaces Golpeo de Puertos | `index.php?menu=sec_portknock_if` | tlania-security | Interfaces en las que se habilita el golpeo de puertos (port knocking). |  |
| Usuarios Golpeo de Puertos | `index.php?menu=sec_portknock_users` | tlania-security | Usuarios y secuencias del golpeo de puertos. |  |
| Lista Blanca | `index.php?menu=sec_whitelist` | tlania-security | Lista blanca de direcciones que el cortafuegos nunca bloquea. |  |
| GeoIP KEY | `index.php?menu=sec_geoip_key` | tlania-security | Clave del servicio de geolocalización por IP. |  |
| Mapa GeoIP | `index.php?menu=sec_geoip_map` | tlania-security | Mapa de países desde los que llegan conexiones a la central. |  |

### Fail2Ban

| Página | Ruta | Repositorio | Descripción | A revisar |
|---|---|---|---|---|
| Fail2Ban | `index.php?menu=fail2ban` | tlania-security | Acceso al grupo de páginas de Fail2Ban. |  |
| Administrador | `index.php?menu=sec_fb_admin` | tlania-security | Administra las cárceles de Fail2Ban, tiempos y umbrales. |  |
| IPs Bloqueadas | `index.php?menu=sec_fb_banned` | tlania-security | Lista y desbloquea las direcciones bloqueadas por Fail2Ban. |  |

## Módulos de la PBX (dentro de Configuración PBX)

Se abren en el marco interno de `index.php?menu=pbxadmin`; la ruta es la del marco.

| Módulo | Ruta | Módulo de código | Descripción | A revisar |
|---|---|---|---|---|
| Administración de módulos | `admin/config.php?display=modules` | tlaniaPBX/framework | Administración de módulos: instala, actualiza, habilita y desinstala módulos de la PBX. |  |
| Administrar clases de servicio | `admin/config.php?display=customcontextsadmin` | tlaniaPBX/customcontexts | Crea y edita las clases de servicio. |  |
| Búsqueda DUNDi | `admin/config.php?display=dundicheck` | tlaniaPBX/dundicheck | Búsqueda DUNDi: consulta números en la red de directorios distribuidos. |  |
| CID Superfecta | `admin/config.php?display=superfecta` | tlaniaPBX/superfecta | CID Superfecta: esquemas de consulta de nombre por número con varias fuentes. |  |
| Códigos de función | `admin/config.php?display=featurecodeadmin` | tlaniaPBX/featurecodeadmin | Códigos de función (marcación con *) y su activación. | sin encabezado |
| Destinos personalizados | `admin/config.php?display=customdests` | tlaniaPBX/customappsreg | Destinos personalizados que se pueden elegir en cualquier lista de destinos. |  |
| Extensiones personalizadas | `admin/config.php?display=customextens` | tlaniaPBX/customappsreg | Extensiones personalizadas que apuntan a un dispositivo o marcación externa. |  |
| Fuentes de CallerID | `admin/config.php?display=cidlookup` | tlaniaPBX/cidlookup | Fuentes de CallerID: consulta nombres por número en bases propias o externas. |  |
| Grabaciones del sistema | `admin/config.php?display=recordings` | tlaniaPBX/recordings | Grabaciones del sistema: sube o graba mensajes propios para avisos y menús. |  |
| Lista de bloqueo | `admin/config.php?display=blacklist` | tlaniaPBX/blacklist | Lista de bloqueo: números cuyas llamadas se rechazan. |  |
| Motores de texto al habla | `admin/config.php?display=ttsadmin` | tlaniaPBX/tts | Motores de texto a voz y sus claves. |  |
| Reinicio de Teléfonos | `admin/config.php?display=restart` | tlaniaPBX/restart | Reinicia teléfonos de la lista mediante una notificación SIP. |  |
| Anuncios | `admin/config.php?display=announcement` | tlaniaPBX/announcement | Anuncios: reproduce una grabación y continúa a un destino. |  |
| Aplicaciones varias | `admin/config.php?display=miscapps` | tlaniaPBX/miscapps | Aplicaciones varias: un código de función que lleva a un destino. |  |
| Colas | `admin/config.php?display=queues` | tlaniaPBX/queues | Colas de llamadas con agentes, estrategia de timbrado, mensajes y límites. |  |
| Condiciones horarias | `admin/config.php?display=timeconditions` | tlaniaPBX/timeconditions | Condiciones horarias: dirigen la llamada según la hora, el día o la fecha. |  |
| Conferencias | `admin/config.php?display=conferences` | tlaniaPBX/conferences | Salas de conferencia con PIN, opciones de moderador y música. |  |
| Control de flujo de llamadas | `admin/config.php?display=daynight` | tlaniaPBX/daynight | Control de flujo de llamadas: interruptor manual día/noche con código de función. |  |
| Correo de Voz Masivo | `admin/config.php?display=vmblast` | tlaniaPBX/vmblast | Grupos de difusión de correo de voz: un mensaje a varios buzones. |  |
| DISA | `admin/config.php?display=disa` | tlaniaPBX/disa | DISA: acceso directo al sistema para marcar saliente desde fuera con clave. |  |
| Destinos varios | `admin/config.php?display=miscdests` | tlaniaPBX/miscdests | Destinos varios: un número que se puede usar como destino. |  |
| Devolución de llamada | `admin/config.php?display=callback` | tlaniaPBX/callback | Devolución de llamada: la central llama al cliente y lo conecta con un destino. |  |
| Directorio | `admin/config.php?display=directory` | tlaniaPBX/directory | Directorio telefónico por nombre para quien llama. |  |
| Escribir en Queue Log | `admin/config.php?display=writequeuelog` | tlaniaPBX/writequeuelog | Escribe eventos personalizados en el registro de colas. |  |
| Establecer CallerID | `admin/config.php?display=setcid` | tlaniaPBX/setcid | Establece o cambia el CallerID de una llamada en un punto de la ruta. |  |
| Extensiones | `admin/config.php?display=extensions` | tlaniaPBX/core | Alta, edición y baja de extensiones (usuarios y dispositivos) con su contraseña, buzón y opciones. |  |
| Funcionalidades dinámicas | `admin/config.php?display=dynamicfeatures` | tlaniaPBX/dynamicfeatures | Funcionalidades dinámicas: activa o desactiva funciones de Asterisk por código. |  |
| Grabación de LLamadas | `admin/config.php?display=callrecording` | tlaniaPBX/callrecording | Reglas de grabación de llamadas por extensión, cola o ruta. |  |
| Grupos de extensiones | `admin/config.php?display=ringgroups` | tlaniaPBX/ringgroups | Grupos de extensiones que suenan juntas o en secuencia, con tiempo y destino de falla. |  |
| Grupos horarios | `admin/config.php?display=timegroups` | tlaniaPBX/timeconditions | Grupos horarios reutilizables por las condiciones horarias. |  |
| IVR | `admin/config.php?display=ivr` | tlaniaPBX/ivr | Menús interactivos de voz (IVR) con opciones por tecla y destinos. |  |
| Idiomas | `admin/config.php?display=languages` | tlaniaPBX/languages | Idiomas: cambia el idioma de los mensajes del sistema en un punto de la ruta. |  |
| Intercom y Voceo | `admin/config.php?display=paging` | tlaniaPBX/paging | Intercom y voceo: llamadas a grupos de teléfonos por altavoz. |  |
| Jefe Secretaria | `admin/config.php?display=bosssecretary` | tlaniaPBX/bosssecretary | Grupos jefe-secretaria con filtrado de llamadas. |  |
| Parqueo | `admin/config.php?display=parking` | tlaniaPBX/parking | Lotes de parqueo de llamadas con rangos, tiempos y destino de retorno. |  |
| Prioridades de Cola | `admin/config.php?display=queueprio` | tlaniaPBX/queueprio | Prioridades de cola: asigna prioridad a una llamada antes de entrar a la cola. |  |
| Sígueme | `admin/config.php?display=findmefollow` | tlaniaPBX/findmefollow | Sígueme: lista de números a los que se redirige la llamada de una extensión. | sin formularios ni tablas |
| Texto al habla | `admin/config.php?display=tts` | tlaniaPBX/tts | Texto a voz: genera mensajes hablados a partir de un texto. |  |
| Clase de servicio | `admin/config.php?display=customcontexts` | tlaniaPBX/customcontexts | Clases de servicio: restringe qué rutas y destinos puede usar cada extensión. |  |
| Config Hardware DAHDi | `admin/config.php?display=dahdi` | tlaniaPBX/dahdiconfig | Configuración del hardware DAHDI: tarjetas, puertos FXO/FXS y señalización. |  |
| DIDs de canales DAHDI | `admin/config.php?display=dahdichandids` | tlaniaPBX/core | DIDs de canales DAHDI: asigna un número de entrada a cada canal físico. |  |
| Líneas troncales | `admin/config.php?display=trunks` | tlaniaPBX/core | Líneas troncales hacia proveedores y otras centrales (PJSIP, IAX, DAHDI, personalizadas). | sin formularios ni tablas |
| Rutas entrantes | `admin/config.php?display=did` | tlaniaPBX/core | Rutas entrantes: qué hace la central con cada número de entrada (DID) o con cada línea. |  |
| Rutas salientes | `admin/config.php?display=routing` | tlaniaPBX/core | Rutas salientes: qué patrones de marcado salen por qué troncal y con qué prefijos. |  |
| Archivos de registro de Asterisk | `admin/config.php?display=logfiles` | tlaniaPBX/logfiles | Archivos de registro de Asterisk: lista, descarga y consulta. | sin formularios ni tablas |
| Configuración de extensiones | `admin/config.php?display=extensionsettings` | tlaniaPBX/extensionsettings | Configuración global de las extensiones de Tlania. | sin formularios ni tablas |
| Detección de contraseñas débiles | `admin/config.php?display=weakpasswords` | tlaniaPBX/weakpasswords | Detecta extensiones con contraseñas débiles. |  |
| Estado del sistema de TlaniaPBX | `admin/config.php?display=index` | tlaniaPBX/framework | Estado del sistema de la PBX: versión, servicios y avisos de configuración pendiente. |  |
| Imprimir extensiones | `admin/config.php?display=printextensions` | tlaniaPBX/printextensions | Imprime la distribución de extensiones de la central. |  |
| Información sobre Asterisk | `admin/config.php?display=asteriskinfo` | tlaniaPBX/asteriskinfo | Información sobre Asterisk: versión, canales, módulos y configuración cargada. |  |
| Informe PHP | `admin/config.php?display=phpinfo` | tlaniaPBX/phpinfo | Informe de PHP: versión, módulos y valores de configuración. |  |
| Administración de Buzones de Voz | `admin/config.php?display=voicemail` | tlaniaPBX/voicemail | Administración global del correo de voz: zonas horarias, límites y correo de aviso. |  |
| Configuración  PHPAGI | `admin/config.php?display=phpagiconf` | tlaniaPBX/phpagiconf | Configuración de PHPAGI para los scripts AGI. |  |
| Configuración Asterisk Manager | `admin/config.php?display=managersettings` | tlaniaPBX/managersettings | Configuración de Asterisk Manager (AMI): usuarios y permisos. |  |
| Configuración IAX | `admin/config.php?display=iaxsettings` | tlaniaPBX/iaxsettings | Configuración global de IAX. |  |
| Configuración PJSIP | `admin/config.php?display=pjsipsettings` | tlaniaPBX/sipsettings | Configuración global de PJSIP: transportes, NAT y códecs. |  |
| Configuración SIP | `admin/config.php?display=sipsettings` | tlaniaPBX/sipsettings | Configuración de chan_sip (solo si el módulo está disponible). | sin encabezado, sin formularios ni tablas |
| Configuración avanzada | `admin/config.php?display=advancedsettings` | tlaniaPBX/core | Configuración avanzada de la PBX: opciones globales con aviso de riesgo. | sin formularios ni tablas |
| Configuración de Fax | `admin/config.php?display=fax` | tlaniaPBX/fax | Opciones de fax: detección, módem y destino de los faxes. |  |
| Configuración de archivos de registro | `admin/config.php?display=logfiles_settings` | tlaniaPBX/logfiles | Configuración de los archivos de registro de Asterisk y su rotación. |  |
| Conjunto de PIN | `admin/config.php?display=pinsets` | tlaniaPBX/pinsets | Conjuntos de PIN que protegen rutas salientes. |  |
| Mensajes de Ruta Congestionada | `admin/config.php?display=outroutemsg` | tlaniaPBX/outroutemsg | Mensajes que escucha quien llama cuando una ruta saliente está congestionada. |  |
| Música en espera | `admin/config.php?display=music` | tlaniaPBX/music | Categorías de música en espera y sus archivos. |  |
| QueueMetrics | `admin/config.php?display=queuemetrics` | tlaniaPBX/queuemetrics | Integración con QueueMetrics para estadísticas de colas. |  |
| BBDD de clientes | `admin/config.php?display=customerdb` | tlaniaPBX/customerdb | Base de datos de clientes asociada a los números de llamada. |  |
| Balanceo de troncal | `admin/config.php?display=trunkbalance` | tlaniaPBX/trunkbalance | Balanceo de troncales: reparte las llamadas salientes entre varias líneas. |  |
| Inventory | `admin/config.php?display=inventorydb` | tlaniaPBX/inventorydb | Inventario de equipos asociados a la central. |  |
| Inyección de dialplan | `admin/config.php?display=dialplaninjection` | tlaniaPBX/dialplaninjection | Inyección de dialplan: ejecuta código de dialplan propio en un punto de la ruta. |  |
| Rutas Dinámicas | `admin/config.php?display=dynroute` | tlaniaPBX/dynroute | Rutas dinámicas: decide el destino según una consulta o entrada del llamante. |  |
