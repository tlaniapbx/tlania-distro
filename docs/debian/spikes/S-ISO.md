# ISO: remaster xorriso del netinst oficial con pool firmado en el disco e instalación offline

## Estado
**Hecho (2026-11-21).** Queda confirmada la decisión de remasterizar la netinst, con un ajuste de implementación (pool como tar opacos).
La ISO `tlania-0.1.0-alpha.1-amd64.iso` (remaster `xorriso -boot_image any replay` del netinst
13.8.0, shim/GRUB/kernel/`efi.img` idénticos byte a byte, pool firmado SHA-512 con la clave
RSA-4096 de la prueba de la clave de firma (`S-KEY.md`), preseed embebida) instala sin red y sin ningún diálogo en QEMU local en los tres
modos, BIOS/SeaBIOS, UEFI/OVMF y UEFI + Secure Boot (varstore de Debian con claves de Microsoft),
y cada sistema arranca hasta un login en serie con la verificación del pool en `rc=0`. Hubo tres
atascos reales de d-i (netcfg, `apt-cdrom`, `apt-get update` con cdrom activo), todos con causa
raíz identificada y corregida. El bug #1110957 no se reproduce en QEMU con CD-ROM, pero la
solución (`rm 08hw-detect`) se mantiene. Evidencia temporal: `<home>/d13/iso-spike/`
(`out/` la ISO final y su `.sha512`; `logs/`; `vm/` los discos `bios.qcow2`, `uefi.qcow2`,
`sb.qcow2`, `ctl-08hw.qcow2` y los varstore; `work/` el árbol, los repositorios y la ISO de
control).

## Pregunta
¿Se puede remasterizar el netinst oficial de Debian 13.8.0 con `xorriso` (shim, GRUB y kernel
firmados intactos), añadir un pool apt firmado con la clave de Tlania (ver `S-KEY.md`) y una preseed, e
instalar **sin red** en QEMU en los tres modos de firmware (BIOS/SeaBIOS, UEFI/OVMF y UEFI con
Secure Boot), terminando en un sistema arrancado que instala desde el pool del disco? ¿Afecta el
bug #1110957 de d-i a este flujo y cómo se maneja?

## Método
Todo en el host de desarrollo; evidencia temporal en `<home>/d13/iso-spike/`
(`dl/`, `work/`, `out/`, `logs/`, `vm/`, `run/`). Nada toca Proxmox ni la VM retirada
<reference-vm>.

Archivos de la prueba (en `tlania-distro`, sin commit):

| Archivo | Función |
|---|---|
| `iso/deb13/build-remaster-iso.sh` | Construcción completa (7 pasos, log en `logs/build.log`) |
| `iso/deb13/preseed.cfg` | Preseed offline embebida en el initrd (`/preseed.cfg`, modo `auto`) |
| `iso/deb13/iso-late.sh` | Script `in-target` del `late_command`: keyring, fuentes del pool, instalación offline, unidad de verificación |
| `iso/deb13/grub.cfg`, `iso/deb13/isolinux.cfg` | Menús de arranque UEFI y BIOS (solo módulos integrados; consola serie) |
| `iso/deb13/qemu-install-test.sh` | Driver de instalación/arranque en QEMU local (`bios|uefi|sb` × `install|boot`) |
| `iso/deb13/packages.tsv` | Nota de clausura: 36 paquetes en el disco |
| `lab/preseed/lab-late.sh` | Convenciones de laboratorio (consola serie en GRUB, ssh solo con clave) |

Pasos de `build-remaster-iso.sh`:

1. Verifica el netinst: `sha512sum -c` contra `SHA512SUMS` y `gpgv` de `SHA512SUMS.sign` con la
   clave de CD de Debian `DF9B9C49EAA9298432589D76DA87E80D6294BE9B` (extraída de
   `debian-keyring` dentro del contenedor de herramientas).
2. Clausura congelada: `apt-get install --download-only` de `openssh-server qemu-guest-agent gpgv`
   en un contenedor `debian:13` limpio (35 `.deb`).
3. Dos repositorios (con dos Origins distintos, para poder fijar prioridades por origen): `Tlania` (suite `tlania-13`, `tlania-hello_5.0.0.1`) y
   `Tlania-ISO-Debian` (suite `trixie-13.8.0`, la clausura), con `dpkg-scanpackages` +
   `apt-ftparchive release`.
4. Firma en el host con la clave RSA-4096 existente (método de `S-KEY.md`): `--digest-algo SHA512`,
   `InRelease` (clearsign) + `Release.gpg` (separada); `GNUPGHOME` temporal borrado al salir;
   ningún material secreto entra en un contenedor ni en argv.
5. Añade al initrd (cpio concatenado) `preseed.cfg` (con hash aleatorio de contraseña root por
   build), `iso-late.sh`, `lab-late.sh` y el keyring público; reemplaza `boot/grub/grub.cfg` e
   `isolinux/isolinux.cfg`; los dos repositorios viajan como **tar opacos**
   (`/pool/tlania-pool.tar`, `/pool/debian-pool.tar`) más `/pool/tlania-archive-keyring.gpg`;
   regenera `md5sum.txt`.
