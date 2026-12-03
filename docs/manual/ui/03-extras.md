<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Interfaz web: Extras

El menú **Extras** contiene las aplicaciones adicionales de Tlania. En esta versión tiene una: **Tlania Meet**.
Resultados de las pruebas en [`pruebas/extras.md`](pruebas/extras.md) y problemas en [`fallas/extras.md`](fallas/extras.md).

## Tlania Meet

Videoconferencia integrada, basada en MiroTalk (*Powered by MiroTalk*).

![Tlania Meet](../img/ui/extras/01-tlania-meet.png)

1. **Enviar emails de invitación a.** Direcciones de correo, separadas por comas, a las que se envía el enlace de la sala.
2. **Iniciar.** Crea una sala de videoconferencia y la abre en una ventana nueva.
3. **Id de Conferencia.** El identificador de una sala existente.
4. **Unirse.** Entra a esa sala.

**Importante:** la sala se crea en un servicio público de MiroTalk en Internet, no en el servidor de Tlania. Hace falta conexión a Internet y los datos de la reunión pasan por ese tercero (falla EXT-001).

