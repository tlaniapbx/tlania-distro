<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Red

**Para qué sirve.** Aquí se ve y se ajusta cómo la central se conecta a la red de la oficina: su nombre,
su salida a internet, y el servicio que reparte direcciones a los teléfonos. Una «dirección IP» es el
número que identifica a cada equipo en la red, como el número de una casa.

**Antes de empezar.** Haga un respaldo (ver [Respaldar y restaurar](03-respaldar-y-restaurar.md)) y
tenga a la mano los datos que le dio quien administra su red.

**Dónde está.** Sistema › Red.

> **Importante.** Cambiar la dirección, la puerta de enlace o el DNS puede cortar el acceso a la
> interfaz web y dejar sin llamadas a toda la oficina. Haga los cambios fuera del horario de trabajo.

## Parámetros de Red

![Parámetros de red](../../manual/img/ui/sistema/08-parametros-de-red.png)

1. **Editar Parámetros de Red.** Aplica los valores escritos en los campos de arriba: nombre del equipo, DNS primario y secundario y puerta de enlace.
2. **Interfaces.** Dispositivo, tipo (DHCP o estática), dirección IP, máscara, MAC (el número de serie de la tarjeta de red), información del hardware y estado de cada conexión.

Los campos que se editan son estos:

![Campos de los parámetros de red](../../manual/img/ui/sistema/30-red-editar.png)

1. **Host.** Nombre del equipo con su dominio, por ejemplo `equipo.ejemplo.com`.
2. **DNS Primario.** El servidor que traduce nombres de internet a direcciones.
3. **Puerta de Enlace.** La dirección del router, la salida hacia internet.
4. **DNS Secundario.** Servidor de respaldo. Es opcional.

### Paso a paso: cambiar un dato de red

En el laboratorio se agregó un DNS secundario, se comprobó y se quitó de nuevo.

**Paso 1.** Pulse **Editar Parámetros de Red**, cambie el dato y pulse **Guardar**.

![Editar el DNS secundario](../img/pasos/red-01-editar.png)

1. **Host.** Debe llevar el nombre completo, con punto y dominio (`tlania.localdomain` en una central nueva). Si solo dice `tlania`, escriba el nombre completo; si no, la central responde «Error de Validación».
2. **DNS Secundario.** El dato que se cambió en el ejemplo.
3. **Guardar.** Aplica los cambios. Tarda unos segundos porque reinicia la conexión de red.

> **Importante.** En la versión 0.1.0-alpha.4 el campo Host llega con el nombre corto y el guardado
> siempre falla hasta que se escribe el nombre completo (falla SIS-011). Además, al guardar,
> el nombre completo queda mal acomodado en la lista interna de nombres del equipo (falla SIS-012).
> Las dos están corregidas, pero la corrección todavía no está en la ISO.

**Paso 2.** La pantalla vuelve al modo de lectura con los valores nuevos.

![Cambios guardados](../img/pasos/red-02-guardado.png)

1. **Editar Parámetros de Red.** Vuelve a aparecer cuando el guardado terminó bien. Los valores de arriba ya son los nuevos.

## Servidor DHCP

El DHCP reparte direcciones automáticamente a los teléfonos y equipos que se conectan. Los campos
opcionales son DNS 1 y 2, WINS, puerta de enlace, servidor de arranque PXE y comentarios;
normalmente se dejan vacíos.

![Servidor DHCP](../../manual/img/ui/sistema/09-servidor-dhcp.png)

1. **Inicio del rango de IPs.** Primera dirección que el servidor entrega; el final del rango está debajo.
2. **Tiempo de concesión.** Segundos que dura la dirección entregada, de 1 a 50000.
3. **Guardar/Actualizar.** Valida y guarda la configuración. Si falta algo muestra el error («Formato incorrecto», «Valor fuera del rango (1-50000)»).
4. **Activar DHCP.** Inicia el servidor DHCP.

> **Importante.** No active el servicio en una red que ya tiene otro servidor DHCP (casi siempre el
> router): habría conflictos y equipos sin red. En el laboratorio solo se comprobó la validación.

## Lista de Clientes DHCP

![Lista de clientes DHCP](../../manual/img/ui/sistema/10-clientes-dhcp.png)

1. **Tabla de clientes.** Dirección IP, dirección MAC, si está activo y las acciones de cada equipo al que el servidor entregó una dirección.

## Asignar Dirección IP a Host

Reserva una dirección fija para un equipo, por ejemplo el teléfono de recepción, para que siempre
reciba el mismo número.

![Asignar dirección IP a host](../../manual/img/ui/sistema/11-asignar-ip-a-host.png)

1. **Asignar dirección IP.** Abre el formulario de una nueva reserva.
2. **Eliminar.** Borra las reservas marcadas (pide confirmación).
3. **Reservas.** Nombre del equipo, dirección IP y MAC de cada reserva.

![Nueva reserva de dirección](../../manual/img/ui/sistema/27-reserva-dhcp-nueva.png)

1. **Nombre de Host.** Nombre del equipo, por ejemplo `mitelefono`.
2. **Dirección IP.** La dirección que se le reserva.
3. **Dirección MAC.** La MAC del equipo, con el formato `xx:xx:xx:xx:xx:xx`.
4. **Guardar.** Crea la reserva.

## Ping y Tracepath

Herramientas para saber si la central alcanza a otro equipo. «Ping» envía un aviso y espera
respuesta; «Tracepath» muestra los saltos que da el aviso hasta llegar.

### Paso 1. Escribir el destino

![Ping y Tracepath](../../manual/img/ui/sistema/12-ping-tracepath.png)

1. **Destino del ping.** Escriba un nombre o una dirección y pulse *Ping*.
2. **Destino del tracepath.** Escriba el destino y pulse *Trace* para ver los saltos hasta él.

### Paso 2. Leer el resultado

![Resultado de un ping](../../manual/img/ui/sistema/28-ping-resultado.png)

1. **Destino.** Aquí, la propia máquina (los números están tapados en la imagen).
2. **Resultados.** Respuestas, tiempos y el resumen de paquetes. Si dice que se perdió el 100 % de los paquetes, no hay conexión con ese equipo.

> **Nota.** El resultado sale en un marco blanco aunque use el tema oscuro (falla SIS-004). Los datos son correctos.

## Cómo comprobar que funciona

Haga un ping a la propia central o a la puerta de enlace: deben verse respuestas con su tiempo.
Después de cambiar los Parámetros de Red, vuelva a abrir la pantalla: debe mostrar los valores
nuevos, y los teléfonos deben seguir registrados (PBX › Panel del Operador o una llamada de prueba).

**Para el técnico.** En la consola de la central, `hostname -f` debe dar el nombre completo y
`cat /etc/resolv.conf` debe listar los DNS escritos.

---

[← Anterior](04-hardware-y-almacenamiento.md) · [Inicio](../README.md) · [Sistema](00-sistema.md) · [Siguiente →](06-usuarios-y-grupos.md)
