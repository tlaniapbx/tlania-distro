<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# El PBX: llamadas que entran

Este capítulo explica qué pasa cuando un cliente llama a la empresa y cómo decidir a dónde llega
esa llamada: a recepción, a un menú de voz, a una fila de espera o a un buzón.

## El camino de una llamada entrante

Toda llamada que entra sigue el mismo camino, paso a paso:

```text
Compañía telefónica
      │
      ▼
Troncal  (la conexión de la central con la compañía telefónica)
      │
      ▼
Ruta entrante  (decide qué hacer según el número al que llamaron)
      │
      ▼
Condición horaria  (opcional: ¿estamos en horario de oficina?)
      │                         │
   sí, abierto               no, cerrado
      │                         │
      ▼                         ▼
IVR (menú de voz)          Anuncio o buzón de voz
      │
      ├── 1 ▶ Grupo de timbrado de ventas
      ├── 2 ▶ Cola de soporte
      └── 0 ▶ Extensión de recepción
```

En cada pantalla de este capítulo verá un campo de **destino**.

> **¿Qué es un destino?** Es el lugar al que se envía la llamada en el siguiente paso: una extensión
> (un teléfono de la oficina), un IVR, un grupo de timbrado, una cola, un anuncio, un buzón de voz o
> colgar. Se elige en una lista: primero el tipo (por ejemplo **IVR**) y después cuál de ellos. Al
> lado de cada tipo aparece **Añadir nuevo …**, que abre la pantalla para crear uno en ese momento.

Palabras que verá a menudo:

- **DID o número entrante:** el número de teléfono que marcó el cliente para llamar a la empresa.
  Una empresa puede tener varios (uno para ventas, otro para soporte).
- **CallerID o identificador de llamante:** el número (y a veces el nombre) de quien llama, el que se
  ve en la pantalla del teléfono.
- **DTMF:** los tonos que suenan cuando el cliente pulsa las teclas de su teléfono. El IVR los usa
  para saber qué opción eligió.

### Paso a paso: horario de oficina con menú de voz

Ejemplo: la empresa atiende de lunes a viernes, de 9:00 a 18:00. En ese horario se escucha un menú
«Para ventas marque 1…». Fuera de ese horario se escucha un mensaje de «estamos cerrados».

