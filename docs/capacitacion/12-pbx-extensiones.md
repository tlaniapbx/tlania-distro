<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# El PBX: extensiones y teléfonos

Una **extensión** es el número interno de una persona o de un puesto de trabajo: el «101» de
recepción, el «205» de ventas. Con ella se llaman entre sí sin costo, se transfieren llamadas y cada
quien tiene su propio buzón de voz. Casi todo lo demás de la central (colas, grupos, menús de
bienvenida) termina enviando las llamadas a una extensión, por eso es lo primero que se configura.

Al crear una extensión se elige con qué tipo de aparato se va a usar:

- **PJSIP**: para teléfonos IP (teléfonos de escritorio que se conectan a la red como una
  computadora) y para softphones (programas que convierten la computadora o el celular en teléfono).
  Es el tipo más común.
- **WebRTC**: para hablar directamente desde el navegador de internet, sin instalar nada.
- **DAHDI**: para teléfonos analógicos (los teléfonos tradicionales de cable) conectados a una
  tarjeta telefónica instalada en la central.
- **Virtual**: una extensión sin teléfono. Sirve, por ejemplo, para tener solo un buzón de voz o
  para desviar llamadas a otro lugar.

> **¿Qué es SIP o PJSIP?** SIP es el «idioma» que usan los teléfonos IP para hablar con la central.
> PJSIP es la versión moderna de ese idioma dentro de la central. Usted no necesita saber más: si el
> teléfono se conecta a la red, use PJSIP.

> **Importante.** Ningún cambio del PBX funciona hasta que pulsa **Enviar** en la pantalla y, después,
> **Aplicar cambios** en la barra superior de Configuración PBX. Si olvida **Aplicar cambios**, la
> central sigue trabajando con la configuración anterior.

## Nueva extensión PJSIP

**Para qué sirve.** Crea una extensión para un teléfono IP o un softphone. Por ejemplo: llega una
nueva recepcionista y le instalan un teléfono de escritorio; usted crea la extensión 101 «Recepción»,
con su buzón de voz, y el técnico configura el teléfono con el número y la contraseña de la extensión.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Extensiones. Elija el tipo de dispositivo
PJSIP y pulse **Enviar** para abrir el formulario.

### Paso a paso: crear la extensión 101 de Recepción con buzón de voz

1. Entre a PBX › Configuración PBX › Aplicaciones › Extensiones.
2. Elija el tipo de dispositivo PJSIP y pulse **Enviar**.
3. En **Extensión del usuario** escriba `101`.
4. En **Nombre para mostrar** escriba `Recepción`.
5. Deje sin cambios la contraseña del campo **secret**; cópiela con el botón de al lado y entréguela
   solo a quien configure el teléfono.
6. En la sección **Buzón de voz**, cambie **Estado** a **Habilitado**.
7. En **Contraseña del buzón de voz** escriba una clave numérica que no sea fácil de adivinar (evite
   1234 o el mismo número de la extensión).
8. Si quiere recibir los mensajes por correo, escriba la **Dirección de email** y ponga en **si** la
   opción **Enviar mensajes del buzón de voz adjuntos en el email**.
9. Pulse **Enviar** (abajo a la derecha).
10. Pulse **Aplicar cambios** en la barra superior.
11. Llame a la extensión 101 desde otra extensión y compruebe que suena y que, si no contesta, pasa
    al buzón de voz.

### Las opciones de la pantalla

El formulario es largo. Casi todos los campos pueden quedarse como vienen; los únicos
indispensables son el número, el nombre y, si lo desea, el buzón de voz.

![Nueva extensión PJSIP, parte 1](img/pbx/extensions-pjsip-01.png)

1. **Extensión del usuario.** El número interno que los demás marcan para llamar a esta persona, por ejemplo 101. Debe ser único en toda la central. Conviene una numeración ordenada, por ejemplo los 100 para administración y los 200 para ventas.
2. **Nombre para mostrar.** El nombre que verán los demás en la pantalla de su teléfono cuando esta extensión los llame, por ejemplo «Recepción». Escriba solo un nombre, nunca un número.
3. **Alias de CallerID numérico.** Un número distinto al de la extensión que se muestra en las llamadas internas. Sirve, por ejemplo, para que todo un equipo de soporte muestre el número general del grupo en lugar del número de cada persona. No cambia nada en las llamadas hacia afuera. Normalmente se deja vacío.
4. **Alias SIP.** Un nombre fácil (por ejemplo «recepcion») con el que también se puede llamar a esta extensión, además de su número, cuando alguien marca por dirección SIP en lugar de por número. Normalmente se deja vacío.
5. **Detección de Estado en Cola.** Si esta extensión atiende una cola (una fila de espera de llamadas, como la de un centro de atención), la cola revisa si el teléfono está libre u ocupado antes de hacerlo sonar. Deje **Usar Estado**, que es lo recomendado. **Ignorar Estado** solo se usa en casos poco comunes, como una extensión sin teléfono físico, y puede hacer que la extensión siga apareciendo ocupada después de una transferencia.
6. **CID saliente.** El identificador de llamante (CallerID: el número y nombre que ve la otra persona en su pantalla) que se envía cuando esta extensión llama hacia afuera por una troncal (la conexión de la central con la compañía telefónica). Si lo llena, reemplaza el que tiene configurado la troncal. El formato es "nombre" <número>. Déjelo vacío para usar el de la troncal, que es lo más común.
7. **Opciones de marcado de Asterisk.** Unas letras que ajustan cómo se hace sonar esta extensión (el valor habitual es «tr»). Para cambiarlas hay que marcar la casilla **Invalidar**; si no se marca, se usan las opciones generales del sistema. Normalmente se deja como está.
8. **Duración de timbrado.** Cuánto tiempo suena el teléfono antes de pasar la llamada al buzón de voz. **Por defecto** usa el tiempo general del sistema. Si la extensión no tiene buzón de voz, este valor no se usa.
9. **Duración de Timbrado Redirección de Llamada.** Cuánto suena el teléfono cuando la llamada llegó desviada (por cualquier motivo), antes de seguir al buzón de voz o al destino que se haya indicado. **Siempre** hace que suene sin parar. Normalmente se deja en **Por defecto**.
10. **Límite Llamadas Salientes Simultáneas.** El máximo de llamadas hacia afuera que esta extensión puede tener al mismo tiempo. Es una protección: si alguien se apodera de la extensión, no podrá hacer muchas llamadas a la vez. **Sin Límites** es el valor de fábrica; un número bajo da más protección.
11. **Llamada en espera.** La llamada en espera avisa con un tono que entra una segunda llamada mientras usted ya está hablando. Aquí se elige si empieza encendida (**Habilitar**) o apagada. Para la mayoría de los puestos conviene **Habilitar**.
12. **Auto Contestar Internas.** Con **Intercom**, las llamadas que vienen de otras extensiones se contestan solas en manos libres, como un intercomunicador, si el teléfono lo permite. Las llamadas de afuera, las transferencias y los desvíos suenan normal. Normalmente se deja en **Deshabilitar**.
13. **Filtrado de llamadas.** Pide a quien llama que diga su nombre; usted lo escucha y decide si atiende o no. **Con memoria** lo pide una sola vez por cada número que llama; **sin memoria** lo pide cada vez. Normalmente se deja en **Deshabilitar**.
14. **Marcado sin Pin.** Algunas rutas de salida piden un PIN (una clave numérica), por ejemplo para llamadas de larga distancia. Si activa esta opción, esta extensión no tendrá que escribirlo. Normalmente se deja en **Deshabilitar**.
15. **CID de emergencia.** El número que se envía cuando esta extensión marca a un número de emergencia por una ruta de salida marcada como «de emergencia». Tiene prioridad sobre cualquier otro identificador. Llénelo solo si su proveedor o su técnico se lo indican.

