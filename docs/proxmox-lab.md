# Laboratorio de pruebas Proxmox (<lab-host>)

Arnés de pruebas de instalación de las ISO de Tlania en un anfitrión Proxmox VE, preparado el 2026-11-21 a
petición del usuario. Complementa (no sustituye) las pruebas de arranque locales con QEMU
(`iso/test-install.sh`) y la batería de la VM `.105`; las reglas de evidencia para publicar siguen
siendo las de tlania-distro.

> **Actualización (2026-11-21)**: la propuesta mencionada en la
> nota de abajo se decidió a favor de Debian 13 + Asterisk 24 LTS (no 23). La base amd64 de Debian es
> x86-64-v1, así que el límite de CPU de abajo solo afecta a la línea AlmaLinux 10 congelada en
> `el10-final` (`docs/el10-archive.md`); los invitados Debian 13 ya corren en este anfitrión
> (VM 201, 220, CT 211: `docs/debian/README.md`). La antigua VM de referencia `.105` está retirada y
> ninguna prueba apunta a ella. El passthrough de la TDM410 estaba bloqueado por el fallo RMRR del
> BIOS del anfitrión (2026-11-21); el seguimiento del 2026-12-02 de `docs/debian/spikes/S-DAHDI.md` registra que el
> anfitrión ya entrega la tarjeta a una VM.

> **⚠️ Límite de hardware (medido el 2026-11-21)**: la CPU del anfitrión (Xeon E5-2643 v1) es
> x86-64-v2; Tlania/AlmaLinux 10 requiere x86-64-v3, así que **los invitados Tlania no pueden arrancar en
> este anfitrión** (glibc aborta: `CPU does not support x86-64-v3`). El laboratorio está completamente conectado
> (API, ISO, plantilla, VM 200, CT 210, passthrough de la Digium) y será utilizable para Tlania
> cuando el anfitrión tenga una CPU compatible con v3 (reemplazo directo E5-26xx v3/v4); hasta entonces, las
> pruebas de instalación de Tlania se ejecutan en el QEMU de la máquina de desarrollo (`-cpu host`), que es compatible con v3.
> NOTA: la propuesta del usuario de cambiar la base de Tlania a Debian 13 + Asterisk 23 (compatible con v2)
> eliminaría esta limitación y haría el laboratorio utilizable de inmediato; véase
> `tlania-distro/docs/debian13-asterisk23-proposal.md` (propuesta ya superada por la decisión de usar Asterisk 24 LTS).

## Datos del anfitrión

| Elemento | Valor |
|---|---|
| Anfitrión | `<lab-host>`, <lab-host>`, PVE 9.2 independiente (16 núcleos / 330 GB de RAM) |
| API | `https://<lab-host>:8006/api2/json/` |
| Autenticación de la API | usuario solo con token `<lab-host>` (privsep=1, rol Administrator sobre `/`) |
| Secreto del token | `<home>/pve-api-token` (0600, fuera de todo repositorio) |
| SSH | asistente `pve_ssh "<cmd>"` de `<home>/pve.env` (sshpass -e; contraseña en `<home>/pve-sshpass`, 0600); clave dedicada + alias `ssh <lab-host>` = comando de una línea opcional para uso humano |
| Almacenamiento de discos | `<lab-host>` · almacenamiento de ISO/plantillas `<lab-host>` · puente `vmbr0` |

## Recursos preparados

- ISO: `<lab-host>:iso/tlania-0.1.0-alpha.1-x86_64.iso` (las compilaciones más nuevas se suben con la receta
  de subida por API de automation-recipes §4).
- Plantilla LXC: `<lab-host>:vztmpl/almalinux-10-default_20250930_amd64.tar.xz`.
- VM de prueba `200` `tlania-test-01`: q35, UEFI (`efidisk0` pre-enrolled-keys=0), 2 vCPU / 4 GB /
  20 GB, ISO de Tlania en el CD-ROM IDE; detenida, arranca el instalador (prueba de humo de arranque superada).
