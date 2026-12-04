<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# El PBX: líneas y teléfonos analógicos (tarjeta DAHDI)

Algunas oficinas tienen todavía líneas telefónicas de cobre de la compañía telefónica o teléfonos
analógicos sencillos (los de toda la vida, con cable de teléfono). Para conectarlos a la central se
instala una tarjeta analógica dentro del equipo.

> **¿Qué es…?** **DAHDI** es el nombre del sistema que maneja las tarjetas telefónicas dentro de la
> central. Cada tarjeta tiene **puertos** (las entradas donde se conecta el cable de teléfono). Hay dos
> tipos:
>
> - **FXO**: se conecta a una **línea de la compañía telefónica**. Por ahí entran y salen las llamadas
>   externas.
> - **FXS**: se conecta a un **teléfono analógico**. Ese teléfono funciona como una extensión más.
>
> Cada puerto es un **canal** con su número (canal 1, canal 2…).

En Tlania la tarjeta analógica **se configura sola**: al instalarla, el paquete de Tlania para DAHDI
detecta los puertos y deja todo listo. Usted casi nunca necesita entrar a estas pantallas. Este
capítulo le sirve para saber qué ve en ellas y, sobre todo, qué **no** debe tocar.

> **Importante.** Un puerto que no tiene nada conectado (por ejemplo, un puerto FXO sin línea de la
> compañía) aparece con una **alarma roja**. Es normal y no es una falla: solo indica que no hay
> línea en ese puerto.

## En esta parte

1. [Tarjetas analógicas (DAHDI)](01-tarjetas-analogicas-dahdi.md)
2. [DID por canal DAHDI](02-did-por-canal-dahdi.md)
3. [Eco en la línea analógica](03-eco-de-la-linea.md)

---

[Inicio](../README.md) · [El PBX: líneas y teléfonos analógicos (tarjeta DAHDI)](00-linea-analogica.md) · [Siguiente →](01-tarjetas-analogicas-dahdi.md)
