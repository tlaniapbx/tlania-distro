<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Agenda

El menú **Agenda** tiene dos páginas: el **Calendario** de eventos del usuario y la **Libreta de Direcciones**. Los datos pertenecen al usuario que inició sesión. Los recordatorios por llamada necesitan que ese usuario tenga una **extensión asociada**; cuando no la tiene, la Libreta (y también el Reporte CDR) muestran el aviso *El usuario actual no tiene un número de extensión asociado a él*, con un enlace para asociarla.

## Calendario

Menú *Agenda > Calendario*. Calendario mensual donde se crean, editan y eliminan eventos. Cada evento puede tener un recordatorio por llamada y una notificación por correo a los invitados. El calendario completo se puede descargar en formato iCal para llevarlo a otras aplicaciones.

En esta versión el calendario muestra los meses, los días y los botones en inglés (*December 2026*, *MON*, *today*, *month*, *week*, *day*); es la falla AGE-001. Un evento aparece en su día con la hora y el nombre.

![Calendario del usuario.](../img/ui/agenda/01-calendario.png)

1. **Crear Nuevo Evento.** Abre el cuadro de la figura siguiente.
2. **Calendario pequeño.** Los selectores de mes y año y los días sirven para saltar a otra fecha.
3. **Descargar calendario ical.** Descarga todos los eventos en un archivo `icalout.ics`.
4. **Vista.** *month* (mes), *week* (semana) y *day* (día); la vista de día muestra el día completo.
5. **Cuadrícula del mes.** Cada celda es un día. Un clic en un evento lo abre para editarlo.

El cuadro es el mismo para crear y para editar. Al abrir un evento existente aparece además el botón **Eliminar**, que pide confirmación (el mensaje de confirmación sale en inglés, falla AGE-001).

![Cuadro «Nuevo Evento».](../img/ui/agenda/02-nuevo-evento.png)

1. **Nombre.** Título que se ve en el calendario (obligatorio).
2. **Descripción.** Texto libre.
3. **Empieza.** Fecha y hora de inicio; el botón de la derecha abre un selector.
4. **Termina.** Fecha y hora de fin.
5. **Color.** Color con que se dibuja el evento.
6. **Configure llamadas de recordatorio.** Despliega las opciones para que la central llame a una extensión como recordatorio (no se probó: requiere una extensión asociada).
7. **Notificar a Invitados por Correo Electrónico.** Despliega las opciones de aviso por correo a los invitados (no se probó).
8. **Guardar.** Guarda el evento y lo dibuja en el calendario.

## Libreta de Direcciones

Menú *Agenda > Libreta de Direcciones*. Directorio de contactos con dos listas: el directorio **interno**, que se llena con las extensiones de la central, y el **externo**, con los contactos propios del usuario. Desde la lista se puede llamar a un contacto o transferirle la llamada en curso (ambos necesitan una extensión asociada).

La figura muestra el directorio **externo** con un contacto de ejemplo. Elegir *Externo* en el filtro recarga la página por sí sola. La dirección de la barra del navegador sigue diciendo `internal` aunque la lista mostrada sea la externa (solo es estético).

![Libreta de direcciones (directorio externo).](../img/ui/agenda/03-libreta-de-direcciones.png)

1. **Nuevo Contacto.** Abre el formulario de la figura siguiente.
2. **Mostrar Filtro.** Abre el filtro: *Directorio Telefónico* (*Interno* o *Externo*), *Nombre* o *Extensión* como campo, y el texto a buscar. Se abre con la flechita de al lado (falla REP-001). Al marcar la casilla de una fila aparece el botón rojo **Eliminar**.
3. **Contactos.** Foto, nombre, teléfono de trabajo, correo electrónico, *Llamar* (icono verde), *Transferir* y tipo de contacto. El nombre abre la ficha del contacto, con los botones *Editar* y *Cancelar*.

Además de los campos marcados el formulario tiene teléfono celular y de casa, dos faxes, provincia, ciudad, dirección, empresa, contacto en la empresa, cargo, notas, fotografía y si el contacto es privado o público.

![Formulario de un contacto nuevo.](../img/ui/agenda/04-nuevo-contacto.png)

1. **Un contacto.** Alta de un solo contacto con el formulario.
2. **Desde un archivo CSV.** Alta de varios contactos de una vez (no se probó).
3. **Nombre.** Obligatorio.
4. **Apellido.**
5. **Teléfono de trabajo.** El número con el que la central llamará al contacto.
6. **Correo electrónico.**
7. **Guardar.** Guarda el contacto. Para editarlo después se abre su ficha, se pulsa *Editar* y luego *Guardar*; para eliminarlo se marca su casilla en la lista y se pulsa *Eliminar* (el mensaje de confirmación está en español).
