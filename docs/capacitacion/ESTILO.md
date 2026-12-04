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

## Archivos y carpetas

- Una carpeta por parte (`NN-parte/`) y un archivo por módulo o tarea (`NN-slug.md`), numerados en el
  orden de lectura. Ningún archivo pasa de unas 300 líneas; si crece más, se divide.
- El índice de cada parte es `NN-parte/00-parte.md` (título de la parte, introducción, «## En esta
  parte» con los enlaces en orden y, si hace falta, «## Resumen»). No se usan `README.md` dentro de
  las partes: el PDF solo sigue los enlaces del `README.md` general y salta los demás `README.md`.
- El `README.md` general enlaza **todas** las páginas en orden (sección «Contenido») y la tabla
  «¿Qué quiere hacer?». Al agregar o mover una página se actualiza el índice de su parte y el README.
- Cada archivo empieza con la cabecera SPDX (comentario HTML) y un único título `#`, y termina con
  una línea `---` y la navegación: `[← Anterior](…) · [Inicio](../README.md) · [Parte](00-parte.md) · [Siguiente →](…)`.
- Las imágenes van en `img/<area>/` y se enlazan con `../img/<area>/<archivo>.png`.
- Las referencias entre partes son enlaces, nunca «capítulo N».

## Forma de cada módulo

```markdown
# Nombre del módulo

**Para qué sirve.** Uno o dos párrafos con un ejemplo («Cuando un cliente llama fuera de horario…»).

**Antes de empezar.** Lo que tiene que existir antes (por ejemplo, «una troncal creada»), con enlace.

**Dónde está.** PBX › Configuración PBX › menú › opción.

![Dónde está el módulo](../img/pbx/<slug>-menu.png)

## Paso a paso: <tarea típica>

1. … (una imagen por paso cuando el paso cambia la pantalla)
2. …

## Cómo comprobar que funciona

Una prueba que cualquiera puede hacer («Marque 800 desde la extensión 101: debe pedirle el PIN»),
con la imagen del resultado (pantalla, reporte de llamadas o teléfono).

## Las opciones de la pantalla

![Nombre del módulo, parte 1](../img/pbx/<slug>-01.png)

1. **Etiqueta tal como se ve.** Qué es, para qué sirve, qué valor conviene. Valor por omisión si importa.
2. …

## Si algo falla

| Lo que pasa | Qué revisar |
|---|---|
| «No suena el teléfono» | … |

## Para el técnico

(Opcional. El único lugar con comandos o nombres de archivos del sistema.)
```

- Una lista numerada **inmediatamente debajo de cada imagen**, con exactamente los números que tiene la
  imagen, en el mismo orden, y la etiqueta en negrita tal como aparece en pantalla.
- Las imágenes ya traen los recuadros; no se dibujan otros.
- Los campos que casi nadie cambia se explican igual, en una línea, con «Normalmente se deja como está».
- Tras guardar cualquier cambio en el PBX se recuerda **Aplicar cambios** (barra superior), una vez por
  parte como mínimo.
- Cada término técnico se explica la primera vez que aparece **en el archivo** y está en el
  [Glosario](00-antes-de-empezar/04-glosario.md).
- Solo se enseña lo que se probó en la central de laboratorio. Si una opción falla en esta versión,
  se dice con un recuadro **Importante.** y qué hacer en su lugar.

## Imágenes

- Todo archivo de módulo tiene imágenes: dónde está, cada paso que cambia la pantalla, el resultado de
  la prueba y cada pantalla de opciones. Solo el glosario, la hoja de planificación y los índices
  pueden no tener capturas.
- Navegador de 1366 × 768 con escala 2; captura completa para ubicarse y recorte ampliado para los
  campos. Los recuadros nunca tapan el texto que explican.
- Se tapan contraseñas, claves de extensiones y troncales, números de serie, direcciones MAC y
  números de teléfono reales.
- Datos de ejemplo: siempre los de la [oficina de ejemplo](00-antes-de-empezar/02-oficina-de-ejemplo.md).

## Recuadros

- `> **¿Qué es…?**` para un concepto.
- `> **Consejo.**` para una buena práctica.
- `> **Importante.**` para algo que corta llamadas o borra datos.
