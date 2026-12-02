<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Fallas: Mi extensión

Sigue el formato de [`../FALLAS.md`](../FALLAS.md). Estado: *corregida en rama X* (con el repositorio, la rama y el commit), *abierta* o *no reproducible*.

| id | área | página | pasos | observado | esperado | evidencia | causa sospechosa | reparación propuesta | estado |
|---|---|---|---|---|---|---|---|---|---|
| MIE-001 | Mi extensión | `index.php?menu=myex_config` | 1. Entrar con un usuario sin extensión asociada. 2. Abrir Mi extensión → Ajustes. 3. Pulsar el enlace «aquí». | La ventana abre la lista de usuarios y no el formulario para asociar una extensión: el servidor responde 302 a `?menu=userlist`. | El formulario de edición del usuario que entró. | `img/ui/mi-extension/01-ajustes.png`, `img/ui/mi-extension/02-formulario-extension.png` | `editUser_userExtension()` guarda el identificador del usuario como entero y `editUser()` lo valida con `ctype_digit()`, que en PHP 8 es falso para un entero (`framework/html/modules/userlist/index.php`). | Guardar el identificador como cadena de dígitos. | corregida en rama `fix/ui-userextension-id` de tlania-framework (9586af0), con prueba `tests/userlist_userextension_test.php`; comprobada en la VM |
| MIE-002 | Mi extensión | `index.php?menu=userlist&action=edit_userExtension&rawmode=yes` | Abrir el formulario desde el enlace «aquí». | La ventana se ve sin el tema de Tlania: fondo blanco, tipografía y controles antiguos. | La ventana con el tema. | `img/ui/mi-extension/02-formulario-extension.png` | La plantilla `edit_userExtension.tpl` no carga la hoja de estilos del tema (no investigado). | Cargar los estilos del tema en esa plantilla. | abierta |
