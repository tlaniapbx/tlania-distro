<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# El PBX: funciones para el día a día

Este capítulo reúne las funciones que el personal usa todos los días desde su teléfono: dejar una
llamada «estacionada», hablar por los altavoces de los teléfonos, armar una sala de conferencia,
desviar llamadas o recibir faxes por correo. También explica algunas pantallas avanzadas que casi
nunca se tocan, para que sepa qué son y las deje como están.

> **Importante.** Cada vez que guarde algo en el PBX con **Enviar**, el cambio todavía no está en
> uso. Pulse **Aplicar cambios** en la barra superior para que la central lo tome.

## Códigos de función

**Para qué sirve.** Un código de función es un número corto, casi siempre empezando con asterisco
(`*`), que se marca desde el teléfono para activar una función de la central. Por ejemplo, la
recepcionista sale a almorzar, marca `*78` y su teléfono deja de sonar (no molestar). Al volver
marca `*79` y todo vuelve a la normalidad. En esta pantalla se ve la lista completa de códigos, se
cambia el número de alguno o se apaga el que no se quiere usar.

**Dónde está.** PBX › Configuración PBX › Administración › Códigos de función.

### Los códigos más útiles para la oficina

Estos son los valores que trae la central de fábrica (pueden haber sido cambiados en su empresa;
compruébelo en esta misma pantalla).

| Para qué | Marque |
| --- | --- |
| Escuchar los mensajes de **su** buzón de voz | `*97` |
| Entrar a cualquier buzón de voz (pide el número del buzón) | `*98` |
| Dejar un mensaje directo en el buzón de otra persona | `*` + extensión (por ejemplo `*201`) |
| Desviar todas sus llamadas a otro número | `*72` |
| Quitar el desvío de todas las llamadas | `*73` |
| Desviar cuando su línea está ocupada / quitarlo | `*90` / `*91` |
| Desviar cuando usted no contesta / quitarlo | `*52` / `*53` |
| Activar / desactivar no molestar | `*78` / `*79` |
| Cambiar no molestar (si está activo lo apaga y al revés) | `*76` |
| Capturar una llamada que suena en otro teléfono de su grupo | `*8` |
| Capturar la llamada que suena en una extensión concreta | `**` + extensión |
| Estacionar una llamada (transferirla al lote de parqueo) | `70` |
| Recoger una llamada estacionada | el número de posición que anunció la central (`71`, `72`…) |
| Saber en qué estado está una sala de conferencia | `*87` |
| Durante una llamada: transferencia avisada / transferencia directa | `*2` / `##` |
| Durante una llamada: empezar o detener la grabación | `*1` |
| Escuchar la fecha y la hora | `*60` |
| Escuchar su propio número de extensión | `*65` |
| Probar el audio de su teléfono (prueba de eco) | `*43` |
| Directorio: buscar a un compañero por su nombre | `411` |

> **¿Qué es…?** **Capturar** una llamada es contestar desde su teléfono una llamada que está
> sonando en el teléfono de un compañero, sin levantarse de su lugar.

### Paso a paso: cambiar o apagar un código

1. Abra **Códigos de función**.
2. Busque la fila de la función (están agrupadas por tema: Buzón de voz, Desvío de llamada…).
3. Para usar otro número, apague el interruptor del medio (usar el código predeterminado) y escriba
   el número nuevo en la casilla.
4. Para que nadie pueda usar la función, pulse **Inactivo** en esa fila.
5. Pulse **Enviar** y después **Aplicar cambios**.

> **Consejo.** No repita un número que ya use una extensión u otro código. Si duda, deje el código
> predeterminado.

### Las opciones de la pantalla

Cada fila tiene tres controles: la casilla con el número que se marca, un interruptor que indica si
se usa el número predeterminado de fábrica (encendido) o uno propio (apagado), y los botones
**Activo** / **Inactivo** para habilitar o deshabilitar la función. Lo que sigue explica para qué
sirve cada código.

![Códigos de función, parte 1](img/pbx/featurecodeadmin-01.png)

1. **Bloquear un número.** Agrega un número a la lista de bloqueo (lista de números que la central
   rechaza). Código predeterminado `*30`. Normalmente se deja como está.
2. **Añadir a la lista de bloqueo el último número llamado.** Bloquea de inmediato el número que lo
   acaba de llamar; útil contra llamadas molestas. Código `*32`.
3. **Eliminar un número de la lista de bloqueo.** Quita un número de esa lista. Código `*31`.
4. **Desactivar Jefe Secretaria.** Apaga el filtro de jefe y secretaria (vea «Jefe y secretaria»
   más abajo): las llamadas vuelven a sonar directo al jefe. Código `*154`.
5. **Activar Jefe Secretaria.** Enciende ese filtro: las llamadas al jefe pasan primero por la
   secretaria. Código `*153`.
