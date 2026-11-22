# Actualización desde Issabel

> **Pendiente de verificación: T18.6** — esta página la sustituye `07-migracion-desde-issabel.md`, que escribe T18.6 a partir del ensayo de migración (T18.5) y de la validación T19.5: `tlania-export` en el sistema antiguo y `tlania-import` en un Tlania nuevo, tiempos y espacio medidos, cómo volver atrás. No hay actualización en sitio a Debian 13. El texto de abajo describe un camino de la línea anterior que ya no existe.

Hay un solo camino de actualización en sitio: desde **Issabel modernizado sobre AlmaLinux 10**
(los paquetes `issabel-*` de la modernización a AlmaLinux 10, PHP 8.5, Asterisk 24 y MariaDB 11.8).
Desde **Issabel 5 sobre Rocky Linux 8** no se actualiza: se instala Tlania nuevo y se restaura un
respaldo.

| Origen | Método | Estado |
|---|---|---|
| Issabel modernizado en AlmaLinux 10 | Versión puente + `tlania-migrate-from-issabel` + `dnf upgrade` | Soportado; ensayado en `<<T7.10>>` y validado en `<<T10.2>>` |
| Issabel 5 en Rocky Linux 8 (EL8) | Respaldo en Issabel 5 → instalación nueva de Tlania → restauración | **No probado en el laboratorio** (T12.5) |
| Issabel 4 o anteriores, Elastix | No soportado | — |

## Escenario 1: Issabel modernizado en AlmaLinux 10

### Por qué hace falta una versión puente

Cuando un paquete `tlania-X` reemplaza a `issabel-X`, rpm ejecuta los scripts de desinstalación
del paquete **viejo**, que borran menús, permisos, bases de datos de los módulos, el módulo SELinux
y desactivan el firewall. Esos scripts están en la base de rpm del servidor y no se pueden cambiar
desde los paquetes nuevos. Por eso primero se instala una última versión de los paquetes
`issabel-*` (la versión puente) cuyos scripts no borran nada mientras dura la migración.

### Antes de empezar

- Haga un respaldo completo ([Respaldo y restauración](08-respaldo-restauracion.md)) y cópielo
  fuera del servidor.
- Si es una máquina virtual, tome una instantánea.
- Planifique una ventana sin llamadas: Asterisk se reinicia.

### Pasos

1. Instalar la versión puente: `<<T7.10: comando exacto>>`.
2. Comprobar las condiciones: `tlania-migrate-from-issabel --check` (versiones puente instaladas,
   espacio libre, estado de servicios, respaldo presente). Si falta algo, indica cuál.
3. Preparar: `tlania-migrate-from-issabel --prepare` (crea la marca de migración y guarda una copia
   de configuraciones y bases en `/var/lib/tlania/migration-backup/<fecha>/`).
4. Añadir el repositorio de Tlania: `<<T7.10: comando exacto>>`.
5. Actualizar: `dnf upgrade` `<<T7.10: opciones exactas>>`. Todos los paquetes `issabel-*` pasan a
   `tlania-*` en una transacción.
6. Terminar: `tlania-migrate-from-issabel --finish` (se ejecuta solo al final de `dnf`; se puede
   repetir a mano). Mueve el estado restante y borra la marca.
7. Consultar el resultado: `tlania-migrate-from-issabel --status`; registro en
   `/var/log/tlania/migration.log`.

### Qué cambia para los usuarios

- Todos los usuarios de la interfaz web deben **volver a iniciar sesión** una vez (cambia el
  nombre de la cookie de sesión).
- PHP no cambia: un servidor con PHP 8.5 de Remi sigue con Remi 8.5.
- Los archivos propios del administrador (`/etc/asterisk/*_custom.conf`) no se modifican; al final
  se listan los que mencionan nombres de Issabel para revisarlos a mano.
- Nombres nuevos de paquetes, rutas, servicios y tablas: ver las
  [notas de la versión](../release/notes-0.1.0-alpha.md#cambios-incompatibles-respecto-de-issabel).

### Si la actualización se interrumpe

`<<T7.10: procedimiento de recuperación ensayado (dnf history redo / --finish)>>`.

## Escenario 2: Issabel 5 en Rocky Linux 8

> **No probado en el laboratorio.** Falta un respaldo real de un Issabel 5 (T12.5). Haga primero
> una prueba en un equipo aparte.

1. En el Issabel 5: **System → Backup/Restore**, respaldo completo; copie el archivo `.tar` fuera
   del servidor.
2. Instale Tlania nuevo ([ISO](03-instalacion-iso.md) o [netinstall](04-netinstall.md)) y complete
   el [primer arranque](06-primer-arranque.md).
3. En Tlania: suba el respaldo en **System → Backup/Restore** y restáurelo. Tlania acepta los
   respaldos de Issabel 5 (`issabelbackup-*.tar`) y traduce sus rutas `<<T7.9>>`.

Diferencias conocidas entre EL8 y EL10 que afectan a la restauración:

| Tema | Qué pasa |
|---|---|
| Troncales y extensiones `chan_sip` | Asterisk 24 no tiene `chan_sip`: hay que recrearlas como PJSIP. Equivalencias en [Troncales](12-troncales.md#equivalencias-chan_sip--pjsip) |
| Contraseñas de buzones | La base SASL de EL8 (Berkeley DB) no se lee en EL10; las contraseñas vuelven con la restauración del respaldo |
| Mapas de Postfix `hash:` | Pasan a `lmdb:` |

## Fuentes

| Dato o comando | Fuente |
|---|---|
| Escenarios soportados | `odd/tasks/tlania-distro/phase-11-docs-publication.md` T11.1; decisión D16 |
| Peligro de los scripts viejos; versión puente | `odd/tasks/tlania-distro/phase-07-upgrade-migration.md` ("Verified hazard"), T7.2 |
| `--check`, `--prepare`, `--finish`, `--status`, registro, copia en `migration-backup` | `phase-07-upgrade-migration.md` T7.2, T7.3 |
| Relogin por cookie | `tlania-distro/rename/map.tsv:67-69` |
| PHP de Remi conservado | decisión D9 (revisada) |
| `*_custom.conf` solo reportados | decisión D18; `phase-07-upgrade-migration.md` T7.8 |
| Restauración de respaldos Issabel 5 | `phase-07-upgrade-migration.md` T7.9; `rename/map.tsv:71` |
| Menú Backup/Restore | `tlania-system/menu.xml:102` |
| `chan_sip` deshabilitado en Asterisk 24 | `tlaniaPBX/docs/modernization/ASTERISK24_COMPATIBILITY.md:25-27` |
| SASL de EL8, `hash:` → `lmdb:` | `tlaniaPBX/docs/modernization/install-el10/12-pruebas-modulos.md:290` |
| Migración desde EL8 sin probar | `tlaniaPBX/docs/modernization/MODERNIZATION_STATUS.md:64`; `phase-12-post-release.md` T12.5 |
| Comandos `tlania-migrate-from-issabel` | **la herramienta aún no existe** (T7.3); trazar a `docs/upgrade/from-issabel.md` de T7.10 |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `<<T7.10>>`, `<<T7.10: comando exacto>>` (×2), `<<T7.10: opciones exactas>>`, `<<T7.10: procedimiento de recuperación ...>>` | T7.10 (`docs/upgrade/from-issabel.md`, tal como se ejecutó) |
| `<<T10.2>>` | T10.2 (actualización de la VM real) |
| `<<T7.9>>` | T7.9 (mapa de rutas de la restauración) |
