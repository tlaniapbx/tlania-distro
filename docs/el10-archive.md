# La línea AlmaLinux 10 / RPM (plan v2): nota de archivo

Congelada el 2026-11-21 por la decisión D22 (base Debian 13 + Asterisk 24 LTS). Nada de lo que hay aquí continúa; todo se puede recuperar a partir de las etiquetas de abajo.

## Etiquetas

| Etiqueta | Dónde | A qué apunta |
|---|---|---|
| `el10-final` | 19 repositorios de componentes (cabeza de la rama `tlania`), `tlania-asterisk`, `tlania-release` (cabeza de `main`), `tlania-distro` (commit anterior al plan v3) | código renombrado con los spec RPM, CI `el10.yml`, política SELinux, scripts de la ISO con kickstart |
| `el10-bridge-final` | 15 repositorios de componentes (rama `issabel-bridge`), `tlania-distro` (rama `bridge-tests`) | versión puente de los paquetes `issabel-*` y su arnés de pruebas (T7.2) |
| `pre-rename`, `pre-rename-packaged` | repositorios de componentes | entradas del renombre (puntos de control del plan v2) |

## Hasta dónde llegó la línea

- CI de RPM (`.github/workflows/el10.yml`, AlmaLinux 10, PHP de AppStream 8.4 y de Remi 8.5) en verde sobre la cabeza de `tlania` en los 19 repositorios de componentes.
- RPM de `tlania-asterisk` 24.0.0, `tlania-release` 0.1.0-0.1.alpha1 (solo canal testing, D21).
- ISO `tlania-0.1.0-alpha.1-x86_64.iso` (kickstart, 1.89 GiB) instalada en BIOS, UEFI y Secure Boot en QEMU; la prueba de instalación automatizada (T9.8) no llegó a estar en verde dos veces: el bug F1 se corrigió después y la nueva ejecución nunca se hizo. Hay una copia de esa ISO en el almacenamiento de ISO del laboratorio Proxmox; es la imagen de origen EL10 para las pruebas de migración de la Fase 18. Necesita una CPU x86-64-v3.
- Versión puente construida y probada en contenedores (escenario de obsolescencia en verde); su verificación independiente nunca se ejecutó.
- Sin hacer: fases 7 (el resto), 8 (flujo de trabajo de publicación), 10 (validación en la VM de referencia).

## Reconstruir algo de esta línea

`git checkout el10-final` en el repositorio y después `.github/ci/el10.sh` dentro de un contenedor `almalinux:10` (véase `docs/installer/README.md` en esa etiqueta para la ISO). Las salidas de construcción del laboratorio se borraron; solo quedan las etiquetas y la copia de la ISO.

## Reutilizado por el plan v3

El renombre, todo el código PHP/JS, la lógica de las pruebas y las compuertas, la limpieza de artes gráficas y licencias, la clave de firma (si pasa apt 3.0/sqv), el arnés de pruebas de instalación con QEMU, el contrato del primer arranque, la lógica de respaldo de `tlania-migrate-from-issabel --prepare` (base de `tlania-export`).
