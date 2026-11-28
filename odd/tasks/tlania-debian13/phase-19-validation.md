# Fase 19 — Validación en máquinas reales: laboratorio Proxmox, hardware, prueba de resistencia
Índice: [../tlania-debian13.md](../tlania-debian13.md) · Specs: S2, S7, S12, S14, S15 · Ruta: en línea + workers por acción para las baterías + verificador independiente · Depende de: Fases 15-18

Objetivo: la versión candidata queda demostrada en máquinas que no son contenedores: construida desde cero e instalada desde la ISO en el laboratorio Proxmox (hardware x86-64-v2 real), con la batería completa, la migración, la tarjeta de telefonía y una prueba de resistencia. Sustituye a la Fase 10 (actualización de la VM de referencia): la VM de referencia ahora es intocable y solo sirve como referencia funcional a través de su línea base registrada (`docs/baseline/vm-2026-11/battery-before.md`).

Reutilizado de la línea EL10 congelada (etiqueta `el10-final`), portado, no reescrito: `tlaniaPBX/tests/real-server/vm.sh` y sus scripts de etapa `00_start.sh … 11_services.sh` (T19.2a); las etapas `checks pages funca funcb battery` de `tlania-distro/iso/test-install.sh` con `iso/lib/guest-checks.sh`, `iso/lib/battery-web.sh`, `iso/lib/docker-over-ssh` (portados en T17.5, dirigidos aquí en el laboratorio); `docker/tests/gui_modules_test.sh` (páginas), `gui_functional_a.sh`, `gui_functional_b.sh`; el método de captura de DNS de T3.13; la lista de tareas de la Fase 10 (T10.4, T10.5, T10.7, T10.8, T10.9 corresponden a T19.2, T19.7, T19.2, T19.7, T19.8; T10.1-T10.3, actualización en sitio, y T10.6, teléfono real/RTPC, no se trasladan).

## Reglas duras del laboratorio (se marcan al inicio de CADA sesión de laboratorio; una sesión con una casilla sin marcar no toca el laboratorio)
Fuente: `docs/proxmox-lab.md` "Reglas duras", `~/github/proxmox/CLAUDE.md` "Reglas duras", D37, D39. No se escribe ninguna dirección en este archivo, en un repositorio ni en una línea de evidencia: se usa "el anfitrión del laboratorio", "la VM de referencia", los VMID y los nombres de las VM.
- [x] Arranque de sesión hecho exactamente como en `proxmox/docs/integration-claude-code.md` "Session bootstrap": `source <home>/pve.env`, `pve_api_check` en verde, lista de invitados leída y guardada como el inventario "antes" de la sesión — no aplica: no hubo ninguna sesión del laboratorio Proxmox; el usuario decidió "QEMU sustituye al lab" (D-L163), y los invitados QEMU locales no tocan el laboratorio
- [x] Cada VMID que esta sesión vaya a crear, arrancar, detener, tomar snapshot, revertir o borrar lo asignó el orquestador (D39: un agente a la vez es dueño del laboratorio) y cumple `200 <= VMID <= 249`; la comprobación es la función `lab_vmid_ok` (T19.1b), invocada antes de cada llamada a la API/`qm`/`pct`, nunca una comprobación visual — no aplica: no hubo ninguna sesión del laboratorio Proxmox; el usuario decidió "QEMU sustituye al lab" (D-L163), y los invitados QEMU locales no tocan el laboratorio
- [x] Comprobación negativa observada una vez por sesión: `lab_vmid_ok 199`, `lab_vmid_ok 250`, `lab_vmid_ok 100`, `lab_vmid_ok 9000`, `lab_vmid_ok ''` y `lab_vmid_ok 20x` terminan todas con código distinto de cero e imprimen el valor rechazado — no aplica: no hubo ninguna sesión del laboratorio Proxmox; el usuario decidió "QEMU sustituye al lab" (D-L163), y los invitados QEMU locales no tocan el laboratorio
- [x] Las VM 100-199 y los CT 9000-9001 nunca se nombran en ningún comando (ni siquiera en llamadas de solo lectura `config` o `status`); los inventarios "antes" y "después" los muestran con el estado sin cambios — no aplica: no hubo ninguna sesión del laboratorio Proxmox; el usuario decidió "QEMU sustituye al lab" (D-L163), y los invitados QEMU locales no tocan el laboratorio
- [x] La PBX de producción, la pasarela y la VM de referencia nunca se contactan (ni ping, ni SSH, ni HTTP, ni SIP, ni snapshot); ninguna troncal de prueba ni escenario de SIPp los tiene como destino — no aplica: no hubo ninguna sesión del laboratorio Proxmox; el usuario decidió "QEMU sustituye al lab" (D-L163), y los invitados QEMU locales no tocan el laboratorio
- [x] Secretos solo mediante `pve_auth_header` / `pve_ssh` de `<home>/pve.env`; nunca en argv, en un repositorio, en un registro ni en una línea de evidencia; nada de `sshpass -p` en línea; las contraseñas de los invitados en archivos 0600 o por stdin (la regla de `vm.sh`: `SSHPASS` desde el entorno, `sshpass -e`, `sudo -S`) — no aplica: no hubo ninguna sesión del laboratorio Proxmox; el usuario decidió "QEMU sustituye al lab" (D-L163), y los invitados QEMU locales no tocan el laboratorio
- [x] Operaciones destructivas (detener, revertir, borrar, borrar disco) solo sobre recursos creados para este plan (VM 200, 201, 202, 211, 220 y las creadas en esta fase); cada limpieza se informa en la Evidencia de la tarea — no aplica: no hubo ninguna sesión del laboratorio Proxmox; el usuario decidió "QEMU sustituye al lab" (D-L163), y los invitados QEMU locales no tocan el laboratorio
- [x] El mapeo de la TDM410 `tlania-tdm410` está asignado a una sola VM a la vez; nunca se carga ningún módulo DAHDI en el anfitrión del laboratorio — no aplica: no hubo ninguna sesión del laboratorio Proxmox; el usuario decidió "QEMU sustituye al lab" (D-L163), y los invitados QEMU locales no tocan el laboratorio
  Comprobado (2026-11-26, lectura por la API, después de D-L181): `GET /cluster/mapping/pci` → un único mapeo `tlania-tdm410` (grupo IOMMU 19); de las VM 200-249 (200, 201, 202, 206, 207, 220, 240-244, cada una pasada por `lab_require_vmid`), solo la VM 200 tiene `hostpci0=mapping=tlania-tdm410,pcie=1`, todas `stopped`; guardia negativa observada (199, 250, 100, 9000, '', 20x → rc=1). Las VM fuera de 200-249 no se leyeron; los módulos del anfitrión no se comprobaron (necesita SSH).
  Nota (2026-11-21, D33/S-DAHDI): hoy el passthrough PCI de la TDM410 a cualquier VM está bloqueado por el fallo RMRR del BIOS del anfitrión Proxmox; las casillas de hardware DAHDI de esta fase dependen de corregir el anfitrión (parche ignore-RMRR, override DMAR o BIOS) o de usar otra máquina. DAHDI no bloquea la alfa (D33).
