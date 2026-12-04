<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Enviar por otro servidor (SMTP remoto)

**Para qué sirve.** Enviar el correo de la central a través del servidor de su proveedor de correo.
Sirve cuando su proveedor de internet bloquea el envío directo, o para que los avisos de la central
no lleguen como spam.

**Dónde está.** Correo Electrónico › SMTP Remoto.

Arriba hay un interruptor de estado, apagado de fábrica. Enciéndalo después de llenar los datos.

![SMTP remoto](../../manual/img/ui/correo/09-smtp-remoto.png)

1. **Guardar.** Aplica los cambios.
2. **Proveedor.** Elija uno de la lista para llenar el servidor solo, u *OTRO* para escribirlo.
3. **Servidor de salida.** El nombre del servidor que le dio su proveedor de correo.
4. **Puerto.** El que indique su proveedor (de fábrica, 25).
5. **Usuario.** La cuenta con la que se entra a ese servidor, por ejemplo `avisos@su-empresa.com`.
6. **Contraseña.** La de esa cuenta. Debajo está la casilla para usar conexión segura (TLS).

> **Nota.** Esta función no se probó con un servidor real en la central de prueba, para no cambiar
> por dónde sale su correo.

---

[← Anterior](04-antispam-y-relay.md) · [Inicio](../README.md) · [Correo electrónico](00-correo.md) · [Siguiente →](06-listas-y-estadisticas.md)
