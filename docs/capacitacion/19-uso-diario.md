<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Uso diario

Este capítulo reúne las pantallas que se usan todos los días: el panel del operador, el correo de
voz, las grabaciones, el reporte de llamadas y la extensión propia de cada usuario.

## Panel del operador

**Para qué sirve.** Ver de un vistazo qué teléfonos están conectados. La recepcionista sabe a quién
puede pasar una llamada sin tener que marcar.

**Dónde está.** PBX › Panel del Operador.

![Panel del operador](../manual/img/ui/pbx-menu/02-panel-del-operador.png)

1. **Título de la página.** Confirma que está en el Panel del Operador.
2. **Extensiones en línea.** Los teléfonos conectados a la central.
3. **Extensiones fuera de línea.** Los teléfonos apagados, desconectados o mal configurados.

> **Consejo.** Si una extensión aparece fuera de línea y el teléfono está encendido, revise el cable
> de red del teléfono o avise al técnico.

## Correo de voz

**Para qué sirve.** Escuchar, descargar o borrar los mensajes que dejaron en los buzones.

**Dónde está.** PBX › Correo de Voz.

![Correo de voz](../manual/img/ui/pbx-menu/03-correo-de-voz.png)

1. **Título de la página.** Confirma que está en Correo de Voz.
2. **Lista de mensajes.** Cada fila es un mensaje, con la fecha, quién llamó, el buzón y la duración.
   Desde la fila se escucha o se descarga; para borrar, marque el mensaje y pulse **Eliminar**.

> **¿Qué es…?** **Buzón de voz.** Una contestadora por extensión. Se activa al crear la extensión
> (capítulo 5). Desde el teléfono también se escucha marcando el código de correo de voz (capítulo 8).

## Grabaciones de llamadas

**Para qué sirve.** Escuchar las llamadas grabadas, por ejemplo para revisar la atención a clientes.

**Dónde está.** PBX › Grabaciones.

![Grabaciones de llamadas](../manual/img/ui/pbx-menu/04-grabaciones-de-llamadas.png)

1. **Título de la página.** Confirma que está en Grabaciones.
2. **Renglones por página.** Cuántas grabaciones se muestran a la vez.
3. **Tabla de grabaciones.** Cada fila es una llamada grabada, con la fecha, el origen, el destino y
   botones para escucharla o descargarla.

> **Importante.** Grabar llamadas puede requerir avisar a quien llama («esta llamada puede ser
> grabada»). Consulte las reglas de su empresa y de su país.

## Reporte de llamadas (CDR)

**Para qué sirve.** Saber quién llamó a quién, cuándo y cuánto duró. Sirve para revisar llamadas
perdidas, controlar el uso de las líneas o atender una queja de un cliente.

**Dónde está.** Reportes › Reporte CDR.

![Filtro del reporte de llamadas](../manual/img/ui/reportes/01-cdr-filtro.png)

1. **Fecha de inicio.** Desde qué día buscar.
2. **Fecha de fin.** Hasta qué día buscar.
3. **Campo por el que se busca.** Por ejemplo origen (quién llamó) o destino (a quién se llamó).
4. **Texto a buscar.** El número o la extensión.
5. **Estado de la llamada.** Contestada, no contestada, ocupada o todas.
6. **Aplicar el filtro.** Muestra las llamadas que cumplen lo elegido.

![Resultados del reporte de llamadas](../manual/img/ui/reportes/02-cdr-resultados.png)

1. **Abre el panel de filtro.** Vuelve a mostrar el filtro para cambiar la búsqueda.
2. **Resumen del filtro aplicado.** Recuerda qué fechas y condiciones se están viendo.
3. **Exporta a CSV, Excel o PDF.** Descarga el reporte para guardarlo o enviarlo.
4. **Registros por página.** Cuántas llamadas se ven a la vez.
5. **Tabla de llamadas.** Una fila por llamada: fecha, origen, destino, duración y estado.
6. **Búsqueda rápida en la tabla.** Filtra las filas que ya se ven, escribiendo un número o un nombre.

## Llamadas perdidas

**Para qué sirve.** Ver las llamadas que nadie contestó, para devolverlas.

**Dónde está.** Reportes › Llamadas perdidas.

![Llamadas perdidas](../manual/img/ui/reportes/07-llamadas-perdidas.png)

1. **Fecha de inicio.** Desde qué día.
2. **Fecha de fin.** Hasta qué día.
3. **Campo del filtro.** Por qué dato buscar (origen o destino).
4. **Valor.** El número o la extensión.
5. **Mostrar.** Muestra la lista de llamadas perdidas.

## Mi extensión

**Para qué sirve.** Cada persona puede tener su propio usuario en Tlania asociado a su extensión.
Desde **Mi extensión** ve y ajusta lo suyo (desvíos, buzón, no molestar) sin tocar la configuración de
los demás.

**Dónde está.** Mi extensión. El administrador asocia primero la extensión al usuario.

![Mi extensión sin extensión asociada](../manual/img/ui/mi-extension/01-ajustes.png)

1. **Enlace para asociar una extensión.** Si el usuario todavía no tiene extensión, este enlace abre
   el formulario para asociarle una.

![Asociar una extensión a un usuario](../manual/img/ui/mi-extension/02-formulario-extension.png)

1. **Usuario.** El usuario de Tlania.
2. **Extensión que se asocia al usuario.** El número de su teléfono, por ejemplo 101.
3. **Grupo del usuario.** Define qué menús puede ver. Para un empleado, elija un grupo con permisos
   limitados, no el de administradores.

## Resumen

- **Panel del Operador**: quién está conectado.
- **Correo de Voz** y **Grabaciones**: escuchar mensajes y llamadas.
- **Reportes**: el historial de llamadas y las llamadas perdidas.
- **Mi extensión**: los ajustes de cada persona.
