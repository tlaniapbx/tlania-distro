# Tlania

Tlania es una distribución de central telefónica (PBX) basada en Issabel, construida sobre
Debian 13 "trixie" amd64 con Asterisk 24 LTS, PHP 8.4 y MariaDB 11.8 (decisión D22 del plan
`odd/tasks/tlania-debian13.md`). Tlania se distribuye con paquetes de Debian 13; Tlania no es
Debian ni está respaldada por el proyecto Debian.

La primera versión, Tlania 0.1.0 alpha, es una prueba de concepto, no apta para producción, y
todavía está en desarrollo. Así se entrega:

- Los componentes se empaquetan como `.deb` (carpeta `debian/` en cada repositorio, D24); el
  metapaquete `tlania` instala el conjunto completo.
- Los paquetes se publican en un repositorio APT firmado, construido con aptly: la suite
  `tlania-13-testing` (habilitada) y la suite `tlania-13` (deshabilitada hasta la primera versión que
  no sea alfa), con un paquete de anillo de claves y fuentes deb822 con `Signed-By` (D35, D21).
- Una ISO instalable sin conexión se construye a partir de la netinst oficial de Debian 13 con un
  preseed, sin modificar su cadena de arranque; también hay un script de netinstall para un Debian 13
  existente (Fase 17).
- Desde un Issabel no hay actualización en sitio: los datos se exportan del sistema antiguo y se
  importan en un Tlania nuevo (Fase 18).

La línea anterior sobre AlmaLinux 10 con paquetes RPM está congelada en la etiqueta `el10-final` y
no continúa; qué alcanzó y cómo recuperarla está en `docs/el10-archive.md`.

Este repositorio reúne lo que no pertenece a un componente concreto:

| Carpeta | Contenido |
|---|---|
| `odd/tasks/` | Plan de trabajo de Tlania 0.1.0 alpha sobre Debian 13 (`tlania-debian13.md` y una carpeta con un archivo por fase, con su bitácora); `tlania-distro.md` es el plan anterior (línea AlmaLinux 10), conservado como historial |
| `docs/debian/` | Investigación de la línea Debian 13, inventario de supuestos EL/RPM en el código y resultados de los spikes de la Fase 13 |
| `docs/release/` | Repositorio APT, firma y rotación de claves, actualizaciones, notas de la versión |
| `docs/manual/` | Manual de usuario en español (borradores de la línea AlmaLinux 10 que la Fase 20 reescribe para Debian) |
| `docs/installer/` | Documentación del instalador y resultados de las pruebas de instalación |
| `docs/research/` | Investigación de la modernización (auditoría del código, decisión de plataforma, hoja de ruta, evaluación de distribución e instalador) |
| `docs/baseline/` | Estado de referencia del servidor de laboratorio (paquetes, servicios, SELinux, cambios manuales, licencias) |
| `docs/proxmox-lab.md` | Laboratorio de pruebas Proxmox: datos del anfitrión, recursos y reglas duras |
| `iso/`, `netinstall/` | Construcción y prueba de la ISO; script de instalación sobre un sistema existente |
| `repo/` | Publicación del repositorio APT con aptly |
| `lab/` | Scripts que controlan el laboratorio Proxmox y los invitados QEMU locales |
| `rename/` | Mapa, inventario, herramienta y compuerta del renombre de Issabel a Tlania |
| `docker/` | Entornos de pruebas en contenedores: `deb-build/` (imagen de construcción `tlania/deb-build:13`) y `base-deb13/` (base de pruebas `tlania/base:deb13`) de la línea Debian; las capas de AlmaLinux 10 son la línea congelada |
| `tools/` | Configuración de PHPCompatibility (`tools/phpcs/`) y el generador del tablero del plan (`tools/plan-board.py`) |

## Espacio de trabajo

Los componentes viven en repositorios hermanos, clonados en la misma carpeta:

```
Tlania/
  tlania-distro/        este repositorio
  tlania-framework/     tlania-firstboot/   tlania-config_helpers/   tlaniaPBX/
  tlania-pbx/           tlania-system/      tlania-security/         tlania-email_admin/
  tlania-reports/       tlania-agenda/      tlania-endpointconfig2/  tlania-my_extension/
  tlania-extras/        tlania-storage/     tlania-geoip/            tlania-packetbl/
  tlania-portknock/     tlania-prosody-auth/ tlania-control-panel/
  tlania-release/       tlania-asterisk/    tlania-repo/
```

La línea Debian se trabaja en la rama `debian13` de los repositorios de código; `tlania-distro` se
trabaja en `main`. La CI de la línea Debian (`.github/workflows/deb13.yml` + `.github/ci/deb13.sh`:
construye el `.deb` y ejecuta las pruebas del repositorio en un contenedor `debian:13`) ya está en
verde en `tlania-config_helpers` (T13.4) y se extiende al resto de los repositorios durante la
Fase 15. Las imágenes Docker de la línea Debian se construyen desde
`tlania-distro/docker` con `sudo docker build -t tlania/deb-build:13 deb-build` y
`sudo docker build -t tlania/base:deb13 base-deb13` (instrucciones en `docker/deb-build/README.md`
y `docs/debian/spikes/ENV-docker.md`). Los objetivos `make build`, `make up` y `make smoke` de
`docker/Makefile` construyen y prueban todavía las capas de AlmaLinux 10 de la línea congelada.
Las pruebas finales de cada versión se hacen en el laboratorio Proxmox con una instalación limpia
desde la ISO, no en Docker.

## Créditos y licencia

Tlania es software libre. El código propio de este repositorio se distribuye bajo la GNU
General Public License versión 3 o posterior (`LICENSE`). Tlania deriva de Issabel (Issabel
Foundation), que a su vez deriva de Elastix (PaloSanto Solutions); la modernización y la
distribución Tlania son obra de Evert Daniel Romero Garrido. Consulte `NOTICE`.
