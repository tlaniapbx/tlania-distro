<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Anuncios

**Para qué sirve.** Un anuncio reproduce un mensaje y después envía la llamada a otro destino. Por
ejemplo: «Gracias por llamar. Esta llamada puede ser grabada», y luego pasa al menú. También sirve para
el aviso de «estamos cerrados» fuera de horario.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Anuncios.

## Paso a paso: aviso de cerrado

Antes, suba el aviso en [Grabaciones del sistema](05-grabaciones-del-sistema.md). Después entre a
**PBX › Configuración PBX › Aplicaciones › Anuncios**.

### Paso 1. Nombre y grabación

![Descripción y grabación del anuncio](../img/pasos/anuncio-01-grabacion.png)

1. **Descripción.** Escriba «Aviso cerrado».
2. **Grabación.** Elija `aviso-cerrado`.

### Paso 2. Qué pasa al terminar el aviso

![Destino tras el anuncio](../img/pasos/anuncio-02-destino.png)

1. **Tipo de destino.** Elija **Buzón de voz**, para que la persona pueda dejar un mensaje.
2. **Buzón.** Elija **<300> Informes (sin mensaje)**. «Sin mensaje» evita que, después del aviso,
   suene además el saludo del buzón.
3. **Enviar.** Pulse **Enviar** y después **Aplicar Cambios**.

![Anuncio creado](../img/pasos/anuncio-03-aplicado.png)

1. **Aviso cerrado.** El anuncio ya está en la lista.

## Las opciones de la pantalla

![Anuncios, parte 1](../img/pbx/announcement-01.png)

1. **Descripción.** El nombre del anuncio, por ejemplo «Aviso cerrado».
2. **Grabación.** El mensaje que se reproduce. Las grabaciones se crean en
   [Grabaciones del sistema](05-grabaciones-del-sistema.md).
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

---

[← Anterior](03-ivr-menu-de-voz.md) · [Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md) · [Siguiente →](05-grabaciones-del-sistema.md)
