<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# La oficina de ejemplo

Todas las imágenes y todos los pasos de esta guía usan la misma empresa ficticia, **Oficina
Ejemplo**. Así cada capítulo continúa la historia del anterior y usted puede repetir los mismos
pasos en una central de prueba antes de hacerlo con sus datos reales.

## Las personas y sus extensiones

| Extensión | Nombre | Tipo | Para qué |
|---|---|---|---|
| 101 | Recepción | PJSIP (teléfono IP o softphone) | Contesta las llamadas que entran |
| 102 | Trabajo en casa | WebRTC (teléfono en el navegador) | Una persona que trabaja desde casa |
| 103 | Ventas | PJSIP | Atiende la opción 1 del menú |
| 104 | Soporte | PJSIP | Atiende la opción 2 del menú y la cola |
| 105 | Gerencia | PJSIP | Graba los avisos para todo el personal |
| 150 | Vigilancia | Analógica (DAHDI) | Teléfono de cable en la caseta |
| 300 | Informes | Virtual (sin teléfono) | Solo un buzón de voz general |

## Lo que la oficina configura

| Qué | Nombre en la central | Dónde se explica |
|---|---|---|
| La línea de la compañía telefónica | Troncal «Líneas analógicas» | [Línea analógica](../09-linea-analogica/00-linea-analogica.md) |
| Llamar a celulares y fijos | Ruta saliente «Celulares y nacionales» | [Llamadas que salen](../08-llamadas-salientes/00-llamadas-salientes.md) |
| Horario de atención | Grupo horario «Horario de oficina»: lunes a viernes, de 9:00 a 18:00 | [Llamadas que entran](../07-llamadas-entrantes/00-llamadas-entrantes.md) |
| Bienvenida | IVR «Menú principal»: «Para ventas marque 1, para soporte marque 2» | [Llamadas que entran](../07-llamadas-entrantes/00-llamadas-entrantes.md) |
| Fuera de horario | Anuncio «Aviso cerrado» | [Llamadas que entran](../07-llamadas-entrantes/00-llamadas-entrantes.md) |
| Que suenen varios teléfonos | Grupo de timbrado «Sonar todos» | [Llamadas que entran](../07-llamadas-entrantes/00-llamadas-entrantes.md) |
| Atención en fila | Cola «Soporte» | [Llamadas que entran](../07-llamadas-entrantes/00-llamadas-entrantes.md) |
| Aviso a todo el personal | Buzón masivo 500 «Todo el personal» | [Extensiones](../05-extensiones/00-extensiones.md) |
| Reuniones por teléfono | Sala de conferencia 800 con PIN | [Funciones](../10-funciones/00-funciones.md) |

> **Consejo.** Antes de configurar su propia central, llene la
> [Hoja de planificación](03-hoja-de-planificacion.md) con sus datos, usando esta tabla como modelo.

---

[← Anterior](01-que-necesita.md) · [Inicio](../README.md) · [Antes de empezar](00-antes-de-empezar.md) · [Siguiente →](03-hoja-de-planificacion.md)