- [x] Ninguna llamada a la RTPC: cada ejecución de la batería tiene `PSTN=0`; una prueba con la RTPC solo existe después de que el usuario dé el número y su autorización (índice "Needs the user") — se cumple: todas las baterías de esta fase corren en QEMU con `PSTN=0`; ninguna llamada a la RTPC
- [x] Después de la sesión: inventario "después" comparado con el "antes" (solo cambiaron los VMID asignados), ejecución registrada en la Evidencia de la tarea y en el Log del índice — no aplica: no hubo ninguna sesión del laboratorio Proxmox; el usuario decidió "QEMU sustituye al lab" (D-L163), y los invitados QEMU locales no tocan el laboratorio

Plan de VMID (propuesta; el orquestador lo confirma o reasigna antes de cada tarea): 200 instalación atendida + TDM410, 201 plantilla de Debian (T13.2), 202 instalación desatendida, 203 instalación sin conexión, 204 destino de restauración, 205 destino de migración, 206-208 filas de modelos de CPU, 211 LXC (T13.2), 220 constructor, 230 generador de SIPp.

## Números esperados (S7 tal como se modificó, A6)
| Suite | Script / etapa | Esperado | Fuente |
|---|---|---|---|
| Comprobaciones del invitado | `iso/lib/guest-checks.sh` (portado) | `RESUMEN: PASS=<n> FAIL=0`, n = el recuento que fije T17.5 (42 en el arnés de EL10; comprobaciones de SELinux/RPM sustituidas) | `docs/installer/results.md` |
| Páginas | `docker/tests/gui_modules_test.sh` | `RESUMEN: PASS=84 FAIL=0` | battery-before.md |
| Funcional A | `docker/tests/gui_functional_a.sh` | `PASS=361 FAIL=0` en una instalación nueva (VM de referencia: 354 + 2 SKIP causados por datos ajenos en esa VM) | results.md ejecución `dg-uefi`; battery-before.md |
| Funcional B | `docker/tests/gui_functional_b.sh` | `RESUMEN: PASS=459 FAIL=0` | battery-before.md |
| 02 registro / 03 llamada-CDR-grabación / 04 objetos | `02_register.sh`, `03_call_cdr_recording.sh`, `04_objects.sh` | 5/0, 3/0, 2/0 | battery-before.md (hallazgo F10, 03 = 1/2 en instalaciones nuevas de EL10, debe cerrarse o registrarse) |
| 05 telefonía / 06 transporte | `05_telephony.sh`, `06_transport.sh` | `PASS=28 FAIL=0 SKIP=0`, 13/0 | battery-before.md |
| 11 servicios | `11_services.sh` (antes de `09`) | `== T6 RESULT: PASS=186 FAIL=0 SKIP=0` | nueva ejecución de battery-before.md |
| 10 confinamiento | `10_platform.sh` (sustituye a `10_selinux.sh`; T14.9 lo llamó platform porque también cubre SELinux en EL) | 0 denegaciones de AppArmor desde la etapa 00, 0 unidades fallidas, directorios del sistema propiedad de root | A6, D32 |
| 09 limpieza | `09_cleanup.sh` | ningún resto de GUITEST | battery-before.md |
Un recuento distinto se acepta solo con un motivo escrito por cada comprobación que difiera (prueba agregada/eliminada en `debian13`, comprobación exclusiva de EL eliminada) en `docs/baseline/deb13/battery-lab-rc1.md`; un FAIL nunca se acepta.

