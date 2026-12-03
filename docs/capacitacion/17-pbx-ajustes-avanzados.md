<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# El PBX: ajustes avanzados

> **Importante.** Los ajustes de este capítulo cambian **cómo funciona toda la central**, no una sola
> extensión. Un valor equivocado puede dejar a toda la oficina sin llamadas. Cámbielos **solo con el
> soporte técnico** y después de hacer una copia de seguridad. Este capítulo le sirve para saber qué
> hace cada pantalla y reconocerla si el técnico le pide entrar.

Casi todas estas pantallas son **solo para el técnico**. Las únicas de uso diario para personal de
oficina son **Base de datos de clientes** e **Inventario**, al final del capítulo.

Recuerde: tras guardar cualquier cambio en el PBX hay que pulsar **Aplicar cambios** en la barra
superior para que la central lo use.

## Configuración avanzada

**Para qué sirve.** Es la lista de ajustes internos de la central: cientos de valores que controlan el
funcionamiento del sistema (rutas de archivos, opciones del servidor web interno, avisos, etc.).
Solo para el técnico.

**Dónde está.** PBX › Configuración PBX › Configuración › Configuración avanzada.

### Las opciones de la pantalla

![Configuración avanzada, parte 1](img/pbx/advancedsettings-01.png)

La página muestra:

- Arriba, un aviso **IMPORTANTE**: algunos ajustes pueden dejar el sistema inoperable y se recomienda
  respaldar la configuración antes de cambiar nada.
