# Resultados del instalador, 2026-11-23

Procedimientos: [README.md](README.md). Producto: Tlania 0.1.0 alpha 2 sobre Debian 13.

La evidencia vive en el host de construcción, bajo `~/.cache/`, no en este repositorio. Cada número
de abajo nombra su directorio de ejecución y el archivo y la línea de donde proviene:

| Nombre corto | Directorio en el host de construcción | Qué contiene |
|---|---|---|
| ronda 4 | `~/.cache/isom5/` | construcción de la ISO (`iso-out/build.log`, `iso-out/SHA256SUMS`, `iso-out/packages.tsv`, `heads.txt`) y las ejecuciones `runs/<firmware>-<cpu>-<n>/` (`summary.txt`, `timings.txt`, `checks.txt`, `dpkg-query.txt`) |
| ronda 5 | `~/.cache/isom6/` | misma estructura, reconstruida desde tlania-distro `4331e58` |
| ronda 6 | `~/.cache/isom7/` | misma estructura, reconstruida desde tlania-distro `d22b41a`; agrega `iso-out/netinst-packages.tsv` y, por ejecución, `versions.txt`, `inventory.txt`, `secureboot.txt`, `cpu-ldso.txt` (y `runs/uefi-host-2/fx89.txt`) |
| ronda 7 | `~/.cache/isom8/` | solo la construcción de la ISO, en modo de publicación con `--snapshot` (`iso-out/build.log`, `iso-out/SHA256SUMS`, `iso-out/packages.tsv`, `heads.txt`); sin `runs/` |
| ronda 7b | `~/.cache/isom9/` | misma estructura que la ronda 6 sobre virtio-scsi; agrega `slotA.log`, `slotB.log` y, en `runs/uefi-host-1`, `asterisk-V.txt`, `php-v.txt`, `mariadb-version.txt`, `uname-r.txt` |
| netinstall | `~/.cache/fx10/` | `logs/qemu-2.log` (salida del arnés), `out-run2/` (`summary.txt`, `timings.txt`, `dpkg-1.txt`, `dpkg-2.txt`) |
| netinstall alpha.2 | `~/.cache/netinst/` | `logs/run1.log`, `logs/run2.log` (salida del arnés), `out-run1-stock-checks/` y `run/out/` (los mismos archivos más `base-sources.txt`, `guest-checks.txt`), `run/qemu/base.qcow2` |

Arneses: las ejecuciones de la ISO usan `lab/qemu-iso-install.sh --run-dir R --iso I --firmware bios|uefi|uefi-sb
--cpu host|Nehalem|qemu64 --stages "..."` (ronda 5 mediante `isom6/matrix.sh` y `isom6/launch.sh`,
ronda 6 mediante `isom7/matrix.sh`, ronda 7b mediante `isom9/matrix.sh` con `--cdrom-bus scsi`);
el netinstall usa `netinstall/tests/test-netinstall.sh` en QEMU.

## Construcciones de la ISO

Comando (`isom6/iso.sh`; las rondas 4 y 6 igual, con las rutas `isom5` e `isom7`): `iso/build-iso.sh --repo pool-in
--out iso-out --keys <signing dir> --netinst debian-13.8.0-amd64-netinst.iso --work iso-work
--install tlania`. No se pasó `--snapshot`: la clausura de Debian se resolvió contra el
`deb.debian.org` vivo en el momento de la construcción (build.log: "closure: apt sources (Debian
deb.debian.org, live + Tlania)").

| Concepto | Ronda 4 (`isom5`) | Ronda 5 (`isom6`) | Ronda 6 (`isom7`) | Fuente |
|---|---|---|---|---|
| tlania-distro | `3f2b67c` | `4331e58` | `d22b41a` (`heads.txt` records `main dirty=5`) | `heads.txt` |
| Otras entradas | 22 repositorios de Tlania, todos `debian13 dirty=0` (tlania-asterisk 24.0.0-11, tlania-framework 5.0.0.44, tlaniaPBX 2.12.0.33, tlania-release 0.1.0~alpha2, tlania-email_admin 5.0.0.28) | los mismos commits salvo tlania-email_admin 5.0.0.29 (`8dded80`) | las mismas 22 versiones, todas `debian13 dirty=0`, todos los identificadores de commit nuevos (p. ej. tlaniaPBX 2.12.0.33 `b733eb52`, tlania-email_admin 5.0.0.29 `a278a7d`) | `heads.txt`; `diff isom6/heads.txt isom7/heads.txt` |
| Imagen base | `debian-13.8.0-amd64-netinst.iso`, sha512 `825d85a0…230558eaadb`, firmada por `DF9B9C49EAA9298432589D76DA87E80D6294BE9B` | igual | igual | `iso-out/build.log` "netinst verified" |
| Snapshot de Debian | ninguno (espejo vivo, clausura resuelta a las 12:12:04 UTC) | ninguno (espejo vivo, clausura resuelta a las 13:44:07 UTC) | ninguno (espejo vivo, clausura resuelta a las 15:49:53 UTC) | `iso-out/build.log` "closure: resolve" stamp |
| Paquetes de Tlania incluidos | 32 | 32 | 32 | `iso-out/build.log` "Tlania packages: 32" |
| Clausura | 967 archivos | 967 archivos | 967 archivos | `iso-out/build.log` "closure: 967 files" |
| Filas de `packages.tsv` | 969 (debian 907, debian-security 30, tlania 32) | 969 (debian 907, debian-security 30, tlania 32) | 969 (debian 907, debian-security 30, tlania 32) | `iso-out/build.log` "packages.tsv: 969 rows"; `grep -v '^#' iso-out/packages.tsv \| cut -f3 \| sort \| uniq -c` |
| Tamaño del pool | 636M | 636M | 636M | `iso-out/build.log` "pool: 969 packages (636M)" |
| Verificación de estructura | 44 aprobadas, 0 fallidas | 44 aprobadas, 0 fallidas | 48 aprobadas, 0 fallidas | `iso-out/build.log` (`iso/tests/iso_layout_test.sh`) |
| Tiempo de construcción | 538 s (de las 12:11:46 a la etapa de salidas a las 12:20:44) | 593 s (de las 13:43:43 a las 13:53:36) | 506 s (de las 15:49:30 a la etapa de salidas a las 15:57:56) | marcas de etapa de `iso-out/build.log` |
| Salida | `tlania-0.1.0-alpha.2-amd64.iso` | `tlania-0.1.0-alpha.2-amd64.iso` | `tlania-0.1.0-alpha.2-amd64.iso` | `iso-out/build.log` "build-iso: ISO" |
| Tamaño | 1457127424 bytes (1.36 GiB) | 1457127424 bytes (1.36 GiB) | 1457127424 bytes (1.36 GiB) | `iso-out/build.log` "build-iso: ISO … bytes" |
| sha256 | `772d4035abfb97ae35c4c381c36dd1a580f5b4ee84e79fb4d411b2ea3388a47b` | `6d91ecc8884295392da28da86aefe8e8bc75de8cd900d46be9207e394027008c` | `b5548886d60c1a96bce52b81648a109778f8fa5dcd14ed48a79ba9579eac6a46` | `iso-out/SHA256SUMS` |
| Subllave de firma del pool | `F612214267D887A14FCB03FA8FB57350DD0CF4F7` (SHA-512) | igual | igual |
| Inventario del netinst | — | — | 495 paquetes | `iso-out/build.log` "netinst-packages.tsv: 495 packages" |
| Verificación de actualización del sistema base | — | — | "7 netinst package(s) upgraded to the pool version by safe-upgrade"; la simulación dejó fuera `grub-efi-amd64 grub-efi grub-efi-ia32` (paquetes del netinst en conflicto) | `iso-out/build.log` "pool: the install's safe-upgrade" stage | `iso-out/build.log` "pool: signing Release files" |

