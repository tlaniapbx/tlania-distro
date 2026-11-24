# Creación desde cero en el laboratorio (T19.1b, S15)

"Desde cero" (A5) = Debian 13 limpio → paquetes desde git → repositorio firmado → ISO → instalación →
batería, sin ningún artefacto de la máquina de desarrollo. Las reglas duras del laboratorio están en
`docs/proxmox-lab.md` y en `odd/tasks/tlania-debian13/phase-19-validation.md`; este documento solo
describe los scripts.

## Piezas

| Archivo | Dónde corre | Qué hace |
|---|---|---|
| `lab/lib/pve.sh` | máquina de desarrollo | Funciones del API de Proxmox con guarda: `lab_vmid_ok` (solo 200-249, imprime el valor rechazado), `lab_api METHOD PATH`, `lab_task_wait UPID` (UPID en bruto), `lab_guest_addr VMID` (deja la dirección en `LAB_GUEST_ADDR`, nunca la imprime), `lab_vm_rollback`, `lab_vm_start`, `lab_guest_agent_wait`, `lab_require_tag`, `lab_iso_upload`. `lab_api` solo hace las llamadas de su lista permitida (config, status/current, status/start, snapshot/<nombre>/rollback, agent/ping, agent/network-get-interfaces, tasks/<UPID>/status y la subida de la ISO con sus cuatro campos exactos); cualquier otra ruta, método, cadena de consulta o argumento de curl (`-d`, `-K`, `-H`, otra URL) se rechaza antes de leer `pve.env`, y el VMID o el UPID de la ruta pasa por `lab_vmid_ok`. El token solo viaja por un descriptor de archivo (`-H @<(pve_auth_header)`). |
| `lab/run-from-zero.sh` | máquina de desarrollo | Solo orquesta: guarda → reversión de la VM 220 a `clean` y arranque → agente → por SSH, `git clone --branch <tag>` de tlania-distro y `lab/from-zero.sh` → resultados (`run.tar`) → con `--upload-iso`, la ISO al almacenamiento de ISO con el sha256 comprobado por Proxmox después de la transferencia. `run-timings.tsv` con los pasos. |
| `lab/from-zero.sh` | constructor (root) | Las nueve etapas: `preflight bootstrap clone fetch build repo seam iso report`. `--dry-run` las lista; `--from-stage N` es solo para depurar y deja la ejecución `partial` (no es evidencia). |
| `lab/lib/from-zero-stages.sh` | constructor | Cuerpo de las etapas; cada paso de construcción es un script existente: TOOLCHAIN de `lab/bootstrap-builder.sh`, `sources/get-orig.sh`, `verify_netinst` de `iso/lib/iso-build.sh`, `.github/ci/deb13.sh`, `repo/collect.sh`, `repo/publish.sh`, `iso/build-iso.sh`. |
| `lab/qemu-builder.sh` | máquina de desarrollo | El constructor como invitado QEMU local (L163: QEMU sustituye al laboratorio Proxmox en la fase 19). `create`: `verify_netinst` del netinst oficial (firma de la clave de CD de Debian fijada), instalación con el `vmlinuz`/`initrd.gz` del propio netinst y `url=` al preseed servido por esta máquina (md5 fijado; el método de la base QEMU de netinstall, L108/FX-10), preseed `lab/preseed/trixie-minimal.cfg` + `lab-late.sh` sin ninguna clave SSH; el disco nunca arrancado queda como snapshot `clean` (`qemu-img snapshot -c clean`) con sus variables UEFI. `revert` (`qemu-img snapshot -a clean`), `start` (clave ed25519 nueva por ejecución entregada a systemd como credencial `ssh.authorized_keys.root` por SMBIOS tipo 11; espera SSH y el reloj NTP), `ssh`, `stop`, `status`. Nombre QEMU `tlania-fz-builder`, KVM, red de usuario con SSH solo en 127.0.0.1; se niega si ya corren 2 invitados `tlania-*`. |
| `lab/run-from-zero-qemu.sh` | máquina de desarrollo | El equivalente de `run-from-zero.sh` contra ese constructor: clon de la etiqueta aquí (`--repo`, comprobado que HEAD es la etiqueta) → `revert` + `start` → por SSH, solo ese clon (flujo tar) y su `lab/from-zero.sh` → resultados → (`--fetch-iso`) ISO comprobada contra `lab-only-SHA256SUMS` → `stop` (también tras un fallo). `--to-stage N` para después de la etapa N (las siguientes se sustituyen, por la costura `TLANIA_FZ_STAGES`, por una parada que no ejecuta nada; `run.status` = `partial (to-stage N)`, no es evidencia). La guarda de VMID de la ruta Proxmox no cambia. |
| `lab/egress-allow.txt` | constructor | Nombres DNS permitidos; la etapa 9 falla con cualquier otro. |
| `lab/compare-rc.sh` | cualquier Debian | Compara los `.deb` de la ejecución desde cero con los de la rc de CI: nombres y versiones iguales; cada diferencia de sha256 debe estar explicada en `docs/release/from-zero-rc1.md` (línea `- \`paquete\``). |

## Uso

