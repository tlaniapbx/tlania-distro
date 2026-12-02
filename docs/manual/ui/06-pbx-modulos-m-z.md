<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# PBX: módulos de la m a la z

Páginas de **Configuración PBX** cuyo identificador de módulo empieza por una letra de la m a la z. Cada una se abre en el marco interior de 
Configuración PBX (PBX > Configuración PBX). Las figuras marcan con cuadros rojos numerados los elementos que se explican debajo; el número de la lista es el del cuadro.

En las páginas con lista de elementos, la lista está a la derecha: **Añadir** abre un formulario nuevo y **Buscar** filtra. 
Cuando se guarda un cambio aparece el botón **Aplicar Cambios** en la barra superior; hasta pulsarlo la central sigue con la configuración anterior.

## Configuración Asterisk Manager

*Módulo `managersettings`, código de `tlaniaPBX/managersettings`.* Configuración de Asterisk Manager (AMI): usuarios y permisos.

![Configuración Asterisk Manager](../img/ui/pbx-m-z/01-managersettings.png)

1. **Web Habilitada.** Puede hacer que AMI esté disponible via http/https si el servidor http de Asterisk está habilitado en http.conf
2. **Mostrar Conexiones.** Si se habilita, toda conexión a AMI mostrará un mensaje en la consola de Asterisk
3. **Fechar Eventos.** Agrega un header on el Epoch unix en los eventos (pero no en las respuestas a acciones)
4. **Variables de Canal.** Lista separada por comas de las variables de canal a mostrar en eventos AMI
5. **Otras configuraciones.** Si lo desea puede agregar cualquier configuración posible de Manager que sea valida en la sección General de manager.conf. No se hará control de errores sobre lo que escriba, así que sea cuidadoso.
6. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
7. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.

**Prueba.** Se abrió y se guardó sin cambios: funciona (no deja errores).

## Aplicaciones varias

*Módulo `miscapps`, código de `tlaniaPBX/miscapps`.* Aplicaciones varias: un código de función que lleva a un destino.

![Aplicaciones varias](../img/ui/pbx-m-z/02-miscapps.png)

1. **Descripción.** El nombre de esta aplicación
2. **Código de función.** El código de función o extensión que los usuarios deben marcar para acceder a esta aplicación. Este valor también puede ser modificado desde la sección de "Códigos de función".
3. **Estado de función.** Indica si este código está habilitado o no.
4. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
5. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
6. **Añadir.** Abre el formulario para crear un elemento nuevo.
7. **Buscar.** Filtra la lista de la derecha mientras se escribe.

El destino es obligatorio: sin él la página avisa «Por favor, seleccione un Destino».

**Prueba.** Se probó el ciclo completo con un elemento de prueba: crear, verlo en la lista de la derecha, abrirlo y borrarlo (el borrado pide confirmar con **Sí**). Resultado: funciona.

## Destinos varios

*Módulo `miscdests`, código de `tlaniaPBX/miscdests`.* Destinos varios: un número que se puede usar como destino.

![Destinos varios](../img/ui/pbx-m-z/03-miscdests.png)

1. **Descripción.** Asigne al destino un breve nombre que le ayude a identificarlo.
2. **Marcar.** Introduzca el número que simulará este destino, de la misma forma en la que se marcaría desde un teléfono interno. Cuando se enrute una llamada a este destino, será tratada como si se hubiera llamado desde el teléfono interno.
3. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
4. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
5. **Añadir.** Abre el formulario para crear un elemento nuevo.
6. **Buscar.** Filtra la lista de la derecha mientras se escribe.

**Prueba.** Se probó el ciclo completo con un elemento de prueba: crear, verlo en la lista de la derecha, abrirlo, editarlo y borrarlo (el borrado pide confirmar con **Sí**). Resultado: funciona.

## Administración de módulos

*Módulo `modules`, código de `tlaniaPBX/framework`.* Administración de módulos: instala, actualiza, habilita y desinstala módulos de la PBX.

![Administración de módulos](../img/ui/pbx-m-z/04-modules.png)

1. **Actualización automática.** Elemento de la página.
2. **Un módulo de la lista.** Elemento de la página.

En Tlania los módulos se actualizan con `apt`: la página lo indica y no ofrece descargar módulos de internet.

**Prueba.** Solo se abrió y se revisó el listado. No se instaló ni se quitó ningún módulo.