6. `xorriso -indev netinst -outdev tlania-0.1.0-alpha.1-amd64.iso -volid TLANIA-0-1-ALPHA-AMD64
   -boot_image any replay -map ...`; compara byte a byte la cadena de arranque con el original.
7. Extrae OVMF del paquete Debian `ovmf_2025.02-8+deb13u1_all.deb` (incluye
   `OVMF_VARS_4M.ms.fd`, varstore con las claves de Microsoft ya inscritas) y escribe
   `packages.tsv`.

Pruebas: `qemu-install-test.sh <modo> install` (disco qcow2 nuevo, ISO como `ide-cd`,
`-nic none`, `-no-reboot`, consola serie a `logs/<modo>-install.log`) y luego
`qemu-install-test.sh <modo> boot` (arranque del disco instalado con la ISO todavía conectada;
termina al ver `S-ISO VERIFY END` en la consola serie). QEMU 11.1.3 con KVM, `-cpu max`,
1,5 GB de RAM. Modos: `bios` = `-machine pc` (SeaBIOS); `uefi` = `q35` + `OVMF_CODE_4M.fd` +
`OVMF_VARS_4M.fd`; `sb` = `q35` + `OVMF_CODE_4M.secboot.fd` + `OVMF_VARS_4M.ms.fd`. El paquete
OVMF del host (Arch `edk2-ovmf 202608-1`) no trae varstore con claves de Microsoft
(`/usr/share/edk2/x64/` solo tiene `OVMF_VARS.4m.fd`), por eso se usa el OVMF de Debian 13, que
es además el firmware del propio objetivo.

Las corridas largas se lanzan con `nohup` y pidfile en `logs/*.pid`, y se vigilan con un monitor
que busca diálogos de error de d-i en la consola serie y ausencia de salida durante más de
10 minutos.

En el sistema instalado, `iso-late.sh` deja la unidad `tlania-iso-verify.service` (oneshot,
`/usr/local/lib/tlania-spike/iso-pool-verify.sh`) que en cada arranque escribe en la consola
serie: modo de firmware y estado de Secure Boot, paquetes instalados desde el pool,
`apt-get update` contra el pool, `apt-cache policy`, reinstalación de `tlania-hello`, `gpgv` de
los dos `Release.gpg`, y `sha256sum` de los tar del medio. Termina con
`===== S-ISO VERIFY END rc=<n> =====`, donde `n` es el número de comprobaciones fallidas.
La consola serie tiene autologin de root, así que el log muestra un shell alcanzable sin teclear.

## Salida observada

### Imagen y firmas (`logs/iso-verify.log`, `logs/rebuild5-nohup.log`)
```
<home>/d13/iso-spike/out/tlania-0.1.0-alpha.1-amd64.iso: OK
== tlania/dists/tlania-13
gpgv: Signature made Sat Nov 21 20:29:02 2026 CST
gpgv:                using RSA key F612214267D887A14FCB03FA8FB57350DD0CF4F7
gpgv: Good signature from "Tlania Release Signing Key (https://github.com/tlaniapbx/tlania-distro)"
Release.gpg gpgv rc=0
InRelease gpgv rc=0
digest algo 10
== debian/dists/trixie-13.8.0
gpgv: Signature made Sat Nov 21 20:29:02 2026 CST
gpgv:                using RSA key F612214267D887A14FCB03FA8FB57350DD0CF4F7
gpgv: Good signature from "Tlania Release Signing Key (https://github.com/tlaniapbx/tlania-distro)"
Release.gpg gpgv rc=0
InRelease gpgv rc=0
digest algo 10
Volume id: TLANIA-0-1-ALPHA-AMD64
```
(las firmas se verificaron sobre los `Release` extraídos de los tar **dentro** de la ISO, con el
keyring también extraído de la ISO; `digest algo 10` = SHA-512).

```
/install.amd/vmlinuz IDENTICAL
/boot/grub/efi.img IDENTICAL
/EFI/boot/bootx64.efi IDENTICAL
/EFI/boot/grubx64.efi IDENTICAL
Volume id: TLANIA-0-1-ALPHA-AMD64
packages.tsv: 36 entries
```
SHA-512 de la ISO final (806 682 624 bytes):
`155cd93a2c1cfcdf9dbce1d32966cd1eb623fc78dbad0b3b74f3cd7c0b5967b5167b73462ef74fc3afa0494c0638a0eda8ad2396dc9355427deab81f48c2cf97`.
La clausura: 1 paquete en `Tlania` y 35 en `Tlania-ISO-Debian`; 32 de ellos ya están en el
netinst, 3 no (`libnuma1`, `liburing2`, `qemu-guest-agent`).

