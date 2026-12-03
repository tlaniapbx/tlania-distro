# DAHDI: dahdi-dkms sobre el kernel de trixie con la TDM410

## Estado
**Hecho el 2026-11-21** (bloqueado en parte por el hardware del laboratorio, ver Resultado).
Compilación DKMS sobre el kernel 6.12, carga de `wctdm24xxp` y estado de Secure Boot respondidos
en la VM 202; el escaneo de los 4 puertos no pudo ejecutarse porque el firmware del host bloquea
la asignación de la tarjeta por VFIO (RMRR). La decisión de mantener DAHDI como opcional queda confirmada con una salvedad para la validación con hardware real. La VM 202
se destruyó en la misma sesión (16:56); la VM 200 nunca salió de `stopped`.

## Pregunta
¿Compila el `dahdi-dkms` de trixie sobre el kernel 6.12, carga `wctdm24xxp` y ve los cuatro
puertos, y cuál es el estado de Secure Boot?

## Método

Se ejecutó la lista exacta de comandos de esta prueba el 2026-11-21 (VM 202 `tl13-dahdi202`, creada
con `lab/pve-create-vm.sh 202 --name tl13-dahdi202`, ISO preseed desatendida
`<lab-host>:iso/tlania-lab-debian-13.8.0-amd64-netinst-preseed.iso`, mismo camino de instalación
que la VM 201; instalación lista en ~480 s, snapshot `clean`). Precondición comprobada primero: VM 200 `stopped`.

```bash
lab/pve-guest.sh 200 --force-owned status          # ownership tag check fails on 200 (tags
                                                   # 'test;tlania', pre-tag guest); state verified
                                                   # read-only through the API: stopped
lab/pve-create-vm.sh 202 --name tl13-dahdi202
. lab/lib.sh; lab_init
lab/pve-guest.sh 202 --force-owned shutdown
lab_api_data PUT "/nodes/$LAB_NODE/qemu/202/config" --data-urlencode "hostpci0=mapping=tlania-tdm410,pcie=1"
lab/pve-guest.sh 202 --force-owned start           # FAILED — see Result 3
lab_api_data PUT "/nodes/$LAB_NODE/qemu/202/config" --data-urlencode "delete=hostpci0"
lab/pve-guest.sh 202 --force-owned start           # boots without the card; steps below in the guest
# in the guest (lab/pve-guest.sh 202 --force-owned exec):
#   mokutil --sb-state; lspci -nn
#   apt-get install -y linux-headers-amd64 dahdi-dkms dahdi; dkms status
#   tail /var/lib/dkms/dahdi/3.1.0+git20230717/6.12.117+deb13-amd64/x86_64/log/make.log
#   modprobe wctdm24xxp; lsmod | grep -E 'wctdm|dahdi'; dahdi_hardware; dahdi_scan
lab/pve-guest.sh 202 --force-owned destroy         # done 16:56; VM 200 verified stopped after
```

## Salida observada

1. **Kernel / paquetes**: kernel del invitado `6.12.117+deb13-amd64`; `dahdi-dkms` y `dahdi-linux`
   `1:3.1.0+git20230717~dfsg-10.1`, `dahdi` `1:3.1.0-2.1`, `linux-headers-amd64` `6.12.117-1`
   (compilación con GCC 14, traído por apt). La nota del paquete de Debian "patch for 6.11 only" no
   se cumplió para 6.12.117: el paquete compila tal como se entrega.
2. **Compilación DKMS**: `dkms status` → `dahdi/3.1.0+git20230717, 6.12.117+deb13-amd64, x86_64: installed`.
   Final de `make.log`: `MODPOST ... Module.symvers` … `# exit code: 0`, tiempo transcurrido 4m54s.
   Módulos instalados en `/lib/modules/6.12.117+deb13-amd64/updates/dkms/` (incluidos `wctdm24xxp`,
   `dahdi_voicebus`, `oct612x` y los canceladores de eco oslec).