- Un cuadro **Buscar** para encontrar un ajuste por su nombre.
- Los ajustes agrupados por secciones (por ejemplo **Detalle de configuraciones avanzadas** y **Mini
  servidor HTTP de Asterisk**). Cada uno tiene su ayuda «?» y un valor: un interruptor
  **Verdadero**/**Falso** o un cuadro de texto.
- Un cambio se aplica pulsando el ícono que aparece a la derecha del valor. El botón **Refrescar
  Página** vuelve a cargar la lista.

Hay ajustes de «solo lectura» que no se ven ni se pueden cambiar salvo que el técnico active
**Mostrar configuraciones de sólo lectura** y **Anular configuraciones de sólo lectura**. Normalmente
se dejan en **Falso**.

## Configuración PJSIP

**Para qué sirve.** Define cómo la central se comunica por internet o por la red con los teléfonos IP y
con las troncales (las conexiones con la compañía telefónica). Se usa, por ejemplo, cuando la central
está detrás del router de la oficina y las llamadas se oyen de un solo lado. Solo para el técnico.

> **¿Qué es…?** **PJSIP** es la forma en que la central habla con los teléfonos IP y con los
> proveedores de telefonía por internet. **NAT** es el mecanismo del router que hace que muchos
> equipos de la oficina salgan a internet con una sola dirección.

**Dónde está.** PBX › Configuración PBX › Configuración › Configuración PJSIP.

### Las opciones de la pantalla

![Configuración PJSIP, parte 1](img/pbx/pjsipsettings-01.png)

1. **NAT.** Indica a la central si debe suponer que los equipos están detrás de un router con NAT
   (**Sí**) o seguir la regla estándar (**No**). Normalmente se deja como está.
2. **Configuración IP.** Dice si la central tiene una dirección pública propia (**IP Pública**) o está
   detrás de un router con dirección fija (**IP Estática**) o cambiante (**IP Dinámica**). El técnico
   elige según la conexión a internet de la oficina.
3. **IP Externa.** La dirección fija con la que la oficina se ve desde internet (del lado exterior del
   router), o un nombre de dominio. Solo se llena con **IP Estática** o **IP Dinámica**.
4. **Redes Locales.** Las redes internas de la oficina, en forma de dirección y máscara. Sirve para que
   la central distinga los equipos de adentro de los de afuera. Los renglones en blanco se borran al
   guardar.
5. **Configuración NAT (botones).** **Configuración Automática** intenta averiguar la dirección externa
   sola; solo funciona si el técnico definió un servidor de detección en Configuración avanzada (lo
   dice la nota de abajo). **Agregar Red Local** añade otro renglón de red local.
6. **Dirección IP de Enlace** (Transporte TCP/UDP). La dirección de la central en la que escucha las
   conexiones de teléfonos y proveedores. Se recomienda dejarla en blanco o como está (escucha en
   todas).
7. **Puerto de Enalce** (Transporte TCP/UDP). El «número de puerta» por el que escucha. El estándar es
   5060; en la mayoría de los casos no se cambia.
8. **Dirección IP de Enlace** (Transporte TLS). Igual que el número 6, pero para las conexiones
   cifradas (TLS). Se recomienda dejarla como está.
9. **Puerto de Enalce** (Transporte TLS). El puerto de las conexiones cifradas. Debe ser distinto del
   número 7; el habitual es 5061.
10. **Certificado.** El archivo de certificado que se usa para cifrar las conexiones TLS. Normalmente se
    deja como está.
11. **Método.** La versión del cifrado de las conexiones TLS. Normalmente se deja como está.

![Configuración PJSIP, parte 2](img/pbx/pjsipsettings-02.png)

1. **Códecs.** Los códecs (formas de comprimir la voz) que la central acepta. Los marcados quedan
   activos; los demás se desactivan, salvo que se habiliten en un teléfono o troncal en particular.
   Se arrastran para cambiar el orden de preferencia. Normalmente se deja como está.

![Configuración PJSIP, parte 3](img/pbx/pjsipsettings-03.png)

1. **Permitir Invitados SIP.** Si está activado, la central acepta conexiones de equipos que no conoce.
   Si se desactiva, rechaza las llamadas anónimas. Puede ayudar al técnico a detectar una troncal mal
   configurada. Normalmente se deja como está.
2. **Permitir llamadas entrantes SIP anónimas.** Permite que llamadas de direcciones desconocidas entren
   a la central como llamadas externas. Aumenta el riesgo de seguridad; solo se activa si el técnico lo
   necesita (por ejemplo, para recibir llamadas marcando una dirección SIP).
3. **Idioma.** El idioma por omisión de los mensajes grabados en las llamadas.

> **Importante.** Un cambio equivocado en esta pantalla puede hacer que ningún teléfono se conecte.

## Configuración SIP

**Para qué sirve.** Era la pantalla del sistema SIP antiguo (chan_sip). En Tlania ese sistema no
existe, así que la página no se usa.

**Dónde está.** PBX › Configuración PBX › Configuración › Configuración SIP.

### Las opciones de la pantalla

![Configuración SIP, parte 1](img/pbx/sipsettings-01.png)

La página solo muestra un aviso: chan_sip no está disponible y esta configuración no se usa. Trae un
enlace a **Configuración PJSIP**, que es donde se configura SIP en Tlania.

## Configuración IAX

**Para qué sirve.** Ajusta IAX, un protocolo usado sobre todo para unir dos centrales Asterisk entre
sí (por ejemplo, la central de la oficina matriz con la de una sucursal). Si su oficina no lo usa, no
hay nada que cambiar. Solo para el técnico.

**Dónde está.** PBX › Configuración PBX › Configuración › Configuración IAX.

### Las opciones de la pantalla

![Configuración IAX, parte 1](img/pbx/iaxsettings-01.png)

1. **Códecs.** Los códecs (formas de comprimir la voz) permitidos en IAX. Los no marcados quedan
   desactivados salvo que se habiliten en un equipo o troncal. Se arrastran para ordenarlos.
2. **Prioridad de Codec.** Cómo se elige el códec en una llamada IAX que entra: dando preferencia al
   orden de la central (**host**), al de quien llama (**caller**), sin tener en cuenta preferencias
   (**disabled**) o aceptando solo el formato pedido (**regonly**). Normalmente se deja en **host**.
3. **Ancho de Banda.** Indica si se prefieren códecs para conexiones de capacidad **baja**, **media** o
   **alta**. Normalmente se deja en **no definido**.
4. **Soporte de Video.** Activa o desactiva el video en IAX. Normalmente **Deshabilitado**.
5. **Tiempos de Registro.** Mínimo y máximo de segundos que un equipo IAX puede pedir entre registros.
   Normalmente se deja como está.

![Configuración IAX, parte 2](img/pbx/iaxsettings-02.png)

1. **Jitter Buffer.** Una «reserva» que compensa los retrasos variables de la red en el audio que
   llega. Normalmente **Deshabilitado**; el técnico lo activa si la voz llega entrecortada.
2. **Idioma.** El idioma por omisión de los mensajes en un canal IAX.
3. **Dirección IP de Enlace.** La dirección en la que la central escucha las llamadas IAX. Se recomienda
   dejarla en blanco.
4. **Puerto de Enalce.** El puerto de las conexiones IAX. El estándar es 4569; no se cambia salvo que el
   técnico lo indique.
5. **Demorar Rechazos de Autenticación.** Si está en **Activar**, la central tarda en responder cuando
   alguien pone una contraseña errónea. Protege contra quien intenta adivinar contraseñas. Déjelo en
   **Activar**.
6. **Otras Configuraciones IAX.** Renglones **ajuste = valor** para opciones avanzadas que no están en
   el formulario. El sistema no revisa errores aquí. Los renglones vacíos se borran al guardar.
7. **Configuraciones Generales Avanzadas (Agregar Campo).** El botón **Agregar Campo** añade otro
   renglón a **Otras Configuraciones IAX**.

## Asterisk Manager

**Para qué sirve.** Ajusta la «puerta de control» de la central (AMI, Asterisk Manager Interface), que
usan otros programas para ver y manejar llamadas. Solo para el
técnico.

**Dónde está.** PBX › Configuración PBX › Configuración › Configuración Asterisk Manager.

### Las opciones de la pantalla

![Asterisk Manager, parte 1](img/pbx/managersettings-01.png)

1. **Web Habilitada.** Permite usar esta puerta de control también por web (http/https). Normalmente
   **no**.
2. **Mostrar Conexiones.** Si se activa, cada conexión a la puerta de control deja un aviso en la
   consola de la central. Normalmente **no**.
3. **Fechar Eventos.** Agrega la hora exacta a cada evento que la central informa. Normalmente **no**.
4. **Variables de Canal.** Lista, separada por comas, de datos extra de cada llamada que se envían en
   los eventos. Normalmente vacía.
5. **Otras configuraciones.** Renglones **Configuración** = **Valor** para opciones avanzadas. El
   sistema no revisa errores aquí; los renglones vacíos se ignoran al guardar.
6. **Opciones generales (Agregar Campo).** El botón **Agregar Campo** añade otro renglón a **Otras
   configuraciones**.

## Configuración de registros

**Para qué sirve.** Decide qué anota la central en sus archivos de registro (el «diario» donde apunta
lo que pasa). El técnico los usa para investigar fallas. Solo para el técnico.

**Dónde está.** PBX › Configuración PBX › Configuración › Configuración de archivos de registro.

### Las opciones de la pantalla

![Configuración de registros, parte 1](img/pbx/logfiles-settings-01.png)

1. **Formato de Fecha.** Cómo se escribe la fecha y hora de cada línea del registro. En blanco usa el
   formato año-mes-día hora:minuto:segundo. Normalmente se deja como está.
2. **Rotación de archivos.** Cómo se archivan los registros viejos: **Secuencial** (el más nuevo lleva
   el número más alto), **Rotación** (el más viejo lleva el número más alto; lo habitual) o **Marca de
   Tiempo** (con la fecha en el nombre). Normalmente **Rotación**.
3. **Adicionar Nombre de Host.** Agrega el nombre del equipo al nombre de los archivos de registro.
   Normalmente **No**.
4. **Registrar actividad de colas.** Anota en un archivo lo que pasa en las colas de llamadas. Normalmente se
   deja en **Sí**.
5. **Archivos de registro (console).** Lo que se muestra en la consola de la central. Cada columna dice
   si se anota ese tipo de mensaje (**Si**/**No**): **Depuración** (detalle técnico), **DTMF** (teclas
   que marcan quienes llaman), **Error**, **Fax**, **Noticia** (acciones como el registro de un
   teléfono o el fin de una llamada), **Verbose** (detalle de cada paso de la llamada), **Atención**
   (posibles problemas no graves) y **Seguridad** (intentos de acceso). El ícono rojo de **Eliminar**
   borra el renglón.
