<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Antispam y redes que pueden enviar

**Para qué sirve.** Apartar el correo basura (spam) y decidir qué equipos pueden enviar correo a
otras empresas a través de la central.

**Dónde está.** Correo Electrónico › Antispam y Correo Electrónico › Relay.

## Antispam

Arriba hay un interruptor para encenderlo y un nivel del 1 al 10: con 1 atrapa más spam, pero
también marca por error más correo bueno; con 10 al revés. Si no está seguro, deje el nivel que trae.

![Antispam](../../manual/img/ui/correo/08-antispam.png)

1. **Guardar.** Aplica los cambios.
2. **Qué hacer con el spam.** *Marcar asunto* le agrega un texto al asunto; *Capturar spam* lo
   aparta.
3. **Texto del asunto.** Por ejemplo `[SPAM]`. Es obligatorio si eligió marcar el asunto.

## Relay

**¿Qué es el relay?** Permitir que un equipo use la central para enviar correo a direcciones de
otras empresas. Por seguridad, solo la propia central puede hacerlo de fábrica.

![Redes con permiso de relay](../../manual/img/ui/correo/06-relay.png)

1. **Redes permitidas.** Una por línea, como `192.0.2.0/24` (toda la red de la oficina; use la de su red).
   `127.0.0.1/32` es la propia central; no la borre.
2. **Aplicar cambios.** Púlselo.

> **Importante.** No agregue redes de internet ni `0.0.0.0/0`: cualquiera podría usar su central para
> enviar spam y su dominio terminaría en listas negras.

---

[← Anterior](03-vacaciones.md) · [Inicio](../README.md) · [Correo electrónico](00-correo.md) · [Siguiente →](05-smtp-remoto.md)
