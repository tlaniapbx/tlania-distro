<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# La pantalla de Configuración PBX

**Dónde está.** PBX › Configuración PBX.

![Configuración PBX con una extensión abierta](../img/web/04-configuracion-pbx.png)

1. **Aplicar cambios.** Aparece en rojo cuando hay cambios guardados sin aplicar. Púlselo y espere
   el aviso de que terminó.
2. **Menú interno de la PBX.** Seis grupos que reúnen todos los módulos:
   - **Administración**: módulos, códigos de función, listas de bloqueo y otras herramientas de
     administración.
   - **Aplicaciones**: extensiones, IVR, colas, grupos, condiciones horarias, conferencias, parqueo…
   - **Conectividad**: troncales, rutas entrantes y salientes, tarjetas DAHDI.
   - **Informes**: estado de Asterisk, registros e informes.
   - **Configuración**: ajustes generales (SIP, PJSIP, IAX, música en espera, fax, avanzados…).
   - **Otros**: módulos adicionales.

   A la derecha hay un cuadro **Buscar** para encontrar un módulo por su nombre.
3. **Elemento abierto.** El título dice qué está viendo: «Añadir …» si es un formulario nuevo, o
   «Modificar …» si abrió algo que ya existe (aquí, la extensión 101).
4. **Lista de elementos creados.** Todo lo que ya existe en el módulo (aquí, la extensión
   «101: Recepción»). Púlselo para abrirlo. El botón **Añadir** de arriba abre un formulario vacío, y
   el cuadro **Buscar** filtra la lista.

Abajo a la derecha de cada formulario hay una barra con tres botones:

| Botón | Qué hace |
|---|---|
| **Enviar** | Guarda el formulario (recuerde después **Aplicar cambios**). |
| **Eliminar** o **Restaurar** | Elimina el elemento abierto (pide confirmación), o deshace lo escrito y deja los valores con que se abrió la pantalla. |
| **Volver** | Regresa sin guardar. |

> **Consejo.** Junto a cada campo hay un signo **?**. Al pasar el ratón por encima aparece una ayuda
> breve. Esta guía explica todos esos campos con palabras sencillas.

---

[← Anterior](01-la-regla-de-oro-enviar-y-despues-aplicar-cambios.md) · [Inicio](../README.md) · [La PBX: primeros pasos](00-pbx-primeros-pasos.md) · [Siguiente →](03-el-estado-de-la-pbx.md)