6. **Archivos de registro (full).** El registro completo; es el que se ve en **Registros de Asterisk**
   (capítulo de diagnóstico). Mismas columnas que el número 5.
7. **Archivos de registro (messages).** Registro con mensajes importantes, sin el detalle de cada
   llamada. Mismas columnas.
8. **Archivos de registro (security).** Registro de eventos de seguridad, como intentos de acceso con
   contraseña. Mismas columnas.
9. **Archivos de registro (nuevo renglón).** Renglón vacío para crear otro archivo de registro: se
   escribe su nombre en **ruta/nombre** y se eligen las columnas.

> **Consejo.** No desactive los registros **full** ni **security**: son los que el técnico necesita
> cuando hay que investigar un problema.

## Configuración PHPAGI

**Para qué sirve.** Ajusta PHPAGI, la herramienta con la que algunos programas internos de la central
toman decisiones durante una llamada. Solo para el técnico; normalmente no se toca.

**Dónde está.** PBX › Configuración PBX › Configuración › Configuración PHPAGI.

### Las opciones de la pantalla

![Configuración PHPAGI, parte 1](img/pbx/phpagiconf-01.png)

1. **Depurar.** Activa los mensajes de depuración (detalle técnico) de PHPAGI. Normalmente apagado.
2. **Manejador de errores.** Usa el manejador interno de errores de PHPAGI. Normalmente se deja como
   está.
