<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Instalación

Este capítulo muestra la instalación completa de Tlania desde la imagen ISO, pantalla por pantalla.
La instalación dura entre 30 y 40 minutos y **no necesita Internet**: todo lo necesario viene en la
ISO.

> **Importante.** La instalación **borra todo el disco** del equipo. Use un equipo o una máquina
> virtual dedicada a la central.

## Antes de empezar

- Un equipo de 64 bits con al menos 2 núcleos, 4 GB de memoria y 20 GB de disco.
- La ISO de Tlania grabada en una memoria USB, o cargada en la máquina virtual.
- Si usará líneas analógicas, la tarjeta de telefonía ya instalada en el equipo.
- Tenga a mano las contraseñas que va a usar. Anótelas en un lugar seguro.

Durante la instalación se usan tres teclas:

| Tecla | Para qué sirve |
|---|---|
| **Flechas** | Moverse por una lista. |
| **Tab** | Pasar de un campo a otro o a los botones. |
| **Intro (Enter)** | Aceptar la opción marcada o pulsar el botón marcado. |

En las imágenes de este capítulo, el **recuadro 1** marca siempre la ventana de la pregunta. El
**recuadro 2**, cuando aparece, marca lo que está seleccionado o el campo donde se escribe.

## 1. Arranque del equipo

Encienda el equipo desde la memoria USB (o desde la ISO en la máquina virtual). Aparece un fondo
azul mientras se carga el instalador. No hace falta pulsar nada.

![Arranque del instalador](img/instalacion/01-arranque.png)

## 2. Idioma de la instalación

![Selección del idioma](img/instalacion/02-idioma.png)

1. **Ventana «Select a language».** Es la única pantalla en inglés: todavía no se eligió el idioma.
2. **Idioma seleccionado.** Ya viene marcado **Spanish - Español**. Pulse **Intro**.

## 3. Ubicación

![Selección de la ubicación](img/instalacion/03-ubicacion.png)

1. **Ventana «Seleccione su ubicación».** La ubicación fija la zona horaria y el formato regional.
2. **País seleccionado.** Viene marcado **México**. Si está en otro país, elíjalo con las flechas.
   Pulse **Intro**.

## 4. Teclado

![Configuración del teclado](img/instalacion/04-teclado.png)

1. **Ventana «Configure el teclado».** El teclado que se use en la consola del equipo.
2. **Teclado seleccionado.** Viene marcado **Latinoamericano**, el de la mayoría de los equipos en
   México. Pulse **Intro**.

## 5. Nombre del equipo

![Nombre de la máquina](img/instalacion/05-nombre-equipo.png)

1. **Ventana «Configurar la red».** Pide el nombre con el que el equipo se identifica en la red.
2. **Campo del nombre.** Viene escrito **tlania**. Puede dejarlo o escribir otro sin espacios ni
   acentos (por ejemplo `central-oficina`). Pulse **Intro**.

## 6. Dominio

![Nombre de dominio](img/instalacion/06-dominio.png)

1. **Ventana del dominio.** El dominio es la parte final de las direcciones de la empresa en
   Internet.
2. **Campo del dominio.** Si no lo sabe, déjelo como está. Pulse **Intro**.

## 7. Contraseña del superusuario (root)

![Contraseña de root](img/instalacion/07-clave-root.png)

1. **Ventana «Configurar usuarios y contraseñas».** Explica para qué sirve la cuenta **root**, la del
   administrador del equipo.
2. **Campo «Clave del superusuario».** Escriba una contraseña segura. Lo que escribe no se ve. Pulse
   **Intro**.

> **Consejo.** Una contraseña segura tiene al menos 12 caracteres y mezcla mayúsculas, minúsculas y
> números. Guárdela en un lugar seguro: sin ella no podrá administrar el equipo.

## 8. Repetir la contraseña de root

![Confirmación de la contraseña de root](img/instalacion/08-clave-root-repetir.png)

1. **Ventana de confirmación.** Pide la misma contraseña otra vez, para evitar errores de tecleo.
2. **Campo de confirmación.** Escriba la misma contraseña y pulse **Intro**.

## 9. Nombre completo del usuario

![Nombre completo del nuevo usuario](img/instalacion/09-nombre-usuario-completo.png)

1. **Ventana de la cuenta de usuario.** Además de root, se crea una cuenta de usuario normal.
2. **Campo del nombre completo.** Escriba el nombre de la persona que administra el equipo, por
   ejemplo «Administrador». Pulse **Intro**.

## 10. Nombre de usuario

![Nombre de usuario](img/instalacion/10-nombre-usuario.png)

1. **Ventana del nombre de usuario.** El nombre corto con el que esa persona entra al equipo.
2. **Campo del nombre de usuario.** En minúsculas y sin espacios, por ejemplo `admin-oficina`. Pulse
   **Intro**.

## 11. Contraseña del usuario

![Contraseña del nuevo usuario](img/instalacion/11-clave-usuario.png)

1. **Ventana de la contraseña del usuario.** La contraseña de la cuenta que acaba de nombrar.
2. **Campo de la contraseña.** Escríbala, pulse **Intro**, y en la pantalla siguiente escríbala otra
   vez.

## 12. Zona horaria

![Zona horaria](img/instalacion/12-zona-horaria.png)

1. **Ventana «Configurar el reloj».** Elija la zona horaria de la oficina (en México, normalmente la
   de la Ciudad de México) y pulse **Intro**. La hora correcta importa: los reportes de llamadas y
   los horarios de atención dependen de ella.

## 13. Particionado del disco

El instalador prepara el disco solo. Pide confirmar tres veces, porque **borra el disco**.

![Guardar el esquema de particiones](img/instalacion/13-particionado-lvm.png)

1. **Ventana «Particionado de discos».** Pregunta si se guarda el esquema de particiones en el disco.
   Elija **Sí** con las flechas y pulse **Intro**.

![Resumen de las particiones](img/instalacion/14-particionado-resumen.png)

1. **Ventana del resumen.** Muestra cómo quedará el disco.
2. **Opción marcada.** «Finalizar el particionado y escribir los cambios en el disco». Pulse
   **Intro**.

![Confirmación final del particionado](img/instalacion/15-particionado-confirmar.png)

1. **Ventana de confirmación.** Es la última oportunidad para cancelar. Elija **Sí** y pulse
   **Intro**. A partir de aquí se borra el disco.

## 14. Copia de los programas

![Instalación del sistema base](img/instalacion/16-copiando-paquetes.png)

1. **Ventana de avance.** El instalador copia los programas de Tlania desde la ISO.
2. **Barra de avance.** Tarda entre 20 y 30 minutos. No apague el equipo.

## 15. Fin de la instalación

![Instalación completada](img/instalacion/17-terminado.png)

1. **Ventana «Terminar la instalación».** Retire la memoria USB (o la ISO de la máquina virtual) y
   pulse **Intro**. El equipo se reinicia y empieza el **primer arranque**, que se explica en el
   capítulo siguiente.

## Resumen

- La instalación no pide casi nada: idioma, país y teclado ya vienen elegidos para México.
- Lo importante es anotar la contraseña de **root** y la del usuario.
- La instalación borra el disco completo y tarda de 30 a 40 minutos.
