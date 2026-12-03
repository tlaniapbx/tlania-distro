# Batería sobre la VM de referencia sin modificar

- VM: <retired reference VM> (AlmaLinux 10, instalación de la modernización de Issabel, sin tocar desde la verificación anterior)
- Ejecución: 2026-11-20 23:53 CST (inicio de final.sh) a 2026-11-21 00:06 CST (fin de la etapa 11)
- PSTN=0 (ninguna llamada saliente a la PSTN); no se aplicó ninguna corrección al repositorio ni a la VM; no se repitió ninguna prueba (no hubo fallas)

## Comandos

1. En la VM como root: `cd /root/issabel-install && nohup ./final.sh > final-run-t07.log 2>&1 &`
   (escribe `final-start` y `final-audit-mark`, ejecuta `pages_test.sh pages` y `runfunc.sh`)
2. Desde la máquina de desarrollo: `cd issabelPBX/tests/real-server && VM=<retired reference VM> PSTN=0 ./vm.sh setup 00 01 02 03 04 05 06 09 10 11`
   (SIPp ya estaba construido, `setup` solo subió los scripts de las etapas; código de salida 0)
3. Conteo de AVC desde `final-audit-mark`: `tail -n +$((mark+1)) /var/log/audit/audit.log | grep -c 'type=AVC'`
4. `asterisk -rx 'pjsip show endpoint 7904'`, `systemctl --failed`

## Resultados

| Suite | Línea de resumen | Esperado (verificación anterior) | Veredicto |
|---|---|---|---|
| Páginas (`pages_test.sh`) | `RESUMEN: PASS=84 FAIL=0` | 83/83 | distinto: +1 página, 0 fallas |
| Funcional A (`func_a.sh`, rc=0) | `RESUMEN: PASS=354 FAIL=0 SKIP=2` | 360/0 | distinto: 6 PASS menos, 2 SKIP, 0 fallas |
| Funcional B (`func_b.sh`, rc=0) | `RESUMEN: PASS=459 FAIL=0` | 457/0 | distinto: +2 PASS, 0 fallas |
| 02 registro | `RESUMEN PASS=5 FAIL=0` | 5 | igual |
| 03 llamada/CDR/grabación | `RESUMEN PASS=3 FAIL=0` | 3 | igual |
| 04 objetos | `RESUMEN PASS=2 FAIL=0` | (no figura) | no aplica |
| 05 telefonía | `RESUMEN PASS=28 FAIL=0 SKIP=0` | 26 | distinto: +2 PASS, 0 fallas |
| 06 transporte | `RESUMEN PASS=13 FAIL=0` | 13/13 | igual |
| 09 limpieza | restos vacíos (solo aparece el 7904, que se conserva); trunk2, DID 400, test-echo y la ruta 9_outside se conservan | - | correcto |
| 10 SELinux | `SELinux Enforcing; new AVC denials: 0`; directorios del sistema propiedad de root: sí | 0 | igual |
| 11 servicios | `== T6 RESULT: PASS=148 FAIL=0 SKIP=2` | 171/0 (webmail omitido) | distinto: 23 PASS menos, 2 SKIP, 0 fallas; webmail ahora corre y pasa |

Ninguna falla en ninguna suite.

### Líneas SKIP (textuales)

- func A: `SKIP: conference: live participant (test dialplan 600@test missing)`
- func A: `SKIP: backup_restore: restore (custom sounds hold foreign files)`
- func B (líneas informativas, que el RESUMEN no cuenta como SKIP): `SKIP: firewall active before the run, activate/deactivate cycle not exercised`, `SKIP: no eth0 interface, port knocking interface test not exercised`
- etapa 11: `SKIP: agenda reminder: GUITEST 7901 missing (./vm.sh setup 00 01 first)`
- etapa 11: `SKIP: endpoint: GUITEST 7901 missing`

Los dos SKIP de la etapa 11 vienen del orden de etapas pedido (la limpieza `09` borra las extensiones GUITEST 7901-7907 antes de que corra la `11`); los bloques de agenda y endpointconfig2 necesitan la 7901. Lo más probable es que eso explique la diferencia de 171 a 148 (la verificación anterior probablemente corrió la 11 antes que la 09); no se comprobó con una segunda ejecución, porque nada falló.

## SELinux

- `final-audit-mark` = 28011; líneas AVC posteriores a las 00:06: **0**. No hay comm/tcontext distintos que listar.
- `getenforce`: Enforcing.

## Teléfono 7904

`pjsip show endpoint 7904` sigue mostrando ` Endpoint:  7904/7904  Unavailable  0 of inf`, InAuth `auth7904/7904`, AOR `7904`, transport-udp. Está configurado; Unavailable es el estado esperado entre registros.

## Unidades y firewall

- `systemctl --failed`: `logrotate.service loaded failed failed Rotate log files` (ya existía; no se tocó).
- Firewall: la tabla nftables `inet issabel` de Issabel está cargada (79 líneas, con `tcp dport 22 accept`); la etapa 11 confirmó `nft table identical to before`. `nftables.service` y `firewalld` figuran inactivos (Issabel carga su propia tabla; no se capturó su estado antes de la ejecución).
- fail2ban, asterisk, httpd, php-fpm, mariadb: activos.

## Comparación con la línea base esperada

No es idéntica. Cero fallas en todas partes y 0 denegaciones AVC nuevas, pero los conteos difieren: páginas 84 (83), func A 354 + 2 SKIP (360), func B 459 (457), etapa 05 28 (26), servicios 148 + 2 SKIP (171). Iguales: registro 5, llamada 3, transporte 13/13, SELinux 0.

## Salidas en bruto

- VM: `/root/issabel-install/final-run-t07.log`, `/root/issabel-install/pages/report.txt`, `/root/issabel-install/func/a.txt`, `/root/issabel-install/func/b.txt` (esta ejecución sobrescribió `func/` y `pages/`)
- Máquina de desarrollo: un registro temporal local de `vm.sh` (no duradero)

## Repetición de la etapa 11 en el orden correcto (2026-11-21 00:12, quien coordina)
La primera ejecución corrió la etapa `09` (limpieza, que borra GUITEST 7901-7907) antes que la `11`, por lo que 2 verificaciones de servicios se omitieron y 23 menos se ejecutaron. Al repetir `vm.sh 01 11 09` (PSTN=0): **servicios PASS=186 FAIL=0 SKIP=0** (webmail ahora corre; las líneas `FAILURE(not-authorized)` y `LOGIN-REFUSED` son las verificaciones negativas de autenticación esperadas).

## Línea base adoptada para las fases posteriores
páginas 84/0, func A 354/0 (2 SKIP: el participante en vivo de la conferencia necesita el plan de marcado del laboratorio 600@test; la restauración de sonidos personalizados se omite porque el directorio contiene archivos que no son de prueba), func B 459/0, registro 5/0, llamada/CDR 3/0, objetos 2/0, telefonía 28/0, transporte 13/13, servicios 186/0, SELinux 0 AVC nuevos. Las diferencias con la verificación anterior (2026-11-19) son el crecimiento de las suites (páginas +1, B +2, telefonía +2, servicios +15 con webmail) y los dos SKIP de A; ninguna falla en ninguna parte. Orden de etapas para toda batería posterior: `setup 00 01 02 03 04 05 06 11 10 09`.
