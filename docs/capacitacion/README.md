<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Guía de capacitación de Tlania 0.1.0-alpha.4

Esta guía enseña, paso a paso y con imágenes, a instalar Tlania y a administrar su central
telefónica (PBX) desde el navegador. Está pensada para quien administra la central en una oficina
sin ser especialista en telefonía.

> **Versión alfa.** Tlania 0.1.0-alpha.4 es una versión de prueba. Úsela en un equipo de pruebas;
> los comentarios y los reportes de errores son bienvenidos.

Si es la primera vez que la usa, empiece por [Antes de empezar](00-antes-de-empezar/00-antes-de-empezar.md):
explica cómo leer las imágenes con **recuadros rojos numerados**, qué necesita tener listo y las
palabras que se usan en toda la guía ([Glosario](00-antes-de-empezar/04-glosario.md)).

## ¿Qué quiere hacer?

| Quiero… | Vaya a |
|---|---|
| Instalar Tlania en un equipo nuevo | [Instalación](01-instalacion/00-instalacion.md) |
| Entrar a la central desde el navegador | [Entrar a Tlania](03-interfaz-web/01-entrar-a-tlania.md) |
| Crear un número interno para una persona | [Nueva extensión PJSIP](05-extensiones/01-nueva-extension-pjsip.md) |
| Usar la computadora como teléfono | [Conectar un softphone (Linphone)](05-extensiones/12-conectar-un-softphone.md) |
| Hablar desde el navegador, sin teléfono | [Nueva extensión WebRTC](05-extensiones/02-nueva-extension-webrtc.md) |
| Que suenen varios teléfonos a la vez | [Grupos de timbrado](07-llamadas-entrantes/10-grupos-de-timbrado.md) |
| Poner un menú «para ventas marque 1» | [IVR (menú de voz)](07-llamadas-entrantes/03-ivr-menu-de-voz.md) |
| Atender distinto fuera del horario de oficina | [Condiciones horarias](07-llamadas-entrantes/08-condiciones-horarias.md) |
| Hacer esperar a los clientes con música hasta que alguien conteste | [Colas](07-llamadas-entrantes/11-colas.md) |
| Bloquear un número molesto | [Lista de bloqueo](07-llamadas-entrantes/16-lista-de-bloqueo.md) |
| Conectar la línea de la compañía telefónica | [El PBX: líneas y teléfonos analógicos (tarjeta DAHDI)](09-linea-analogica/00-linea-analogica.md) |
| Llamar a celulares y números fijos | [Troncal DAHDI (línea analógica)](08-llamadas-salientes/02-troncal-dahdi-linea-analogica.md) |
| Usar las líneas conectadas a una pasarela en la red | [Troncal SIP hacia una pasarela en la red](08-llamadas-salientes/13-troncal-sip-pasarela-en-la-red.md) |
| Pedir una clave para llamadas caras | [Conjuntos de PIN](08-llamadas-salientes/06-conjuntos-de-pin.md) |
| Hacer una reunión por teléfono | [Conferencias](10-funciones/04-conferencias.md) |
| Grabar las llamadas | [Grabación de llamadas](10-funciones/06-grabacion-de-llamadas.md) |
| Escuchar el correo de voz | [Correo de voz](18-uso-diario/02-correo-de-voz.md) |
| Ver quién llamó y cuánto duró | [Reporte de llamadas (CDR)](18-uso-diario/04-reporte-de-llamadas-cdr.md) |
| Configurar una tarea completa de principio a fin | [Recetas](19-recetas/00-recetas.md) |
| Saber qué revisar cuando algo no funciona | [El PBX: diagnóstico y estado](20-si-algo-falla/00-si-algo-falla.md) |
| Un teléfono no suena o no salen llamadas | [El teléfono no suena](20-si-algo-falla/04-el-telefono-no-funciona.md) · [No salen llamadas](20-si-algo-falla/05-no-salen-llamadas.md) |

## Contenido

