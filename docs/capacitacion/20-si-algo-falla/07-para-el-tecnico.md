<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Para el técnico: comandos de diagnóstico

**Para quién es.** Para quien da soporte y puede entrar a la consola de la central (por SSH o en el
equipo) como `root`. Los comandos de esta página solo consultan; ninguno cambia la configuración,
salvo el de desbloquear una dirección.

**Antes de empezar.** Esta versión usa Asterisk con PJSIP. Los comandos `sip show peers` y
`sip show registry` de las centrales antiguas con `chan_sip` ya no existen: use los de
`pjsip`.

## Teléfonos y troncales

| Para saber | Comando |
| --- | --- |
| Qué teléfonos están conectados, desde dónde y con qué retardo | `asterisk -rx "pjsip show contacts"` |
| El estado de una extensión (por ejemplo la 103) | `asterisk -rx "pjsip show endpoint 103"` |
| Si la central está registrada con un proveedor por Internet | `asterisk -rx "pjsip show registrations"` |
| Las llamadas en curso | `asterisk -rx "core show channels"` |

## Línea analógica (tarjeta DAHDI)

| Para saber | Comando |
| --- | --- |
| Si la tarjeta está bien (columna **Alarms** en `OK`) | `asterisk -rx "dahdi show status"` |
| El estado de cada puerto (**Red Alarm** = puerto sin línea) | `asterisk -rx "dahdi show channels"` |
| Un puerto en detalle (por ejemplo el 3) | `asterisk -rx "dahdi show channel 3"` |

## Bloqueos de Fail2ban

| Para | Comando |
| --- | --- |
| Ver las direcciones bloqueadas por fallas de registro | `fail2ban-client status asterisk` |
| Desbloquear una dirección | `fail2ban-client set asterisk unbanip <dirección>` |

## Registros

El registro completo de Asterisk está en `/var/log/asterisk/full`. Para seguir una llamada en vivo,
deje corriendo `tail -f /var/log/asterisk/full` y haga la llamada: cada línea `Executing` es un paso
del plan de marcado. También se puede ver desde la web:

![Registros de Asterisk](../img/pbx/logfiles-01.png)

- Elija el archivo **full** y cuántas líneas ver, y pulse **Mostrar**.
- Vea [Registros de Asterisk](02-registros-de-asterisk.md).

## Probar sin un teléfono a la mano

Para hacer sonar una extensión y reproducirle la música en espera durante 10 segundos:

```
asterisk -rx "channel originate Local/103@from-internal application MusicOnHold default,10"
```

Si la extensión suena y se oye la música, la central, la extensión y el audio están bien.

## Cómo comprobar que funciona

`asterisk -rx "pjsip show contacts"` debe listar cada teléfono como `Avail`, y
`asterisk -rx "dahdi show status"` debe mostrar la tarjeta en `OK`. Todos estos comandos se probaron en la central
de laboratorio con Tlania 0.1.0-alpha.4.

---

[← Anterior](06-llaman-y-nadie-contesta.md) · [Inicio](../README.md) · [El PBX: diagnóstico y estado](00-si-algo-falla.md)
