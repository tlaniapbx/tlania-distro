<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Llamar a celulares y números fijos por la línea analógica

**Qué logra.** Las extensiones marcan los 10 dígitos de un celular o un fijo y la llamada sale por la línea de la compañía telefónica.

**Antes de empezar.** La línea conectada a un puerto de la tarjeta, con tono.

## Pasos

1. Cree la troncal de la línea analógica. Vea [Troncal DAHDI](../08-llamadas-salientes/02-troncal-dahdi-linea-analogica.md).
2. En la misma página, cree la ruta saliente «Celulares_y_nacionales» con el patrón `NXXXXXXXXX`. Vea [Troncal DAHDI](../08-llamadas-salientes/02-troncal-dahdi-linea-analogica.md).
3. Opcional: pida una clave para las llamadas a la calle. Vea [Conjuntos de PIN](../08-llamadas-salientes/06-conjuntos-de-pin.md).

## Cómo se ve al terminar

![Ruta saliente creada](../img/pasos/ruta-sal-05-aplicado.png)

1. **Celulares_y_nacionales.** La ruta en la lista. Si hay varias, se revisan de arriba hacia abajo.

## Cómo comprobar que funciona

Marque su propio celular desde una extensión: debe sonar. En el laboratorio, una llamada de la 103 a un celular salió por el puerto 3 de la tarjeta y sonó en el teléfono de destino.

---

[← Anterior](03-horario-de-oficina.md) · [Inicio](../README.md) · [Recetas](00-recetas.md) · [Siguiente →](05-buzon-al-correo.md)
