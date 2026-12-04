<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Qué necesita

Antes de instalar Tlania, junte lo siguiente. Si ya tiene la central instalada, salte a la
[Hoja de planificación](03-hoja-de-planificacion.md).

## El equipo de la central

- Una computadora de 64 bits (o una máquina virtual) con al menos **2 núcleos**, **4 GB de memoria**
  y **20 GB de disco**. Ese equipo queda dedicado a la central: la instalación **borra todo el disco**.
- Conexión a la red de la oficina con un cable. Conviene que la central tenga siempre la misma
  dirección de red (pídala a quien administra la red de su oficina).
- La imagen ISO de Tlania, grabada en una memoria USB o cargada en la máquina virtual.

## Las líneas telefónicas

Elija una de estas formas, o las dos:

- **Líneas analógicas** (las líneas normales de la compañía telefónica): necesita una **tarjeta
  telefónica** instalada dentro del equipo de la central. Vea [Línea analógica](../09-linea-analogica/00-linea-analogica.md).
- **Proveedor por Internet** (proveedor SIP): necesita el usuario, la contraseña y el servidor que le
  entrega el proveedor. Vea [Llamadas que salen](../08-llamadas-salientes/00-llamadas-salientes.md).

## Los teléfonos

- **Teléfonos IP** (teléfonos de escritorio que se conectan a la red) o **softphones** (programas que
  convierten la computadora o el celular en teléfono).
- **Teléfono web**: hablar desde el navegador, sin instalar nada.
- **Teléfonos analógicos** (de cable tradicional), solo si la tarjeta tiene puertos para teléfonos.

## Las contraseñas

La instalación y el primer arranque piden varias contraseñas. Decida desde ahora dónde las va a
guardar (por ejemplo, un gestor de contraseñas o un sobre cerrado en un lugar seguro):

| Para qué | Dónde se pide |
|---|---|
| Superusuario del equipo (root) | [Instalación](../01-instalacion/04-contrasenas-y-usuario.md) |
| Usuario del equipo | [Instalación](../01-instalacion/04-contrasenas-y-usuario.md) |
| Base de datos | [Primer arranque](../02-primer-arranque/02-contrasenas.md) |
| Administrador web (usuario **admin**) | [Primer arranque](../02-primer-arranque/02-contrasenas.md) |

> **Consejo.** Use contraseñas largas y distintas para cada cosa. La del administrador web es la que
> más va a usar: no la comparta con todo el personal.

---

[← Anterior](00-antes-de-empezar.md) · [Inicio](../README.md) · [Antes de empezar](00-antes-de-empezar.md) · [Siguiente →](02-oficina-de-ejemplo.md)