```bash
lab/run-from-zero.sh --tag tlania-0.1.0-alpha.1-rc1 --dry-run            # plan, sin red
printf '%s\n' "$GITHUB_API_KEY" |
  lab/run-from-zero.sh --tag tlania-0.1.0-alpha.1-rc1 --token-stdin --upload-iso
lab/compare-rc.sh <dir-desde-cero> <dir-rc> docs/release/from-zero-rc1.md

# constructor QEMU local (fase 19, L163)
lab/qemu-builder.sh create --netinst <dl>/debian-13.8.0-amd64-netinst.iso \
  --cd-keyring <clave-cd-debian.gpg>                                    # una vez, ~5 min
lab/run-from-zero-qemu.sh --tag tlania-0.1.0-alpha.1-rc1 --dry-run      # plan
lab/run-from-zero-qemu.sh --tag <tag> --repo <clon-local> --to-stage 2  # prueba del camino
printf '%s\n' "$GITHUB_API_KEY" |
  lab/run-from-zero-qemu.sh --tag tlania-0.1.0-alpha.1-rc1 --token-stdin --fetch-iso
```

El constructor QEMU vive en `~/tlania-lab/fz-qemu` (`TLANIA_FZ_QEMU_DIR`; nunca dentro de un
repositorio): `builder.qcow2` de 200G disperso con el snapshot `clean`, `clean-vars.fd`,
`builder.method`, `run/` (pidfile, clave por ejecución, consola). Por defecto 8 vCPU y 16 GiB
(`TLANIA_FZ_QEMU_SMP`, `TLANIA_FZ_QEMU_MEM`). Los resultados van a
`~/tlania-lab/from-zero-qemu/<sello>-<tag>/`.

Entradas que debe existir antes de la ejecución real: `lab/rc-commits.tsv` (T19.1: repositorio,
etiqueta, commit; debe nombrar cada repositorio de `repo/components.list`) y la VM 220 con la etiqueta
`tlania-test` y el snapshot `clean`, alcanzable con la clave de `lab-guests.env`.

## Resultados (en `/srv/tlania-from-zero/run` del constructor, copiados a `~/tlania-lab/from-zero/<sello>-<tag>/`)

`from-zero.log`, `timings.tsv` (`stage<TAB>seconds`), `run.status` (`complete`, `partial` o
`failed <N> <etapa>`), `sources.tsv`, `build-env.txt`, `cpu-levels.txt`, `build/<repo>.log`,
`iso/` (ISO `-lab-only-`, `lab-only-SHA256SUMS`, `lab-only-packages.tsv`, `LAB-ONLY.txt`), `dns-names.txt`. Una etapa fallida sale con 1, nombra la
etapa y conserva todo.

## Límites conocidos

- La etapa 8 firma la ISO con la clave desechable de la etapa 6 mediante `iso/build-iso.sh --lab-key
  "$FZ_RUN/lab-keyring.pgp"` (ver `docs/installer/README.md`, "Lab-only ISO"): la subclave de
  publicación (`TLANIA_SUBKEY`) y la huella del anillo de claves siguen fijadas para cualquier otra
  construcción. `build-iso.sh` acepta el anillo solo si ninguna de sus claves o subclaves es una de
  publicación fijada (por huella ni por keygrip, contra `iso/lib/tlania-archive-keyring.pgp`), cada uid dice `LAB ONLY` con una sola dirección, en `.invalid`, caduca en 31
  días o menos y tiene una única subclave de firma; lo rechaza si `GITHUB_ACTIONS` está definida o
  `CI=true`. La ISO resultante es `tlania-<versión>-lab-only-amd64.iso`, volumen
  `TLANIA-LAB-ONLY-AMD64`, con `/LAB-ONLY.txt`; en `iso/` de los resultados las salidas llevan nombres
  propios (`lab-only-SHA256SUMS`, `lab-only-SHA256SUMS.asc`, `lab-only-packages.tsv`,
  `lab-only-SOURCES.md`, `lab-only-build.log`, `LAB-ONLY.txt`), nunca los de publicación, y
  `run-from-zero.sh --upload-iso` solo sube una `tlania-*-lab-only-amd64.iso` comprobada contra
  `lab-only-SHA256SUMS`. No se publica ni sale del laboratorio. La etapa 1 (preflight) y la etapa 8 se detienen con un mensaje explícito si
  el `build-iso.sh` clonado no tiene `--lab-key` (`fz_iso_key_ok`).
- El paquete `tlania-archive-keyring` del repositorio desde cero contiene la clave real, no la del
  laboratorio: va en el pool de la ISO, pero el anillo del disco (`/tlania/tlania-archive-keyring.pgp`,
  el que usa el instalador para los pools) es el del laboratorio.
- `run-from-zero.sh` apaga xtrace para todo el script (`bash -x` no muestra el token ni la dirección) y
  sustituye la dirección del invitado por `<guest>` en los errores de ssh.
- En QEMU, `-cpu host` (KVM): `cpu-levels.txt` refleja la CPU de esta máquina, no la de un
  servidor del laboratorio. La fila de CPU de hardware real queda como límite conocido (L163).
- Las pruebas (`lab/tests/*_test.sh`) usan `curl`/`ssh`/`qm` falsos y no contactan ningún anfitrión;
  `compare_rc_test.sh` necesita `dpkg-deb` y las pruebas del API necesitan `jq`.