Las dos primeras ISO difieren en tlania-distro (`3f2b67c` → `4331e58`) y en tlania-email-admin
(5.0.0.28 → 5.0.0.29); mismo tamaño, distinto sha256 (`heads.txt`, `iso-out/SHA256SUMS`).
La ronda 6 se construye desde tlania-distro `d22b41a`, que contiene la corrección de la
actualización del sistema base `9d017ff` (`git merge-base --is-ancestor 9d017ff d22b41a`), con las
mismas versiones de paquetes que la ronda 5 y el mismo tamaño; su verificación de estructura tiene
48 comprobaciones en lugar de 44 (`isom7/iso-out/build.log`).

## Matriz

Columnas: install = `install-start` → `install-end` (sin red, `-nic none`); first boot =
`install-end` → `firstboot-end`; stages = `reboot-ssh-up` → `stages-end`. Todos los segundos
provienen de `runs/<run>/timings.txt` (también impresos como "seconds since previous step" en
`summary.txt`). Los conteos son las líneas `RESUMEN`/`RESULT` de `runs/<run>/summary.txt`.
Packages es la línea `packages N` de `summary.txt` (`dpkg-query -W` en el invitado; el marcador
tardío `TLANIA-LATE-DONE packages=N` coincide en todas las ejecuciones). `—` significa que la etapa
no se solicitó (las filas de CPU ejecutan solo `checks`).

### Ronda 4 (`isom5`, sha256 de la ISO `772d4035…`)

| Directorio de ejecución | Instalación s | Primer arranque s | Etapas s | Paquetes | checks | pages | func-a | func-b | batería (T6) | Resultado |
|---|---|---|---|---|---|---|---|---|---|---|
| `isom5/runs/bios-host-1` | 430 | 114 | 963 | 932 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom5/runs/bios-host-2` | 430 | 114 | 1050 | 932 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom5/runs/bios-nehalem-1` | 450 | 130 | — | 932 | 44/0 | — | — | — | — | GREEN |
| `isom5/runs/uefi-host-1` | 431 | 114 | 1054 | 940 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom5/runs/uefi-host-2` | 430 | 114 | 959 | 940 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom5/runs/uefi-qemu64-1` | 450 | 114 | — | 940 | 44/0 | — | — | — | — | GREEN |
| `isom5/runs/uefisb-host-1` | 430 | 114 | 965 | 940 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom5/runs/uefi-qemu64-0-ovmfdir` | — | — | — | — | — | — | — | — | — | no iniciada (F3) |

Notación: checks y pages PASS/FAIL; func-a PASS/FAIL/SKIP; func-b PASS/FAIL; batería
`T6 RESULT` PASS/FAIL/SKIP (más `RESUMEN PASS=4 FAIL=0 SKIP=0` y cada etapa con salida 0 en la misma
línea del resumen). Ronda 4: 7 GREEN de 7 ejecuciones que llegaron a `summary.txt`
(`grep -l 'result GREEN' isom5/runs/*/summary.txt | wc -l` = 7).

### Ronda 5 (`isom6`, sha256 de la ISO `6d91ecc8…`)

| Directorio de ejecución | Instalación s | Primer arranque s | Etapas s | Paquetes | checks | pages | func-a | func-b | batería (T6) | Resultado |
|---|---|---|---|---|---|---|---|---|---|---|
| `isom6/runs/bios-host-1` | 410 | 114 | 1046 | 932 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom6/runs/bios-host-2` | 430 | 115 | 1052 | 932 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom6/runs/bios-nehalem-1` | 440 | 115 | — | 932 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/bios-nehalem-2` | 440 | 115 | — | 932 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/bios-qemu64-1` | 450 | 120 | — | 932 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/bios-qemu64-2` | 460 | 130 | — | 932 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/uefi-host-1` | 440 | 114 | 970 | 940 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom6/runs/uefi-nehalem-1` | 470 | 130 | — | 940 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/uefi-nehalem-2` | 460 | 130 | — | 940 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/uefi-qemu64-1` | 461 | 130 | — | 940 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/uefi-qemu64-2` | 469 | 131 | — | 940 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/uefisb-host-1` | 442 | 114 | 1052 | 940 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom6/runs/uefisb-host-2` | 440 | 114 | 957 | 940 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom6/runs/uefisb-nehalem-1` | 470 | 130 | — | 940 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/uefisb-nehalem-2` | 461 | 130 | — | 940 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/uefisb-qemu64-1` | 470 | 130 | — | 940 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/uefisb-qemu64-2` | — | — | — | — | — | — | — | — | — | falló (F1) |
| `isom6/runs/uefisb-qemu64-3` | 480 | 130 | — | 940 | 44/0 | — | — | — | — | GREEN |

Ronda 5: 17 GREEN, 1 fallida (`grep -l 'result GREEN' isom6/runs/*/summary.txt | wc -l` = 17).
Dos ejecuciones GREEN consecutivas en 7 de las 9 filas; `uefi/host` tiene una ejecución de la
ronda 5 (`isom6/runs/uefi-host-1`; la ronda 4 tiene dos, `isom5/runs/uefi-host-1` y `-2`), y
`uefi-sb/qemu64` tiene dos ejecuciones GREEN (`-1`, `-3`) con la falla F1 (`-2`) entre ellas.

### Ronda 6 (`isom7`, sha256 de la ISO `b5548886…`)

| Directorio de ejecución | Instalación s | Primer arranque s | Etapas s | Paquetes | checks | inventory | pages | func-a | func-b | batería (T6) | Resultado |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `isom7/runs/bios-host-1` | 460 | 114 | 968 | 933 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom7/runs/bios-host-2` | 470 | 114 | 1057 | 933 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom7/runs/bios-nehalem-1` | 490 | 114 | — | 933 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/bios-nehalem-2` | 500 | 131 | — | 933 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/bios-qemu64-1` | 490 | 121 | — | 933 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/bios-qemu64-2` | 490 | 130 | — | 933 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/uefi-host-1` | 470 | 114 | 974 | 941 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom7/runs/uefi-host-2` | 480 | 115 | 972 | 941 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom7/runs/uefi-nehalem-1` | 490 | 115 | — | 941 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/uefi-nehalem-2` | 500 | 131 | — | 941 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/uefi-qemu64-1` | 510 | 130 | — | 941 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/uefi-qemu64-2` | 500 | 130 | — | 941 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/uefisb-host-1` | 470 | 114 | 1055 | 941 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom7/runs/uefisb-host-2` | 781 (F5) | 114 | 968 | 941 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom7/runs/uefisb-nehalem-1` | 510 | 115 | — | 941 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/uefisb-nehalem-2` | 500 | 131 | — | 941 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/uefisb-qemu64-1` | 510 | 130 | — | 941 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/uefisb-qemu64-2` | 510 | 130 | — | 941 | 45/0 | 2/0 | — | — | — | — | GREEN |

Ronda 6: 18 GREEN de 18 (`grep -l 'result GREEN' isom7/runs/*/summary.txt | wc -l` = 18), cada
una de las 9 filas dos veces seguidas, sin relanzamientos. Novedades de la ronda 6: la columna
inventory es la línea `inventory (packages.tsv + netinst-packages.tsv): RESUMEN` de `summary.txt`
(`runs/<run>/inventory.txt`: cada nombre=versión instalado está en una de las dos listas; cada
paquete instalado que los pools incluyen está en la versión del pool); y checks cuenta uno más que
la ronda 5 (44 en `host`, 45 en las filas de CPU) por la nueva verificación del invitado
`PASS: nothing installed is older than the medium's pools` (`diff` de
`isom6/runs/bios-host-1/checks.txt` e `isom7/runs/bios-host-1/checks.txt`; presente en los 18
`isom7/runs/*/checks.txt`). `uefisb-host-2` necesitó el reintento por firmware una vez (F5); su
tiempo de instalación incluye la espera de 300 s.

Filas comprobadas desde dentro del invitado (`runs/<run>/checks.txt`, contadas con
`grep -h 'CPU row\|firmware row uefi-sb' isom6/runs/*/checks.txt | sort | uniq -c`):
- `PASS: CPU row v2: x86-64-v2 supported, v3 not`: 6 ejecuciones (todas las `*-nehalem-*` de la ronda 5);
- `PASS: CPU row v1: no level above the baseline`: 6 ejecuciones (todas las `*-qemu64-*` GREEN de la ronda 5);
- `PASS: firmware row uefi-sb: SecureBoot enabled`: 6 ejecuciones (todas las `uefisb-*` GREEN de la ronda 5);
  la línea de resumen `firmware (guest): SecureBoot enabled` coincide en las mismas ejecuciones y en
  `isom5/runs/uefisb-host-1`. La verificación de la fila de CPU es la razón por la que las
  ejecuciones `nehalem` y `qemu64` cuentan 44 checks y las `host` 43.
