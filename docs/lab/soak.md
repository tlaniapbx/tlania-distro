# Prueba de resistencia y resiliencia en QEMU local (T19.7)

Decisión del usuario L163: QEMU local sustituye al laboratorio Proxmox en la fase 19. Todo lo que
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
| `tests/install/soak_test.sh` | CI | Todo lo anterior con sustitutos (ssh, socat, ps...), sin invitado. |

## Generador de llamadas: en el propio invitado

SIPp corre **dentro del invitado** contra `127.0.0.1:5060`, con el binario, el escenario
(`uac_call.xml`) y las credenciales digest de la batería de servidor real de tlaniaPBX
(`lib.sh` `xmlfor`). Por defecto la extensión GUITEST 7903 marca `*43` (prueba de eco) una vez
cada 10 s; cada llamada se contesta, dura 4 s y cuelga. `--caller` solo acepta extensiones GUITEST
creadas por la etapa 01 (7901 7902 7903 7905 7907, nunca 7904) y `--dial` solo un código de
función (`*NN`) o una extensión 79NN: ninguna troncal, ninguna RTPC.

Por qué no en una segunda VM o un contenedor: la NIC en modo usuario de QEMU solo reenvía
puertos TCP sueltos, no SIP con RTP, y el anfitrión admite dos invitados Tlania (el segundo hace
falta para el destino de la restauración). Diferencia con T19.7 ("generador en su propia VM/CT"):
SIPp comparte CPU y memoria con la PBX; su RSS no se cuenta (solo asterisk, mariadbd, php-fpm y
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

## Fuera de estos scripts

- Respaldo desde la GUI → restauración en una segunda VM nueva → batería (usuarios SASL y correo
  después de la restauración, la trampa de email_admin de T10.5): pendiente, sin script todavía.
- La ejecución de 24 h en sí y su evidencia en la fase 19.