6. **Alternar Jefe Secretaria.** Si el filtro está encendido lo apaga, y al revés. Código `*152`.
7. **Activar todos los desvíos de llamada.** Desvía todas las llamadas de su extensión a otro número
   (desvío «siempre»). Código `*72`, seguido del número de destino.
8. **Desactivar todos los desvíos de llamada.** Quita el desvío «siempre». Código `*73`.
9. **Activar las instrucciones de desvío de llamada siempre.** Igual que el desvío «siempre», pero
   la central le va guiando con mensajes de voz para que marque el destino. Código `*720`.
10. **Desactivar las instrucciones de desvío de llamada siempre.** Quita el desvío «siempre» con la
    ayuda de mensajes de voz. Código `*74`.

![Códigos de función, parte 2](img/pbx/featurecodeadmin-02.png)

1. **Activar desvío de llamadas cuando está ocupado.** Desvía las llamadas a otro número solo cuando
   su línea está ocupada. Código `*90`.
2. **Desactivar desvío de llamadas cuando está ocupado.** Quita ese desvío. Código `*91`.
3. **Activar las instrucciones de desvío de llamada cuando ocupado.** Lo mismo que el punto 1, guiado
   por mensajes de voz. Código `*900`.
4. **Desactivar las instrucciones de desvío de llamada cuando ocupado.** Quita ese desvío con ayuda
   de mensajes de voz. Código `*92`.
5. **Activar desvío de llamadas cuando no disponible.** Desvía las llamadas cuando usted no contesta
   o su teléfono está apagado. Código `*52`.
6. **Desactivar desvío de llamadas cuando no disponible.** Quita ese desvío. Código `*53`.
7. **Activar las indicaciones de desvío de llamada cuando no disponible.** Lo mismo que el punto 5,
   guiado por mensajes de voz. Código `*520`.
8. **Alternar desvío de llamada.** Enciende o apaga el desvío con un solo código. Código `*740`.
9. **Activar llamada en espera.** La llamada en espera le avisa con un tono que entra otra llamada
   mientras usted habla. Este código la enciende. Código `*70` (no lo confunda con `70`, sin
   asterisco, que es el parqueo).
10. **Desactivar llamada en espera.** La apaga: si usted está hablando, la segunda llamada no le
    interrumpe. Código `*71`.

![Códigos de función, parte 3](img/pbx/featurecodeadmin-03.png)

1. **Estado de Conferencia.** Le dice cómo está una sala de conferencia (por ejemplo, si hay gente
   dentro). Código `*87`.
2. **Captura de llamada general de Asterisk.** Contesta desde su teléfono una llamada que suena en
   otro teléfono de su mismo grupo de captura. Código `*8`.
3. **ChanSpy.** Permite escuchar en silencio llamadas ajenas (pensado para supervisión). Código
   `555`. Si su empresa no supervisa llamadas, conviene ponerlo en **Inactivo**.
4. **Captura de llamada directa.** Contesta la llamada que suena en una extensión concreta: marque
   `**` y el número de esa extensión.
5. **Transferencia Asistida Asterisk.** Durante una llamada, le permite pasarla a otra persona
   hablando antes con ella (transferencia avisada). Código `*2`.
6. **Transferencia Ciega Asterisk.** Durante una llamada, la pasa directamente a otro número sin
   avisar (transferencia directa). Código `##`.
7. **Desconectar Llamada Asterisk.** Código que corta la llamada en curso desde el teclado. Código
   `**`. Normalmente se deja como está.
8. **Alternar Grabación Asterisk.** Durante una llamada, empieza a grabarla; si ya graba, la detiene.
   Código `*1`.
9. **Simular llamada entrante.** Sirve al técnico para probar cómo entra una llamada de la calle.
   Código `7777`. Normalmente se deja como está.
10. **Egreso de Usuario.** Cierra la sesión de un usuario en un teléfono compartido (el teléfono queda
    sin dueño). Código `*12`. Normalmente se deja como está.
11. **Ingreso de Usuario.** Abre la sesión de un usuario en un teléfono compartido, para que el
    teléfono tome su número. Código `*11`. Normalmente se deja como está.
12. **Irrupción Zap.** Función técnica para escuchar líneas analógicas. Código `888`. Normalmente se
    deja como está.

![Códigos de función, parte 4](img/pbx/featurecodeadmin-04.png)

1. **Todos: Alternar Flujo de Llamada.** Cambia de un golpe todos los interruptores de «modo día /
   modo noche» que tenga la central (por ejemplo, para mandar las llamadas al contestador fuera de
   horario). Código `*28`.
2. **Enviar dictado por correo.** Envía por correo electrónico un dictado que usted grabó. Código
   `*35`.
3. **Realizar dictado.** Graba un dictado: usted habla y la central lo guarda como audio. Código
   `*34`.
