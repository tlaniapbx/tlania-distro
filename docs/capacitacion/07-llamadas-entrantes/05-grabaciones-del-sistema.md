<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Grabaciones del sistema

**Para qué sirve.** Aquí se guardan los mensajes de voz que usa la central: el saludo del menú, el
aviso de cerrado, el mensaje de espera. Luego se eligen en el IVR, los anuncios, las colas, etc.

**Dónde está.** PBX › Configuración PBX › Administración › Grabaciones del sistema.

## Paso a paso: subir el mensaje del menú

Antes de empezar, tenga el mensaje grabado en un archivo de audio (por ejemplo `bienvenida-menu.wav`).
La central acepta WAV; para que se escuche mejor, grábelo en mono, 16 bits y 8000 Hz.

Entre a **PBX › Configuración PBX › Administración › Grabaciones del sistema**.

### Paso 1. Suba el archivo

![Subir una grabación](../img/pasos/grab-01-subir.png)

1. **Subir grabación.** Pulse esta pestaña. Las otras dos sirven para grabar con el micrófono de la
   computadora o desde un teléfono.
2. **Enviar.** Pulse **Seleccionar archivo**, elija el audio en su computadora y pulse **Enviar**.

### Paso 2. Dele un nombre

![Nombrar la grabación](../img/pasos/grab-02-nombre.png)

1. **Archivo subido.** La central confirma que recibió el archivo.
2. **Nombre.** Escriba un nombre corto y sin espacios, por ejemplo `bienvenida-menu`. Con ese nombre
   la verá después en el IVR y en los anuncios.
3. **Guardar.** Pulse **Guardar**.

### Paso 3. Revise la lista

![Grabación guardada](../img/pasos/grab-03-guardado.png)

1. **bienvenida-menu.** La grabación ya aparece en el panel de la derecha. Repita los pasos con el
   aviso de cerrado (`aviso-cerrado`).

## Las opciones de la pantalla

![Grabaciones del sistema, parte 1](../img/pbx/recordings-01.png)

Esta pantalla no tiene campos numerados. Tiene tres pestañas, que son tres formas de crear la
grabación: **Grabar desde el navegador** (con el micrófono de la computadora, usando **Grabar**,
**Pausar** y **Detener**), **Grabar desde el teléfono** (la central llama a una extensión y usted
dice el mensaje) y **Subir grabación** (un archivo de audio ya grabado, por ejemplo por un locutor).

> **Consejo.** Grabe en un lugar silencioso y hable despacio. Diga las opciones en el mismo orden en
> que las configuró en el IVR.

---

[← Anterior](04-anuncios.md) · [Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md) · [Siguiente →](06-musica-en-espera.md)
