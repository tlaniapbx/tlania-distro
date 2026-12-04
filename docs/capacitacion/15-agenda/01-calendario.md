<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Calendario

**Para qué sirve.** Anotar citas, reuniones o recordatorios con su fecha y hora, y verlos por mes,
semana o día. Por ejemplo: «Revisión de llamadas perdidas, lunes a las 9:00». Cada evento puede
avisarle con una llamada a su teléfono o por correo a los invitados.

**Dónde está.** Agenda › Calendario.

## Paso a paso: crear un evento

### Paso 1. Abrir el calendario

![Calendario del usuario](../../manual/img/ui/agenda/01-calendario.png)

1. **Crea un evento.** Abre el cuadro para anotar un evento nuevo.
2. **Calendario pequeño para saltar a un día.** Cambie de mes o de año y pulse un día para ir a él.
3. **Exporta el calendario.** Descarga todos sus eventos en un archivo que otras aplicaciones de
   calendario pueden abrir (formato iCal).
4. **Vista: mes, semana o día.** Cambia cómo se ve el calendario. La vista de día muestra el día completo.
5. **Cuadrícula del mes.** Cada cuadro es un día. Un evento aparece en su día con la hora y el nombre; un
   clic sobre él lo abre para cambiarlo.

> **Nota.** Con la alpha.4 los meses, los días y los botones del calendario salen en inglés
> (*December*, *MON*, *today*, *month*, *week*, *day*), y el aviso al eliminar también (falla AGE-001,
> ya reparada para la siguiente versión). Funciona igual: **today** es hoy, **month** mes, **week**
> semana y **day** día. Las imágenes de «Cómo comprobar que funciona» ya muestran la versión en español.

### Paso 2. Llenar el evento

Pulse **Crear Nuevo Evento** y llene el cuadro.

![Cuadro de nuevo evento](../../manual/img/ui/agenda/02-nuevo-evento.png)

1. **Nombre del evento.** El título que verá en el calendario. Es obligatorio.
2. **Descripción.** Texto libre con los detalles. Puede dejarlo vacío.
3. **Inicio.** Fecha y hora en que empieza. El botón de la derecha abre un selector.
4. **Fin.** Fecha y hora en que termina.
5. **Color del evento.** El color con que se dibuja en el calendario; sirve para distinguir tipos de cita.
6. **Recordatorio por llamada.** Despliega las opciones para que la central llame a su extensión como
   recordatorio. Necesita una extensión asociada a su usuario.
7. **Notificación por correo a los invitados.** Despliega las opciones para avisar por correo a los
   invitados. Normalmente se deja como está si el evento es solo suyo.
8. **Guarda el evento.** Pulse **Guardar**: el evento se dibuja en su día.

### Paso 3. Cambiar o borrar un evento

Pulse el evento en la cuadrícula. Se abre el mismo cuadro; cambie lo que necesite y pulse **Guardar**.
Para quitarlo use **Eliminar**, que pide confirmación.

## Cómo comprobar que funciona

Cree un evento con un nombre fácil de reconocer y pulse **Guardar**. Debe aparecer en la
cuadrícula, en su día, con la hora y el nombre. Así se hizo en la central de prueba:

![Evento de prueba](../img/pasos/evento-01-datos.png)

1. **Nombre.** «Reunión de ventas».
2. **Descripción.** «Revisar los pedidos de la semana».
3. **Empieza.** Se elige con el botón del calendario que está al lado.
4. **Termina.** Igual que el inicio.
5. **Guardar.** Púlselo.

![El evento en el calendario](../img/pasos/evento-02-calendario.png)

1. **El evento.** Aparece en su día con la hora de inicio.

## Si algo falla

| Lo que pasa | Qué revisar |
|---|---|
| Todo sale en inglés | Es la falla AGE-001; el calendario funciona igual. |
| No hay recordatorio por llamada | Su usuario debe tener una extensión asociada. |
| No encuentro un evento | Cambie a la vista **month** y vaya al mes correcto con el calendario pequeño. |

---

[← Anterior](00-agenda.md) · [Inicio](../README.md) · [Agenda](00-agenda.md) · [Siguiente →](02-libreta-de-direcciones.md)