3. **Correo de errores a.** Correo al que se envían los errores.
4. **Nombre del server.** Nombre de esta central.
5. **Directorio temporal.** Carpeta donde se guardan archivos temporales. Normalmente se deja como está.
6. **Ruta a text2wave.** Ubicación del programa que convierte texto en voz (Festival). Normalmente se
   deja como está.
7. **Servidor.** Servidor de la puerta de control (Asterisk Manager) al que se conecta PHPAGI.
8. **Puerto.** Puerto para conectarse a la puerta de control.
9. **Usuario.** Usuario para conectarse a la puerta de control.
10. **Contraseña.** Contraseña de ese usuario.
11. **Seleccione gestor.** Elige el usuario de la puerta de control que usará PHPAGI; llena los datos de
    arriba.
12. **SetUID.** Hace que los programas se ejecuten con los permisos de su dueño. Normalmente se deja
    como está.
13. **Ruta base.** Carpeta donde están los programas que usa PHPAGI. Normalmente se deja como está.

![Configuración PHPAGI, parte 2](img/pbx/phpagiconf-02.png)

1. **Ruta Swift.** Ubicación del programa de texto a voz Cepstral, si está instalado.
2. **Voz Cepstral.** La voz que usa ese programa.

## Inyección de plan de marcado

**Para qué sirve.** Permite al técnico agregar instrucciones propias al recorrido de las llamadas (el
**plan de marcado**: las reglas que siguen las llamadas dentro de la central) y luego enviar la llamada
a un destino. Solo para el técnico.

**Dónde está.** PBX › Configuración PBX › Otros › Inyección de dialplan.

### Las opciones de la pantalla

![Inyección de plan de marcado, parte 1](img/pbx/dialplaninjection-01.png)

1. **Descripción.** Nombre de esta inyección.
2. **Extensión.** Si se llena, se puede marcar ese número para llegar directo a esta inyección. Puede
   quedar en blanco o usar un patrón.
3. **Destino.** A dónde va la llamada al terminar: una extensión, una cola, un IVR, colgar, etc. Se
   elige primero el tipo y luego el elemento.

## Búsqueda DUNDi

**Para qué sirve.** DUNDi es un sistema para que varias centrales se pregunten entre sí quién tiene un
número. Esta pantalla consulta un número en esa red. Solo para el técnico.

**Dónde está.** PBX › Configuración PBX › Administración › Búsqueda DUNDi.

### Las opciones de la pantalla

![Búsqueda DUNDi, parte 1](img/pbx/dundicheck-01.png)

1. **Número a buscar.** Escriba el número y pulse **Buscar** para ver qué central de la red DUNDi lo
   atiende.

## QueueMetrics

**Para qué sirve.** QueueMetrics es un programa externo de informes de colas de llamadas. Esta pantalla
decide qué datos le entrega la central. Solo si su empresa usa ese programa.

**Dónde está.** PBX › Configuración PBX › Configuración › QueueMetrics.

### Las opciones de la pantalla

![QueueMetrics, parte 1](img/pbx/queuemetrics-01.png)

1. **Registrar selecciones de IVR.** Si se marca, las opciones que eligen quienes llaman en un IVR (el
   menú «marque 1 para…») se informan a QueueMetrics.

## Escribir en el registro de colas

**Para qué sirve.** Escribe una línea propia en el registro de colas cuando una llamada pasa por aquí, y
después la envía a un destino. Sirve, por ejemplo, para marcar en los informes que el cliente pasó por
una encuesta. Solo para el técnico.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Escribir en Queue Log.

### Las opciones de la pantalla

![Escribir en el registro de colas, parte 1](img/pbx/writequeuelog-01.png)

1. **Descripción.** Nombre para reconocer este elemento. Ejemplo: «Encuesta».
2. **Uniqueid.** El dato «uniqueid» (identificador de la llamada) de la línea que se escribe.
3. **Cola.** El dato «cola» de la línea que se escribe.
4. **Agente.** El dato «agente» de la línea que se escribe.
5. **Evento.** El dato «evento» de la línea que se escribe.
6. **Extra.** El resto de los datos, separados por la barra vertical «|».
7. **Destino:** A dónde va la llamada después de escribir la línea: se elige el tipo y luego el
   elemento.

## Base de datos de clientes

**Para qué sirve.** Una libreta simple para anotar los clientes a los que la empresa da servicio
telefónico: sus datos de contacto y el equipo que tienen. Es solo un registro; no cambia cómo se
hacen las llamadas.

