<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Llaman de fuera y nadie contesta

**Qué se nota.** Un cliente dice que llamó y le salió el aviso de cerrado, el buzón, o el teléfono
sonó sin que nadie de la oficina lo oyera.

Una llamada que entra sigue un camino: la **ruta entrante** la manda a un destino (un horario, un
menú, un grupo de teléfonos). Revise ese camino en orden. Vea
[El camino de una llamada entrante](../07-llamadas-entrantes/01-el-camino-de-una-llamada-entrante.md).

## Paso 1. ¿A dónde manda la ruta entrante?

Abra **PBX › Configuración PBX › Conectividad › Rutas entrantes** y la ruta de su línea.

![Destino de la ruta entrante](../img/pasos/ruta-ent-02-destino.png)

1. **Tipo de destino.** El primer paso del camino; aquí, una condición horaria.
2. **Condición.** La condición que decide si está abierto o cerrado.
3. **Enviar.** Si cambia el destino, pulse **Enviar** y después **Aplicar Cambios**.

## Paso 2. ¿La central cree que está cerrado?

Si sale el aviso de cerrado en horario de oficina, revise dos cosas:

- **El horario.** En **Grupos horarios** revise días y horas. La central usa su propia hora: si está
  mal, todo el horario se corre.
- **El interruptor día/noche.** Si alguien marcó `*280`, las llamadas van al aviso aunque sea hora de
  trabajo. Abra **Aplicaciones › Control de flujo de llamadas**:

![Interruptor en modo anulado](../img/pasos/diaynoche-04-anulado.png)

1. **Código.** El código que cambia el interruptor.
2. **Modo actual.** Si dice **Anulado**, marque `*280` desde una extensión para regresar a **Normal**.

## Paso 3. ¿Suena en los teléfonos correctos?

Si la llamada llega a un grupo o a una cola, revise que sus teléfonos estén en línea (vea
[El teléfono no suena](04-el-telefono-no-funciona.md)) y que el grupo tenga las extensiones correctas.
Si la llamada termina en el buzón, nadie contestó a tiempo: aumente el **Tiempo Timbre** del
[grupo](../07-llamadas-entrantes/10-grupos-de-timbrado.md).

## Cómo comprobar que se resolvió

Llame desde un celular al número de la oficina: debe seguir el camino esperado. En el
[reporte de llamadas](../18-uso-diario/04-reporte-de-llamadas-cdr.md) se ve quién contestó.

---

[← Anterior](05-no-salen-llamadas.md) · [Inicio](../README.md) · [El PBX: diagnóstico y estado](00-si-algo-falla.md) · [Siguiente →](07-para-el-tecnico.md)
