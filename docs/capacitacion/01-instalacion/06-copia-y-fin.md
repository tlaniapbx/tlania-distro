<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Copia de los programas y fin

Después de la última confirmación del disco, el instalador trabaja solo. No pulse nada ni apague el
equipo hasta que aparezca la pantalla «Terminar la instalación». En la central de laboratorio de
esta guía, toda la instalación tardó unos 35 minutos.

## Paso 19. Sistema base

![Instalación del sistema base](../img/instalacion/19-sistema-base.png)

1. **Ventana «Instalando el sistema base».** Copia el sistema operativo (Debian) desde la ISO.
2. **Barra de avance.** Abajo se ve el nombre del programa que se está instalando en ese momento.

## Paso 20. Programas de Tlania

![Instalación de los programas de Tlania](../img/instalacion/20-programas-de-tlania.png)

1. **Ventana «Seleccionar e instalar programas».** Instala la central telefónica, la página web de
   administración, el correo y los demás programas de Tlania. Es la parte más larga.
2. **Barra de avance.** En la imagen va en 94 %, instalando el soporte para tarjetas analógicas
   (`tlania-dahdi`). Puede quedarse varios minutos en un mismo programa: es normal.

## Paso 21. Cargador de arranque

![Instalación del cargador de arranque](../img/instalacion/21-cargador-de-arranque.png)

1. **Ventana «Instalar el cargador de arranque GRUB».** El cargador de arranque es el programa que
   enciende el sistema cada vez que se prende el equipo.
2. **Barra de avance.** Se instala solo, sin preguntas.

## Paso 22. Fin de la instalación

![Instalación completada](../img/instalacion/22-terminado.png)

1. **Ventana «Terminar la instalación».** Dice «Instalación completada». Antes de seguir, retire la
   memoria USB (o la ISO de la máquina virtual): si no la retira, el equipo puede volver a arrancar
   el instalador.
2. **Botón Continuar.** Pulse **Intro**. El equipo se reinicia.

## Cómo comprobar que funciona

Después de reiniciar, el equipo ya no muestra el menú del instalador: arranca Tlania y empieza el
**primer arranque**, que prepara la central y pide dos contraseñas más. Siga en
[Primer arranque](../02-primer-arranque/00-primer-arranque.md).

---

[← Anterior](05-zona-horaria-y-disco.md) · [Inicio](../README.md) · [Instalación](00-instalacion.md) · [Siguiente →](07-si-algo-falla.md)
