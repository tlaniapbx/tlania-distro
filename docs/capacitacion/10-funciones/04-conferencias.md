<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Conferencias

**Para qué sirve.** Una sala de conferencia es un número al que varias personas llaman a la vez para
hablar todas juntas, estén dentro o fuera de la oficina. Ejemplo: cada lunes el gerente se reúne por
teléfono con los vendedores que están en la calle; todos marcan el mismo número y entran a la misma
reunión.

> **¿Qué es…?** Un **PIN** es una clave de números que la central pide antes de dejarle entrar, para
> que no se cuele nadie.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Conferencias.

## Paso a paso: crear la sala de conferencia 800 con PIN

Entre a **PBX › Configuración PBX › Aplicaciones › Conferencias**.

![Datos de la sala de conferencia](../img/pasos/conferencia-01-datos.png)

1. **Número de conferencia.** Escriba `800`.
2. **Nombre de la conferencia.** Escriba, por ejemplo, «Sala de juntas».
3. **PIN de usuario.** Escriba una clave de 4 a 6 números que entregará a los participantes. Los
   números de la imagen son solo de ejemplo: elija los suyos.
4. **PIN de administración.** Si quiere un coordinador, escriba otra clave distinta.
5. **Enviar.** Pulse **Enviar** y después **Aplicar Cambios**.

![Sala creada](../img/pasos/conferencia-02-aplicado.png)

1. **800: Sala de juntas.** La sala ya está en la lista. Para entrar, cada persona marca `800` y
   teclea el PIN cuando la central lo pida.

> **Consejo.** Para que los participantes de fuera de la oficina puedan llamar a la sala, el técnico
> debe dirigir hacia ella una ruta de entrada o una opción del menú de bienvenida.

## Las opciones de la pantalla

![Conferencias, parte 1](../img/pbx/conferences-01.png)

1. **Número de conferencia.** El número que se marca para entrar a la sala, por ejemplo `800`.
2. **Nombre de la conferencia.** Un nombre para reconocer la sala.
3. **PIN de usuario.** Clave que deben teclear los participantes antes de entrar. Es opcional, pero
   se recomienda.
4. **PIN de administración.** Clave del líder (quien coordina la reunión). Es opcional, salvo que
   active **Esperar al líder**.
5. **Mensaje de bienvenida.** Grabación que se escucha al entrar. Normalmente **Ninguno**; las
   grabaciones se crean en «Grabaciones del sistema».
6. **Esperar al líder.** Con **Sí**, la reunión no empieza hasta que entra el líder con su PIN de
   administración. Lo habitual es **No**.
7. **Optimización de Orador.** Trata como silenciados a quienes no hablan, lo que reduce el ruido de
   fondo. Normalmente se deja como está.
8. **Detección de Orador.** Hace que la central registre quién está hablando en cada momento (para
   herramientas de supervisión). Normalmente se deja como está.
9. **Modo silencioso.** Con **Sí**, no suena ningún aviso cuando alguien entra o sale. Lo habitual es
   **No**.
10. **Contador de usuarios.** Con **Sí**, al entrar se le dice cuántas personas hay en la sala.
11. **Entrada/Salida de usuario.** Con **Sí**, se anuncia cuando alguien entra o sale.
12. **Música en espera.** Con **Sí**, quien está solo en la sala escucha música hasta que llega otra
    persona.
13. **Clase de Música en Espera.** Qué música se escucha. **heredar** usa la que traía la llamada.
    Normalmente se deja como está.
14. **Permitir menú.** Con **Sí**, al pulsar `*` se abre un menú de opciones (por ejemplo, para
    silenciarse). Lo habitual es **No**, salvo que use **Mudo al Unirse**.
15. **Grabar conferencias.** Con **Sí**, se graba toda la reunión. Avise a los participantes si lo
    activa.
16. **Participantes Máximos.** Cuántas personas pueden estar a la vez. **Sin Límite** suele estar
    bien.
17. **Mudo al Unirse.** Con **Sí**, todos entran silenciados. Si **Esperar al líder** está en **No**,
    active también **Permitir menú** para que cada uno pueda quitarse el silencio.

---

[← Anterior](03-intercom-y-voceo.md) · [Inicio](../README.md) · [El PBX: funciones para el día a día](00-funciones.md) · [Siguiente →](05-jefe-y-secretaria.md)
