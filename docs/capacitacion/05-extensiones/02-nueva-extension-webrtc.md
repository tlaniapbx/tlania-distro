<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Nueva extensión WebRTC

**Para qué sirve.** Crea una extensión que se usa desde el navegador de internet, sin teléfono ni
programa instalado. Por ejemplo: una persona que trabaja desde casa algunos días puede contestar las
llamadas de su extensión desde la computadora con unos audífonos.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Extensiones. Elija el tipo de dispositivo
WebRTC y pulse **Enviar**.

## Paso a paso: crear la extensión 102 para trabajo en casa

Entre a **PBX › Configuración PBX › Aplicaciones › Extensiones**.

### Paso 1. Elija el tipo WebRTC

![Elegir el dispositivo WebRTC](../img/pasos/ext-102-01-tipo.png)

1. **Dispositivo.** Abra la lista y elija **Dispositivo WebRTC PJSIP**.
2. **Enviar.** Abre el formulario de la extensión.

### Paso 2. Número y nombre

![Número y nombre de la extensión 102](../img/pasos/ext-102-02-numero-y-nombre.png)

1. **Extensión del usuario.** Escriba `102`.
2. **Nombre para mostrar.** Escriba `Trabajo en casa` (o el nombre de la persona).

### Paso 3. Buzón de voz

![Buzón de voz de la extensión 102](../img/pasos/ext-102-03-buzon.png)

1. **Estado.** Cámbielo a **Habilitado**.
2. **Contraseña del buzón de voz.** Escriba una clave numérica difícil de adivinar.

### Paso 4. Enviar y aplicar

Pulse **Enviar** (abajo a la derecha) y después **Aplicar Cambios**, como en la extensión PJSIP.

![Extensión 102 creada](../img/pasos/ext-102-05-aplicado.png)

1. **102: Trabajo en casa.** La extensión ya está en la lista y la central la usa.

## Cómo se usa desde el navegador

Tlania 0.1.0 alpha no trae una página de teléfono web: la extensión WebRTC se usa con un **cliente
WebRTC**, una página web que hace de teléfono. El técnico la elige y la deja lista; la persona solo
abre la página y escribe su extensión. El cliente pide estos datos:

| Lo que pide el cliente | Qué escribir |
|---|---|
| Servidor WebSocket (WSS) | `wss://<dirección de la central>:8089/ws` |
| Usuario | El número de la extensión, por ejemplo `102` |
| Contraseña | El **secret** de la extensión |
| Dominio | La dirección de la central |

> **Importante.** El navegador solo se conecta si confía en el certificado de la central. Con el
> certificado que trae Tlania al instalarse, cada navegador debe aceptar una vez la excepción en
> `https://<dirección de la central>:8089/`. El técnico tiene los detalles en el
> [manual de WebRTC](../../manual/13-webrtc.md).

> **Cómo comprobar que funciona.** Marque `*43` (prueba de eco): oirá su propia voz. En la central de
> prueba, la extensión 102 se registró desde un navegador Chrome y llamó a la prueba de eco: el audio
> fue cifrado en los dos sentidos y el eco devolvió el sonido del micrófono.

## Las opciones de la pantalla

Los campos son los mismos que en la extensión PJSIP; aquí se resumen. Si necesita más detalle, vea
la sección anterior.

![Nueva extensión WebRTC, parte 1](../img/pbx/extensions-webrtc-01.png)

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

![Nueva extensión WebRTC, parte 2](../img/pbx/extensions-webrtc-02.png)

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

![Nueva extensión WebRTC, parte 3](../img/pbx/extensions-webrtc-03.png)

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

![Nueva extensión WebRTC, parte 4](../img/pbx/extensions-webrtc-04.png)

1. **Al pulsar 0.** Destino al marcar 0 en el saludo; con **Ir al operador**, la operadora.
2. **Al pulsar 1.** Destino al marcar 1, por ejemplo el celular de la persona. Pruébelo.
3. **Al pulsar 2.** Destino al marcar 2. Grabe un saludo que lo explique y pruébelo.
4. **No Atiende.** Adónde va la llamada si nadie contesta. Normalmente el buzón de voz.
5. **Prefijo CID.** Texto que se agrega al nombre de quien llama al enviarlo a **No Atiende**. Normalmente vacío.
6. **Ocupado.** Adónde va la llamada si la extensión está ocupada o la rechaza. Normalmente el buzón de voz.
7. **Prefijo CID.** Texto que se agrega al nombre al enviarlo a **Ocupado**. Normalmente vacío.
8. **Inalcanzable.** Adónde va la llamada si el dispositivo está desconectado. Normalmente el buzón de voz.
9. **Prefijo CID.** Texto que se agrega al nombre al enviarlo a **Inalcanzable**. Normalmente vacío.

---

[← Anterior](01-nueva-extension-pjsip.md) · [Inicio](../README.md) · [El PBX: extensiones y teléfonos](00-extensiones.md) · [Siguiente →](03-nueva-extension-analogica-dahdi.md)
