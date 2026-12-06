# Entrega al verificador de la versión candidata: Tlania 0.1.0-alpha.3-rc2

> **Documento histórico.** Esta guía sirvió para verificar la candidata 0.1.0-alpha.3-rc2, que se
> publicó como `v0.1.0-alpha.3`. Se conserva porque `docs/release/known-limits-0.1.0-alpha.3.md` y
> `docs/manual/TRACE.md` la citan como evidencia de esa versión; no describe el proceso de las versiones
> siguientes.

Este archivo es la guía de trabajo del verificador independiente de la versión candidata. Quien
coordina llena la raíz de evidencias mientras se ejecutan las filas de validación de la candidata.
Cuando todas las filas han terminado, lanza al verificador con el prompt de la sección 1 y nada más.
El verificador nunca toca el laboratorio, un invitado, un remoto ni una referencia publicada. Lee
copias locales y ejecuta los sondeos de abajo.

Los nombres son: etiquetas `tlania-0.1.0-alpha.3-rcN` y `v0.1.0-alpha.3`, ISO
`tlania-0.1.0-alpha.3-amd64.iso`. En este archivo no aparece ninguna dirección, nombre de host ni
nombre de persona. `<home>` es el directorio de datos del laboratorio (`$TLANIA_LAB`), que vive fuera
de todo repositorio.

## Etiquetas de fila del verificador

El comprobador (`tools/release/rc-evidence.sh`, sección 5) imprime una línea por cada verificación de
la validación de la candidata, con una etiqueta fija. Esas etiquetas son identificadores reales de su
salida y las usa este documento en las filas de la sección 3:

| Etiqueta | Qué verifica |
|---|---|
| `T19.1` | Las etiquetas de la candidata existen en los 22 remotos, con el commit de `lab/rc-commits.tsv` y una conclusión de integración continua en verde |
| `T19.1b` | La construcción desde cero repetida desde el snapshot `clean` da el mismo resultado |
| `T19.2a` | La batería de pruebas imprime cada línea de resumen con `FAIL=0` |
| `T19.2` | Dos máquinas virtuales instaladas con la ISO de la candidata pasan páginas, pruebas funcionales y batería dos veces seguidas |
| `T19.2d` | Las verificaciones diferidas de la interfaz web (noticias sin red, páginas de módulos, ajustes SIP, mapa de GeoIP sin red, llamadas SOAP) |
| `T19.3` | Instalación sin red, captura de la salida de red y actualización con `apt` |
| `T19.4` | DAHDI con tarjeta física (informa, no bloquea) |
| `T19.5` | Ensayo de migración sobre la ISO de la candidata |
| `T19.6` | Filas de CPU: hardware real frente a CPU emuladas |
| `T19.7` | Prueba de resistencia de 24 horas, de resiliencia y de respaldo y restauración |

## 0. La versión candidata bajo verificación: rc2

La candidata rc1 (`tlania-0.1.0-alpha.3-rc1`, tlania-distro 714e233) quedó sustituida. Sus filas
encontraron tres defectos del producto cuyas correcciones cambian paquetes, de modo que la candidata
es rc2 y cada fila afectada se ejecuta de nuevo sobre ella. La evidencia de rc1
(`<home>/d13/runs/rc1/`) es historia y nunca evidencia de rc2.

| Elemento | rc2 |
|---|---|
| Etiqueta | `tlania-0.1.0-alpha.3-rc2` (anotada) en los 22 repositorios de `lab/rc-commits.tsv` y en tlania-distro |
| Commit de tlania-distro | `a43b0f7` («release: rc commits for tlania-0.1.0-alpha.3-rc2»), que contiene `lab/rc-commits.tsv` de rc2 |
| Cambios desde rc1 | rc1 más tlania-framework 5.0.0.55, tlaniaPBX 2.12.0.48 (2.12.0.47 y su continuación 2.12.0.48), tlania-pbx 5.0.0.26 y tlania-email_admin 5.0.0.38 (5.0.0.37 y su continuación 5.0.0.38). Las otras 18 filas de `lab/rc-commits.tsv` son los commits de rc1. |
| Raíz de evidencias (ROOT) | `<home>/d13/runs/rc2/` (0700, fuera de todo repositorio) |
| Rango base | `el10-final..tlania-0.1.0-alpha.3-rc2` (sección 2) |
| Ejecutor desde cero | el constructor QEMU local (`lab/run-from-zero-qemu.sh`), no la VM 220 del laboratorio: la VM 220 tiene un disco de 60G y la etapa 1 necesita 80 GB libres. El programa del invitado es el mismo `lab/from-zero.sh`, desde el mismo clon de la etiqueta. |

Qué cambió después de rc1 y qué filas toca (la construcción desde cero, `T19.1b`, siempre se repite
porque cambió su entrada):

| Corrección | Paquete | Qué toca | Filas que se repiten |
|---|---|---|---|
| Las herramientas de base de datos del framework ya no crean bases | tlania-framework 5.0.0.55 | `tlania-dbprocess`, `tlania-menumerge`, `tlania-menuremove` (se ejecutan en cada instalación, actualización y eliminación de paquetes, y en la importación) nunca crean bases de datos | todas las filas de instalación (`T19.2`, `T19.3`, `T19.6`), la actualización (`T19.3`), la importación de la migración (`T19.5`), `T19.1b` |
| Listas nulas de dispositivos y usuarios en una instalación nueva | tlaniaPBX 2.12.0.47-2.12.0.48 | página de reinicio, `accountcodepreserve` en cada recarga, día/noche, colas, administración de usuarios, teléfonos Digium, panel, conjuntos de PIN | `T19.2d` (páginas de módulos), páginas y pruebas funcionales A y B de `T19.2` |
| Error fatal de PHP 8 en `SOAP_Voicemail` | tlania-pbx 5.0.0.26 | todas las llamadas SOAP de buzón de voz devolvían HTTP 500 | `T19.2d` (`soap`) |
| Una actualización de Roundcube después de la instalación ya no rompe dpkg | tlania-email_admin 5.0.0.37-5.0.0.38 | el `postinst` de `roundcube-core` terminaba con código 1 | actualización de `T19.3`; todas las filas de instalación (la configuración del webmail corre en la instalación) |

## 1. Prompt de lanzamiento (cópielo tal cual, después de completar los tres valores `<...>`)

El texto se entregaba tal cual al verificador; aquí está traducido al español. Las palabras PASS, FAIL, UNPROVEN, BLOCKER, MAJOR y MINOR se dejan igual porque son las etiquetas que leen las herramientas de evidencia.

