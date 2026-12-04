<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Buzones de voz

**Para qué sirve.** Muestra cuántos mensajes y saludos tiene guardados el buzón de voz de una
extensión, y permite borrarlos. Por ejemplo: alguien deja la empresa y usted quiere vaciar su buzón
antes de dar la extensión a otra persona.

**Dónde está.** PBX › Configuración PBX › Configuración › Administración de Buzones de Voz. Elija la
extensión en la lista de la derecha.

## Paso a paso: vaciar el buzón de una extensión

1. Entre a Administración de Buzones de Voz y elija la extensión.
2. Marque **Eliminar** junto a lo que quiera borrar (por ejemplo, **Cantidad de Mensajes**).
3. Pulse **Enviar** y luego **Aplicar cambios**.

## Paso a paso: recibir los mensajes de voz por correo

Cada mensaje nuevo puede llegar como correo, con el audio adjunto. En el ejemplo, los mensajes del
buzón 300 (Informes) llegan a `recepcion@oficina.example`, una cuenta del servidor de correo de Tlania.

### Paso 1. Poner la dirección en la extensión

Entre a **PBX › Configuración PBX › Aplicaciones › Extensiones**, elija la extensión y baje hasta
**Buzón de voz**.

![Correo del buzón de voz](../img/pasos/vm-correo-01-direccion.png)

1. **Dirección de email.** El correo que recibe los avisos.
2. **Enviar mensajes del buzón de voz adjuntos en el email.** Pulse **sí** para que el audio vaya
   adjunto.

### Paso 2. Enviar y aplicar

![Aplicar Cambios](../img/pasos/vm-correo-02-aplicar.png)

1. **Aplicar Cambios.** Pulse **Enviar** al pie del formulario y después **Aplicar Cambios**.

![Extensión 300 guardada](../img/pasos/vm-correo-03-aplicado.png)

1. **300.** La extensión queda guardada con su correo.

### Paso 3. Revisar el correo

Pida a alguien que deje un mensaje (o marque `*` y el número del buzón, por ejemplo `*300`, para
dejar uno usted). Luego abra el correo; en el ejemplo, en **Correo Electrónico › Webmail**.

![Entrar al Webmail](../img/pasos/vm-correo-04-webmail.png)

1. **Usuario.** La dirección completa de la cuenta.
2. **Contraseña.** La de la cuenta de correo.
3. **Iniciar sesión.** Púlselo.

![El aviso en la bandeja](../img/pasos/vm-correo-06-mensaje.png)

1. **El aviso.** Llega de «Tlania PBX» con el asunto «Nuevo mensaje de voz en el buzón 300».
2. **El mensaje.** Dice quién llamó, cuánto duró y cuándo, y trae el audio adjunto (`msg0002.wav`).

> **Cómo comprobar que funciona.** En la central de prueba, la 104 dejó un mensaje en el buzón 300 y
> el correo llegó al momento a `recepcion@oficina.example` con el audio adjunto. Con la alpha.4 el
> texto del aviso sale en inglés y con un enlace que no abre (falla PBA-012); la imagen ya muestra
> el aviso corregido, que llega con la siguiente versión.

## Las opciones de la pantalla

![Buzones de voz, parte 1](../img/pbx/voicemail-01.png)

1. **Cantidad de Mensajes.** El total de mensajes del buzón; entre paréntesis, los que están en la bandeja de entrada y los que están en otras carpetas. Marque **Eliminar** para borrarlos.
2. **Nombres Grabados.** Cuántas grabaciones del nombre de la persona hay (la que se oye en el saludo). **Eliminar** la borra.
3. **Saludos de No Disponible.** Cuántos saludos para cuando no contesta hay grabados. **Eliminar** los borra.
4. **Saludos de Ocupado.** Cuántos saludos para cuando está ocupado hay grabados. **Eliminar** los borra.
5. **Saludos Temporales.** Cuántos saludos temporales hay (por ejemplo, «estoy de vacaciones hasta el lunes»). **Eliminar** los borra.
6. **Saludos Abandonados.** Saludos que la persona grabó pero no aceptó. Ocupan espacio y no se usan; puede borrarlos con **Eliminar** sin problema.


> **Importante.** Lo que se borra con **Eliminar** no se puede recuperar.

---

[← Anterior](06-sigueme.md) · [Inicio](../README.md) · [El PBX: extensiones y teléfonos](00-extensiones.md) · [Siguiente →](08-correo-de-voz-masivo.md)