3. **El paso de la tarjeta FALLÓ en el host** (arranque con `hostpci0=mapping=tlania-tdm410,pcie=1`):
   la operación `qmstart` de Proxmox falló: `kvm: -device vfio-pci,host=0000:25:04.0,...: vfio 0000:25:04.0:
   failed to setup container for group 19: Failed to set group container: Invalid argument`.
   dmesg del host (kernel `7.0.14-20-pve`, tarjeta asociada a `vfio-pci`, grupo 19):
   `vfio-pci 0000:25:04.0: Firmware has requested this device have a 1:1 IOMMU mapping,
   rejecting configuring the device without a 1:1 mapping. Contact your platform vendor.`
   El BIOS de HP declara RMRR que cubren la tarjeta (y `DMAR: [Firmware Bug]: Your BIOS is broken;
   bad RMRR` para una región). No hay salida en tiempo de ejecución: `vfio_iommu_type1` solo expone
   `allow_unsafe_interrupts`, `disable_hugepages`, `dma_entry_limit`; el rechazo está en la ruta de
   asignación de intel-iommu, terreno de la línea de comandos del kernel o del BIOS. Esto significa
   que el mapeo de la VM 200 tampoco ha llegado a arrancar nunca con la tarjeta. Corregirlo exige un
   parche del kernel del host (ignorar RMRR), una sustitución de la tabla ACPI DMAR o un cambio de
   BIOS/host, todo fuera del alcance de esta prueba (reiniciar afectaría a los invitados en marcha
   201/211/220). No se hizo ningún intento de ese tipo.
4. **Secure Boot / MOK**: `mokutil --sb-state` → `SecureBoot disabled` / `Platform is in Setup
   Mode` (OVMF, `pre-enrolled-keys=0`, porque `lab/pve-create-vm.sh` crea los invitados sin
   `--secure-boot`). El módulo DKMS sin firmar carga sin ningún registro de MOK.
5. **Carga del módulo (sin hardware)**: `modprobe wctdm24xxp` rc=0; `lsmod` muestra
   `wctdm24xxp 139264 0`, `dahdi_voicebus 90112 1 wctdm24xxp`, `dahdi 286720 2 wctdm24xxp,dahdi_voicebus`.
   `dahdi_hardware` y `dahdi_scan` no imprimen nada (rc=0): correcto, no hay tarjeta en el invitado,
   así que no se pudo observar los cuatro puertos. Ni `dahdi_cfg`, ni Asterisk, ni llamadas de ningún tipo.

## Resultado
- **El `dahdi-dkms` 3.1.0 de trixie compila e instala sobre 6.12.117 con GCC 14**: sí (exit 0). La
  alternativa de usar una instantánea de upstream para el *paquete* no hace falta para la compilación.
- **`wctdm24xxp` carga**: sí, sin errores, con Secure Boot desactivado y sin MOK.
- **Cuatro puertos visibles**: **sin respuesta**; la TDM410 no puede asignarse a ninguna VM de este
  host hasta resolver el problema de RMRR (firmware/kernel del host, no un problema de Debian/DAHDI).
- **Estado de Secure Boot**: desactivado / Setup Mode en el laboratorio; por tanto, el registro de
  MOK no forma parte del camino del laboratorio. En hardware real con SB activado, los módulos DKMS
  firmados localmente necesitan MOK (o una clave de firma de la distribución): decisión de
  empaquetado, registrada como pendiente de producto.

## Decisión
**Decisión confirmada (DAHDI sigue siendo opcional, experimental y no bloqueante; `tlania-dahdi-dkms`
puede basarse en el paquete 3.1.0 de trixie en lugar de una instantánea fijada de upstream, porque
el paquete compila sobre 6.12 tal como se entrega), con un cambio en los hechos**: la TDM410 del
laboratorio *no se puede usar por ahora* como hardware de validación; el paso PCI de la
tarjeta está bloqueado por el fallo de RMRR/firmware del BIOS del host, así que la validación de
hardware necesita la corrección del host (parche del kernel para ignorar RMRR / sustitución de DMAR /
BIOS) o una máquina distinta. Esto no debilita la decisión (DAHDI sigue sin ser bloqueante); traslada la
prueba de hardware a una dependencia que debe resolverse antes de intentarla.

## Pendientes
- Si el paquete de trixie no compila: `dahdi-linux` de upstream (git master), registrar el commit.
  (No se activó: el paquete compila sobre 6.12.117.)