```text
Usted es el verificador independiente de la versión candidata Tlania 0.1.0-alpha.3-rc2. Solo
lectura: nunca inicia, detiene, revierte ni contacta una VM del laboratorio, un invitado de QEMU,
la API de Proxmox, GitHub ni ningún remoto; nunca edita un repositorio ni cambia una copia de
trabajo (nada de git checkout, switch ni worktree). Solo puede crear archivos temporales dentro de
un directorio `mktemp -d`, que reporta al final.

Lea, en este orden y completos:
  1. El documento de seguimiento del desarrollo de tlania-distro hasta su bitácora (los requisitos
     de aceptación, las decisiones, el tablero) y luego las entradas de la bitácora desde la
     decisión de cambiar el laboratorio por QEMU local hasta la última (las decisiones sobre el
     nombre de las rc y sobre las líneas de ejecución de las rc).
  2. La lista de tareas de validación de tlania-distro (cada tarea, cada línea «Verificar» y la
     tabla «Números esperados»).
  3. tlania-distro/docs/release/verify-rc-handoff.md (este archivo): los datos de rc2 (sección 0),
     el rango base, las formas de sondeo, la estructura de la raíz de evidencias, las desviaciones
     aceptadas (sección 5a), los comandos exactos (sección 5b) y la regla de puntuación.

Rango base: el10-final..tlania-0.1.0-alpha.3-rc2 en cada repositorio de lab/rc-commits.tsv, más
tlania-distro (copias locales en <workspace>; vea la sección 2 para el repositorio que no tiene
el10-final).
Raíz de evidencias (solo lectura): <evidence-root>    p. ej. <home>/d13/runs/rc2
Huella esperada de la exportación del ensayo de migración original: <sha256>      (también en <evidence-root>/t19.5/expected-export-digest.txt)

Haga lo siguiente:
  a. Ejecute los comandos de la sección 5b, en orden, y conserve su salida. El comprobador
     (`tools/release/rc-evidence.sh`, tomado de la etiqueta rc2, siempre con
     `--tag tlania-0.1.0-alpha.3-rc2`, porque su valor por omisión sigue siendo la etiqueta rc1)
     solo resume: confirme cada fila con las formas de sondeo de la sección 3 contra los archivos
     originales. No confíe en ninguna línea PASS que no haya vuelto a obtener usted.
  b. Para cada requisito de aceptación y cada línea «Verificar» de la validación, dé un veredicto:
     PASS, FAIL (con la evidencia reproducida: comando, archivo, línea) o UNPROVEN (falta la
     evidencia; nombre el archivo).
  c. Juzgue cada desviación de la sección 5a según su regla de aceptación o rechazo. Una
     desviación aceptada se reporta como PASS nombrando la desviación; una rechazada, como FAIL o
     UNPROVEN.
  d. Clasifique cada hallazgo: BLOCKER (la rc no puede convertirse en v0.1.0-alpha.3), MAJOR o
     MINOR. Solo bloquean los hallazgos causados por el contenido de la rc o por su evidencia. Los
     que ya existían y los límites escritos en docs/release/known-limits-0.1.0-alpha.3.md quedan
     como seguimiento.
  e. Entregue cada sondeo que haya ejecutado y que no esté ya en la sección 7 como candidato a
     prueba de regresión: el comando exacto, su salida esperada y el repositorio que debería
     tenerlo.
  f. Reporte las rutas temporales que creó. No borre nada.

Entregue: la tabla de veredictos (requisito / línea «Verificar» -> PASS|FAIL|UNPROVEN, evidencia),
las desviaciones aceptadas o rechazadas, los hallazgos por clase, los sondeos nuevos, las rutas
temporales y, al final, un bloque `## Aprendizajes clave` (de 1 a 5 oraciones numeradas con hechos).
```

## 2. Rango base

- Rango: `el10-final..tlania-0.1.0-alpha.3-rc2`. Es el rango de la validación con el nombre de la candidata
  actual. El primer límite de revisión automática en `debian13` fue también `el10-final`.
- Repositorios: las 22 filas de `lab/rc-commits.tsv` (21 repositorios de código y tlania-release)
  más tlania-distro, cuya propia etiqueta se coloca después de hacer commit de `lab/rc-commits.tsv`
  (para rc2 la etiqueta está en a43b0f7).
- `tlania-sounds-es-mx` no tiene etiqueta `el10-final` (su `main` se creó al preparar la candidata).
  Su rango es todo el historial hasta la etiqueta de la candidata: `git log tlania-0.1.0-alpha.3-rc2`.
- La reescritura del historial también reescribió `el10-final`. Los SHA citados en registros
  anteriores a esa reescritura corresponden al historial anterior y no resuelven en los clones
  actuales. Las etiquetas sí.
- Sondeo de solo lectura del rango en cada clon (sin red), ejecutado desde tlania-distro:

  ```sh
  T=tlania-0.1.0-alpha.3-rc2
  for r in $(git show "$T:lab/rc-commits.tsv" | awk -F'\t' 'NR>1 && $1 !~ /^#/ {print $1}') tlania-distro; do
      b=$(git -C ../$r rev-parse -q --verify 'refs/tags/el10-final^{commit}' || echo ROOT)
      t=$(git -C ../$r rev-parse -q --verify "refs/tags/$T^{commit}")
      printf '%s\t%s\t%s\t%s\n' "$r" "${b:0:12}" "${t:0:12}" \
          "$([ "$b" = ROOT ] && git -C ../$r rev-list --count "$t" || git -C ../$r rev-list --count "$b..$t")"
  done
  ```

  Esperado: 23 filas. Cada commit de la candidata es igual a su fila de `lab/rc-commits.tsv` en la
  etiqueta rc2 (salvo tlania-distro, cuyo commit de etiqueta es a43b0f7). ROOT aparece solo para
  tlania-sounds-es-mx.
- Diferencia de rc1 a rc2, solo para los cuatro repositorios cambiados (todas las demás filas deben
  imprimir 0):

  ```sh
  for r in $(git show tlania-0.1.0-alpha.3-rc2:lab/rc-commits.tsv | awk -F'\t' 'NR>1 && $1 !~ /^#/ {print $1}'); do
      printf '%s\t%s\n' "$r" "$(git -C ../$r rev-list --count tlania-0.1.0-alpha.3-rc1..tlania-0.1.0-alpha.3-rc2)"
  done
  ```

  Esperado: distinto de cero solo para tlania-framework, tlaniaPBX, tlania-pbx y tlania-email_admin.

## 3. Formas de sondeo, una por cada verificación de la validación

Cada fila da lo que se ejecuta, dónde se ejecuta, el archivo que contiene la línea de resumen y el
resultado esperado. El comprobador (sección 5) lee los mismos archivos. «ROOT» es la raíz de
evidencias. Quien coordina asigna los VMID por fila (200-249); en rc1 las dos VM de `T19.2` fueron la
202 (BIOS) y la 209 (UEFI); la VM 200 conserva el único mapeo de la TDM410. El comprobador no exige
VMID concretos, solo dos VM para `T19.2` y que cualquier VMID que lea esté en 200-249.

| Etiqueta y criterio | Sondeo (qué, dónde) | Archivos de resumen | Esperado |
|---|---|---|---|
| **`T19.1`** «un comando (`git ls-remote --tags` sobre los 22 remotos + `gh run list --branch main --limit 1`) imprime 22 filas con la misma etiqueta, el commit de `lab/rc-commits.tsv` y una conclusión en verde» | Quien coordina ejecuta el sondeo de abajo en la máquina de desarrollo (con red) y guarda su salida. El verificador lee solo el archivo guardado y la copia de `lab/rc-commits.tsv` tomada en la etiqueta de la candidata. | `ROOT/t19.1/verify.tsv`, `ROOT/t19.1/rc-commits.tsv` | 22 filas de datos. Cada fila tiene la etiqueta `tlania-0.1.0-alpha.3-rc2`, el commit igual al de su fila de `rc-commits.tsv` y la conclusión `success`. Mientras GitHub Actions esté bloqueado (sección 5a, desviación 1) la columna de conclusión no puede ser `success` en todos. |
| **`T19.1b`** «la ejecución repetida una vez más desde `clean` da el mismo resultado (dos veces en verde): mismo `sources.tsv`, misma lista de paquetes, `compare-rc.sh` sale con 0 las dos veces» | Dos ejecuciones desde cero a partir del snapshot `clean` del constructor QEMU local: `lab/run-from-zero-qemu.sh --tag tlania-0.1.0-alpha.3-rc2 --out ROOT/t19.1b/run-N --fetch-iso [--token-stdin]`. Después, en la máquina de desarrollo: `lab/compare-rc.sh ROOT/t19.1b/run-N/build <pool de staging de la rc> docs/release/from-zero-rc2.md > ROOT/t19.1b/run-N/compare-rc.tsv; echo $? > ROOT/t19.1b/run-N/compare-rc.rc`. El `<pool de staging de la rc>` es el pool construido por la integración continua con el flujo de publicación, no disponible mientras Actions esté bloqueado (desviación 1). | `run-N/run.status`, `run-N/sources.tsv`, `run-N/compare-rc.tsv`, `run-N/compare-rc.rc` (también `timings.tsv`, `dns-names.txt`, `iso/lab-only-SHA256SUMS`, `iso/lab-only-packages.tsv`) | `run.status` = `complete` dos veces (nunca `partial`). `cmp run-1/sources.tsv run-2/sources.tsv` es igual. Las columnas 1-3 de ambos `compare-rc.tsv` son iguales. Cada `result` es `same` o `explained`. `compare-rc.rc` = 0 dos veces. Sin el pool de la integración continua, la parte de la lista de paquetes se vuelve a derivar de `iso/lab-only-packages.tsv` de ambas ejecuciones (sección 5b, paso 4). |
| **`T19.2a`** «`vm.sh setup 00 01 02 03 04 05 06 11 10 09` contra la base de docker o un invitado de QEMU imprime cada línea de resumen con FAIL=0» | Ya estaba evidenciado sobre alpha.2. Para la candidata se vuelve a leer en las pasadas de `T19.2`, que ejecutan la misma batería. | `ROOT/t19.2/<vm>/pass-N/stages.txt` (línea de la batería) y `battery.log` | `battery (setup 00 01 02 03 04 05 06 11 10 09): PASS (... == stages ...: setup=0 00=0 ... 09=0)`. Líneas por etapa en `battery.log`: 02 5/0, 03 3/0, 04 2/0, 05 `PASS=28 FAIL=0 SKIP=0`, 06 13/0, 11 `== T6 RESULT: PASS=187 FAIL=0 SKIP=1` (el valor inicialmente previsto era 186/0/0; tres cambios de tlaniaPBX lo explican: `d5fdc486` agrega la comprobación del registro de errores del servidor web, +1 PASS; `d5970f88` comprueba `control_panel: live data shows trunk2` solo donde existe la troncal `trunk2`, que ninguna etapa crea, así que pasa a SKIP, −1 PASS +1 SKIP; `c0d20141` divide la comprobación de restauración en iniciada + completa, +1 PASS; 186 + 1 − 1 + 1 = 187, sin FAIL; los motivos están en `docs/baseline/deb13/battery-lab-rc2.md`), 10 sin denegaciones y sin unidades fallidas, 09 sin GUITEST restantes. |
| **`T19.2`** «ambas VM muestran cada línea de resumen esperada con FAIL=0 dos veces seguidas desde el snapshot `installed`» | Dos VM, una atendida y UEFI, otra desatendida y BIOS, ambas instaladas con la ISO desde cero de rc2. Se instala con `lab/pve-iso-install.sh VMID --run-dir R --iso VOLID --answers VOLID --firmware F --snapshot installed`, después dos veces `lab/pve-battery.sh VMID --run-dir R --suites "pages funca funcb battery" --tests-ref tlania-0.1.0-alpha.3-rc2` (reversión a `installed`, túnel por loopback, `qemu-iso-stages.sh`; escribe `R/pass-1/`, `R/pass-2/`). Luego se copia R a `ROOT/t19.2/vmVMID/`. El `setup` de la batería instala desde el repositorio de Tlania, así que la suite de la candidata debe ser alcanzable desde el invitado (una pasada cuyo `battery.log` empieza con el error de apt `no tiene un fichero de Publicación` / `has no Release file` muestra `setup=100` y `127` en cada etapa). | `ROOT/t19.2/vm<A>/pass-{1,2}/stages.txt`, `ROOT/t19.2/vm<B>/pass-{1,2}/stages.txt`, y de cada pasada `pages.log`, `funca.log`, `funcb.log`, `battery.log` | Cada pasada tiene `pages: PASS (RESUMEN: PASS=84 FAIL=0)`, `func-a: PASS (RESUMEN: PASS=363 FAIL=0 SKIP=0)` (363 y no el 361 previsto: ver «Números esperados» abajo), `func-b: PASS (RESUMEN: PASS=459 FAIL=0)`, la línea de la batería como en `T19.2a` y una primera línea `tests-ref tlania-0.1.0-alpha.3-rc2 tlania-distro a43b0f7... tlaniaPBX b8e185da... tlania-security 9170da37...`. |
| **`T19.2d`** casilla «Verificaciones diferidas heredadas» de las primeras pruebas de la interfaz web (noticias sin red, páginas de módulos 160/160, ajustes SIP, mapa de GeoIP sin red, SOAP) | En al menos una de las dos VM de `T19.2`: `lab/pve-deferred-checks.sh VMID --run-dir R --tests-ref tlania-0.1.0-alpha.3-rc2` (reversión a `installed`, programa del invitado como root: páginas de módulos, applet de noticias y mapa de GeoIP con las conexiones salientes nuevas del invitado descartadas por la tabla temporal de nftables `inet guitest_offline`, `sipsettings` y `pjsipsettings` en solo lectura, llamadas SOAP a una operación inexistente; nunca la red telefónica pública, nunca una escritura de configuración). Escribe `R/deferred-N/summary` y `guest.log`; `R/deferred-N/summary` se copia a `ROOT/t19.2/vmVMID/deferred.txt`. | `ROOT/t19.2/<vm>/deferred.txt`, `R/deferred-N/guest.log` | Primera línea `vmid N snapshot installed checks modules news sipsettings geoip soap`; `modules: PASS (RESUMEN: PASS=166 FAIL=0)` (166 y no 160: ver «Números esperados»; `MODULES=166` en `ROOT/expected.env`), `news: PASS (network blocked ...; applet HTTP 200 status ... in s s)` (límite 10 s), `sipsettings: PASS (...settings unchanged)`, `geoip: PASS (network blocked; ...)`, `soap: PASS (RESUMEN: PASS=n FAIL=0)` (rc1 contaba 15 llamadas, 3 de ellas de buzón de voz), última línea `DEFERRED: PASS (5/5)`. |
| **`T19.3`** «existen los tres archivos de resultados y cada uno nombra su VMID y su snapshot» | Instalación sin red (`pve-iso-install.sh VMID ... --snapshot installed`, enlace caído desde la creación). Captura de la salida de red durante la batería (`lab/pve-egress.sh ... --tests-ref tlania-0.1.0-alpha.3-rc2`, con una consulta de control). `apt upgrade` en una VM instalada desde un repositorio local del laboratorio (sección 5a, desviación 3): `lab/make-upgrade-repo.sh --out DIR --pool <pool de rc2> --suffix +rc2.upg`, después `lab/pve-apt-upgrade.sh VMID --run-dir R --local-repo DIR/repo --keyring DIR/keyring.pgp --package PKG --version VERSION+rc2.upg1 --tests-ref tlania-0.1.0-alpha.3-rc2`. | `ROOT/t19.3/offline.txt` (copia del `summary.txt` de esa ejecución, no del `offline.txt` propio de la ejecución, que no nombra VMID ni snapshot), `ROOT/t19.3/egress.txt`, `ROOT/t19.3/upgrade.txt` (también `docs/baseline/deb13/egress-lab-rc2.md`) | Tres archivos, cada uno con una línea `vmid N` (200-249) y una línea `snapshot NAME`. `snapshot skipped (...)`, que `pve-iso-install.sh` escribe cuando un resultado en rojo dejó el invitado encendido, no nombra ningún snapshot. Contenido por casilla: sin red, `RESUMEN: PASS=n FAIL=0`; salida de red, solo espejos de Debian y el repositorio de Tlania, más la consulta de control; actualización, `version`, `conffile`, `trigger`, `services`, `data` (sha256 antes y después del volcado de MariaDB de las bases de Tlania, de `/var/www/db/*.db` y de `*_custom.conf`; cachés volátiles según la desviación 2), `second-upgrade` y `source-removed` en PASS, el subconjunto rápido `pages` y `battery (setup 00 01 02 03)` en PASS, última línea `UPGRADE: PASS`. |
| **`T19.4`** «la línea de resultado y las salidas de sus comandos están en `docs/debian/spikes.md` (seguimiento de la prueba de DAHDI) y el mapeo sigue asignado a exactamente una VM» | No bloquea (sección 5a, desviación 4). El seguimiento de la prueba de DAHDI está en `docs/debian/spikes/S-DAHDI.md`; no existe un índice `spikes.md` (el índice es `docs/debian/README.md`). Conteo del mapeo: `GET /cluster/mapping/pci` de solo lectura hecho por quien coordina y guardado. | `ROOT/t19.4/result.txt` (`result: ...`, `mapping-vms: N`), `docs/debian/spikes/S-DAHDI.md` | `result:` es una de las dos redacciones de las notas de la versión, y `mapping-vms: 1`. Mientras el passthrough esté bloqueado (RMRR), el resultado esperado es «sin DAHDI en 0.1.0 alpha», listado en los límites conocidos (K1). |
| **`T19.5`** «el sha256 del tarball de exportación es el producido en el ensayo de migración original» | QEMU o laboratorio: `lab/qemu-migrate.sh --run-dir ROOT/t19.5 --iso ISO --rehearsal <directorio de resultados del ensayo original> --export-digest <sha256>`, ISO = la ISO desde cero de rc2 | `ROOT/t19.5/t195-summary.txt`, `ROOT/t19.5/expected-export-digest.txt` (también `mig/summary.txt`, `mig/assert.txt`) | `PASS export-identity: sha256(SHA256SUMS)=<digest>, every file verified`, donde el digest es igual al del ensayo original (rc1: `f67c6380ab2a...`). Después `PASS R1`..`PASS R18`, `PASS pages: 84/0`, la batería `00 02 03 05 06 11 10` en PASS y una última línea `result GREEN`. |
| **`T19.6`** «la tabla distingue las filas de hardware real (laboratorio) de las filas emuladas (QEMU local) y ninguna fila se copia de otra» | Filas del laboratorio: `pve-iso-install.sh VMID --cpu` con `host`, `Nehalem` o `qemu64`, `--stages "pages battery" --tests-ref tlania-0.1.0-alpha.3-rc2`, más la fila real v2 (`--cpu host`). Filas QEMU: `qemu-iso-install.sh --cpu` con `qemu64`, `Nehalem` o `host`. | `ROOT/t19.6/<fila>/summary.txt`, `checks.txt`, `stages.txt`; la tabla de `docs/installer/results.md` | Un `summary.txt` del laboratorio empieza con `vmid N firmware F cpu C`; uno de QEMU, con `local qemu firmware F cpu C`. Todas las filas muestran `result GREEN`. `checks.txt` tiene `CPU row v1` (qemu64) o `CPU row v2` (Nehalem); una fila `--cpu host` (también la máquina real v2) no tiene línea `CPU row`, solo `INFO: ld.so levels: ...` (`pve-iso-install.sh`: qemu64 y kvm64 son v1, Nehalem* es v2, el resto es host). Su sha256 es distinto por fila. Cada fila de la tabla de `results.md` apunta a un directorio de ejecución. No hay líneas `invalid opcode` salvo la línea de comprobación `PASS: no 'invalid opcode' trap`. |
| **`T19.7`** «`soak.tsv` tiene ≥ 280 muestras y la regla de aprobación se evalúa como verdadera con un script, no a ojo» | `lab/soak.sh --run-dir ROOT/t19.7 --ssh-port N` (24 h, valores por defecto; generador en el invitado, sección 5a, desviación 5). También en el mismo directorio de ejecución: `lab/resilience.sh` y `lab/backup-restore.sh SRC ROOT/t19.7`. | `ROOT/t19.7/soak-<UTC>-<pid>/rule.txt` (escrito antes del generador), `soak.tsv`, `facts.txt` y `result.txt` (ambos se escriben solo cuando terminan las 24 h); `ROOT/t19.7/resilience-<UTC>-<pid>/summary.txt`; `ROOT/t19.7/backup-restore-<UTC>-<pid>/summary.txt` (del directorio de ejecución DST del respaldo y restauración). Se juzga el directorio más reciente de cada tipo. | Al menos 281 líneas en `soak.tsv` (encabezado + 280). `min_samples=280` o más. `result.txt` termina con `SOAK: PASS (n samples over s s)`. Al repetirlo, `bash -c '. lab/lib/soak.sh; soak_eval rule.txt soak.tsv facts.txt'` sale con 0. Evidencia de la casilla: la última línea `RESILIENCE:` es `RESILIENCE: PASS`; la última línea `BACKUP-RESTORE:` sin prefijo es `BACKUP-RESTORE: PASS (phase restore)` o `(phase all)` (las líneas copiadas de la fase de respaldo empiezan con `backup phase: `). |

Sondeo de `T19.1` (quien coordina, en la máquina de desarrollo, con red; la salida se guarda y el verificador
nunca lo ejecuta):

```sh
{ printf 'repo\ttag\tcommit\tconclusion\n'
  awk -F'\t' 'NR>1 && $1 !~ /^#/ {print $1"\t"$2}' lab/rc-commits.tsv |
  while IFS=$'\t' read -r repo tag; do
      c=$(timeout 60 git ls-remote --tags "https://github.com/tlaniapbx/$repo.git" "refs/tags/$tag^{}" | cut -f1)
      [ -n "$c" ] || c=$(timeout 60 git ls-remote --tags "https://github.com/tlaniapbx/$repo.git" "refs/tags/$tag" | cut -f1)
      k=$(timeout 60 gh run list -R "tlaniapbx/$repo" --branch main --limit 1 --json conclusion -q '.[0].conclusion')
      printf '%s\t%s\t%s\t%s\n' "$repo" "$tag" "$c" "$k"
  done; } > ROOT/t19.1/verify.tsv
cp lab/rc-commits.tsv ROOT/t19.1/rc-commits.tsv
```

`^{}` resuelve la etiqueta anotada a su commit, que es el valor que registra `lab/rc-commits.tsv`.

### Números esperados

La casilla de `T19.2` nombra páginas 84, pruebas funcionales A 361 y B 459, «o los motivos
registrados para cada diferencia»; la casilla de `T19.2d` nombra páginas de módulos 160/160. Diferencias
registradas:

| Conteo | Previsto | rc | Motivo |
|---|---|---|---|
| func-a | 361 | 363 | La suite `docker/tests/gui_functional_a.sh` ganó dos comprobaciones después de registrarse 361 (pila docker, 2026-11-22). (1) `312a7bf` (2026-11-22): `check "betachannel: repository files found" test -n "$REPOS"` (línea 536), de modo que la comprobación de repositorio sin cambios ya no puede pasar con una lista de archivos vacía; el `/etc/apt/sources.list` de Debian entró en esa lista. La segunda ronda de la ISO contó 362. (2) `0df2dff` (2026-11-23): la restauración de la interfaz web se ejecuta en segundo plano, así que la comprobación única `restore complete` pasó a `restore started (page polls restore_status)` más `restore complete (restore_status state ok)` de `restore_wait` (líneas 580-581). Todas las ejecuciones desde la tercera ronda de la ISO cuentan 363/0/0. No se quitó ni se saltó ninguna comprobación. |
| modules (`T19.2d`) | 160 | 166 | 160 se contó en la VM de referencia retirada (EL10). La comprobación diferida `modules` cuenta cada página de `menu.db` más cada página `config.php?display=` de los módulos de tlaniaPBX habilitados de un Tlania nuevo: rc1 contó 166 páginas (164 PASS + 2 FAIL, los dos FAIL por las listas nulas de dispositivos y usuarios corregidas después). En rc2, con esa corrección, la línea esperada es `PASS=166 FAIL=0`. Un conteo distinto de 166 es un FAIL hasta que su propio motivo se escriba aquí. |

Por tanto `ROOT/expected.env` contiene exactamente (el comprobador ignora las líneas de comentario):

```text
TESTS_REF=tlania-0.1.0-alpha.3-rc2
FUNCA=363
# MODULES=166: en rc1, las pruebas diferidas cuentan 164 páginas de módulo PASS + 2 FAIL = 166; 160 era el número antiguo de la VM de referencia
MODULES=166
```

PAGES y FUNCB conservan sus valores por defecto, 84 y 459. `tools/release/rc-evidence.sh` usa por
defecto FUNCA 363 y MODULES 160, así que `MODULES=166` debe estar en el archivo.
`docs/baseline/deb13/battery-lab-rc2.md` (el archivo de resultados de la batería; para rc1 se
nombraba `battery-lab-rc1.md`) repite estos motivos cuando se escribe; hasta entonces esta tabla es el
motivo escrito.

## 4. Estructura de la raíz de evidencias

Quien coordina copia (o enlaza simbólicamente) cada directorio de ejecución terminado a su lugar bajo
`ROOT`, normalmente `<home>/d13/runs/rc2/` (0700, fuera de todo repositorio). La copia se toma después
de que termina la fila, y una fila que se ejecuta de nuevo reemplaza su directorio. Los directorios de
ejecución contienen secretos (root.pw, admin.pw, mariadb.pw, la clave SSH de la ejecución, tars de
respaldo). El verificador lee resúmenes y registros y nunca debe imprimir un archivo secreto.

```text
ROOT/
  expected.env                 PAGES= FUNCA= FUNCB= MODULES= (solo con un motivo en la sección 3,
                               «Números esperados»); TESTS_REF=<etiqueta de la rc> (sección 5). rc2: sección 3
  t19.1/verify.tsv             salida del sondeo (sección 3)
  t19.1/rc-commits.tsv         lab/rc-commits.tsv en la etiqueta de la rc
  t19.1/tlania-distro-tag.txt  la etiqueta de tlania-distro y su commit (a43b0f7 para rc2)
  t19.1/ci-detail.tsv          opcional: por repositorio, la ejecución de CI detrás de la columna de conclusión
  t19.1b/run-1/  run-2/        run-from-zero-qemu.sh --out: run-timings.tsv, run-from-zero.log,
                               y los resultados del invitado desempaquetados: from-zero.log, timings.tsv,
                               run.status, sources.tsv, build-env.txt, cpu-levels.txt,
                               dns-names.txt, build/, iso/ (lab-only-SHA256SUMS,
                               lab-only-packages.tsv, lab-only-SOURCES.md; con --fetch-iso la
                               propia ISO junto a run.tar), más compare-rc.tsv y compare-rc.rc
                               cuando existe el pool de la integración continua
  t19.1b/iso-installed.txt     el sha256 de la ISO que instalaron las filas del laboratorio, leído después de la
                               subida (lab_iso_upload); debe ser una línea del
                               iso/lab-only-SHA256SUMS de una ejecución (el comprobador no lo lee)
  t19.2/vm<A>/pass-1/ pass-2/  directorios de ejecución de qemu-iso-stages.sh: stages.txt, pages.log,
  t19.2/vm<B>/pass-1/ pass-2/  funca.log, funcb.log, battery.log, pages/ funca/ funcb/ (report.txt);
                               pueden seguir más pasadas (pass-3/ ...): el comprobador lee las dos últimas
  t19.2/vm<A>/deferred.txt     pve-deferred-checks.sh R/deferred-N/summary (>= 1 VM)
  t19.2/vm<A>/install/ ...     opcional: el directorio de ejecución de pve-iso-install.sh (summary.txt,
                               checks.txt, timings.txt, dpkg-query.txt, units-enabled.txt)
  t19.3/offline.txt            summary.txt de la instalación sin red
  t19.3/egress.txt             vmid, snapshot, consulta de control, nombres consultados
  t19.3/upgrade.txt            pve-apt-upgrade.sh R/upgrade-VMID-SNAPSHOT.txt
  t19.4/result.txt             result: <redacción>; mapping-vms: N
  t19.5/                       qemu-migrate.sh --run-dir: t195-summary.txt, guest/, mig/, post/
  t19.5/expected-export-digest.txt   el digest de la exportación del ensayo de migración original
  t19.6/<fila>/                un directorio de ejecución de instalación por fila de CPU (laboratorio: vmid en la primera línea;
                               QEMU: «local qemu» en la primera línea): summary.txt, checks.txt, stages.txt
  t19.7/                       soak-<UTC>-<pid>/ (rule.txt, soak.tsv, facts.txt, result.txt,
                               soak.log), resilience-<UTC>-<pid>/summary.txt,
                               backup-restore-<UTC>-<pid>/summary.txt; cada uno copiado (o enlazado)
                               del directorio de ejecución que lo contiene: el del invitado de la prueba de
                               resistencia, el del invitado de la prueba de resiliencia, el DST del respaldo y restauración
```

Un directorio cuyo nombre termina en `-interrupted`, `-red-...-diag` o `.attemptN-...` se conserva
como registro y no es evidencia; la regla del «más reciente» del comprobador para `T19.7` ordena por
nombre, así que un directorio así no debe ordenarse después de la ejecución que se juzga.

Líneas de resumen por script:

| Script | Archivo | Línea(s) que leen los sondeos |
|---|---|---|
| `lab/qemu-iso-install.sh` | `RUN/summary.txt` | `local qemu firmware F cpu C`, `checks: RESUMEN: PASS=n FAIL=0`, `inventory (...): RESUMEN ...`, las líneas de `stages.txt`, `result GREEN` o `result RED` (con `failure class: harness/firmware` si falla el arnés o el firmware) |
| `lab/pve-iso-install.sh` | `RUN/summary.txt` (+ `RUN/stages.txt`) | `vmid N firmware F cpu C`, `RESUMEN: PASS=n FAIL=0`, `result GREEN` o `result RED` (escrito antes de las etapas), `stages S rc=N`, `snapshot NAME (powered off)` o `snapshot skipped (...)` |
| `lab/qemu-iso-stages.sh` | `RUN/stages.txt` | `tests-ref REF tlania-distro SHA tlaniaPBX SHA tlania-security SHA` o `none` (primera línea de cada ejecución: la revisión de las suites, `--tests-ref`), `pages: PASS` o `FAIL ... (RESUMEN: ...) [s]`, `func-a: ...`, `func-b: ...`, `battery (STAGES): PASS` o `FAIL ... (== stages ...: setup=0 ...) [s]` |
| `lab/qemu-migrate.sh` | `RUN/t195-summary.txt` | `PASS` o `FAIL export-identity: ...`, `PASS` o `FAIL R1..R18`, `PASS pages: 84/0`, `PASS battery 00 02 03 05 06 11 10: ...`, última línea `result GREEN` o `result RED` |
| `lab/pve-deferred-checks.sh` | `RUN/deferred-N/summary` | `vmid N snapshot S checks ...`, `tests-ref REF tlania-distro SHA` (REF `worktree` sin `--tests-ref`), una línea `NAME: PASS` o `FAIL (detalle)` por comprobación, `DEFERRED: PASS (n/n)` o `FAIL (...)` |
| `lab/pve-apt-upgrade.sh` | `RUN/upgrade-VMID-SNAPSHOT.txt` | `vmid N`, `snapshot NAME`, `source staging` o `local suite S package P V`, la línea `tests-ref`, una línea `NAME: PASS` o `FAIL (detalle)` por comprobación, las líneas de `stages.txt`, `UPGRADE: PASS` o `FAIL (...)` |
| `lab/backup-restore.sh` | `DST/backup-restore-<UTC>-<pid>/summary.txt` | una línea por paso, `BACKUP-RESTORE: PASS` o `FAIL (steps)` |
| `lab/soak.sh` | `RUN/soak-<UTC>/result.txt` | `rule <item>: PASS` o `FAIL`, `SOAK: PASS (n samples over s s)` |
| `lab/resilience.sh` | `RUN/resilience-<UTC>/summary.txt` | una línea por evento y paso, `RESILIENCE: PASS` o `FAIL (...)` |
| `lab/run-from-zero.sh`, `lab/run-from-zero-qemu.sh` | `OUT/run.status`, `OUT/run-timings.tsv`, `OUT/timings.tsv` | `complete`, `partial ...` o `failed N NAME`; `paso<TAB>segundos` |
| `lab/compare-rc.sh` | la salida estándar guardada como `compare-rc.tsv`, el código de salida como `compare-rc.rc` | `package arch version_from_zero version_rc result`; `result` es `same`, `explained`, `differs`, `version` o `only-*` |

## 5. Comprobador

`tools/release/rc-evidence.sh ROOT [--tag TAG]` imprime una línea por cada verificación de la
validación de la candidata, en este orden: `T19.1 T19.1b T19.2a T19.2 T19.2d T19.3 T19.4 T19.5 T19.6 T19.7`
(`T19.2d` es la casilla de `T19.2` con las verificaciones diferidas de la interfaz web). Cada línea es
`T19.x: PASS`, `FAIL` o `MISSING` (detalle), y la última línea es `RC-EVIDENCE: PASS` o `FAIL` (filas).

- `--tag` usa por defecto `tlania-0.1.0-alpha.3-rc1`. Para rc2 pase siempre
  `--tag tlania-0.1.0-alpha.3-rc2`; sin él, la fila `T19.1` falla en todas las filas por la columna de
  etiqueta.
- La fila `T19.2` necesita el comprobador del commit `3c44ec3` (posterior a la etiqueta rc2). El
  comprobador de la etiqueta solo lee `pass-1/` y `pass-2/`, así que informa `vm202` (pasadas en verde
  3 y 4; su segundo intento en rojo se conserva como `red-pass-2-queue-7920/`) como MISSING. Todas las
  demás filas se juzgan con el comprobador de la etiqueta (sección 5b, paso 2b).
- Lee solo archivos bajo ROOT y `lab/lib/soak.sh`. No usa red ni invitado.
- MISSING significa que falta un archivo de entrada. FAIL significa que el archivo existe pero es incorrecto.
- Sale con 0 cuando toda fila que bloquea está en PASS, con 1 en otro caso y con 2 si se usa mal.
- `T19.4` se imprime pero nunca bloquea (DAHDI con tarjeta física no es parte de esta versión).
- `T19.7` vuelve a ejecutar `soak_eval` sobre la regla, el TSV y los datos guardados en lugar de confiar
  en `result.txt`. También rechaza una regla con `min_samples` menor que 280 y exige `RESILIENCE: PASS`
  y `BACKUP-RESTORE: PASS` en los resúmenes más recientes de `resilience-*` y `backup-restore-*`.
- `T19.2` («dos veces seguidas») lee, por VM, los dos directorios `pass-N/` de mayor número (N entero):
  deben ser consecutivos (N-1, N) y estar ambos en verde con cada línea de resumen esperada y FAIL=0 (y,
  con `TESTS_REF`, desde la etiqueta de la candidata). Se permite una pasada en rojo entre medias; un
  intento en rojo guardado con otro nombre (`red-pass-2-<motivo>/`, con su `NOTE.txt`) se ignora. La
  línea nombra las pasadas que usó, por ejemplo `vm202 passes 3,4`. Menos de dos `pass-N` en una VM es
  MISSING.
- Los directorios de ejecución bajo ROOT pueden ser copias o enlaces simbólicos; se leen igual.
- Con `TESTS_REF=<etiqueta de la rc>` en `ROOT/expected.env`, cada `stages.txt` de pasada (`T19.2a`,
  `T19.2`), cada `deferred.txt` (`T19.2d`), `egress.txt` y `upgrade.txt` (`T19.3`) necesita una línea
  `tests-ref` que nombre esa etiqueta, y cada commit que nombre para tlaniaPBX, tlania-distro o
  tlania-security debe ser igual a la fila de ese repositorio en `t19.1/rc-commits.tsv` (cuando la fila
  existe; tlania-distro no tiene fila, así que su commit lo comprueba el verificador contra a43b0f7,
  sección 5b). Los scripts del laboratorio registran la línea; pase `--tests-ref <etiqueta de la rc>` (o
  `TLANIA_TESTS_REF=<etiqueta de la rc>`) a `lab/pve-battery.sh`, `lab/pve-iso-install.sh --stages`,
  `lab/pve-egress.sh`, `lab/pve-deferred-checks.sh` y `lab/pve-apt-upgrade.sh`. Sin ello, las suites
  salen de `HEAD` de tlania-distro y de `debian13` de tlaniaPBX, y la línea lo dice.
- Prueba: `bash tests/release/rc_evidence_test.sh` (directorios de ejecución de muestra, sin red).

El comprobador es un resumen para quien coordina. El verificador sigue volviendo a derivar cada fila a
partir de los archivos en bruto (paso a del prompt).

### 5a. Desviaciones conocidas: aceptar o rechazar

Cada desviación se decidió antes de que se ejecutaran las filas de rc2 y está escrita en el registro de
decisiones o en los límites conocidos. El verificador aplica la regla; no vuelve a decidir la desviación.

| # | Desviación | Decidida por | Se acepta cuando | Se rechaza cuando |
|---|---|---|---|---|
| 1 | **GitHub Actions está bloqueado por un problema de facturación de la cuenta.** Partes bloqueadas: la casilla de `T19.1` «Paquetes de la rc publicados en un snapshot de staging de aptly de `tlania-13-testing` por el flujo de trabajo de publicación ... ambas sumas de verificación registradas» (el flujo `release.yml` nunca se ejecutó: no hay snapshot de staging, ni pool construido por la integración continua, ni suma de verificación de staging); la columna de conclusión de la línea de `T19.1` (`gh run list --branch main --limit 1`: en rc1, 15 de 22 filas `failure`, `rc1/t19.1/verify.tsv`); la casilla de `T19.1b` «Comprobación de reproducibilidad `lab/compare-rc.sh` ... igual a los de la rc construida por CI» y la cláusula `compare-rc.sh sale con 0 las dos veces` de la línea de `T19.1b` (no hay un pool de la rc construido por la integración continua con el que comparar). | no es una decisión: es un bloqueo externo | nunca como PASS. Informe `T19.1` y `T19.1b` como UNPROVEN (bloqueadas por Actions), nombrando la entrada que falta. Las columnas de etiqueta y commit de `verify.tsv` y las dos ejecuciones desde cero se siguen juzgando e informando por separado. | una fila cuya conclusión de CI está presente y es `failure` por una razón distinta del bloqueo de facturación (`ROOT/t19.1/ci-detail.tsv` nombra la ejecución): eso es FAIL. |
| 2 | **La comprobación de datos de `T19.3` omite dos cachés volátiles**: `samples.db` (la escribe el muestreador del framework cada 5 minutos) y la tabla de MariaDB `asterisk.module_xml` (marcada con `time()`), como hace `tests/migration/source_unchanged.sh`. | quien coordina, al ejecutar las filas de rc1 | la línea `data:` de `upgrade.txt` nombra exactamente `volatile, not compared: mariadb:asterisk.module_xml samples.db` y nada más (forma de rc1: `data: PASS (mariadb dump (N tables), N sqlite databases, N *_custom.conf unchanged; volatile, not compared: mariadb:asterisk.module_xml samples.db)`). | se omite cualquier otro archivo, tabla o base de datos, o la línea no nombra lo omitido. |
| 3 | **Origen de la actualización de `T19.3`**: la casilla dice «desde la suite testing de staging»; sin suite de staging (desviación 1), el paquete reconstruido sale de un repositorio local del laboratorio construido por `lab/make-upgrade-repo.sh` a partir del pool de rc2 y firmado con una clave desechable del laboratorio (`--local-repo`). | se deriva de la desviación 1; herramienta documentada en la sección 8 | `upgrade.txt` tiene `source local suite tlania-13-testing package PKG V` con V mayor que la versión de rc2 de PKG, y cada línea de comprobación en PASS. | se afirma `source staging` sin un snapshot de staging, o V no es mayor que la versión de rc2. |
| 4 | **`T19.4` no bloquea**: la TDM410 no se puede pasar a una VM (fallo RMRR del BIOS del anfitrión); resultado «sin DAHDI en 0.1.0 alpha». | decisión de alcance: DAHDI es experimental | `T19.4` se informa con su estado real y la redacción es «sin DAHDI en 0.1.0 alpha» en `result.txt` y en K1. | las notas de la versión o el manual afirman una tarjeta DAHDI probada. |
| 5 | **Generador de la prueba de resistencia (`T19.7`) en el invitado**: `T19.7` pide el generador SIPp «en su propia VM/CT»; después de que un reinicio del anfitrión mató la primera prueba de resistencia de rc1, el usuario eligió ejecutar SIPp en el propio invitado bajo prueba («Reiniciar ya, generador en el invitado (Recomendado)»); es el límite conocido K30. | el usuario | `rule.txt` se escribió antes de que arrancara el generador, la repetición de `soak_eval` pasa, K30 está en `known-limits-0.1.0-alpha.3.md`, y la prueba se hizo en un sistema instalado con la ISO de rc2 (o hay un motivo escrito de selección de filas en el registro que explique por qué una prueba de rc1 vale para rc2). La casilla «Generador en su propia VM/CT» se informa entonces como desviación aceptada, no como PASS. | la prueba se hizo en una instalación de rc1 sin motivo escrito de selección de filas (entonces `T19.7` es UNPROVEN para rc2), o falta el límite conocido. |
| 6 | **`T19.1b` se ejecutó en el constructor QEMU local**, no en la VM 220 del laboratorio: disco de 60G, la etapa 1 necesita 80 GB libres. | quien coordina | ambos `run.status` son `complete`, `run-from-zero.log` muestra los pasos `clone`, `rollback` (snapshot `clean`) y `guest` de `run-from-zero-qemu.sh`, y el clon está en a43b0f7. La casilla de `T19.1b` «La ISO va del constructor al almacenamiento de ISO del laboratorio» se juzga con `t19.1b/iso-installed.txt`. | una ejecución es `partial`, usó `--from-stage`, o su clon no está en la etiqueta de rc2. |

### 5b. Comandos exactos que ejecuta el verificador

Todos desde el clon local de tlania-distro (`<workspace>/tlania-distro`), en solo lectura; `S` es el
directorio temporal `mktemp -d` del verificador y `ROOT` la raíz de evidencias. Ningún comando contacta
con un remoto ni con un invitado.

```sh
T=tlania-0.1.0-alpha.3-rc2; S=$(mktemp -d); ROOT=<home>/d13/runs/rc2
# 1. la etiqueta rc2 y las herramientas de esa etiqueta, sin cambiar el checkout
git rev-parse "$T^{commit}"                                   # a43b0f7b8d11...
git archive "$T" | tar -x -C "$S" && mkdir -p "$S/out"
bash "$S/tests/release/rc_evidence_test.sh" > "$S/out/rc_evidence_test.txt"; echo "rc=$?"
# 2. el comprobador, siempre con la etiqueta rc2
bash "$S/tools/release/rc-evidence.sh" "$ROOT" --tag "$T" | tee "$S/out/rc-evidence.txt"; echo "rc=${PIPESTATUS[0]}"
cat "$ROOT/expected.env"                                      # sección 3, «Números esperados»
# 2b. solo la fila T19.2, con el comprobador de 3c44ec3 (posterior a la etiqueta; el de la etiqueta solo lee pass-1/pass-2)
C=$(mktemp -d); git archive 3c44ec3 | tar -x -C "$C"
bash "$C/tools/release/rc-evidence.sh" "$ROOT" --tag "$T" | grep '^T19\.2: '  # T19.2: PASS (vm202 passes 3,4; vm209 passes 1,2)
# 3. rango base y diferencia rc1 -> rc2: los dos bucles de la sección 2
# 4. T19.1b vuelto a derivar (dos ejecuciones; la lista de paquetes sin el pool de CI, desviación 1)
cat "$ROOT"/t19.1b/run-{1,2}/run.status
cmp "$ROOT/t19.1b/run-1/sources.tsv" "$ROOT/t19.1b/run-2/sources.tsv" && echo same-sources
diff <(git show "$T:lab/rc-commits.tsv" | awk -F'\t' 'NR>1 && $1 !~ /^#/ {print $1"\t"$3}' | sort) \
     <(cut -f1,2 "$ROOT/t19.1b/run-1/sources.tsv" | sort) && echo sources=rc-commits
diff <(grep -v '^#' "$ROOT/t19.1b/run-1/iso/lab-only-packages.tsv") \
     <(grep -v '^#' "$ROOT/t19.1b/run-2/iso/lab-only-packages.tsv") && echo same-packages
h=$(awk '$1=="sha256"{print $2}' "$ROOT/t19.1b/iso-installed.txt"); test -n "$h" && echo "installed $h"
grep -lF "$h" "$ROOT"/t19.1b/run-*/iso/lab-only-SHA256SUMS     # exactamente un archivo: run-1 (la ISO subida)
# 5. cada suite desde la etiqueta rc2 (también el commit de tlania-distro, que rc-commits.tsv no tiene)
grep -h '^tests-ref ' "$ROOT"/t19.2/*/pass-*/stages.txt "$ROOT"/t19.2/*/deferred.txt \
    "$ROOT"/t19.3/egress.txt "$ROOT"/t19.3/upgrade.txt | sort | uniq -c
# 6. líneas de T19.2d y T19.3 que nombran las desviaciones (2 y 3)
grep -h '^modules: \|^soap: \|^DEFERRED: ' "$ROOT"/t19.2/*/deferred.txt
grep -h '^source \|^data: \|^UPGRADE: ' "$ROOT/t19.3/upgrade.txt"
# 7. regla de T19.7 vuelta a evaluar (directorio soak más reciente; desviación 5)
s=$(find -L "$ROOT/t19.7" -mindepth 1 -maxdepth 1 -type d -name 'soak-*' | sort | tail -n1)
bash -c '. "$1/lab/lib/soak.sh"; soak_eval "$2/rule.txt" "$2/soak.tsv" "$2/facts.txt"' _ "$S" "$s"; echo "rc=$?"
# 8. T19.6: ninguna fila copiada, 0 invalid opcode
sha256sum "$ROOT"/t19.6/*/checks.txt | sort | uniq -w64 -d
grep -rn 'invalid opcode' "$ROOT/t19.6" | grep -vF "PASS: no 'invalid opcode' trap" || echo no-invalid-opcode
```

`tlania-distro` en cada línea `tests-ref` debe ser `a43b0f7b8d1110c20b3a80fbdf4054ab1e62a0dc`;
tlaniaPBX `b8e185da048c...`, tlania-security `9170da37cfeb...` (sus filas en `lab/rc-commits.tsv` en la
etiqueta rc2).

## 6. Regla de puntuación

- Un veredicto por cada requisito de aceptación y por cada línea de verificación: PASS, FAIL
  (reproducido, con comando y salida) o UNPROVEN (falta evidencia). Una desviación aceptada de la
  sección 5a se informa con su número.
- Bloquean solo los hallazgos BLOCKER causados por el contenido de la candidata o por su evidencia.
  Una línea de verificación en FAIL o UNPROVEN en una fila que bloquea mantiene cerrada la puerta de
  salida. `T19.4` no bloquea. Las filas bloqueadas por Actions (desviación 1) mantienen abierta la
  puerta de salida hasta que Actions funcione o el usuario decida otra cosa; el verificador las
  informa, no las exime.
- Un único lote de correcciones arregla todo BLOCKER informado. Después una única revisión cubre solo
  esos bloqueos, nunca un nuevo barrido completo. Una segunda corrección se hace solo cuando la
  revisión muestra que el mismo bloqueo sigue fallando. Un hallazgo nuevo nunca la merece. Los
  bloqueos que sigan abiertos después de eso van al usuario como un único resultado «Necesita su
  decisión».
- Cualquier cambio después de rc2 significa rc3. Las filas afectadas se ejecutan de nuevo (elegidas
  según lo que toca el cambio), y `T19.1b` siempre se repite porque cambió su entrada. Una etiqueta de
  candidata y su snapshot de staging se borran, nunca se reutilizan para contenido distinto.
- Los sondeos devueltos se convierten en pruebas de regresión en el repositorio dueño del
  comportamiento, primero en rojo.

## 7. Sondeos anteriores de verificadores que ya son pruebas

El verificador no necesita volver a proponerlos. Puede ejecutarlos en solo lectura como parte de un
sondeo. Los SHA de commits anteriores a la reescritura del historial corresponden al historial anterior.

| Verificación anterior | Sondeos | Fijados ahora por |
|---|---|---|
| Verificación independiente de la capa de plataforma (hallazgos F1-F10 de esa revisión) | cambio de un enlace simbólico del archivo de plataforma como root, finales de línea CR, archivo inseguro en `pkg()`/`has()`, grafías de `StringToBool` de apt en el canal beta, `Enabled:` plegado, estrofa con varias suites | pruebas de regresión en tlania-config_helpers (pruebas de root en `.github/ci/asroot`), tlania-system, tlania-endpointconfig2 y tlania-framework |
| Verificación independiente del empaquetado de tlania-framework y revisión de bloqueos (hallazgos F1, F2, F7) | enlaces simbólicos plantados por asterisk bajo templates_c y /var/www/db, secretos en argv (muestreo de `ps`) | tlania-framework `tests/deb_root_safety_test.sh`, `tests/deb_trigger_lifecycle_test.sh` (sondeos de root 41/0) |
| Verificación independiente de la importación y el respaldo (hallazgos F1-F6) | miembros hostiles de la exportación, volcados no confiables, seguridad de la restauración | tlania-framework `tests/tlania_import_test.sh`, `tests/tlania_export_test.sh`, `tests/migration_statements_test.sh`; tlania-system `tests/restore_safety_test.php`, `tests/backupengine_fixes_test.php`, `tests/email_restore_test.php` |
| Verificación independiente posterior (importación) | `LOAD DATA LOCAL INFILE` desde un volcado no confiable; `acl.db` vacío importado con código 0 | prueba de tlania-system 5.0.0.37 (rojo rows=1 → verde rows=0, ERROR 4166); prueba de importación de tlania-framework 5.0.0.45/5.0.0.46 |
| Verificación independiente del repositorio y la publicación | InRelease alterado, hash de Packages que no coincide sin volver a firmar, llavero ajeno, resolución de etiquetas por `git/ref/tags/`, `ls-remote` que falla cierra en falso, árbol vacío en una publicación posterior | `repo/tests/client_test.sh`, `repo/tests/publish_test.sh`, `repo/tests/workflow_test.sh` |
| Verificación independiente de los scripts de mantenedor de tlania-asterisk | enlaces simbólicos plantados hacia `/etc/shadow` en cada ruta de dpkg de tlania-asterisk | tlania-asterisk `tests/deb_lifecycle_test.sh`, `tests/postinst_statoverride_test.sh` |
| Verificación independiente de `--lab-key` | material de la clave de publicación aceptado como clave LAB ONLY (huella, uid, keygrip) | `iso/tests/lab_key_test.sh` (52/0), `tests/release/lab_key_guard_test.sh` |
| Verificación independiente del arnés QEMU (hallazgos B1, B2) | `TLANIA_GUEST_CHECKS` desconocido que pasa con cero comprobaciones; coincidencia del F8 serie que ignora un disco escrito | `tests/install/qemu_harness_test.sh`, `tests/install/guest_checks_mode_test.sh` |
| Verificación independiente del cambio de rama principal | etiqueta de reversión obsoleta, repositorio nuevo de `main` nunca etiquetado, empuje de comparar e intercambiar | `tests/release/switch_main_test.sh` (53/0) |
| Verificación independiente de la publicación de los repositorios (hallazgos B1, B2) | purga sin archivar, lectura posterior que falla | `tests/release/go_public_test.sh` |
| Verificación independiente de la auditoría previa a la publicación (sondeos 1-4) | dirección del laboratorio en una punta activa, escaneo de todos los objetos incluidos mensajes de commit y etiqueta, digest de congelación, tabla de licencias | `tests/release/active_tip_gate_test.sh`, `tests/release/audit_objects_test.sh`, `tests/release/freeze_check_test.sh`, `tools/legal/licenses_table_test.sh` |
| Barrido de los ayudantes privilegiados de root y filas de rc1 | trabajos de root que crean archivos SQLite vacíos propiedad de root; carrera de intercambio de directorio en el tar de respaldo; listas nulas de dispositivos y usuarios en una instalación nueva; error fatal de `SOAP_Voicemail`; actualización de Roundcube que rompe dpkg | tlania-framework `tests/deb_module_sync_test.sh`, `tests/sampler_cron_test.sh`, `tests/dbprocess_asteriskuser_test.sh`, `tests/menu_tools_no_create_test.sh`; tlania-system `tests/backup_privesc_root_test.sh` (root, carrera); tlania-email_admin `tests/e2_email_db_nocreate_test.php`, `tests/e1_webmail_config_test.sh`, `tests/lab/roundcube_onerun_upgrade_lab.sh`; tlaniaPBX `tests/null_device_list_test.php`; tlania-pbx `tests/soap_voicemail_test.php` |

## 8. Puntos abiertos antes del lanzamiento

- `T19.2` «dos veces seguidas desde el snapshot `installed`» en el laboratorio: `lab/pve-battery.sh`
  hace una pasada (reversión a `installed`, túnel en `127.0.0.1:28000+VMID`,
  `qemu-iso-stages.sh --run-dir R/pass-N`); se ejecuta dos veces por VM (sección 3).
- El digest de la exportación del ensayo de migración original no está citado en el documento de
  seguimiento. Quien coordina lo escribe en `ROOT/t19.5/expected-export-digest.txt` desde el
  directorio de resultados de ese ensayo antes de la ejecución (el valor de rc1, `f67c6380ab2a...`,
  es el mismo digest).
- `egress.txt` de `T19.3` sale de `lab/pve-egress.sh` y `upgrade.txt` de `lab/pve-apt-upgrade.sh`;
  ambos escriben `vmid N` y `snapshot NAME`. La actualización necesita un paquete reconstruido con una
  versión mayor que la de la candidata (desviación 3): `lab/make-upgrade-repo.sh --out DIR --pool <pool de rc2> --suffix +rc2.upg`
  (paquete por defecto `tlania-agenda`: pequeño, de arquitectura `all`, y sus archivos bajo `/var/www/html`
  activan el disparador del framework que cuenta la comprobación `trigger`; el sufijo por defecto es
  `+rc1.upg`) lo reconstruye como `VERSION+rc2.upg1` en `DIR/repo`, firmado con una clave desechable del
  laboratorio (`DIR/keyring.pgp`; la mitad privada se borra), e imprime los argumentos que hay que pasar:
  `--local-repo DIR/repo --keyring DIR/keyring.pgp --package PKG --version VERSION+rc2.upg1`.
  Prueba: `bash lab/tests/make_upgrade_repo_test.sh` (sin conexión; apt lee el repositorio cuando está presente).
- `T19.7` sobre rc2 (desviación 5): la prueba de resistencia reiniciada de rc1 (soak-rc1b) corre sobre una
  instalación de rc1. tlania-framework 5.0.0.55 (la corrección de que las herramientas de base de
  datos no crean bases) está instalado en todos los sistemas, así que rc2 cambia sobre qué se ejecuta la
  prueba. Antes del lanzamiento, quien coordina o ejecuta una prueba de resistencia de 24 h sobre una
  instalación de rc2 o escribe, en el registro de decisiones, el motivo de selección de filas por el
  que la prueba de rc1 vale para rc2. Sin una de las dos cosas, `T19.7` es UNPROVEN para rc2.
- `t19.1b/iso-installed.txt` (sección 4): `pve-iso-install.sh` no registra ningún ID de volumen, así que
  el vínculo entre la ISO desde cero y la instalada es el sha256 que verificó la subida; quien
  coordina lo escribe cuando se sube la ISO.
- Archivos de resultados que el documento de seguimiento nombra para rc1:
  `docs/baseline/deb13/battery-lab-rc1.md` (resultados de la batería) y
  `docs/baseline/deb13/egress-lab-rc1.md` (resultados de la salida de red) todavía no existen; para rc2 se
  escriben como `battery-lab-rc2.md` y `egress-lab-rc2.md`, y `docs/release/from-zero-rc2.md` (las
  explicaciones de `compare-rc.sh`) cuando exista el pool de la integración continua (desviación 1).
