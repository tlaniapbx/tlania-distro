<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Buzón de voz que llega al correo

**Qué logra.** Cuando alguien deja un mensaje, el buzón lo manda por correo electrónico con el audio adjunto.

**Antes de empezar.** La extensión con su buzón de voz y una cuenta de correo (en la propia central o en otro servidor).

## Pasos

1. Cree el dominio y la cuenta de correo. Qué es un dominio y qué escribir se explica en [Correo electrónico](../14-correo/00-correo.md). Vea [Dominio y cuentas](../14-correo/01-dominio-y-cuentas.md).
2. Abra la extensión (**PBX › Configuración PBX › Aplicaciones › Extensiones**), baje a **Buzón de voz**, compruebe que esté **Habilitado**, escriba la **Dirección de email** y ponga en **sí** «Enviar mensajes del buzón de voz adjuntos en el email». Pulse **Enviar** y **Aplicar Cambios**. Vea la sección «Recibir los mensajes de voz por correo» de [Buzones de voz](../05-extensiones/07-buzones-de-voz.md).
3. Abra **Correo Electrónico › Webmail** y entre con la dirección completa (por ejemplo `recepcion@oficina.example`) y la contraseña de la cuenta. Vea [Webmail](../14-correo/02-webmail.md).

## Cómo se ve al terminar

![El mensaje de voz en el correo](../img/pasos/vm-correo-06-mensaje.png)

1. **El mensaje.** El aviso de mensaje de voz en la bandeja de entrada.
2. **El contenido.** El texto del aviso y el audio adjunto.

## Cómo comprobar que funciona

Desde otra extensión marque `*` y el número del buzón (por ejemplo `*300`) o llame a la extensión y deje que pase al buzón; deje un mensaje y revise el Webmail: debe llegar en menos de un minuto.

> **Nota.** En la versión 0.1.0-alpha.4 el texto del aviso llega en inglés y su enlace no abre (falla
> PBA-012, corregida pero todavía no incluida en la ISO). El audio adjunto sí llega y se escucha. En el laboratorio, el mensaje del buzón 300 llegó a la cuenta de recepción con el audio adjunto.

---

[← Anterior](04-llamar-a-celulares.md) · [Inicio](../README.md) · [Recetas](00-recetas.md) · [Siguiente →](06-cola-con-musica.md)
