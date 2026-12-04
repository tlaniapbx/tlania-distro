<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Menú de bienvenida: «para ventas marque 1, para soporte marque 2»

**Qué logra.** Quien llama oye un saludo y elige con el teclado a dónde lo pasan.

**Antes de empezar.** Cree antes la extensión de ventas (103), la [cola](../07-llamadas-entrantes/11-colas.md) «Soporte» (400) con la 104 como agente y el [grupo de timbrado](../07-llamadas-entrantes/10-grupos-de-timbrado.md) «Sonar todos» (600). Tenga el saludo en un archivo de audio llamado, por ejemplo, `bienvenida-menu.wav`, o créelo con [Texto a Voz](../10-funciones/08-texto-a-voz.md).

## Pasos

1. Suba el saludo como grabación del sistema. Vea [Grabaciones del sistema](../07-llamadas-entrantes/05-grabaciones-del-sistema.md).
2. Cree el IVR «Menú principal» con las opciones 1 y 2. Vea [IVR (menú de voz)](../07-llamadas-entrantes/03-ivr-menu-de-voz.md).
3. Abra la ruta entrante «Línea principal» de la [receta 1](01-oficina-pequena.md) (o créela si no la tiene), cambie **Tipo de destino** a **IVR** › «Menú principal» y pulse **Enviar** y **Aplicar Cambios**. Vea [Rutas entrantes](../07-llamadas-entrantes/02-rutas-entrantes.md).

## Cómo se ve al terminar

![Opciones del menú](../img/pasos/ivr-03-opciones.png)

1. **Opción 1.** Lleva a ventas (103).
2. **Opción 2.** Lleva a la cola de soporte (400), donde contesta la 104.
3. **Opción 0.** La tecla 0 lleva al grupo «Sonar todos» (600), para quien no sabe qué elegir.
4. **Enviar.** Guarda el menú; después pulse **Aplicar Cambios**.

## Cómo comprobar que funciona

Llame al número de la oficina y marque 1: debe sonar ventas. Repita con 2. En el laboratorio, al marcar 1 sonó y contestó la 103.

---

[← Anterior](01-oficina-pequena.md) · [Inicio](../README.md) · [Recetas](00-recetas.md) · [Siguiente →](03-horario-de-oficina.md)