### Atasco 1: netcfg sin interfaces (`logs/bios-install.stall-attempt1.log`)
Con `-nic none`, d-i se detuvo para siempre en un diálogo de error:
```
 [!] Configure the network
                    No network interfaces detected
 No network interfaces were found. The installation system was unable
 to find a network device.
     <Go Back>                                          <Continue>
```
Causa raíz: sin dispositivo de red netcfg plantea `netcfg/no_interfaces`, una pregunta de tipo
error que d-i muestra siempre, con cualquier prioridad; `netcfg/dhcp_options` no llega a usarse
porque solo aplica cuando existe una interfaz. Corrección: `d-i netcfg/enable boolean false`
(netcfg 1.197). Consecuencia: netcfg ya no escribe `/etc/hostname`; lo pone `iso-late.sh`
(`tlania`). La red del sistema instalado la resuelve el instalador de producción (NetworkManager, ver `S-NET.md`).

### Atasco 2: `apt-setup/cdrom/failed` (`logs/bios-install.attempt2-apt-cdrom-dialog.log`)
Con los dos repositorios firmados copiados como árboles `dists/` dentro de `/pool/` del medio:
```
 [!!] Configure the package manager
                      apt configuration problem
 An attempt to configure apt to install additional packages from the
 media failed.
     <Go Back>                                         <Continue>
```
Causa raíz, reproducida en un contenedor `debian:13` sin red
(`logs/repro-attempt2-apt-cdrom-signed-tree.log`): `apt-cdrom add` recorre **todo** el medio
(directorios con punto incluidos), encuentra los `InRelease` de Tlania y no puede verificarlos (no
hay `gpgv` ni la clave en el chroot recién creado):
```
apt-cdrom rc=100
Copying package lists...Couldn't find a gpgv binaryCouldn't find a gpgv binary...Reading Package Indexes... Error!
deb cdrom:[Debian GNU/Linux 13.8.0 _Trixie_ - Official amd64 NETINST with firmware 20261121-09:46]/ pool/debian/dists/trixie-13.8.0/main/binary-amd64/
deb cdrom:[Debian GNU/Linux 13.8.0 _Trixie_ - Official amd64 NETINST with firmware 20261121-09:46]/ pool/tlania/dists/tlania-13/main/binary-amd64/
E: Sub-process gpgv returned an error code (111)
W: Signature verification failed for: /cdrom/pool/tlania/dists/tlania-13/InRelease
E: Sub-process gpgv returned an error code (111)
W: Signature verification failed for: /cdrom/pool/debian/dists/trixie-13.8.0/InRelease
W: A lot of entries were discarded, something may be wrong.
```
Con el árbol del netinst sin esos `dists/` (`logs/repro-attempt2-apt-cdrom-tar-layout.log`):
`apt-cdrom rc=0`. Corrección: los dos repositorios viajan como tar opacos y `late_command` los
extrae en `/target/opt/tlania-iso/{tlania,debian}`; las fuentes del sistema instalado son
`file:/opt/tlania-iso/...` con `Signed-By`.

### Atasco 3: `apt-get update` dentro de `late_command` (`logs/bios-install.attempt3.log`)
La instalación BIOS terminó sin diálogos, pero el disco instalado no tenía nada de lo que añade
el `late_command` (`/etc/default/grub.d/` vacío, el historial de apt terminaba en `grub-pc`, sin
consola serie en el kernel). Inspección de solo lectura del disco (`qemu-nbd --read-only` +
`mount -o ro,noload`), `/var/log/installer/syslog`:
```
preseed: running preseed command preseed/late_command: mkdir -p ... ; in-target sh /root/iso-late.sh; in-target sh /root/lab-late.sh; rm -f ...
in-target: Get:2 file:/opt/tlania-iso/tlania tlania-13 InRelease [2,033 B]
in-target: Err:3 cdrom://[Debian GNU/Linux 13.8.0 _Trixie_ - Official amd64 NETINST with firmware 20261121-09:46] trixie Release
in-target:   Please use apt-cdrom to make this CD-ROM recognized by APT. apt-get update cannot be used to add new CD-ROMs
in-target: E: The repository 'cdrom://[Debian GNU/Linux 13.8.0 _Trixie_ - Official amd64 NETINST with firmware 20261121-09:46] trixie Release' does not have a Release file.
in-target: /root/lab-late.sh: 14: cannot create /etc/ssh/sshd_config.d/10-lab.conf: Directory nonexistent
finish-install: info: Running /usr/lib/finish-install.d/10apt-cdrom-setup
finish-install: Disabling CDROM entries in sources.list (preseed)
```
Causa raíz: mientras corre `late_command` (`finish-install.d/07preseed`), `/etc/apt/sources.list`
del destino todavía tiene la línea `deb cdrom:` **activa**; `10apt-cdrom-setup` la comenta
**después**. `in-target` no monta el medio en `/media/cdrom` (lo hace `apt-install`, no
`in-target`), así que `apt-get update` sale con 100 y `iso-late.sh` (`set -eu`) aborta antes de
instalar. Además la cadena usaba `;`, por lo que `lab-late.sh` se ejecutó igual (y falló porque
`openssh-server` no estaba) y d-i informó una instalación «correcta». La hipótesis de que el
fallo lo causa la entrada cdrom se confirmó por reproducción en un contenedor `debian:13` sin red
con el pool y las fuentes del disco instalado (`logs/repro-attempt3-apt-update.log`):
```
E: The repository 'cdrom://[Debian GNU/Linux 13.8.0 _Trixie_ - Official amd64 NETINST with firmware 20261121-09:46] trixie Release' does not have a Release file.
rc(active cdrom)=100
rc(commented)=0
rc(install)=0
```
Corrección en la raíz:
- `iso-late.sh` comenta las entradas cdrom antes de `apt-get update`, igual que hará
  `10apt-cdrom-setup` con `apt-setup/disable-cdrom-entries=true` (sed idempotente):
  `sed -i 's/^\(deb\(-src\)\{0,1\} cdrom:\)/#\1/' /etc/apt/sources.list`. El sistema instalado no
  debe depender del medio.
