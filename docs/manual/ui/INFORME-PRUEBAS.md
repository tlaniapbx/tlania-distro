<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Informe de la prueba de la interfaz web

Este informe resume la prueba completa de la interfaz web de Tlania hecha el 2026-12-02 en una central de laboratorio con la ISO con DAHDI de la versión 0.1.0-alpha.3. Sus cifras se calculan con `tools/manual-shots/test_report.py` a partir de los archivos de esta carpeta; no se escriben a mano.

## Alcance

- **Recorrido:** 8 menús, 76 páginas de menú y 69 páginas de módulos de la PBX (véase el [mapa](map.md)).
- **Manual:** 10 capítulos ilustrados, con **163 figuras** (cuadros rojos numerados y lista que explica cada uno). La carpeta de imágenes tiene 169 PNG y 164 archivos con los recuadros de cada figura.
- **Cómo se probó:** con el usuario administrador, sin llamadas reales (PSTN=0: ninguna troncal se registró contra un proveedor), con una instantánea de la central tomada antes. Todo objeto de prueba lleva el prefijo `uitest` y se borró al terminar.

## Funciones probadas

| Área | Funciona | Con nota | Falla | Sin probar | Total |
|---|---:|---:|---:|---:|---:|
| Sistema | 40 | 8 | 1 | 15 | 64 |
| Mi extensión | 1 | 1 | 1 | 2 | 5 |
| Extras | 0 | 2 | 0 | 2 | 4 |
| Menú PBX | 12 | 0 | 0 | 0 | 12 |
| Módulos PBX a-l | 102 | 0 | 0 | 10 | 112 |
| Módulos PBX m-z | 32 | 6 | 0 | 4 | 42 |
| Reportes | 14 | 9 | 2 | 8 | 33 |
| Agenda | 11 | 1 | 1 | 3 | 16 |
| Correo | 14 | 3 | 1 | 4 | 22 |
| Seguridad | 22 | 4 | 2 | 9 | 37 |
| **Total** | **248** | **34** | **8** | **57** | **347** |

El detalle por función está en `pruebas/<área>.md`. «Falla» incluye las que ya están reparadas en una rama.

## Fallas

Hay **73** fallas registradas ([registro](FALLAS.md)):

| Gravedad | Total | Reparadas en rama | En parte | Abiertas | No reproducibles |
|---|---:|---:|---:|---:|---:|
| Alta | 6 | 3 | 1 | 2 | 0 |
| Media | 22 | 16 | 0 | 6 | 0 |
| Baja | 45 | 14 | 0 | 30 | 1 |

Las **34** reparaciones están en **28 ramas** de 9 repositorios, con 43 commits: 10 ya fusionadas a `main` y 18 por fusionar ([ramas de reparación](REPARACIONES.md)).

## Lo que no se pudo probar

57 de las 347 filas de prueba quedaron sin probar, siempre con el motivo escrito en su fila. Los motivos se repiten:

- **Acciones que cortan la central o la dejan inservible:** apagar o reiniciar el servidor, cambiar la dirección de red, activar el DHCP, cambiar la hora o apagar el cortafuegos y Fail2Ban.
- **Acciones con efectos fuera de la central:** pedir un certificado, guardar una clave de GeoIP, usar un servidor SMTP real, enviar correo al exterior y restaurar un respaldo.
- **Lo que exige llamadas o troncales reales (PSTN=0):** las llamadas, las tarifas y la facturación, y parte de los reportes de llamadas.
- **Lo que exige datos que la central de prueba no tenía:** buzones de voz con mensajes, teléfonos para reiniciar, extensión asociada al administrador (Llamadas Perdidas y Resumen salieron vacías).

## Qué debe decidir el responsable

1. **Fusionar las 18 ramas de reparación pendientes** a `main` de su repositorio, en el orden de [REPARACIONES.md](REPARACIONES.md). Hasta entonces la ISO no lleva lo que esas ramas reparan.
2. **Revisar las solicitudes de cambios abiertas** (marcadas **PR** en [REPARACIONES.md](REPARACIONES.md)) y subir las ramas que solo están en los repositorios locales; cada subida genera ejecuciones de integración continua que hay que revisar.
3. **Las fallas abiertas de gravedad alta**, que no tienen rama: Tlania Meet abre la sala en servidores públicos de terceros (EXT-001), la pantalla de DAHDI puede sobrescribir `chan_dahdi.conf` y `system.conf` (PBA-004, parte b) y la interfaz de la PBX pide fuentes e iconos a Internet (PBZ-002). Ordenadas por repositorio en la sección *Para la próxima ISO* del [registro](FALLAS.md).
4. **La central de laboratorio** tiene copiados a mano los archivos corregidos para comprobar las reparaciones; no hay que tratarla como referencia de la ISO.

## Cómo reconstruir el manual

```
python3 -I tools/manual-shots/failures_register.py --write   # registro de fallas
python3 -I tools/manual-shots/test_report.py --write         # este informe
bash tools/manual-pdf/build.sh --check                       # PDF del manual
```

Las imágenes se vuelven a sacar con `tools/manual-shots/shots.py` (véase su `README.md`).

<!-- pdf:start -->
## Tamaño del manual y del PDF

- **Texto:** unos 350 KB de Markdown en `docs/manual/` (con las páginas ilustradas) y unos 33 MB de imágenes en `docs/manual/img/ui/`.
- **PDF** (`docs/manual/Tlania-manual.pdf`, construido con `tools/manual-pdf/build.sh --check`): 276 páginas, 29 capítulos, 384 marcadores, fuentes incrustadas y ninguna dirección privada en el texto. Pesa **unos 36 MB** (35,7), casi todo por las 163 figuras: recomprimir los PNG sin pérdida no ahorra nada, porque ya están al máximo.
- **Para publicarlo:** al ser reproducible, conviene adjuntarlo a la release en lugar de guardar en git un archivo de 36 MB cada vez que cambie el manual.
<!-- pdf:end -->
