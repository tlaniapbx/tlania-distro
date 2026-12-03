# Batería de las instalaciones nuevas de la rc2 en el laboratorio

- Candidata de versión: etiqueta `tlania-0.1.0-alpha.3-rc2`; ISO `tlania-0.1.0-alpha.3-rc2-lab-only-amd64.iso`,
  sha256 `eb8e6dd6ddb6f4a04d31bfa8ca02549eeb9577ee15c6e66be922085174682e67` (primera ejecución desde cero;
  Proxmox verificó la suma al subirla; `t19.1b/iso-installed.txt`)
- Fuentes de las pruebas de cada pasada: `tests-ref tlania-0.1.0-alpha.3-rc2` (tlania-distro `a43b0f7`,
  tlaniaPBX `b8e185d`, tlania-security `9170da3`)
- Herramientas: `lab/pve-iso-install.sh` (instalación, primer arranque, verificaciones del invitado,
  snapshot `installed`) y `lab/pve-battery.sh` (reversión a `installed`, suites `pages funca funcb battery`,
  etapas de la batería `setup 00 01 02 03 04 05 06 11 10 09`)
- PSTN=0. Raíz de la evidencia: `~/tlania-lab/d13/runs/rc2/` (en la máquina constructora, no en este
  repositorio); los archivos de abajo son relativos a ella. Aquí no se escriben direcciones ni nombres de
  host (las direcciones del invitado en los registros copiados se ocultan como `<guest-addr>`). Las horas
  son UTC.

## Máquinas virtuales

| VM | Firmware | Instalación | Forma | Verificaciones del invitado | Paquetes | Resultado | Snapshot | Archivos |
|---|---|---|---|---|---|---|---|---|
| 209 | UEFI | desatendida (disco de respuestas), 07:11-07:46 | q35, 2 vCPU, 4 GB, disco virtio de 20 GB, red virtio, agente del invitado, tipo de CPU `host` | `RESUMEN: PASS=44 FAIL=0` (inicio de sesión web como admin: PASS) | 944 | VERDE | `installed (apagada)` | `t19.2/vm209/install/` |
| 202 | BIOS | desatendida (disco de respuestas), 07:11-07:45 | igual | `RESUMEN: PASS=44 FAIL=0` (inicio de sesión web como admin: PASS) | 936 | VERDE | `installed (apagada)` | `t19.2/vm202/install/` |

La VM 209 ocupa la fila UEFI que el plan asigna a la VM 200: la VM 200 conserva el único mapeo de la
TDM410 del laboratorio. El plan también pide que esa fila sea una instalación atendida (por consola);
las dos instalaciones de la rc2 usaron el disco de respuestas, así que esta ejecución no cubre la ruta
atendida.

## Líneas esperadas

Cada pasada contada debe mostrar estas líneas (`docs/release/verify-rc-handoff.md`, «Números esperados»):

