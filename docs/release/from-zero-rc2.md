<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Reproducibilidad desde cero de `tlania-0.1.0-alpha.3-rc2`

`lab/compare-rc.sh` compara los paquetes de una construcción desde cero con el pool construido por CI
para la misma etiqueta. Un paquete cuenta como explicado cuando una fila de la tabla siguiente empieza
con su nombre.

## Resultado

- Se compararon `from-zero-run-1` y `from-zero-run-2` contra el pool de CI `rc2/gitea-ci/release/ci-pool`.
- 38 paquetes, con los mismos nombres, arquitecturas y versiones en ambos lados; 33 tienen sha256 idéntico.
- 5 difieren en bytes. Los 5 pertenecen a `tlania-asterisk` 24.0.0-11. Ambas ejecuciones dan la misma tabla.
- El pool de CI usado aquí proviene del runner local de Gitea, no de GitHub Actions (véase `docs/release/known-limits-0.1.0-alpha.3.md`).

## Diferencias explicadas

Dos tipos de diferencia, hallados al desempaquetar y comparar los paquetes (el primero en `tlania-asterisk`, el segundo en
`tlania-asterisk-dev` y `tlania-asterisk-dahdi`; una verificación independiente repitió ambas comparaciones).

**A. Construcción no hermética: el constructor desde cero detecta bibliotecas opcionales que el paquete no declara.**

El constructor desde cero tenía instalados `libss7-dev`, `libopenr2-dev`, `libnewt-dev`, `libopus-dev` y `libresample-dev`
(`build-env.txt`); la imagen de CI no. `tlania-asterisk/debian/control` ni las exige ni las desactiva, por lo que
`configure` las activa solo en la construcción desde cero:

- `tlania-asterisk-dev`: `usr/include/asterisk/autoconfig.h` define `HAVE_NEWT`, `HAVE_OPENR2`, `HAVE_OPUS`,
  `HAVE_RESAMPLE` y `HAVE_SS7` en la construcción desde cero y las deja sin definir en la de CI.
- `tlania-asterisk-dahdi`: `chan_dahdi.so` pesa 555672 bytes en CI y 679240 en la construcción desde cero (enlaza
  `libss7.so.2.0` y `libopenr2.so.3`), `app_flash.so`, `codec_dahdi.so` y `res_timing_dahdi.so` difieren en 24 bytes
  (causa B), y el `Depends` del paquete suma `libopenr2-3 (>= 1.3.2)` y `libss7-2.0 (>= 2.0.0)`, que el paquete de CI
  no tiene. Ninguna de las dos bibliotecas está en la tabla de paquetes de la ISO, por lo que instalar ese paquete
  opcional sin conexión desde el disco no puede satisfacerse (límite conocido; el paquete no está en el metapaquete
  `tlania`).
- Es una diferencia real de contenido y no un artefacto de reproducibilidad. Se documenta aquí, no se corrige en rc2:
  corregirla cambia un paquete e inicia un nuevo candidato de publicación (véase el seguimiento).

**B. Artefactos del orden de construcción, sin cambio de código ni de datos.**

1. **Archivos ELF** (312 módulos `.so` más `asterisk`, `rasterisk`, `astcanary`, `libasteriskssl.so.1`). El código, los datos
   y el GNU build ID son idénticos. Solo difieren 24 bytes por archivo, en la sección `.gnu_debugaltlink` (el build ID
   de 20 bytes del archivo de depuración compartido de `dwz`) y en el CRC-32 de `.gnu_debuglink`. El archivo compartido
   de `dwz` se construye con todos los binarios del paquete a la vez, por lo que su identidad depende del orden de
   procesamiento. `DEBIAN/md5sums` difiere por esto.
2. **`core-en_US.xml`** (dos copias, `documentation/` y `static-http/`). El generador de documentación emite los módulos
   en el orden del sistema de archivos, por lo que el mismo contenido aparece en distinto orden.

| Paquete | Arq. | Causa |
|---|---|---|
| `tlania-asterisk` | amd64 | B: `.gnu_debugaltlink` y `.gnu_debuglink` de cada archivo ELF (1); orden de los módulos en `core-en_US.xml` (2). La lista de archivos y los conjuntos `NEEDED` de ELF son idénticos |
| `tlania-asterisk-dev` | amd64 | A: `autoconfig.h` define cinco macros de bibliotecas opcionales solo en la construcción desde cero |
| `tlania-asterisk-dahdi` | amd64 | A: `chan_dahdi.so` enlaza libss7 y libopenr2 y el paquete suma dos `Depends` (verificado archivo por archivo); B para los demás módulos |
| `tlania-asterisk-dbgsym` | amd64 | B: contiene los archivos de depuración que reescribe el multiarchivo de `dwz` (1); no se abrió archivo por archivo |
| `tlania-asterisk-dahdi-dbgsym` | amd64 | B y A: archivos de depuración de los módulos anteriores; no se abrió archivo por archivo |

`lab/compare-rc.sh` cuenta un paquete como explicado cuando su nombre tiene una fila en la tabla, por lo que el código de
salida 0 solo significa que cada diferencia tiene una fila; este documento es el que dice si la explicación es cierta.

## Seguimiento

- Hacer la construcción hermética: o bien listar `libss7-dev`, `libopenr2-dev`, `libnewt-dev`, `libopus-dev` y `libresample-dev`
  como Build-Depends (y agregar las bibliotecas de ejecución a la ISO) o bien desactivar esas funciones en `debian/rules`.
  Cualquiera de las dos cambia `tlania-asterisk` y por tanto necesita un nuevo candidato de publicación; es una decisión
  para después de 0.1.0 alpha, salvo que se promueva el paquete DAHDI.
- La reproducibilidad bit a bit (causa B) requiere `dwz` sin un multiarchivo compartido (o un orden de entrada estable) y un
  generador de documentación ordenado. No se necesita para la alpha.