**Falla registrada:** PBZ-003 (mensaje en inglés dentro de una interfaz en español).

## Música en espera

*Módulo `music`, código de `tlaniaPBX/music`.* Categorías de música en espera y sus archivos.

![Música en espera](../img/ui/pbx-m-z/05-music.png)

1. **Nombre de la categoría.** Le permite configurar diferentes categorías para la música en espera. Esto es útil si desea usar diferentes músicas en espera o anuncios para las colas.
2. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
3. **Eliminar.** Borra el elemento abierto; pide confirmación antes de hacerlo.
4. **Añadir.** Abre el formulario para crear un elemento nuevo.
5. **Buscar.** Filtra la lista de la derecha mientras se escribe.

**Prueba.** Se probó el ciclo completo con un elemento de prueba: crear, verlo en la lista de la derecha, abrirlo y borrarlo (el borrado pide confirmar con **Sí**). Resultado: funciona. El filtro de búsqueda de la derecha oculta y vuelve a mostrar las categorías.

## Mensajes de Ruta Congestionada

*Módulo `outroutemsg`, código de `tlaniaPBX/outroutemsg`.* Mensajes que escucha quien llama cuando una ruta saliente está congestionada.

![Mensajes de Ruta Congestionada](../img/ui/pbx-m-z/06-outroutemsg.png)

1. **Mensaje o Tono.** Mensaje o Tono a reproducir si no hay troncales disponibles.
2. **Mensaje o Tono.** Mensaje o tono a reproducir si no hay troncales disponibles. Usado solo en rutas marcadas como intra compañía
3. **Mensaje o Tono.** Message or tone to be played if no trunks are available. Used on all emergency routes. Consider a message instructing callers to find an alternative means of calling emergency services such as a cell phone or alarm system panel.
4. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
5. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.

**Prueba.** Se abrió y se guardó sin cambios: funciona.

## Intercom y Voceo

*Módulo `paging`, código de `tlaniaPBX/paging`.* Intercom y voceo: llamadas a grupos de teléfonos por altavoz.

![Intercom y Voceo](../img/ui/pbx-m-z/07-paging.png)

1. **Extensión de Voceo.** El número que los usuarios marcarán para vocear en este grupo
2. **Descripción del Grupo.** Provea un nombre descriptivo para este Grupo de Voceo
3. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
4. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
5. **Añadir.** Abre el formulario para crear un elemento nuevo.
6. **Buscar.** Filtra la lista de la derecha mientras se escribe.

**Prueba.** Se probó el ciclo completo con un elemento de prueba: crear, verlo en la lista de la derecha, abrirlo y borrarlo (el borrado pide confirmar con **Sí**). Resultado: funciona. El filtro de búsqueda funciona.

## Parqueo

*Módulo `parking`, código de `tlaniaPBX/parking`.* Lotes de parqueo de llamadas con rangos, tiempos y destino de retorno.

![Parqueo](../img/ui/pbx-m-z/08-parking.png)

1. **Extensión del Lote de Parqueo.** Esta es la extensión que usará para transferir llamadas a este lote y aparcarla
2. **Nombre del Lote de Parqueo.** Provea un nombre descriptivo para este Lote de Parqueo
3. **Posición Inicial del Lote.** La posición inicial disponible para este Lote de Parqueo
4. **Número de Posiciones.** Cantidad total de posiciones disponibles para aparcar llamadas. Por ejemplo, si la extensión de parqueo es 70 e indica 8 lotes, las posiciones disponibles serán de la 71 a 78
5. **Tiempo Máximo de Parqueo (segundos).** El tiempo máximo que una llamada puede estar aparcada antes de ser devueltaa quien la hubiera aparcado originalmente
6. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
7. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
8. **Añadir.** Abre el formulario para crear un elemento nuevo.
9. **Buscar.** Filtra la lista de la derecha mientras se escribe.

**Prueba.** Se probó el ciclo completo con un elemento de prueba: crear, verlo en la lista de la derecha, abrirlo y borrarlo (el borrado pide confirmar con **Sí**). Resultado: funciona. El filtro de búsqueda funciona.

## Configuración  PHPAGI

*Módulo `phpagiconf`, código de `tlaniaPBX/phpagiconf`.* Configuración de PHPAGI para los scripts AGI.