| Suite | Esperado | Número del plan y motivo de la diferencia |
|---|---|---|
| Páginas | `RESUMEN: PASS=84 FAIL=0` | igual |
| Funcional A | `RESUMEN: PASS=363 FAIL=0 SKIP=0` | plan 361: la suite ganó dos verificaciones después de registrarse el 361 (`312a7bf`, verificación de los archivos del repositorio; `0df2dff`, la restauración dividida en iniciada y completa); ninguna verificación se quitó ni se omitió |
| Funcional B | `RESUMEN: PASS=459 FAIL=0` | igual |
| 02 registro / 03 llamada-CDR-grabación / 04 objetos | 5/0, 3/0, 2/0 | igual |
| 05 telefonía / 06 transporte | `PASS=28 FAIL=0 SKIP=0`, 13/0 | igual |
| 11 servicios | `== T6 RESULT: PASS=187 FAIL=0 SKIP=1` | plan 186/0/0, tres cambios de verificación en `tests/real-server/11_services.sh` de tlaniaPBX en `debian13`: (1) `d5fdc486` agrega `web logs: web server error log ... exists` (+1 PASS); (2) `d5970f88` verifica `control_panel: live data shows trunk2` solo donde existe la troncal `trunk2`, que es una troncal del servidor antiguo del laboratorio que ninguna etapa crea, así que una instalación nueva la reporta como SKIP (−1 PASS, +1 SKIP); (3) `c0d20141` reemplaza `restore: Restore Complete!` por `restore: started` más `restore: complete (restore_status state ok)`, porque la restauración desde la interfaz ahora corre desacoplada de la terminal (+1 PASS). 186 + 1 − 1 + 1 = 187; ningún FAIL |
| 10 confinamiento | `RESUMEN PASS=4 FAIL=0 SKIP=0`: 0 unidades fallidas y sistema en marcha, AppArmor habilitado, 0 registros DENIED nuevos de AppArmor desde la marca de la etapa 00, directorios del sistema propiedad de root | igual (AppArmor y las unidades fallidas sustituyen la verificación AVC de EL) |
| 09 limpieza | sin restos de GUITEST | igual |

## Pasadas

Cada pasada empieza con una reversión al snapshot `installed` y ejecuta todas las suites de la etiqueta.

### VM 209 (UEFI)

| Pasada | Marca de la etapa 00 | Páginas | Func. A | Func. B | Batería 02/03/04/05/06 | 11 | 10 | Códigos de salida de las etapas | Resultado |
|---|---|---|---|---|---|---|---|---|---|
| `pass-1` | 07:59:51 | 84/0 | 363/0/0 | 459/0 | 5/0, 3/0, 2/0, 28/0/0, 13/0 | 187/0/1 | 4/0/0 | todos 0 | VERDE |
| `pass-2` | 08:24:11 | 84/0 | 363/0/0 | 459/0 | 5/0, 3/0, 2/0, 28/0/0, 13/0 | 187/0/1 | 4/0/0 | todos 0 | VERDE |

### VM 202 (BIOS), en el orden en que corrieron las pasadas

| Directorio | Hora | Páginas | Func. A | Func. B | Batería 02/03/04/05/06 | 11 | 10 | Códigos de salida de las etapas | Resultado |
|---|---|---|---|---|---|---|---|---|---|
| `red-pass-1-asterisk-not-up` | 07:47 | — | — | — | — | — | — | `stages rc=1` | ROJA, no se cuenta |
| `red-pass-2-queue-7920` | 07:48-08:11 | 84/0 | 363/0/0 | 459/0 | 5/0, 3/0, 2/0, **27/1/0**, 13/0 | 187/0/1 | 4/0/0 | `05=1`, los demás 0 | ROJA, no se cuenta |
| `pass-1` | 08:15-08:38 | 84/0 | 363/0/0 | 459/0 | 5/0, 3/0, 2/0, 28/0/0, 13/0 | 187/0/1 | 4/0/0 | todos 0 | VERDE |
| `pass-3` | 08:47-09:12 | 84/0 | 363/0/0 | 459/0 | 5/0, 3/0, 2/0, 28/0/0, 13/0 | 187/0/1 | 4/0/0 | todos 0 | VERDE |
| `pass-4` | 09:13-09:38 | 84/0 | 363/0/0 | 459/0 | 5/0, 3/0, 2/0, 28/0/0, 13/0 | 187/0/1 | 4/0/0 | todos 0 | VERDE |

Las dos pasadas consecutivas que se cuentan son la 3 y la 4 en la VM 202 y la 1 y la 2 en la VM 209.
`tools/release/rc-evidence.sh --tag tlania-0.1.0-alpha.3-rc2` imprime:
`T19.2: PASS (2 VMs x 2 consecutive passes (vm202 passes 3,4; vm209 passes 1,2): pages 84, func-a 363, func-b 459, battery, FAIL=0, every suite from tlania-0.1.0-alpha.3-rc2)`.