### 0. [Antes de empezar](00-antes-de-empezar/00-antes-de-empezar.md)

- [Qué necesita](00-antes-de-empezar/01-que-necesita.md)
- [La oficina de ejemplo](00-antes-de-empezar/02-oficina-de-ejemplo.md)
- [Hoja de planificación](00-antes-de-empezar/03-hoja-de-planificacion.md)
- [Glosario](00-antes-de-empezar/04-glosario.md)

### 1. [Instalación](01-instalacion/00-instalacion.md)

- [Antes de empezar la instalación](01-instalacion/01-antes-de-empezar.md)
- [Idioma, ubicación y teclado](01-instalacion/02-idioma-ubicacion-teclado.md)
- [Red, nombre y dominio](01-instalacion/03-red-nombre-y-dominio.md)
- [Contraseñas y usuario](01-instalacion/04-contrasenas-y-usuario.md)
- [Zona horaria y disco](01-instalacion/05-zona-horaria-y-disco.md)
- [Copia de los programas y fin](01-instalacion/06-copia-y-fin.md)
- [Si algo falla en la instalación](01-instalacion/07-si-algo-falla.md)

### 2. [Primer arranque](02-primer-arranque/00-primer-arranque.md)

- [Instalación de la central](02-primer-arranque/01-instalacion-de-la-central.md)
- [Contraseñas](02-primer-arranque/02-contrasenas.md)
- [Idioma de la central](02-primer-arranque/03-idioma.md)
- [Si algo falla en el primer arranque](02-primer-arranque/04-si-algo-falla.md)

### 3. [Primer acceso a la interfaz web](03-interfaz-web/00-interfaz-web.md)

- [Entrar a Tlania](03-interfaz-web/01-entrar-a-tlania.md)
- [El escritorio](03-interfaz-web/02-el-escritorio.md)
- [El menú PBX](03-interfaz-web/03-el-menu-pbx.md)
- [Salir](03-interfaz-web/04-salir.md)

### 4. [La PBX: primeros pasos](04-pbx-primeros-pasos/00-pbx-primeros-pasos.md)

- [La regla de oro: Enviar y después Aplicar cambios](04-pbx-primeros-pasos/01-la-regla-de-oro-enviar-y-despues-aplicar-cambios.md)
- [La pantalla de Configuración PBX](04-pbx-primeros-pasos/02-la-pantalla-de-configuracion-pbx.md)
- [El estado de la PBX](04-pbx-primeros-pasos/03-el-estado-de-la-pbx.md)
- [Cómo seguir](04-pbx-primeros-pasos/04-como-seguir.md)

### 5. [El PBX: extensiones y teléfonos](05-extensiones/00-extensiones.md)

- [Nueva extensión PJSIP](05-extensiones/01-nueva-extension-pjsip.md)
- [Nueva extensión WebRTC](05-extensiones/02-nueva-extension-webrtc.md)
- [Nueva extensión analógica (DAHDI)](05-extensiones/03-nueva-extension-analogica-dahdi.md)
- [Nueva extensión virtual](05-extensiones/04-nueva-extension-virtual.md)
- [Configuración de extensiones](05-extensiones/05-configuracion-de-extensiones.md)
- [Sígueme](05-extensiones/06-sigueme.md)
- [Buzones de voz](05-extensiones/07-buzones-de-voz.md)
- [Correo de voz masivo](05-extensiones/08-correo-de-voz-masivo.md)
- [Imprimir extensiones](05-extensiones/09-imprimir-extensiones.md)
- [Contraseñas débiles](05-extensiones/10-contrasenas-debiles.md)
- [Reinicio de teléfonos](05-extensiones/11-reinicio-de-telefonos.md)
- [Conectar un softphone (Linphone)](05-extensiones/12-conectar-un-softphone.md)

### 6. [El PBX: llamadas que entran](07-llamadas-entrantes/00-llamadas-entrantes.md)

