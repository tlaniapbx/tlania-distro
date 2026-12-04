<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Reglas del cortafuegos

**Para qué sirve.** El cortafuegos es el guardia de la puerta de la central: cada regla dice qué
tráfico se acepta, cuál se descarta y desde dónde. Las reglas se leen de arriba abajo.

**Dónde está.** Seguridad › Cortafuegos › Reglas del Cortafuegos.

> **Importante.** En la prueba de laboratorio solo se consultaron estas pantallas: no se cambiaron reglas del cortafuegos, ni Fail2Ban, ni el golpeo de puertos. Antes de cambiar algo, tenga a la mano una consola local (teclado y pantalla en el servidor) y una copia de respaldo, porque un error puede dejarlo sin acceso a la interfaz web.

## La lista de reglas

![Reglas del cortafuegos](../../manual/img/ui/seguridad/05-reglas-cortafuegos.png)

1. **Borrar.** Borra las reglas marcadas.
2. **Desactivar Cortafuegos.** Apaga o enciende el cortafuegos completo.
3. **Nueva Regla.** Abre el formulario para crear una regla.
4. **Columnas: tráfico, objetivo, interfaz, origen, destino, protocolo y detalles.** Una fila por regla.
5. **Activa o desactiva esta regla.** El interruptor apaga la regla sin borrarla.
6. **Edita esta regla.** Abre el mismo formulario de la regla nueva.

> **Importante.** Apagar el cortafuegos deja la central sin filtro; hágalo solo en una red de
> confianza. Una regla mal puesta puede cortar su propio acceso a la interfaz web.

> **Nota.** El aviso naranja de la imagen («no tiene soporte para localización GeoIP») aparece
> mientras no se configure GeoIP; vea [GeoIP](06-geoip.md).

> **Nota.** Falla SEG-002: en esta versión el formulario de regla puede no dejar pulsar **Guardar**
> con el ratón. Existe una reparación, pero todavía no viene en la instalación; consulte al técnico
> antes de crear reglas. También hay textos poco legibles en el formulario (SEG-001).

## El formulario de una regla

![Nueva regla](../../manual/img/ui/seguridad/06-regla-nueva.png)

1. **Sentido del tráfico: entrada, salida o a través.**
2. **Interfaz de entrada.** La conexión de red por la que llega el tráfico.
3. **Dirección de origen.** Desde dónde viene el tráfico.
4. **Máscara de origen.** Para un solo equipo se usa `32`; `0.0.0.0` con máscara `0` significa cualquier dirección.
5. **Protocolo: todos, TCP, UDP, ICMP, IP, estado o GeoIP.** Según el protocolo aparecen más campos, como los puertos.
6. **Acción: aceptar, descartar o rechazar.**
7. **Guarda la regla.**
8. **Cierra el formulario sin guardar.**

Una regla nueva se coloca antes de la regla final que descarta el resto, para que tenga efecto. Para
limitarla a un puerto, defínalo antes en [Puertos y lista blanca](04-puertos-y-lista-blanca.md).

---

[← Anterior](02-configuraciones-avanzadas-y-certificado.md) · [Inicio](../README.md) · [Seguridad](00-seguridad.md) · [Siguiente →](04-puertos-y-lista-blanca.md)
