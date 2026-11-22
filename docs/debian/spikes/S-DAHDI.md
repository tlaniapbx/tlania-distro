# S-DAHDI: dahdi-dkms sobre el kernel de trixie con la TDM410 (D33)

## Estado
**Hecho el 2026-11-21** (bloqueado en parte por el hardware del laboratorio, ver Resultado).
Compilación DKMS sobre el kernel 6.12, carga de `wctdm24xxp` y estado de Secure Boot respondidos
en la VM 202; el escaneo de los 4 puertos no pudo ejecutarse porque el firmware del host bloquea
la asignación de la tarjeta por VFIO (RMRR). D33 confirmada con una salvedad para T19.4. La VM 202
se destruyó en la misma sesión (16:56); la VM 200 nunca salió de `stopped`.

## Pregunta
¿Compila el `dahdi-dkms` de trixie sobre el kernel 6.12, carga `wctdm24xxp` y ve los cuatro
puertos, y cuál es el estado de Secure Boot?

## Método

Se ejecutó la lista exacta de comandos de este spike el 2026-11-21 (VM 202 `tl13-dahdi202`, creada
con `lab/pve-create-vm.sh 202 --name tl13-dahdi202`, ISO preseed desatendida
`storage_isos:iso/tlania-lab-debian-13.8.0-amd64-netinst-preseed.iso`, mismo camino de instalación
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
   la tarea `qmstart` falló: `kvm: -device vfio-pci,host=0000:25:04.0,...: vfio 0000:25:04.0:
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
   BIOS/host, todo fuera del alcance de este spike (reiniciar afectaría a los invitados en marcha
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
  empaquetado, registrada en D33/D46 como pendiente de producto.

## Decisión
**D33: confirmada (DAHDI sigue siendo opcional, experimental y no bloqueante; `tlania-dahdi-dkms`
puede basarse en el paquete 3.1.0 de trixie en lugar de una instantánea fijada de upstream, porque
el paquete compila sobre 6.12 tal como se entrega), con un cambio en los hechos**: la TDM410 del
laboratorio *no se puede usar por ahora* como hardware de validación para T19.4; el paso PCI de la
tarjeta está bloqueado por el fallo de RMRR/firmware del BIOS del host, así que la validación de
hardware necesita la corrección del host (parche del kernel para ignorar RMRR / sustitución de DMAR /
BIOS) o una máquina distinta. Esto no debilita D33 (DAHDI sigue sin ser bloqueante); traslada la
prueba de hardware de T19.4 a una dependencia que debe resolverse antes de esa tarea.

## Pendientes
- Si el paquete de trixie no compila: `dahdi-linux` de upstream (git master), registrar el commit.
  (No se activó: el paquete compila sobre 6.12.117.)
- **Bloqueo de T19.4 (nuevo)**: decidir el camino de la TDM410: parche del kernel para ignorar RMRR
  en el host PVE, sustitución DMAR/ACPI, actualización del BIOS o un host distinto; hasta entonces
  ninguna VM del laboratorio puede ver la tarjeta.
- Historia de MOK para hardware real con Secure Boot activado (firma de módulos DKMS / guía de
  registro para `tlania-dahdi-dkms`): pendiente de empaquetado en D33/D46.

## Estado del laboratorio después del spike
VM 202 destruida a las 16:56 (`lab/pve-guest.sh 202 --force-owned destroy`, rc=0, discos purgados);
VM 200 verificada `stopped` después; VMs 201/211/220 y CT 210 sin tocar; el mapeo
`tlania-tdm410` y el `hostpci0` de la VM 200 sin cambios.