4. **Activar no molestar.** Su teléfono deja de sonar; las llamadas van a su buzón o al destino
   previsto. Código `*78`.
5. **Desactivar no molestar.** Su teléfono vuelve a sonar. Código `*79`.
6. **Cambiar no molestar.** Si está activo lo apaga, y al revés. Código `*76`.
7. **Marcar Fax del Sistema.** Número para enviar un fax a la central; el fax llega al correo
   configurado en la pantalla «Configuración de Fax». Código `666`.
8. **Alternar Sígueme.** Enciende o apaga el «sígueme» (la central lo busca en otros números, como su
   celular, si no contesta). Código `*21`.

![Códigos de función, parte 5](img/pbx/featurecodeadmin-05.png)

1. **Despertador de hotel.** Programa una llamada despertador. Código `*68`. Útil en hoteles; en una
   oficina normalmente se deja como está.
2. **Traza de la llamada.** Le dice el número de la última persona que lo llamó. Código `*69`.
3. **Prueba de eco.** Repite lo que usted dice; sirve para comprobar que el micrófono y el audio del
   teléfono funcionan. Código `*43`.
4. **Decir número de extensión.** La central le dice el número de su extensión. Código `*65`.
5. **Decir fecha y hora.** La central le dice la fecha y la hora. Código `*60`.
6. **Prefijo Intercomunicador.** Se marca antes de una extensión para hablarle por el altavoz de su
   teléfono sin que tenga que descolgar (intercom). Código `*80`. En la imagen está **Inactivo**:
   actívelo solo si su empresa quiere usar el intercom.
7. **Permitir Intercomunicador a Usuario.** Cada usuario marca este código para aceptar que le hablen
   por intercom. Código `*54`.
8. **Denegar Intercomunicador a Usuario.** Cada usuario marca este código para rechazar el intercom.
   Código `*55`.
9. **Prefijo Captura Llamada Aparcada.** Código para recoger una llamada estacionada (vea «Parqueo de
   llamadas»). Código `*85`. Normalmente se deja como está.

![Códigos de función, parte 6](img/pbx/featurecodeadmin-06.png)

1. **Directorio discado-por-nombre.** Abre el directorio: usted teclea las primeras letras del
   nombre de un compañero y la central lo comunica. Código `411`.
2. **Llamadas en Cola.** Le dice cuántas llamadas esperan en una cola de atención (fila de llamadas
   que esperan a un agente). Código `*47`.
3. **Alternar Pausa en Cola.** Un agente de cola hace una pausa (no le pasan llamadas) o la termina.
   Código `*46`.
4. **Alternar Cola.** Un agente entra o sale de la cola. Código `*45`.
5. **Comprobar grabación.** Escucha una grabación del sistema (por ejemplo, el saludo de la
   empresa). Código `*99`.
6. **Guardar grabación.** Graba desde el teléfono un mensaje del sistema. Código `*77`.
7. **Establecer marcación rápida de usuario.** Guarda un número de marcación rápida (un número largo
   que luego marca con pocas teclas). Código `*75`.
8. **Prefijo de marcación rápida.** Se marca antes del número corto de una marcación rápida. Código
   `*0`.

![Códigos de función, parte 7](img/pbx/featurecodeadmin-07.png)

1. **Todas: Ignorar condiciones horarias.** Cambia de un golpe todas las condiciones horarias
   (reglas que mandan las llamadas a un sitio u otro según el horario de la oficina). Útil en un
   feriado imprevisto. Código `*27`.
2. **Llamar al buzón de voz.** Entra a un buzón de voz; la central le pregunta qué buzón y su
   contraseña. Código `*98`.
3. **Prefijo de Marcado Directo.** Se marca antes de una extensión para dejar un mensaje directamente
   en su buzón, sin que suene el teléfono. Código `*` (por ejemplo `*201`).
4. **Mi buzón de voz.** Entra a su propio buzón desde su teléfono; solo pide la contraseña. Código
   `*97`.

## Parqueo de llamadas

**Para qué sirve.** Estacionar (o «parquear») una llamada es dejarla en espera en un lugar común para
que cualquier compañero la recoja desde otro teléfono. Ejemplo: la recepcionista contesta una llamada
para el jefe de bodega, que está lejos de su escritorio. Ella estaciona la llamada, la central le
dice «posición 71», y avisa: «Don Luis, tiene una llamada en la 71». Él marca `71` desde el teléfono
más cercano y habla.

> **¿Qué es…?** Un **lote de parqueo** es el grupo de posiciones donde quedan las llamadas
> estacionadas. La central trae uno ya creado: se estaciona marcando `70` y las llamadas quedan en
> las posiciones `71` a `78`.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Parqueo.

### Paso a paso: estacionar una llamada y recogerla

1. Durante la llamada, transfiérala al número `70`: use el botón de transferencia de su teléfono o
   marque `##` y después `70`.