- CT de prueba `210` `tlania-ct-test`: plantilla AlmaLinux 10, sin privilegios, 2 vCPU / 2 GB / 8 GB,
  `features: nesting=1` (obligatorio: Alma 10 trae systemd 257, que no puede arrancar un
  LXC sin privilegios sin nesting).

## Passthrough de la Digium TDM410 (agregado el 2026-11-21)

Tarjeta: **Digium Wildcard TDM410** (4 puertos analógicos) `d161:8005` rev 11 en PCI `0000:25:04.0`,
vinculada a `vfio-pci` en el anfitrión (en vivo y de forma persistente; el anfitrión nunca carga dahdi) y asignada a la
VM 200 (`hostpci0=0000:25:04.0,pcie=1`). Guía completa con el camino de DAHDI dentro de la VM:
`~/github/proxmox/docs/digium-passthrough.md`. Advertencia clave para las pruebas de hardware:
el RPM actual de `tlania-asterisk` está compilado **sin** dahdi (`chan_dahdi`); compilar dahdi
3.4.0 para el kernel de EL10 necesita el recurso parcheado `PBX/assets/dahdi-3.4.0-modern-kernels/`.

> **Actualización (2026-11-21, prueba de DAHDI)**: en la línea Debian, la compilación de DAHDI parte del paquete
> `dahdi-dkms` 3.1.0 de trixie, que compila y carga `wctdm24xxp` en el kernel 6.12. La asignación de la
> tarjeta a una VM por VFIO no funciona en este anfitrión (el BIOS declara RMRR que cubren la tarjeta), así
> que la prueba de hardware depende de una corrección del anfitrión o de otra máquina
> (`docs/debian/spikes/S-DAHDI.md`).

## Cómo se integra en las pruebas de tlania-distro

- **Nuevas ejecuciones de la prueba de instalación de la ISO**: arrancar la VM 200 (`POST .../qemu/200/status/start`), observarla por
  noVNC o consultando el estado, y después registrar el resultado como línea de evidencia (siguiendo la
  convención `$TLANIA_LAB/iso/test-runs/<ts>-<fw>/summary.txt`).
- **Pruebas de instalación nueva en una segunda máquina**: crear las VM `201–249` con las
  recetas (dimensionamiento de referencia: 2 vCPU / 4 GB / 20 GB, q35, bios|uefi|uefi-sb).
- Recetas (crear VM/CT, subir ISO, snapshot, reversión, ejecución en el invitado, consulta de tareas asíncronas):
  `~/github/proxmox/docs/automation-recipes.md`.
- Arranque de sesión + salvaguardas: leer primero `~/github/proxmox/CLAUDE.md`;
  arranque en `integration-claude-code.md` del mismo repositorio proxmox (`source <home>/pve.env`,
  `pve_api_check`).
- Trampa de la consulta de tareas asíncronas: pasar el **UPID en bruto** en la URL de tasks (no codificarlo con porcentajes);
  véase el ejemplo de consulta en `api-access.md` del mismo repositorio proxmox.

## Reglas duras (las hace cumplir el CLAUDE.md del espacio de trabajo proxmox)

1. Solo los VMID de prueba `200–249`; nunca tocar las VM `100–109` ni los CT `9000–9001`.
2. Intocables: la PBX de producción `<production-pbx>` y la pasarela `<gateway>`. La antigua VM de referencia está
   retirada (usuario, 2026-11-21: ya nada apunta a ella): nunca contactarla; cada destino de prueba
   es infraestructura nueva creada en este laboratorio.
3. Los secretos nunca en repositorios/argv/registros/commits (gitleaks); acceso solo mediante los asistentes
   `pve_auth_header` / `pve_ssh`; nada de `sshpass -p` en línea.
4. Operaciones destructivas solo sobre recursos que creó la sesión; informar cada limpieza.
