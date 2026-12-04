<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Tarjetas analógicas (DAHDI)

**Para qué sirve.** Muestra las tarjetas que la central detectó, sus puertos FXO y FXS y el estado de
cada uno. Es una pantalla de consulta. El técnico la usa para comprobar que la tarjeta fue reconocida.

**Dónde está.** PBX › Configuración PBX › Conectividad › Config Hardware DAHDi.

## Lo que ve al entrar

Al abrir la página aparece siempre una ventana que pregunta si desea habilitar las escrituras de
configuración.

![Tarjetas analógicas (DAHDI), parte 1](../img/pbx/dahdi-01.png)

La ventana dice que **DAHDI está desactivado para escribir configuraciones** y advierte que, si se
habilita, la página **sobrescribirá** (reemplazará) los archivos de configuración de la tarjeta. Tiene
dos botones:

- **Habilitar**: permite que esta página escriba su propia configuración de la tarjeta.
- **Deshabilitar**: deja todo como está y solo le muestra la información.

> **Importante.** En Tlania pulse siempre **Deshabilitar**. La configuración de la tarjeta la hace
> automáticamente el paquete de Tlania para DAHDI. Si pulsa **Habilitar**, esta página reemplaza esa
> configuración y las líneas o los teléfonos analógicos pueden dejar de funcionar. Es un límite
> conocido del sistema. La ventana vuelve a aparecer cada vez que entra; es normal.

Después de pulsar **Deshabilitar** ve las tablas de hardware detectado: las tarjetas, sus puertos FXO
y FXS y su estado. Un puerto sin línea conectada se ve con alarma roja.

## Para el técnico

Los teléfonos analógicos de los puertos FXS se dan de alta como extensiones analógicas (DAHDI), y las
líneas de los puertos FXO se usan desde una troncal DAHDI. Ambas pantallas se explican en los
capítulos de extensiones y de llamadas salientes de esta guía. Si la tarjeta no aparece, revise la
instalación del paquete de Tlania para DAHDI; no use el botón **Habilitar** para «arreglarlo».

---

[← Anterior](00-linea-analogica.md) · [Inicio](../README.md) · [El PBX: líneas y teléfonos analógicos (tarjeta DAHDI)](00-linea-analogica.md) · [Siguiente →](02-did-por-canal-dahdi.md)
