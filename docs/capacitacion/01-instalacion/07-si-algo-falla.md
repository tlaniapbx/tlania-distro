<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Si algo falla en la instalación

Si al terminar o al reiniciar vuelve a ver esta pantalla, el equipo está arrancando otra vez desde
la memoria USB o la ISO, no desde el disco:

![El menú del instalador aparece otra vez](../img/instalacion/01-menu-arranque.png)

1. **Install Tlania 0.1.0 alpha.** No la elija: volvería a instalar y a borrar el disco. Apague el
   equipo, retire la memoria USB o la ISO y vuelva a encenderlo.
2. **Cuenta regresiva.** Si nadie pulsa una tecla, la instalación empieza sola a los 10 segundos y
   vuelve a hacer preguntas; mientras no confirme el borrado del disco con **Sí**, no se pierde nada.

| Lo que pasa | Qué revisar o hacer |
|---|---|
| El equipo arranca el sistema que tenía antes y no el instalador | En el menú de arranque del equipo (normalmente con **F12**, **F11** o **Esc** al encender) elija la memoria USB. En una máquina virtual, ponga el CD primero en el orden de arranque. |
| En un arranque UEFI desde el CD aparece «Device Error» y no sale el instalador | Reinicie el equipo: el siguiente intento arranca normal. Es un problema conocido de esta versión ([límites conocidos](../../manual/15-limites-conocidos.md)). |
| No aparece la pantalla de la red ni se pregunta el dominio | El equipo no tenía red. La instalación sigue igual; el equipo queda con el nombre `<equipo>.localdomain`. Conecte la red y siga; para enviar correo a Internet, el técnico debe fijar el nombre completo después. |
| Aparece «¿Eliminar todos los datos de los volúmenes lógicos?» | El disco tenía una instalación anterior. Si quiere conservar esos datos, apague el equipo y respáldelos antes. Si no, elija **Sí** ([paso 15](05-zona-horaria-y-disco.md)). |
| Las contraseñas no coinciden | El instalador vuelve a pedir las dos. Revise que el teclado elegido sea el de su equipo ([paso 4](02-idioma-ubicacion-teclado.md)). |
| La barra de avance se queda mucho tiempo en el mismo programa | Es normal en algunos programas (por ejemplo, el soporte de tarjetas analógicas). Espere: no apague el equipo. |
| Al terminar, el equipo vuelve a mostrar el menú del instalador | No se retiró la memoria USB o la ISO. Retírela y reinicie. |

## Para el técnico

- El instalador es el de Debian 13 con las respuestas de la ISO de Tlania. Propone el nombre de
  equipo `debian`; si se deja así, `iso/late/in-target.sh` lo cambia a `tlania`.
- El disco se particiona con LVM: partición EFI, `/boot` en ext4 y un grupo de volúmenes con la raíz
  en ext4 y el intercambio.

---

[← Anterior](06-copia-y-fin.md) · [Inicio](../README.md) · [Instalación](00-instalacion.md)
