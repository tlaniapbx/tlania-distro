<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# El PBX: líneas y teléfonos analógicos (tarjeta DAHDI)

Algunas oficinas tienen todavía líneas telefónicas de cobre de la compañía telefónica o teléfonos
analógicos sencillos (los de toda la vida, con cable de teléfono). Para conectarlos a la central se
instala una tarjeta analógica dentro del equipo.

> **¿Qué es…?** **DAHDI** es el nombre del sistema que maneja las tarjetas telefónicas dentro de la
> central. Cada tarjeta tiene **puertos** (las entradas donde se conecta el cable de teléfono). Hay dos
> tipos:
>
> - **FXO**: se conecta a una **línea de la compañía telefónica**. Por ahí entran y salen las llamadas
>   externas.
> - **FXS**: se conecta a un **teléfono analógico**. Ese teléfono funciona como una extensión más.
>
> Cada puerto es un **canal** con su número (canal 1, canal 2…).

En Tlania la tarjeta analógica **se configura sola**: al instalarla, el paquete de Tlania para DAHDI
detecta los puertos y deja todo listo. Usted casi nunca necesita entrar a estas pantallas. Este
capítulo le sirve para saber qué ve en ellas y, sobre todo, qué **no** debe tocar.

> **Importante.** Un puerto que no tiene nada conectado (por ejemplo, un puerto FXO sin línea de la
> compañía) aparece con una **alarma roja**. Es normal y no es una falla: solo indica que no hay
> línea en ese puerto.

## Tarjetas analógicas (DAHDI)

**Para qué sirve.** Muestra las tarjetas que la central detectó, sus puertos FXO y FXS y el estado de
cada uno. Es una pantalla de consulta. El técnico la usa para comprobar que la tarjeta fue reconocida.

**Dónde está.** PBX › Configuración PBX › Conectividad › Config Hardware DAHDi.

### Lo que ve al entrar

Al abrir la página aparece siempre una ventana que pregunta si desea habilitar las escrituras de
configuración.

![Tarjetas analógicas (DAHDI), parte 1](img/pbx/dahdi-01.png)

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

### Para el técnico

Los teléfonos analógicos de los puertos FXS se dan de alta como extensiones analógicas (DAHDI), y las
líneas de los puertos FXO se usan desde una troncal DAHDI. Ambas pantallas se explican en los
capítulos de extensiones y de llamadas salientes de esta guía. Si la tarjeta no aparece, revise la
instalación del paquete de Tlania para DAHDI; no use el botón **Habilitar** para «arreglarlo».

## DID por canal DAHDI

**Para qué sirve.** Cuando la oficina tiene varias líneas de la compañía conectadas a puertos FXO,
todas las llamadas entran por la tarjeta. Esta pantalla le pone un «número de entrada» a cada canal
para que la central sepa por qué línea llegó la llamada. Así puede, por ejemplo, mandar la línea de
ventas a la recepcionista de ventas y la línea de cobranza a otra persona.

> **¿Qué es…?** El **DID** es el número que identifica por dónde entró una llamada. Con él, las
> **rutas entrantes** (las reglas que deciden a dónde va cada llamada externa) pueden tratar cada línea
> por separado.

**Dónde está.** PBX › Configuración PBX › Conectividad › DIDs de canales DAHDI.

### Paso a paso: identificar una línea analógica

1. Pida al técnico el número de canal del puerto FXO donde está conectada la línea.
2. Abra **DIDs de canales DAHDI** y llene **Canal**, **Descripción** y **DID**.
3. Pulse **Enviar**.
4. Cree una ruta entrante con ese mismo DID (capítulo de llamadas entrantes).
5. Pulse **Aplicar cambios** en la barra superior.

### Las opciones de la pantalla

![DID por canal DAHDI, parte 1](img/pbx/dahdichandids-01.png)

1. **Canal.** El número del canal DAHDI (el puerto de la tarjeta) al que le va a asignar el DID.
2. **Descripción.** Un nombre para reconocer el canal. Ejemplo: «Línea de ventas».
3. **DID.** El número que se le asigna al canal. Las llamadas que entran por ese canal se tratan como si
   llegaran con ese DID, y se dirigen con las rutas entrantes de la forma habitual.

> **Consejo.** Use como DID el número de teléfono de esa línea. Así es fácil saber cuál es cuál en las
> rutas entrantes.

Después de guardar, recuerde pulsar **Aplicar cambios** en la barra superior.
