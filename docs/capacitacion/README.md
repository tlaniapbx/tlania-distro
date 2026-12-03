<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Guía de capacitación de Tlania 0.1.0-alpha.4

Esta guía enseña, paso a paso y con imágenes, a instalar Tlania y a administrar su central
telefónica (PBX) desde el navegador. Está pensada para quien administra la central en una oficina
sin ser especialista en telefonía.

> **Versión alfa.** Tlania 0.1.0-alpha.4 es una versión de prueba. Úsela en un equipo de pruebas;
> los comentarios y los reportes de errores son bienvenidos.

## Cómo leer esta guía

Cada pantalla aparece como una imagen con **recuadros rojos numerados**. Debajo de la imagen hay una
lista con los mismos números: el número 1 de la lista explica el recuadro 1 de la imagen, el 2 el
recuadro 2, y así.

Cada módulo de la central se explica en el mismo orden:

1. **Para qué sirve**, con un ejemplo de la vida diaria de una oficina.
2. **Dónde está**, es decir, el camino de menús para llegar.
3. **Paso a paso** de la tarea más común.
4. **Las opciones de la pantalla**: todas, una por una.

Los recuadros con título aclaran algo:

> **¿Qué es…?** Explica una palabra técnica.

> **Consejo.** Una buena práctica.

> **Importante.** Algo que puede cortar llamadas o borrar datos.

Las imágenes se tomaron en una central de laboratorio recién instalada con esta versión. En su
central los nombres y números que usted haya creado serán otros.

## Contenido

| # | Capítulo | Qué aprenderá |
|---|---|---|
| 1 | [Instalación](01-instalacion.md) | Instalar Tlania en un equipo desde la ISO |
| 2 | [Primer arranque](02-primer-arranque.md) | Las contraseñas y el idioma que pide el primer arranque |
| 3 | [Primer acceso a la interfaz web](03-primer-acceso.md) | Entrar, moverse por los menús y llegar a la PBX |
| 4 | [La PBX: primeros pasos](11-pbx-primeros-pasos.md) | Cómo está organizada la configuración de la PBX y cómo se aplican los cambios |
| 5 | [Extensiones y teléfonos](12-pbx-extensiones.md) | Crear extensiones, buzones de voz y desvíos |
| 6 | [Llamadas que entran](13-pbx-llamadas-entrantes.md) | Rutas entrantes, menús de voz, horarios, grupos y colas |
| 7 | [Llamadas que salen](14-pbx-llamadas-salientes.md) | Troncales y rutas salientes |
| 8 | [Funciones para el día a día](15-pbx-funciones.md) | Códigos de función, parqueo, voceo, conferencias, grabación y fax |
| 9 | [Líneas y teléfonos analógicos](16-pbx-tarjetas-analogicas.md) | La tarjeta de líneas analógicas (DAHDI) |
| 10 | [Ajustes avanzados](17-pbx-ajustes-avanzados.md) | Configuración general de la central, para el técnico |
| 11 | [Diagnóstico y estado](18-pbx-diagnostico.md) | Dónde mirar cuando algo no funciona |
| 12 | [Uso diario](19-uso-diario.md) | Mi extensión, correo de voz, grabaciones y reportes de llamadas |

## Palabras que conviene conocer

| Palabra | Qué significa |
|---|---|
| **Central, PBX** | El sistema que reparte las llamadas de la empresa entre los teléfonos internos. |
| **Extensión** | El número interno de un teléfono o de una persona (por ejemplo, 101). |
| **Troncal** | La conexión de la central con la compañía telefónica: una línea analógica o un proveedor por Internet. |
| **Ruta entrante** | La regla que decide a dónde va una llamada que llega desde fuera. |
| **Ruta saliente** | La regla que decide por qué troncal sale una llamada hacia fuera. |
| **IVR** | El menú de voz: «Para ventas marque 1, para soporte marque 2». |
| **Identificador de llamante (CallerID)** | El nombre o número que ve quien recibe la llamada. |
| **Aplicar cambios** | El botón rojo de la configuración de la PBX que pone en marcha lo que usted guardó. |