- `late_command` encadena con `&&`: cualquier fallo hace que preseed muestre «Failed to run
  preseeded command», visible en la consola serie, en vez de un disco roto en silencio.

Se comprobó también la sospecha sobre el orden de `grub.d`: `grub-installer 1.212` no escribe
ningún `installer-cmdline.cfg`; escribe `GRUB_TERMINAL=serial` y `GRUB_CMDLINE_LINUX=""` en
`/etc/default/grub` (los `console=` de la línea de arranque del instalador van antes de `---` y
no se copian), y `/etc/default/grub.d/10-lab-serial.cfg` (de `lab-late.sh`) se lee después, así
que su `GRUB_CMDLINE_LINUX="console=tty0 console=ttyS0,115200"` gana. Confirmado en el arranque:
`BOOT_IMAGE=/boot/vmlinuz-6.12.117+deb13-amd64 root=UUID=... ro console=tty0 console=ttyS0,115200 quiet`.

### Hallazgo 4: el oneshot de verificación se bloqueaba en el paginador (`logs/sb-boot.log.fw-retry1`)
En la primera tanda de arranques, el oneshot se quedó en
`apt policy tlania-hello` → `WARNING: terminal is not fully functional` / `Press RETURN to
continue`: `apt policy` de apt 3.0 pasa por un paginador. Corrección: `apt-cache policy`,
`PAGER=cat`, stdin desde `/dev/null`. Se reconstruyó la ISO (rebuild 5) y se repitieron las tres
instalaciones desde cero; todo lo que sigue es de esa ISO.

### Firmware UEFI intermitente en este host (`logs/probe-*.log`, `logs/uefi-install.attempt4-shim-device-error.log`)
Antes de que corra un solo byte del instalador, OVMF falló de dos formas intermitentes:
```
BdsDxe: starting Boot0001 "UEFI QEMU DVD-ROM QM00011 " from PciRoot(0x0)/Pci(0x1F,0x2)/Sata(0x5,0xFFFF,0x0)
Unexpected return from initial read: Device Error, buffersize 0
Failed to load image \EFI\BOOT\grubx64.efi: Device Error
start_image() returned Device Error
...
Shell>
```
y, más a menudo, un giro al 100 % de CPU sin ninguna línea `BdsDxe` (log serie de 87 bytes).
Sondas de 90 s con la misma ISO: 1 de 3 (OVMF Debian, `-cpu max`), 2 de 3 (`-cpu host`), 0 de 3
(`-smp 1`), 0 de 1 con el OVMF del host y 0 de 1 en modo SB llegaron al kernel; en otra tanda
4 de 4 (sin CD, con 2 GB, `-machine pc`) pasaron del firmware. El fallo ocurre antes de leer
ningún dato de la ISO propia (o al leer `grubx64.efi` de Debian, intacto byte a byte), no depende
de la CPU expuesta ni del número de vCPU y no se reprodujo de forma determinista. Se trató como
un fallo del entorno de pruebas: `qemu-install-test.sh` reintenta la etapa de firmware (hasta 5
veces, varstore nuevo en `install`) y registra cada reintento como `firmware-stage retry N` en
`logs/<modo>-*-nohup.log`.

### Instalación y arranque por modo
ISO final (rebuild 5). Instalación: `qemu-install-test.sh <modo> install` (`-nic none`, sin
ningún dispositivo de red); arranque: `qemu-install-test.sh <modo> boot`. Copias congeladas del
driver en `run/` y `run2/` (bash lee el script a medida que lo ejecuta, así que no se editó el
archivo en uso).

| Modo | Instalación (`logs/<modo>-install-nohup.log`) | Reintentos de firmware | Arranque (`logs/<modo>-boot.log`) |
|---|---|---|---|
| BIOS (`pc`, SeaBIOS) | `qemu(install) exit=0 after 990s`, `late_command error dialog on console: 0` | 0 | `S-ISO VERIFY END rc=0`, autologin en ttyS0 |
| UEFI (`q35`, OVMF) | `qemu(install) exit=0 after 1071s`, `late_command error dialog on console: 0` | 2 (instalación), 0 (arranque) | `S-ISO VERIFY END rc=0`, autologin en ttyS0 |
| UEFI + SB (`q35`, OVMF secboot + MS vars) | `qemu(install) exit=0 after 1010s`, `late_command error dialog on console: 0` | 4 (instalación), 0 (arranque) | `S-ISO VERIFY END rc=0`, autologin en ttyS0 |