![Nueva extensión PJSIP, parte 2](img/pbx/extensions-pjsip-02.png)

1. **Descripción del DID.** Un nombre para reconocer el número directo que se asigna en el campo siguiente, por ejemplo «Línea directa de ventas» o «Fax».
2. **Añadir DID entrante.** El DID (un número telefónico externo que llega directo a esta extensión, sin pasar por la operadora). Escríbalo tal como lo entrega su proveedor: a veces es el número completo y a veces solo los últimos dígitos. Déjelo vacío si la extensión no tiene línea directa.
3. **Añadir CID saliente.** Opcional y poco usado. Junto con el DID de arriba, hace que la regla se aplique solo a las llamadas que vienen de cierto número. También acepta palabras como Private, Blocked, Unknown o Anonymous para atrapar las llamadas sin número, si su proveedor las envía así. Normalmente se deja vacío.
4. **secret.** La contraseña con la que el teléfono se conecta a la central. El sistema crea una larga y segura; el botón de al lado la copia para que la escriba en la configuración del teléfono. Debe tener letras y números (al menos dos de cada uno). No la cambie por una fácil de adivinar.
5. **dtmfmode.** Cómo se envían los tonos de las teclas (DTMF: los sonidos que hace cada tecla cuando, por ejemplo, elige una opción de un menú «marque 1 para ventas»). Deje **RFC 2833**, que sirve para la mayoría de los teléfonos.
6. **nat.** El NAT es la forma en que un módem o enrutador comparte una sola conexión de internet entre varios equipos; afecta a los teléfonos que se conectan desde otra red, por ejemplo desde casa. **Sí** funciona por lo general tanto para teléfonos de la oficina como de afuera. **No** hace que la central trate siempre al teléfono como interno. Pregunte a su técnico si el teléfono estará fuera de la oficina.
7. **Estado.** Enciende (**Habilitado**) o apaga (**Deshabilitado**) el buzón de voz de esta extensión. El buzón de voz es la contestadora: guarda los mensajes de quien llamó cuando usted no atiende. Viene **Deshabilitado**.
8. **Contraseña del buzón de voz.** La clave numérica para escuchar los mensajes. La persona puede cambiarla después marcando *98 desde su teléfono.
9. **Dirección de email.** El correo electrónico al que se envían los mensajes del buzón de voz.
10. **Dirección Email Secundaria.** Un correo adicional que recibe un aviso corto cada vez que llega un mensaje nuevo, por ejemplo el correo que la persona revisa en su celular.
11. **Enviar mensajes del buzón de voz adjuntos en el email.** Con **si**, el mensaje de voz llega como archivo de audio dentro del correo, y se puede escuchar sin marcar al buzón.
12. **Decir CID.** Con **si**, antes de reproducir cada mensaje se dice el número de quien llamó, justo después de la fecha y la hora.
13. **Decir fecha y hora.** Con **si**, se dice la fecha y la hora en que se dejó cada mensaje antes de reproducirlo.
14. **Eliminar mensaje de voz.** Con **si**, el mensaje se borra del buzón en cuanto se envía por correo; la persona solo lo recibe por correo. Normalmente se deja en **no**.
15. **Opciones del buzón de voz.** Ajustes avanzados del buzón, separados por el símbolo «|», por ejemplo review=yes|maxmessage=60. Normalmente se deja vacío.

![Nueva extensión PJSIP, parte 3](img/pbx/extensions-pjsip-03.png)

