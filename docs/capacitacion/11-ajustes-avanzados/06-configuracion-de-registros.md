<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Configuración de registros

**Para qué sirve.** Decide qué anota la central en sus archivos de registro (el «diario» donde apunta
lo que pasa). El técnico los usa para investigar fallas. Solo para el técnico.

**Dónde está.** PBX › Configuración PBX › Configuración › Configuración de archivos de registro.

## Las opciones de la pantalla

![Configuración de registros, parte 1](../img/pbx/logfiles-settings-01.png)

1. **Formato de Fecha.** Cómo se escribe la fecha y hora de cada línea del registro. En blanco usa el
   formato año-mes-día hora:minuto:segundo. Normalmente se deja como está.
2. **Rotación de archivos.** Cómo se archivan los registros viejos: **Secuencial** (el más nuevo lleva
   el número más alto), **Rotación** (el más viejo lleva el número más alto; lo habitual) o **Marca de
   Tiempo** (con la fecha en el nombre). Normalmente **Rotación**.
3. **Adicionar Nombre de Host.** Agrega el nombre del equipo al nombre de los archivos de registro.
   Normalmente **No**.
4. **Registrar actividad de colas.** Anota en un archivo lo que pasa en las colas de llamadas. Normalmente se
   deja en **Sí**.
5. **Archivos de registro (console).** Lo que se muestra en la consola de la central. Cada columna dice
   si se anota ese tipo de mensaje (**Si**/**No**): **Depuración** (detalle técnico), **DTMF** (teclas
   que marcan quienes llaman), **Error**, **Fax**, **Noticia** (acciones como el registro de un
   teléfono o el fin de una llamada), **Verbose** (detalle de cada paso de la llamada), **Atención**
   (posibles problemas no graves) y **Seguridad** (intentos de acceso). El ícono rojo de **Eliminar**
   borra el renglón.
6. **Archivos de registro (full).** El registro completo; es el que se ve en **Registros de Asterisk**
   (capítulo de diagnóstico). Mismas columnas que el número 5.
7. **Archivos de registro (messages).** Registro con mensajes importantes, sin el detalle de cada
   llamada. Mismas columnas.
8. **Archivos de registro (security).** Registro de eventos de seguridad, como intentos de acceso con
   contraseña. Mismas columnas.
9. **Archivos de registro (nuevo renglón).** Renglón vacío para crear otro archivo de registro: se
   escribe su nombre en **ruta/nombre** y se eligen las columnas.

> **Consejo.** No desactive los registros **full** ni **security**: son los que el técnico necesita
> cuando hay que investigar un problema.

---

[← Anterior](05-asterisk-manager.md) · [Inicio](../README.md) · [El PBX: ajustes avanzados](00-ajustes-avanzados.md) · [Siguiente →](07-configuracion-phpagi.md)
