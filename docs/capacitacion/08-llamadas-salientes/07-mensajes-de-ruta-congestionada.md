<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Mensajes de ruta congestionada

**Para qué sirve.** Eligen lo que escucha la persona cuando su llamada no puede salir. Ejemplo:
todas las líneas están ocupadas y el usuario oye «todas las líneas están ocupadas» en lugar de un
tono que no entiende.

**Dónde está.** PBX › Configuración PBX › Configuración › Mensajes de Ruta Congestionada.

## Las opciones de la pantalla

![Mensajes de ruta congestionada, parte 1](../img/pbx/outroutemsg-01.png)

1. **Mensaje o Tono** (Rutas Estándar). Lo que se oye si no hay troncales disponibles en las rutas
   normales. Normalmente se deja como está.
2. **Mensaje o Tono** (Rutas Intra-Compañía). Lo mismo, pero solo para rutas marcadas como
   intra-compañía.
3. **Mensaje o Tono** (Rutas de Emergencia). Lo que se oye si una llamada de emergencia no puede
   salir. Conviene un mensaje que pida usar otro medio, como un celular.
4. **Mensaje o Tono** (Números no asignados). Lo que se oye si el número marcado no existe.
5. **Mensaje o Tono** (Sin Respuesta). Lo que se oye si nadie contesta. El mensaje por omisión
   dice que el número no responde.
6. **Mensaje o Tono** (Número o Dirección Incompletos). Lo que se oye si el número marcado está
   incompleto, casi siempre porque es demasiado corto. El mensaje por omisión pide revisar el
   número.

---

[← Anterior](06-conjuntos-de-pin.md) · [Inicio](../README.md) · [El PBX: llamadas que salen](00-llamadas-salientes.md) · [Siguiente →](08-balanceo-de-troncales.md)
