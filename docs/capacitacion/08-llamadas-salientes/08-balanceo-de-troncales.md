<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Balanceo de troncales

**Para qué sirve.** Pone límites o reparte las llamadas entre troncales. Ejemplo: el plan del
proveedor incluye 1000 minutos al mes; al llegar al límite, esa troncal deja de usarse y la
llamada sale por otra.

**Dónde está.** PBX › Configuración PBX › Otros › Balanceo de troncal.

El balanceo crea una troncal «balanceada» que luego se elige en la **Secuencia de troncal** de una
ruta, como cualquier otra troncal.

## Las opciones de la pantalla

![Balanceo de troncales, parte 1](../img/pbx/trunkbalance-01.png)

1. **Desactivar Balanceo de Troncal.** Si se activa, esta troncal balanceada no permite llamadas,
   sin importar las demás reglas.
2. **Descripción de Troncal.** Un nombre para esta troncal balanceada, por ejemplo «Proveedor 1000
   minutos».
3. **Destino de Troncal.** La troncal real que se usa y se controla.
4. **Grupo Horario.** La troncal solo funciona en las horas del grupo horario elegido.
5. **Regla de Coincidencia.** Qué números marcados se cuentan para los límites. Se escribe con `%`
   como comodín, por ejemplo `0033%` para todo lo que empieza con 0033. Varias reglas se separan
   con comas.
6. **Aplicar todas las reglas de coincidencia.** Normalmente basta con que se cumpla una de las
   reglas; si lo activa, deben cumplirse todas. Solo importa si hay varias reglas.
7. **Regla de Exclusión.** Qué números no se cuentan, con el mismo formato que la regla anterior.
8. **Aplicar todas las reglas de exclusión.** Igual que el punto 6, pero para las exclusiones.
9. **Elija ciclo de facturación.** El período en que se cuentan los límites (por ejemplo, semanal
   o mensual), para que coincida con su factura.
10. **Hora de Facturación.** La hora del día en que se pone el contador en cero.
11. **Día de Facturación.** El día de la semana en que se pone el contador en cero. Solo para el
    ciclo semanal.
12. **Fecha de Facturación.** El día del mes en que se pone el contador en cero. Solo para el ciclo
    mensual.
13. **Hora de Facturación Flotante.** Cuántas horas hacia atrás se cuentan; 0 cuenta todo. Solo
    para el ciclo flotante.
14. **Fecha de Finalización.** Fecha en que esta troncal balanceada deja de funcionar, en formato
    AAAA-MM-DD HH:mm. Vacío, no vence nunca.
15. **Incluir Llamadas Entrantes.** Las salientes siempre se cuentan; si lo marca, también las
    entrantes.

![Balanceo de troncales, parte 2](../img/pbx/trunkbalance-02.png)

1. **Incluir Llamadas no atendidas.** Las llamadas contestadas siempre se cuentan; si lo marca,
   también las que nadie contestó.
2. **Tiempo Máximo de llamadas entrantes/salientes.** Total de minutos permitidos por período. Se
   revisa antes de cada llamada: no corta una llamada en curso.
3. **Cantidad Máxima de llamadas entrantes/salientes.** Número máximo de llamadas por período.
4. **Cantidad máxima de llamadas salientes únicas.** Cuántos números distintos se pueden llamar
   por período.
5. **Relación de Carga.** Qué parte de las llamadas acepta esta troncal. Por ejemplo, 3 significa
   que acepta 1 de cada 3 llamadas.
6. **URL.** Una dirección web que la central consulta antes de llamar; `$OUTNUM$` se reemplaza por
   el número marcado. Lo configura el técnico; normalmente se deja vacío.
7. **Tiempo Máximo URL.** Segundos que espera la respuesta de esa dirección web.
8. **regex.** Una expresión de búsqueda que se aplica a la respuesta de la dirección web. La
   escribe el técnico; normalmente se deja vacío.

---

[← Anterior](07-mensajes-de-ruta-congestionada.md) · [Inicio](../README.md) · [El PBX: llamadas que salen](00-llamadas-salientes.md) · [Siguiente →](09-clases-de-servicio.md)
