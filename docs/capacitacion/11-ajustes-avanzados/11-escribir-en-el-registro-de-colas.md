<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Escribir en el registro de colas

**Para qué sirve.** Escribe una línea propia en el registro de colas cuando una llamada pasa por aquí, y
después la envía a un destino. Sirve, por ejemplo, para marcar en los informes que el cliente pasó por
una encuesta. Solo para el técnico.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Escribir en Queue Log.

## Las opciones de la pantalla

![Escribir en el registro de colas, parte 1](../img/pbx/writequeuelog-01.png)

1. **Descripción.** Nombre para reconocer este elemento. Ejemplo: «Encuesta».
2. **Uniqueid.** El dato «uniqueid» (identificador de la llamada) de la línea que se escribe.
3. **Cola.** El dato «cola» de la línea que se escribe.
4. **Agente.** El dato «agente» de la línea que se escribe.
5. **Evento.** El dato «evento» de la línea que se escribe.
6. **Extra.** El resto de los datos, separados por la barra vertical «|».
7. **Destino:** A dónde va la llamada después de escribir la línea: se elige el tipo y luego el
   elemento.

---

[← Anterior](10-queuemetrics.md) · [Inicio](../README.md) · [El PBX: ajustes avanzados](00-ajustes-avanzados.md) · [Siguiente →](12-base-de-datos-de-clientes.md)