**Dónde está.** PBX › Configuración PBX › Otros › BBDD de clientes.

### Las opciones de la pantalla

![Base de datos de clientes, parte 1](img/pbx/customerdb-01.png)

1. **Nombre.** Nombre de la empresa o la persona. Obligatorio.
2. **Dirección 1.** Primera línea de la dirección. Obligatorio.
3. **Dirección 2.** Segunda línea de la dirección, si hace falta.
4. **Ciudad.** Obligatorio.
5. **Provincia.** Obligatorio; se elige de la lista.
6. **CP.** Código postal. Obligatorio.
7. **Cuenta SIP.** La cuenta telefónica del cliente. Debe llenar esta o **Número DID**.
8. **Número DID.** El número del cliente. Debe llenar este o **Cuenta SIP**.
9. **Dispositivo.** El modelo de equipo del cliente.
10. **Número de serie.** Número de serie del equipo.
11. **Dirección IP.** La dirección de red del equipo.
12. **Cuenta.** Número de cuenta, para uso interno.
13. **e-mail.** Correo del cliente.
14. **Nombre de usuario.** Usuario de acceso al equipo.
15. **Contraseña.** Contraseña de acceso al equipo.
16. **Añadir cliente (botón).** El botón **Submit Changes** guarda el cliente.

## Inventario

**Para qué sirve.** Una libreta para anotar los teléfonos de la oficina: quién lo tiene, dónde está y
sus datos. Útil cuando alguien cambia de escritorio o se va de la empresa.

**Dónde está.** PBX › Configuración PBX › Otros › Inventory.

### Paso a paso: anotar un teléfono nuevo

1. Abra **Inventory**. Aparece el formulario **Añadir inventario**.
2. Llene al menos el empleado, la ubicación y el **N.º de extensión**.
3. Pulse **Guardar Cambios**.

### Las opciones de la pantalla

![Inventario, parte 1](img/pbx/inventorydb-01.png)

1. **N.º de empleado.** Número de empleado de quien usa el teléfono.
2. **Nombre del empleado.** El nombre de esa persona.
3. **Edificio.** Edificio donde está el teléfono.
4. **N.º de planta.** Piso donde está el teléfono.
5. **N.º de sala.** Sala donde está el teléfono.
6. **N.º de sección de la planta.** Sección del piso donde está el teléfono.
7. **N.º de cubículo.** Cubículo donde está el teléfono.
8. **N.º de escritorio.** Escritorio donde está el teléfono.
9. **N.º de extensión.** La extensión asignada al teléfono.
10. **Usuario del teléfono.** Usuario administrador del teléfono.
11. **Contraseña del teléfono.** Contraseña de administrador del teléfono.
12. **Dirección MAC.** El código único de red del teléfono (viene en la etiqueta del equipo).
13. **N.º de serie.** Número de serie del teléfono.
14. **Teléfono/dispositivo.** El modelo del teléfono.
15. **Fecha de entrega.** Fecha en que se entregó el teléfono.
16. **Dirección IP.** La dirección de red asignada, solo si el teléfono no la recibe automáticamente.
17. **Nombre del equipo PBX.** Nombre de la central a la que pertenece el teléfono.
18. **Información adicional.** Cualquier otra nota.
19. **Añadir inventario (botón).** El botón **Guardar Cambios** guarda el registro.

> **Consejo.** En Base de datos de clientes e Inventario se pueden guardar contraseñas de equipos. Dé
> acceso a estas pantallas solo a personas de confianza.

## Administración de módulos

**Para qué sirve.** Muestra los módulos (las partes) que forman la central, su versión y si están
habilitados. Solo para el técnico.

**Dónde está.** PBX › Configuración PBX › Administración › Administración de módulos.

### Las opciones de la pantalla

![Administración de módulos, parte 1](img/pbx/modules-01.png)

La página muestra:

- Un aviso si no hay un correo configurado para recibir avisos de actualizaciones, con un enlace para
  configurarlo.
- Un aviso de que las actualizaciones en línea están desactivadas: en Tlania los módulos se actualizan
  con el sistema, no desde esta página.
- El botón **Cargar módulos**.
- La lista de módulos por menú (**Administración**, etc.) con las columnas **Módulo**, **Versión**,
  **Editor** y su estado (**Habilitado**).
- Abajo a la derecha, los botones **Restaurar** y **Procesar**.

> **Importante.** No deshabilite ni desinstale módulos: otras pantallas dependen de ellos y la central
> puede dejar de funcionar.
