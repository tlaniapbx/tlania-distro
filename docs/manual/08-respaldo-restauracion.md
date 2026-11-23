# Respaldo y restauración

Tlania respalda la configuración y los datos de la central desde la interfaz web, en
**Sistema → Respaldar/Restaurar** (*System → Backup/Restore*). Un respaldo es un archivo `.tar` que
se guarda en el servidor y que conviene copiar fuera de él.

## Ruta rápida

1. Entre como `admin` y abra **Sistema → Respaldar/Restaurar**.
2. Elija qué incluir (o todo) y cree el respaldo.
3. Descargue el archivo `tlaniabackup-<AAAAMMDDhhmmss>-<xx>.tar` y guárdelo fuera del servidor.

Para restaurar: en la misma página, elija un respaldo del servidor (o súbalo) y restáurelo.

## Qué conviene saber

| Tema | Detalle |
|---|---|
| Dónde quedan | `/var/www/backup` en el servidor |
| Nombre de los archivos | `tlaniabackup-` + fecha y hora (`AAAAMMDDhhmmss`) + dos caracteres + `.tar`, por ejemplo `tlaniabackup-20261123101530-a7.tar`. Un `.tar` subido desde otro equipo se guarda como `tlaniabackup-<fecha y hora>-up.tar` |
| Tamaño máximo de una subida | 3 GB |
| Respaldos de Issabel | Tlania restaura también los respaldos de Issabel 5 (`issabelbackup-*.tar`): los archivos se colocan en las rutas de Tlania y los nombres se adaptan |
| Correo | El respaldo incluye la base de contraseñas de los buzones (`/etc/sasldb2`); al restaurar, los buzones entran con su contraseña y conservan el correo |
| Respaldos programados | En la misma página: **Establecer Respaldo Automático** crea un respaldo diario, semanal o mensual, y **Borrar backups más antiguos que** borra los respaldos con más de 1, 7, 30, 60, 120 o 365 días |

Para pasar una central Issabel completa a Tlania, use la [migración](07-migracion-desde-issabel.md):
copia también buzones, grabaciones, correo y reglas del firewall.

## Recomendaciones

- Copie los respaldos a otro equipo: un respaldo que solo vive en el servidor se pierde con él.
- Antes de actualizar o migrar, haga un respaldo completo.
- Pruebe una restauración de vez en cuando en un equipo aparte.