1. **Contexto del buzón de voz.** Un ajuste interno que indica en qué grupo del sistema vive el buzón; normalmente es «default». No lo cambie salvo que su técnico se lo pida.
2. **Código de idioma.** El idioma de las grabaciones y mensajes de voz que oye esta extensión, por ejemplo «es» para español, siempre que ese idioma esté instalado. Si lo deja vacío se usa el idioma general del sistema.
3. **Llamadas Entrantes Externas.** Si se graban las llamadas que esta extensión recibe desde afuera. **Siempre** las graba, **Nunca** no las graba e **Indistinto** deja que decidan las demás reglas del sistema. Normalmente se deja en **Indistinto**.
4. **Llamadas Salientes Externas.** Si se graban las llamadas que esta extensión hace hacia afuera. Mismas opciones que el campo anterior. Normalmente **Indistinto**.
5. **Llamadas Entrantes Internas.** Si se graban las llamadas que esta extensión recibe de otras extensiones. Normalmente **Indistinto**.
6. **Llamadas Salientes Internas.** Si se graban las llamadas que esta extensión hace a otras extensiones. Normalmente **Indistinto**.
7. **Grabación a Demanda.** Permite que la persona empiece a grabar una llamada en curso con un toque de tecla. Las reglas de grabación generales siguen funcionando, y una llamada que ya se está grabando no se puede pausar. Viene en **Deshabilitar**.
8. **Política de Prioridad de Grabación.** Decide quién gana cuando dos extensiones que hablan entre sí tienen reglas de grabación distintas (una quiere grabar y la otra no): gana la de número más alto; si empatan, se usa la regla general. Normalmente se deja en 10.
9. **Servicio de Dictado.** El dictado permite grabar notas de voz desde el teléfono (por ejemplo, un pendiente que luego alguien pasa a texto) y recibirlas por correo. Aquí se enciende o apaga para esta extensión. Viene **Deshabilitado**.
10. **Formato de Dictado.** El tipo de archivo de audio en que se envían los dictados. Normalmente se deja como está (**Ogg Vorbis**).
11. **Dirección de Email.** El correo al que se envían los dictados grabados.
12. **Localizador VmX™.** Agrega un pequeño menú al saludo del buzón de voz: quien llama puede marcar 0, 1 o 2 para ir a otro lugar (la operadora, el celular de la persona, etc.) en lugar de dejar mensaje. La persona también puede ajustarlo desde su portal de usuario. Apagarlo no borra lo configurado. Viene **Deshabilitado**.
13. **Usar cuando.** En qué saludo aparece ese menú: **No disponible** (cuando no contesta), **Ocupado**, o ambos para que esté siempre.
14. **Instrucciones del buzón de voz.** Con **Indicaciones de Buzón Estandar** marcado, después del saludo se oyen las instrucciones normales del buzón. Si lo desmarca, solo suena un tono para empezar a grabar.

![Nueva extensión PJSIP, parte 4](img/pbx/extensions-pjsip-04.png)

1. **Al pulsar 0.** Adónde va quien llama si marca 0 durante el saludo. Con **Ir al operador** marcado va a la operadora; desmárquelo para escribir otro destino. Funciona aunque el localizador VmX esté apagado.
2. **Al pulsar 1.** Adónde va quien llama si marca 1: otra extensión, un grupo, una cola o un número externo, muy a menudo el celular de la persona. Haga una llamada de prueba para confirmar que el destino contesta y que la extensión tiene permiso de llamar a ese número.
3. **Al pulsar 2.** Igual que la opción 1, con otro destino. Recuerde grabar de nuevo su saludo para decir qué hace cada tecla, y pruébelo.
4. **No Atiende.** Adónde se envía la llamada si nadie contesta. Lo común es dejar **Buzón de voz No Disponible si está activo**. Si el teléfono está en otra llamada y se ignora la segunda, se usa el destino de **Ocupado**.
5. **Prefijo CID.** Un texto corto que se agrega delante del nombre de quien llama cuando la llamada se envía al destino de **No Atiende**, para que quien la reciba sepa de dónde viene. Normalmente vacío.
6. **Ocupado.** Adónde se envía la llamada cuando el teléfono está ocupado o la persona la rechaza. Lo común es **Buzón de voz Ocupado si está activo**.
7. **Prefijo CID.** Igual que el prefijo anterior, pero para las llamadas enviadas al destino de **Ocupado**. Normalmente vacío.
8. **Inalcanzable.** Adónde se envía la llamada cuando el teléfono está apagado o desconectado. Lo común es **Buzón de voz No Disponible si está activo**.
9. **Prefijo CID.** Igual que los prefijos anteriores, para las llamadas enviadas al destino de **Inalcanzable**. Normalmente vacío.


> **Importante.** Si pone **Eliminar mensaje de voz** en **si** sin activar **Enviar mensajes del
> buzón de voz adjuntos en el email**, los mensajes se pierden para siempre.

## Nueva extensión WebRTC

**Para qué sirve.** Crea una extensión que se usa desde el navegador de internet, sin teléfono ni
programa instalado. Por ejemplo: una persona que trabaja desde casa algunos días puede contestar las
llamadas de su extensión desde la computadora con unos audífonos.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Extensiones. Elija el tipo de dispositivo
WebRTC y pulse **Enviar**.

### Paso a paso: crear la extensión 102 para trabajo en casa

1. Entre a Extensiones, elija el tipo WebRTC y pulse **Enviar**.
2. Escriba `102` en **Extensión del usuario** y el nombre de la persona en **Nombre para mostrar**.
3. Si lo necesita, habilite el buzón de voz como en la extensión PJSIP.
4. Pulse **Enviar** y luego **Aplicar cambios**.

### Las opciones de la pantalla

Los campos son los mismos que en la extensión PJSIP; aquí se resumen. Si necesita más detalle, vea
la sección anterior.

![Nueva extensión WebRTC, parte 1](img/pbx/extensions-webrtc-01.png)

1. **Extensión del usuario.** El número interno de la extensión, por ejemplo 102. Debe ser único.
2. **Nombre para mostrar.** El nombre que verán los demás en su pantalla. Solo un nombre, no un número.
3. **Alias de CallerID numérico.** Otro número para mostrar en llamadas internas. Normalmente vacío.
4. **Alias SIP.** Un nombre fácil para llamar a la extensión por dirección SIP. Normalmente vacío.
5. **Detección de Estado en Cola.** Si la cola revisa si la extensión está libre. Deje **Usar Estado**.
6. **CID saliente.** El identificador que se envía al llamar hacia afuera. Vacío para usar el de la troncal.
7. **Opciones de marcado de Asterisk.** Ajustes técnicos de cómo suena la extensión. Normalmente se deja como está.
8. **Duración de timbrado.** Cuánto suena antes de ir al buzón de voz. Normalmente **Por defecto**.
9. **Duración de Timbrado Redirección de Llamada.** Cuánto suena una llamada desviada. Normalmente **Por defecto**.
10. **Límite Llamadas Salientes Simultáneas.** Máximo de llamadas hacia afuera al mismo tiempo; un número bajo protege contra abusos.
11. **Llamada en espera.** Si avisa de una segunda llamada mientras habla. Normalmente **Habilitar**.
12. **Auto Contestar Internas.** Con **Intercom**, las llamadas internas se contestan solas. Normalmente **Deshabilitar**.
13. **Filtrado de llamadas.** Pide a quien llama su nombre antes de pasar la llamada. Normalmente **Deshabilitar**.
14. **Marcado sin Pin.** Evita que esta extensión tenga que escribir el PIN de las rutas de salida. Normalmente **Deshabilitar**.
15. **CID de emergencia.** El número que se envía al marcar a emergencias. Solo si su proveedor lo indica.