2. Escuche el número de posición que le dice la central (por ejemplo, `71`) y cuelgue.
3. Avise a la persona que debe atender: «Tiene una llamada en la 71».
4. Esa persona marca `71` desde cualquier teléfono y habla con quien llamó.
5. Si nadie la recoge en el tiempo máximo (45 segundos en la imagen), la llamada vuelve a sonar en
   el teléfono de quien la estacionó.

> **Consejo.** Si su teléfono tiene teclas con luz (BLF), el técnico puede programar una tecla por
> posición: la luz se enciende cuando hay una llamada estacionada y, al pulsarla, la recoge.

### Las opciones de la pantalla

Si cambia algo del lote, pulse **Enviar** y después **Aplicar cambios**.

![Parqueo de llamadas, parte 1](img/pbx/parking-01.png)

1. **Extensión del Lote de Parqueo.** El número al que se transfiere una llamada para estacionarla.
   En el lote de fábrica es `70`.
2. **Nombre del Lote de Parqueo.** Un nombre para reconocer el lote, por ejemplo «Recepción».
3. **Posición Inicial del Lote.** El primer número de posición donde quedan las llamadas. En el lote
   de fábrica es `71`.
4. **Número de Posiciones.** Cuántas llamadas pueden quedar estacionadas a la vez. Por ejemplo, con
   extensión `70` y 8 posiciones, quedan de la `71` a la `78`.
5. **Tiempo Máximo de Parqueo (segundos).** Cuánto espera una llamada estacionada antes de volver a
   quien la estacionó. 45 segundos suele estar bien; súbalo si su oficina es grande.
6. **Clase de Música en Espera.** La música que escucha quien está estacionado. Normalmente se deja
   como está («por defecto»).
7. **Capacidad BLF.** Permite que los teléfonos con teclas de luz (BLF) muestren si una posición está
   ocupada. Conviene dejarlo en **Activar**.
8. **Encontrar Posición.** Qué posición se usa para la siguiente llamada: **Primera** (la primera
   libre) o **Siguiente** (la que sigue a la última usada). **Primera** es lo más fácil de recordar.
9. **Tono de Cortesía al Captura.** A quién se le hace sonar un tono corto cuando la llamada se
   recoge: a quien llama, a quien la estacionó o a ambos. Normalmente se deja como está.
10. **Capacidad de Transferencia.** Quién puede volver a transferir la llamada con el teclado después
    de recogerla. Normalmente se deja como está.
11. **Capacidad para Re-Aparca.** Quién puede volver a estacionar la llamada con el teclado después
    de recogerla. Normalmente se deja como está.
12. **Alert-Info en Parque.** Indicación técnica para que el teléfono suene distinto cuando la
    llamada vuelve. Normalmente se deja vacío.
13. **Anteponer CallerID.** Texto que se pone delante del nombre de quien llama cuando la llamada
    vuelve sin que nadie la recogiera, por ejemplo «PARQUEO:». Así sabe que es una llamada que
    regresa.
14. **Anteponer CallerID Automático.** Agrega además, de forma automática, uno de estos datos:
    **Nada**, la **Posición** donde estuvo, la **Extensión** que la estacionó o el **Nombre** de
    quien la estacionó. Normalmente se deja en **Nada**.
15. **Anuncio.** Mensaje grabado opcional que se reproduce antes de devolver la llamada. Normalmente
    **Nada**.
16. **Retornar al Origen.** Si está en **Activar**, la llamada que nadie recoge vuelve a quien la
    estacionó; si esa persona está ocupada, va al destino de abajo. Si está en **Desactivar**, va
    directamente al destino de abajo. Conviene **Activar**.

![Parqueo de llamadas, parte 2](img/pbx/parking-02.png)

1. **Destino.** A dónde va la llamada estacionada que nadie recogió (y cuyo origen está ocupado), por
   ejemplo la recepción o un buzón de voz. Elija un lugar donde siempre haya alguien.

## Intercom y voceo

**Para qué sirve.** El voceo (en inglés *paging*) es hablar a la vez por el altavoz de varios
teléfonos, como un altoparlante: «Don Luis, lo buscan en recepción». El intercom es lo mismo, pero
con un solo teléfono. Los teléfonos que reciben el voceo lo reproducen solos, sin que nadie
descuelgue. Ejemplo: la bodega es grande y ruidosa; la recepcionista marca un número y su voz sale
por todos los teléfonos de la bodega.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Intercom y Voceo.

### Paso a paso: crear un grupo de voceo para la bodega

1. Abra **Intercom y Voceo** y elija agregar un grupo nuevo.
2. En **Extensión de Voceo** escriba un número libre, por ejemplo `450`.
3. En **Descripción del Grupo** escriba «Bodega».
4. En **Lista de Dispositivos**, pase los teléfonos de la bodega de **No Seleccionados** a
   **Seleccionados**.
