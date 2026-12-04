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

## Paso a paso: comprobar que la tarjeta fue reconocida

Entre a **PBX › Configuración PBX › Conectividad › Config Hardware DAHDi**.

### Paso 1. Cerrar la advertencia

![Botón Deshabilitar de la ventana de DAHDI](../img/pasos/dahdi-01-deshabilitar.png)

1. **Deshabilitar.** Púlselo: cierra la ventana sin cambiar la configuración de la tarjeta.

### Paso 2. Revisar la tabla Hardware análogo

![Hardware análogo detectado](../img/pasos/dahdi-02-hardware.png)

1. **Puertos FXO**: los puertos donde se conectan las líneas de la compañía telefónica. En la central de prueba la tarjeta tiene cuatro (1, 2, 3 y 4); la línea está en el puerto 3. Si esta fila dice `--`, la central no vio puertos FXO.
2. **Recargar módulo Dahdi en Asterisk**: vuelve a leer la tarjeta sin reiniciar la central. Úselo solo si un técnico se lo indica.
3. **DAHDI Version**: la versión del controlador y el cancelador de eco que usa la tarjeta. Si este recuadro no aparece, el controlador no está cargado.

La fila **Puertos FXS** dice `--` porque la tarjeta de prueba no tiene puertos para teléfonos analógicos.

> **Cómo comprobar que funciona.** Si la fila **Puertos FXO** muestra números, la tarjeta fue reconocida.
> Para saber si la línea tiene tono, siga la página de la troncal DAHDI en el capítulo de llamadas
> salientes y haga una llamada de prueba.

## Para el técnico

Los teléfonos analógicos de los puertos FXS se dan de alta como extensiones analógicas (DAHDI), y las
líneas de los puertos FXO se usan desde una troncal DAHDI. Ambas pantallas se explican en los
capítulos de extensiones y de llamadas salientes de esta guía. Si la tarjeta no aparece, revise la
instalación del paquete de Tlania para DAHDI; no use el botón **Habilitar** para «arreglarlo».

### Tonos de México

La zona de tonos decide cómo suenan el tono de marcar, el de ocupado y el de llamada en espera en los
puertos analógicos. En la alpha.4 la instalación deja la zona de Estados Unidos (`us`), un límite
conocido (falla PBA-007). Para usar los tonos de México, el técnico edita `/etc/dahdi/system.conf`,
cambia las líneas `loadzone` y `defaultzone` a `mx` y aplica el cambio:

```sh
dahdi_cfg -vv
```

La tarjeta debe seguir en estado `OK` (`dahdi_tool` o `asterisk -rx "dahdi show status"`). En la
central de prueba se hizo así y la línea siguió funcionando.

---

[← Anterior](00-linea-analogica.md) · [Inicio](../README.md) · [El PBX: líneas y teléfonos analógicos (tarjeta DAHDI)](00-linea-analogica.md) · [Siguiente →](02-did-por-canal-dahdi.md)