- [El camino de una llamada entrante](07-llamadas-entrantes/01-el-camino-de-una-llamada-entrante.md)
- [Rutas entrantes](07-llamadas-entrantes/02-rutas-entrantes.md)
- [IVR (menú de voz)](07-llamadas-entrantes/03-ivr-menu-de-voz.md)
- [Anuncios](07-llamadas-entrantes/04-anuncios.md)
- [Grabaciones del sistema](07-llamadas-entrantes/05-grabaciones-del-sistema.md)
- [Música en espera](07-llamadas-entrantes/06-musica-en-espera.md)
- [Grupos horarios](07-llamadas-entrantes/07-grupos-horarios.md)
- [Condiciones horarias](07-llamadas-entrantes/08-condiciones-horarias.md)
- [Control de flujo de llamadas (día/noche)](07-llamadas-entrantes/09-control-de-flujo-de-llamadas-dia-noche.md)
- [Grupos de timbrado](07-llamadas-entrantes/10-grupos-de-timbrado.md)
- [Colas](07-llamadas-entrantes/11-colas.md)
- [Prioridades de cola](07-llamadas-entrantes/12-prioridades-de-cola.md)
- [Directorio](07-llamadas-entrantes/13-directorio.md)
- [Rutas dinámicas](07-llamadas-entrantes/14-rutas-dinamicas.md)
- [Idiomas](07-llamadas-entrantes/15-idiomas.md)
- [Lista de bloqueo](07-llamadas-entrantes/16-lista-de-bloqueo.md)
- [Fuentes de identificador de llamante](07-llamadas-entrantes/17-fuentes-de-identificador-de-llamante.md)
- [CID Superfecta](07-llamadas-entrantes/18-cid-superfecta.md)
- [Establecer identificador de llamante](07-llamadas-entrantes/19-establecer-identificador-de-llamante.md)

### 7. [El PBX: llamadas que salen](08-llamadas-salientes/00-llamadas-salientes.md)

- [Troncal PJSIP (proveedor por Internet)](08-llamadas-salientes/01-troncal-pjsip-proveedor-por-internet.md)
- [Troncal DAHDI (línea analógica)](08-llamadas-salientes/02-troncal-dahdi-linea-analogica.md)
- [Troncal IAX2](08-llamadas-salientes/03-troncal-iax2.md)
- [Troncal personalizada](08-llamadas-salientes/04-troncal-personalizada.md)
- [Rutas salientes](08-llamadas-salientes/05-rutas-salientes.md)
- [Conjuntos de PIN](08-llamadas-salientes/06-conjuntos-de-pin.md)
- [Mensajes de ruta congestionada](08-llamadas-salientes/07-mensajes-de-ruta-congestionada.md)
- [Balanceo de troncales](08-llamadas-salientes/08-balanceo-de-troncales.md)
- [Clases de servicio](08-llamadas-salientes/09-clases-de-servicio.md)
- [Administrar clases de servicio](08-llamadas-salientes/10-administrar-clases-de-servicio.md)
- [DISA](08-llamadas-salientes/11-disa.md)
- [Devolución de llamada](08-llamadas-salientes/12-devolucion-de-llamada.md)
- [Troncal SIP hacia una pasarela en la red (Grandstream GXW4104)](08-llamadas-salientes/13-troncal-sip-pasarela-en-la-red.md)

### 8. [El PBX: líneas y teléfonos analógicos (tarjeta DAHDI)](09-linea-analogica/00-linea-analogica.md)

- [Tarjetas analógicas (DAHDI)](09-linea-analogica/01-tarjetas-analogicas-dahdi.md)
- [DID por canal DAHDI](09-linea-analogica/02-did-por-canal-dahdi.md)
- [Eco en la línea analógica](09-linea-analogica/03-eco-de-la-linea.md)

### 9. [El PBX: funciones para el día a día](10-funciones/00-funciones.md)

