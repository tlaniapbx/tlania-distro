<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Zona horaria y disco

## Paso 14. Zona horaria

![Zona horaria](../img/instalacion/14-zona-horaria.png)

1. **Ventana «Configurar el reloj».** La lista muestra las zonas horarias de México.
2. **Zona seleccionada.** Viene marcada **Central** (la de la Ciudad de México). Si la oficina está en
   otra zona (por ejemplo Noroeste para Tijuana o Sureste para Cancún), elíjala con las flechas.
   Pulse **Intro**.

> **Importante.** La hora correcta importa: los reportes de llamadas y los horarios de atención
> (abierto o cerrado) dependen de ella.

## El disco

El instalador prepara el disco solo. Antes de borrar nada pide confirmación, y en cada confirmación
la respuesta marcada de inicio es **No**, para evitar accidentes. Para seguir hay que moverse a
**Sí** con las flechas (o la tecla **Tab**) y pulsar **Intro**.

## Paso 15. Si el disco ya tenía datos

Esta pantalla solo aparece si el disco ya tenía una instalación anterior (por ejemplo, si
reinstala Tlania). Si no aparece, siga con el paso 16, que sale siempre.

![Borrar los volúmenes lógicos anteriores](../img/instalacion/15-disco-borrar-lvm-anterior.png)

1. **Ventana «Particionado de discos».** Avisa que el disco tiene volúmenes de una instalación
   anterior y lista lo que se va a borrar.
2. **Botón Sí.** Elíjalo y pulse **Intro** para borrar lo anterior. Si elige **No**, la instalación
   no puede seguir.

## Paso 16. Confirmar el nuevo esquema

![Guardar el esquema de particiones](../img/instalacion/16-disco-confirmar-borrado.png)

1. **Ventana de confirmación.** Muestra las particiones que se van a crear en el disco.
2. **Botón Sí.** Elíjalo y pulse **Intro**.

## Paso 17. Resumen del disco

![Resumen de las particiones](../img/instalacion/17-disco-resumen.png)

1. **Ventana del resumen.** Muestra cómo quedará el disco: el sistema, el espacio de intercambio
   (memoria de reserva en el disco) y la partición de arranque. No hace falta cambiar nada.
2. **Opción marcada.** «Finalizar el particionado y escribir los cambios en el disco». Pulse
   **Intro**.

## Paso 18. Última confirmación

![Confirmación final del particionado](../img/instalacion/18-disco-confirmar.png)

1. **Ventana de confirmación.** Es la última oportunidad para cancelar. Dice qué se va a formatear.
2. **Botón Sí.** Elíjalo y pulse **Intro**. A partir de aquí **se borra el disco** y empieza la
   copia de los programas.

---

[← Anterior](04-contrasenas-y-usuario.md) · [Inicio](../README.md) · [Instalación](00-instalacion.md) · [Siguiente →](06-copia-y-fin.md)
