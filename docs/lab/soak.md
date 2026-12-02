# Prueba de resistencia y resiliencia en QEMU local

Por decisión del usuario, QEMU local sustituye al laboratorio Proxmox en estas pruebas. Todo lo que
no necesita hardware real, incluida la prueba de resistencia de 24 h, corre en invitados QEMU
instalados con `lab/qemu-iso-install.sh`. Regla del anfitrión: como máximo dos invitados
`tlania-*` a la vez (`ps -eo args= | grep -E '^(timeout [0-9]+ )?qemu-system[^ ]* .*-name tlania-'`),
y se apagan al terminar. Nunca se contacta el laboratorio ni ninguna dirección fuera del invitado;
sin RTPC (`PSTN=0`).

## Piezas

| Archivo | Dónde corre | Qué hace |
|---|---|---|
| `lab/soak.sh` | máquina de desarrollo | Aprovisiona (batería `setup 00 01`), escribe la regla de aprobación **antes** de arrancar el generador, arranca SIPp en el invitado, muestrea cada `--interval` s en `soak.tsv`, al final evalúa la regla: `SOAK: PASS` o `SOAK: FAIL (...)`. |
| `lab/resilience.sh` | máquina de desarrollo | `--reboots` (3) reinicios con `systemctl reboot` y `--resets` (1) cortes de energía con QMP `system_reset`, siempre en reposo (0 llamadas activas); después de cada uno: arranque (boot id nuevo), servicios, bases de datos, comprobaciones del invitado y etapa 11 de la batería. `RESILIENCE: PASS` o `RESILIENCE: FAIL (...)`. |
| `lab/lib/soak.sh` | máquina de desarrollo | `soak_rule_write`, `soak_eval` (la regla evaluada por un script, no a ojo), `qmp_exec`, `SOAK_COLUMNS`. |
| `lab/lib/soak-sample.sh` | invitado (root, `bash -s`) | Una fila de `soak.tsv`. |
| `lab/lib/resilience-checks.sh` | invitado (root, `bash -s`) | Estado del sistema, servicios, unidades fallidas, `mariadb-check --all-databases`, `PRAGMA integrity_check` de cada `/var/www/db/*.db`. |
| `lab/backup-restore.sh` | máquina de desarrollo | Respaldo desde la GUI en un invitado, restauración desde la GUI en un segundo invitado recién instalado y batería sobre el restaurado. `BACKUP-RESTORE: PASS` o `BACKUP-RESTORE: FAIL (...)`. |
| `lab/lib/backup-restore.sh` | máquina de desarrollo | `br_guest_port`, `br_restore_missing`, `br_fx107`. |
| `lab/lib/backup-restore-guest.sh` | invitado (root, `bash -s`) | Modo `source`: cuenta de correo por la GUI, mensajes, hechos (`facts.txt`) y respaldo por la GUI; modo `target`: los hechos comparados después de la restauración. |
| `tests/install/soak_test.sh`, `tests/install/backup_restore_test.sh` | CI | Todo lo anterior con sustitutos (ssh, socat, ps, curl, mariadb, sendmail, IMAP...), sin invitado. |

## Generador de llamadas: en el propio invitado

SIPp corre **dentro del invitado** contra `127.0.0.1:5060`, con el binario, el escenario
(`uac_call.xml`) y las credenciales digest de la batería de servidor real de tlaniaPBX
(`lib.sh` `xmlfor`). Por defecto la extensión GUITEST 7903 marca `*43` (prueba de eco) una vez
cada 10 s; cada llamada se contesta, dura 4 s y cuelga. `--caller` solo acepta extensiones GUITEST
creadas por la etapa 01 (7901 7902 7903 7905 7907, nunca 7904) y `--dial` solo un código de
función (`*NN`) o una extensión 79NN: ninguna troncal, ninguna RTPC.

Por qué no en una segunda VM o un contenedor: la NIC en modo usuario de QEMU solo reenvía
puertos TCP sueltos, no SIP con RTP, y el anfitrión admite dos invitados Tlania (el segundo hace
falta para el destino de la restauración). A diferencia de un generador en su propia VM o
contenedor, SIPp comparte CPU y memoria con la PBX; su RSS no se cuenta (solo asterisk, mariadbd, php-fpm y
apache2), y a una llamada cada 10 s su carga es despreciable.

## soak.tsv

Una cabecera y una fila por muestra, separadas por tabuladores:

`ts epoch asterisk_rss_kb mariadbd_rss_kb phpfpm_rss_kb apache2_rss_kb load1 mem_avail_kb active_calls ok_calls failed_calls journal_err failed_units nft_hash f2b_banned aa_denials php_fatal`

RSS en kB sumado por proceso (php-fpm: maestro y trabajadores; asterisk: solo el demonio, nunca
una consola `asterisk -r`); `ok_calls`/`failed_calls`: `SuccessfulCall(C)`/`FailedCall(C)` de
SIPp; `journal_err` (prioridad err o peor) y `aa_denials` (`apparmor="DENIED"` del kernel)
cuentan desde el inicio de la prueba; `php_fatal`: líneas `PHP Fatal` nuevas en los registros
web; `nft_hash`: 16 hex del sha256 de `nft list ruleset`. Un valor que el invitado no da es `NA`.
Una muestra que no se pudo tomar (SSH caído) queda en `soak.log` y falta en `soak.tsv`.

## Regla de aprobación (escrita antes de la ejecución)

`rule.txt` en `DIR/soak-<hora UTC>-<pid>/` se escribe antes de arrancar el generador (la prueba
lo comprueba). `lab/soak.sh --print-rule` la imprime sin tocar el invitado. Valores por defecto
de la ejecución de 24 h:

| Clave | 24 h | Significado |
|---|---|---|
| `min_samples` | 280 | filas en `soak.tsv` (288 esperadas a 5 min) |
| `baseline_from`-`baseline_to` | 7200-28800 | horas 2-8 después de la primera muestra |
| `final_window` | 21600 | las últimas 6 h |
| `rss_tolerance_pct` | 10 | por proceso: media final ≤ media de la base × 1,10 |
| `max_failed_calls` / `min_ok_calls` | 0 / 7776 | SIPp: 0 fallidas, ≥ 90 % de las 8640 llamadas |
| `max_failed_units` | 0 | en cada muestra |
| `max_aa_denials` / `max_php_fatal` | 0 / 0 | al final |
| `nft_stable` | 1 | el mismo hash en cada muestra |
| `logrotate_required` | 1 | `logrotate.service` arrancó durante la prueba (`facts.txt`) |

Con otra `--duration` los valores escalan en la misma proporción (base duration/12-duration/3,
ventana final duration/4, muestras duration/interval menos 1/36), y logrotate solo se exige
desde 24 h. Las llamadas se juzgan con los recuentos finales de SIPp (`final_ok_calls`, `final_failed_calls`
en `facts.txt`, de su último volcado al terminar), no con la última muestra, que ve el volcado
periódico de hasta 60 s antes. Al final, `soak.sh` deja que SIPp termine su última llamada y cuelga
cualquier llamada de `--caller` que haya quedado abierta (un UAC matado nunca envía BYE y `Echo()`
no termina): `resilience.sh` exige 0 llamadas activas antes de cada evento.
`journal_err` y `f2b_banned` se informan, no se juzgan; `tlaniapbx-errors.txt` guarda
las últimas líneas ERROR/FATAL de `tlaniapbx.log` para revisarlas.

## Uso

```bash
B=~/.cache/<prefijo>; lab/iso-answers.sh $B/run1
OVMF_SB_DIR=~/.cache/isom5/ovmf-sb lab/qemu-iso-install.sh --run-dir $B/run1 \
  --iso <iso> --firmware uefi --cpu host --ssh-port 22461 --https-port 22471 \
  --stages "checks battery" --battery "setup 00 01"      # invitado con salida a la red y SIPp
lab/soak.sh --run-dir $B/run1 --ssh-port 22461            # 24 h; dura todo eso: lanzarlo separado
lab/soak.sh --run-dir $B/run1 --ssh-port 22461 --duration 1800   # humo de 30 min, 7 muestras
lab/resilience.sh --run-dir $B/run1 --ssh-port 22461      # 3 reinicios + 1 corte
ssh -F none -i $B/run1/id_ed25519 -p 22461 root@127.0.0.1 poweroff
```

El corte de energía es QMP `system_reset` en `DIR/qmp.sock`: la máquina reinicia al instante y
pierde lo que el invitado aún no había entregado a su disco; el proceso QEMU sigue vivo, así que
lo que ya llegó al disco virtual se conserva (`cache=unsafe` solo ignora los vaciados hacia el
disco del anfitrión). Simula un corte del invitado, no del anfitrión.

