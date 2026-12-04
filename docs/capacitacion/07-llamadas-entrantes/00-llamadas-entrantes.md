<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# El PBX: llamadas que entran

Este capítulo explica qué pasa cuando un cliente llama a la empresa y cómo decidir a dónde llega
esa llamada: a recepción, a un menú de voz, a una fila de espera o a un buzón.

## En esta parte

1. [El camino de una llamada entrante](01-el-camino-de-una-llamada-entrante.md)
2. [Rutas entrantes](02-rutas-entrantes.md)
3. [IVR (menú de voz)](03-ivr-menu-de-voz.md)
4. [Anuncios](04-anuncios.md)
5. [Grabaciones del sistema](05-grabaciones-del-sistema.md)
6. [Música en espera](06-musica-en-espera.md)
7. [Grupos horarios](07-grupos-horarios.md)
8. [Condiciones horarias](08-condiciones-horarias.md)
9. [Control de flujo de llamadas (día/noche)](09-control-de-flujo-de-llamadas-dia-noche.md)
10. [Grupos de timbrado](10-grupos-de-timbrado.md)
11. [Colas](11-colas.md)
12. [Prioridades de cola](12-prioridades-de-cola.md)
13. [Directorio](13-directorio.md)
14. [Rutas dinámicas](14-rutas-dinamicas.md)
15. [Idiomas](15-idiomas.md)
16. [Lista de bloqueo](16-lista-de-bloqueo.md)
17. [Fuentes de identificador de llamante](17-fuentes-de-identificador-de-llamante.md)
18. [CID Superfecta](18-cid-superfecta.md)
19. [Establecer identificador de llamante](19-establecer-identificador-de-llamante.md)

## Resumen

- La llamada entra por la **troncal**, la **ruta entrante** decide a dónde va según el número marcado,
  y desde ahí pasa por los destinos que usted elija.
- Para un horario de oficina: **Grupo horario** (cuándo estamos abiertos) → **Condición horaria**
  (abierto o cerrado) → **IVR** o **anuncio**.
- El **IVR** ofrece opciones con teclas; el **grupo de timbrado** hace sonar varios teléfonos; la
  **cola** pone al cliente en fila hasta que un agente se libere.
- Los mensajes se crean en **Grabaciones del sistema** o con texto a voz en **Anuncios**.
- El **Control de flujo de llamadas** es un interruptor manual para cerrar por un imprevisto.
- Con **Lista de bloqueo** se rechazan números molestos; con las fuentes de identificador se ve el
  nombre de quien llama.
- Siempre: **Enviar** para guardar y, al final, **Aplicar cambios** en la barra superior.

---

[Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md) · [Siguiente →](01-el-camino-de-una-llamada-entrante.md)
