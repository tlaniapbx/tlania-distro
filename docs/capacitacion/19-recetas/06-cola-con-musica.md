<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Cola de atención con música en espera

**Qué logra.** Si soporte está ocupado, quien llama espera en línea con música hasta que alguien se desocupe.

**Antes de empezar.** Las extensiones de los agentes y, si quiere su propia música, el archivo de audio.

## Pasos

1. Opcional: cree una categoría con su música o sus anuncios. Vea [Música en espera](../07-llamadas-entrantes/06-musica-en-espera.md).
2. Cree la cola «Soporte» con sus agentes y su música. Vea [Colas](../07-llamadas-entrantes/11-colas.md).
3. Ponga la cola como destino de la opción 2 del menú o de la ruta entrante. Vea [IVR (menú de voz)](../07-llamadas-entrantes/03-ivr-menu-de-voz.md).

## Cómo se ve al terminar

![Agentes de la cola](../img/pasos/cola-02-agentes.png)

1. **Agentes fijos.** Las extensiones que contestan la cola, una por renglón (aquí, la 104).

## Cómo comprobar que funciona

Llame a la cola mientras el agente está en otra llamada: debe oír la música. En el laboratorio, la cola 400 llamó a la 104 y contestó; aparte, una categoría de música subida se oyó completa en una llamada de prueba.

---

[← Anterior](05-buzon-al-correo.md) · [Inicio](../README.md) · [Recetas](00-recetas.md) · [Siguiente →](07-grabar-llamadas.md)