![Nueva extensión WebRTC, parte 2](img/pbx/extensions-webrtc-02.png)

1. **Descripción del DID.** Un nombre para la línea directa, por ejemplo «Fax».
2. **Añadir DID entrante.** El número directo (DID) que llega a esta extensión, tal como lo entrega su proveedor. Vacío si no tiene.
3. **Añadir CID saliente.** Opcional: limita la línea directa a llamadas de cierto número. Normalmente vacío.
4. **secret.** La contraseña con la que el dispositivo se conecta. Use la que crea el sistema; cópiela con el botón de al lado.
5. **dtmfmode.** Cómo se envían los tonos de las teclas (DTMF). Deje el valor que propone el sistema.
6. **nat.** Si el dispositivo se conecta desde otra red (NAT). **Sí** funciona por lo general dentro y fuera de la oficina.
7. **Estado.** Enciende o apaga el buzón de voz de esta extensión.
8. **Contraseña del buzón de voz.** Clave numérica para escuchar los mensajes; se cambia con *98.
9. **Dirección de email.** El correo al que se envían los mensajes de voz.
10. **Dirección Email Secundaria.** Un correo adicional que recibe un aviso corto de cada mensaje.
11. **Enviar mensajes del buzón de voz adjuntos en el email.** Con **si**, el mensaje llega como archivo de audio en el correo.
12. **Decir CID.** Con **si**, se dice el número de quien llamó antes de cada mensaje.
13. **Decir fecha y hora.** Con **si**, se dice la fecha y la hora de cada mensaje.
14. **Eliminar mensaje de voz.** Con **si**, borra el mensaje después de enviarlo por correo. Normalmente **no**.
15. **Opciones del buzón de voz.** Ajustes avanzados separados por «|». Normalmente vacío.

![Nueva extensión WebRTC, parte 3](img/pbx/extensions-webrtc-03.png)

1. **Contexto del buzón de voz.** Ajuste interno; normalmente «default». Normalmente se deja como está.
2. **Código de idioma.** El idioma de las grabaciones de voz, por ejemplo «es». Vacío usa el idioma general.
3. **Llamadas Entrantes Externas.** Grabar las llamadas recibidas desde afuera: **Siempre**, **Indistinto** (deciden las reglas generales) o **Nunca**.
4. **Llamadas Salientes Externas.** Grabar las llamadas hechas hacia afuera. Normalmente **Indistinto**.
5. **Llamadas Entrantes Internas.** Grabar las llamadas recibidas de otras extensiones. Normalmente **Indistinto**.
6. **Llamadas Salientes Internas.** Grabar las llamadas hechas a otras extensiones. Normalmente **Indistinto**.
7. **Grabación a Demanda.** Permite empezar a grabar una llamada con una tecla. Viene en **Deshabilitar**.
8. **Política de Prioridad de Grabación.** Quién gana si dos extensiones tienen reglas de grabación distintas. Normalmente 10.
9. **Servicio de Dictado.** Enciende o apaga el dictado (notas de voz enviadas por correo). Viene **Deshabilitado**.
10. **Formato de Dictado.** Tipo de archivo de los dictados. Normalmente se deja como está.
11. **Dirección de Email.** El correo al que se envían los dictados.
12. **Localizador VmX™.** Menú en el saludo del buzón para que quien llama marque 0, 1 o 2 y vaya a otro destino. Viene **Deshabilitado**.
13. **Usar cuando.** En qué saludo aparece ese menú: **No disponible**, **Ocupado** o ambos.
14. **Instrucciones del buzón de voz.** Si se oyen las instrucciones normales del buzón tras el saludo, o solo un tono.

![Nueva extensión WebRTC, parte 4](img/pbx/extensions-webrtc-04.png)

1. **Al pulsar 0.** Destino al marcar 0 en el saludo; con **Ir al operador**, la operadora.
2. **Al pulsar 1.** Destino al marcar 1, por ejemplo el celular de la persona. Pruébelo.
3. **Al pulsar 2.** Destino al marcar 2. Grabe un saludo que lo explique y pruébelo.
4. **No Atiende.** Adónde va la llamada si nadie contesta. Normalmente el buzón de voz.
5. **Prefijo CID.** Texto que se agrega al nombre de quien llama al enviarlo a **No Atiende**. Normalmente vacío.
6. **Ocupado.** Adónde va la llamada si la extensión está ocupada o la rechaza. Normalmente el buzón de voz.
7. **Prefijo CID.** Texto que se agrega al nombre al enviarlo a **Ocupado**. Normalmente vacío.
8. **Inalcanzable.** Adónde va la llamada si el dispositivo está desconectado. Normalmente el buzón de voz.
9. **Prefijo CID.** Texto que se agrega al nombre al enviarlo a **Inalcanzable**. Normalmente vacío.


## Nueva extensión analógica (DAHDI)

**Para qué sirve.** Crea una extensión para un teléfono analógico (el teléfono tradicional de cable)
conectado a una tarjeta telefónica dentro de la central. Por ejemplo: el teléfono de la caseta de
vigilancia o una máquina de fax antigua.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Extensiones. Elija el tipo de dispositivo
DAHDI y pulse **Enviar**. Solo sirve si la central tiene una tarjeta con puertos para teléfonos.

> **¿Qué es FXS?** Es el tipo de puerto de la tarjeta donde se conecta un teléfono analógico. Cada
> puerto FXS es un «canal», y cada canal se asigna a una sola extensión.

### Paso a paso: crear la extensión 150 de Vigilancia

