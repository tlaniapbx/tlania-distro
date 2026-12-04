<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Fail2Ban

**Para qué sirve.** Fail2Ban vigila los intentos de entrada y, si una dirección falla demasiadas
veces (por ejemplo, contraseña equivocada), la bloquea durante unas horas. Cada servicio vigilado
tiene su «cárcel» (*jail*): asterisk, sshd, postfix, apache y cyrus.

**Dónde está.** Seguridad › Fail2Ban › Administrador y Seguridad › Fail2Ban › IPs Bloqueadas.

> **Importante.** En la prueba de laboratorio solo se consultaron estas pantallas: no se cambiaron reglas del cortafuegos, ni Fail2Ban, ni el golpeo de puertos. Antes de cambiar algo, tenga a la mano una consola local (teclado y pantalla en el servidor) y una copia de respaldo, porque un error puede dejarlo sin acceso a la interfaz web.

## Administrador

![Administrador de Fail2Ban](../../manual/img/ui/seguridad/16-fail2ban-administrador.png)

1. **Desactivar fail2ban.** Apaga o enciende Fail2Ban.
2. **Cárcel, intentos fallidos, tiempo de bloqueo, lista blanca y estado.** Una fila por cárcel.
3. **Ver.** Muestra el detalle de la cárcel.

> **Importante.** La lista blanca de fábrica solo contiene las direcciones del propio servidor. La
> dirección desde la que usted administra no está protegida (SEG-005): si falla varias veces, puede
> quedar bloqueado. Agréguela a la lista blanca de la cárcel.

> **Nota.** Falla SEG-000: abrir la Configuración PBX varias veces seguidas podía bloquear al
> administrador 12 horas. Existe reparación, pero aún no viene en la instalación.

## Detalle de una cárcel

![Detalle de una cárcel de Fail2Ban](../../manual/img/ui/seguridad/18-fail2ban-carcel.png)

1. **Nro Intentos Fallidos.** Cuántos fallos de contraseña se permiten antes de bloquear.
2. **Tiempo de Bloqueo (horas).** Cuánto dura el bloqueo.
3. **Lista Blanca.** Direcciones que esta cárcel nunca bloquea.
4. **Activada.** Indica si la cárcel está encendida.
5. **Modificar.** Guarda los cambios.

Arriba, **Nombre** dice qué cárcel está viendo (en la imagen, `asterisk`, la que vigila los teléfonos).
Pocos intentos y muchas horas son más estrictos, pero bloquean antes a quien se equivoca de contraseña.

## IPs bloqueadas

![IPs bloqueadas](../../manual/img/ui/seguridad/17-fail2ban-bloqueadas.png)

1. **Desbloquea las direcciones marcadas.** La página pide confirmación.
2. **Cárcel, dirección y país de cada IP bloqueada.**

> **Consejo.** Si usted se bloquea, otro administrador (o la consola del servidor) puede liberarlo
> desde esta pantalla.

## Paso a paso: desbloquear una dirección

### Paso 1. Marcar la dirección

![Fail2ban: IP bloqueada](../img/pasos/f2b-01-bloqueada.png)

1. **Marcar la IP.** La casilla de la fila de la dirección bloqueada. La columna **Jaula** dice qué
   servicio la bloqueó; aquí, `asterisk`, por contraseñas de extensión equivocadas.
2. **Desbloquear.** Pide confirmación: «¿Seguro que desea desbloquear las direcciones marcadas?».

### Paso 2. Confirmar

![Fail2ban: IP desbloqueada](../img/pasos/f2b-02-desbloqueada.png)

1. **Lista vacía.** La dirección ya no está bloqueada y el mensaje dice «Desbloqueado correctamente».

> **Cómo comprobar que funciona.** En la central de prueba, un equipo intentó registrar la extensión
> 101 con una contraseña equivocada: al quinto intento la central lo bloqueó durante 12 horas y dejó
> de responderle, incluida la interfaz web. Al desbloquearlo desde esta pantalla volvió a entrar.

---

[← Anterior](06-geoip.md) · [Inicio](../README.md) · [Seguridad](00-seguridad.md) · [Siguiente →](../14-correo/00-correo.md)