En los tres discos, `/var/log/installer/syslog` (copiado de solo lectura a
`logs/<modo>-installer-syslog.txt`) contiene `in-target: S-ISO-LATE-DONE` y ninguna línea
`in-target: E:`; por ejemplo BIOS:
```
preseed: running preseed command preseed/early_command: rm -f /usr/lib/finish-install.d/08hw-detect
preseed: running preseed command preseed/late_command: mkdir -p /target/opt/tlania-iso/tlania /target/opt/tlania-iso/debian && tar -xf ...
in-target: Setting up tlania-hello (5.0.0.1) ...
in-target: S-ISO-LATE-DONE
in-target: Generating grub configuration file ...
finish-install: Disabling CDROM entries in sources.list (preseed)
```
y la instalación desde el pool dentro del `late_command` (SB, `logs/sb-installer-syslog.txt`):
```
in-target: Get:1 file:/opt/tlania-iso/tlania tlania-13 InRelease [2,033 B]
in-target: Get:2 file:/opt/tlania-iso/debian trixie-13.8.0 InRelease [2,084 B]
in-target: 0 upgraded, 18 newly installed, 0 to remove and 0 not upgraded.
in-target: Need to get 0 B/5,174 kB of archives.
in-target: Get:8 file:/opt/tlania-iso/debian trixie-13.8.0/main amd64 openssh-server amd64 1:10.0p1-7+deb13u4 [602 kB]
in-target: Get:14 file:/opt/tlania-iso/debian trixie-13.8.0/main amd64 qemu-guest-agent amd64 1:10.0.13+ds-0+deb13u1 [562 kB]
```

Evidencia del oneshot en el sistema arrancado, BIOS (`logs/bios-verify-excerpt.txt`, recortado):
```
===== S-ISO VERIFY BEGIN =====
--- boot #1 from disk (systemd starting) ---
BOOT_IMAGE=/boot/vmlinuz-6.12.117+deb13-amd64 root=UUID=5b3e96c2-1be3-4e5a-b2e8-64afa10b814b ro console=tty0 console=ttyS0,115200 quiet
13.8
tlania
boot mode: BIOS (SeaBIOS)
--- pool-installed packages ---
gpgv	2.4.7-21+deb13u1+b5	install ok installed
openssh-server	1:10.0p1-7+deb13u4	install ok installed
qemu-guest-agent	1:10.0.13+ds-0+deb13u1	install ok installed
tlania-hello	5.0.0.1	install ok installed
--- apt sources (no cdrom entry may be active) ---
1:#deb cdrom:[Debian GNU/Linux 13.8.0 _Trixie_ - Official amd64 NETINST with firmware 20261121-09:46]/ trixie contrib main non-free-firmware
--- apt-get update against the on-disc pool (file:/opt/tlania-iso, Signed-By) ---
Get:1 file:/opt/tlania-iso/tlania tlania-13 InRelease [2,033 B]
Get:2 file:/opt/tlania-iso/debian trixie-13.8.0 InRelease [2,084 B]
--- apt-cache policy tlania-hello (origin + D43 pin) ---
 *** 5.0.0.1 600
        600 file:/opt/tlania-iso/tlania tlania-13/main amd64 Packages
        100 /var/lib/dpkg/status
--- install one pool package: tlania-hello (reinstall = fresh fetch) ---
0 upgraded, 0 newly installed, 1 reinstalled, 0 to remove and 0 not upgraded.
Get:1 file:/opt/tlania-iso/tlania tlania-13/main amd64 tlania-hello all 5.0.0.1 [2,016 B]
Setting up tlania-hello (5.0.0.1) ...
tlania-hello ok on Debian 13.8
--- gpgv: verify the pool Release signatures (unpacked from the media) ---
gpgv: Good signature from "Tlania Release Signing Key (https://github.com/tlaniapbx/tlania-distro)"
gpgv: Good signature from "Tlania Release Signing Key (https://github.com/tlaniapbx/tlania-distro)"
--- on-disc media evidence (if the ISO is still attached) ---
44071770c4efa127188e077b42f48b2510effef4a88685e9ca974b0938f69f9e  /cdrom/pool/tlania-pool.tar
224868f3bc78e04fda65ea892208e2602398c37822e6cd3a6ddb317416cc533a  /cdrom/pool/debian-pool.tar
media keyring == installed keyring
Tlania repo Packages entries:   1
Debian closure entries:         35
===== S-ISO VERIFY END rc=0 =====
tlania login: root (automatic login)
root@tlania:~#
```
UEFI (`logs/uefi-verify-excerpt.txt`):
```
BdsDxe: starting Boot0004 "debian" from HD(1,GPT,2381B3E4-7F1B-427D-BA75-02841FB2F5DC,0x800,0x190800)/\EFI\debian\shimx64.efi
boot mode: UEFI
SecureBoot variable: absent
This system doesn't support Secure Boot
[    0.000000] secureboot: Secure boot disabled
 *** 5.0.0.1 600
===== S-ISO VERIFY END rc=0 =====
```
UEFI + Secure Boot (`logs/sb-verify-excerpt.txt`; `mokutil --sb-state` y la variable
`SecureBoot-*` de efivars):
```
BdsDxe: starting Boot0003 "debian" from HD(1,GPT,792646D6-6AB2-4935-B969-E557045FC431,0x800,0x190800)/\EFI\debian\shimx64.efi
error: prohibited by secure boot policy.
error: prohibited by secure boot policy.
GNU GRUB  version 2.12-9+deb13u4
boot mode: UEFI
SecureBoot variable (1=enabled): 1
SecureBoot enabled
[    0.000000] Kernel is locked down from EFI Secure Boot; see man kernel_lockdown.7
[    0.000000] secureboot: Secure boot enabled
[    0.790580] integrity: Loaded X.509 cert 'Debian Secure Boot CA: 6ccece7e4c6c0d1f6149f3dd27dfcc5cbb419ea1'
        600 file:/opt/tlania-iso/tlania tlania-13/main amd64 Packages
media keyring == installed keyring
===== S-ISO VERIFY END rc=0 =====
```
El instalador también arrancó con Secure Boot activo desde la ISO (`logs/sb-install.log`:
`EFI stub: UEFI Secure Boot is enabled.`, `secureboot: Secure boot enabled`): la cadena
shim → GRUB → kernel del medio es la de Debian, idéntica byte a byte. Las dos líneas `error: prohibited by secure boot
policy.` las imprime el GRUB firmado del sistema instalado antes del menú; el arranque sigue
normalmente (ver Pendientes).