1. Entre a Extensiones, elija el tipo DAHDI y pulse **Enviar**.
2. Escriba `150` en **Extensión del usuario** y `Vigilancia` en **Nombre para mostrar**.
3. En **Canal**, elija el puerto donde está conectado el teléfono.
4. Pulse **Enviar** y luego **Aplicar cambios**.
5. Descuelgue el teléfono y llame a otra extensión para comprobarlo.

### Las opciones de la pantalla

Los campos son los mismos que en la extensión PJSIP, salvo **Canal**, que es propio de los
teléfonos analógicos. Esta extensión no tiene contraseña de dispositivo.

![Nueva extensión analógica (DAHDI), parte 1](img/pbx/extensions-dahdi-01.png)

1. **Extensión del usuario.** El número interno de la extensión, por ejemplo 102. Debe ser único.
2. **Nombre para mostrar.** El nombre que verán los demás en su pantalla. Solo un nombre, no un número.
3. **Alias de CallerID numérico.** Otro número para mostrar en llamadas internas. Normalmente vacío.
4. **Alias SIP.** Un nombre fácil para llamar a la extensión por dirección SIP. Normalmente vacío.
5. **Detección de Estado en Cola.** Si la cola revisa si la extensión está libre. Deje **Usar Estado**.
6. **CID saliente.** El identificador que se envía al llamar hacia afuera. Vacío para usar el de la troncal.
7. **Opciones de marcado de Asterisk.** Ajustes técnicos de cómo suena la extensión. Normalmente se deja como está.
8. **Duración de timbrado.** Cuánto suena antes de ir al buzón de voz. Normalmente **Por defecto**.
9. **Duración de Timbrado Redirección de Llamada.** Cuánto suena una llamada desviada. Normalmente **Por defecto**.
10. **Límite Llamadas Salientes Simultáneas.** Máximo de llamadas hacia afuera al mismo tiempo; un número bajo protege contra abusos.
11. **Llamada en espera.** Si avisa de una segunda llamada mientras habla. Normalmente **Habilitar**.
12. **Auto Contestar Internas.** Con **Intercom**, las llamadas internas se contestan solas. Normalmente **Deshabilitar**.
13. **Filtrado de llamadas.** Pide a quien llama su nombre antes de pasar la llamada. Normalmente **Deshabilitar**.
14. **Marcado sin Pin.** Evita que esta extensión tenga que escribir el PIN de las rutas de salida. Normalmente **Deshabilitar**.
15. **CID de emergencia.** El número que se envía al marcar a emergencias. Solo si su proveedor lo indica.

![Nueva extensión analógica (DAHDI), parte 2](img/pbx/extensions-dahdi-02.png)

1. **Descripción del DID.** Un nombre para la línea directa, por ejemplo «Fax».
2. **Añadir DID entrante.** El número directo (DID) que llega a esta extensión, tal como lo entrega su proveedor. Vacío si no tiene.
3. **Añadir CID saliente.** Opcional: limita la línea directa a llamadas de cierto número. Normalmente vacío.
4. **Estado.** Enciende o apaga el buzón de voz de esta extensión.
5. **Contraseña del buzón de voz.** Clave numérica para escuchar los mensajes; se cambia con *98.
6. **Dirección de email.** El correo al que se envían los mensajes de voz.
7. **Dirección Email Secundaria.** Un correo adicional que recibe un aviso corto de cada mensaje.
8. **Enviar mensajes del buzón de voz adjuntos en el email.** Con **si**, el mensaje llega como archivo de audio en el correo.
9. **Decir CID.** Con **si**, se dice el número de quien llamó antes de cada mensaje.
10. **Decir fecha y hora.** Con **si**, se dice la fecha y la hora de cada mensaje.
11. **Eliminar mensaje de voz.** Con **si**, borra el mensaje después de enviarlo por correo. Normalmente **no**.
12. **Opciones del buzón de voz.** Ajustes avanzados separados por «|». Normalmente vacío.
13. **Contexto del buzón de voz.** Ajuste interno; normalmente «default». Normalmente se deja como está.

![Nueva extensión analógica (DAHDI), parte 3](img/pbx/extensions-dahdi-03.png)

1. **Código de idioma.** El idioma de las grabaciones de voz, por ejemplo «es». Vacío usa el idioma general.
2. **Canal.** El canal FXS: el puerto de la tarjeta telefónica donde está conectado el teléfono analógico. Elija el puerto donde conectó el cable del teléfono.
3. **Llamadas Entrantes Externas.** Grabar las llamadas recibidas desde afuera: **Siempre**, **Indistinto** (deciden las reglas generales) o **Nunca**.
4. **Llamadas Salientes Externas.** Grabar las llamadas hechas hacia afuera. Normalmente **Indistinto**.
5. **Llamadas Entrantes Internas.** Grabar las llamadas recibidas de otras extensiones. Normalmente **Indistinto**.
6. **Llamadas Salientes Internas.** Grabar las llamadas hechas a otras extensiones. Normalmente **Indistinto**.
7. **Grabación a Demanda.** Permite empezar a grabar una llamada con una tecla. Viene en **Deshabilitar**.
8. **Política de Prioridad de Grabación.** Quién gana si dos extensiones tienen reglas de grabación distintas. Normalmente 10.
9. **Servicio de Dictado.** Enciende o apaga el dictado (notas de voz enviadas por correo). Viene **Deshabilitado**.
10. **Formato de Dictado.** Tipo de archivo de los dictados. Normalmente se deja como está.
11. **Dirección de Email.** El correo al que se envían los dictados.
12. **Localizador VmX™.** Menú en el saludo del buzón para que quien llama marque 0, 1 o 2 y vaya a otro destino. Viene **Deshabilitado**.
13. **Usar cuando.** En qué saludo aparece ese menú: **No disponible**, **Ocupado** o ambos.
14. **Instrucciones del buzón de voz.** Si se oyen las instrucciones normales del buzón tras el saludo, o solo un tono.

![Nueva extensión analógica (DAHDI), parte 4](img/pbx/extensions-dahdi-04.png)

