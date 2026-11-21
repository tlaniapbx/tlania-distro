# Actualizaciones

Tlania se actualiza con `dnf`, como cualquier AlmaLinux: un solo comando trae a la vez las
actualizaciones del sistema operativo (AlmaLinux), de EPEL y de Tlania. Los paquetes y los índices
del repositorio de Tlania están firmados; `dnf` rechaza cualquier archivo alterado.

## Ruta rápida

```sh
dnf upgrade
```

Haga antes un [respaldo](08-respaldo-restauracion.md) si la actualización incluye Asterisk o
paquetes `tlania-*`, y aplíquela fuera del horario de llamadas.

## Canales

| Repositorio | Habilitado | Contenido |
|---|---|---|
| `tlania` (stable) | no | Versiones validadas; vacío hasta la primera versión que no sea alpha |
| `tlania-testing` | sí | Tlania 0.1.0 alpha y sus actualizaciones |
| `tlania-source` | no | Paquetes fuente (SRPM) |

Tlania 0.1.0 alpha es una prueba de concepto y se publica solo en `tlania-testing`, que viene
habilitado. Actualizar:

```sh
dnf upgrade
```

No use Tlania 0.1.0 alpha en producción. La regla de promoción de `testing` a `stable` y la ruta de los
arreglos de seguridad están en `<<T8.5: docs/release/updates.md>>`.

## Firma del repositorio

Todos los repositorios de Tlania usan `gpgcheck=1` y `repo_gpgcheck=1` con la clave
`/etc/pki/rpm-gpg/RPM-GPG-KEY-Tlania` (huella `A6D2 4829 7AB2 E6CE E70A  5C5E 755F C777 9BC9 9E1A`).
Si `dnf` informa `Bad PGP signature`, no fuerce la instalación: el índice no es el que firmó
Tlania.

Cuando la subclave de firma se renueve (antes de 2028-11-20), una nueva versión de `tlania-release`
trae la clave actualizada; si `dnf` la pide, impórtela con:

```sh
rpm --import /etc/pki/rpm-gpg/RPM-GPG-KEY-Tlania
```

## PHP

| Instalación | PHP | Qué hace `dnf upgrade` |
|---|---|---|
| Nueva (ISO o netinstall) | 8.4 de AppStream (`php8.4-*`) | Lo actualiza dentro de 8.4; la exclusión `excludepkgs=php*-8.3.*` de `/etc/dnf/dnf.conf` impide que una extensión instalada por nombre (`dnf install php-bcmath`) cambie todo PHP a 8.3 |
| Actualizada desde Issabel modernizado | 8.5 de Remi | Sigue con Remi 8.5 |

No quite esa exclusión: sin ella, `dnf install php-<extensión>` resuelve al paquete 8.3 y, con
`--allowerasing`, propone reemplazar todo PHP 8.4 por 8.3.

## Asterisk

Asterisk viene solo del repositorio `tlania` (paquete `tlania-asterisk`, Asterisk 24 LTS). Las
versiones 24.x nuevas se publican primero en `testing` `<<T8.5: guía de exclusión/versionlock para Asterisk>>`.

## Fuentes

| Dato o comando | Fuente |
|---|---|
| Repositorios, habilitados, URL, `gpgcheck`/`repo_gpgcheck` | `tlania-release/src/tlania.repo:5-27`; `tlania-release/README.md:22-31` |
| AlmaLinux/EPEL desde sus propios repositorios | `tlania-release/src/tlania.repo:3` |
| `Bad PGP signature` con un índice alterado | `tlania-distro/docs/release/repository.md:43` |
| Rotación de subclave e `rpm --import` | `tlania-distro/docs/release/key-rotation.md:121-135` |
| PHP 8.4, exclusión, riesgo de `--allowerasing` | `tlania-distro/docs/installer/prototypes.md:136-161` |
| Remi 8.5 en sistemas actualizados | decisión D9 (revisada) |
| Asterisk solo de `tlania`; 24.x por testing | `odd/tasks/tlania-distro/phase-08-repo-signing-release.md` T8.5; `phase-12-post-release.md` T12.3 |
| `dnf upgrade` | `prototypes.md:138-141` |
| `dnf upgrade` | `tlania.repo` de tlania-release (D21: `tlania-testing` habilitado, `tlania` deshabilitado); **no ejecutado todavía** (`<<T8.4>>`: el canal testing se llena con rc1) |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `<<T8.5: docs/release/updates.md>>` | T8.5 (política de actualizaciones) |
| `<<T8.5: guía de exclusión/versionlock para Asterisk>>` | T8.5 |
| `<<T8.4>>` (traza del canal testing) | T8.4 (rc1 publicado en `testing`) |