### Bug #1110957
Qué es (documento de investigación §6 [V], y el informe original
https://bugs.debian.org/1110957 / https://lists.debian.org/debian-boot/2025/08/msg00095.html):
paquete `installation-reports`, título «trixie: preseed installation fails when sources.list is
customized», sin respuesta del mantenedor ni versión corregida. El informante reemplaza
`sources.list` en `late_command` (`cp /cdrom/custom/conf/sources.list /target/etc/apt/sources.list`,
sin entradas cdrom) y en «Finish the installation» d-i entra en un bucle de «Please insert the
media labeled '<disk label>' and press enter.», con `in-target: E: Unable to locate package
hyperv-daemons` y `load-install-cd: E: failed to mount the cdrom.`; lo atribuye a
`/usr/lib/finish-install.d/08hw-detect`. Solución del informante: `rm
/usr/lib/finish-install.d/08hw-detect` en `early_command`, a costa de no instalar herramientas de
virtualización ni microcódigo.

Mecanismo, leído en el initrd del netinst 13.8.0 (`work/initrd-x1`):
`finish-install.d/08hw-detect` corre **después** de `07preseed` (el `late_command`); detecta la
virtualización y llama a `apt-install` para `qemu-guest-agent` (KVM/QEMU), `open-vm-tools`,
`virtualbox-guest-utils` o `hyperv-daemons`, y para el microcódigo encolado
(`/tmp/microcode.list`), todo con `|| true`. `apt-install` desmonta `/cdrom`, ejecuta `apt-get`
en el destino y vuelve a montar el medio con `load-install-cd`; el bucle de «insert the media» es
ese remontaje fallando.

¿Afecta a este flujo? Este flujo también deja `sources.list` sin entradas cdrom activas (las
comenta `iso-late.sh`), así que es exactamente la condición del informe. Se hizo un control: la
misma ISO con `early_command` neutralizado (`d-i preseed/early_command string true`, cpio extra
en el initrd, `work/ctl/control-keep-08hw-detect.iso`), instalación BIOS en QEMU
(`vm/ctl-08hw.qcow2`, `logs/ctl-08hw-install.log`, syslog del instalador en
`logs/ctl-08hw-installer-syslog.txt`):
```
finish-install: info: Running /usr/lib/finish-install.d/08hw-detect
hw-detect: detected virtualization 'kvm' (with systemd-detect-virt)
in-target: qemu-guest-agent is already the newest version (1:10.0.13+ds-0+deb13u1).
in-target: 0 upgraded, 0 newly installed, 0 to remove and 0 not upgraded.
kernel: [ 1207.000817] ISO 9660 Extensions: RRIP_1991A
hw-detect: installing intel-microcode
in-target: E: Unable to locate package intel-microcode
kernel: [ 1208.085153] ISO 9660 Extensions: RRIP_1991A
finish-install: info: Running /usr/lib/finish-install.d/10apt-cdrom-setup
```
Sin ningún «Please insert» ni «Media change» en la consola (`grep -c` = 0) y QEMU terminó la
instalación con normalidad. Es decir, **en QEMU con el medio como CD-ROM el bug no se reproduce**:
el `apt-get` falla limpio (`Unable to locate package`) y el remontaje (`ISO 9660 Extensions`)
funciona. El bucle depende de que `load-install-cd` no pueda remontar el medio, cosa que este
control no ejercita (p. ej. ISO escrita en un pendrive USB o hardware real, ni el caso Hyper-V del
informe).

Cómo se maneja: se mantiene la solución del informante en la preseed
(`d-i preseed/early_command string rm -f /usr/lib/finish-install.d/08hw-detect`, visible en el
syslog de cada instalación: `preseed: running preseed command preseed/early_command: rm -f
/usr/lib/finish-install.d/08hw-detect`). El coste se compensa así: `qemu-guest-agent` está en la
clausura del pool y lo instala `iso-late.sh`; el microcódigo (`intel-microcode`/`amd64-microcode`,
non-free-firmware) no está en el pool y queda como pendiente.

## Resultado
- El remaster con `xorriso -indev ... -boot_image any replay -map ...` conserva la cadena de
  arranque firmada (vmlinuz, `efi.img`, `bootx64.efi`, `grubx64.efi` idénticos) y arranca con
  Secure Boot activo; basta con cambiar `grub.cfg`/`isolinux.cfg`, el initrd (cpio concatenado)
  y añadir archivos.
- Instalación totalmente offline (`-nic none`) en BIOS, UEFI y UEFI + SB: sistema base desde el
  propio netinst, 18 paquetes adicionales desde el pool firmado del disco (`Need to get 0 B`
  de red), `apt-get update` contra el pool con `Signed-By` correcto en el sistema arrancado,
  firmas `gpgv` correctas, pin de prioridad `600` para `o=Tlania` efectivo, login en serie alcanzable.
- Un pool firmado **no** puede ir como árbol `dists/` en el medio: `apt-cdrom` de d-i lo recorre y
  falla con `rc=100`. Como tar opaco extraído en `late_command` funciona.
- Durante `late_command` la entrada `deb cdrom:` sigue activa y `in-target` no monta el medio:
  cualquier `apt-get update` ahí falla si no se comenta antes.
- Requisitos de preseed para offline que no estaban en la investigación:
  `netcfg/enable=false`, `apt-setup/cdrom/set-first=false`,
  `apt-setup/disable-cdrom-entries=true`, `apt-setup/use_mirror=false`,
  `apt-setup/services-select` vacío, y `late_command` encadenado con `&&`.
- Bug #1110957: no se reproduce en QEMU con el medio como CD-ROM (control con `08hw-detect`
  activo: sin bucle); la solución sigue en la preseed por precaución.