![Configuración  PHPAGI](../img/ui/pbx-m-z/09-phpagiconf.png)

1. **Depurar.** Habilitar depuración PHPAGI.
2. **Manejador de errores.** Usar manejador interno de errores.
3. **Correo de errores a.** Correo donde los errores serán enviados.
4. **Nombre del server.** Nombre de este server.
5. **Directorio temporal.** Directorio temporal para almacenar salidas temporales.
6. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
7. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.

**Prueba.** Se abrió y se guardó sin cambios: funciona. Los valores de ejemplo de la captura (correo y nombre del servidor) son los de fábrica.

## Informe PHP

*Módulo `phpinfo`, código de `tlaniaPBX/phpinfo`.* Informe de PHP: versión, módulos y valores de configuración.

![Informe PHP](../img/ui/pbx-m-z/10-phpinfo.png)

1. **Versión de PHP.** Elemento de la página.

**Prueba.** Solo lectura: se abre y muestra la versión de PHP 8.4 y sus módulos.

## Conjunto de PIN

*Módulo `pinsets`, código de `tlaniaPBX/pinsets`.* Conjuntos de PIN que protegen rutas salientes.

![Conjunto de PIN](../img/ui/pbx-m-z/11-pinsets.png)

1. **Registrar en CDR?:.** Marque el casillero si desea registrarel PIN en el CDR
2. **Lista de PIN:.** Ingrese una lista de uno o más PINes. Uno por línea.
3. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
4. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
5. **Añadir.** Abre el formulario para crear un elemento nuevo.
6. **Buscar.** Filtra la lista de la derecha mientras se escribe.

**Prueba.** Se probó el ciclo completo con un elemento de prueba: crear, verlo en la lista de la derecha, abrirlo, editarlo y borrarlo (el borrado pide confirmar con **Sí**). Resultado: funciona.

## Configuración PJSIP

*Módulo `pjsipsettings`, código de `tlaniaPBX/sipsettings`.* Configuración global de PJSIP: transportes, NAT y códecs.

![Configuración PJSIP](../img/ui/pbx-m-z/12-pjsipsettings.png)

1. **NAT.** Configuración NAT de Asterisk: yes = Ignorar siempre info y asumir NAT no = Sólo usar modo NAT de acuerdo al RFC3581 never = Nunca intentar modo NAT ni modo RFC3581 route = Asumir NAT, pero no enviar rport
2. **Configuración IP.** Especifique si el servidor tiene una IP pública o requiere configuración de NAT. Configuración automática de lo que usualmente se completa en sip_nat.conf
3. **IP Externa.** Dirección IP Externa estática o FQDN como se ve del lado WAN del router. (asterisk: externip)
4. **Redes Locales.** Configuración de Redes Locales (Asterisk: localnet) en el formato IP/MASCARA como ser x.x.x.x.255.255.0. Para redes con más de una subred, use el botón Agregar Red Local para añadir las que necesite.
5. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
6. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.

**Prueba.** Se abrió y se guardó sin cambios: funciona. Las direcciones que muestra la pantalla se ocultan en la figura.

## Imprimir extensiones

*Módulo `printextensions`, código de `tlaniaPBX/printextensions`.* Imprime la distribución de extensiones de la central.

![Imprimir extensiones](../img/ui/pbx-m-z/13-printextensions.png)

1. **Buscar.** Filtra la lista de la derecha mientras se escribe.
2. **Versión para imprimir.** Elemento de la página.

**Prueba.** Solo lectura: se abre y muestra la distribución de extensiones, lotes de parqueo y códigos de función.

## QueueMetrics

*Módulo `queuemetrics`, código de `tlaniaPBX/queuemetrics`.* Integración con QueueMetrics para estadísticas de colas.

![QueueMetrics](../img/ui/pbx-m-z/14-queuemetrics.png)

1. **Registrar selecciones de IVR.** Cuando se marca, las selecciones de IVR serán informadas por QueueMetrics
2. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
3. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.

**Prueba.** Se abrió y se guardó sin cambios: funciona.

## Prioridades de Cola

*Módulo `queueprio`, código de `tlaniaPBX/queueprio`.* Prioridades de cola: asigna prioridad a una llamada antes de entrar a la cola.

![Prioridades de Cola](../img/ui/pbx-m-z/15-queueprio.png)