1. **Al pulsar 0.** Destino al marcar 0 en el saludo; con **Ir al operador**, la operadora.
2. **Al pulsar 1.** Destino al marcar 1, por ejemplo el celular de la persona. Pruébelo.
3. **Al pulsar 2.** Destino al marcar 2. Grabe un saludo que lo explique y pruébelo.
4. **No Atiende.** Adónde va la llamada si nadie contesta. Normalmente el buzón de voz.
5. **Prefijo CID.** Texto que se agrega al nombre de quien llama al enviarlo a **No Atiende**. Normalmente vacío.
6. **Ocupado.** Adónde va la llamada si la extensión está ocupada o la rechaza. Normalmente el buzón de voz.
7. **Prefijo CID.** Texto que se agrega al nombre al enviarlo a **Ocupado**. Normalmente vacío.
8. **Inalcanzable.** Adónde va la llamada si el dispositivo está desconectado. Normalmente el buzón de voz.
9. **Prefijo CID.** Texto que se agrega al nombre al enviarlo a **Inalcanzable**. Normalmente vacío.


## Nueva extensión virtual

**Para qué sirve.** Crea una extensión que no tiene teléfono. Por ejemplo: un buzón de voz general
«Informes» para dejar mensajes, o un número interno que siempre desvía las llamadas al celular de un
vendedor que trabaja en la calle.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Extensiones. Elija el tipo de dispositivo
sin teléfono (virtual) y pulse **Enviar**.

### Paso a paso: crear un buzón general «Informes»

1. Entre a Extensiones, elija el tipo virtual y pulse **Enviar**.
2. Escriba `300` en **Extensión del usuario** y `Informes` en **Nombre para mostrar**.
3. En **Buzón de voz**, ponga **Estado** en **Habilitado**, escriba una contraseña y la dirección de
   correo que recibirá los mensajes.
4. Pulse **Enviar** y luego **Aplicar cambios**.

### Las opciones de la pantalla

Los campos son los mismos que en la extensión PJSIP, sin las opciones del dispositivo (no hay
teléfono que configurar).

![Nueva extensión virtual, parte 1](img/pbx/extensions-virtual-01.png)

1. **Extensión del usuario.** El número interno de la extensión, por ejemplo 102. Debe ser único.
2. **Nombre para mostrar.** El nombre que verán los demás en su pantalla. Solo un nombre, no un número.
3. **Alias de CallerID numérico.** Otro número para mostrar en llamadas internas. Normalmente vacío.
4. **Alias SIP.** Un nombre fácil para llamar a la extensión por dirección SIP. Normalmente vacío.
5. **Detección de Estado en Cola.** Si la cola revisa si la extensión está libre. Deje **Usar Estado**.
6. **CID saliente.** El identificador que se envía al llamar hacia afuera. Vacío para usar el de la troncal.
7. **Opciones de marcado de Asterisk.** Ajustes técnicos de cómo suena la extensión. Normalmente se deja como está.
8. **Duración de timbrado.** Cuánto suena antes de ir al buzón de voz. Normalmente **Por defecto**.
9. **Duración de Timbrado Redirección de Llamada.** Cuánto suena una llamada desviada. Normalmente **Por defecto**.
10. **Límite Llamadas Salientes Simultáneas.** Máximo de llamadas hacia afuera al mismo tiempo; un número bajo protege contra abusos.
11. **Llamada en espera.** Si avisa de una segunda llamada mientras habla. Normalmente **Habilitar**.
12. **Auto Contestar Internas.** Con **Intercom**, las llamadas internas se contestan solas. Normalmente **Deshabilitar**.
13. **Filtrado de llamadas.** Pide a quien llama su nombre antes de pasar la llamada. Normalmente **Deshabilitar**.
14. **Marcado sin Pin.** Evita que esta extensión tenga que escribir el PIN de las rutas de salida. Normalmente **Deshabilitar**.
15. **Descripción del DID.** Un nombre para la línea directa, por ejemplo «Fax».

![Nueva extensión virtual, parte 2](img/pbx/extensions-virtual-02.png)

1. **Añadir DID entrante.** El número directo (DID) que llega a esta extensión, tal como lo entrega su proveedor. Vacío si no tiene.
2. **Añadir CID saliente.** Opcional: limita la línea directa a llamadas de cierto número. Normalmente vacío.
3. **Estado.** Enciende o apaga el buzón de voz de esta extensión.
4. **Contraseña del buzón de voz.** Clave numérica para escuchar los mensajes; se cambia con *98.
5. **Dirección de email.** El correo al que se envían los mensajes de voz.
6. **Dirección Email Secundaria.** Un correo adicional que recibe un aviso corto de cada mensaje.
7. **Enviar mensajes del buzón de voz adjuntos en el email.** Con **si**, el mensaje llega como archivo de audio en el correo.
8. **Decir CID.** Con **si**, se dice el número de quien llamó antes de cada mensaje.
9. **Decir fecha y hora.** Con **si**, se dice la fecha y la hora de cada mensaje.
10. **Eliminar mensaje de voz.** Con **si**, borra el mensaje después de enviarlo por correo. Normalmente **no**.
11. **Opciones del buzón de voz.** Ajustes avanzados separados por «|». Normalmente vacío.
12. **Contexto del buzón de voz.** Ajuste interno; normalmente «default». Normalmente se deja como está.
13. **Código de idioma.** El idioma de las grabaciones de voz, por ejemplo «es». Vacío usa el idioma general.
14. **Llamadas Entrantes Externas.** Grabar las llamadas recibidas desde afuera: **Siempre**, **Indistinto** (deciden las reglas generales) o **Nunca**.

![Nueva extensión virtual, parte 3](img/pbx/extensions-virtual-03.png)