- El firmware OVMF de este host se cuelga de forma intermitente antes de cargar nada (hasta 4
  reintentos en una instalación); es un problema del entorno de pruebas, no de la ISO.

## Decisión
**Decisión confirmada.** ISO = remaster `xorriso` del netinst oficial (shim/GRUB/kernel firmados
intactos) + pool firmado en el disco con la clausura congelada + preseed; primer arranque
totalmente offline; una ISO por versión puntual de Debian; nombre `tlania-0.1.0-alpha.1-amd64.iso`,
etiqueta `TLANIA-0-1-ALPHA-AMD64`. Precisiones de implementación que debe heredar el instalador de producción:
1. el pool viaja como tar opacos (`/pool/*-pool.tar`) extraídos a `/opt/tlania-iso/` en
   `late_command`, no como árbol `dists/` en el medio;
2. `late_command` comenta las entradas `deb cdrom:` antes de cualquier `apt-get` y encadena con
   `&&`;
3. la preseed lleva `netcfg/enable=false` y el resto de claves offline listadas en Resultado;
4. se mantiene `rm -f /usr/lib/finish-install.d/08hw-detect` en `early_command` (#1110957), con
   `qemu-guest-agent` en la clausura.

## Respuestas para el instalador de producción

Las seis preguntas sobre las que se construye el instalador de producción. Las dos últimas filas de la tabla no se
midieron en esta prueba: se añadieron a partir de la implementación del instalador y de su registro de
ejecución; las rutas `archivo:línea` son del árbol de `tlania-distro`.

| # | Pregunta | Respuesta | Evidencia |
|---|---|---|---|
| 1 | Entrega del preseed: archivo en el CD o anexado a ambos `initrd.gz` | Anexado, sin tocar el initrd del netinst: la prueba concatenó un cpio al initrd (Método, paso 5); la producción empaqueta `/preseed.cfg`, `debconf-product.cfg` y los scripts de `/tlania-di/` en un initrd adicional `/tlania/preseed.gz` que las entradas de instalación de texto y gráfica cargan después del suyo (`initrd.gz` y `gtk/initrd.gz` quedan idénticos). La segunda etapa sí es un archivo del CD (`preseed/file=/cdrom/tlania/stage2.cfg`), leído cuando el medio ya está montado. | `iso/build-iso.sh:392-398`; `iso/preseed/boot/grub.cfg:44,49`; `iso/preseed/boot/isolinux.cfg:17,21`; `iso/preseed/preseed.cfg:3-7`; `iso/preseed/stage2.cfg:5` |
| 2 | Cómo se encuentra un volumen por su etiqueta dentro de d-i | `early.sh` busca primero el enlace `/dev/disk/by-label/TLANIAANS` (lo resuelve con `readlink -f`); si no existe, recorre `/dev/sr*`, `vd*`, `sd*`, `hd*`, `nvme*n*` y `mmcblk*` y compara `blkid -o value -s LABEL` con `TLANIAANS`. Antes carga `isofs` y `vfat` y monta el volumen como ISO 9660 o, si falla, como FAT, en solo lectura. Corre en las dos etapas (`boot` y `cdrom`) porque el dispositivo puede aparecer tarde; un volumen ausente o que no se monta deja la instalación atendida. | `iso/preseed/early.sh:38-51` (búsqueda), `:53-61` (módulos y montaje); `iso/preseed/preseed.cfg:93`; `iso/preseed/stage2.cfg:5` |
| 3 | Forma de URL de `apt-setup/local0/repository` que se resuelve dentro de `/target` | `file:/var/lib/tlania/pool/tlania tlania-13-testing main` (y `local1`: `file:/var/lib/tlania/pool/debian trixie-tlania-iso main`), con `key` en `file:///cdrom/tlania/tlania-archive-keyring.pgp`. La ruta `file:` es del sistema instalado: el generador `55tlania-pool` (orden 55, antes de `60local`) extrae los tar del medio en `$ROOT/var/lib/tlania/pool` antes de que `60local` añada las fuentes y ejecute `apt-get update` en `/target`. Un árbol `dists/` en el medio no sirve (Atasco 2). | `iso/preseed/preseed.cfg:52-57`; `iso/preseed/55tlania-pool:3-8,14-25`; este documento, Atasco 2 y Decisión, punto 1 |
| 4 | Tratamiento del bug #1110957 | No se reproduce en QEMU con el medio como CD-ROM; por precaución `early.sh` borra `/usr/lib/finish-install.d/08hw-detect` en las dos etapas, y lo que ese paso habría instalado (agente de invitado, microcódigo) lo instala `in-target.sh` desde el pool. | este documento, sección «Bug #1110957» y Decisión, punto 4; `iso/preseed/early.sh:8-10,30`; `iso/preseed/preseed.cfg:89` |
| 5 | Si d-i impide el arranque de servicios en `/target` | Sí: dentro de `/target` no arranca ningún servicio durante la instalación (registro de la implementación del instalador: «d-i blocks service starts in /target»). Consecuencias en el árbol: lo que necesita MariaDB se aplaza al primer arranque (`roundcube/dbconfig-install` en `false`; con el valor por omisión la instalación sin red fallaba con `ERROR 2002`, sin socket de MariaDB, y `pkgsel` salía con 100), y `in-target.sh` solo habilita (`systemctl enable`) las unidades del primer arranque, sin arrancarlas. | registro de la implementación del instalador; `iso/preseed/debconf-product.cfg:10-17`; `iso/late/in-target.sh:164-175` |
| 6 | Cambio de etiqueta del volumen | Se cambia sin efecto en el arranque: `xorriso -volid` pone `TLANIA-0-1-ALPHA-AMD64` (la ISO de laboratorio, `LAB_VOLID`), la cadena firmada queda idéntica y las instalaciones BIOS, UEFI y UEFI + SB pasaron con la etiqueta nueva; el GRUB del netinst localiza el medio por `/.disk/id`, no por la etiqueta. | este documento, Método paso 6 y «Imagen y firmas» (`Volume id: TLANIA-0-1-ALPHA-AMD64`); `iso/build-iso.sh:81,128,427`; `iso/preseed/boot/grub.cfg:3-4` |

## Pendientes
- Instalador: probar la ISO escrita en un pendrive USB y en hardware real (incluido Hyper-V si se
  soporta): es el caso en el que `load-install-cd` podría no remontar el medio (#1110957); con ese
  resultado decidir si se puede volver a activar `08hw-detect`.
- Microcódigo: `intel-microcode`/`amd64-microcode` (non-free-firmware) no están en el pool y, sin
  `08hw-detect`, no se instalan; decidir si entran en la clausura.
- Las dos líneas `error: prohibited by secure boot policy.` del GRUB instalado bajo Secure Boot:
  identificar qué intenta cargar (probablemente un módulo o fuente de `/boot/grub` que el GRUB
  firmado no puede cargar) y eliminar la causa en la configuración de GRUB.
- La red del sistema instalado no se configura (netcfg desactivado): la define el primer arranque (NetworkManager, ver `S-NET.md`).
- El oneshot de verificación, el autologin en ttyS0 y la contraseña root aleatoria son solo de
  esta prueba; no pasan a la ISO de producción.
- El cuelgue intermitente de OVMF (2025.02-8+deb13u1 y edk2-ovmf 202608-1) con QEMU 11.1.3/KVM
  en este host (kernel 7.3.4) hace que la matriz BIOS/UEFI/SB de CI necesite reintentos en la
  etapa de firmware o un runner distinto; no se investigó la causa más allá de descartar CPU,
  número de vCPU, RAM y el propio medio (una sonda de 420 s siguió sin salida: es un cuelgue, no
  lentitud).
- La clausura se resolvió contra `debian:13` del día; reconstruir el pool por versión puntual
  (riesgo ya anotado en la investigación, sección 6).
- La traza de `rebuild*` y la ISO de control (`work/ctl/`) quedan en el área temporal; borrarlas
  cuando el instalador de producción tenga su propio proceso de construcción.