5. Deje **Extensiones Ocupadas** en **Saltear** y **Duplex** en **No**.
6. Pulse **Enviar** y después **Aplicar cambios**.
7. Pruebe: marque `450` desde su teléfono y hable. Su voz debe salir por los teléfonos de la bodega.

> **Importante.** El voceo depende de que los teléfonos acepten contestar solos (auto-respuesta). Si
> un teléfono no reproduce el voceo, pida al técnico que revise ese modelo.

### Las opciones de la pantalla

![Intercom y voceo, parte 1](img/pbx/paging-01.png)

1. **Extensión de Voceo.** El número que se marca para hablar a este grupo.
2. **Descripción del Grupo.** Un nombre para reconocer el grupo, por ejemplo «Bodega».
3. **Extensiones Ocupadas.** Qué hacer con los teléfonos que están en una llamada: **Saltear** no
   los vocea (los demás sí); **Forzar** los vocea igual y puede interrumpir su conversación (útil
   para avisos de emergencia); **Susurro** intenta que solo lo escuche el usuario y no la persona con
   quien habla. Lo habitual es **Saltear**.
4. **Duplex.** Normalmente el voceo es de una sola vía: usted habla y los demás escuchan. Con **Sí**,
   todos los teléfonos del grupo pueden hablar y escucharse, como una conferencia instantánea. Lo
   habitual es **No**.
5. **Grupo de Voceo por defecto.** Marca este grupo como el grupo principal de la central (solo puede
   haber uno). Al crear o editar una extensión se puede incluir o quitar del grupo principal desde la
   pantalla de esa extensión. Normalmente se deja en **No**.

## Conferencias

**Para qué sirve.** Una sala de conferencia es un número al que varias personas llaman a la vez para
hablar todas juntas, estén dentro o fuera de la oficina. Ejemplo: cada lunes el gerente se reúne por
teléfono con los vendedores que están en la calle; todos marcan el mismo número y entran a la misma
reunión.

> **¿Qué es…?** Un **PIN** es una clave de números que la central pide antes de dejarle entrar, para
> que no se cuele nadie.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Conferencias.

### Paso a paso: crear la sala de conferencia 800 con PIN

1. Abra **Conferencias** y elija agregar una conferencia nueva.
2. En **Número de conferencia** escriba `800`.
3. En **Nombre de la conferencia** escriba, por ejemplo, «Reunión de ventas».
4. En **PIN de usuario** escriba una clave de 4 a 6 números que entregará a los participantes.
5. Si quiere un coordinador, escriba otra clave distinta en **PIN de administración**.
6. Pulse **Enviar** y después **Aplicar cambios**.
7. Para entrar, cada persona marca `800` y teclea el PIN cuando la central lo pida.

> **Consejo.** Para que los participantes de fuera de la oficina puedan llamar a la sala, el técnico
> debe dirigir hacia ella una ruta de entrada o una opción del menú de bienvenida.

### Las opciones de la pantalla

![Conferencias, parte 1](img/pbx/conferences-01.png)

1. **Número de conferencia.** El número que se marca para entrar a la sala, por ejemplo `800`.
2. **Nombre de la conferencia.** Un nombre para reconocer la sala.
3. **PIN de usuario.** Clave que deben teclear los participantes antes de entrar. Es opcional, pero
   se recomienda.
4. **PIN de administración.** Clave del líder (quien coordina la reunión). Es opcional, salvo que
   active **Esperar al líder**.
5. **Mensaje de bienvenida.** Grabación que se escucha al entrar. Normalmente **Ninguno**; las
   grabaciones se crean en «Grabaciones del sistema».
6. **Esperar al líder.** Con **Sí**, la reunión no empieza hasta que entra el líder con su PIN de
   administración. Lo habitual es **No**.
7. **Optimización de Orador.** Trata como silenciados a quienes no hablan, lo que reduce el ruido de
   fondo. Normalmente se deja como está.
8. **Detección de Orador.** Hace que la central registre quién está hablando en cada momento (para
   herramientas de supervisión). Normalmente se deja como está.
9. **Modo silencioso.** Con **Sí**, no suena ningún aviso cuando alguien entra o sale. Lo habitual es
   **No**.
10. **Contador de usuarios.** Con **Sí**, al entrar se le dice cuántas personas hay en la sala.
11. **Entrada/Salida de usuario.** Con **Sí**, se anuncia cuando alguien entra o sale.
12. **Música en espera.** Con **Sí**, quien está solo en la sala escucha música hasta que llega otra
    persona.
13. **Clase de Música en Espera.** Qué música se escucha. **heredar** usa la que traía la llamada.
    Normalmente se deja como está.
14. **Permitir menú.** Con **Sí**, al pulsar `*` se abre un menú de opciones (por ejemplo, para
    silenciarse). Lo habitual es **No**, salvo que use **Mudo al Unirse**.
