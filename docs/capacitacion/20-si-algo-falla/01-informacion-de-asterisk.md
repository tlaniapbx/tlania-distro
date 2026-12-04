<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Información de Asterisk

**Para qué sirve.** Muestra el estado del motor de la central (Asterisk): desde cuándo funciona,
cuántas llamadas hay en curso y cuántos teléfonos están conectados. Es lo primero que conviene mirar
cuando «nada funciona».

**Dónde está.** PBX › Configuración PBX › Informes › Información sobre Asterisk.

## Las opciones de la pantalla

![Información de Asterisk, parte 1](../img/pbx/asteriskinfo-01.png)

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

---

[← Anterior](00-si-algo-falla.md) · [Inicio](../README.md) · [El PBX: diagnóstico y estado](00-si-algo-falla.md) · [Siguiente →](02-registros-de-asterisk.md)
