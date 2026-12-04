<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Respaldar y restaurar

**Para qué sirve.** Una copia de seguridad de la configuración de la central: extensiones, troncales,
rutas, mensajes. Si un técnico se equivoca o falla el equipo, se vuelve al estado de la copia. Es
como guardar una fotografía de cómo estaba todo hoy.

**Antes de empezar.** Haga un respaldo **antes** de cualquier cambio grande: red, actualizaciones,
cambios de troncales o de rutas.

**Dónde está.** Sistema › Respaldar/Restaurar.

![Respaldar y restaurar](../../manual/img/ui/sistema/06-respaldar-restaurar.png)

1. **Crear un respaldo...** Abre la lista de componentes que se pueden respaldar (siguiente figura).
2. **Respaldo automático.** Elige la frecuencia (Desactivado, Diario, Semanal o Mensual); el botón de al lado guarda la programación.
3. **Borrar backups más antiguos que.** Borra solos los respaldos con más de 1, 7, 30, 60, 120 o 365 días, para no llenar el disco.
4. **Upload.** Sube a la central un respaldo guardado en su computadora, para poder restaurarlo.
5. **Lista de respaldos.** Nombre, fecha y acciones de cada archivo: descargar y restaurar. La casilla de la izquierda junto con **Eliminar** borra los respaldos marcados.

> **Nota.** En esta versión los botones *Upload* y el de respaldo automático pueden verse encimados
> (falla SIS-003). También hay un botón *Respaldo FTP* para enviar los respaldos a otro servidor.

## Paso a paso: crear un respaldo

### Paso 1. Abrir la lista de componentes

Pulse **Crear un respaldo...**.

### Paso 2. Elegir qué respaldar

![Componentes del respaldo](../../manual/img/ui/sistema/23-respaldo-componentes.png)

1. **Selecciona todas las opciones.** Marca todos los componentes. Para un respaldo general, conviene dejarlo marcado.
2. **Ejemplo de componente.** Cada sección (Endpoint, Fax, Correo Electrónico, Asterisk y otras) tiene su casilla «Seleccionar todo en esta sección» y una casilla por componente; aquí, los archivos de configuración de la central.
3. **Procesar.** Crea el respaldo con lo marcado. Al terminar aparece «Respaldo Completado» y el nombre del archivo, con la forma `tlaniabackup-AAAAMMDDhhmmss-xx.tar`.
4. **Cancelar.** Vuelve a la lista sin crear nada.

> **Nota.** Si pulsa **Procesar** sin marcar nada aparece «Hecho» pero no se crea ningún archivo
> (falla SIS-006): marque al menos un componente. La lista ofrece además componentes de productos que
> Tlania no incluye, como SugarCRM o VtigerCRM (falla SIS-007); ignórelos.

### Paso 3. Descargar la copia

En la lista de respaldos descargue el archivo nuevo y guárdelo **fuera** de la central (otra computadora
o una memoria). Un respaldo que vive solo en el equipo que falla no sirve.

## Restaurar un respaldo

Restaurar reemplaza la configuración actual por la del respaldo: todo lo hecho después de esa fecha
se pierde.

> **Importante.** Restaurar **no se ejecutó en la central de laboratorio**. Antes de restaurar haga un
> respaldo nuevo del estado actual, y hágalo fuera del horario de llamadas. Si el respaldo es de
> otra versión de Tlania, consulte primero a soporte.

Para restaurar, use la acción *restaurar* en la fila del respaldo elegido (o suba el archivo con
**Upload** si está en su computadora) y confirme.

## Cómo comprobar que funciona

Tras **Procesar** debe aparecer «Respaldo Completado» y el archivo nuevo en la lista con la fecha de hoy.

---

[← Anterior](02-cabecera-y-ayuda.md) · [Inicio](../README.md) · [Sistema](00-sistema.md) · [Siguiente →](04-hardware-y-almacenamiento.md)
