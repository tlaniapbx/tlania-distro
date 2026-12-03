<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Guía de estilo de la Guía de capacitación

Reglas para quien escribe o corrige un capítulo. No forma parte del PDF.

## Lector

Personal de la empresa que administra la central sin ser técnico en telefonía: recepción, sistemas,
gerencia. Sabe usar un navegador; no sabe qué es SIP, un DID ni un contexto de Asterisk.

## Tono

- Español neutro y profesional, de usted («Pulse **Enviar**»). Frases cortas.
- Primero **para qué sirve**, con un ejemplo de la vida diaria de una oficina; después **cómo se hace**.
- Cada término técnico se explica la primera vez que aparece en el capítulo, entre paréntesis o en un
  recuadro «¿Qué es…?». Ejemplo: «la troncal (la conexión de la central con la compañía telefónica)».
- Nada de jerga interna, nombres de archivos del sistema ni comandos, salvo en la sección «Para el
  técnico» al final de un módulo, y solo si hace falta.
- Nunca se inventa una función: lo que dice cada número sale de la etiqueta y de la ayuda «?» que el
  propio sistema muestra (están en el `.json` de cada captura). Si la ayuda no alcanza para
  explicarlo en palabras simples, se dice qué hace y se recomienda dejar el valor por omisión.

## Forma de cada módulo

```markdown
## Nombre del módulo

**Para qué sirve.** Uno o dos párrafos con un ejemplo («Cuando un cliente llama fuera de horario…»).

**Dónde está.** PBX › Configuración PBX › menú › opción.

### Paso a paso: <tarea típica>

1. …
2. …

### Las opciones de la pantalla

![Nombre del módulo, parte 1](img/pbx/<slug>-01.png)

1. **Etiqueta tal como se ve.** Qué es, para qué sirve, qué valor conviene. Valor por omisión si importa.
2. …

> **Consejo.** / **Importante.** (como mucho uno o dos por módulo)
```

- Una lista numerada **inmediatamente debajo de cada imagen**, con exactamente los números que tiene la
  imagen, en el mismo orden, y la etiqueta en negrita tal como aparece en pantalla.
- Las imágenes ya traen los recuadros; no se dibujan otros.
- Los campos que casi nadie cambia se explican igual, en una línea, con «Normalmente se deja como está».
- Tras guardar cualquier cambio en el PBX se recuerda **Aplicar cambios** (barra superior), una vez por
  capítulo como mínimo.

## Recuadros

- `> **¿Qué es…?**` para un concepto.
- `> **Consejo.**` para una buena práctica.
- `> **Importante.**` para algo que corta llamadas o borra datos.