- La ronda 6 tiene los mismos tres conteos, 6 ejecuciones cada uno (`grep -h 'CPU row\|firmware row uefi-sb'
  isom7/runs/*/checks.txt | sort | uniq -c`); los 6 resúmenes `uefisb-*` dicen `firmware (guest):
  SecureBoot enabled` y `runs/uefisb-*/secureboot.txt` muestra que el último byte del efivar
  `SecureBoot` es 1; los 6 resúmenes `uefi-*` simples dicen `This system doesn't support Secure Boot`.

Rangos de tiempo en las rondas 4 y 5 (tablas anteriores): instalación 410-480 s, primer arranque
114-131 s, etapas completas (pages, func-a, func-b, battery) 957-1054 s. Las filas de CPU (Nehalem,
qemu64) instalan de 10 a 50 s más lento que `host` con el mismo firmware y ronda (tablas
anteriores). Ronda 6 (`isom7/runs/*/timings.txt`): instalación 460-510 s (481 s para
`uefisb-host-2` contados desde su reintento a las 18:10:23 UTC hasta el fin de la instalación a las
18:18:24 UTC), primer arranque 114-131 s, etapas completas 968-1057 s; cada instalación tarda de 20
a 60 s más que las de la misma fila en la ronda 5, y ahora incluye el safe-upgrade desde los pools
(F2).

