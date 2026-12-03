<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# El PBX: diagnóstico y estado

Cuando algo no funciona («el teléfono de recepción no suena», «no salen llamadas»), el soporte técnico
puede pedirle que abra una de estas pantallas y le diga lo que ve. Son pantallas **de consulta**: no
cambian nada, así que puede abrirlas sin miedo y no hace falta pulsar **Aplicar cambios**.

> **Consejo.** Si el técnico le pide información de estas pantallas, envíele una captura de pantalla
> en lugar de copiar a mano. Antes de mandarla por un medio público, revise que no muestre
> contraseñas.

## Información de Asterisk

**Para qué sirve.** Muestra el estado del motor de la central (Asterisk): desde cuándo funciona,
cuántas llamadas hay en curso y cuántos teléfonos están conectados. Es lo primero que conviene mirar
cuando «nada funciona».

**Dónde está.** PBX › Configuración PBX › Informes › Información sobre Asterisk.

### Las opciones de la pantalla

![Información de Asterisk, parte 1](img/pbx/asteriskinfo-01.png)

La página abre en **Resumen**, con la versión de Asterisk en el título y estos datos:

- **Tiempo de actividad de Asterisk** y **Ultima recarga**: cuánto tiempo lleva funcionando la central y
  cuándo se aplicaron cambios por última vez. Si el tiempo es de pocos minutos sin que nadie la haya
  reiniciado, avise al técnico.
- **Canales PJSIP activos** y **Canales IAX2 activos**: llamadas en curso en este momento.
- **Registraciones PJSip** y **Registro IAX2**: conexiones de la central con proveedores de telefonía.
- **Endpoints PJSip** (teléfonos y troncales): cuántos están **Disponibles**, **No disponibles** o en
  estado **Desconocido**. Un teléfono apagado o desconectado aparece como no disponible.
- **Pares IAX2**: equipos IAX **Conectados**, **Desconectados** y **Sin monitorear**.

A la derecha hay un menú con otras vistas para el técnico: **Registros**, **Canales**, **Pares**,
**Información PJSip**, **Información IAX**, **Conferencias**, **Suscripciones**, **Usuarios del buzón de
voz**, **Colas** e **Informe completo**. El botón **Actualizar** vuelve a leer los datos.

## Registros de Asterisk

**Para qué sirve.** Muestra el registro de la central: el «diario» donde anota, con fecha y hora, todo
lo que pasa. Solo para el técnico: lo usa para encontrar la causa de una falla.

**Dónde está.** PBX › Configuración PBX › Informes › Archivos de registro de Asterisk.

### Las opciones de la pantalla

![Registros de Asterisk, parte 1](img/pbx/logfiles-01.png)

Arriba hay tres controles:

- Una lista para elegir el archivo de registro (por ejemplo **full**, el registro completo).
- Un cuadro con el número de líneas a mostrar (por ejemplo 500, las más recientes).
- El botón **Mostrar**, que carga esas líneas.

Debajo aparecen las líneas del registro. Cada una empieza con la fecha y hora, seguida del tipo de
mensaje: **VERBOSE** o **NOTICE** son informativos, **WARNING** es un aviso y **ERROR** un error.

> **¿Qué es…?** En la captura se ven avisos como «Detected alarm on channel 1: Red Alarm». Significa
> que un puerto de la tarjeta analógica no tiene línea conectada (vea el capítulo de líneas y teléfonos
> analógicos). Si el puerto está vacío a propósito, es normal.

Un registro con algunos avisos o errores no siempre indica un problema. Interpretarlo es tarea del
técnico.

## Informe PHP

**Para qué sirve.** Muestra los datos técnicos del programa con el que funciona la página de
administración (PHP): su versión y su configuración. Solo para el técnico, y normalmente solo cuando
soporte lo pide.

**Dónde está.** PBX › Configuración PBX › Informes › Informe PHP.

### Las opciones de la pantalla

![Informe PHP, parte 1](img/pbx/phpinfo-01.png)

Arriba aparece la versión de PHP. Debajo hay una tabla larga con dos columnas: el nombre de cada dato
(por ejemplo **System**, **Build Date**, **Server API** o **Loaded Configuration File**) y su valor. La
página no tiene nada que llenar ni botones que pulsar.

> **Importante.** Esta página muestra detalles internos del equipo, como su nombre en la red. No la
> comparta fuera de la empresa; si soporte la necesita, envíesela solo a ellos.