1. **Descripción.** Nombre descriptivo de esta instancia de prioridad de cola.
2. **Prioridad.** La prioridad a asignar cuando se una a una cola
3. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
4. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
5. **Añadir.** Abre el formulario para crear un elemento nuevo.
6. **Buscar.** Filtra la lista de la derecha mientras se escribe.

**Prueba.** Se probó el ciclo completo con un elemento de prueba: crear, verlo en la lista de la derecha, abrirlo y borrarlo (el borrado pide confirmar con **Sí**). Resultado: funciona.

## Colas

*Módulo `queues`, código de `tlaniaPBX/queues`.* Colas de llamadas con agentes, estrategia de timbrado, mensajes y límites.

![Colas](../img/ui/pbx-m-z/16-queues.png)

1. **Número de cola.** Use este número para llamar a la cola, o transferir llamantes a este número para ponerlos en cola.Los agentes marcarán este número seguido del símbolo '*' para iniciar sesión en la cola, y el mismo número pero seguido de dos símbolos '*' ('**') para cerrar…
2. **Nombre de la cola.** Asigne a esta cola un breve nombre para ayudarle a identificarla.
3. **Contraseña de la cola.** Puede pedir a los agentes que introduzcan una contraseña antes de que puedan iniciar sesión en esta cola.Este parámetro es opcional.La contraseña sólo es utilizada cuando se ingresa con el código heredado nrodecola*.
4. **Generar Hints de Dispositivo.** Si se marca esta opción, se crearán hints individuales para cada dispositivo SIP o IAX que pueda ser miembro de esta cola.
5. **Confirmar Llamada.** Si se selecciona, cualquier miembro de cola que esté en un número telefónico externo, o cualquier extensión que tenga Sígueme o Desvío habilitado será forzado a usar confirmación de llamada, dónde el miembro debe aceptar la llamada antes de que la misma le…
6. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
7. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
8. **Añadir.** Abre el formulario para crear un elemento nuevo.
9. **Buscar.** Filtra la lista de la derecha mientras se escribe.

El número de la cola y el nombre son obligatorios. Los agentes entran con `número*` y salen con `número**`.

**Prueba.** Se probó el ciclo completo con un elemento de prueba: crear, verlo en la lista de la derecha, abrirlo y borrarlo (el borrado pide confirmar con **Sí**). Resultado: funciona.

## Grabaciones del sistema

*Módulo `recordings`, código de `tlaniaPBX/recordings`.* Grabaciones del sistema: sube o graba mensajes propios para avisos y menús.

![Grabaciones del sistema](../img/ui/pbx-m-z/17-recordings.png)

1. **Origen de la grabación.** Elemento de la página.
2. **Grabar.** Elemento de la página.
3. **Pausar.** Elemento de la página.
4. **Detener.** Elemento de la página.

Tiene tres pestañas: grabar desde el navegador (necesita micrófono), grabar desde el teléfono y subir un archivo.

**Prueba.** Se abrió y se vieron las tres pestañas. La subida de un archivo no se pudo completar de principio a fin: el campo del nombre no está en la pestaña de subida.

**Falla registrada:** PBZ-005 (subida sin comprobar).

## Reinicio de Teléfonos

*Módulo `restart`, código de `tlaniaPBX/restart`.* Reinicia teléfonos de la lista mediante una notificación SIP.

![Reinicio de Teléfonos](../img/ui/pbx-m-z/18-restart.png)

1. **Lista de dispositivos.** Elemento de la página.
2. **Reiniciar Teléfonos.** Elemento de la página.

Envía una notificación SIP a los teléfonos elegidos; con el aviso de que cada fabricante la trata a su manera.

**Prueba.** Se abrió. No se pulsó **Reiniciar Teléfonos** porque la central de pruebas no tiene teléfonos.

**Falla registrada:** PBZ-004 (pantalla de carga larga).

## Grupos de extensiones

*Módulo `ringgroups`, código de `tlaniaPBX/ringgroups`.* Grupos de extensiones que suenan juntas o en secuencia, con tiempo y destino de falla.

![Grupos de extensiones](../img/ui/pbx-m-z/19-ringgroups.png)