15. **Grabar conferencias.** Con **Sí**, se graba toda la reunión. Avise a los participantes si lo
    activa.
16. **Participantes Máximos.** Cuántas personas pueden estar a la vez. **Sin Límite** suele estar
    bien.
17. **Mudo al Unirse.** Con **Sí**, todos entran silenciados. Si **Esperar al líder** está en **No**,
    active también **Permitir menú** para que cada uno pueda quitarse el silencio.

## Jefe y secretaria

**Para qué sirve.** Filtra las llamadas de un jefe: cuando alguien marca la extensión del jefe, la
llamada suena primero en el teléfono de la secretaria, que decide si la pasa. Ejemplo: el gerente
general no quiere interrupciones; su asistente atiende todas sus llamadas y solo pasa las
importantes.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Jefe Secretaria.

### Paso a paso: crear un grupo de jefe y secretaria

1. Abra **Jefe Secretaria** y elija agregar un grupo nuevo.
2. En **Etiqueta del grupo** escriba, por ejemplo, «Gerencia».
3. Escriba la extensión del jefe en **Jefes** y la de la secretaria en **Secretarias** (al menos una
   de cada una).
4. Si hay personas que deben poder llamar al jefe directamente, escriba sus extensiones en
   **Subjefes**.
5. Pulse **Enviar** y después **Aplicar cambios**.
6. El filtro se enciende con `*153` y se apaga con `*154` (vea «Códigos de función»).

### Las opciones de la pantalla

![Jefe y secretaria, parte 1](img/pbx/bosssecretary-01.png)

1. **Etiqueta del grupo.** Un nombre para reconocer el grupo, por ejemplo «Gerencia».
2. **Opciones generales: Jefes, Secretarias y Subjefes.** Tres casillas donde se escriben las
   extensiones de cada papel. **Jefes**: las extensiones filtradas (al menos una). **Secretarias**:
   las que reciben las llamadas del jefe (al menos una). **Subjefes**: personas del grupo cuyas
   llamadas al jefe no pasan por el filtro; es opcional. Una misma extensión no puede estar en dos
   grupos.

## Grabación de llamadas

**Para qué sirve.** Esta pantalla crea un paso de «grabación» que se coloca en el camino de una
llamada para decidir si se graba o no. Ejemplo: su empresa quiere grabar todas las llamadas que
entran a la línea de reclamos, pero nunca las de la línea de recursos humanos.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Grabación de LLamadas.

### Paso a paso: grabar las llamadas de una línea

1. Abra **Grabación de LLamadas** y agregue una nueva.
2. En **Descripción** escriba, por ejemplo, «Grabar reclamos».
3. En **Modo de Grabación** elija **Grabar al atender**.
4. En **Destino** elija a dónde sigue la llamada (por ejemplo, la cola de reclamos).
5. Pulse **Enviar** y después **Aplicar cambios**.
6. Pida al técnico que dirija la línea de reclamos a este paso de grabación.

> **Importante.** En muchos países es obligatorio avisar a quien llama que la conversación se graba.
> Coloque un anuncio antes de este paso.

### Las opciones de la pantalla

![Grabación de llamadas, parte 1](img/pbx/callrecording-01.png)

1. **Descripción.** Un nombre para reconocer este paso de grabación.
2. **Modo de Grabación.** Qué hacer con las llamadas que pasan por aquí: **Permitir** respeta lo que
   digan los pasos siguientes; **Grabar al atender** graba desde que alguien contesta; **Grabar
   inmediatamente** graba desde ya, incluidos el timbre, la música y los anuncios; **Nunca** impide
   la grabación aunque otros pasos la pidan.
3. **Destino.** A dónde sigue la llamada después de este paso: una extensión, una cola, un menú,
   etc.

## Fax

**Para qué sirve.** La central puede recibir faxes y enviarlos como archivo al correo electrónico,
sin una máquina de fax. Ejemplo: un proveedor envía una orden de compra por fax y llega como archivo
al correo de compras.

> **¿Qué es…?** El **fax** envía una hoja escrita por la línea telefónica. Hoy casi siempre se recibe
> como un archivo PDF en el correo.

**Dónde está.** PBX › Configuración PBX › Configuración › Configuración de Fax.

### Paso a paso: preparar el fax de la empresa

1. Abra **Configuración de Fax**.
2. En **Encabezado de fax predeterminado** escriba el nombre de la empresa.
3. En **Identificador de estación local predeterminado** escriba el número de fax de la empresa.
4. En **Dirección de correo electrónico** (Opciones de código de función de fax) escriba el correo
   que recibirá los faxes, por ejemplo el de compras.
5. Pulse **Enviar** y después **Aplicar cambios**.

### Las opciones de la pantalla

![Fax, parte 1](img/pbx/fax-01.png)

1. **Encabezado de fax predeterminado.** El texto que aparece arriba de cada página del fax enviado;
   normalmente el nombre de la empresa.