1. **Grabe los mensajes.** En **Grabaciones del sistema** cree dos grabaciones: el menú («Bienvenido.
   Para ventas marque 1, para soporte marque 2, para recepción marque 0») y el aviso de cerrado.
   Vea [Grabaciones del sistema](#grabaciones-del-sistema).
2. **Cree el grupo de timbrado de recepción.** En **Grupos de extensiones** cree, por ejemplo, el
   grupo «Recepción» con los teléfonos de recepción. Pulse **Enviar**.
3. **Cree el menú de voz.** En **IVR** cree «Menú principal», elija la grabación del menú en
   **Anuncio** y, en las entradas, ponga `1` → grupo de ventas, `2` → cola o grupo de soporte,
   `0` → grupo «Recepción». Pulse **Enviar**.
4. **Cree el grupo horario.** En **Grupos horarios** cree «Horario de oficina» con hora de inicio
   09:00, hora de fin 18:00, día de la semana de inicio lunes y de fin viernes. Deje los días del
   mes y los meses vacíos («-»), así vale para todo el año. Pulse **Enviar**.
5. **Cree la condición horaria.** En **Condiciones horarias** cree «Abierto o cerrado», elija el
   grupo «Horario de oficina», ponga como **Destino si la hora coincide** el IVR «Menú principal» y
   como **Destino si la hora no coincide** un anuncio con el aviso de cerrado (o un buzón de voz).
   Pulse **Enviar**.
6. **Cree la ruta entrante.** En **Rutas entrantes** cree «Línea principal». Escriba el número
   entrante en **Número DID**, o déjelo vacío si es la única línea. En **Establecer destino** elija
   **Condiciones horarias** › «Abierto o cerrado». Pulse **Enviar**.
7. Pulse **Aplicar cambios** en la barra superior. Hasta ese momento, nada de lo anterior se usa.
8. Haga una llamada de prueba desde un celular, dentro y fuera del horario.

> **Importante.** Cada vez que guarde algo en el PBX con **Enviar**, aparece el botón
> **Aplicar cambios** en la barra superior. Si no lo pulsa, la central sigue funcionando con la
> configuración anterior.

## Rutas entrantes

**Para qué sirve.** La ruta entrante decide a dónde va una llamada según el número que marcó el
cliente. Por ejemplo, si la empresa tiene un número para ventas y otro para soporte, cada uno tiene su
ruta: el de ventas suena en el grupo de ventas y el de soporte entra a una cola. Sin ruta entrante,
la central no sabe qué hacer con la llamada.

**Dónde está.** PBX › Configuración PBX › Conectividad › Rutas entrantes.

### Paso a paso: enviar la línea principal a la condición horaria

1. Pulse **Añadir** (panel de la derecha).
2. En **Descripción** escriba «Línea principal».
3. En **Número DID** escriba el número entrante que le dio su proveedor, o déjelo vacío para que la
   ruta acepte cualquier llamada.
4. En **Establecer destino** elija **Condiciones horarias** y luego su condición.
5. Pulse **Enviar** y después **Aplicar cambios**.

### Las opciones de la pantalla

![Rutas entrantes, parte 1](img/pbx/did-01.png)

1. **Descripción.** Un nombre para reconocer la ruta, por ejemplo «Línea ventas».
2. **Número DID.** El número entrante que esta ruta atiende, tal como lo envía la troncal. Si lo deja
   vacío, la ruta atiende llamadas con cualquier número o sin número. También acepta un patrón para un
   rango de números (por ejemplo `_2[345]X`); eso normalmente lo configura el técnico.
3. **Número de Identificador CID.** Sirve para dar un trato especial a quien llama desde un número
   concreto (su CallerID). Vacío significa «cualquier llamante», que es lo habitual. También acepta las
   palabras Private, Blocked, Unknown, Restricted, Anonymous y Unavailable para atrapar llamadas sin
   número visible, si el proveedor las envía así.
4. **Ruta Prioritaria por CID.** Solo afecta a rutas que tienen CallerID pero no DID. Si se activa,
   las llamadas de ese CallerID usan esta ruta aunque exista otra ruta para el número marcado. Lo
   normal es que gane la ruta del número marcado. Normalmente se deja como está.
5. **Alert Info.** Permite un timbre distinto en algunos teléfonos SIP para las llamadas de esta ruta.
   Normalmente se deja vacío.
6. **Prefijo Identificador de Nombre.** Texto que se agrega delante del nombre de quien llama. Si
   escribe «Ventas:», la recepcionista verá «Ventas:Juan Pérez» y sabrá por qué línea entró. Útil si
   tiene varias líneas.
7. **Música en espera.** La música que escucha quien llama por esta ruta cuando lo ponen en espera.
   Normalmente se deja la predeterminada.
8. **Señalizar TIMBRE.** Algunos proveedores necesitan recibir la señal de «timbrando» antes de que se
   conteste. Actívelo solo si las llamadas que van directo a un teléfono funcionan, pero las que van a
   un IVR no conectan. Normalmente se deja como está.
9. **Pausa antes de contestar.** Segundos que la central espera antes de atender. Sirve cuando hay un
   fax o una alarma conectados en paralelo a la misma línea y deben poder tomarla primero. Normalmente
   se deja vacío.
10. **Gestor de privacidad.** Si la llamada llega sin número, pide a quien llama que marque su número
    de teléfono. Normalmente se deja en «No».
11. **Fuente.** Una fuente de búsqueda de nombres: la central busca el nombre de quien llama a partir
    de su número. Las fuentes se crean en [Fuentes de identificador de llamante](#fuentes-de-identificador-de-llamante).
    Normalmente se deja en «Ninguna».
12. **Idioma.** El idioma de los mensajes del sistema para las llamadas de esta ruta. Normalmente se
    deja vacío (idioma por omisión de la central).

![Rutas entrantes, parte 2](img/pbx/did-02.png)

1. **Habilitar Superfecta CID.** Activa la búsqueda del nombre de quien llama con CID Superfecta.
   Vea [CID Superfecta](#cid-superfecta). Normalmente se deja apagado.
2. **Esquema.** Qué esquema de Superfecta usar; los esquemas se configuran en CID Superfecta. Solo
   importa si activó la opción anterior.
3. **Detectar Fax.** Indica si la central debe escuchar si la llamada es un fax. «No»: todas las
   llamadas van al destino de abajo (use esto si la línea es solo de voz o solo de fax). «Si»:
   separa los faxes y los envía a un destino de fax; el resto va al destino normal. «Legado» es para
   rutas de fax antiguas; no lo use en rutas nuevas. Lo habitual es «No».
4. **Grabación de LLamadas.** Si las llamadas de esta ruta se graban. «Permitir» respeta lo que digan
   después la extensión, la cola o el grupo; es el valor habitual. También puede grabar al contestar,
   grabar desde el primer momento (incluye timbre, música y anuncios) o no grabar nunca.
5. **Establecer destino.** A dónde va la llamada: extensión, IVR, condición horaria, grupo, cola,
   etc. Es el campo más importante de la ruta.

## IVR (menú de voz)

**Para qué sirve.** El IVR es el menú de voz que atiende la llamada y ofrece opciones: «Para ventas
marque 1, para soporte marque 2». Así el cliente llega solo al área correcta y la recepción recibe
menos llamadas que transferir.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › IVR.

### Paso a paso: menú «Para ventas marque 1…»

1. Antes, grabe el mensaje del menú en **Grabaciones del sistema**.
2. Pulse **Añadir**. En **Nombre** escriba «Menú principal».
3. En **Anuncio** elija la grabación del menú.
4. En **Destino Inválido** y **Destino Tiempo Excedido** elija el grupo de recepción, para que nadie
   se quede sin atender si se equivoca o no marca nada.
5. En **Entradas del IVR** escriba `1` y elija el grupo de ventas; añada `2` con soporte y `0` con
   recepción.
6. Pulse **Enviar** y después **Aplicar cambios**.

### Las opciones de la pantalla

![IVR (menú de voz), parte 1](img/pbx/ivr-01.png)

1. **Nombre.** El nombre del menú, por ejemplo «Menú principal».
2. **Descripción.** Una nota para recordar para qué es este menú.
3. **Anuncio.** La grabación que se reproduce al entrar al menú, con las opciones.
4. **Marcado Directo.** Si está activado, quien llama puede marcar directamente el número de una
   extensión durante el menú. «Deshabilitado» impide marcar extensiones; actívelo solo si quiere que
   los clientes marquen extensiones que ya conocen.
5. **Tiempo de espera.** Segundos que el menú espera a que el cliente pulse una tecla. Lo habitual es
   10.
6. **Reintentos Inválidos.** Cuántas veces se deja intentar de nuevo si el cliente pulsa una opción
   que no existe. Lo habitual es 3.
7. **Grabación de reintento inválido.** Mensaje que se reproduce cuando la opción no existe, antes de
   volver a intentarlo. Normalmente se deja «Por defecto».
8. **Repetir Anuncio por opción Inválida.** Si se activa, tras el mensaje de opción inválida se repite
   el menú completo. Recomendado.
9. **Retornar por opción Inválida.** Si este menú se llegó desde otro menú (un menú «padre»), vuelve
   a ese menú en lugar de ir al destino inválido. Puede dar resultados raros si hay varios menús en
   cadena. Normalmente se deja apagado.
10. **Grabación opción inválida.** Mensaje que se reproduce antes de enviar al cliente al destino
    alternativo, cuando se agotaron los intentos o marcó 0. Normalmente se deja «Por defecto».
11. **Destino Inválido.** A dónde va la llamada cuando se agotan los intentos con opciones inválidas.
    Conviene poner recepción.
12. **Reintentos Tiempo Excedido.** Cuántas veces se vuelve a intentar si el cliente no pulsa nada.
    Lo habitual es 3.
13. **Grabación Reintento por Tiempo Excedido.** Mensaje que se reproduce cuando el cliente no marcó
    nada, antes de volver a intentarlo. Normalmente se deja «Por defecto».
14. **Repetir Anuncio por tiempo excedido.** Si se activa, tras ese mensaje se repite el menú
    completo. Recomendado.
15. **Retornar por tiempo excedido.** Igual que el punto 9, pero cuando el cliente no marca nada.
    Normalmente se deja apagado.
16. **Grabación por Tiempo Excedido.** Mensaje que se reproduce antes de enviar al cliente al destino
    alternativo porque no marcó nada. Normalmente se deja «Por defecto».
17. **Destino Tiempo Excedido.** A dónde va la llamada si el cliente nunca marca. Conviene poner
    recepción: muchas personas mayores esperan a que las atiendan sin marcar.
18. **Retornar al IVR luego de Buzón de Voz.** Si se activa, después de dejar un mensaje en un buzón,
    el cliente vuelve a este menú. Normalmente se deja apagado.

![IVR (menú de voz), parte 2](img/pbx/ivr-02.png)

1. **Entradas del IVR.** Cada fila es una opción del menú. En «dígitos presionados» escriba la tecla
   (por ejemplo `1`). En la lista elija el destino de esa tecla. El interruptor **Retorno** hace que la
   opción vuelva al menú padre, si se llegó desde otro menú. El campo «palabra hablada» solo aparece si
   la central tiene reconocimiento de voz: permite que el cliente diga una palabra en lugar de pulsar
   la tecla. El botón rojo borra la fila.

## Anuncios

**Para qué sirve.** Un anuncio reproduce un mensaje y después envía la llamada a otro destino. Por
ejemplo: «Gracias por llamar. Esta llamada puede ser grabada», y luego pasa al menú. También sirve para
el aviso de «estamos cerrados» fuera de horario.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Anuncios.

### Paso a paso: aviso de cerrado

1. Grabe el aviso en **Grabaciones del sistema**.
2. Pulse **Añadir**. En **Descripción** escriba «Aviso cerrado».
3. En **Grabación** elija el aviso.
4. En **Destino tras la reproducción** elija un buzón de voz, o **Terminar llamada** › **Colgar**.
5. Pulse **Enviar** y después **Aplicar cambios**.

### Las opciones de la pantalla

![Anuncios, parte 1](img/pbx/announcement-01.png)

1. **Descripción.** El nombre del anuncio, por ejemplo «Aviso cerrado».
2. **Grabación.** El mensaje que se reproduce. Las grabaciones se crean en
   [Grabaciones del sistema](#grabaciones-del-sistema).
3. **Repetir.** Una tecla que el cliente puede pulsar para escuchar el mensaje otra vez. Si la elige,
   hay una breve pausa al final del mensaje. Normalmente se deja «Deshabilitar».
4. **Permitir saltar.** Si está en «Sí», el cliente puede pulsar una tecla para no escuchar el mensaje
   completo. Útil para clientes frecuentes.
5. **Volver al IVR.** Si el anuncio se llegó desde un IVR y esto está en «Sí», la llamada vuelve a
   ese IVR en lugar de ir al destino de abajo. Úselo solo cuando lo necesite; si no, deje «No».
6. **No contestar canal.** Si está en «Sí», el mensaje se reproduce sin contestar la llamada primero
   (cuando la línea lo permite). Con «No», la central contesta y espera un segundo antes del mensaje.
   Normalmente se deja «No».
7. **Idioma.** Sección **Texto a Voz**: el idioma de la voz automática que lee el texto del punto 8.
   Elija el de su texto, por ejemplo español.
8. **Texto.** Sección **Texto a Voz**: escriba aquí el mensaje y la central lo lee con voz automática,
   sin necesidad de grabarlo. Use esto o una grabación.
9. **Destino tras la reproducción.** A dónde va la llamada cuando termina el mensaje.

## Grabaciones del sistema

**Para qué sirve.** Aquí se guardan los mensajes de voz que usa la central: el saludo del menú, el
aviso de cerrado, el mensaje de espera. Luego se eligen en el IVR, los anuncios, las colas, etc.

**Dónde está.** PBX › Configuración PBX › Administración › Grabaciones del sistema.

### Paso a paso: subir un mensaje grabado

1. Pulse **Añadir** (panel de la derecha).
2. Elija la pestaña **Subir grabación** y seleccione el archivo de audio de su computadora.
3. Dé un nombre claro, por ejemplo «Menú principal», y guarde con **Enviar**.
4. Pulse **Aplicar cambios**.

### Las opciones de la pantalla

![Grabaciones del sistema, parte 1](img/pbx/recordings-01.png)

Esta pantalla no tiene campos numerados. Tiene tres pestañas, que son tres formas de crear la
grabación: **Grabar desde el navegador** (con el micrófono de la computadora, usando **Grabar**,
**Pausar** y **Detener**), **Grabar desde el teléfono** (la central llama a una extensión y usted
dice el mensaje) y **Subir grabación** (un archivo de audio ya grabado, por ejemplo por un locutor).

> **Consejo.** Grabe en un lugar silencioso y hable despacio. Diga las opciones en el mismo orden en
> que las configuró en el IVR.

## Música en espera

**Para qué sirve.** Es lo que escucha el cliente cuando lo ponen en espera o mientras espera en una
cola. Puede tener varias categorías: por ejemplo, música tranquila para la línea general y una
categoría con anuncios de promociones para la cola de ventas.

**Dónde está.** PBX › Configuración PBX › Configuración › Música en espera.

### Paso a paso: crear una categoría con sus propios audios

1. Pulse **Añadir**.
2. En **Nombre de la categoría** escriba, por ejemplo, «promociones».
3. Pulse **Enviar**. Después suba los archivos de audio a la categoría.
4. Elija la categoría en la ruta entrante o en la cola que la va a usar y pulse **Aplicar cambios**.

### Las opciones de la pantalla

![Música en espera, parte 1](img/pbx/music-01.png)

1. **Nombre de la categoría.** El nombre de un grupo de audios de espera. Sirve para usar músicas o
   anuncios distintos en distintas colas o líneas. Use un nombre corto y sin espacios.

## Grupos horarios

**Para qué sirve.** Un grupo horario describe un horario: «lunes a viernes de 9:00 a 18:00», o «25 de
diciembre». Por sí solo no hace nada; lo usa la condición horaria para decidir a dónde va la llamada.

> **¿Qué es un grupo horario?** Es la respuesta a la pregunta «¿cuándo estamos abiertos?». Puede
> tener varias filas, por ejemplo una para lunes a viernes y otra para el sábado por la mañana.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Grupos horarios.

### Paso a paso: horario de lunes a viernes de 9 a 18

1. Pulse **Añadir**. En **Descripción** escriba «Horario de oficina».
2. En **Hora de inicio** elija 09 : 00 y en **Hora de fin** 18 : 00.
3. En **Día de la semana de inicio** elija lunes y en **Día de la semana de fin** viernes.
4. Deje con «-» los días del mes y los meses: así vale todos los meses.
5. Pulse **Enviar** y después **Aplicar cambios**.

### Las opciones de la pantalla

![Grupos horarios, parte 1](img/pbx/timegroups-01.png)

1. **Descripción.** El nombre del grupo horario, el que verá después en la condición horaria.
2. **Nombre.** Sección **Nueva hora**: un nombre opcional para esta fila de horario, por ejemplo
   «Semana».
3. **Hora de inicio.** Hora y minuto en que empieza el horario.
4. **Hora de fin.** Hora y minuto en que termina el horario.
5. **Día de la semana de inicio.** Primer día de la semana del horario, por ejemplo lunes.
6. **Día de la semana de fin.** Último día de la semana del horario, por ejemplo viernes.
7. **Día del mes de inicio.** Primer día del mes, si el horario es para fechas concretas (por ejemplo
   un feriado). Con «-» vale cualquier día.
8. **Día del mes de fin.** Último día del mes de esas fechas. Con «-» vale cualquier día.
9. **Mes de inicio.** Primer mes del horario. Con «-» vale cualquier mes.
10. **Mes de fin.** Último mes del horario. Con «-» vale cualquier mes.

> **Consejo.** Para los feriados, cree otro grupo horario (por ejemplo «Feriados» con día y mes) y una
> condición horaria propia que se revise antes que la del horario de oficina.

## Condiciones horarias

**Para qué sirve.** La condición horaria mira el reloj y envía la llamada por un camino u otro: en
horario de oficina, al menú de voz; fuera de horario, al aviso de cerrado o al buzón.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Condiciones horarias.

### Paso a paso: abierto o cerrado

1. Pulse **Añadir**. En **Nombre de la condición horaria** escriba «Abierto o cerrado».
2. En **Grupo horario** elija «Horario de oficina».
3. En **Destino si la hora coincide** elija **IVR** › «Menú principal».
4. En **Destino si la hora no coincide** elija **Anuncios** › «Aviso cerrado».
5. Pulse **Enviar** y después **Aplicar cambios**.
6. En la ruta entrante, elija esta condición como destino.

### Las opciones de la pantalla

![Condiciones horarias, parte 1](img/pbx/timeconditions-01.png)

1. **Nombre de la condición horaria.** Un nombre corto para reconocerla, por ejemplo «Abierto o
   cerrado».
2. **Grupo horario.** El horario que se revisa, creado en [Grupos horarios](#grupos-horarios). Si no
   elige ninguno, la llamada siempre va al destino «si la hora no coincide».
3. **Destino si la hora coincide.** A dónde va la llamada dentro del horario (oficina abierta).
4. **Destino si la hora no coincide.** A dónde va la llamada fuera del horario (oficina cerrada).

## Control de flujo de llamadas (día/noche)

**Para qué sirve.** Es un interruptor manual para cambiar el destino de las llamadas, sin esperar al
reloj. Por ejemplo: la oficina cierra antes por una reunión; la recepcionista marca un código en su
teléfono y las llamadas pasan al aviso de cerrado. Cuando vuelve, marca el código otra vez y todo
vuelve a la normalidad.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Control de flujo de llamadas.

### Paso a paso: interruptor de «cerrado por imprevisto»

1. Pulse **Añadir**. Deje el **Indice de Control de Flujo de Llamada** que propone.
2. En **Descripción** escriba «Cierre manual».
3. En **Flujo Normal (Verde/BLF apagado)** elija la condición horaria de siempre.
4. En **Flujo Anulado (Rojo/BLF encendido)** elija el aviso de cerrado.
5. Pulse **Enviar** y **Aplicar cambios**.
6. En la ruta entrante, ponga este control como destino (en lugar de la condición horaria).

### Las opciones de la pantalla

![Control de flujo de llamadas (día/noche), parte 1](img/pbx/daynight-01.png)

1. **Indice de Control de Flujo de Llamada.** Hay 10 interruptores posibles, del 0 al 9. Cada uno se
   enciende o apaga con su propio código de función (un código que se marca desde un teléfono).
   Normalmente se deja el número que propone.
2. **Descripción.** Un nombre para el interruptor, por ejemplo «Cierre manual».
3. **Modo actual.** El estado del interruptor ahora: «Normal (Verde/BLF apagado)» o anulado. Al crear
   uno nuevo, es el estado inicial; lo habitual es «Normal».
4. **Grabación para modo normal.** Mensaje que se escucha al pasar a modo normal (luz verde o tecla
   apagada). Normalmente se deja «Por defecto».
5. **Grabación para modo de anulación.** Mensaje que se escucha al pasar a modo anulado (luz roja o
   tecla encendida). Normalmente se deja «Por defecto».
6. **Contraseña opcional.** Si escribe una, se pedirá antes de cambiar el interruptor. Si la deja en
   blanco, cualquiera que conozca el código puede cambiarlo. Recomendado poner una.
7. **Flujo Normal (Verde/BLF apagado).** A dónde van las llamadas cuando el interruptor está en modo
   normal. Lo habitual es la condición horaria o el menú de siempre.
8. **Flujo Anulado (Rojo/BLF encendido).** A dónde van las llamadas cuando el interruptor está
   activado. Lo habitual es el aviso de cerrado o un buzón.

> **¿Qué es BLF?** Es la luz de una tecla del teléfono que se enciende o se apaga según un estado. Si
> su teléfono tiene una tecla programada para este interruptor, verá en ella si está activado.

## Grupos de timbrado

**Para qué sirve.** Un grupo de timbrado hace sonar varios teléfonos a la vez (o uno tras otro) con un
solo número. Por ejemplo, el grupo «Recepción» hace sonar los dos teléfonos de la entrada; atiende el
primero que conteste. En la pantalla se llama **grupo de extensiones**.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Grupos de extensiones.

### Paso a paso: grupo de timbrado de recepción

1. Pulse **Añadir**.
2. En **Número del grupo de extensiones** acepte el número que propone o escriba uno libre.
3. En **Descripción del grupo de extensiones** escriba «Recepción».
4. En **Estrategia de Timbrado** deje «Sonar todos».
5. Con el **Selector rápido de extensiones** añada los teléfonos de recepción.
6. En **Destino si no hay respuesta** elija un buzón de voz.
7. Pulse **Enviar** y después **Aplicar cambios**.

### Las opciones de la pantalla

![Grupos de timbrado, parte 1](img/pbx/ringgroups-01.png)

1. **Número del grupo de extensiones.** El número que se marca para llamar al grupo, también desde
   dentro de la oficina.
2. **Descripción del grupo de extensiones.** Un nombre para reconocer el grupo, por ejemplo
   «Recepción».
3. **Estrategia de Timbrado.** Cómo suenan los teléfonos. «Sonar todos» (el habitual) hace sonar a
   todos hasta que uno conteste. «hunt» los hace sonar de uno en uno. «memoryhunt» suena el primero,
   luego el primero y el segundo, y así sumando. Las variantes terminadas en «-prim» funcionan igual,
   pero dependen del primer teléfono de la lista: si está ocupado o en «No molestar», no suenan los
   demás. «Primero disponible» hace sonar solo el primero libre. «Primero que no esté al teléfono» hace
   sonar el primero que no esté hablando.
4. **Tiempo Timbre (máximo 300 segundos).** Segundos que suenan los teléfonos antes de pasar al
   siguiente paso. Lo habitual es entre 20 y 30.
5. **Lista de extensiones.** Los teléfonos del grupo, uno por línea. También puede añadir un número
   externo con `#` al final (por ejemplo un celular), siempre que haya una ruta saliente para él.
6. **Selector rápido de extensiones.** Una lista para añadir extensiones al final de la lista anterior
   sin escribirlas.
7. **Anuncio.** Mensaje que escucha quien llama antes de que suenen los teléfonos. Normalmente se deja
   en «Ninguno».
8. **¿Reproducir música en espera.** Si lo elige, quien llama escucha música en lugar del tono de
   llamada mientras espera. Normalmente se deja «Timbrar».
9. **Prefijo de Identificador de Nombre.** Texto que se agrega delante del nombre de quien llama en los
   teléfonos del grupo. Con «Ventas:», se verá «Ventas:Juan Pérez».
10. **Información de alerta.** Timbre distinto en algunos teléfonos SIP. Normalmente se deja vacío.
11. **Ignorar Desvíos.** Si se marca, no se siguen los desvíos de llamada que tengan activados los
    miembros del grupo. Normalmente se deja apagado.
12. **Ignorar agentes ocupados.** Si se marca, un teléfono que ya está en una llamada se trata como
    ocupado y no recibe la nueva llamada. Útil para que no suene una segunda llamada a quien está
    hablando.
13. **Habilitar Captura de Llamada.** Si se marca, se puede contestar desde otro teléfono una llamada
    que suena en el grupo, usando el número del grupo. Normalmente se deja como está.
14. **Confirmar llamadas.** Para números externos (como un celular): la persona debe pulsar 1 antes de
    recibir la llamada, para que no la tome su buzón de voz. Solo funciona con «Sonar todos».
15. **Anuncio remoto.** Mensaje que escucha quien recibe la llamada cuando **Confirmar llamadas** está
    activo. Normalmente se deja «Por defecto».
16. **Anuncio Demasiado Tarde.** Mensaje que escucha quien pulsa 1 cuando otro ya contestó.
    Normalmente se deja «Por defecto».
17. **Modo.** Sección **Cambio de Identificador Externo**: qué número de origen se muestra cuando el
    grupo llama a un número externo. «Por defecto» envía el número de quien llama (si la troncal lo
    permite); las otras opciones envían un número fijo o el número que se marcó. Normalmente se deja
    «Por defecto».
18. **Valor de Identificador Fijo.** El número fijo que se usa con los modos de número fijo del punto
    17. Solo dígitos, con «+» opcional al inicio.

![Grupos de timbrado, parte 2](img/pbx/ringgroups-02.png)

1. **Grabar llamadas.** Si las llamadas de este grupo se graban siempre, nunca, o si la persona que
   contesta puede grabar a pedido. Si se deniega, tampoco se puede grabar con una tecla.
2. **Destino si no hay respuesta.** A dónde va la llamada si nadie contesta. Lo habitual es un buzón
   de voz o otro grupo.

## Colas

**Para qué sirve.** Una cola es una fila de espera. Cuando todas las personas que atienden están
ocupadas, el cliente espera escuchando música («Su llamada es importante para nosotros») y la central
le pasa la llamada al primero que se libere. Se usa en soporte, centros de atención o ventas con mucho
movimiento.

> **¿Qué es un agente?** Es la persona (o la extensión) que atiende las llamadas de una cola. Un agente
> fijo siempre recibe llamadas; un agente dinámico entra y sale de la cola cuando empieza o termina su
> turno.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Colas.

### Paso a paso: cola de soporte

1. Pulse **Añadir**. En **Número de cola** escriba un número libre y en **Nombre de la cola**
   «Soporte».
2. En **Agentes fijos** añada las extensiones del equipo de soporte.
3. En **Clase de música en espera** elija la música.
4. En **Tiempo máximo de espera** elija cuánto puede esperar un cliente, por ejemplo 5 minutos.
5. En **Destino en caso de fallo** elija un buzón de voz, para quien supere ese tiempo.
6. Pulse **Enviar** y después **Aplicar cambios**.

### Las opciones de la pantalla

![Colas, parte 1](img/pbx/queues-01.png)

1. **Número de cola.** El número que se marca para entrar a la cola o para transferir una llamada a
   ella. Los agentes marcan este número seguido de `*` para entrar a la cola y de `**` para salir.
2. **Nombre de la cola.** Un nombre corto para reconocerla, por ejemplo «Soporte».
3. **Contraseña de la cola.** Opcional: una clave que deben marcar los agentes para entrar a la cola
   con el método antiguo (número de cola y `*`). Normalmente se deja vacía.
4. **Generar Hints de Dispositivo.** Crea indicadores para teléfonos con teclas de luz (BLF), de modo
   que un botón permita entrar o salir de la cola. Actívelo solo si sus teléfonos lo usan.
5. **Confirmar Llamada.** Si se activa, los agentes que reciben la llamada en un número externo o con
   desvío deben aceptarla antes de conectarse. Normalmente se deja apagado.
6. **Anuncio de Confirmación de Llamada.** Mensaje que escucha el agente cuando debe confirmar la
   llamada. Normalmente se deja por omisión.
7. **Prefijo del nombre del CID.** Texto delante del nombre de quien llama en el teléfono del agente.
   Con «Ventas», se verá «Ventas: Juan Pérez».
8. **Prefijo de tiempo de espera.** Agrega al nombre de quien llama los minutos que esperó en la cola,
   para que el agente lo sepa al contestar.
9. **Información de alerta.** Timbre distinto en algunos teléfonos SIP. Normalmente se deja vacío.
10. **Restringir Agentes Dinámicos.** Si se activa, solo pueden entrar a la cola las extensiones que
    están en la lista de miembros dinámicos; el resto es rechazado.
11. **Restricciones de Agente.** Cómo llama la cola a la extensión del agente. «Llamar como se ha
    marcado» respeta el «sígueme» y los desvíos de la extensión. Normalmente se deja como está.
12. **Estrategia de Timbrado.** Cómo elige la cola a qué agente llamar. «Sonar todos» (el habitual)
    llama a todos los libres. Otras: al que hace más tiempo no contesta, al que menos llamadas atendió,
    al azar, por turnos recordando el último, o en el orden de la lista.
13. **Autorelleno.** Si hay varios agentes libres, envía una llamada a cada uno a la vez, en lugar de
    atender a los clientes de uno en uno. Recomendado activado.
14. **Saltear Agentes Ocupados.** Con «Sí», un agente que ya está hablando no recibe otra llamada de la
    cola. Las opciones con «ringinuse = no» limitan al agente a una sola llamada de cola; tienen efectos
    secundarios en las transferencias, así que consulte al técnico antes de usarlas.
15. **Peso de Cola.** Prioridad de esta cola frente a otras que comparten agentes: la de más peso
    reparte sus llamadas primero. Normalmente se deja en 0.
16. **Clase de música en espera.** Lo que escucha el cliente mientras espera. «Timbrado de Agente»
    detiene la música mientras suena el teléfono de un agente; «Sólo Timbrado» hace escuchar solo
    timbre, sin música ni anuncios.
17. **Anuncio de entrada.** Mensaje que escucha el cliente antes de entrar a la cola, por ejemplo «Todos
    nuestros asesores están ocupados». No se reproduce si hay un agente libre.
18. **Grabación de llamadas.** Si se graban las llamadas que reciben los agentes.
19. **Modo de Grabación.** Si la grabación empieza al entrar a la cola («Incluir tiempo de espera») o
    al contestar el agente («Después de contestar»). Lo habitual es «Después de contestar».
20. **Ajuste de Volúmen Llamante.** Sube o baja el volumen de quien llama. Normalmente se deja como
    está.

![Colas, parte 2](img/pbx/queues-02.png)

1. **Ajuste de Volúmen Agente.** Sube o baja el volumen del agente. Normalmente se deja como está.
2. **Marcar llamada como atendida en otro sitio.** Si se activa, cuando otro agente contesta, la llamada
   no aparece como perdida en los teléfonos de los demás. Recomendado si los agentes se quejan de
   muchas llamadas perdidas en pantalla.
3. **Agentes fijos.** Las extensiones que siempre reciben llamadas de la cola, una por línea. No
   necesitan entrar ni salir. Opcionalmente, después de la extensión se puede poner una coma y una
   penalidad (un número que les da menos preferencia).
4. **Captura rápida de extensión.** Una lista para añadir extensiones al final de los agentes fijos.
5. **Miembros Dinámicos.** Extensiones que pueden entrar y salir de la cola cuando quieran. Estar en
   esta lista no las hace entrar solas: cada agente debe entrar marcando el código.
6. **Captura rápida de extensión.** Una lista para añadir extensiones al final de los miembros
   dinámicos.
7. **Tiempo máximo de espera.** Cuánto puede esperar un cliente en la cola antes de salir al destino en
   caso de fallo. 0 significa sin límite.
8. **Modo de Tiempo máximo.** «Estricto» saca al cliente justo al cumplirse el tiempo. «Tolerante»
   espera a que termine de sonar el teléfono del agente, si estaba sonando. Normalmente se deja como
   está.
9. **Tiempo de espera de agente.** Segundos que suena el teléfono de un agente antes de probar con otro.
   Lo habitual es 15 a 20.
10. **Reinicio de Tiempo de Espera de Agente.** Si está en «Si», el tiempo anterior vuelve a empezar
    cuando un agente rechaza la llamada. Normalmente se deja como está.
11. **Reintentar.** Segundos de pausa antes de volver a llamar a los agentes. «No reintentar» envía al
    cliente al destino en caso de fallo en cuanto un agente no contesta. Lo habitual es 5.
12. **Tiempo Wrap-up.** Segundos de descanso que tiene el agente después de cada llamada antes de
    recibir otra, para terminar sus notas. 0 es sin descanso.
13. **Demora Miembro.** Segundos de espera antes de conectar al cliente con el agente. Normalmente se
    deja en 0.
14. **Anuncio de agente.** Mensaje que escucha el agente antes de hablar con el cliente, por ejemplo
    «llamada de la cola de soporte». Útil si un agente atiende varias colas.
15. **Reportar Tiempo de Espera.** Con «Si», se le dice al agente cuánto esperó el cliente antes de
    conectarse.
16. **Pausa Automática.** Si un agente no contesta una llamada, se le pone en pausa (deja de recibir
    llamadas) en esta cola o en todas. Evita que las llamadas suenen en un puesto vacío.
17. **Pausa Automática cuando Ocupado.** Si está en «Sí», que el teléfono del agente dé ocupado
    también cuenta como llamada perdida y lo pone en pausa.

![Colas, parte 3](img/pbx/queues-03.png)

1. **Pausa Automática cuando No disponible.** Si está en «Sí», que el teléfono del agente no esté
   disponible (congestión) también lo pone en pausa.
2. **Demora Pausa Automática.** Segundos desde la última llamada atendida durante los cuales no se
   aplica la pausa automática. Por ejemplo, con 120, un agente que acaba de atender no se pausa si no
   contesta enseguida otra llamada.
3. **Llamantes máximos.** Cuántos clientes pueden esperar en la cola a la vez. 0 es sin límite.
4. **Entrar si la cola está vacía.** Si se acepta a un cliente en la cola cuando no hay agentes que
   puedan atender. «Sí» siempre lo acepta; «No» lo envía al destino en caso de fallo si todos los
   agentes están en pausa o no disponibles; «Estricto», «Ultra Estricto» y «Tolerante» son variantes
   más o menos exigentes. Normalmente se deja como está.
5. **Salir si la cola está vacía.** Si se saca de la cola a los clientes que ya esperan cuando no queda
   nadie para atender. «No» nunca los saca antes del tiempo máximo. Normalmente se deja como está.
6. **Límite de Penalidad de Miembros.** Si la cola tiene pocos agentes (este número o menos), se
   ignoran las penalidades y todos reciben llamadas por igual. Normalmente se deja como está.
7. **Frecuencia.** Cada cuántos segundos se le dice al cliente su posición en la cola y el tiempo
   estimado. 0 lo desactiva.
8. **Anunciar posición.** Si se le dice al cliente qué lugar ocupa en la fila («Usted es el número
   3»).
9. **Anunciar tiempo de espera estimado.** Si se le dice cuánto falta, aproximadamente: «Sí», «No» o
   «Sólo una vez». No se anuncia si es menos de un minuto.
10. **Menú de salida IVR.** Un IVR que se ofrece mientras el cliente espera, por ejemplo «Si prefiere
    dejar un mensaje, marque 1». Debe tener solo opciones de una tecla.
11. **Frecuencia de repetición.** Cada cuántos segundos se reproduce ese menú. 0 lo desactiva.
12. **Eventos al Llamar.** Genera avisos internos para programas de monitoreo o informes de la cola.
    Normalmente se deja como está.
13. **Eventos de Miembro de Cola.** Genera avisos internos sobre el estado de los agentes, para
    programas de monitoreo. Normalmente se deja como está.
14. **Nivel de Servicio.** Segundos que se usan para las estadísticas: cuántas llamadas se atendieron
    dentro de ese tiempo. Por ejemplo, 60.

![Colas, parte 4](img/pbx/queues-04.png)

1. **Filtro Regex de Agente.** Una regla técnica que limita qué números pueden ser agentes. La propia
   ayuda advierte que, si no sabe usarla, la deje en blanco. Normalmente se deja vacío.
2. **Destino en caso de fallo.** A dónde va el cliente si supera el tiempo máximo de espera o no puede
   entrar a la cola. Lo habitual es un buzón de voz.
3. **Destino de continuación de Cola.** Sección del mismo nombre: a dónde va la llamada cuando termina
   la conversación con el agente y este cuelga primero (por ejemplo, a una encuesta). Normalmente se
   deja sin elegir.
4. **Ejecución.** Sección **Resetear Estadísticas de Cola**: cada cuánto se ponen en cero las
   estadísticas de la cola: nunca, cada hora, diariamente (medianoche), semanalmente, mensualmente,
   anualmente, en cada reinicio o en un horario personalizado. «Nunca» es el valor por omisión.

## Prioridades de cola

**Para qué sirve.** Da preferencia a ciertas llamadas dentro de una cola. Por ejemplo, las llamadas
que entran por la línea de clientes preferentes se atienden antes que las demás, aunque hayan llegado
después.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Prioridades de Cola.

### Paso a paso: clientes preferentes primero

1. Pulse **Añadir**. En **Descripción** escriba «Preferentes».
2. En **Prioridad** elija un número mayor que 0, por ejemplo 5.
3. En **Destino** elija la cola de soporte.
4. Pulse **Enviar** y **Aplicar cambios**. En la ruta entrante de la línea preferente, elija como
   destino **Prioridades de Cola** › «Preferentes».

### Las opciones de la pantalla

![Prioridades de cola, parte 1](img/pbx/queueprio-01.png)

1. **Descripción.** Un nombre para esta prioridad, por ejemplo «Preferentes».
2. **Prioridad.** El nivel de preferencia que tendrá la llamada al entrar a la cola. Cuanto más alto,
   antes se atiende.
3. **Destino.** La cola (u otro destino) al que se envía la llamada con esa prioridad.

## Directorio

**Para qué sirve.** El directorio permite que quien llama busque a una persona por su nombre con las
teclas del teléfono, sin saber su extensión. Por ejemplo: «Marque las primeras letras del apellido de
la persona».

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Directorio.

### Paso a paso: directorio de la empresa

1. Pulse **Añadir**. En **Nombre** escriba «Directorio general».
2. Con **Añadir nueva entrada** agregue a cada persona.
3. Pulse **Enviar** y **Aplicar cambios**.
4. En el IVR, añada una opción (por ejemplo `9`) con destino **Directorio** › «Directorio general».

### Las opciones de la pantalla

![Directorio, parte 1](img/pbx/directory-01.png)

1. **Nombre.** El nombre del directorio.
2. **Descripción.** Una nota sobre este directorio.
3. **Prefijo de CallerID.** Texto que se agrega delante del nombre de quien llama cuando lo transfiere
   el directorio. Normalmente se deja vacío.
4. **Alert Info.** Timbre distinto en algunos teléfonos SIP para llamadas que llegan desde el
   directorio. Normalmente se deja vacío.
5. **Anuncio.** El saludo que se reproduce al entrar al directorio. Normalmente se deja «Por defecto».
6. **Reintentos opción inválida.** Cuántas veces se deja intentar de nuevo si lo marcado no coincide
   con nadie. Lo habitual es 2.
7. **Grabación reintento opción inválida.** Mensaje que se reproduce cuando no hay coincidencia, antes
   de pedir que lo intente otra vez. Normalmente se deja «Por defecto».
8. **Grabación opción inválida.** Mensaje que se reproduce antes de enviar la llamada al destino
   alternativo (marcó 0 o se agotaron los intentos). Normalmente se deja «Por defecto».
9. **Destino opción inválida.** A dónde va la llamada en ese caso. Conviene poner recepción.
10. **Retornar al IVR.** Si la llamada vino desde un IVR con «volver al IVR», regresa a ese menú en
    lugar de ir al destino inválido.
11. **Anunciar extensión.** Si se activa, se dice el número de extensión antes de transferir. Así el
    cliente lo aprende para la próxima vez.
12. **Directorio por defecto.** Lo convierte en el directorio principal de la central, y sus entradas
    aparecen en la pantalla de cada extensión. Solo uno puede serlo.
13. **Añadir nueva entrada.** Sección **Entradas de Directorio**: agrega una persona al directorio,
    con su nombre, cómo se anuncia su nombre y el número que se marca.

## Rutas dinámicas

**Para qué sirve.** Una ruta dinámica decide el destino consultando una base de datos. Por ejemplo, el
cliente marca su número de cliente y, según lo que diga el sistema de la empresa, la llamada va a su
ejecutivo. Su configuración la hace normalmente el técnico, porque necesita una consulta a una base de
datos.

**Dónde está.** PBX › Configuración PBX › Otros › Rutas Dinámicas.

### Paso a paso: preparar una ruta dinámica con el técnico

1. Pulse **Añadir** y escriba un **Nombre**.
2. Si el cliente debe marcar un dato, active **Capturar dígitos DTMF** y elija el **Anuncio** que se lo
   pide.
3. Pida al técnico que complete **Tipo de origen** y la consulta.
4. Elija el **Destino predeterminado** y los destinos según el valor encontrado.
5. Pulse **Enviar** y **Aplicar cambios**.

### Las opciones de la pantalla

![Rutas dinámicas, parte 1](img/pbx/dynroute-01.png)

1. **Nombre.** El nombre de la ruta dinámica.
2. **Capturar dígitos DTMF.** Si se activa, la central recoge lo que marca quien llama (por ejemplo, su
   número de cliente) y lo usa en la consulta.
3. **Tiempo a esperar.** Segundos máximos que se espera a que el cliente marque.
4. **Variable de entrada.** Opcional y técnico: un nombre para guardar lo marcado y usarlo después.
   Normalmente se deja vacío.
5. **Variable del resultado.** Opcional y técnico: un nombre para guardar el resultado de la consulta.
   Normalmente se deja vacío.
6. **Anuncio.** Mensaje que se reproduce, por ejemplo «Marque su número de cliente».
7. **Tipo de origen.** Dónde se hace la consulta: una base de datos MySQL o una conexión ODBC. Lo
   configura el técnico.
8. **Destino predeterminado.** Sección **Destinos Opcionales**: a dónde va la llamada si la consulta
   no da un valor que coincida con alguna fila.
9. **Destino según valor encontrado.** Sección **Destinos Opcionales**: a la izquierda se escribe un
   valor que puede devolver la consulta y a la derecha el destino para ese valor. El botón rojo borra
   la fila.

## Idiomas

**Para qué sirve.** Cambia el idioma de los mensajes del sistema para una llamada. Por ejemplo, en un
hotel, la opción «For English press 2» envía la llamada a un paso de idioma inglés y luego al menú en
inglés.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Idiomas.

### Paso a paso: menú en inglés

1. Pulse **Añadir**. En **Descripción** escriba «Inglés».
2. En **Código de idioma** escriba `en`.
3. En **Destino** elija el IVR en inglés.
4. Pulse **Enviar** y **Aplicar cambios**. En el IVR principal, ponga una opción con destino
   **Idiomas** › «Inglés».

### Las opciones de la pantalla

![Idiomas, parte 1](img/pbx/languages-01.png)

1. **Descripción.** Un nombre para este cambio de idioma, por ejemplo «IVR principal en francés».
2. **Código de idioma.** El código corto del idioma, por ejemplo `fr` para francés o `de` para alemán.
   Los mensajes de ese idioma deben estar instalados en la central.
3. **Destino.** A dónde va la llamada después de cambiar el idioma.

## Lista de bloqueo

**Para qué sirve.** Impide que ciertos números lleguen a la empresa, por ejemplo un número que llama
para molestar o para vender. También puede bloquear las llamadas que llegan con el número oculto.

**Dónde está.** PBX › Configuración PBX › Administración › Lista de bloqueo.

### Paso a paso: bloquear un número molesto

1. En **Número/CallerID** escriba el número tal como aparece en la pantalla del teléfono.
2. En **Descripción** escriba el motivo, por ejemplo «Llamadas de venta».
3. Pulse **Enviar** y después **Aplicar cambios**.

### Las opciones de la pantalla

![Lista de bloqueo, parte 1](img/pbx/blacklist-01.png)

1. **Bloquear Caller ID Desconocidos.** Si se marca, también se bloquean las llamadas con número oculto
   o desconocido. Cuidado: algunos clientes legítimos llaman con número oculto.
2. **Número/CallerID.** El número que se quiere bloquear.
3. **Descripción.** Una nota para recordar por qué se bloqueó.

## Fuentes de identificador de llamante

**Para qué sirve.** Permite que el teléfono muestre el nombre de quien llama, buscándolo por su
número en una agenda o en un servicio. Por ejemplo, si un cliente frecuente está en la agenda interna,
la recepcionista ve su nombre antes de contestar.

**Dónde está.** PBX › Configuración PBX › Administración › Fuentes de CallerID.

### Paso a paso: usar la agenda interna

1. Pulse **Añadir**. En **Descripción de la fuente** escriba «Agenda interna».
2. En **Tipo de fuente** elija «Internal».
3. Pulse **Enviar**.
4. En la ruta entrante, en **Fuente**, elija «Agenda interna». Pulse **Enviar** y **Aplicar cambios**.

### Las opciones de la pantalla

![Fuentes de identificador de llamante, parte 1](img/pbx/cidlookup-01.png)

1. **Descripción de la fuente.** Un nombre para esta fuente.
2. **Tipo de fuente.** Dónde se busca el nombre: «Internal» (la agenda interna de Tlania), OpenCNAM
   (un servicio en internet), ENUM, HTTP (una dirección web de su sistema), o una base de datos MySQL.
   Lo más simple es «Internal»; las demás las configura el técnico.
3. **Variable a definir.** Dónde se guarda el resultado: en el nombre de quien llama (lo habitual) o en
   un campo del registro de llamadas.
4. **Cachear resultados.** Si se guarda el nombre encontrado para no buscarlo cada vez. Sobrescribe lo
   guardado antes. No afecta a la fuente interna. Normalmente se deja como está.

## CID Superfecta

**Para qué sirve.** Es un buscador de nombres más completo: consulta varias fuentes a la vez (agendas,
servicios de internet, sistemas de clientes) para mostrar quién llama, y puede marcar llamadas de spam.
Muchas fuentes son de otros países. Esta pantalla está en inglés.

**Dónde está.** PBX › Configuración PBX › Administración › CID Superfecta.

### Paso a paso: crear un esquema básico

1. Pulse **Añadir**. En **Scheme Name** escriba un nombre.
2. En **Sources** pase a «Enabled» las fuentes que quiera usar (por ejemplo, la agenda de Asterisk).
3. Pulse **Enviar** y **Aplicar cambios**.
4. En la ruta entrante, active **Habilitar Superfecta CID** y elija el esquema.

### Las opciones de la pantalla

![CID Superfecta, parte 1](img/pbx/superfecta-01.png)

1. **Scheme Name.** El nombre del esquema (un conjunto de fuentes y reglas). No puede repetirse.
2. **Lookup Timeout.** Segundos máximos que se espera a cada fuente. Si no responde a tiempo, se pasa a
   la siguiente. Normalmente se deja como está.
3. **Superfecta Processor.** «MULTI» consulta todas las fuentes al mismo tiempo; «SINGLE» las consulta
   una por una, en orden. Normalmente se deja como está.
4. **Multifecta Timeout.** Con «MULTI», segundos durante los cuales se respeta el orden de las fuentes.
   Pasado ese tiempo, se toma la primera que responda. Normalmente se deja como está.
5. **CID Prefix URL.** Una dirección web opcional de la que se obtiene un texto para poner delante del
   nombre (máximo 10 caracteres). Normalmente se deja vacío.

![CID Superfecta, parte 2](img/pbx/superfecta-02.png)

1. **Sources.** La lista de fuentes donde buscar el nombre. Cada una se activa con «Enabled» o se
   apaga con «Disabled», y se ordena arrastrándola. La primera, «Abandon lookup», pone un nombre fijo
   y detiene la búsqueda. «Asterisk Phonebook» y «Superfecta Cache» son agendas internas y muy
   rápidas. Las fuentes con nombre de país (AU, UK, DE, SE…) solo sirven para ese país, y varias
   requieren cuenta en un servicio externo. Las que empiezan con «Send to» no buscan: envían el aviso
   de la llamada a otro sistema. Deje apagado lo que no use.

![CID Superfecta, parte 3](img/pbx/superfecta-03.png)

1. **DID Rules.** Para qué números entrantes se usa este esquema. Vacío significa todos. Normalmente se
   deja vacío.
2. **CID Rules.** Reglas para ajustar el número de quien llama antes de buscarlo (quitar o agregar un
   prefijo, como el código de país). Vacío significa cualquier número. Lo configura el técnico.
3. **SPAM Text.** Texto que se agrega delante del nombre cuando la llamada se detecta como spam, por
   ejemplo «SPAM».
4. **SPAM Text Substituted.** Si se activa, el texto anterior reemplaza el nombre por completo en lugar
   de ir delante.
5. **Enable SPAM Interception.** Si se activa, las llamadas de spam se pueden desviar o cortar.
6. **Phone Number.** Sección **Phone number lookup test**: escriba un número y pulse **Debug** para
   probar el esquema.
7. **Test all CID schemes.** Si se activa, la prueba usa todos los esquemas; si no, se detiene en el
   primero que encuentre un resultado.
8. **Debug Level.** Cuánto detalle muestra la prueba. Normalmente se deja «INFO».

## Establecer identificador de llamante

**Para qué sirve.** Cambia el nombre o el número de quien llama en mitad del camino de la llamada.
Por ejemplo, todas las llamadas que vienen del menú de ventas pueden mostrar «VENTAS» delante del
nombre, para que el vendedor sepa de dónde vienen.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Establecer CallerID.

### Paso a paso: marcar las llamadas de ventas

1. Pulse **Añadir**. En **Descripción** escriba «Marca ventas».
2. En **Nombre de Identificador** escriba `VENTAS ${CALLERID(name)}` (el texto `${CALLERID(name)}`
   conserva el nombre original).
3. Deje **Número de Identificador** como está.
4. En **Destino** elija el grupo de ventas.
5. Pulse **Enviar** y **Aplicar cambios**. En el IVR, la opción 1 debe ir a **Establecer identificador
   de llamante** › «Marca ventas».

### Las opciones de la pantalla

![Establecer identificador de llamante, parte 1](img/pbx/setcid-01.png)

1. **Descripción.** Un nombre para este cambio, por ejemplo «Marca ventas».
2. **Nombre de Identificador.** El nombre que se mostrará. Para conservar el nombre original y agregar
   texto, incluya `${CALLERID(name)}`. Si lo deja en blanco, el nombre queda vacío.
3. **Número de Identificador.** El número que se mostrará. Para conservar el original, incluya
   `${CALLERID(num)}`, como viene por omisión. Si lo deja en blanco, queda vacío.
4. **Otras Variables.** Para el técnico: permite guardar otros datos en la llamada, con la forma
   nombre = valor. Las filas vacías se borran al guardar. Normalmente se deja vacío.
5. **Añadir Variable.** Sección **Opciones generales**: botón que agrega otra fila de **Otras
   Variables**.
6. **Destino.** A dónde va la llamada después del cambio.

## Resumen

- La llamada entra por la **troncal**, la **ruta entrante** decide a dónde va según el número marcado,
  y desde ahí pasa por los destinos que usted elija.
- Para un horario de oficina: **Grupo horario** (cuándo estamos abiertos) → **Condición horaria**
  (abierto o cerrado) → **IVR** o **anuncio**.
- El **IVR** ofrece opciones con teclas; el **grupo de timbrado** hace sonar varios teléfonos; la
  **cola** pone al cliente en fila hasta que un agente se libere.
- Los mensajes se crean en **Grabaciones del sistema** o con texto a voz en **Anuncios**.
- El **Control de flujo de llamadas** es un interruptor manual para cerrar por un imprevisto.
- Con **Lista de bloqueo** se rechazan números molestos; con las fuentes de identificador se ve el
  nombre de quien llama.
- Siempre: **Enviar** para guardar y, al final, **Aplicar cambios** en la barra superior.
