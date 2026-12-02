<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Pruebas: menú PBX

| Página | Función | Resultado | Nota |
|---|---|---|---|
| Configuración PBX | Abrir la página | funciona | La página carga el marco con el estado del sistema; reabrirla varias veces seguidas ya no bloquea al administrador cuando la dirección está en la lista de ignorados de Fail2Ban (F-001). |
| Panel del Operador | Abrir la página | funciona | Texto parcialmente en inglés (PBX-001). |
| Correo de Voz | Abrir la página | funciona | Se abrió la página; el usuario no tiene correo de voz. |
| Grabaciones de llamadas | Abrir la página | funciona | Se abrió la página; no hay grabaciones. |
| Conferencia | Abrir la página | funciona | Se abrió la página; no hay conferencias activas. |
| Configurador de Endpoint | Abrir la página | funciona | Se abrió la página; no hay teléfonos que descubrir en el laboratorio (PBX-002). |
| Lote de Extensiones | Abrir la página | funciona | Se abrió la página; no se subió ningún archivo CSV en esta prueba. |
| Configuraciones QR | Abrir la página | funciona | Se abrió la página y se revisaron los selectores; no se generaron códigos. |
| Asterisk-Cli | Abrir la página | funciona | Se abrió la página; no se ejecutó ningún comando. |
| Editor Archivos Asterisk | Abrir la página | funciona | Se abrió la lista de archivos; no se editó ninguno. |
| Festival | Abrir la página | funciona | Muestra el aviso «Festival no está instalado»: es lo esperado, el paquete no se instala por defecto. |
| Grabaciones del sistema | Abrir la página | funciona | Se abrió la página; no se grabó ni se subió ningún audio. |
