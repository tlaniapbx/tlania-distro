# Respaldo y restauración

> **Pendiente de verificación: T19.7, T18.4** — falta el respaldo → restauración en una segunda VM con Debian 13: formato del nombre del archivo de respaldo, ruta de la base SASL en Debian, restauración de respaldos de la línea anterior y respaldos programados. El texto de abajo describe todavía la línea anterior.

Tlania respalda la configuración y los datos de la central desde la interfaz web, en
**System → Backup/Restore**. Un respaldo es un archivo `.tar` que se guarda en el servidor y que
conviene copiar fuera de él.

## Ruta rápida

1. Entre como `admin` y abra **System → Backup/Restore**.
2. Elija qué incluir (o todo) y cree el respaldo.
3. Descargue el archivo `tlaniabackup-<fecha>.tar` `<<T7.9: formato exacto del nombre>>` y guárdelo
   fuera del servidor.

Para restaurar: en la misma página, elija un respaldo (del servidor o subido) y restáurelo.

## Qué conviene saber

| Tema | Detalle |
|---|---|
| Dónde quedan | `/var/www/backup` en el servidor |
| Nombre de los archivos | `tlaniabackup-*.tar`; Tlania también restaura los respaldos de Issabel (`issabelbackup-*.tar`) `<<T7.9>>` |
| Correo | El respaldo incluye la base de contraseñas de los buzones (`/etc/sasl2/sasldb2`); la restauración la repone antes del login: los buzones entran con su contraseña y conservan el correo |
| Programados | `<<T7.9: respaldos programados, si se documentan>>` |
| Verificado | Respaldo y restauración forman parte de la batería de servicios validada en el laboratorio |

## Recomendaciones

- Copie los respaldos a otro equipo: un respaldo que solo vive en el servidor se pierde con él.
- Antes de actualizar o migrar, haga un respaldo completo.
- Pruebe una restauración de vez en cuando en un equipo aparte.

## Fuentes

| Dato | Fuente |
|---|---|
| Menú Backup/Restore | `tlania-system/menu.xml:102` |
| `/var/www/backup` | `tlania-system/modules/backup_restore/index.php:567` |
| `tlaniabackup-*`, restauración de `issabelbackup-*` | `tlania-distro/rename/map.tsv:71`; `odd/tasks/tlania-distro/phase-07-upgrade-migration.md` T7.9 |
| `sasldb2` en el respaldo y la restauración | `tlaniaPBX/docs/modernization/install-el10/12-pruebas-modulos.md:296-299` |
| Batería de servicios con respaldo/restauración | `install-el10/12-pruebas-modulos.md:76,103` |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `<<T7.9: formato exacto del nombre>>`, `<<T7.9>>`, `<<T7.9: respaldos programados ...>>` | T7.9 (formato de respaldo de Tlania, versión del formato) |