1. **Número del grupo de extensiones.** El número al que los usuarios deberán llamar para contactar con este grupo de extensiones.
2. **Descripción del grupo de extensiones.** Indique una descripción para este grupo de extensiones.
3. **Estrategia de Timbrado.** Sonar todos: Hacer sonar todos los canales disponibles hasta que alguien conteste (opción por defecto).
4. **Tiempo Timbre (máximo 300 segundos).** Tiempo en segundos que sonarán los teléfonos. Este es el tiempo entre cada iteración de llamada a teléfonos, para todas las estrategias
5. **Lista de extensiones.** Lista de extensiones que sonarán, una por línea, o use el 'Selector rápido de extensiones' de más abajo.Puede incluir una extensión en un sistema remoto, o un número externo añadiendo el sufijo '#', por ejemplo, 2448089# marcaría el teléfono 2448089 por la…
6. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
7. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
8. **Añadir.** Abre el formulario para crear un elemento nuevo.
9. **Buscar.** Filtra la lista de la derecha mientras se escribe.

Si el número ya lo usa otro elemento, la página avisa «Esa extensión no está disponible». El destino es obligatorio.

**Prueba.** Se probó el ciclo completo con un elemento de prueba: crear, verlo en la lista de la derecha, abrirlo y borrarlo (el borrado pide confirmar con **Sí**). Resultado: funciona.

## Rutas salientes

*Módulo `routing`, código de `tlaniaPBX/core`.* Rutas salientes: qué patrones de marcado salen por qué troncal y con qué prefijos.

![Rutas salientes](../img/ui/pbx-m-z/20-routing.png)

1. **Nombre de Ruta.** Nombre de esta ruta. Debería ser usado para describir qué tipo de llamadas permite esta ruta (por ejemplo, 'locales' o 'larga-distancia')
2. **Identificador CID de Ruta.** CallerID opcional de la ruta. Si se configura, este valor sobreescribirá cualquier otro CID especificado excepto:CID de EMERGENCIA de extensión/dispositivo si la ruta se marca como EMERGENCIACID del troncal si el torncal se configura para forzar su propio…
3. **Contraseña de la ruta.** Opcional: una ruta puede solicitar a los usuarios una contraseña antes de permitir el progreso de las llamadas.
4. **Tipo de Ruta.** Opcional: Si marca Emergencia se utilizará el identificador de emergencia (si estuviera configurado).
5. **¿Música en espera?.** Puede elegir la clase de música en espera a usar. Por ejemplo, elija una clase apropiada para el país de destino que pueda contener anuncios en el idioma que corresponda.
6. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
7. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
8. **Añadir.** Abre el formulario para crear un elemento nuevo.
9. **Buscar.** Filtra la lista de la derecha mientras se escribe.

Una ruta saliente necesita al menos una troncal; los patrones de marcado se agregan con **+ Agregar Más**.

**Prueba.** Se probó el ciclo completo con un elemento de prueba: crear, verlo en la lista de la derecha, abrirlo y borrarlo (el borrado pide confirmar con **Sí**). Resultado: funciona. Para la prueba se usó una troncal PJSIP temporal.

## Establecer CallerID

*Módulo `setcid`, código de `tlaniaPBX/setcid`.* Establece o cambia el CallerID de una llamada en un punto de la ruta.

![Establecer CallerID](../img/ui/pbx-m-z/21-setcid.png)

1. **Descripción.** Un nombre descriptivo para esta instancia de CallerID.
2. **Nombre de Identificador.** El nombre de CallerID que desee cambiar. Si desea añadir al existente, no olvide incluir la variable correspondiente "${CALLERID(name)}". Si deja esto en blanco entonces el identifcador de nombre será vaciado.
3. **Número de Identificador.** El número de CallerID que desee cambiar. Si desea añadir al existente, no olvide incluir la variable correspondiente "${CALLERID(num)}". Si deja esto en blanco entonces el identifcador de nombre será vaciado.
4. **Otras Variables.** Puede configurar cualquier variable de canal, con cualquier nombre y valor, del mismo modo que usaría la aplicación Set() en el plan de marcado. Deben ser ingresadas como: [variable] = [valor] en los casilleros abajo.
5. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
6. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
7. **Añadir.** Abre el formulario para crear un elemento nuevo.
8. **Buscar.** Filtra la lista de la derecha mientras se escribe.

**Prueba.** Se probó el ciclo completo con un elemento de prueba: crear, verlo en la lista de la derecha, abrirlo y borrarlo (el borrado pide confirmar con **Sí**). Resultado: funciona.