1. **Llamadas Salientes Externas.** Grabar las llamadas hechas hacia afuera. Normalmente **Indistinto**.
2. **Llamadas Entrantes Internas.** Grabar las llamadas recibidas de otras extensiones. Normalmente **Indistinto**.
3. **Llamadas Salientes Internas.** Grabar las llamadas hechas a otras extensiones. Normalmente **Indistinto**.
4. **Grabación a Demanda.** Permite empezar a grabar una llamada con una tecla. Viene en **Deshabilitar**.
5. **Política de Prioridad de Grabación.** Quién gana si dos extensiones tienen reglas de grabación distintas. Normalmente 10.
6. **Servicio de Dictado.** Enciende o apaga el dictado (notas de voz enviadas por correo). Viene **Deshabilitado**.
7. **Formato de Dictado.** Tipo de archivo de los dictados. Normalmente se deja como está.
8. **Dirección de Email.** El correo al que se envían los dictados.
9. **Localizador VmX™.** Menú en el saludo del buzón para que quien llama marque 0, 1 o 2 y vaya a otro destino. Viene **Deshabilitado**.
10. **Usar cuando.** En qué saludo aparece ese menú: **No disponible**, **Ocupado** o ambos.
11. **Instrucciones del buzón de voz.** Si se oyen las instrucciones normales del buzón tras el saludo, o solo un tono.
12. **Al pulsar 0.** Destino al marcar 0 en el saludo; con **Ir al operador**, la operadora.
13. **Al pulsar 1.** Destino al marcar 1, por ejemplo el celular de la persona. Pruébelo.
14. **Al pulsar 2.** Destino al marcar 2. Grabe un saludo que lo explique y pruébelo.

![Nueva extensión virtual, parte 4](img/pbx/extensions-virtual-04.png)

1. **No Atiende.** Adónde va la llamada si nadie contesta. Normalmente el buzón de voz.
2. **Prefijo CID.** Texto que se agrega al nombre de quien llama al enviarlo a **No Atiende**. Normalmente vacío.
3. **Ocupado.** Adónde va la llamada si la extensión está ocupada o la rechaza. Normalmente el buzón de voz.
4. **Prefijo CID.** Texto que se agrega al nombre al enviarlo a **Ocupado**. Normalmente vacío.
5. **Inalcanzable.** Adónde va la llamada si el dispositivo está desconectado. Normalmente el buzón de voz.
6. **Prefijo CID.** Texto que se agrega al nombre al enviarlo a **Inalcanzable**. Normalmente vacío.


## Configuración de extensiones

**Para qué sirve.** Es un informe que muestra, en una sola tabla, todas las extensiones y cómo
tienen sus servicios: llamada en espera, desvíos de llamadas, Sígueme y el localizador VmX. Sirve
para revisar de un vistazo, por ejemplo, quién dejó su teléfono desviado antes de salir de
vacaciones.

**Dónde está.** PBX › Configuración PBX › Informes › Configuración de extensiones.

### Paso a paso: revisar los desvíos activos

1. Entre a Configuración de extensiones.
2. Busque en la tabla la extensión que le interesa y revise sus servicios.
3. Si algo está mal, corríjalo desde la página de esa extensión.

### Las opciones de la pantalla

![Configuración de extensiones, parte 1](img/pbx/extensionsettings-01.png)




Esta pantalla no tiene campos para llenar: solo muestra la tabla. En la imagen aparece vacía porque
la central de ejemplo todavía no tenía extensiones; en su central verá una fila por extensión.

## Sígueme

**Para qué sirve.** Sígueme hace que una llamada a una extensión también busque a la persona en
otros lugares. Por ejemplo: cuando llaman al gerente, su extensión suena unos segundos y, si no
contesta, la llamada pasa a su celular o a otras extensiones; o suenan todos a la vez. Es parecido a
un grupo de timbrado, pero de una sola persona.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Sígueme.

### Paso a paso: activar Sígueme para una extensión

1. Entre a Sígueme.
2. Elija la extensión en la lista de la derecha (puede usar el **Buscar** de esa lista).
3. Ajuste a qué números debe buscar y durante cuánto tiempo.
4. Pulse **Enviar** y luego **Aplicar cambios**.
5. Pida a alguien que llame a esa extensión sin contestar y compruebe que suena el otro número.

### Las opciones de la pantalla

![Sígueme, parte 1](img/pbx/findmefollow-01.png)




La pantalla inicial solo pide «Elija una extensión del menú de navegación»: las opciones aparecen
después de elegir una extensión en la lista de la derecha. Los botones **Enviar**, **Restaurar** y **Volver** están abajo a la derecha.

## Buzones de voz

**Para qué sirve.** Muestra cuántos mensajes y saludos tiene guardados el buzón de voz de una
extensión, y permite borrarlos. Por ejemplo: alguien deja la empresa y usted quiere vaciar su buzón
antes de dar la extensión a otra persona.

**Dónde está.** PBX › Configuración PBX › Configuración › Administración de Buzones de Voz. Elija la
extensión en la lista de la derecha.

### Paso a paso: vaciar el buzón de una extensión

1. Entre a Administración de Buzones de Voz y elija la extensión.
2. Marque **Eliminar** junto a lo que quiera borrar (por ejemplo, **Cantidad de Mensajes**).
3. Pulse **Enviar** y luego **Aplicar cambios**.

### Las opciones de la pantalla

![Buzones de voz, parte 1](img/pbx/voicemail-01.png)

1. **Cantidad de Mensajes.** El total de mensajes del buzón; entre paréntesis, los que están en la bandeja de entrada y los que están en otras carpetas. Marque **Eliminar** para borrarlos.
2. **Nombres Grabados.** Cuántas grabaciones del nombre de la persona hay (la que se oye en el saludo). **Eliminar** la borra.
3. **Saludos de No Disponible.** Cuántos saludos para cuando no contesta hay grabados. **Eliminar** los borra.
4. **Saludos de Ocupado.** Cuántos saludos para cuando está ocupado hay grabados. **Eliminar** los borra.
5. **Saludos Temporales.** Cuántos saludos temporales hay (por ejemplo, «estoy de vacaciones hasta el lunes»). **Eliminar** los borra.
6. **Saludos Abandonados.** Saludos que la persona grabó pero no aceptó. Ocupan espacio y no se usan; puede borrarlos con **Eliminar** sin problema.


> **Importante.** Lo que se borra con **Eliminar** no se puede recuperar.

## Correo de voz masivo

**Para qué sirve.** Permite dejar un solo mensaje de voz que llega a los buzones de varias personas a
la vez. Por ejemplo: la gerencia marca el 500 y graba «Mañana la oficina abre a las diez»; el
mensaje aparece en el buzón de todo el personal.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Correo de Voz Masivo.

