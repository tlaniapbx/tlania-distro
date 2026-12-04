<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Contraseñas y usuario

El instalador crea dos cuentas para entrar al equipo: **root** (el administrador del equipo) y un
**usuario normal**. Estas cuentas son del sistema operativo; la cuenta para la página web de la
central (**admin**) se crea después, en el [primer arranque](../02-primer-arranque/00-primer-arranque.md).

> **Consejo.** Una contraseña segura tiene al menos 12 caracteres y mezcla mayúsculas, minúsculas y
> números. Anote cada contraseña en la [hoja de planificación](../00-antes-de-empezar/03-hoja-de-planificacion.md)
> o en un gestor de contraseñas **antes** de escribirla.

## Paso 8. Contraseña del superusuario (root)

![Contraseña de root](../img/instalacion/08-clave-root.png)

1. **Ventana «Configurar usuarios y contraseñas».** Explica para qué sirve la cuenta **root**.
2. **Campo «Clave del superusuario».** Escriba la contraseña. Lo que escribe no se ve: la pantalla
   muestra asteriscos o nada. Pulse **Intro**.

## Paso 9. Repetir la contraseña de root

![Confirmación de la contraseña de root](../img/instalacion/09-clave-root-repetir.png)

1. **Ventana de confirmación.** Pide la misma contraseña otra vez, para evitar errores de tecleo.
2. **Campo de confirmación.** Escriba la misma contraseña y pulse **Intro**. Si no coinciden, el
   instalador avisa y vuelve a pedir las dos.

## Paso 10. Nombre completo del usuario

![Nombre completo del nuevo usuario](../img/instalacion/10-nombre-usuario-completo.png)

1. **Ventana de la cuenta de usuario.** Además de root, se crea una cuenta normal para el día a día.
2. **Campo «Nombre completo para el nuevo usuario».** Viene vacío. Escriba el nombre de quien
   administra el equipo, por ejemplo «Administrador». Pulse **Intro**.

## Paso 11. Nombre de usuario

![Nombre de usuario](../img/instalacion/11-nombre-usuario.png)

1. **Ventana del nombre de usuario.** El nombre corto con el que esa persona entra al equipo.
2. **Campo «Nombre de usuario para la cuenta».** Debe empezar con una letra minúscula y llevar solo
   minúsculas y números, por ejemplo `soporte`. Pulse **Intro**.

## Paso 12. Contraseña del usuario

![Contraseña del nuevo usuario](../img/instalacion/12-clave-usuario.png)

1. **Ventana de la contraseña del usuario.** La contraseña de la cuenta que acaba de nombrar.
2. **Campo de la contraseña.** Escríbala (distinta de la de root) y pulse **Intro**.

## Paso 13. Repetir la contraseña del usuario

![Confirmación de la contraseña del usuario](../img/instalacion/13-clave-usuario-repetir.png)

1. **Ventana de confirmación.** Igual que con root, pide la contraseña otra vez.
2. **Campo de confirmación.** Escriba la misma contraseña y pulse **Intro**.

---

[← Anterior](03-red-nombre-y-dominio.md) · [Inicio](../README.md) · [Instalación](00-instalacion.md) · [Siguiente →](05-zona-horaria-y-disco.md)
