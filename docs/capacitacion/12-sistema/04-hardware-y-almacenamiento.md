<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Hardware y almacenamiento

**Para qué sirve.** Tres pantallas de apoyo: el **Detector de Hardware** muestra las tarjetas de
telefonía instaladas en el equipo (las que conectan líneas analógicas), **Almacenamiento** administra
unidades externas para las grabaciones y **Canal Beta** decide si se reciben actualizaciones de prueba.

**Antes de empezar.** Si no tiene tarjeta de telefonía ni líneas analógicas, no necesita el detector.

## Detector de Hardware

**Dónde está.** Sistema › Detector de Hardware.

Debajo de los controles hay una leyenda con los estados de un puerto (detectado y fuera de servicio,
detectado y en servicio, no detectado y vacío) y un panel por cada «span» (un grupo de puertos de una
tarjeta). En la imagen aparece una tarjeta con cuatro puertos FXO (los que reciben la línea de la
compañía telefónica), todos «Detectado por Asterisk».

![Detector de Hardware](../../manual/img/ui/sistema/04-detector-hardware.png)

1. **Detectar Nuevo Hardware.** Busca tarjetas nuevas y actualiza el estado de los puertos. Úselo después de instalar una tarjeta.
2. **Avanzado.** Muestra opciones adicionales (siguiente figura).

Cada span tiene un enlace *Configuración de Span* con sus parámetros.

> **Nota.** En esta versión el título «Estado de puertos» y el último elemento de la leyenda pueden
> salir cortados (falla SIS-002). Las correcciones de colores del tema oscuro (falla SIS-001) entran
> en la siguiente imagen de instalación.

![Opciones avanzadas del detector de hardware](../../manual/img/ui/sistema/29-hardware-avanzado.png)

1. **Avanzado.** Con la casilla marcada aparecen *Reemplazar el archivo chan_dahdi.conf*, *Detección de hardware Sangoma* y *Detección de hardware ISDN*. Normalmente se deja como está.

> **Importante.** *Reemplazar el archivo chan_dahdi.conf* sobrescribe la configuración de los canales
> de telefonía: no la marque si ya la personalizó. La detección ISDN necesita un controlador que no
> está instalado.

## Almacenamiento

**Dónde está.** Sistema › Almacenamiento.

![Almacenamiento](../../manual/img/ui/sistema/07-almacenamiento.png)

1. **Tabla de dispositivos.** Dispositivo, capacidad, usado, tipo y acción de cada unidad **externa** (memoria USB o tarjeta microSD), con botones para formatear y montar.

> **Nota.** No lista los discos internos. En un equipo sin unidades externas la tabla sale vacía con
> «Ningún registro coincide con el criterio de filtrado seleccionado»; no es un error (falla SIS-008).
> Formatear borra todo lo que tenga la unidad.

## Canal Beta

**Dónde está.** Sistema › Canal Beta.

![Canal Beta](../../manual/img/ui/sistema/05-canal-beta.png)

1. **Activar canal beta.** Interruptor ON/OFF. Activado, el sistema también ofrece actualizaciones de prueba, que pueden tener errores.

> **Importante.** No lo active en una central de producción. El interruptor no se cambió en la prueba
> de laboratorio porque modifica las fuentes de actualización.

## Cómo comprobar que funciona

Con una tarjeta instalada, pulse **Detectar Nuevo Hardware**: sus puertos deben aparecer como
«Detectado por Asterisk».

---

[← Anterior](03-respaldar-y-restaurar.md) · [Inicio](../README.md) · [Sistema](00-sistema.md) · [Siguiente →](05-red.md)