2. **Identificador de estación local predeterminado.** La identificación de su «máquina de fax»;
   normalmente su número de fax.
3. **Dirección de correo electrónico saliente.** El correo que aparece como remitente de los faxes
   que la central envía por correo.
4. **Dirección de correo electrónico.** El correo al que llegan los faxes enviados al código «Marcar
   Fax del Sistema» (`666`). Cambie el ejemplo que trae por el correo real de su empresa.
5. **Modo de corrección de errores.** Ayuda a que el fax llegue sin errores. Conviene dejarlo en
   **Sí**.
6. **Tasa de transferencia máxima.** La velocidad más alta que se intenta al enviar o recibir.
   Normalmente se deja como está.
7. **Tasa de transferencia mínima.** La velocidad más baja aceptada. Normalmente se deja como está.
8. **Permitir siempre el modo heredado.** Mantiene una forma antigua de recibir faxes por correo.
   Normalmente se deja en **No**.

## Texto a voz

**Para qué sirve.** El texto a voz convierte un texto escrito en un mensaje hablado, sin tener que
grabarlo con su voz. Ejemplo: escribe «Nuestra oficina está cerrada por inventario; vuelva a llamar
el lunes» y la central lo dice a quien llama.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Texto al habla.

### Paso a paso: crear un mensaje hablado

1. Abra **Texto al habla** y agregue uno nuevo.
2. Escriba una **Descripción**, por ejemplo «Cierre por inventario».
3. Elija el **Motor** (el programa que pone la voz).
4. Escriba el mensaje en **Texto**.
5. En **Destino** elija qué pasa al terminar el mensaje (por ejemplo, **Terminar llamada**).
6. Pulse **Enviar** y después **Aplicar cambios**.

### Las opciones de la pantalla

![Texto a voz, parte 1](img/pbx/tts-01.png)

1. **Descripción.** Un nombre para reconocer este mensaje.
2. **Motor.** El motor de texto a voz que leerá el texto (se configuran en «Motores de texto al habla»).
3. **Texto.** Lo que se dirá. Escríbalo como lo diría en voz alta, con frases cortas.
4. **Destino.** A dónde sigue la llamada después del mensaje.

## Motores de texto a voz

**Para qué sirve.** Aquí el técnico da de alta los programas que ponen la voz al texto (los
«motores»). Ejemplo: se agrega un motor con voz en español para usarlo en todos los mensajes de
«Texto al habla».

**Dónde está.** PBX › Configuración PBX › Administración › Motores de texto al habla.

### Paso a paso: revisar el motor disponible

1. Abra **Motores de texto al habla**.
2. Compruebe que existe al menos un motor y que su plantilla indica el idioma correcto.
3. Si cambia algo, pulse **Enviar** y después **Aplicar cambios**.

### Las opciones de la pantalla

![Motores de texto a voz, parte 1](img/pbx/ttsadmin-01.png)

1. **Descripción.** Un nombre para reconocer el motor.
2. **Motor.** El programa de texto a voz que se usa, por ejemplo **Pico TTS**.
3. **Plantilla.** Ajustes que necesita el motor, como el idioma de la voz o, en servicios externos,
   sus claves de acceso. En la imagen indica el español de España (`es-ES`). Normalmente se deja
   como está.

## Aplicaciones varias

**Para qué sirve.** Crea un código propio que lleva directo a un lugar de la central. Ejemplo: quiere
que el personal marque `*500` para escuchar el menú de bienvenida tal como lo oyen los clientes.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Aplicaciones varias.

### Paso a paso: crear un código que lleve al menú de bienvenida

1. Abra **Aplicaciones varias** y agregue una nueva.
2. Escriba la **Descripción** y el **Código de función** (un número libre).
3. Deje **Estado de función** activado.
4. En **Destino** elija el menú de bienvenida.
5. Pulse **Enviar** y después **Aplicar cambios**.

### Las opciones de la pantalla

![Aplicaciones varias, parte 1](img/pbx/miscapps-01.png)

1. **Descripción.** El nombre de esta aplicación.
2. **Código de función.** El número que se marca para llegar al destino. También aparece y se puede
   cambiar en «Códigos de función».
3. **Estado de función.** Si el código está habilitado o no.
4. **Destino.** El lugar al que lleva el código: una extensión, una cola, un menú, etc.

## Destinos varios

**Para qué sirve.** Convierte un número que se marca desde un teléfono interno en un destino que
puede elegir en otras pantallas. Ejemplo: quiere que una opción del menú de bienvenida llame al
celular de guardia; crea un destino vario con ese número y lo elige en el menú.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Destinos varios.

### Paso a paso: crear un destino vario