La fuente apt en línea de Tlania se deshabilita en el invitado mientras no esté publicada, y
`/etc/tlania-docker.env`, `/root/tlania-install` y un contexto `[test]` en
`extensions_custom.conf` existen solo mientras se ejecutan las baterías (líneas `test-only guest
change` de cada `summary.txt` de etapas completas). Fuentes de las baterías: tlaniaPBX
`debian13 895dc70b`; batería de la interfaz gráfica desde tlania-distro `3f2b67c` (ronda 4) y
`4331e58` (ronda 5) (líneas "battery source" de `summary.txt`). Ronda 6: tlaniaPBX
`debian13 b733eb52`, batería de la interfaz gráfica desde tlania-distro `d22b41a` (líneas "battery
source" de `isom7/runs/*/summary.txt`).

### Ronda 7 / 7b (`isom8` / `isom9`, modo de publicación, snapshot de Debian fijado)

Ambas ISO se construyeron en modo de publicación contra el snapshot de Debian fijado (`isom8/iso.sh`, `isom9/iso.sh`):

```
iso/build-iso.sh --repo pool-in --out iso-out --keys <signing dir> \
  --netinst debian-13.8.0-amd64-netinst.iso --work iso-work --install tlania \
  --snapshot 20261123T160000Z
```

| Concepto | Ronda 7 (`isom8`) | Ronda 7b (`isom9`) | Fuente |
|---|---|---|---|
| tlania-distro | `9b9faea` (`main dirty=0`) | `78d1715` (`main dirty=3`) | `heads.txt` |
| Entradas modificadas | tlania-email_admin 5.0.0.30 (`3e94229`), tlania-framework 5.0.0.44, tlaniaPBX 2.12.0.33 | tlania-email_admin 5.0.0.30, tlania-framework 5.0.0.46 (`050df9b`), tlaniaPBX 2.12.0.34 (`3cab2a8`) | `heads.txt` (23 lines each) |
| Archivo de Debian | snapshot.debian.org `20261123T160000Z` | igual | `iso-out/build.log` "Debian archive" |
| Paquetes de Tlania incluidos | 32 | 32 | `iso-out/build.log` "Tlania packages: 32" |
| Clausura | 969 archivos | 969 archivos | `iso-out/build.log` "closure: 969 files" |
| `packages.tsv` rows | 971 (debian 908, debian-security 31, tlania 32) | 971 (debian 908, debian-security 31, tlania 32) | `iso-out/build.log` "packages.tsv: 971 rows" |
| Tamaño del pool | 634M | 634M | `iso-out/build.log` "pool: 971 packages (634M)" |
| Inventario del netinst | 495 paquetes | 495 paquetes | `iso-out/build.log` "netinst-packages.tsv" |
| Verificación de actualización del sistema base | 7 paquetes del netinst actualizados por safe-upgrade | igual | `iso-out/build.log` "base upgrade" |
| Verificación de estructura | 48 aprobadas, 0 fallidas | 48 aprobadas, 0 fallidas | `iso-out/build.log` |
| Tiempo de construcción | 507 s (de las 19:59:34 a la última marca a las 20:08:01) | 538 s (de las 22:08:10 a la última marca a las 22:17:08) | marcas de etapa de `iso-out/build.log` |
| Tamaño | 1454243840 bytes | 1454243840 bytes | `iso-out/build.log` "build-iso: ISO … bytes" |
| sha256 | `d77e13b73be13ebb858f528f542a13938cd6cc17768aa800a48fd2394bcfbf5c` | `4c585e4c094a48020a4a30224b6f5c2e8229436d1f7ee504ddc17d4f2fe22a51` | `iso-out/SHA256SUMS` |

Los commits de tlania-distro anteriores (`9b9faea`, `78d1715` y el origen de la batería de la
interfaz gráfica `08dd7ef`) son anteriores a la reescritura del historial y no están en el historial
actual de tlania-distro. La ronda 7 (`isom8`) no tiene directorio `runs/`: su matriz nunca se
ejecutó, y la ronda 7b la reemplazó después de la reconstrucción con tlaniaPBX 2.12.0.34.

Matriz de la ronda 7b: `isom9/matrix.sh`, dos ranuras (`isom9/slotA.log`, `isom9/slotB.log`), cada ejecución:

```
lab/qemu-iso-install.sh --run-dir runs/<run> --iso iso-out/tlania-0.1.0-alpha.2-amd64.iso \
  --firmware bios|uefi|uefi-sb --cpu host|Nehalem|qemu64 --ssh-port <p> --https-port <p> \
  --cdrom-bus scsi --stages "checks pages funca funcb battery"   # host rows
                   --stages "checks"                              # Nehalem and qemu64 rows
```

(entorno: `OVMF_DIR=OVMF_SB_DIR=~/.cache/isom5/ovmf-sb`, clones fijados de tlania-distro, tlaniaPBX y
tlania-security; listas de etapas tomadas de las líneas `start` de los registros de las ranuras).
La primera línea de cada `summary.txt` nombra `cdrom-bus scsi` (18 de 18). Columnas como en las
rondas anteriores; el nivel de CPU es la línea `x86-64-vN (supported, searched)` más alta de
`runs/<run>/cpu-ldso.txt` (`ld.so --help` en el invitado), con la línea de verificación del invitado
para las filas de CPU.

| Directorio de ejecución | Firmware | CPU | Instalación s | Primer arranque s | Etapas s | Nivel de CPU (invitado) | Paquetes | checks | inventory | pages | func-a | func-b | batería (T6) | Resultado |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `isom9/runs/bios-host-1` | bios | host | 460 | 130 | 975 | v3 (v4 not) | 935 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom9/runs/bios-host-2` | bios | host | 470 | 116 | 966 | v3 (v4 not) | 935 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom9/runs/bios-nehalem-1` | bios | Nehalem | 481 | 130 | — | v2, v3 not | 935 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/bios-nehalem-2` | bios | Nehalem | 490 | 115 | — | v2, v3 not | 935 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/bios-qemu64-1` | bios | qemu64 | 481 | 114 | — | v1 (none above baseline) | 935 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/bios-qemu64-2` | bios | qemu64 | 490 | 131 | — | v1 (none above baseline) | 935 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/uefi-host-1` | uefi | host | 470 | 130 | 971 | v3 (v4 not) | 943 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom9/runs/uefi-host-2` | uefi | host | 471 | 114 | 1056 | v3 (v4 not) | 943 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom9/runs/uefi-nehalem-1` | uefi | Nehalem | 490 | 130 | — | v2, v3 not | 943 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/uefi-nehalem-2` | uefi | Nehalem | 500 | 130 | — | v2, v3 not | 943 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/uefi-qemu64-1` | uefi | qemu64 | 501 | 130 | — | v1 (none above baseline) | 943 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/uefi-qemu64-2` | uefi | qemu64 | 511 | 130 | — | v1 (none above baseline) | 943 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/uefisb-host-1` | uefi-sb | host | 460 | 131 | 1052 | v3 (v4 not) | 943 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom9/runs/uefisb-host-2` | uefi-sb | host | 470 | 130 | 1067 | v3 (v4 not) | 943 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom9/runs/uefisb-nehalem-1` | uefi-sb | Nehalem | 500 | 131 | — | v2, v3 not | 943 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/uefisb-nehalem-2` | uefi-sb | Nehalem | 511 | 130 | — | v2, v3 not | 943 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/uefisb-qemu64-1` | uefi-sb | qemu64 | 512 | 130 | — | v1 (none above baseline) | 943 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/uefisb-qemu64-2` | uefi-sb | qemu64 | 500 | 130 | — | v1 (none above baseline) | 943 | 45/0 | 2/0 | — | — | — | — | GREEN |

Ronda 7b: 18 GREEN de 18 (`grep -l 'result GREEN' isom9/runs/*/summary.txt`), cada fila dos veces
seguidas, sin relanzamientos y sin reintentos por firmware: ninguna marca `install-retry` en ningún
`runs/*/timings.txt`, ningún `serial-install-f8-*.log`, y ninguna línea F8/"untouched"/"retrying" en
ningún `runs/<run>.log`. Rangos (`runs/*/timings.txt`): instalación 460-512 s, primer arranque
114-131 s, etapas completas 966-1067 s. Evidencia en el invitado:
- Filas de CPU: `grep -h 'CPU row\|firmware row uefi-sb' isom9/runs/*/checks.txt | sort | uniq -c`
  da 6 `PASS: CPU row v2: x86-64-v2 supported, v3 not`, 6 `PASS: CPU row v1: no level above
  the baseline`, 6 `PASS: firmware row uefi-sb: SecureBoot enabled`; las filas `host` se ejecutan
  sobre un modelo de CPU `Intel(R) Xeon(R) CPU E5-2680 v4` (`cpu-ldso.txt`).
- Firmware: los 6 resúmenes `uefisb-*` dicen `firmware (guest): SecureBoot enabled`; los 6 `uefi-*`
  simples dicen `This system doesn't support Secure Boot`; las filas BIOS muestran el mensaje de
  `mokutil` de F4 con `bios-boot`.
- Actualización del sistema base e inventario: los 18 `versions.txt` tienen
  `uname -r: 6.12.118+deb13-amd64`, `libkrb5-3 1.21.3-5+deb13u2 ii` y "every installed package is at
  the pool version"; los 18 `checks.txt` tienen `PASS: nothing installed is older than the medium's
  pools`; inventory 2/0 en los 18.
- Paquetes: 935 (BIOS) y 943 (UEFI), dos más que la ronda 6; las listas de nombres difieren
  exactamente en `libzip5 php8.4-zip`, presentes solo en la ronda 7b (`comm -3` de los nombres
  ordenados de `isom7/runs/bios-host-1/dpkg-query.txt` e `isom9/runs/bios-host-1/dpkg-query.txt`,
  igual para `uefi-host-1`).
- Carga de adjuntos en webmail (F6): `isom9/runs/uefi-host-2/fx89.txt` "upload http 200", los bytes
  llegaron a `/var/lib/tlania-webmail/temp`, y `/var/log/tlania-webmail/errors.log 1 -> 1 (no new
  lines)` (los registros de php-fpm, Apache y tlaniapbx tampoco tienen líneas nuevas).
- Versiones (`isom9/runs/uefi-host-1/asterisk-V.txt`, `php-v.txt`, `mariadb-version.txt`,
  `uname-r.txt`): Asterisk 24.0.0, PHP 8.4.28, MariaDB 11.8.9, kernel 6.12.118+deb13-amd64.
- Fuentes de las baterías: tlaniaPBX `debian13 3cab2a82`, batería de la interfaz gráfica desde
  tlania-distro `08dd7ef` (6 `summary.txt` de etapas completas).

Estudio de F8: la falla de firmware detrás de F1 y F5 (OVMF/shim `Device Error` al leer
`\EFI\BOOT\grubx64.efi` del DVD) ocurrió en 19 de 100 arranques UEFI con la ISO en un DVD AHCI
emulado y en 0 de 100 sobre virtio-scsi (p≈7e-7). Con las 18 ejecuciones de la ronda 7b sobre
virtio-scsi (0 F8 en BIOS, UEFI y UEFI-SB) son 0 de 118, y `--cdrom-bus scsi` pasó a ser el valor
predeterminado del arnés (véase F8 en `docs/installer/README.md`). Los archivos por arranque del
estudio no están en `~/.cache/`; sus conteos provienen de las notas del estudio, no de un directorio
de ejecución de este repositorio.

## Netinstall (QEMU), 0.1.0~alpha2, snapshot de Debian 20261123T160000Z

QEMU sustituye a las filas del laboratorio Proxmox (decisión del usuario: «QEMU sustituye al lab»).
Archivos bajo `~/.cache/netinst/` (`logs/run1.log`, `logs/run2.log`, `out-run1-stock-checks/`,
`run/out/`, `run/qemu/base.qcow2` + `base.method`).

- Base: el `debian-13.8.0-amd64-netinst.iso` sin modificar (firma por la llave fijada de los CD de
  Debian DF9B9C49EAA9298432589D76DA87E80D6294BE9B, luego el sha512 firmado), su kernel e initrd de
  `install.amd`, preseed por `url=` servido por el host; todos los paquetes de Debian desde
  snapshot.debian.org en la fijación del release candidate (espejo, `trixie-updates` y
  `trixie-security` como `local0` de apt-setup). `run/out/base-sources.txt`: 5 líneas
  `deb`/`deb-src`, todas en la fijación. Guardado como `run/qemu/base.qcow2`, `base.method` =
  `netinst-kernel-initrd-url-preseed;snapshot=20261123T160000Z`.
- Repositorio: `~/.cache/isom9/pool-in` (los 38 `.deb` de la construcción de la ISO alpha.2,
  `heads.txt` allí), copiado a `~/.cache/netinst/debs`. No hay un árbol aptly local de publicación,
  de modo que `test-netinstall.sh` construyó su árbol de prueba firmado a partir de este conjunto:
  32 paquetes (sin dbgsym), llavero reconstruido con la llave desechable, servido por el host por
  HTTP (`10.0.2.2:18420`).

| Paso | Ejecución A (verificaciones de invitado originales) | Ejecución B (base reutilizada) | Fuente |
|---|---|---|---|
| instalación base (UEFI, KVM) | 322 s | reutilizada | `timings.txt` "qemu base-install 322s" |
| `tlania-netinstall.sh` ejecución 1 | salida 0, 390 s, "tlania 0.1.0~alpha2, 916 packages installed" | salida 0, 531 s, 916 | `timings.txt` "qemu run-1" |
| ejecución 2 (idempotencia) | salida 0, 2 s, "already installed", `dpkg-query -W` idéntico (916), `/etc/apt` idéntico | igual | `summary.txt` |
| reinicio + primer arranque desde el archivo de respuestas | correcto, 28 s; respuestas consumidas, marcadores eliminados, `inet tlania` cargada | correcto, 34 s | `summary.txt` |
| interfaz gráfica (`seam.sh gui`) | 3 verificaciones aprobadas | 3 verificaciones aprobadas | `gui.txt` |
| verificaciones del invitado | `RESUMEN: PASS=43 FAIL=1` | `RESUMEN: PASS=44 FAIL=0` | `guest-checks.txt` |
| arnés | `tests: pass=16 fail=1` | `tests: pass=15 fail=0` | `logs/run*.log` |

El único FAIL de la ejecución A es `pool_check` de `iso/lib/guest-checks.sh`: "no deb
file:/var/lib/tlania/pool/ source (the medium's pools)". Un invitado de netinstall no tiene medio,
de modo que la regla de actualización contra los pools no puede aprobarse tal como está escrita. La
ejecución B usó `GUEST_CHECKS=~/.cache/netinst/guest-checks.netinstall.sh`, una copia en la que esa
misma verificación recurre a las fuentes APT habilitadas del invitado cuando existe
`tlania-netinstall.sources` o `tlania.sources`. Resultado: "nothing installed is older than the
enabled APT sources (netinstall, no medium) (apt: nothing to upgrade from them)". El cambio está en
`~/.cache/netinst/guest-checks-netinstall.patch`. No se ha aplicado a `iso/lib/guest-checks.sh`:
mientras no se aplique, la fila de netinstall en QEMU queda en FAIL=1.

Hallazgo adicional: el generador `91security` de `apt-setup` 0.198 de d-i siempre escribe
`http://HOST/debian-security` y no tiene ajuste de ruta. Un host de seguridad de snapshot responde
404, y eso muestra un cuadro de diálogo crítico "Cannot access repository" que detiene la
instalación desatendida (`logs/attempt1-base-console.log`). `netinstall/tests/lib/qemu-preseed.sh`
quita el servicio de seguridad de `services-select` y agrega el archivo de seguridad del snapshot
como `local0` (`netinstall/tests/qemu_preseed_test.sh`).

## Netinstall (QEMU), ejecución anterior (0.1.0~alpha1, espejo vivo)

`fx10/out-run2/summary.txt` y `fx10/logs/qemu-2.log` (`test-netinstall.sh`, UEFI, `== [738s]
tests: pass=16 fail=0`):

| Paso | Segundos | Resultado | Fuente |
|---|---|---|---|
| instalación base de Debian 13 desde `debian-13.8.0-amd64-netinst.iso` (preseed por HTTP) | 314 | instalada | `out-run2/timings.txt` "qemu base-install 314s" |
| `tlania-netinstall.sh` ejecución 1 | 300 | salida 0, "tlania 0.1.0~alpha1, 910 packages installed" | `out-run2/timings.txt` "qemu run-1 300s 910 packages" |
| ejecución 2 (idempotencia) | 3 | salida 0, `dpkg-query -W` idéntico (910 paquetes), `/etc/apt` idéntico | `out-run2/timings.txt` "qemu run-2 3s"; `wc -l out-run2/dpkg-1.txt out-run2/dpkg-2.txt` = 910 cada uno |
| reinicio + primer arranque desde el archivo de respuestas | 22 | correcto, marcadores eliminados, tabla `nft` cargada | `out-run2/timings.txt` "qemu reboot+firstboot 22s" |
| interfaz gráfica | — | inicio de sesión de admin 200, 84 páginas de menú 200, `/admin/config.php` 200 (3 verificaciones) | líneas "gui PASS" de `out-run2/summary.txt` |
| verificaciones del invitado | — | `RESUMEN: PASS=43 FAIL=0` | `out-run2/summary.txt` |

El repositorio de prueba del netinstall era un árbol de prueba firmado con 31 paquetes de Tlania en
0.1.0~alpha1 (`out-run2/summary.txt` "signed test tree: 31 packages"), más antiguo que los 32
paquetes de la ISO en 0.1.0~alpha2.

## Paquetes de la ISO frente al netinstall

Los 932 de la ISO corresponden a un invitado BIOS; un invitado UEFI de la misma ISO tiene 940; el
invitado de netinstall arrancó en UEFI y tiene 910 (líneas `packages` anteriores; "firmware row
uefi" de `out-run2/summary.txt`). BIOS frente a UEFI en la ISO: BIOS agrega `grub-pc grub-pc-bin`
(2); UEFI agrega `efibootmgr grub-efi-amd64 grub-efi-amd64-bin grub-efi-amd64-signed
grub-efi-amd64-unsigned mokutil shim-helpers-amd64-signed shim-signed shim-signed-common
shim-unsigned` (10): 932 − 2 + 10 = 940.

La ronda 6 tiene 933 (BIOS) y 941 (UEFI), uno más que la ronda 5 en ambos
(líneas `packages` de `isom7/runs/*/summary.txt`). Las listas de nombres difieren exactamente en un
paquete, `linux-image-6.12.118+deb13-amd64`, presente solo en la ronda 6 (`comm -3` de los nombres
ordenados de `isom6/runs/bios-host-1/dpkg-query.txt` e `isom7/runs/bios-host-1/dpkg-query.txt`,
igual para `uefi-host-1`). El safe-upgrade lleva el metapaquete `linux-image-amd64` de 6.12.117-1 a
6.12.118-1, lo que instala el nuevo paquete de imagen del kernel junto al
`linux-image-6.12.117+deb13-amd64` del netinst; la imagen anterior permanece instalada
(`isom7/runs/bios-host-1/versions.txt`: ambos `ii`). Los cuatro paquetes krb5 cambian de versión,
no de nombre, de modo que no alteran el conteo. La comparación con el netinstall que sigue es la de
la ronda 5.

Comparación equivalente (UEFI), con

```
n(){ cut -f1 "$1" | sed 's/:amd64$//' | LC_ALL=C sort; }
LC_ALL=C comm -23 <(n isom6/runs/uefi-nehalem-1/dpkg-query.txt) <(n fx10/out-run2/dpkg-1.txt)  # ISO only: 39
LC_ALL=C comm -13 <(n isom6/runs/uefi-nehalem-1/dpkg-query.txt) <(n fx10/out-run2/dpkg-1.txt)  # netinstall only: 9
```

940 − 39 = 910 − 9 = 901 paquetes en común. (`uefi-nehalem-1` y `uefisb-host-1` tienen la misma
lista de nombres: el `diff` de ambos está vacío.) El invitado BIOS frente al netinstall da 41
exclusivos de la ISO y 19 exclusivos del netinstall (los 39 + `grub-pc grub-pc-bin`; los 9 + los 10
paquetes UEFI anteriores), 891 en común.

Exclusivos de la ISO, 39 paquetes, por motivo:

| Motivo | Paquetes | Cantidad |
|---|---|---|
| El preseed de la ISO selecciona `tasksel/first standard, ssh-server`; el preseed base del netinstall selecciona solo `ssh-server` (`git show 4331e58:iso/preseed/preseed.cfg`, línea 65; `fx10/run/qemu/preseed-www/preseed.cfg`, línea 37). La tarea standard y lo que arrastra | `apt-listchanges bind9-dnsutils bind9-host bind9-libs bsdextrautils bzip2 debian-faq doc-debian groff-base inetutils-telnet iputils-tracepath libfile-fcntllock-perl libfstrm0 libgnutls-dane0t64 libjemalloc2 libmaxminddb0 libnss-systemd libpam-wtmpdb libpipeline1 libprotobuf-c1 libuchardet0 liburcu8t64 libuv1t64 man-db python3-debconf python3-debian python3-debianbts python3-reportbug reportbug traceroute util-linux-extra wtmpdb` | 32 |
| La ISO particiona con LVM (`partman-auto/method string lvm`, línea 32 del preseed); la base del netinstall usa `regular` (línea 28 del preseed base) | `dmeventd libdevmapper-event1.02.1 liblvm2cmd2.03 lvm2` | 4 |
| Los paquetes de Tlania más recientes de la ISO agregan Recommends: `tlania-asterisk` 24.0.0-11 recomienda `tlania-asterisk-sounds-core-es`, que recomienda `tlania-asterisk-sounds-extra-es`; `tlania-email-admin` 5.0.0.29 recomienda `roundcube-plugins`. El `tlania-asterisk` 24.0.0-5 y el `tlania-email-admin` 5.0.0.18 del árbol del netinstall no los recomiendan (`dpkg-deb -f <deb> Recommends` sobre `isom6/pool-in` y sobre el árbol de prueba) | `roundcube-plugins tlania-asterisk-sounds-core-es tlania-asterisk-sounds-extra-es` | 3 |

Exclusivos del netinstall, 9 paquetes, por motivo:

| Motivo | Paquetes | Cantidad |
|---|---|---|
| La base del netinstall se instaló en inglés (`debian-installer/locale string en_US.UTF-8`, línea 5 del preseed base); la ISO instala es_MX (línea 20 del preseed). La tarea de idioma de tasksel y sus diccionarios | `iamerican ibritish ienglish-common ispell task-english` | 5 |
| La instalación base en línea ejecutó la detección de hardware estándar de d-i, que agregó microcódigo de CPU. La ISO omite ese paso por el error #1110957 de Debian e instala solo el agente del hipervisor en una máquina virtual (`iso/late/in-target.sh`, el caso de `systemd-detect-virt`: `qemu-guest-agent` bajo KVM, `intel-microcode` solo en hardware físico); `intel-microcode` está en el pool de la ISO (`packages.tsv`) pero no se selecciona en QEMU | `intel-microcode iucode-tool` | 2 |
| La base del netinstall ejecutó `pkgsel/upgrade select full-upgrade` en línea (línea 39 del preseed base) y obtuvo el kernel 6.12.118; la ISO de la ronda 5 se instala con `pkgsel/upgrade select none` (línea 67 del preseed) y conserva el 6.12.117 del netinst (véase F2) | `linux-image-6.12.118+deb13-amd64` | 1 |
| Instalado solo en la base en inglés; no se investigó más | `util-linux-locales` | 1 |

Ambos invitados tienen `qemu-guest-agent 1:10.0.13+ds-0+deb13u1` (`grep qemu-guest-agent` en ambos inventarios).

## Laboratorio Proxmox: ensayos, no evidencia del release candidate

Estas filas se ejecutaron en el laboratorio Proxmox, sobre hardware real y no emulación, y se
mantienen separadas de las rondas QEMU anteriores: ningún número de aquí se copió de una ejecución
QEMU y ningún número de QEMU se copió aquí. Ninguna es evidencia del release candidate; ensayan las
filas de laboratorio que se vuelven a llenar con la ISO del release candidate (véase «Filas del
release candidate» más adelante).

CPU del host: Intel Xeon E5-2643 (v1), sin AVX2, por lo que el host es una máquina **x86-64-v2**
(verificación de solo lectura mediante la API). Una máquina virtual con el tipo de CPU `host` es la
fila de hardware v2 real; `Nehalem` y `qemu64` son modelos de CPU que el KVM de Proxmox presenta en
ese mismo host.

Arnés: `lab/pve-iso-install.sh` (instalación desatendida desde la ISO cargada más un ISO de
respuestas, primer arranque sin red, verificaciones del invitado, `--stages` opcional, snapshot
`installed` cuando todo pasa), y después `pve-battery.sh` para las baterías desde el snapshot
`installed`. Directorios de ejecución en el host de construcción:

| Nombre corto | Directorio en el host de construcción | Qué contiene |
|---|---|---|
| laboratorio alpha.2 (VM 202) | `~/.cache/lab19/` | `install-202.log`, `pages-202.log`, `before.jsonl`/`after.jsonl` (inventario) y `run-202/` (`summary.txt`, `timings.txt`, `checks.txt`, `checks-v2.txt`, `stages.txt`, `pages/report.txt`, `dpkg-query.txt`) |
| laboratorio alpha.2 (VM 206, 207) | `~/.cache/lab19b/` | `resume-*.log`, `resume2-*.log`, `post-*.log`, `after.jsonl` y `run-206/`, `run-207/` (los mismos archivos que `run-202/` sin `checks-v2.txt`) |
| laboratorio previo al rc (VM 204, 203) | `~/.cache/lab19c/` | `vm204.log`, `vm203.log`, `inventory-after.json`, `run-204/` (los mismos archivos, más `pass-1/` y `pass-2/` de `pve-battery.sh`), `run-203/` (`offline.txt`, `checks-offline.txt`, `offline-apt-*.txt`) |

ISO:

| ISO | sha256 | Fuente |
|---|---|---|
| `tlania-0.1.0-alpha.2-amd64.iso` (= ronda 7b) | `4c585e4c094a48020a4a30224b6f5c2e8229436d1f7ee504ddc17d4f2fe22a51` | `~/.cache/isom9/iso-out/SHA256SUMS`; `~/.cache/lab19/upload.log` "iso upload rc=0" |
| `tlania-0.1.0-alpha.3-lab-only-amd64.iso` (previa al rc, solo laboratorio, nunca publicada) | `721c5f502da91b8a8237b3a888326bd161b2d1f35913a437c7acf0bf139d2a87` | `~/.cache/prerc/iso-out/lab-only-SHA256SUMS`; mismo snapshot de Debian `20261123T160000Z`, 32 paquetes de Tlania, verificación de estructura "50 passed, 0 failed" (`~/.cache/prerc/iso-out/lab-only-build.log`); `~/.cache/lab19c/upload-iso.log` "UPLOAD-OK" |

Columnas: install = `install-start` → `install-end`; first boot = `install-end` →
`firstboot-end` (ambos de `run-*/timings.txt`, sin red); checks = la línea `RESUMEN` de
`run-*/checks.txt` (como en `summary.txt`); fila de CPU = las líneas `ld.so levels` y `CPU row` del
mismo archivo; pages = `pages/report.txt`; func-a/func-b de `pve-battery.sh` (`pass-N/summary`);
snapshot = la línea `snapshot` del registro de la ejecución.

| VMID | Firmware | Tipo de CPU | ISO | Instalación s | Primer arranque s | Paquetes | checks | Fila de CPU en el invitado | pages | func-a | func-b | Snapshot | Resultado |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 202 | BIOS | `host` (v2 real) | alpha.2 | 1051 | 202 | 936 | 44/0; 45/0 en `checks-v2.txt` | `ld.so levels: x86-64-v2`; `PASS: CPU row v2: x86-64-v2 supported, v3 not` (`checks-v2.txt`) | 84/0 | — | — | `installed` (`lab19b/after.jsonl`) | GREEN (ensayo) |
| 206 | UEFI | `Nehalem` | alpha.2 | 1175 (a) | 1100 (a) | 944 | 45/0 | `ld.so levels: x86-64-v2`; `PASS: CPU row v2: x86-64-v2 supported, v3 not` | 84/0 (b) | — | — | `installed` (`lab19b/post-206.log`) | GREEN (ensayo) |
| 207 | BIOS | `qemu64` | alpha.2 | 1175 (a) | 1084 (a) | 936 | 45/0 | `ld.so levels:` (vacío); `PASS: CPU row v1: no level above the baseline` | 84/0 (b) | — | — | `installed` (`lab19b/post-207.log`) | GREEN (ensayo) |
| 204 | UEFI | `host` (v2 real) | previa al rc, solo laboratorio | 1071 | 216 | 944 | 44/0 | `ld.so levels: x86-64-v2` (sin verificación `CPU row` en esta ejecución) | 84/0; pass-1 84/0, pass-2 84/0 | pass-1 363/0/0, pass-2 363/0/0 | pass-1 459/0, pass-2 459/0 | `installed` (`lab19c/vm204.log`) | instalación GREEN; batería bloqueada (c) |
| 203 | UEFI | `host` (v2 real) | previa al rc, solo laboratorio | 1071 | 216 | 946 | 44/0; sin red 43/1 (d) | `ld.so levels: x86-64-v2` | — | — | — | omitido (resultado sin red en rojo) | RED (d), corregido en tlania-prosody-auth 1.0.12 |

Fuentes por fila: `~/.cache/lab19/run-202/`, `~/.cache/lab19b/run-206/`,
`~/.cache/lab19b/run-207/`, `~/.cache/lab19c/run-204/` (y `pass-1/`, `pass-2/`),
`~/.cache/lab19c/run-203/`.

- VM 202: el registro de la instalación termina con `BGRUN-EXIT rc=1` después de "first boot
  complete (offline)" (`lab19/install-202.log`): el paso de resumen del script de laboratorio falló
  bajo `set -e`, y se corrigió después de esta ejecución; `summary.txt` dice `result GREEN`.
  `checks.txt` (44/0) es anterior a la verificación `CPU row`; `checks-v2.txt` es el mismo invitado
  revisado de nuevo con ella (45/0). Las páginas se ejecutaron por separado (`lab19/pages-202.log`,
  `RESUMEN: PASS=84 FAIL=0`).
- (a) Las VM 206 y 207 se instalaron en paralelo y un reinicio del host de construcción local
  interrumpió el arnés (`lab19b/resume-206.log`, `resume-207.log`: "install already powered off
  (step 1 done before the local reboot)"). Ambos `timings.txt` contienen el mismo segundo de
  `install-end` y una brecha de 874 s antes de `firstboot-start`, por lo que los segundos de
  instalación y primer arranque de estas dos filas no son mediciones por máquina virtual;
  `firstboot-start` → `firstboot-end` es de 226 s (206) y 210 s (207).
- (b) La primera etapa `pages` de las VM 206 y 207 devolvió `stages pages rc=2` con "tar: Esto no
  parece un archivo tar" (`lab19b/resume2-206.log`, `resume2-207.log`), una falla del arnés al
  copiar las fuentes de la batería, no un resultado del invitado; la repetición pasó 84/0 y tomó el
  snapshot (`lab19b/post-206.log`, `post-207.log`). El `summary.txt` de ambas conserva todavía el
  primer intento.
- (c) VM 204, dos pasadas de `pve-battery.sh` desde el snapshot `installed`: pages, func-a y func-b
  correctas en ambas (`lab19c/run-204/pass-1/summary`, `pass-2/summary`); la batería T6 se detuvo en
  `setup=100` con cada etapa en `127` porque `apt` rechazó la fuente `tlania-13-testing` no
  publicada ("no tiene un fichero de Publicación", una línea en cada `pass-N/battery.log`). Ya se
  corrigió; no existe resultado de etapas para estas pasadas.
- (d) VM 203, fila sin red: sin ruta predeterminada ("offline network: no default route"),
  `apt-get install zerofree` se resolvió desde el pool del disco de Debian
  (`file:/var/lib/tlania/pool/debian trixie-tlania-iso`) y `apt-get install tlania-asterisk-dev`
  desde el pool del disco de Tlania (`file:/var/lib/tlania/pool/tlania tlania-13-testing`), ambos con
  `rc=0` (`offline-apt-zerofree.txt`, `offline-apt-tlania-asterisk-dev.txt`); verificaciones sin red
  43/1, con la falla `FAIL: service prosody active` (`checks-offline.txt`): prosody entró en un
  ciclo de fallas sin `/etc/resolv.conf`, corregido en tlania-prosody-auth 1.0.12. Con la red
  activa el mismo invitado pasó 44/0 (`checks.txt`).
- No incluido en estas filas: el conteo de `invalid opcode` de `journalctl -k` y las etapas
  `02 03 05 06` que se piden por cada fila de laboratorio; no se registraron en estos directorios
  de ejecución.

### Filas del release candidate: `tlania-0.1.0-alpha.3-rc2`

Las filas del release candidate provienen de la ISO rc2 construida desde cero, cada una desde su
propio directorio de ejecución, nunca de las filas anteriores ni de una fila QEMU. ISO
`tlania-0.1.0-alpha.3-rc2-lab-only-amd64.iso`, sha256
`eb8e6dd6ddb6f4a04d31bfa8ca02549eeb9577ee15c6e66be922085174682e67` (ejecución 1 desde cero, cargada
al almacenamiento de ISO del laboratorio con la suma verificada por Proxmox,
`t19.1b/iso-installed.txt`; la ISO de cada instalación de laboratorio se nombra en
`lab-logs/install-<VMID>.log`). Fuentes de prueba de cada batería:
`tests-ref tlania-0.1.0-alpha.3-rc2` (tlania-distro `a43b0f7`, tlaniaPBX `b8e185d`,
tlania-security `9170da3`).

Raíz de la evidencia: `~/tlania-lab/d13/runs/rc2/` en el host de construcción; cada ruta de abajo es
relativa a ella. Columnas como en la tabla de ensayos anterior; `invalid opcode` = la verificación
`no 'invalid opcode' trap in the kernel log` de `checks.txt`; etapas y batería = las líneas de
resumen de `stages.txt` (líneas `RESUMEN` por etapa de `battery.log`: 02 registro, 03
llamada/CDR/grabación, 05 telefonía, 06 transporte); batería = `vm.sh` con las etapas listadas,
T6 = etapa 11.

**Filas de laboratorio (hardware real, Proxmox).** CPU del host como se indicó antes: Intel Xeon
E5-2643 (v1), sin AVX2, una máquina **x86-64-v2**. El tipo de CPU `host` pasa esa CPU tal cual;
`Nehalem` y `qemu64` son modelos de CPU que el KVM de Proxmox presenta en el mismo host.

| VMID | Firmware | Tipo de CPU | ISO | Instalación s | Primer arranque s | Paquetes | checks | Fila de CPU en el invitado | `invalid opcode` | pages | etapas `02 03 05 06` | batería | Snapshot | Resultado | Evidencia |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 206 | UEFI | `host` (v2 real) | rc2 | 1856 | 263 | 944 | 44/0 | `ld.so levels: x86-64-v2` (sin verificación `CPU row` en `host`) | PASS (0 trampas) | 84/0 | 5/0/0, 3/0/0, 28/0/0, 13/0/0 | `setup 00 01 02 03 04 05 06 11 10 09` PASS: 04 2/0/0, T6 187/0/1, 10 4/0/0, cada etapa con salida 0 | `installed` | GREEN | `t19.6/vm206-uefi-host/` |
| 207 | UEFI | `Nehalem` | rc2 | 1916 | 273 | 944 | 45/0 | `ld.so levels: x86-64-v2`; `PASS: CPU row v2: x86-64-v2 supported, v3 not` | PASS (0 trampas) | 84/0 | 5/0/0, 3/0/0, 28/0/0, 13/0/0 | `setup 00 01 02 03 04 05 06 11 10 09` PASS: 04 2/0/0, T6 187/0/1, 10 4/0/0, cada etapa con salida 0 | `installed` | GREEN | `t19.6/vm207-uefi-nehalem/` |
| 208 | BIOS | `qemu64` | rc2 | 1896 | 266 | 936 | 45/0 | `ld.so levels:` (vacío); `PASS: CPU row v1: no level above the baseline` | PASS (0 trampas) | 84/0 | 5/0/0, 3/0/0, 28/0/0, 13/0/0 | `setup 00 01 02 03 04 05 06 11 10 09` PASS: 04 2/0/0, T6 187/0/1, 10 4/0/0, cada etapa con salida 0 | `installed` | GREEN | `t19.6/vm208-bios-qemu64/` |
| 202 | BIOS | `host` (v2 real) | rc2 | 1815 | 250 | 936 | 44/0 | `ld.so levels: x86-64-v2` (sin verificación `CPU row` en `host`) | PASS (0 trampas) | — (a) | — (a) | — (a) | `installed` | GREEN | `t19.6/vm202-bios-host/` |

- (a) La VM 202 es la fila de instalación BIOS con `host` (solo instalación, primer arranque y
  verificaciones del invitado, según `summary.txt`); sus baterías se ejecutaron aparte, desde el
  mismo snapshot `installed`, y no se repiten en esta tabla.
- Todas las filas de laboratorio: `PASS: service asterisk active` en `checks.txt`, de modo que
  Asterisk se ejecuta en los tres tipos de CPU sin ninguna trampa de instrucción ilegal.

**Fila QEMU (emulada, host de construcción local).** No es el laboratorio: un invitado QEMU local
(`summary.txt` "local qemu firmware uefi cpu qemu64"), como en las rondas anteriores, desde la ISO
rc2 (inventario contra `lab-only-packages.tsv` + `lab-only-netinst-packages.tsv`, `RESUMEN: PASS=2
FAIL=0`; el directorio de ejecución no registra el nombre del archivo ISO).

| Directorio de ejecución | Firmware | CPU | Instalación s | Primer arranque s | Paquetes | checks | Fila de CPU en el invitado | `invalid opcode` | pages | etapas `02 03 05 06` | batería | Resultado | Evidencia |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `qemu-uefi-qemu64` | UEFI (sin Secure Boot) | `qemu64` | 501 | 130 | 943 | 45/0 | `ld.so levels:` (vacío); `PASS: CPU row v1: no level above the baseline` | PASS (0 trampas) | 84/0 | 5/0/0, 3/0/0, 28/0/0, 13/0/0 | `setup 00 01 02 03 04 05 06` PASS: 04 2/0/0, every stage exit 0 (etapas 11 10 09 no ejecutadas) | GREEN | `t19.6/qemu-uefi-qemu64/` |

Funciona en x86-64-v1 y x86-64-v2: v1 por las filas `qemu64` (VM de laboratorio 208 y la fila QEMU
local, `CPU row v1`), v2 por la fila `Nehalem` (VM 207, `CPU row v2`, v3 no) y el host v2 real
(VM 206 y 202, `ld.so levels: x86-64-v2`), cada una con la instalación GREEN, las verificaciones
del invitado en FAIL=0 y, en los tres tipos de CPU de laboratorio, pages y la batería completa
correctas.

Verificación: `tools/release/rc-evidence.sh --tag tlania-0.1.0-alpha.3-rc2 ~/tlania-lab/d13/runs/rc2`,
línea 9 `T19.6: PASS (4 lab row(s), 1 QEMU row(s), all GREEN, no copied row)`.

## Hallazgos

**F1: el firmware no inició el instalador (`isom6/runs/uefisb-qemu64-2`).** El primer intento dejó
el disco intacto durante 300 s ("install: disk untouched after 300 s (firmware did not start the
installer), retrying once", `isom6/runs/uefisb-qemu64-2.log`; serie: `start_image() returned Device
Error` / `BdsDxe: No bootable option or device was found.`, `serial-install-f8-retry.log`). El
reintento terminó a las 16:07:30 UTC sin el marcador ("no TLANIA-LATE-DONE marker on the serial
port", mismo registro; `timings.txt` install-start 15:49:30, install-retry 15:54:30, install-end
16:07:30). La fila se relanzó como `uefisb-qemu64-3` a las 16:07:59 UTC
(`isom6/runs/uefisb-qemu64-3/timings.txt`) y quedó GREEN. Es el mismo síntoma para el que existe el
reintento por firmware del arnés (se observó con el host cargado); no se reprodujo en las otras 17
ejecuciones de la ronda 5.

**F2: las actualizaciones de seguridad de la ISO no se instalaron; resuelto en la ronda 6.** Cada
invitado de la ronda 5 conservó `libkrb5-3 1.21.3-5+deb13u1` y el kernel `linux-image-amd64
6.12.117-1` del netinst, mientras que el pool incluye `1.21.3-5+deb13u2` y `6.12.118-1` de
debian-security (`isom6/runs/bios-host-1/dpkg-query.txt` e `isom6/runs/uefi-host-1/dpkg-query.txt`
contra `isom6/iso-out/packages.tsv`). Cinco paquetes difieren: `libgssapi-krb5-2 libk5crypto3
libkrb5-3 libkrb5support0` (+deb13u1 frente a +deb13u2) y `linux-image-amd64` (6.12.117-1 frente a
6.12.118-1) (`join` del nombre/versión del invitado con `packages.tsv`, solo discrepancia de
versión). Causa: el preseed de la ronda 5 tiene `pkgsel/upgrade select none`. Se corrigió en
tlania-distro `9d017ff` (las instalaciones ejecutan un safe-upgrade desde los pools del disco; la
construcción se detiene cuando un paquete base quedaría más antiguo); esa corrección no está en la
ISO de la ronda 4 ni de la ronda 5. **La ronda 6 (`d22b41a`, que contiene `9d017ff`) lo comprueba
en instalaciones reales:** la construcción ejecutó la verificación de actualización del sistema base
("7 netinst package(s) upgraded to the pool version by safe-upgrade", `isom7/iso-out/build.log`);
los 18 invitados ejecutan el kernel `6.12.118+deb13-amd64` (línea `uname -r` de
`isom7/runs/*/versions.txt`, 18 de 18) y tienen `libkrb5-3 1.21.3-5+deb13u2` (mismos archivos, 18 de
18; `libgssapi-krb5-2 libk5crypto3 libkrb5support0` también en +deb13u2); la línea del registro de
instalación "every installed package is at the pool version (nothing to upgrade from the pool)"
está en los 18 `versions.txt`; la verificación del invitado `PASS: nothing installed is older than
the medium's pools` está en los 18 `checks.txt`; y el inventario es `RESUMEN: PASS=2 FAIL=0` en los
18 `inventory.txt`. Las filas `uefisb-*` arrancan el kernel del pool con SecureBoot habilitado
(`summary.txt`, `secureboot.txt`).

**F3: ejecución no iniciada por falta del directorio OVMF (`isom5/runs/uefi-qemu64-0-ovmfdir`).** El
arnés la rechazó: "uefi needs Debian's OVMF (OVMF_CODE_4M.fd, OVMF_VARS_4M.fd) in OVMF_DIR or
OVMF_SB_DIR filled by iso/fetch-ovmf.sh" (`isom5/runs/uefi-qemu64-0-ovmfdir.log`, `BGRUN-EXIT
rc=1`). Error de lanzamiento, no arrancó ningún invitado; la fila se ejecutó como
`isom5/runs/uefi-qemu64-1`.

**F4: los invitados BIOS informan que falta `mokutil`.** La línea `firmware (guest)` de cada
`summary.txt` BIOS dice `bash: línea 1: mokutil: orden no encontrada bios-boot` (6 ejecuciones BIOS
de la ronda 6, 6 de la ronda 5 y 3 de la ronda 4): `mokutil` solo se instala junto con shim en UEFI
(lista de paquetes anterior). La fila igualmente pasa (`bios-boot`); el mensaje es ruido del arnés,
no un defecto del invitado.

**F5: el firmware no inició el instalador una vez (`isom7/runs/uefisb-host-2`).** Mismo síntoma que
F1: "install: disk untouched after 300 s (firmware did not start the installer), retrying once"
(`isom7/runs/uefisb-host-2.log`; `timings.txt` install-start 18:05:23, install-retry 18:10:23
"firmware never started the installer", install-end 18:18:24 UTC). A diferencia de F1, el reintento
instaló y la ejecución quedó GREEN sin relanzamiento. No se observó en las otras 17 ejecuciones de la
ronda 6.

**F6: errores de `php-zip` en webmail al subir un adjunto (`isom7/runs/uefi-host-2/fx89.txt`).**
La prueba de carga subió un adjunto por webmail correctamente ("upload http 200", los bytes llegaron
a `/var/lib/tlania-webmail/temp`), pero `/var/log/tlania-webmail/errors.log` ganó 3 líneas "PHP
Error: php-zip extension is required for the zipdownload plugin" (mismo archivo, "3 -> 6 NEW
LINES"). Se corrigió en tlania-email-admin 5.0.0.30, posterior a esta ISO (la ronda 6 incluye
5.0.0.29, `isom7/heads.txt`). Resuelto en la ronda 7b (5.0.0.30, `isom9/heads.txt`): la misma prueba
deja `errors.log` en "1 -> 1 (no new lines)" (`isom9/runs/uefi-host-2/fx89.txt`), y cada invitado
de la ronda 7b tiene `php8.4-zip` y `libzip5` (sección Ronda 7 / 7b).

## Pendiente de medir

- Filas de laboratorio (hardware x86-64-v2 real) con la ISO del release candidate: medidas en rc2
  (sección «Filas del release candidate»), excepto la instalación atendida por consola siguiente.
- La instalación atendida por consola con la ISO actual: no se ejecutó en las rondas 4 a 7b ni en el laboratorio.
- La ISO del release candidate reconstruida después de la reescritura del historial y del cambio del
  UID de la llave: la ronda 7b es anterior a ambos.