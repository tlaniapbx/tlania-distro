<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# El teléfono no suena o no puede llamar

**Qué se nota.** Un teléfono no recibe llamadas, al marcar no pasa nada o la pantalla del teléfono
dice «No registrado», «Error de registro» o algo parecido.

**Antes de empezar.** Revise lo sencillo: que el teléfono tenga corriente y su cable de red bien
conectado, y que los demás teléfonos sí funcionen. Si **ningún** teléfono funciona, vaya a
[Información de Asterisk](01-informacion-de-asterisk.md) y avise al técnico.

## Paso 1. ¿La central ve el teléfono?

Abra **PBX › Panel del Operador** y busque la extensión.

![Panel del operador](../img/pasos/panel-01-llamada.png)

1. **Extensiones en línea.** Los teléfonos que la central ve conectados.
2. **Extensiones fuera de línea.** Si su extensión está aquí, la central no la ve: siga con el paso 2.
3. **Llamada activa.** Si el teléfono aparece en línea y aun así no suena, revise que nadie haya activado «No molestar» (`*78`) o un desvío (`*72`): márquelos en ese teléfono para quitarlos (`*79` y `*73`).

## Paso 2. Revisar los datos de la cuenta en el teléfono

El teléfono necesita exactamente estos datos: la dirección de la central, el número de extensión y su
contraseña (el campo *secret* de la extensión). Una sola letra distinta basta para que no se
conecte. Vea [Conectar un teléfono de software](../05-extensiones/12-conectar-un-softphone.md).

![Cuenta en el teléfono](../img/pasos/linphone-03-cuenta-activa.png)

1. **Cuenta de la extensión.** Si la cuenta tiene un aviso de error, revise usuario, dominio y contraseña.
2. **OK.** Guarde y espere unos segundos a que la cuenta se conecte.

## Paso 3. ¿La central bloqueó al teléfono?

Si el teléfono intentó conectarse **cinco veces** con una contraseña equivocada en diez minutos, la
central bloquea su dirección durante **12 horas**. El bloqueo es para toda la dirección: si varios
teléfonos o una computadora salen por la misma dirección, todos quedan sin servicio, incluida la
página web de la central.

Abra **Seguridad › Fail2Ban › IPs Bloqueadas**:

![Dirección bloqueada](../img/pasos/f2b-01-bloqueada.png)

1. **Marcar la IP.** Si aparece la dirección del teléfono, corrija primero la contraseña en el teléfono y después márquela.
2. **Desbloquear.** Quita el bloqueo. Vea [Fail2ban](../13-seguridad/07-fail2ban.md).

> **Importante.** Si desbloquea sin corregir la contraseña, el teléfono vuelve a fallar y a quedar
> bloqueado en minutos.

## Cómo comprobar que se resolvió

La extensión aparece en **Extensiones en línea** del Panel del Operador y una llamada desde otra
extensión la hace sonar.

---

[← Anterior](03-informe-php.md) · [Inicio](../README.md) · [El PBX: diagnóstico y estado](00-si-algo-falla.md) · [Siguiente →](05-no-salen-llamadas.md)