1. Abra **Destinos varios** y agregue uno nuevo.
2. Escriba una **Descripción**, por ejemplo «Celular de guardia».
3. En **Marcar** escriba el número tal como lo marcaría desde un teléfono de la oficina.
4. Pulse **Enviar** y después **Aplicar cambios**.

### Las opciones de la pantalla

![Destinos varios, parte 1](img/pbx/miscdests-01.png)

1. **Descripción.** Un nombre corto para reconocer el destino en las listas.
2. **Marcar.** El número que se marca, igual que desde un teléfono interno. La llamada que llegue a
   este destino se trata como si un teléfono interno lo hubiera marcado.

## Destinos personalizados

**Para qué sirve.** Es una pantalla técnica: registra destinos programados a mano por el técnico
para que aparezcan en las listas de destinos de las demás pantallas. Ejemplo: el técnico programa
un servicio especial y lo publica aquí con el nombre «Consulta de saldo».

**Dónde está.** PBX › Configuración PBX › Administración › Destinos personalizados.

### Paso a paso: solo consulta

1. Abra **Destinos personalizados** para ver qué destinos especiales existen.
2. No cambie ni borre ninguno sin consultar al técnico.

### Las opciones de la pantalla

![Destinos personalizados, parte 1](img/pbx/customdests-01.png)

1. **Destino personalizado.** La dirección técnica del destino, en el formato que indica la ayuda
   (contexto, extensión y prioridad). Lo escribe el técnico.
2. **Selección rápida de destino.** Lista de destinos sin registrar que la central encontró; al
   elegir uno se copia en el campo anterior. Lo usa el técnico.
3. **Descripción.** El nombre que verán las demás pantallas, por ejemplo «Consulta de saldo».
4. **Notas.** Notas para documentar el destino. No se usan en ningún otro sitio.

## Extensiones personalizadas

**Para qué sirve.** También es técnica: registra números o códigos programados a mano por el técnico
para que la central sepa que están en uso y no se repitan. Ejemplo: el técnico creó a mano el número
`8000`; lo registra aquí para que nadie cree una extensión con ese número.

**Dónde está.** PBX › Configuración PBX › Administración › Extensiones personalizadas.

### Paso a paso: solo consulta

1. Abra **Extensiones personalizadas** para ver qué números están reservados.
2. Antes de crear una extensión nueva, compruebe que su número no está en esta lista.

### Las opciones de la pantalla

![Extensiones personalizadas, parte 1](img/pbx/customextens-01.png)

1. **Extensión personalizada.** El número o código reservado.
2. **Descripción.** Una descripción corta que se muestra en el registro de extensiones.
3. **Notas.** Notas para documentarla. No se usan en ningún otro sitio.

## Funciones dinámicas

**Para qué sirve.** Es una pantalla técnica que permite que una combinación de teclas pulsada durante
una llamada ponga en marcha una acción especial de la central. Ejemplo: el técnico configura que, al
pulsar una combinación durante la llamada, se reproduzca un mensaje.

> **¿Qué es…?** **DTMF** son los tonos que produce cada tecla del teléfono. La central los «escucha»
> para saber qué tecla pulsó.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Funcionalidades dinámicas.

### Paso a paso: solo consulta

1. Abra **Funcionalidades dinámicas** para ver las combinaciones de teclas configuradas.
2. Pida al técnico cualquier cambio: un valor equivocado puede afectar a las llamadas en curso.

### Las opciones de la pantalla

![Funciones dinámicas, parte 1](img/pbx/dynamicfeatures-01.png)

1. **Nombre.** Un nombre para reconocer la función.
2. **DTMF.** La combinación de teclas que la pone en marcha.
3. **Activar En.** En qué lado de la llamada se ejecuta: **self** (quien pulsa las teclas) o
   **peer** (la otra persona). Lo decide el técnico.
4. **Aplicación.** La acción de la central que se ejecuta. La escribe el técnico.
5. **Argumentos.** Datos que necesita esa acción. Los escribe el técnico.
6. **Música en Espera.** La música que se escucha mientras se ejecuta la acción. Normalmente **Por
   defecto**.

## Resumen

- Los **códigos de función** se marcan desde el teléfono: `*97` buzón, `*72`/`*73` desvío,
  `*78`/`*79` no molestar, `*8` y `**` capturar llamadas.
- Para **estacionar** una llamada, transfiérala a `70`; se recoge marcando la posición anunciada
  (`71`, `72`…).
- El **voceo** habla por los altavoces de un grupo de teléfonos; el **intercom**, por uno solo.
- Una **sala de conferencia** es un número común para reunirse por teléfono; protéjala con un PIN.
- **Jefe y secretaria**, **grabación**, **fax** y **texto a voz** se configuran una vez y luego
  funcionan solos.
- Las pantallas de destinos y extensiones personalizadas y de funciones dinámicas son del técnico:
  consúltelas, pero no las cambie.
- Después de **Enviar**, pulse siempre **Aplicar cambios**.
