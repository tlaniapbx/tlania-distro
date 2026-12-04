<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Golpeo de puertos

**Para qué sirve.** El golpeo de puertos (*port knocking*) es como una puerta con llamada secreta:
un puerto permanece oculto hasta que el usuario autorizado «toca» antes una secuencia de puertos. Así
un servicio queda invisible para quien no conoce la secuencia.

**Dónde está.** Seguridad › Cortafuegos › Interfaces Golpeo de Puertos y Usuarios Golpeo de Puertos.

> **Importante.** En la prueba de laboratorio solo se consultaron estas pantallas: no se cambiaron reglas del cortafuegos, ni Fail2Ban, ni el golpeo de puertos. Antes de cambiar algo, tenga a la mano una consola local (teclado y pantalla en el servidor) y una copia de respaldo, porque un error puede dejarlo sin acceso a la interfaz web.

> **Importante.** No active el golpeo en los puertos de la interfaz web ni de acceso remoto desde los
> que usted administra la central: quedaría sin acceso hasta tocar la secuencia.

## Interfaces

![Interfaces del golpeo de puertos](../../manual/img/ui/seguridad/11-golpeo-interfaces.png)

1. **Quita la protección de la interfaz marcada.** Marque la fila y pulse el botón.
2. **Interfaz, protección y puerto que se debe tocar.** Las interfaces donde el golpeo está activo.

## Usuarios

![Usuarios del golpeo de puertos](../../manual/img/ui/seguridad/12-golpeo-usuarios.png)

1. **Revoca las autorizaciones marcadas.**
2. **Autoriza a un usuario nuevo.**
3. **Usuarios y puertos que tienen autorizados.**

![Autorizar un usuario](../../manual/img/ui/seguridad/13-golpeo-usuario-nuevo.png)

1. **Marca cada puerto que el usuario puede abrir.** Hay una casilla por puerto.
2. **Aplica los cambios.**

Solo aparecen los usuarios de la central que todavía no tienen autorización.

---

[← Anterior](04-puertos-y-lista-blanca.md) · [Inicio](../README.md) · [Seguridad](00-seguridad.md) · [Siguiente →](06-geoip.md)