- [Códigos de función](10-funciones/01-codigos-de-funcion.md)
- [Parqueo de llamadas](10-funciones/02-parqueo-de-llamadas.md)
- [Intercom y voceo](10-funciones/03-intercom-y-voceo.md)
- [Conferencias](10-funciones/04-conferencias.md)
- [Jefe y secretaria](10-funciones/05-jefe-y-secretaria.md)
- [Grabación de llamadas](10-funciones/06-grabacion-de-llamadas.md)
- [Fax](10-funciones/07-fax.md)
- [Texto a voz](10-funciones/08-texto-a-voz.md)
- [Motores de texto a voz](10-funciones/09-motores-de-texto-a-voz.md)
- [Aplicaciones varias](10-funciones/10-aplicaciones-varias.md)
- [Destinos varios](10-funciones/11-destinos-varios.md)
- [Destinos personalizados](10-funciones/12-destinos-personalizados.md)
- [Extensiones personalizadas](10-funciones/13-extensiones-personalizadas.md)
- [Funciones dinámicas](10-funciones/14-funciones-dinamicas.md)

### 10. [El PBX: ajustes avanzados](11-ajustes-avanzados/00-ajustes-avanzados.md)

- [Configuración avanzada](11-ajustes-avanzados/01-configuracion-avanzada.md)
- [Configuración PJSIP](11-ajustes-avanzados/02-configuracion-pjsip.md)
- [Configuración SIP](11-ajustes-avanzados/03-configuracion-sip.md)
- [Configuración IAX](11-ajustes-avanzados/04-configuracion-iax.md)
- [Asterisk Manager](11-ajustes-avanzados/05-asterisk-manager.md)
- [Configuración de registros](11-ajustes-avanzados/06-configuracion-de-registros.md)
- [Configuración PHPAGI](11-ajustes-avanzados/07-configuracion-phpagi.md)
- [Inyección de plan de marcado](11-ajustes-avanzados/08-inyeccion-de-plan-de-marcado.md)
- [Búsqueda DUNDi](11-ajustes-avanzados/09-busqueda-dundi.md)
- [QueueMetrics](11-ajustes-avanzados/10-queuemetrics.md)
- [Escribir en el registro de colas](11-ajustes-avanzados/11-escribir-en-el-registro-de-colas.md)
- [Base de datos de clientes](11-ajustes-avanzados/12-base-de-datos-de-clientes.md)
- [Inventario](11-ajustes-avanzados/13-inventario.md)
- [Administración de módulos](11-ajustes-avanzados/14-administracion-de-modulos.md)

### 11. [Sistema](12-sistema/00-sistema.md)

- [Tablero (Dashboard) y applets](12-sistema/01-dashboard-y-applets.md)
- [Cabecera, notificaciones y ayuda](12-sistema/02-cabecera-y-ayuda.md)
- [Respaldar y restaurar](12-sistema/03-respaldar-y-restaurar.md)
- [Hardware y almacenamiento](12-sistema/04-hardware-y-almacenamiento.md)
- [Red](12-sistema/05-red.md)
- [Usuarios, grupos y permisos](12-sistema/06-usuarios-y-grupos.md)
- [Preferencias: idioma, fecha, tema y moneda](12-sistema/07-preferencias.md)
- [Apagar o reiniciar](12-sistema/08-apagar.md)

### 12. [Seguridad](13-seguridad/00-seguridad.md)

- [Auditoría y claves débiles](13-seguridad/01-auditoria-y-claves-debiles.md)
- [Configuraciones avanzadas y certificado HTTPS](13-seguridad/02-configuraciones-avanzadas-y-certificado.md)
- [Reglas del cortafuegos](13-seguridad/03-reglas-del-cortafuegos.md)
- [Puertos y lista blanca](13-seguridad/04-puertos-y-lista-blanca.md)
- [Golpeo de puertos](13-seguridad/05-golpeo-de-puertos.md)
- [GeoIP](13-seguridad/06-geoip.md)
- [Fail2Ban](13-seguridad/07-fail2ban.md)

### 13. [Correo electrónico](14-correo/00-correo.md)

