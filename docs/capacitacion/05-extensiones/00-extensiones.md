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

## En esta parte

1. [Nueva extensión PJSIP](01-nueva-extension-pjsip.md)
2. [Nueva extensión WebRTC](02-nueva-extension-webrtc.md)
3. [Nueva extensión analógica (DAHDI)](03-nueva-extension-analogica-dahdi.md)
4. [Nueva extensión virtual](04-nueva-extension-virtual.md)
5. [Configuración de extensiones](05-configuracion-de-extensiones.md)
6. [Sígueme](06-sigueme.md)
7. [Buzones de voz](07-buzones-de-voz.md)
8. [Correo de voz masivo](08-correo-de-voz-masivo.md)
9. [Imprimir extensiones](09-imprimir-extensiones.md)
10. [Contraseñas débiles](10-contrasenas-debiles.md)
11. [Reinicio de teléfonos](11-reinicio-de-telefonos.md)
12. [Conectar un softphone (Linphone)](12-conectar-un-softphone.md)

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

---

[Inicio](../README.md) · [El PBX: extensiones y teléfonos](00-extensiones.md) · [Siguiente →](01-nueva-extension-pjsip.md)
