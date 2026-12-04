<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Funciones dinámicas

**Para qué sirve.** Es una pantalla técnica que permite que una combinación de teclas pulsada durante
una llamada ponga en marcha una acción especial de la central. Ejemplo: el técnico configura que, al
pulsar una combinación durante la llamada, se reproduzca un mensaje.

> **¿Qué es…?** **DTMF** son los tonos que produce cada tecla del teléfono. La central los «escucha»
> para saber qué tecla pulsó.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Funcionalidades dinámicas.

## Paso a paso: solo consulta

1. Abra **Funcionalidades dinámicas** para ver las combinaciones de teclas configuradas.
2. Pida al técnico cualquier cambio: un valor equivocado puede afectar a las llamadas en curso.

## Las opciones de la pantalla

![Funciones dinámicas, parte 1](../img/pbx/dynamicfeatures-01.png)

1. **Nombre.** Un nombre para reconocer la función.
2. **DTMF.** La combinación de teclas que la pone en marcha.
3. **Activar En.** En qué lado de la llamada se ejecuta: **self** (quien pulsa las teclas) o
   **peer** (la otra persona). Lo decide el técnico.
4. **Aplicación.** La acción de la central que se ejecuta. La escribe el técnico.
5. **Argumentos.** Datos que necesita esa acción. Los escribe el técnico.
6. **Música en Espera.** La música que se escucha mientras se ejecuta la acción. Normalmente **Por
   defecto**.

---

[← Anterior](13-extensiones-personalizadas.md) · [Inicio](../README.md) · [El PBX: funciones para el día a día](00-funciones.md)
