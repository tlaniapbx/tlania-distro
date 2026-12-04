<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Asterisk Manager

**Para qué sirve.** Ajusta la «puerta de control» de la central (AMI, Asterisk Manager Interface), que
usan otros programas para ver y manejar llamadas. Solo para el
técnico.

**Dónde está.** PBX › Configuración PBX › Configuración › Configuración Asterisk Manager.

## Las opciones de la pantalla

![Asterisk Manager, parte 1](../img/pbx/managersettings-01.png)

1. **Web Habilitada.** Permite usar esta puerta de control también por web (http/https). Normalmente
   **no**.
2. **Mostrar Conexiones.** Si se activa, cada conexión a la puerta de control deja un aviso en la
   consola de la central. Normalmente **no**.
3. **Fechar Eventos.** Agrega la hora exacta a cada evento que la central informa. Normalmente **no**.
4. **Variables de Canal.** Lista, separada por comas, de datos extra de cada llamada que se envían en
   los eventos. Normalmente vacía.
5. **Otras configuraciones.** Renglones **Configuración** = **Valor** para opciones avanzadas. El
   sistema no revisa errores aquí; los renglones vacíos se ignoran al guardar.
6. **Opciones generales (Agregar Campo).** El botón **Agregar Campo** añade otro renglón a **Otras
   configuraciones**.

---

[← Anterior](04-configuracion-iax.md) · [Inicio](../README.md) · [El PBX: ajustes avanzados](00-ajustes-avanzados.md) · [Siguiente →](06-configuracion-de-registros.md)
