# La línea AlmaLinux 10 / RPM: nota de archivo

Congelada el 2026-11-21 al decidir que la base pasa a Debian 13 + Asterisk 24 LTS. Nada de lo que hay aquí continúa; todo se puede recuperar a partir de las etiquetas de abajo.

## Etiquetas

| Etiqueta | Dónde | A qué apunta |
|---|---|---|
| `el10-final` | 19 repositorios de componentes (cabeza de la rama `tlania`), `tlania-asterisk`, `tlania-release` (cabeza de `main`), `tlania-distro` (commit anterior al cambio de base a Debian 13) | código renombrado con los spec RPM, CI `el10.yml`, política SELinux, scripts de la ISO con kickstart |
| `el10-bridge-final` | 15 repositorios de componentes (rama `issabel-bridge`), `tlania-distro` (rama `bridge-tests`) | paquete de transición de los paquetes `issabel-*` y su arnés de pruebas |
| `pre-rename`, `pre-rename-packaged` | repositorios de componentes | entradas del renombre (puntos de control de la línea EL10) |

## Hasta dónde llegó la línea

- CI de RPM (`.github/workflows/el10.yml`, AlmaLinux 10, PHP de AppStream 8.4 y de Remi 8.5) en verde sobre la cabeza de `tlania` en los 19 repositorios de componentes.
- RPM de `tlania-asterisk` 24.0.0, `tlania-release` 0.1.0-0.1.alpha1 (solo canal testing).
- ISO `tlania-0.1.0-alpha.1-x86_64.iso` (kickstart, 1.89 GiB) instalada en BIOS, UEFI y Secure Boot en QEMU; la prueba de instalación automatizada no llegó a estar en verde dos veces: el defecto encontrado (falta el archivo de inicio de sesión único de la web) se corrigió después y la nueva ejecución nunca se hizo. Hay una copia de esa ISO en el almacenamiento de ISO del laboratorio Proxmox; es la imagen de origen EL10 para las pruebas de migración. Necesita una CPU x86-64-v3.
- Versión puente construida y probada en contenedores (escenario de obsolescencia en verde); su verificación independiente nunca se ejecutó.
- Sin hacer: el resto de la migración de paquetes, el flujo de trabajo de publicación y la validación en la VM de referencia.

## Reconstruir algo de esta línea

`git checkout el10-final` en el repositorio y después `.github/ci/el10.sh` dentro de un contenedor `almalinux:10` (véase `docs/installer/README.md` en esa etiqueta para la ISO). Las salidas de construcción del laboratorio se borraron; solo quedan las etiquetas y la copia de la ISO.

## Trampas de la línea EL10 (retiradas de las instrucciones de trabajo del repositorio)

Reglas de trabajo que valían solo para la línea AlmaLinux 10 / RPM. Describen lo que hay en la etiqueta `el10-final`; no aplican a la línea Debian 13.

- Empaquetado RPM: cada componente tenía un `*.spec` en la raíz (`tlania-<x>.spec`, `tlaniaPBX.spec`); `build/2.5`, `build/4.0`, `build/6.0` eran árboles de spec heredados que no se editaban. Los paquetes `tlania-*`/`tlaniaPBX` llevaban `Obsoletes`/`Provides` de los antiguos `issabel-*`/`issabelPBX` (esa decisión quedó sustituida por el cambio de base a Debian 13); la licencia y el historial `%changelog` se conservaban.
- CI: `.github/workflows/el10.yml` + `.github/ci/el10.sh` (iguales en todos los repositorios de componentes; se editaba una copia y se sincronizaban todas): construía el RPM en `almalinux:10` y ejecutaba las pruebas como usuario sin privilegios, con PHP 8.4 de AppStream y 8.5 de Remi. Archivos por repositorio: `.github/ci/deps`, `.github/ci/skip`, `.github/ci/asroot`.
- Ramas: el renombre se hizo en la rama `tlania` de todos los repositorios a la vez; `main` conservaba los nombres de Issabel (`issabelpbx.log`, `IssabelSmarty`) hasta el cambio conjunto de ramas.
- EL10: la base de cyrus-sasl está en `/etc/sasl2/sasldb2`; MariaDB corre como `mariadbd`; dnf no resuelve los requisitos de archivo `/bin/*` ni `/sbin/*` (usrmerge): se requieren paquetes.
- SELinux: política CIL propia (`tlania-framework/additionals/usr/share/tlania/selinux/tlania.cil`, notas en `tlaniaPBX/docs/modernization/install-el10/selinux.md`, página sobre SELinux del manual EL10, eliminada de `main` (la sección vigente es `docs/manual/10-apparmor.md`)).
- Pila Docker EL10 (`docker/` en `el10-final`): capas `tlania/base:alma10` → `tlania/pbx:alma10-ast24.0.0` → `tlania/framework` → `tlania/tlaniapbx` → capas de módulos (`pbxmodule`, `systemmodule`, `myextension`, `reportsmodule`, `securitymodule`, `agendamodule`, `emailmodule`, `endpointconfig`, `smallmodules`, `controlpanel`, todas `:alma10`); contexto de construcción de `framework` y `tlaniapbx` = raíz del espacio de trabajo (`context: ../..`, `Dockerfile.dockerignore` por Dockerfile); dentro de cada build un repositorio tenía su nombre corto sin `tlania-` (`/src/pbx`) y su spec en `/src/<x>/tlania-<x>.spec`; unidades de primer arranque `tlania-docker-init` y `tlania-<capa>-init`.
- ISO: kickstart `iso/tlania.ks` con los RPM descargados por `iso/fetch-rpms.sh` (`iso/Containerfile`, `iso/test-install.sh`); la guía está en `docs/installer/README.md` de esa etiqueta.

## Reutilizado en la línea Debian 13

El renombre, todo el código PHP/JS, la lógica de las pruebas y las compuertas, la limpieza de artes gráficas y licencias, la clave de firma (si pasa apt 3.0/sqv), el arnés de pruebas de instalación con QEMU, el contrato del primer arranque, la lógica de respaldo del script de migración del archivo EL10 (`--prepare`; véase la etiqueta `el10-bridge-final`) (base de `tlania-export`).