## Configuración SIP

*Módulo `sipsettings`, código de `tlaniaPBX/sipsettings`.* Configuración de chan_sip (solo si el módulo está disponible).

![Configuración SIP](../img/ui/pbx-m-z/22-sipsettings.png)


chan_sip no está disponible en este Asterisk; la página lo avisa y remite a **Configuración PJSIP**.

**Prueba.** Se abrió: muestra el aviso y el enlace. No tiene formulario.

**Falla registrada:** PBZ-004 (pantalla de carga larga).

## CID Superfecta

*Módulo `superfecta`, código de `tlaniaPBX/superfecta`.* CID Superfecta: esquemas de consulta de nombre por número con varias fuentes.

![CID Superfecta](../img/ui/pbx-m-z/23-superfecta.png)

1. **Scheme Name.** Choose a name for this scheme. Duplicate names are not allowed.
2. **Lookup Timeout.** Specify a timeout in seconds for each source. If the source fails to return a result within the alloted time, the script will move on.
3. **Superfecta Processor.** These are the types of Superfecta Processors:MULTI: Multifecta, runs all sources at the same timeSINGLE: Runs all sources in specified order, like old superfecta
4. **Multifecta Timeout.** Specify a timeout in seconds defining how long multifecta will obey the source priority. After this timeout, the first source to respond with a CNAM will be taken, until 'Lookup Timeout' is reached.
5. **CID Prefix URL.** If you wish to prefix information on the caller id you can specify a url here where that prefix can be retrieved.The data will not be parsed in any way, and will be truncated to the first 10 characters.Example URL:…
6. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
7. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
8. **Añadir.** Abre el formulario para crear un elemento nuevo.
9. **Buscar.** Filtra la lista de la derecha mientras se escribe.

**Prueba.** Se probó el ciclo completo con un elemento de prueba: crear, verlo en la lista de la derecha, abrirlo y borrarlo (el borrado pide confirmar con **Sí**). Resultado: funciona.

## Condiciones horarias

*Módulo `timeconditions`, código de `tlaniaPBX/timeconditions`.* Condiciones horarias: dirigen la llamada según la hora, el día o la fecha.

![Condiciones horarias](../img/ui/pbx-m-z/24-timeconditions.png)

1. **Nombre de la condición horaria.** Asigne un breve nombre a esta condición horaria para ayudarle a identificarla.
2. **Grupo horario.** Seleccione un grupo horario creado en la sección 'Grupos horarios'. Las horas que coincidan se enviarán al destino seleccionado. Si no se selecciona ningún grupo, la llamada siempre irá al destino sin coincidencia.
3. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
4. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
5. **Añadir.** Abre el formulario para crear un elemento nuevo.
6. **Buscar.** Filtra la lista de la derecha mientras se escribe.

Necesita un grupo horario ya creado y dos destinos: si la hora coincide y si no coincide.

**Prueba.** Se probó el ciclo completo con un elemento de prueba: crear, verlo en la lista de la derecha, abrirlo y borrarlo (el borrado pide confirmar con **Sí**). Resultado: funciona. Se creó antes un grupo horario temporal.

## Grupos horarios

*Módulo `timegroups`, código de `tlaniaPBX/timeconditions`.* Grupos horarios reutilizables por las condiciones horarias.

![Grupos horarios](../img/ui/pbx-m-z/25-timegroups.png)

1. **Descripción.** Este valor será mostrado como el nombre del grupo horario.
2. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
3. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
4. **Añadir.** Abre el formulario para crear un elemento nuevo.
5. **Buscar.** Filtra la lista de la derecha mientras se escribe.

**Prueba.** Se probó el ciclo completo con un elemento de prueba: crear, verlo en la lista de la derecha, abrirlo y borrarlo (el borrado pide confirmar con **Sí**). Resultado: funciona.

## Balanceo de troncal

*Módulo `trunkbalance`, código de `tlaniaPBX/trunkbalance`.* Balanceo de troncales: reparte las llamadas salientes entre varias líneas.

![Balanceo de troncal](../img/ui/pbx-m-z/26-trunkbalance.png)

