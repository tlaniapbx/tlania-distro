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

Esta pantalla tiene varias partes; aquí solo se explican. Qué marcar y cuándo pulsar **Procesar**
está en el paso 3: pulse **Procesar** una sola vez.

![Componentes del respaldo](../../manual/img/ui/sistema/23-respaldo-componentes.png)

1. **Selecciona todas las opciones.** Marca todos los componentes. Para un respaldo general, conviene dejarlo marcado.
2. **Ejemplo de componente.** Cada sección (Endpoint, Fax, Correo Electrónico, Asterisk y otras) tiene su casilla «Seleccionar todo en esta sección» y una casilla por componente; aquí, los archivos de configuración de la central.
3. **Procesar.** Crea el respaldo con lo marcado.
4. **Cancelar.** Vuelve a la lista sin crear nada.

> **Nota.** Si pulsa **Procesar** sin marcar nada aparece «Hecho» pero no se crea ningún archivo
> (falla SIS-006): marque al menos un componente. La lista ofrece además componentes de productos que
> Tlania no incluye, como SugarCRM o VtigerCRM (falla SIS-007); ignórelos.

### Paso 3. Marcar todo y procesar

![Respaldo: marcar todos los componentes](../img/pasos/resp-01-componentes.png)

1. **Selecciona todas las opciones.** Al marcarla se marcan solas todas las casillas de abajo.
2. **Procesar.** Crea el respaldo. Espere sin cerrar la página: en la central de prueba tardó menos
   de un minuto y el archivo pesó unos 40 MB.

### Paso 4. Confirmar que se creó

![Respaldo completado](../img/pasos/resp-02-completado.png)

1. **Respaldo Completado.** El mensaje dice el nombre del archivo nuevo, con la forma
   `tlaniabackup-AAAAMMDDhhmmss-xx.tar` (en las capturas, la fecha aparece tapada con `#`).

### Paso 5. Descargar la copia

Vuelva a **Sistema › Respaldar/Restaurar**.

![Respaldo en la lista](../img/pasos/resp-03-lista.png)

1. **Nombre del respaldo.** Púlselo para descargar el archivo. Guárdelo **fuera** de la central (otra
   computadora o una memoria): un respaldo que vive solo en el equipo que falla no sirve.
2. **Restaurar.** Lo usa solo cuando necesite volver a ese estado (siguiente sección).

## Restaurar un respaldo

Restaurar reemplaza la configuración actual por la del respaldo: todo lo hecho después de esa fecha
se pierde. Antes de restaurar haga un respaldo nuevo del estado actual, y hágalo fuera del horario
de llamadas. Si el respaldo es de otra versión de Tlania, consulte primero a soporte.

### Paso 1. Elegir el respaldo

En la lista, pulse **Restaurar** en la fila del respaldo elegido. Si el archivo está en su
computadora, súbalo antes con **Upload**.

### Paso 2. Marcar qué restaurar

![Restaurar: marcar todos los componentes](../img/pasos/resp-04-restaurar.png)

1. **Selecciona todas las opciones.** Restaura todo lo que tiene el respaldo. Las casillas que el
   respaldo no trae aparecen apagadas.
2. **Procesar.** Empieza la restauración.

### Paso 3. Esperar el resultado

![Restauración en curso](../img/pasos/resp-05-en-curso.png)

1. **Restauración en curso.** La restauración sigue aunque la página tarde. No cierre la página ni
   pulse **Procesar** otra vez: la página se actualiza sola.

![Restauración completada](../img/pasos/resp-06-restaurado.png)

1. **Proceso de restauración Completado!** La central ya tiene la configuración del respaldo. En la
   central de prueba tardó un poco más de un minuto. Si aparece «No se pudo restaurar desde el archivo
   de respaldo», el mensaje trae el detalle: cópielo y envíelo a soporte.

## Cómo comprobar que funciona

En la central de prueba se hizo un respaldo, se borró una ruta saliente y se restauró el respaldo: la
ruta borrada volvió, y la central siguió en marcha, con las extensiones registradas. Haga usted una
prueba parecida al instalar la central: un respaldo, un cambio pequeño y una restauración.

---

[← Anterior](02-cabecera-y-ayuda.md) · [Inicio](../README.md) · [Sistema](00-sistema.md) · [Siguiente →](04-hardware-y-almacenamiento.md)