- **Bloqueo de la validación con hardware (nuevo)**: decidir el camino de la TDM410: parche del kernel para ignorar RMRR
  en el host PVE, sustitución DMAR/ACPI, actualización del BIOS o un host distinto; hasta entonces
  ninguna VM del laboratorio puede ver la tarjeta.
- Historia de MOK para hardware real con Secure Boot activado (firma de módulos DKMS / guía de
  registro para `tlania-dahdi-dkms`): pendiente de empaquetado.

## Estado del laboratorio después de la prueba
VM 202 destruida a las 16:56 (`lab/pve-guest.sh 202 --force-owned destroy`, rc=0, discos purgados);
VM 200 verificada `stopped` después; VMs 201/211/220 y CT 210 sin tocar; el mapeo
`tlania-tdm410` y el `hostpci0` de la VM 200 sin cambios.

## Seguimiento de la validación con hardware (2026-11-26)
Este seguimiento se registra en este documento porque cada prueba de viabilidad vive en
`docs/debian/spikes/<nombre>.md`.

**Resultado: "sin DAHDI en 0.1.0 alpha".** Las comprobaciones de hardware no se
ejecutaron: bloqueado: el passthrough PCI de la TDM410 es imposible por el fallo RMRR del BIOS del
anfitrión. La redacción ya es la usada en `docs/release/notes-0.1.0-alpha.md` ("Sin DAHDI en
0.1.0 alpha"), `docs/manual/15-limites-conocidos.md` ("Sin DAHDI en 0.1.0 alpha") y
`docs/release/known-limits-0.1.0-alpha.3.md` (límite sobre DAHDI).

Evidencia:
1. **Bloqueo (fuente)**: la Salida observada 3 de esta prueba (2026-11-21): `qmstart` con
   `hostpci0=mapping=tlania-tdm410,pcie=1` falla con `failed to setup container for group 19`, y el
   dmesg del anfitrión dice `Firmware has requested this device have a 1:1 IOMMU mapping, rejecting
   configuring the device without a 1:1 mapping`. No hay registro de ningún cambio en el anfitrión desde entonces
   (ningún parche ignore-RMRR, sustitución de DMAR ni cambio de BIOS está registrado).
   Recetas de referencia: `~/github/proxmox/docs/digium-passthrough.md`.
2. **Mapeo `tlania-tdm410` (lectura por la API, 2026-11-26)**: arranque de sesión con
   `lab/lib.sh` `lab_init` (API Proxmox VE 9.2.21); guardia negativa observada:
   `lab_require_vmid` rechaza `199`, `250`, `100`, `9000`, `''` y `20x` (rc=1 e imprime el valor).
   `GET /cluster/mapping/pci` → un único mapeo `tlania-tdm410`, dispositivo `0000:25:04.0`,
   `id=d161:8005`, grupo IOMMU 19. Configuración leída solo de las VM 200-249 (cada VMID pasó
   `lab_require_vmid` antes de leerse): 200, 201, 202, 206, 207, 220, 240-244; solo la VM 200
   (`tlania-test-01`) tiene `hostpci0=mapping=tlania-tdm410,pcie=1`; ninguna otra tiene `hostpci*`;
   todas `stopped`. Las 9 VM fuera de 200-249 no se leyeron (regla dura), así que "una sola VM" se
   comprueba dentro del rango permitido (200-249). No se comprobó por SSH si hay módulos DAHDI cargados en el
   anfitrión (fuera de esta lectura por la API).
3. **Propiedad de la configuración DAHDI (corrección de permisos)**: `tlaniapbx` 2.12.0.35 (`bb23e9d8`, el motor ya
   no entrega `/etc/dahdi` ni `/etc/wanpipe` al usuario web) y 2.12.0.36 (`a209b9a2`, el postinst los
   devuelve a root salvo `system.conf`). `framework/tests/dahdiconfig_hook_test.sh` desde el commit
   `b05aa079` (con `tlania-config_helpers` al lado): 33 PASS, 1 FAIL — la única aserción fallida es
   `deb: built package readable` (`TLANIA_DEB_DIR is not set`), que necesita el .deb construido por
   la CI; no se construyó aquí.
4. **Camino del helper root (corrección de la página DAHDI)**: `tlaniapbx` 2.12.0.37 (`b05aa079`, la página DAHDI usa
   `tlania-helper dahdiconfig`) y `tlania-system` 5.0.0.39 (`cc0c656`, acciones `--genconf`,
   `--write-modules`, `--write-modprobe`, `--write-wanpipe` validadas). Pruebas desde esos commits:
   `php tests/dahdiconfig_privileged_test.php` (tlaniaPBX) → `ALL PASS`;
   `php tests/dahdiconfig_actions_test.php` (tlania-system) → `ALL PASS`. Abierto: la revisión de
   5.0.0.39 encontró un defecto crítico (`--write-modules` podía perder un módulo e informar éxito);
   la corrección 5.0.0.40 está en curso y sin commit, y esta corrección sigue abierta en el registro de correcciones.
5. **La ISO no lleva controlador DAHDI**: `packages.tsv` de `tlania-0.1.0-alpha.2-amd64.iso` (978
   líneas) no tiene `dahdi-dkms` ni `tlania-dahdi-dkms` (0 coincidencias); solo
   `tlania-asterisk-dahdi 24.0.0-11` (`chan_dahdi`, `Suggests: dahdi-dkms`). `netinst-packages.tsv`
   solo tiene `dahdi-firmware-nonfree 2.11.1.0.20170917-3` (firmware de Debian del instalador).
   `repo/components.list` (22 repositorios) no tiene ningún componente DAHDI.
6. **Secure Boot + DKMS**: documentado, no probado (Resultado 4 de esta prueba;
   `docs/manual/15-limites-conocidos.md`: "Con Secure Boot activo, los módulos DKMS firmados
   localmente necesitan registrar una clave MOK.").

No ejecutado (necesita la tarjeta en una VM): `lspci`, `dkms status` de `tlania-dahdi-dkms`,
`modprobe wctdm24xxp` con la tarjeta, `dahdi_scan` con 4 puertos, `dahdi_cfg -vv`,
`asterisk -rx "dahdi show channels"`, `hardware_detector`/`dahdiconfig` en la GUI, cableado,
actualización del kernel con DKMS. Se reabren cuando el anfitrión se corrija o haya otra máquina.

## Seguimiento de la validación con hardware (2026-12-02): la tarjeta funciona en una VM

Sustituye al resultado del 2026-11-26. **Resultado: "DAHDI experimental, probado con una
TDM410; ninguna llamada probada".** La ISO publicada de 0.1.0 alpha.3 instala `tlania-dahdi`
y el anfitrión del laboratorio ya entrega la tarjeta a una VM.

Qué cambió desde el 2026-11-26:
- **Anfitrión**: opción del kernel `intel_iommu=on,relax_rmrr` y una unidad que vacía `reset_method`
  de la tarjeta antes de arrancar invitados; un reinicio normal del anfitrión lo conserva.
- **Paquetes**: no existe `tlania-dahdi-dkms`. La ISO lleva `dahdi-dkms` de Debian (compila sin red
  contra el kernel del disco) y el paquete propio `tlania-dahdi` (carga de módulos,
  `tlania-dahdi.service` antes de asterisk, `chan_dahdi.conf` solo si falta), más
  `tlania-asterisk-dahdi`.

Salida observada (VM 205 del laboratorio, instalación atendida limpia de la ISO publicada con el
mapeo `tlania-tdm410`; lectura por el agente del invitado el 2026-12-02; evidencia en
`<home>/d13/runs/dahdi/t19.4-close/guest-card-check.txt`, y antes en
`<home>/d13/runs/dahdi/pve-vm205-card/` y `<home>/d13/runs/rc2/dahdi-fxo-check.txt`):

```
systemctl is-system-running        running, 0 unidades fallidas
uname -r                           6.12.118+deb13-amd64
lspci -nn                          06:10.0 ... Digium, Inc. Wildcard TDM410 4-port analog card [d161:8005] (rev 11)
dkms status                        dahdi/3.1.0+git20230717, 6.12.118+deb13-amd64, x86_64: installed
lsmod                              wctdm24xxp (4 usos), dahdi
dahdi_hardware                     pci:0000:06:10.0  wctdm24xxp+  d161:8005 Wildcard TDM410P
dahdi_scan                         [1] active=yes alarms=OK devicetype=Wildcard TDM410P port=1..4,FXO
dahdi_cfg                          4 channels to configure (FXS Kewlstart, oslec)
asterisk -rx "dahdi show status"   1 Wildcard TDM410P  OK
asterisk -rx "dahdi show channels" canales 1-4, span 1, FXS Kewlstart, contexto from-pstn
tlania-dahdi.service               active, Result=success
```

Paquetes: `tlania-dahdi 0.1.0~alpha3`, `dahdi-dkms 1:3.1.0+git20230717~dfsg-10.1`,
`dahdi 1:3.1.0-2.1`, `tlania-asterisk-dahdi 24.0.0-11`.

**Interfaz web** (prueba de la interfaz sobre la misma VM; el manual de la interfaz está en la rama
`docs/manual-ui`, que no forma parte de este repositorio): la página «Sistema», "Detector de Hardware", muestra el panel de la Wildcard TDM410P con
sus cuatro puertos FXO «Detectado por Asterisk» (figura `img/ui/sistema/04-detector-hardware.png`),
y la página de módulos de PBX (A a L), "Config Hardware DAHDi", lista un hardware analógico con
cuatro puertos. Son los mismos puertos que `dahdi_scan`. Abierto: la ventana de ese módulo ofrece
**Habilitar** la escritura, que sobrescribiría `chan_dahdi.conf` y `system.conf`, de los que
depende `tlania-dahdi` (falla PBA-004 parte b de la lista de fallas de ese manual, gravedad alta, sin
corregir); no se pulsó.

**Cableado tal como se encontró** (según el controlador; nadie inspeccionó la tarjeta a la vista,
el acceso fue remoto):

| Puerto | Módulo | Línea o teléfono | Probado |
|---|---|---|---|
| 1 | FXO | ninguna línea detectada (canal en alarma roja, colgado) | no |
| 2 | FXO | ninguna línea detectada (canal en alarma roja, colgado) | no |
| 3 | FXO | ninguna línea detectada (canal en alarma roja, colgado) | no |
| 4 | FXO | ninguna línea detectada (canal en alarma roja, colgado) | no |

No hay ningún módulo FXS. Ningún puerto se probó con una llamada ni se descolgó hacia una línea
(`PSTN=0`; una llamada necesita el número y la autorización del usuario). Las tarjetas digitales
(E1/T1) siguen sin probar.

**Mapeo `tlania-tdm410`** (lectura por la API, 2026-12-02): al empezar, el mapeo estaba en la
configuración de dos VM del rango 200-249, la 200 (detenida, desde la prueba de viabilidad) y la 205 (en marcha),
contra la regla de que el mapeo lo use una sola VM a la vez. Se quitó `hostpci0` de la VM 200 detenida; ahora solo la
VM 205 lo tiene (`<home>/d13/runs/dahdi/t19.4-close/mapping-after.txt`). Para devolverlo a la 200:
`qm set 200 --hostpci0 mapping=tlania-tdm410,pcie=1` con la 205 detenida. Las VM fuera de 200-249
no se leyeron (regla dura).

**Actualización del kernel** (VM 205, 2026-12-02; `<home>/d13/runs/dahdi/t19.4-close/kernel-dkms-test.txt`):
DKMS recompila solo cuando llegan las cabeceras de otro kernel. Con el 6.12.118 en ejecución se
instaló `linux-headers-6.12.117+deb13-amd64` (el otro kernel que deja el instalador): el script
`/etc/kernel/header_postinst.d/dkms` terminó con `Autoinstall on 6.12.117+deb13-amd64 succeeded for
module(s) dahdi`, y `dkms status` lista el módulo para los dos kernels. No se arrancó el 6.12.117.

Hallazgo: la retención del kernel que describe el manual no estaba en la ISO. `tlania-dahdi`
0.1.0~alpha3 no trae `/etc/apt/apt.conf.d/53tlania-dahdi-kernel` (`apt-config dump`: 0 entradas
`Package-Blacklist`), así que una actualización de seguridad del kernel entraría sola; como
`tlania-dahdi` depende de `linux-headers-amd64`, DKMS recompilaría, pero sin que el administrador
lo decida. Corregido después con un cambio aparte: el archivo se añadió dentro de `tlania-dahdi` (versión 0.1.0~alpha3+1) y se volvió a publicar la ISO de 0.1.0 alpha.3 con esa versión; el hallazgo anterior describe la ISO tal como estaba antes de esa corrección.