1. **Balanceo de Troncal.** Si se selecciona, esta troncal está deshabilitada y no permitirá llamadas independientemente de las reglas que siguen
2. **Descripción de Troncal.** Ingrese una descripción para esta troncal balanceada.
3. **Destino de Troncal.** Seleccione la línea troncal de destino
4. **Grupo Horario.** La línea troncal solo está activa durante las horas especificadas en el grupo de tiempo seleccionado.
5. **Regla de Coincidencia.** Ingrese el patrón de coincidencia de SQL que se aplicará al CDR para calcular sus reglas en esta troncal, separe las reglas múltiples con comas. Se insertará como WHERE dst LIKE 'su patrón'.
6. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
7. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
8. **Añadir.** Abre el formulario para crear un elemento nuevo.
9. **Buscar.** Filtra la lista de la derecha mientras se escribe.

Necesita una troncal ya creada como destino.

**Prueba.** Se probó el ciclo completo con un elemento de prueba: crear, verlo en la lista de la derecha, abrirlo y borrarlo (el borrado pide confirmar con **Sí**). Resultado: funciona. Se usó una troncal PJSIP temporal.

## Líneas troncales

*Módulo `trunks`, código de `tlaniaPBX/core`.* Líneas troncales hacia proveedores y otras centrales (PJSIP, IAX, DAHDI, personalizadas).

![Líneas troncales](../img/ui/pbx-m-z/27-trunks.png)

1. **Añadir.** Abre el formulario para crear un elemento nuevo.
2. **Añadir línea troncal PJSIP.** Elemento de la página.
3. **Añadir línea troncal DAHDI.** Elemento de la página.
4. **Añadir línea troncal IAX2.** Elemento de la página.

Para una troncal PJSIP hay que rellenar el nombre de la troncal y también el campo del nombre interno; si queda vacío, la página avisa «Nombre de línea troncal no válido». Al guardar recomienda definir un CallerID saliente.

**Prueba.** Se creó una troncal PJSIP (sin servidor, sin registro), se vio en la lista y se borró: funciona. Las pruebas no registran ninguna troncal con un proveedor real.

## Texto al habla

*Módulo `tts`, código de `tlaniaPBX/tts`.* Texto a voz: genera mensajes hablados a partir de un texto.

![Texto al habla](../img/ui/pbx-m-z/28-tts.png)

1. **Descripción.** El nombre descriptivo de esta instancia de texto a voz. Por ejemplo, "nuevo nombre aquí"
2. **Motor.** El motor de texto al habla a usar para este registro
3. **Texto.** El texto real que va a pronunciar el motor. Puede utilizar variables de canal con el formato %{variable}.
4. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
5. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
6. **Añadir.** Abre el formulario para crear un elemento nuevo.
7. **Buscar.** Filtra la lista de la derecha mientras se escribe.

**Prueba.** Se probó el ciclo completo con un elemento de prueba: crear, verlo en la lista de la derecha, abrirlo y borrarlo (el borrado pide confirmar con **Sí**). Resultado: funciona.

## Motores de texto al habla

*Módulo `ttsadmin`, código de `tlaniaPBX/tts`.* Motores de texto a voz y sus claves.

![Motores de texto al habla](../img/ui/pbx-m-z/29-ttsadmin.png)

1. **Descripción.** Nombre descriptivo para este motor de texto al habla, por ejemplo "nuevo nombre"
2. **Motor.** El motor de texto al habla a usar para este registro
3. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
4. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
5. **Añadir.** Abre el formulario para crear un elemento nuevo.
6. **Buscar.** Filtra la lista de la derecha mientras se escribe.

**Prueba.** Se probó el ciclo completo con un elemento de prueba: crear, verlo en la lista de la derecha, abrirlo y borrarlo (el borrado pide confirmar con **Sí**). Resultado: funciona.

## Correo de Voz Masivo

*Módulo `vmblast`, código de `tlaniaPBX/vmblast`.* Grupos de difusión de correo de voz: un mensaje a varios buzones.

![Correo de Voz Masivo](../img/ui/pbx-m-z/30-vmblast.png)

1. **Número.** El número que los usuarios marcarán para enviar correo de voz masivo a este grupo
2. **Descripción.** Porvea un título descriptivo para este grupo de correo de voz
3. **Etiqueta de Audio.** Anunciar este mensaje al llamador para confirmar el grupo.
4. **Clave opcional.** Opcionalmente puede utilizar una clave de autenticación antes de dar acceso a este grupo.
5. **Lista de buzones de voz.** Elija buzones de voz a agregar a este grupo.
6. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
7. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
8. **Añadir.** Abre el formulario para crear un elemento nuevo.
9. **Buscar.** Filtra la lista de la derecha mientras se escribe.

