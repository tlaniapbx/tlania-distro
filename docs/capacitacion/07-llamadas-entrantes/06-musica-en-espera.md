<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Música en espera

**Para qué sirve.** Es lo que escucha el cliente cuando lo ponen en espera o mientras espera en una
cola. Puede tener varias categorías: por ejemplo, música tranquila para la línea general y una
categoría con anuncios de promociones para la cola de ventas.

**Dónde está.** PBX › Configuración PBX › Configuración › Música en espera.

## Paso a paso: crear una categoría con sus propios audios

Prepare antes el audio en un archivo **WAV** o **MP3** (una canción con permiso de uso o un anuncio
grabado). En el ejemplo se usó `promocion-tono.wav`.

**Paso 1.** Al abrir la pantalla aparece el formulario de una categoría nueva.

![Nombre de la categoría](../img/pasos/moh-01-categoria.png)

1. **Nombre de la categoría.** Escriba un nombre corto, sin espacios ni acentos, por ejemplo `promociones`. No puede llamarse `default` ni `none`.
2. **Enviar.** Crea la categoría y abre su página.

**Paso 2.** Elija el audio.

![Elegir el audio](../img/pasos/moh-02-archivo.png)

1. **Escoja un archivo...** Abre la ventana para buscar el archivo en su computadora. A la derecha aparece el nombre del archivo elegido.
2. **Enviar.** Sube el archivo. Espere a que termine; con archivos grandes tarda un poco.

> **Nota.** En la versión 0.1.0-alpha.4 el botón «Escoja un archivo...» sale casi blanco y su texto
> no se lee (falla PBZ-008, ya corregida pero todavía no incluida en la ISO). Haga clic en el
> recuadro blanco a la izquierda del campo del nombre.

**Paso 3.** Revise que el audio quedó en la lista.

![Audio en la categoría](../img/pasos/moh-03-subido.png)

1. **Archivos de Música.** Aquí aparece el audio. La central le agrega `wav_` al principio del nombre; es normal.

Después pulse **Aplicar Cambios** en la barra superior. Por último, elija la categoría en la cola o
la ruta entrante que la va a usar y vuelva a pulsar **Enviar** y **Aplicar Cambios**.

## Cómo comprobar que funciona

Llame a la cola o a la ruta que usa la categoría y espere: debe escuchar su audio. En el laboratorio
se hizo una llamada a la extensión 103 que reproducía la categoría `promociones`, y el teléfono recibió
el audio subido, completo y en orden.

**Para el técnico.** `asterisk -rx "moh show files"` debe listar la categoría con su archivo.

## Las opciones de la pantalla

![Música en espera, parte 1](../img/pbx/music-01.png)

1. **Nombre de la categoría.** El nombre de un grupo de audios de espera. Sirve para usar músicas o
   anuncios distintos en distintas colas o líneas. Use un nombre corto y sin espacios.

---

[← Anterior](05-grabaciones-del-sistema.md) · [Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md) · [Siguiente →](07-grupos-horarios.md)
