<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Nueva extensión PJSIP

**Para qué sirve.** Crea una extensión para un teléfono IP o un softphone. Por ejemplo: llega una
nueva recepcionista y le instalan un teléfono de escritorio; usted crea la extensión 101 «Recepción»,
con su buzón de voz, y el técnico configura el teléfono con el número y la contraseña de la extensión.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Extensiones. Elija el tipo de dispositivo
PJSIP y pulse **Enviar** para abrir el formulario.

## Paso a paso: crear la extensión 101 de Recepción con buzón de voz

Entre a **PBX › Configuración PBX** y, en el menú interno, a **Aplicaciones › Extensiones**.

### Paso 1. Elija el tipo de dispositivo

![Elegir el tipo de dispositivo](../img/pasos/ext-101-01-tipo.png)

1. **Dispositivo.** Deje **Dispositivo PJSIP genérico**, el tipo para teléfonos IP y softphones.
2. **Enviar.** Abre el formulario de la extensión.

### Paso 2. Número y nombre

![Número y nombre de la extensión](../img/pasos/ext-101-02-numero-y-nombre.png)

1. **Extensión del usuario.** Escriba `101`.
2. **Nombre para mostrar.** Escriba `Recepción`.

Deje el campo **secret** como viene: es la contraseña del teléfono. Cópiela con el botón de al lado
y entréguela solo a quien configure el teléfono. En las imágenes de esta guía aparece tapada.

### Paso 3. Buzón de voz

Baje hasta la sección **Buzón de voz**.

![Buzón de voz de la extensión](../img/pasos/ext-101-03-buzon.png)

1. **Estado.** Cámbielo a **Habilitado**.
2. **Contraseña del buzón de voz.** Escriba una clave numérica que no sea fácil de adivinar (evite
   1234 o el mismo número de la extensión).

Si quiere recibir los mensajes por correo, escriba la **Dirección de email** y ponga en **si** la
opción **Enviar mensajes del buzón de voz adjuntos en el email**.

### Paso 4. Guarde la extensión

![Botón Enviar](../img/pasos/ext-101-04-enviar.png)

1. **Enviar.** Abajo a la derecha. Guarda la extensión.

### Paso 5. Aplique los cambios

![Aplicar cambios](../img/pasos/ext-101-05-aplicar.png)

1. **Aplicar Cambios.** El botón con letras rojas aparece al inicio del menú interno cuando hay
   cambios guardados que la central todavía no usa. Púlselo.
2. **101: Recepción.** La extensión nueva ya aparece en la lista de la derecha.

### Paso 6. Listo

![Extensión creada](../img/pasos/ext-101-06-aplicado.png)

1. **101: Recepción.** El botón **Aplicar Cambios** desapareció: la central ya usa la extensión.
   Púlsela en la lista para volver a abrirla y cambiar algo.

## Cómo comprobar que funciona

Llame a la extensión 101 desde otra extensión y compruebe que suena y que, si no contesta, pasa al
buzón de voz. Para conectar un teléfono vea [Conectar un softphone](12-conectar-un-softphone.md).

## Las opciones de la pantalla

El formulario es largo. Casi todos los campos pueden quedarse como vienen; los únicos
indispensables son el número, el nombre y, si lo desea, el buzón de voz.

![Nueva extensión PJSIP, parte 1](../img/pbx/extensions-pjsip-01.png)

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

![Nueva extensión PJSIP, parte 2](../img/pbx/extensions-pjsip-02.png)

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

![Nueva extensión PJSIP, parte 3](../img/pbx/extensions-pjsip-03.png)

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

![Nueva extensión PJSIP, parte 4](../img/pbx/extensions-pjsip-04.png)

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

---

[← Anterior](00-extensiones.md) · [Inicio](../README.md) · [El PBX: extensiones y teléfonos](00-extensiones.md) · [Siguiente →](02-nueva-extension-webrtc.md)
