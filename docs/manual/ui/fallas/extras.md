<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Fallas: Extras

Sigue el formato de [`../FALLAS.md`](../FALLAS.md). Estado: *corregida en rama X* (con el repositorio, la rama y el commit), *abierta* o *no reproducible*.

| id | área | página | pasos | observado | esperado | evidencia | causa sospechosa | reparación propuesta | estado |
|---|---|---|---|---|---|---|---|---|---|
| EXT-001 | Extras | `index.php?menu=meet` | Pulsar *Iniciar* (aun con la lista de correos vacía). | Se abre una ventana nueva en servidores externos de terceros (un dominio de videoconferencias y el MiroTalk público) con una sala nueva. Hace falta Internet y la reunión pasa por ese servicio. | Una sala en un servidor propio, o un aviso claro de que usa un servicio externo y que se puede desactivar. | `img/ui/extras/01-tlania-meet.png` | El módulo apunta a servidores públicos (*Powered by MiroTalk*). | Permitir configurar la dirección de un MiroTalk propio, avisar al usuario y mantenerlo desactivado por defecto en instalaciones sin Internet. | abierta |
| EXT-002 | Extras | `index.php?menu=meet` | Abrir la pantalla. | Las etiquetas «Enviar emails de invitación a:» e «Id de Conferencia:» quedan tapadas en parte por sus campos. | Etiquetas completas. | `img/ui/extras/01-tlania-meet.png` | CSS del módulo (no investigado). | Ajustar el diseño del formulario. | abierta |