Para guardar un grupo hay que elegir al menos un buzón: sin ellos la página avisa «Por favor elija al menos una extensión».

**Prueba.** Se abrió y se comprobó la validación. No se pudo probar el ciclo completo porque la central de pruebas no tiene extensiones con buzón.

## Administración de Buzones de Voz

*Módulo `voicemail`, código de `tlaniaPBX/voicemail`.* Administración global del correo de voz: zonas horarias, límites y correo de aviso.

![Administración de Buzones de Voz](../img/ui/pbx-m-z/31-voicemail.png)

1. **Cantidad de Mensajes.** Total ( Mensajes en buzón de entrada / en otras carpetas )
2. **Nombres Grabados.** Cantidad de saludos grabados
3. **Saludos de No Disponible.** Cantidad de saludos de no disponible grabados
4. **Saludos de Ocupado.** Cantidad de saludos de ocupado grabados
5. **Saludos Temporales.** Cantidad de saludos temporales grabados
6. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
7. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
8. **Añadir.** Abre el formulario para crear un elemento nuevo.
9. **Buscar.** Filtra la lista de la derecha mientras se escribe.

Las casillas **Eliminar** borran mensajes y saludos de todos los buzones al guardar: no las marque si no quiere borrarlos.

**Prueba.** Solo se abrió y se revisó. No se guardó para no tocar buzones.

## Detección de contraseñas débiles

*Módulo `weakpasswords`, código de `tlaniaPBX/weakpasswords`.* Detecta extensiones con contraseñas débiles.

![Detección de contraseñas débiles](../img/ui/pbx-m-z/32-weakpasswords.png)

1. **Tabla de resultados.** Elemento de la página.

Revisa las extensiones y señala las que usan contraseñas débiles.

**Prueba.** Se abrió: tarda unos segundos en mostrar el resultado y muestra «No se detectaron contraseñas débiles».

**Falla registrada:** PBZ-004 (pantalla de carga larga).

## Escribir en Queue Log

*Módulo `writequeuelog`, código de `tlaniaPBX/writequeuelog`.* Escribe eventos personalizados en el registro de colas.

![Escribir en Queue Log](../img/ui/pbx-m-z/33-writequeuelog.png)

1. **Descripción.** El nombre descriptivo para esta instancia de Escribir en Queue Log. Por ejemplo 'Encuesta'
2. **Uniqueid.** El campo uniqueid en la entrada de queue_log
3. **Cola.** El campo cola en la entrada de queue_log
4. **Agente.** El campo agente en la entrada de queue_log
5. **Evento.** El campo evento en la entrada de queue_log
6. **Enviar.** Guarda el formulario. Los cambios quedan pendientes hasta pulsar **Aplicar Cambios** en la barra superior.
7. **Restaurar.** Devuelve los campos a los valores con los que se abrió la página.
8. **Añadir.** Abre el formulario para crear un elemento nuevo.
9. **Buscar.** Filtra la lista de la derecha mientras se escribe.

**Prueba.** Se probó el ciclo completo con un elemento de prueba: crear, verlo en la lista de la derecha, abrirlo y borrarlo (el borrado pide confirmar con **Sí**). Resultado: funciona.

## Problemas conocidos de esta sección

- **PBZ-001.** El panel de la derecha tapa parte del formulario en pantallas de 1366 píxeles.
- **PBZ-002.** Las páginas piden iconos y fuentes a internet (Font Awesome y Google Fonts).
- **PBZ-003.** Un mensaje de Administración de módulos aparece en inglés.
- **PBZ-004.** Algunas páginas muestran una pantalla de carga de varios segundos.
- **PBZ-005.** No se pudo comprobar la subida de grabaciones.
- **PBZ-006.** Erratas en algunos textos de ayuda.
- **PBZ-007.** El aviso de nombre de troncal no dice qué campo falta.

El detalle, con la causa y la reparación propuesta, está en `ui/fallas/pbx-m-z.md`; los resultados de las pruebas, en `ui/pruebas/pbx-m-z.md`.