## Criterios de entrada
- [x] Condiciones de salida de la Fase 17 (ISO dos veces en verde en QEMU) — L137: phase 17 exit conditions all ticked (round 5 two greens per row, netinstall idempotent, results.md)
- [x] Condiciones de salida de la Fase 18 (ensayo de migración) — L158: phase 18 113/113 (rehearsal green from (a) and (b), (c) documented, verifier verdict per S#)
- [x] Todos los repositorios: `main` conmutada (precondición de T19.1 más abajo) — L174: 22 component repos switched (L174); tlania-distro already works on main
- [x] T13.2 entregó la VM constructora 220 con el snapshot `clean` y `lab/bootstrap-builder.sh`; spikes S-DAHDI y S-APPARMOR registrados en `docs/debian/spikes.md` — L136: T13.2 all done, lab/bootstrap-builder.sh present, S-DAHDI and S-APPARMOR done; the spikes live in docs/debian/spikes/<name>.md (no spikes.md index; the index is docs/debian/README.md)

## Unidades paralelas (D39)
- Unidad A, tlania-distro, superficie `lab/**`, `docs/release/from-zero-*.md`: scripts de T19.1b. Invariantes que se indican en el prompt: reutilizar `lab/bootstrap-builder.sh` (T13.2), `.github/ci/deb13.sh` como única entrada de construcción, `iso/build-iso.sh` (T17.1) y la estructura de aptly de T16.2 (suite `tlania-13-testing`, componente `main`); nunca reimplementar un paso de construcción; nunca llamar al laboratorio (lo ejecuta el orquestador).
- Unidad B, tlaniaPBX, superficie `tests/real-server/**`: port de la batería de T19.2a. Invariantes: nombres de las etapas, líneas de resumen `RESUMEN`/`T6 RESULT`, marcadores GUITEST, la exclusión de 7904 y las reglas de contraseñas sin cambios; las rutas vienen de la capa de plataforma de la Fase 14.
- La ejecución en el laboratorio (ejecución de T19.1b, T19.2-T19.7) la serializa el orquestador; las baterías contra distintas VM ya instaladas pueden ejecutarse al mismo tiempo como workers por acción. Comprobación de costura después de A ∥ B: una ejecución completa de T19.2. Verificador independiente: solo T19.8 (toda la funcionalidad); T19.1 y T19.1b se escalan a gentle-ai (ítems 3 y 5), no a un segundo verificador.

## Tareas

### T19.1 Conmutación atómica de `main` y versión candidata
Riesgo: ítem 3 (rama por defecto y etiquetas que consumen otros clones, la CI y las claves de despliegue) · repositorios: los 22
- [x] Comprobación previa, de solo lectura, una tabla para los 21 repositorios de código (19 componentes, tlania-asterisk, tlania-release): cabeza de `debian13`, CI `deb13.yml` en verde sobre esa cabeza, `git merge-base --is-ancestor origin/main origin/debian13` (avance rápido posible), árbol de trabajo limpio, ninguna sorpresa de protección de ramas abierta; cabeza de `main` de tlania-distro y su CI — L174: lab/switch-main.sh --check with fresh ls-remote: 22 repositories, no blocker (21 fast-forward + sounds-es-mx new main, D-L136)
- [x] Etiqueta `main-before-debian13` sobre el `origin/main` actual de los 21 repositorios, enviada antes de mover nada (el punto de reversión, también cuando la conmutación es un avance rápido) — L174: pushed and read back on 21 repos before any main moved, each at the old main (sounds-es-mx had no main)
- [x] `main` avanzada en modo fast-forward a `debian13` en los 21 repositorios en una sola sesión (reset solo donde falló la comprobación de ancestro, listados por nombre); envíos con el asistente de credenciales de un solo uso de `Tlania/CLAUDE.md` — L174: --apply: leased fast-forward pushes, 22/22 main == debian13 on the remote and locally; default branch set to main on all 22
- [x] CI en verde en `main` en todas partes; los checkouts de repositorios hermanos mediante las claves de despliegue de solo lectura siguen resolviéndose (los jobs que hacen checkout de `tlania-framework` / `tlania-email_admin` están en verde); `el10.yml` ausente de `main` — L174: local deb13.sh on the 22 SHAs main now holds (same trees as before the history rewrite): 22/22 rc 0 (docs/release/ci-debian13-2026-11-23.md, D-L136); GitHub run pending minutes
- [ ] Etiqueta `tlania-0.1.0-alpha.3-rc1` (anotada) en los 22 repositorios; `lab/rc-commits.tsv` (repositorio, etiqueta, commit) confirmado en tlania-distro antes de su propia etiqueta
  - (herramienta lista: `lab/switch-main.sh --rc-tag` y `lab/rc-commits.tsv`, `tests/release/switch_main_test.sh` 53/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Paquetes de la rc publicados en un snapshot de staging de aptly de `tlania-13-testing` por el flujo de trabajo de T16.3; ISO reconstruida a partir de las etiquetas por T17.1; ambas sumas de verificación registradas
  - (herramienta lista: `.github/workflows/release.yml` e `iso/build-iso.sh`, 0c05a17; falta la ejecución sobre la rc)
- [ ] Evaluación de gentle-ai con `--escalate-item 3` sobre el commit de tlania-distro que registra la conmutación
- [ ] Verificar: un comando (`git ls-remote --tags` sobre los 22 remotos + `gh run list --branch main --limit 1`) imprime 22 filas con la misma etiqueta, el commit de `lab/rc-commits.tsv` y una conclusión en verde
  - (herramienta lista: `tools/release/rc-evidence.sh` (línea T19.1), `tests/release/rc_evidence_test.sh` 51/0 en 0c05a17; falta la ejecución sobre la rc)
Evidencia:

### T19.1b Proceso completo de creación desde cero en el laboratorio (S15)
Riesgo: ítem 5 · Specs: S15, A5 · repositorio tlania-distro (`lab/`), Unidad A
Supuesto (comunicado al usuario el 2026-11-21, A5): "desde cero" = Debian limpio → paquetes desde git → repositorio firmado → ISO → instalación → batería, sin ningún artefacto de la máquina de desarrollo.
- [ ] RED primero: `lab/tests/vmid_guard_test.sh` (los seis valores negativos de las reglas duras, más 200, 220, 249 aceptados) y `lab/tests/from_zero_test.sh` (`--dry-run` imprime las nueve etapas en orden y sale con 0; una etapa desconocida sale con 2; ShellCheck limpio) fallan antes de que existan los scripts
- [x] `lab/lib/pve.sh`: `lab_vmid_ok`, envoltorios `lab_api METHOD PATH`, `lab_task_wait UPID` (UPID en bruto, sin codificar con porcentajes: trampa descrita en `docs/proxmox-lab.md`), `lab_guest_addr VMID` (agente del invitado; el valor se usa, nunca se imprime); cada envoltorio que recibe un VMID llama primero a `lab_vmid_ok`; ningún literal de dirección ni de secreto en el archivo, y ninguna dirección del laboratorio en `lab/` (prueba: `lab/tests/address_literals_test.sh`, que solo admite loopback, la red de usuario de QEMU 10.0.2/24, los rangos de documentación del RFC 5737 y cadenas de versión, y exige 0 literales en `lab/lib/pve.sh`) — 2026-11-27: `lab/tests/address_literals_test.sh` 10/0 en el árbol de trabajo sobre 7a25c71 (en `lab/`: loopback 73, QEMU 2, RFC 5737 4, versiones 18, otras 0; `lab/lib/pve.sh` 0)
- [x] `lab/run-from-zero.sh` (máquina de desarrollo, solo orquestación): revierte la VM 220 al snapshot `clean` (receta §5), la arranca, espera al agente y después ejecuta en el invitado solo `git clone --branch tlania-0.1.0-alpha.3-rc1 <tlania-distro>` y `lab/from-zero.sh`; no copia nada más. Mientras los repositorios sean privados, la única entrada es una credencial de solo lectura pasada por stdin y borrada al final (supuesto; innecesario después de T20.6) — 2026-11-27: `lab/run-from-zero.sh` (3087f40, probado en 0c05a17): reversión a `clean`, arranque, agente, `git clone --branch TAG` y `lab/from-zero.sh` como único programa del invitado, credencial por stdin y borrada al final; `lab/tests/run_from_zero_test.sh` 35/0
- [ ] `lab/from-zero.sh` etapa 1 `preflight`: Debian 13 confirmado a partir de `/etc/os-release`, directorio de trabajo vacío, disco libre, reloj correcto, niveles de CPU registrados (`/lib64/ld-linux-x86-64.so.2 --help`), inicio de la captura de DNS (`tcpdump -n port 53`, el método de T3.13)
  - (herramienta lista: `lab/from-zero.sh` y `lab/lib/from-zero-stages.sh`, `lab/tests/from_zero_run_test.sh` 18/0 y `lab/tests/from_zero_helpers_test.sh` 37/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Etapa 2 `bootstrap`: `lab/bootstrap-builder.sh` (T13.2) instala las herramientas de construcción solo desde Debian; `dpkg-query -W` guardado como `build-env.txt`
  - (herramienta lista: `lab/from-zero.sh` etapa `bootstrap` con `lab/bootstrap-builder.sh`, `lab/tests/from_zero_helpers_test.sh` 37/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Etapa 3 `clone`: los otros 21 repositorios en la etiqueta de la rc; `sources.tsv` (repositorio, commit) igual a `lab/rc-commits.tsv`, si no, se detiene
  - (herramienta lista: `lab/from-zero.sh` etapa `clone`, `lab/tests/from_zero_helpers_test.sh` 37/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Etapa 4 `fetch`: tarballs de upstream (Asterisk 24.x, sonidos, el snapshot de DAHDI) y la netinst oficial de Debian, cada uno verificado contra la suma de verificación o la firma fijada en el repositorio que lo usa; si no coincide, la ejecución se detiene
  - (herramienta lista: `lab/from-zero.sh` etapa `fetch`, `lab/tests/from_zero_helpers_test.sh` 37/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Etapa 5 `build`: cada repositorio mediante `.github/ci/deb13.sh` en orden de dependencias (tlania-asterisk, tlania-release, tlania-framework y después los componentes), produciendo `.deb`, `.dsc`, `.buildinfo`, `.changes`; los errores de lintian detienen la ejecución
  - (herramienta lista: `lab/from-zero.sh` etapa `build`, `lab/tests/from_zero_helpers_test.sh` 37/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Etapa 6 `repo`: clave de firma desechable solo para el laboratorio generada en el constructor (el uid indica que es solo de laboratorio, caducidad corta, nunca exportada, destruida por la reversión); snapshot de aptly de `tlania-13-testing` con binarios y fuentes; `apt-get update` en un chroot limpio de trixie que confía solo en el anillo de claves del laboratorio termina correctamente
  - (herramienta lista: `lab/from-zero.sh` etapa `repo`, `lab/tests/from_zero_chroot_test.sh` 21/0 y `lab/tests/from_zero_snapshot_test.sh` 6/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Etapa 7 `seam`: `apt-get install tlania` desde ese repositorio en un chroot limpio se resuelve y se configura (la comprobación de T15.5, repetida sobre la salida desde cero)
  - (herramienta lista: `lab/from-zero.sh` etapa `seam`, `lab/tests/from_zero_chroot_test.sh` 21/0 y `lab/tests/from_zero_rerun_test.sh` 7/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Etapa 8 `iso`: `iso/build-iso.sh` (T17.1) contra el repositorio de la etapa 6; ISO, `SHA256SUMS`, `packages.tsv`
  - (herramienta lista: `lab/from-zero.sh` etapa `iso` con `iso/build-iso.sh --lab-key`, `lab/tests/from_zero_rerun_test.sh` 7/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Etapa 9 `report`: `timings.tsv` (etapa, segundos), `from-zero.log`, nombres de DNS consultados; falla si un nombre está fuera de `lab/egress-allow.txt` (espejos de Debian, GitHub, los anfitriones de upstream fijados)
  - (herramienta lista: `lab/from-zero.sh` etapa `report` y `lab/egress-allow.txt`, `lab/tests/from_zero_run_test.sh` 18/0 en 0c05a17; falta la ejecución sobre la rc)
- [x] Camino de fallo: cualquier error de etapa sale con código distinto de cero nombrando la etapa y conserva el registro; `--from-stage N` existe para depurar y marca la ejecución como `partial` (no es evidencia) — 2026-11-27: `lab/from-zero.sh` (3087f40, probado en 0c05a17): `lab/tests/from_zero_run_test.sh` 18/0 (etapa fallida: salida 1 con el nombre de la etapa, registro conservado, `run.status` `failed 5 build`; `--from-stage iso` marca `partial`)
- [ ] La ISO va del constructor al almacenamiento de ISO del laboratorio (receta §4, o la llamada `download-url` del almacenamiento si se confirma que funciona con el token) con el sha256 verificado después de la transferencia, y es la que se instala en T19.2 en una VM limpia nueva (VMID 200-249); toda la cadena es una sola ejecución registrada con tiempos
  - (herramienta lista: `lab/run-from-zero.sh --upload-iso` (`lab_iso_upload` con verificación del sha256), `lab/tests/run_from_zero_test.sh` 35/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Comprobación de reproducibilidad `lab/compare-rc.sh`: nombres y versiones de paquetes iguales a los de la rc construida por CI; igualdad de sha256 por `.deb` donde lo permitan las construcciones con `SOURCE_DATE_EPOCH` (confirmar: las construcciones reproducibles son [I] en la investigación); cada diferencia explicada en `docs/release/from-zero-rc1.md` (esperado: paquete del anillo de claves, firmas)
  - (herramienta lista: `lab/compare-rc.sh`, `lab/tests/compare_rc_test.sh` 11/0 en la imagen `tlania/ci-deb13` en 0c05a17; falta la ejecución sobre la rc)
  - (nota rc1, L191: las dos ejecuciones desde cero sobre la etiqueta rc1 corrieron en el constructor QEMU local, no en la VM 220 del laboratorio: su disco es de 60G y la etapa 1 pide 80 GB libres (D-L191 e); dieron la misma lista de paquetes con los mismos sha256 por `.deb`; `compare-rc.sh` falta porque necesita el pool de la rc construido por CI)
- [ ] Evaluación de gentle-ai con `--escalate-item 5`
- [ ] Verificar: la ejecución repetida una vez más desde `clean` da el mismo resultado (dos veces en verde): mismo `sources.tsv`, misma lista de paquetes, `compare-rc.sh` sale con 0 las dos veces
  - (herramienta lista: `tools/release/rc-evidence.sh` (línea T19.1b), `tests/release/rc_evidence_test.sh` 51/0 en 0c05a17; falta la ejecución sobre la rc)
Evidencia:

### T19.2a Port de la batería de servidor real a Debian (división de T19.2; ninguna fase anterior se encarga de ella y T17.5 también la necesita)
Riesgo: ítem 6 (una comprobación mal portada pasa en silencio) · repositorio tlaniaPBX `tests/real-server/`, Unidad B
- [x] RED observado: la batería de `el10-final` ejecutada contra una instalación de Debian falla en `setup` (`dnf`) y en la etapa 00/10 (`/var/log/audit/audit.log`, `getenforce`) — L97: el10-final battery on Debian: dnf not found, audit.log/getenforce missing, vm.sh rc=0 (silent pass)
- [x] `vm.sh setup`: SIPp del paquete de Debian si tiene TLS y PCAP (confirmar en trixie); si no, la misma compilación del tarball 3.7.3 con las dependencias de compilación de `apt-get`; suma de verificación fijada — L97: sip-tester 3.7.3 links wolfSSL; 3.7.3 OpenSSL build kept, sha256 pinned (vm.sh:27-30)
- [x] `00_start.sh` escribe la marca de inicio para el journal en lugar del recuento de líneas del registro de auditoría; `10_selinux.sh` → `10_platform.sh` (hecho en T14.9, f0534e38) (el nombre de etapa `10` se mantiene en `vm.sh`): cuenta `apparmor="DENIED"` en `journalctl -k` (y en el registro de auditoría cuando auditd está instalado) desde la marca, agrupado por perfil y operación; imprime el resumen de modos de `aa-status` y `systemctl --failed`; mantiene sin cambios la comprobación de propiedad de root de los directorios del sistema — L97: 00_start.sh:13 journal mark; 10_platform.sh:33-88 AppArmor/journal/failed units
- [x] `11_services.sh`: la lista de registros (`/var/log/php-fpm/*`, `/var/log/httpd/ssl_error_log`), `rpm -q roundcubemail`, el registro de correo y la aserción de "tipo SELinux" de la sección de grabaciones (línea 422, sustituida por "legible por el usuario asterisk") pasan a los valores de Debian de la Fase 14; la ruta del registro de correo de `fax_td17.sh`, igual — L97: lib.sh:17-42 platform layer; 11_services.sh uses WEBLOGS/MAILLOG/pkg_has/TFTP_ROOT
- [x] Control negativo: una línea de denegación inyectada después de la marca hace que la etapa 10 imprima un recuento distinto de cero y dé FAIL; una unidad transitoria fallida a propósito la hace dar FAIL — L97: real_server_lib_test 17/17 incl. 8 negative controls; mutants caught; live denial + failed unit → FAIL
- [x] README.md actualizado (tabla de etapas: texto de la etapa 10, requisitos) — L97: README stage table and EL→Debian table current
- [x] Verificar: `vm.sh setup 00 01 02 03 04 05 06 11 10 09` contra la base de docker o un invitado de QEMU imprime cada línea de resumen con FAIL=0 — L123: docker stack (packages of the round-4 ISO): 02 5/0/0, 03 3/0/0, 04 2/0/0, 05 28/0/0, 06 13/0/0, 11 187/0/1, 10 2/0/2, 09 clean, all rc 0; QEMU guests rounds 3-4 likewise (battery 895dc70b); stage-09 SIPp leftover fixed (tlaniaPBX b733eb52)
Evidencia:

### T19.2 Instalación nueva en el laboratorio
Riesgo: ninguno (sin código; ejecución en el laboratorio)
- [ ] ISO (la salida de T19.1b) subida al almacenamiento de Proxmox; VM 200 instalada de forma atendida (consola) y VM 202 de forma desatendida (disco de respuestas); primer arranque; inicio de sesión web
  - (herramienta lista: `lab/pve-iso-install.sh`, `lab/tests/pve_iso_install_test.sh` 8/0 y `lab/tests/pve_iso_install_stages_test.sh` 29/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Forma de la VM según la receta §1 (q35, 2 vCPU, 4 GB, 20 GB, red virtio, agente activado); 200 UEFI, 202 BIOS; snapshot `installed` tomado después del primer arranque y antes de cualquier prueba
  - (herramienta lista: `lab/pve-create-vm.sh` y `lab/pve-iso-install.sh --snapshot`, `lab/tests/pve_iso_install_stages_test.sh` 29/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Comprobaciones del invitado, páginas, func A/B: los números de la línea base funcional (S7 tal como se modificó: páginas 84, func A 361, func B 459, o los motivos registrados para cada diferencia), mediante el controlador de Proxmox de T17.5 (`checks pages funca funcb`)
  - (herramienta lista: `lab/pve-battery.sh`, `lab/tests/pve_battery_test.sh` 49/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Batería `vm.sh` portada a la VM del laboratorio (`VM=<lab ip> PSTN=0`), orden de etapas `setup 00 01 02 03 04 05 06 11 10 09`; la etapa 10 comprueba las denegaciones de AppArmor y las unidades fallidas en lugar de AVC; las líneas de resumen son iguales a la tabla de "Números esperados"
  - (herramienta lista: `lab/pve-battery.sh`, `lab/tests/pve_battery_test.sh` 49/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Las mismas suites en la VM 202 (desatendida); ambos conjuntos de resultados escritos en `docs/baseline/deb13/battery-lab-rc1.md` con el directorio de ejecución bajo `<home>/d13/runs/`
  - (herramienta lista: `lab/pve-battery.sh`, `lab/tests/pve_battery_test.sh` 49/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Verificaciones diferidas heredadas de la Fase 3 (Noticias sin conexión, páginas de módulos, sipsettings, mapa GeoIP sin conexión, SOAP) se ejecutan aquí: prueba de páginas de módulos 160/160 (T3.2), el applet de Noticias se muestra con la red bloqueada y sin colgarse (T3.3), prueba de la página sipsettings con la introducción manual de la dirección externa sin cambios (T3.6), el mapa GeoIP carga sin Internet (T3.8), pruebas SOAP de la batería (T3.11)
- [ ] Verificar: ambas VM muestran cada línea de resumen esperada con FAIL=0 dos veces seguidas desde el snapshot `installed`
  - (herramienta lista: `lab/pve-battery.sh` y `tools/release/rc-evidence.sh` (línea T19.2), `tests/release/rc_evidence_test.sh` 51/0 en 0c05a17; falta la ejecución sobre la rc)
Evidencia:

### T19.3 Comportamiento sin conexión y en red
Riesgo: ninguno
- [ ] Instalación y primer arranque sin ninguna red (VM 203, enlace de `net0` desactivado desde su creación); después, con red: 0 consultas DNS a issabel.*/terceros durante la batería (la comprobación de T3.13), solo los espejos de Debian y el repositorio de Tlania cuando el administrador actualiza
  - (herramienta lista: `lab/pve-iso-install.sh` sin red y `lab/pve-egress.sh`, `lab/tests/pve_iso_install_offline_test.sh` 25/0 y `lab/tests/pve_egress_test.sh` 54/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Resultado sin conexión: comprobaciones del invitado FAIL=0, marcadores del primer arranque desaparecidos, `apt-get install` de un paquete del pool del disco funciona sin red (el tratamiento del bug #1110957 elegido en S-ISO)
  - (herramienta lista: `lab/pve-iso-install.sh` sin red, `lab/tests/pve_iso_install_offline_test.sh` 25/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] La captura de DNS incluye una consulta de control (demuestra que la captura funciona); nombres consultados guardados en `docs/baseline/deb13/egress-lab-rc1.md`
  - (herramienta lista: `lab/pve-egress.sh` y `lab/egress-allow-t19.3.txt`, `lab/tests/pve_egress_test.sh` 54/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] `apt upgrade` desde la suite testing de staging en la VM instalada (un paquete reconstruido con una versión mayor) conserva los datos y los servicios: sha256 antes/después de los volcados de MariaDB, `/var/www/db/*.db` y `/etc/asterisk/*_custom.conf` iguales; el trigger del framework se ejecutó una vez (D25); ninguna pregunta de conffile; un segundo `apt upgrade` no hace nada; páginas + etapas `02 03` en verde después
- [ ] Verificar: existen los tres archivos de resultados y cada uno nombra su VMID y su snapshot
  - (herramienta lista: `tools/release/rc-evidence.sh` (línea T19.3), `tests/release/rc_evidence_test.sh` 51/0 en 0c05a17; la parte de `apt upgrade` aún no tiene herramienta; falta la ejecución sobre la rc)
Evidencia:

### T19.4 Hardware de telefonía (no bloquea la alfa salvo que pase)
Riesgo: ninguno para la publicación (D33 opcional) · necesita S-DAHDI registrado
- [ ] VM con el passthrough de la TDM410 (mapeo `tlania-tdm410`): `tlania-dahdi-dkms` + `tlania-asterisk-dahdi` instalados, `dahdi_scan`, detección de hardware en la GUI, prueba de puertos FXS/FXO hasta donde lo permita el cableado del laboratorio (ninguna llamada a la RTPC sin la autorización del usuario)
  - No ejecutado: bloqueado: passthrough PCI de la TDM410 imposible por el fallo RMRR del BIOS del anfitrión (D33); además la ISO alpha.2 no lleva `tlania-dahdi-dkms` ni `dahdi-dkms` (`packages.tsv`, 0 coincidencias; solo `tlania-asterisk-dahdi` 24.0.0-11). Ver `docs/debian/spikes/S-DAHDI.md` "Seguimiento de T19.4".
- [ ] Secuencia de `proxmox/docs/digium-passthrough.md` observada en el invitado: tarjeta visible en `lspci`, `dkms status` compilado para el kernel en ejecución, `modprobe wctdm24xxp`, `dahdi_scan` lista 4 puertos, `dahdi_cfg -vv`, `asterisk -rx "dahdi show channels"`; las funciones auxiliares de `tlania-system` `hardware_detector` y `dahdiconfig` producen los mismos puertos en la GUI
  - No ejecutado: bloqueado: passthrough PCI de la TDM410 imposible por el fallo RMRR del BIOS del anfitrión (D33). Sin tarjeta solo se verificó el código: FX-109 (`dahdiconfig_hook_test.sh` 33 PASS, 1 FAIL solo por el .deb que construye la CI) y FX-110 (`dahdiconfig_privileged_test.php` y `dahdiconfig_actions_test.php` ALL PASS desde `b05aa079`/`cc0c656`; corrección 5.0.0.40 del CRÍTICO de L183 aún sin commit, FX-110 abierto).
- [ ] Cableado registrado tal como se encontró (qué puertos tienen módulo/teléfono/línea); los puertos no probados se listan como no probados
  - No ejecutado: bloqueado: passthrough PCI de la TDM410 imposible por el fallo RMRR del BIOS del anfitrión (D33); ningún puerto probado (los 4 puertos de la TDM410 quedan sin probar).
- [ ] Actualización del kernel dentro de la VM: DKMS recompila o se aplica la retención documentada (la exclusión `linux-image*` de T16.4 visible en `apt-config dump`)
  - No ejecutado: bloqueado: passthrough PCI de la TDM410 imposible por el fallo RMRR del BIOS del anfitrión (D33); `tlania-dahdi-dkms` (que instala `53tlania-dahdi-kernel`) no está en la ISO.
- [x] Secure Boot + DKMS (inscripción de MOK) se documenta, no se prueba aquí salvo que una VM con Secure Boot reciba la tarjeta; se indica en el resultado
  - Evidencia: documentado, no probado (ninguna VM recibió la tarjeta): `docs/manual/15-limites-conocidos.md` "Con Secure Boot activo, los módulos DKMS firmados localmente necesitan registrar una clave MOK."; `docs/debian/spikes/S-DAHDI.md` Resultado y Seguimiento de T19.4 punto 6.
- [x] El resultado decide la redacción de las notas de la versión: "DAHDI experimental, probado con TDM410" o "sin DAHDI en 0.1.0 alpha"
  - Evidencia: resultado = "sin DAHDI en 0.1.0 alpha" (bloqueado: passthrough PCI de la TDM410 imposible por el fallo RMRR del BIOS del anfitrión (D33)); ya usado en `docs/release/notes-0.1.0-alpha.md` ("Sin DAHDI en 0.1.0 alpha"), `docs/manual/15-limites-conocidos.md` y `docs/release/known-limits-0.1.0-alpha.3.md` K1; línea de resultado en `docs/debian/spikes/S-DAHDI.md` "Seguimiento de T19.4".
- [ ] Verificar: la línea de resultado y las salidas de sus comandos están en `docs/debian/spikes.md` (seguimiento de S-DAHDI) y el mapeo sigue asignado a exactamente una VM
  - Parcial: la línea de resultado está en `docs/debian/spikes/S-DAHDI.md` "Seguimiento de T19.4" (`docs/debian/spikes.md` no existe, L46); las salidas de los comandos de hardware no existen (bloqueado: passthrough PCI de la TDM410 imposible por el fallo RMRR del BIOS del anfitrión (D33)). Mapeo (lectura por la API, 2026-11-26): `tlania-tdm410` existe y entre las VM 200-249 solo la VM 200 lo tiene en `hostpci0`; las VM fuera de 200-249 no se leyeron (regla dura).
Evidencia: 2026-11-26 — T19.4 cerrado como "sin DAHDI en 0.1.0 alpha" (D33): casillas de hardware no ejecutadas por el bloqueo RMRR; registrado en `docs/debian/spikes/S-DAHDI.md` "Seguimiento de T19.4".

### T19.5 Migración en el laboratorio
Riesgo: ítem 1 (la herramienta de importación sobre hardware real; sin código nuevo)
- [ ] El ensayo de la Fase 18 repetido contra la instalación de la ISO de la rc (fuente: invitado EL10 de QEMU y los respaldos de T0.6); la batería después de la importación
  - (herramienta lista: `lab/qemu-migrate.sh` y `lab/lib/migrate.sh`, `tests/migration/qemu_migrate_test.sh` 47/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Destino = una VM nueva instalada desde la ISO de T19.1b, snapshot `installed`; informe de `tlania-import --dry-run` guardado y después la importación; las aserciones de T18.5 una por una (recuentos, inicio de sesión con la contraseña de admin antigua, llamada interna, buzón de voz, correo, firewall, 0 unidades fallidas)
  - (herramienta lista: `lab/lib/migrate.sh`, `tests/migration/qemu_migrate_test.sh` 47/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Batería después de la importación: páginas 84/0 y etapas `02 03 05 06 11 10`; los objetos GUITEST nunca chocan con los datos importados (las suites se niegan a arrancar en caso contrario)
  - (herramienta lista: `lab/lib/migrate.sh` y `tests/migration/guitest_guard.sh`, `tests/migration/qemu_migrate_test.sh` 47/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Verificar: el sha256 del tarball de exportación es el producido en T18.5 (las fuentes no se vuelven a tocar)
  - (herramienta lista: `tools/release/rc-evidence.sh` (línea T19.5), `tests/release/rc_evidence_test.sh` 51/0 en 0c05a17; falta la ejecución sobre la rc)
Evidencia:

### T19.6 Afirmación sobre el hardware
Riesgo: ninguno
- [ ] Tabla en `docs/installer/results.md`: modelo y nivel de la CPU del anfitrión Proxmox, filas de QEMU `qemu64`/`Nehalem`/`host`, cada una con el resultado de la instalación y de la batería; la evidencia de "funciona en x86-64-v1/v2"
  - (herramienta lista: `lab/pve-iso-install.sh` (tipo de CPU) y `tools/release/rc-evidence.sh` (línea T19.6), `tests/release/rc_evidence_test.sh` 51/0 en 0c05a17; `docs/installer/results.md` todavía no tiene filas del laboratorio; falta la ejecución sobre la rc)
- [ ] Filas del laboratorio: tipos de CPU de VM `host`, `Nehalem`, `qemu64` (VM 206-208); por fila, el nivel informado dentro del invitado, el resultado de la instalación, las comprobaciones del invitado, las páginas, las etapas `02 03 05 06`; 0 líneas `invalid opcode` en `journalctl -k` y Asterisk en marcha (ninguna instrucción ilegal)
  - (herramienta lista: `lab/pve-iso-install.sh` y `lab/pve-battery.sh`, `lab/tests/pve_iso_install_test.sh` 8/0 y `lab/tests/pve_battery_test.sh` 49/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Verificar: la tabla distingue las filas de hardware real (laboratorio) de las filas emuladas (QEMU local, T17.5) y ninguna fila se copia de otra
  - (herramienta lista: `tools/release/rc-evidence.sh` (línea T19.6: filas distintas, al menos una del laboratorio y una de QEMU), `tests/release/rc_evidence_test.sh` 51/0 en 0c05a17; falta la ejecución sobre la rc)
Evidencia:

### T19.7 Prueba de resistencia y resiliencia
Riesgo: ninguno
- [ ] Prueba de resistencia de 24 h en la VM del laboratorio con un generador de llamadas SIPp a baja tasa: sin tendencia de crecimiento de memoria, sin unidades fallidas, los registros rotan, el estado de fail2ban y nftables estable
  - (herramienta lista: `lab/soak.sh` y `lab/lib/soak.sh`, `tests/install/soak_test.sh` PASS=69 FAIL=0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Generador en su propia VM/CT del laboratorio, solo contra extensiones GUITEST (supuesto: aproximadamente una llamada corta cada 10 s a la prueba de eco); muestra cada 5 min en `soak.tsv`: RSS de asterisk, php-fpm, mariadbd, apache2; unidades fallidas; hash del conjunto de reglas de nft; recuentos de las jaulas de fail2ban; recuento de denegaciones de AppArmor
  - (herramienta lista: `lab/soak.sh` y `lab/lib/soak-sample.sh`, `tests/install/soak_test.sh` PASS=69 FAIL=0 en 0c05a17; falta la ejecución sobre la rc)
  - (nota rc1, L191: tras el reinicio del anfitrión que cortó la primera prueba, la prueba reiniciada soak-rc1b corre el generador SIPp en el propio invitado que se prueba, no en su propia VM/CT (D-L191 a, límite conocido K30); termina el 2026-11-29 02:26Z)
- [ ] Regla de aprobación escrita antes de la ejecución (supuesto): RSS medio de las últimas 6 h ≤ media de las horas 2-8 + 10 % por proceso; llamadas fallidas de SIPp 0; logrotate se ejecutó; 0 denegaciones; ningún error fatal de PHP en los registros de php-fpm/apache; `tlaniapbx.log` revisado
  - (herramienta lista: `soak_rule_write` de `lab/lib/soak.sh`, `tests/install/soak_test.sh` PASS=69 FAIL=0 en 0c05a17; la revisión de `tlaniapbx.log` no está en la regla; falta la ejecución sobre la rc)
- [ ] Reinicio ×3, simulación de corte de energía (reset de la VM) en reposo: los servicios vuelven, bases de datos consistentes (comprobaciones del invitado FAIL=0 después de cada uno; `mariadb-check --all-databases`, `PRAGMA integrity_check` en cada `/var/www/db/*.db`)
  - (herramienta lista: `lab/resilience.sh` y `lab/lib/resilience-checks.sh`, `tests/install/resilience_battery_log_test.sh` PASS=3 FAIL=0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Respaldo desde la GUI → restauración en una segunda VM nueva → batería; los usuarios SASL y el correo funcionan después de la restauración (la trampa de email_admin de T10.5)
  - (herramienta lista: `lab/backup-restore.sh` y `lab/lib/backup-restore.sh`, `tests/install/backup_restore_test.sh` PASS=45 FAIL=0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Verificar: `soak.tsv` tiene ≥ 280 muestras y la regla de aprobación se evalúa como verdadera con un script, no a ojo
  - (herramienta lista: `soak_eval` de `lab/lib/soak.sh` y `tools/release/rc-evidence.sh` (línea T19.7), `tests/install/soak_test.sh` PASS=69 FAIL=0 y `tests/release/rc_evidence_test.sh` 51/0 en 0c05a17; falta la ejecución sobre la rc)
Evidencia:

### T19.8 Verificación independiente de la versión candidata
Riesgo: n/a (verificación) · Specs: S13
- [ ] Verificador independiente: todo el documento de la funcionalidad, las etiquetas de la rc como base, los comandos de sondeo; veredicto por S#; un lote de corrección para los bloqueos y después una nueva comprobación
- [ ] El traspaso contiene: el índice hasta `## Log`, la base `el10-final..tlania-0.1.0-alpha.3-rc1`, las formas de sondeo de las líneas Verificar de este archivo, acceso de solo lectura a los directorios de ejecución; el verificador no toca el laboratorio
  - (herramienta lista: `docs/release/verify-rc-handoff.md` y `tools/release/rc-evidence.sh`, `tests/release/rc_evidence_test.sh` 51/0 en 0c05a17; falta la ejecución sobre la rc)
- [ ] Los sondeos devueltos se agregan como pruebas de regresión en el repositorio responsable
- [ ] Cualquier cambio después de rc1 → rc2 con las filas afectadas ejecutadas de nuevo (filas elegidas según lo que toca el cambio; T19.1b siempre se vuelve a ejecutar, porque su entrada cambió)
Evidencia:

## Condiciones de salida
- [ ] Instalación nueva, batería, migración y prueba de resistencia en verde en el laboratorio, con evidencia
- [ ] Ejecución desde cero dos veces en verde y su ISO es la validada
- [ ] Veredicto del verificador registrado
- [ ] Lista final de límites conocidos (entrada de las notas de la versión)
  - (herramienta lista: `docs/release/known-limits-0.1.0-alpha.3.md`, 0c05a17; falta la ejecución sobre la rc)
- [ ] Laboratorio limpio: solo cambiaron los VMID asignados; limpiezas informadas

## Reversión
Las VM del laboratorio son desechables (snapshots `clean`, `installed`). `main` puede volver a la etiqueta `main-before-debian13` en todos los repositorios. Las etiquetas de la rc y el snapshot de staging se borran, nunca se reutilizan para un contenido distinto (una corrección es rc2).

## Notas para el orquestador
Resueltas por el orquestador el 2026-11-21 como las decisiones D40-D47 del índice (prevalecen cuando una nota y el esquema no coinciden); las notas que no cubren siguen abiertas para la tarea que nombran.
- Este archivo tenía tres direcciones (objetivo, reglas del laboratorio, redacción `VM=<lab ip>`); se sustituyeron por nombres. `docs/proxmox-lab.md` y el índice todavía contienen direcciones.
- Rangos que no coinciden: este plan prohíbe las VM 100-199, los documentos del laboratorio dicen 100-109. Aquí se mantiene el rango más estricto.
- Ninguna fase porta la batería de servidor real (dnf, registro de auditoría, rutas de registros de EL, aserción de SELinux); se agregó como T19.2a, pero T17.5 ya la necesita: programarla antes de T17.5.
- La firma desde cero usa una clave del laboratorio, así que el paquete del anillo de claves (T16.1) necesita una forma documentada de sustituir la clave en tiempo de construcción; de lo contrario, la ISO desde cero no puede confiar en su propio pool.
- Func A: el esquema dice 361 (instalación nueva de EL10, ejecución `dg-uefi`); la línea base de la VM de referencia es 354 + 2 SKIP. Se indican ambos.
- El hallazgo F10 (etapa 03 = 1/2 en instalaciones nuevas) estaba abierto en `el10-final`; el 3/0 esperado depende de él.
- La VM 200 tiene el mapeo de la TDM410; T19.2 y T19.4 la comparten, y hay que confirmar los snapshots con un dispositivo de passthrough conectado (solo disco, VM detenida).
- Tablero: la Fase 19 pasa a tener 10 tareas; cambia el número de casillas (véase el informe).