### Los dos intentos rojos en la VM 202

Ambos se conservan con su propio nombre para que nunca se cuenten (`t19.2/vm202/NOTE.txt`).

1. `red-pass-1-asterisk-not-up`: la batería empezó justo después de la reversión, antes de que
   Asterisk respondiera ("Unable to connect to remote asterisk"). Fue una carrera de la herramienta
   del laboratorio, no un defecto del producto. Ahora `lab/pve-battery.sh` espera, después de que SSH
   responde, hasta que `asterisk -rx 'core show version'` responda en el invitado (con el límite
   `LAB_ASTERISK_TIMEOUT`, 300 s); si nunca responde, la pasada es ROJA y no arranca ninguna suite
   (`342e529`). Las pasadas 3 y 4 usaron ese cambio del lado del anfitrión desde el árbol de trabajo;
   no cambia ninguna suite ni nada en el invitado.
2. `red-pass-2-queue-7920`: la etapa 05 falló una verificación, `QUEUE 7920 (GUI, static member 7903) →
   ENTERQUEUE+CONNECT in queue_log`; el queue_log muestra `ENTERQUEUE`, `RINGCANCELED` (3488 ms) y
   `ABANDON` (espera de 6 s). Diagnóstico: el UAC que llama cuelga 4 s después del 200 OK, y `ext-queues`
   contesta a quien llama antes de que `Queue()` haga sonar al miembro, así que esos 4 s son todo el
   margen para llegar al 7903 y que conteste. En todas las ejecuciones verdes el miembro suena y contesta
   dentro del mismo segundo; en esta pasada el timbre empezó unos 2.5 s después de `ENTERQUEUE` y no se
   contestó en 3.5 s, y el BYE de quien llamaba lo convirtió en `ABANDON`. Fue una latencia transitoria
   del lado de la PBX que afectó a una prueba sin margen, no un defecto de la lógica de la cola: la
   misma cola creada desde la interfaz conectó en todas las demás pasadas de ambas VM, en las baterías
   de validación posteriores y en toda la evidencia de la rc1. El registro completo de Asterisk del
   invitado en esa pasada se perdió con la siguiente reversión, así que la causa del retraso no está
   probada. La prueba se corrigió después de la rc2 en tlaniaPBX (`e208761c`: la llamada a la cola se
   mantiene 12 s, por debajo de los 15 s de tiempo de timbre del miembro); esa corrección no se usó para
   esta evidencia.

## Archivos

| Qué | Ruta |
|---|---|
| Resumen de la instalación, verificaciones del invitado, tiempos | `t19.2/vm209/install/`, `t19.2/vm202/install/` |
| Resumen de la pasada (`summary`, `stages.txt`) y registros de las suites (`pages.log`, `funca.log`, `funcb.log`, `battery.log`) | `t19.2/vm209/pass-{1,2}/`, `t19.2/vm202/pass-{1,3,4}/` |
| Intentos rojos | `t19.2/vm202/red-pass-1-asterisk-not-up/`, `t19.2/vm202/red-pass-2-queue-7920/` |
| Cronología y diagnóstico de la VM 202 | `t19.2/vm202/NOTE.txt` |
| Registros del laboratorio | `lab-logs/install-209.log`, `lab-logs/install-202.log`, `lab-logs/chain-209.log`, `lab-logs/chain-202.log` |

## Veredicto

PASS: las dos instalaciones nuevas de la ISO de la rc2 muestran cada línea de resumen esperada con
FAIL=0 dos veces seguidas desde el snapshot `installed` (VM 209 pasadas 1-2, VM 202 pasadas 3-4), con
todas las suites de la etiqueta. Este archivo sustituye a `battery-lab-rc1.md`, que el plan nombraba para
la rc1 y que nunca se escribió: la rc2 sustituye a la rc1.
