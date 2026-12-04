<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Conectar un teléfono o softphone a una extensión

**Qué logra.** Usar un teléfono IP, un programa en la computadora o el navegador como teléfono de una extensión.

**Antes de empezar.** La extensión creada y su contraseña (*secret*).

## Pasos

1. Cree la extensión. Vea [Nueva extensión PJSIP](../05-extensiones/01-nueva-extension-pjsip.md).
2. Configure Linphone u otro teléfono con la dirección de la central, el número y la contraseña. Vea [Conectar un softphone](../05-extensiones/12-conectar-un-softphone.md).
3. Para hablar desde el navegador, use una extensión WebRTC. Vea [Nueva extensión WebRTC](../05-extensiones/02-nueva-extension-webrtc.md).

## Cómo se ve al terminar

![Linphone en una llamada](../img/pasos/linphone-05-en-llamada.png)

1. **Tiempo y número.** Cuánto lleva la llamada y a quién llamó.
2. **Micrófono.** Silencia su micrófono.
3. **Colgar.** Termina la llamada.

## Cómo comprobar que funciona

Marque `*43` (prueba de eco): debe oír su propia voz. En el laboratorio, la 101 se conectó con Linphone y la 102 desde el navegador, y las dos hablaron con otras extensiones.

---

[← Anterior](07-grabar-llamadas.md) · [Inicio](../README.md) · [Recetas](00-recetas.md) · [Siguiente →](09-respaldar-y-restaurar.md)