- [Dominio y cuentas](14-correo/01-dominio-y-cuentas.md)
- [Leer el correo en el Webmail](14-correo/02-webmail.md)
- [Respuesta de vacaciones](14-correo/03-vacaciones.md)
- [Antispam y redes que pueden enviar](14-correo/04-antispam-y-relay.md)
- [Enviar por otro servidor (SMTP remoto)](14-correo/05-smtp-remoto.md)
- [Listas de correo y estadísticas](14-correo/06-listas-y-estadisticas.md)

### 14. [Agenda](15-agenda/00-agenda.md)

- [Calendario](15-agenda/01-calendario.md)
- [Libreta de direcciones](15-agenda/02-libreta-de-direcciones.md)

### 15. [Reportes](16-reportes/00-reportes.md)

- [Uso de canales](16-reportes/01-uso-de-canales.md)
- [Logs de Asterisk](16-reportes/02-logs-de-asterisk.md)
- [Reporte gráfico](16-reportes/03-reporte-grafico.md)
- [Resumen por extensión](16-reportes/04-resumen-por-extension.md)
- [Facturación: tarifas](16-reportes/05-tarifas.md)
- [Facturación: reporte de facturación](16-reportes/06-reporte-de-facturacion.md)
- [Facturación: distribución de destinos](16-reportes/07-distribucion-de-destinos.md)
- [Facturación: configuración](16-reportes/08-configuracion-de-facturacion.md)

### 16. [Extras](17-extras/00-extras.md)

- [Tlania Meet](17-extras/01-tlania-meet.md)

### 17. [Uso diario](18-uso-diario/00-uso-diario.md)

- [Panel del operador](18-uso-diario/01-panel-del-operador.md)
- [Correo de voz](18-uso-diario/02-correo-de-voz.md)
- [Grabaciones de llamadas](18-uso-diario/03-grabaciones-de-llamadas.md)
- [Reporte de llamadas (CDR)](18-uso-diario/04-reporte-de-llamadas-cdr.md)
- [Llamadas perdidas](18-uso-diario/05-llamadas-perdidas.md)
- [Mi extensión](18-uso-diario/06-mi-extension.md)

### 18. [Recetas: tareas completas](19-recetas/00-recetas.md)

- [Oficina pequeña: cinco extensiones, una línea y todo suena en recepción](19-recetas/01-oficina-pequena.md)
- [Menú de bienvenida: «para ventas marque 1, para soporte marque 2»](19-recetas/02-menu-de-bienvenida.md)
- [Horario de oficina y mensaje de cerrado](19-recetas/03-horario-de-oficina.md)
- [Llamar a celulares y números fijos por la línea analógica](19-recetas/04-llamar-a-celulares.md)
- [Buzón de voz que llega al correo](19-recetas/05-buzon-al-correo.md)
- [Cola de atención con música en espera](19-recetas/06-cola-con-musica.md)
- [Grabar llamadas y escucharlas](19-recetas/07-grabar-llamadas.md)
- [Conectar un teléfono o softphone a una extensión](19-recetas/08-conectar-un-telefono.md)
- [Respaldar y restaurar la central](19-recetas/09-respaldar-y-restaurar.md)

### 19. [El PBX: diagnóstico y estado](20-si-algo-falla/00-si-algo-falla.md)

- [Información de Asterisk](20-si-algo-falla/01-informacion-de-asterisk.md)
- [Registros de Asterisk](20-si-algo-falla/02-registros-de-asterisk.md)
- [Informe PHP](20-si-algo-falla/03-informe-php.md)
- [El teléfono no suena o no puede llamar](20-si-algo-falla/04-el-telefono-no-funciona.md)
- [No salen las llamadas a la calle](20-si-algo-falla/05-no-salen-llamadas.md)
- [Llaman de fuera y nadie contesta](20-si-algo-falla/06-llaman-y-nadie-contesta.md)
- [Para el técnico: comandos de diagnóstico](20-si-algo-falla/07-para-el-tecnico.md)