### Paso a paso: crear el grupo «Todo el personal»

1. Entre a Correo de Voz Masivo.
2. En **Número** deje o escriba `500`; en **Descripción**, `Todo el personal`.
3. Escriba una **Clave opcional** para que solo la gerencia pueda usarlo.
4. En **Lista de buzones de voz** elija los buzones de todo el personal.
5. Pulse **Enviar** y luego **Aplicar cambios**.
6. Marque 500 desde un teléfono, escriba la clave y grabe un mensaje de prueba.

### Las opciones de la pantalla

![Correo de voz masivo, parte 1](img/pbx/vmblast-01.png)

1. **Número.** El número que se marca para dejar un mensaje a todo el grupo, por ejemplo 500.
2. **Descripción.** Un nombre para reconocer el grupo, por ejemplo «Todo el personal».
3. **Etiqueta de Audio.** Lo que se le dice a quien llama para confirmar a qué grupo está dejando el mensaje. **Leer número de grupo** dice el número del grupo.
4. **Clave opcional.** Una clave numérica que se pide antes de dejar el mensaje, para que no cualquiera pueda enviar mensajes a todos. Recomendable si el grupo es grande.
5. **Lista de buzones de voz.** Los buzones de voz que recibirán el mensaje. Haga clic y elija uno o varios.
6. **Grupo predeterminado.** Solo puede haber un grupo predeterminado. Si lo activa, al crear o editar una extensión se puede agregar o quitar de este grupo directamente desde la página de la extensión.


## Imprimir extensiones

**Para qué sirve.** Arma una lista de todos los números internos que existen en la central
(extensiones, grupos, colas, códigos de función y otros), lista para imprimir. Por ejemplo: para
pegar junto a cada teléfono un directorio actualizado de la oficina.

**Dónde está.** PBX › Configuración PBX › Informes › Imprimir extensiones.

### Paso a paso: imprimir el directorio de extensiones

1. Entre a Imprimir extensiones.
2. Si solo quiere algunas, escriba un número en **Buscar** y elija el tipo de búsqueda.
3. En las casillas de la derecha, deje marcados solo los grupos de números que quiere en la hoja.
4. Abra la versión para imprimir de la lista e imprímala.

### Las opciones de la pantalla

![Imprimir extensiones, parte 1](img/pbx/printextensions-01.png)

1. **Buscar.** Reduce la lista a las extensiones que busca. **Buscar Extensión Exacta** abre directamente la página de edición de ese número. Las búsquedas por «expresión regular» (limitada o ilimitada) permiten patrones; por ejemplo, una búsqueda limitada de 20\d\d muestra todas las extensiones de 2000 a 2099. La página para imprimir muestra solo la lista filtrada. Las casillas de la derecha (por ejemplo **Lote de Parqueo** o **Códigos de función**) eligen qué grupos de números aparecen.


## Contraseñas débiles

**Para qué sirve.** Revisa las contraseñas con que se conectan los teléfonos y avisa si alguna es
débil (fácil de adivinar). Una contraseña débil permite que un extraño use su central para hacer
llamadas caras a cuenta de la empresa, por eso conviene revisar esta pantalla de vez en cuando.

**Dónde está.** PBX › Configuración PBX › Informes › Detección de contraseñas débiles.

### Paso a paso: revisar y corregir contraseñas débiles

1. Entre a Detección de contraseñas débiles.
2. Si la tabla dice «No se detectaron contraseñas débiles», no hay nada que hacer.
3. Si aparece alguna fila, abra esa extensión, cambie la contraseña por una larga con letras y
   números, pulse **Enviar** y luego **Aplicar cambios**.
4. Configure la contraseña nueva en el teléfono.

### Las opciones de la pantalla

![Contraseñas débiles, parte 1](img/pbx/weakpasswords-01.png)




Esta pantalla no tiene campos para llenar. La tabla muestra, por cada problema encontrado, el
**Tipo** de cuenta, su **Nombre**, la **Contraseña** débil y un **Mensaje** que explica el
problema.

## Reinicio de teléfonos

**Para qué sirve.** Reinicia a distancia uno o varios teléfonos, sin tener que ir a desconectarlos.
Por ejemplo: después de un cambio en la configuración, para que todos los teléfonos de la oficina lo
tomen de una vez.

**Dónde está.** PBX › Configuración PBX › Administración › Reinicio de Teléfonos.

### Paso a paso: reiniciar todos los teléfonos

1. Entre a Reinicio de Teléfonos.
2. En **Lista de dispositivos** elija los teléfonos, o pulse **Selecciones todos**.
3. Pulse **Reiniciar Teléfonos**.

### Las opciones de la pantalla

![Reinicio de teléfonos, parte 1](img/pbx/restart-01.png)




La pantalla tiene una sola lista, **Lista de dispositivos**, donde se eligen los teléfonos; el botón
**Selecciones todos** los marca todos y **Reiniciar Teléfonos** envía la orden. Como advierte la
propia pantalla, el resultado depende de la marca del teléfono: algunos solo se reinician si su
configuración cambió o si hay una versión nueva de su programa interno.

> **Consejo.** Reinicie los teléfonos fuera del horario de atención, cuando nadie esté hablando.

## Resumen

- Una extensión es el número interno de una persona o puesto; cada una puede tener su buzón de voz.
- Use **PJSIP** para teléfonos IP y softphones, **WebRTC** para el navegador, **DAHDI** para
  teléfonos analógicos en una tarjeta y **virtual** cuando no hay teléfono.
- Para crear una extensión bastan el número, el nombre y, si lo desea, el buzón de voz; el resto
  puede quedarse como viene.
- Nunca cambie la contraseña de un teléfono por una fácil; revise **Detección de contraseñas
  débiles** de vez en cuando.
- **Sígueme** busca a la persona en otros números; **Correo de Voz Masivo** deja un mensaje a muchos
  buzones a la vez; **Imprimir extensiones** da el directorio de la oficina.
- Después de cada cambio: **Enviar** y luego **Aplicar cambios**.
