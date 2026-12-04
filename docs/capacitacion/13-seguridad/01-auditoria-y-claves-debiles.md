<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Auditoría y claves débiles

**Para qué sirve.** La **auditoría** es el registro de quién entró a la interfaz web y qué páginas
visitó; sirve para detectar accesos que usted no reconoce. **Claves Débiles** señala las extensiones
cuya contraseña es fácil de adivinar (por ejemplo, igual al número de la extensión).

**Dónde está.** Seguridad › Auditoría y Seguridad › Claves Débiles.

## Auditoría

![Auditoría](../../manual/img/ui/seguridad/01-auditoria.png)

1. **Muestra u oculta el filtro por fecha, tipo y usuario.** Por omisión se ve el día de hoy.
2. **Descarga el registro de auditoría.** Para guardarlo o enviarlo.
3. **Número de página que se muestra.** Para avanzar entre páginas.
4. **Columnas: fecha, tipo, usuario y mensaje.** Los tipos son, por ejemplo, `LOGIN` (entrada) y `NAVIGATION` (visita a una página).

> **Nota.** Cada visita a una página genera un renglón, así que el registro crece rápido. Las
> direcciones IP de las imágenes están tapadas.

## Claves débiles

![Claves débiles](../../manual/img/ui/seguridad/02-claves-debiles.png)

1. **Filtra la lista.** Igual que en la auditoría.
2. **Descarga la lista de extensiones con clave débil.**
3. **Extensiones cuya contraseña es débil y su estado.** Una lista vacía significa que no se encontró ninguna.

Para corregir una contraseña, cámbiela desde las extensiones de la PBX; vea
[Extensiones](../05-extensiones/00-extensiones.md).

---

[← Anterior](00-seguridad.md) · [Inicio](../README.md) · [Seguridad](00-seguridad.md) · [Siguiente →](02-configuraciones-avanzadas-y-certificado.md)