## Respaldo desde la GUI → restauración en una segunda VM nueva → batería

`lab/backup-restore.sh SRC_RUN_DIR DST_RUN_DIR` cubre el caso de respaldo y restauración (usuarios SASL y
correo después de la restauración, un punto delicado de email_admin). El puerto SSH de cada
invitado sale de su QEMU en marcha (`hostfwd` en `/proc/PID/cmdline` de `qemu.pid`), o de
`--src-port`/`--dst-port`. Con la regla de dos invitados, `--phase backup` solo necesita el origen
encendido y `--phase restore` solo el destino; `all` (por defecto) hace las dos seguidas.

| Paso | Qué hace | Aprueba si |
|---|---|---|
| `objects` | Si `--battery` tiene `05` y el origen no tiene el grupo de timbre 7910: la etapa `04` de la batería (objetos GUITEST por la GUI) en el origen, para que el respaldo los lleve | etapa 04 en 0 |
| `source` | Dominio y cuenta `t197br@t197br.invalid` creados por la GUI (las peticiones de la etapa 11 `mail`), 2 mensajes con `sendmail`, leídos por IMAPS; `facts.txt`; respaldo completo por la GUI (`backup_restore`, todos los componentes, `em_mailbox` incluido) | página "Backup Complete!" y un archivo nuevo en `/var/www/backup` |
| `copy` | El tar fuera del invitado (`SRC/backup-restore/`, 0700) y los secretos de la batería (`t45/secrets`) | sha256 igual al del invitado |
| `fresh` | El destino tiene 0 filas en `asterisk.users`; sin SIPp, la etapa `setup 00` de la batería primero | 0 filas (`--allow-used-target` lo omite) |
| `restore` | `tests/migration/gui_restore_target.sh`: subida y restauración por la GUI | `upload restore A1 A3 A4 A5 R8 R16` en PASS (`restore` = `restore_status` `ok`); A4/A5 = filas por tabla de `menu.db`/`acl.db` iguales a las del respaldo; solo se informan A2 (240 filas de la línea base de Issabel) y R7 (contraseña de admin del respaldo: backupengine conserva las credenciales de admin actuales del destino, `be_admin_credentials_read/write`) |
| `target` | `backup-restore-guest.sh target` contra `facts.txt` | filas de `users`, `devices`, `ringgroups` y `tlaniapbx_settings` iguales al origen; los usuarios SASL del origen presentes; inicio de sesión IMAPS con la contraseña de la cuenta del origen; el INBOX con los mensajes y asuntos del origen; el admin entra en la GUI con la contraseña propia del destino |
| `battery` | Etapas `02 03 05 06 11 10` (`--battery`) con `lab/qemu-iso-stages.sh` en una vista `DST/backup-restore-*/view` (llave, root y admin del destino, contraseña de MariaDB leída del `/etc/tlania.conf` del destino) | todas en 0; una etapa 11 cuyos únicos FAIL son `recordings:`/`music:` (HTTP 302 de las subidas) se informa como `KNOWN FX-107` (texto que imprime el script) y no cuenta |

```bash
B=~/.cache/<prefijo>; lab/iso-answers.sh $B/src; lab/iso-answers.sh $B/dst
OVMF_SB_DIR=~/.cache/isom5/ovmf-sb lab/qemu-iso-install.sh --run-dir $B/src --iso <iso> \
  --ssh-port 22481 --https-port 22491 --stages "checks battery" --battery "setup 00 01"
lab/backup-restore.sh $B/src $B/dst --phase backup
ssh -F none -i $B/src/id_ed25519 -p 22481 root@127.0.0.1 poweroff
OVMF_SB_DIR=~/.cache/isom5/ovmf-sb lab/qemu-iso-install.sh --run-dir $B/dst --iso <iso> \
  --ssh-port 22482 --https-port 22492 --stages "checks battery" --battery "setup 00"
lab/backup-restore.sh $B/src $B/dst --phase restore
```

Un `restore` fallido no detiene los pasos `target` y `battery`: también se informa lo que sí volvió.

Cambios de solo prueba: la cuenta de correo `t197br@t197br.invalid` en el origen (y, restaurada,
en el destino) y los secretos de la batería del origen en `/root/tlania-install/t45/secrets` del
destino. Las copias del tar y de las contraseñas en los invitados se borran al terminar.

## Fuera de estos scripts

- La ejecución de 24 h en sí y su evidencia no forman parte de estos scripts.
