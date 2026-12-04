<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Apagar o reiniciar

**Para qué sirve.** Apagar o reiniciar la central de forma ordenada desde la web, por ejemplo antes
de un corte de luz programado o de mover el equipo. Apagarla con el botón o desenchufándola puede dañar
los datos.

**Antes de empezar.** Haga un respaldo (ver [Respaldar y restaurar](03-respaldar-y-restaurar.md)) y
avise a la oficina: **mientras la central está apagada o reiniciando no hay llamadas**, ni internas ni
de la calle, y las llamadas en curso se cortan.

**Dónde está.** Sistema › Apagar.

![Apagar o reiniciar el servidor](../../manual/img/ui/sistema/03-apagar.png)

1. **Apagar.** Deja el servidor apagado. Para volver a encenderlo necesita acceso físico al equipo.
2. **Reiniciar.** Reinicia el servidor; vuelve solo en unos minutos.
3. **Proceder...** Ejecuta la opción elegida después de pedir confirmación.

> **Importante.** Elija **Reiniciar** salvo que de verdad necesite apagar el equipo.

> **Nota.** En esta versión las opciones salen con casillas diminutas y el botón *Proceder...*
> aparece encima de ellas (falla SIS-005). Elija la opción con cuidado antes de pulsar el botón.

## Paso a paso: reiniciar la central

**Paso 1.** Marque la opción y pulse **Proceder...**

![Elegir Reiniciar](../img/pasos/apagar-01-elegir.png)

1. **Reiniciar.** El círculo marcado indica la opción elegida. Es la opción que viene marcada.
2. **Proceder...** Pide confirmación («¿Está seguro que desea continuar?»); pulse *Aceptar*.

**Paso 2.** Lea el aviso.

![Aviso de reinicio enviado](../img/pasos/apagar-02-enviado.png)

1. **Aviso.** «La señal de reinicio ha sido enviada exitosamente». La central espera **un minuto**
   antes de reiniciar, para terminar de mostrar la página; después la web deja de responder
   un par de minutos.

Con **Apagar** el aviso dice «La señal de apagado ha sido enviada exitosamente» y, un minuto
después, el equipo se apaga por completo. Para encenderlo hay que pulsar su botón de encendido.

## Cómo comprobar que funciona

Tras **Reiniciar**, espere unos minutos y vuelva a entrar a la web; después haga una llamada de prueba
entre dos extensiones.
En el laboratorio la central volvió en menos de dos minutos, con los teléfonos registrados de nuevo y
la tarjeta de la línea analógica funcionando.

---

[← Anterior](07-preferencias.md) · [Inicio](../README.md) · [Sistema](00-sistema.md) · [Siguiente →](../13-seguridad/00-seguridad.md)
