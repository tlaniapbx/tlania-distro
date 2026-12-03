<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Primer arranque

Después de la instalación, el equipo se reinicia y Tlania termina de prepararse. Este primer arranque
ocurre **una sola vez**. Dura unos 10 minutos y pide cuatro cosas: dos contraseñas (cada una dos
veces) y el idioma de la central.

> **Importante.** Estas pantallas aparecen en la pantalla del propio equipo (o en la consola de la
> máquina virtual), no en el navegador. Hay que estar frente al equipo para responderlas.

Los diálogos de este paso todavía están en inglés. En cada imagen, el **recuadro 1** marca la
ventana de la pregunta.

## 1. Instalación de la central

![Instalación de TlaniaPBX](img/primer-arranque/01-instalando-pbx.png)

1. **Ventana «Status».** Dice «Installing TlaniaPBX, please wait…»: se está instalando la central
   telefónica. No pulse nada; puede tardar unos minutos.

## 2. Contraseña de la base de datos

La central guarda su configuración en una base de datos llamada **MariaDB**. Su contraseña la usa el
propio sistema; usted casi nunca la necesitará, pero guárdela.

![Contraseña de MariaDB](img/primer-arranque/02-clave-mariadb.png)

1. **Ventana «Tlania password configuration (Screen 1 of 4)».** Escriba una contraseña segura para
   la base de datos y pulse **Intro**. Lo que escribe no se ve.

![Confirmación de la contraseña de MariaDB](img/primer-arranque/03-clave-mariadb-repetir.png)

1. **Ventana «Screen 2 of 4».** Escriba la misma contraseña otra vez y pulse **Intro**.

## 3. Contraseña del administrador web

Esta es la contraseña más importante para el día a día: con ella entra a la **interfaz web** de
Tlania como usuario **admin**, y también a la configuración de la PBX.

![Contraseña del usuario admin](img/primer-arranque/04-clave-admin.png)

1. **Ventana «Screen 3 of 4».** Explica que la contraseña del usuario **admin** sirve para la
   interfaz web de Tlania y para TlaniaPBX. Escríbala en el campo y pulse **Intro** (se marca el botón
   **Aceptar**).

![Confirmación de la contraseña de admin](img/primer-arranque/05-clave-admin-repetir.png)

1. **Ventana «Screen 4 of 4».** Escriba la misma contraseña otra vez y pulse **Intro**.

> **Consejo.** Use una contraseña distinta de la de root. Si varias personas administran la central,
> después podrá crear un usuario para cada una desde **Sistema › Usuarios**, en lugar de compartir
> la de admin.

## 4. Idioma de la central

![Idioma de la PBX](img/primer-arranque/06-idioma.png)

1. **Ventana «Select PBX language».** El idioma de la interfaz web y de los mensajes de voz de la
   central. Ya viene marcado **Spanish** (el asterisco `(*)` indica la opción elegida). Pulse
   **Intro** para aceptar.

Al terminar, el equipo muestra en pantalla la dirección web para entrar a Tlania, por ejemplo
`https://<dirección del equipo>/`. Anótela: es la que usará en el capítulo siguiente.

## Resumen

- El primer arranque pide dos contraseñas: la de la **base de datos** y la del usuario **admin** de
  la interfaz web.
- El idioma de la central ya viene en español.
- Si se corta la luz durante este paso, al volver a encender el equipo el primer arranque continúa.
