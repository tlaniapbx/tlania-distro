# 06 — Evaluación del instalador por distribución

Fecha: 2026-11-14. Evaluación documental (sin construir nada) de cómo armar un instalador equivalente al de Issabel 5 sobre cada distribución candidata de [05-distro-evaluation.md](05-distro-evaluation.md). Lo marcado **no verificado** debe confirmarse con un prototipo.

## 1. Cómo es hoy el instalador de Issabel 5

Issabel 5 se instala de dos formas, más un paso de primer arranque:

| Pieza | Qué es | Evidencia |
|---|---|---|
| **ISO** `issabel5-USB-DVD-x86_64-20261021.iso` | **Remaster de un DVD de Rocky 8**: repositorio local + kickstart + branding, reempaquetado con `xorriso` 1.4.8 e `implantisomd5`. No usa pungi ni lorax. Volume ID `Issabel5-x86_64`. | Descarga en SourceForge (`https://sourceforge.net/projects/issabelpbx/rss?path=/`); cabecera del ISO leída directamente |
| **Script** `issabel5-netinstall.sh` | Sobre un Rocky 8 ya instalado: menús `dialog` (elige Asterisk 16/18/20), desactiva SELinux, agrega los repos `mirror.issabel.org` (Issabel, Issabel5, commercial-addons) con `RPM-GPG-KEY-Issabel`, instala Remi y `dnf module enable php:remi-7.4`, activa powertools y devel, y hace `yum install` de dos listas de paquetes. | Mismo listado de SourceForge |
| **firstboot** (`firstboot/` en este workspace) | Script SysV (`chkconfig: 2345`) que en el primer arranque pide con `dialog` las contraseñas de MariaDB y del admin web (`issabel-admin-passwords`, PHP de 1173 líneas), ejecuta los SQL de `/var/spool/issabel-mysqldbscripts/` y puede activar el firewall. | `firstboot/issabel-firstboot`, `firstboot/issabel-firstboot.spec` |

**El código que construye el ISO (kickstart, branding, script de build) no es público.** No está en IssabelFoundation ni en los repos de este workspace. El único kickstart público es `PXE-Server-Centos-7/ks/centos7-ks.cfg` (CentOS 7, era Issabel 4). El nuevo instalador hay que diseñarlo desde cero, aunque el método es conocido.

## 2. Qué debe tener el nuevo instalador

1. **ISO offline:** instala el sistema operativo + Issabel sin internet (todos los paquetes en el ISO), con pocas preguntas: disco, red y contraseña de root.
2. **Branding:** nombre y menú de arranque de Issabel.
3. **Script de instalación por red** para servidores ya instalados (el equivalente a `netinstall.sh`).
4. **firstboot modernizado:** unidad systemd en lugar de SysV, sin `/etc/sysconfig/network` ni `chkconfig`.
5. **Construcción en CI** reproducible, con repositorio de paquetes firmado (GPG).
6. **Secure Boot:** arrancar con el shim firmado de la distribución; los módulos DAHDI necesitan DKMS + inscripción MOK.
7. **Hardware viejo:** que arranque en CPUs sin AVX2 (x86-64-v2).

## 3. Herramientas por distribución

### AlmaLinux 10 (x86_64 y x86_64_v2)

- **Herramientas disponibles en AppStream 10.2:** `lorax` 40.5 (incluye `mkksiso`), `createrepo_c`, `xorriso` 1.5.6, `anaconda` 40.22, `image-builder` 52, `osbuild-composer` 164.
- **ISOs oficiales:** boot, dvd y minimal para **x86_64 y x86_64_v2** (https://repo.almalinux.org/almalinux/10/isos/x86_64_v2/).
- **Método recomendado** (el mismo de Issabel 5, actualizado):
  1. Repositorio local: RPMs de Issabel + clausura de dependencias (`dnf download --resolve`) + `createrepo_c` y comps.
  2. `mkksiso --ks issabel.ks -a repo/ -c "inst.text" AlmaLinux-10-minimal.iso issabel-10.iso` (https://mankier.com/1/mkksiso).
  3. Si hace falta un menú GRUB propio: remaster manual con `xorriso -as mkisofs` + `implantisomd5`, como BlueOnyx.
  4. Repetir para x86_64 y x86_64_v2 (dos ISOs).
- **Cambios de Anaconda en EL10** (https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html/considerations_in_adopting_rhel_10/installer-and-image-creation):
  - Se eliminó VNC (`vnc`, `inst.vnc*`) y se reemplazó por RDP (`inst.rdp`).
  - Se eliminaron `pwpolicy` y `%anaconda`.
  - Desapareció `/isolinux`; el arranque está en `/boot`.
- **Branding** con `product.img` / `/etc/anaconda/profile.d`: **no verificado** en EL10.
- **Precedente:** BlueOnyx 5212R construye un ISO propio sobre Alma 10 minimal (~1.300 RPMs, menús GRUB, kickstarts, xorriso + implantisomd5). Reporta que las opciones de xorriso costaron mucho y que esperaba roturas con 10.1 (https://www.blueonyx.it/news/5212r-custom-almalinux-10-iso-building.html).
- **Descartado para Issabel:** `bootc` / image-builder `anaconda-iso`, porque instala un sistema basado en imagen, incompatible con una PBX que se actualiza con dnf en sitio.

### Debian 13

- **Instalador:** debian-installer con preseed (https://www.debian.org/releases/trixie/example-preseed.txt).
- **Método recomendado** (el de Sangoma para FreePBX):
  1. Pool de paquetes firmado con reprepro o aptly.
  2. Remaster del netinst o DVD-1 con `xorriso`, con `preseed.cfg` dentro del initrd.
  3. `late_command` / Ansible para la post-instalación.
  - Referencia: `freepbx/sngfd12` (`abuild-fpbx-installer-iso -i debian-12.8.0-amd64-netinst.iso`), que también genera un tar para PXE (https://github.com/freepbx/sngfd12).
- **Riesgos:**
  - simple-cdd 0.6.9 falló en trixie (bug grave de agosto de 2025; corrección no verificada).
  - Regresión: un `late_command` que copia `sources.list` pierde las entradas cdrom (https://lists.debian.org/debian-boot/2025/08/msg00095.html).
  - La interfaz de d-i es anticuada.

### Alma / Rocky 9

- Las mismas herramientas que EL10, más maduras: todavía tiene `isolinux` y VNC. Es el salto más corto desde el método actual (Rocky 8).
- Problema: la vida útil restante es la más corta de las opciones EL.

### Ubuntu 24.04 / 26.04

- **Instalador:** subiquity con autoinstall (`autoinstall.yaml` en la raíz del ISO, o cloud-init NoCloud) + pool "extra" generado con `apt-ftparchive` (https://canonical-subiquity.readthedocs-hosted.com/en/latest/tutorial/providing-autoinstall.html). d-i ya no existe para Server.
- **Riesgos:**
  - curtin falla al instalar paquetes desde el cdrom (LP 2080745).
  - 26.04: kernel HWE/OEM por defecto, bug de md-RAID y conflicto entre dracut y netplan.
  - Cubic depende de interfaz gráfica, así que no sirve para CI.

### Rocky 10

- Igual que Alma 10, pero **sin ISO x86_64_v2**: "RL 10 no longer supports hardware at the x86-64-v2 microarchitecture level" (https://docs.rockylinux.org/release_notes/10_1/).

## 4. Cómo lo hacen otras PBX

| Proyecto | Base | Método |
|---|---|---|
| FreePBX 17 | Debian 12 | Script `sng_freepbx_debian_install` **y** ISO SNGDEB (remaster del netinst con xorriso + Ansible). FreePBX 18 sobre Debian 13: beta ~sep 2026, GA ~ene 2027. |
| Incredible PBX 2026 | Debian 13 | Solo script, más imágenes OVA y Proxmox |
| VitalPBX 4.5 | Debian 12 | ISO netinst propio (requiere internet) o script |
| Wazo | Debian 12 | Ansible, sin ISO |
| MiRTA PBX | CentOS/Stream 9 | Solo script |
| ViciBox 12 | openSUSE | KIWI en OBS |
| BlueOnyx 5212R | AlmaLinux 10 | ISO remasterizado + pipeline con mock/lorax (no verificado) |

**Patrón:** todos tienen script de instalación. Los que además tienen ISO **remasterizan el ISO oficial** de la distribución; nadie compila la distribución desde cero. Es lo mismo que ya hace Issabel 5.

## 5. Comparativa

| Distribución | Herramientas | Esfuerzo | ISO offline | Branding | Desatendido | CI | Secure Boot | Hardware v2 | Precedente PBX |
|---|---|---|---|---|---|---|---|---|---|
| **AlmaLinux 10** | mkksiso / xorriso + createrepo_c + kickstart | Medio | ✅ | ✅ GRUB, volume ID; product.img no verificado | ✅ | ✅ (mkksiso quizá requiere `--privileged`) | ✅ shim de Alma; MOK para DAHDI | ✅ ISO v2 oficial | BlueOnyx; método actual de Issabel |
| **Debian 13** | xorriso + preseed + reprepro/aptly | Medio | ✅ | ⚠️ medio | ✅ | ✅ sin privilegios | ✅ shim de Debian; MOK | ✅ | **FreePBX, VitalPBX, Incredible PBX** |
| Alma/Rocky 9 | mkksiso / xorriso + kickstart | Bajo-medio | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | Issabel 5 (EL8) casi idéntico |
| Rocky 10 | mkksiso / xorriso + kickstart | Medio | ✅ | ✅ | ✅ | ✅ | ✅ | ❌ solo v3 | Ninguno |
| Ubuntu 24.04 | xorriso + autoinstall + pool extra | Medio | ⚠️ parcial (bugs de curtin) | ⚠️ medio | ✅ | ✅ | ✅ shim de Canonical | ✅ | Ninguno |
| Ubuntu 26.04 | xorriso + autoinstall + pool extra | Medio-alto | ⚠️ parcial | ⚠️ medio | ⚠️ bugs de versión nueva | ✅ | ✅ | ✅ | Ninguno |

## 6. Puntaje combinado (distribución + instalador)

Escala 1–5 por criterio de instalador. El puntaje de distribución sale de `05-distro-evaluation.md`. Combinado = 70 % distribución + 30 % instalador.

| Criterio del instalador (peso) | Alma 10 | Debian 13 | Alma/Rocky 9 | Rocky 10 | Ubuntu 24.04 | Ubuntu 26.04 |
|---|---|---|---|---|---|---|
| Continuidad con el método actual de Issabel (25) | 5 | 3 | 5 | 5 | 2 | 2 |
| ISO offline confiable (25) | 5 | 5 | 5 | 5 | 3 | 2 |
| Madurez y estabilidad de las herramientas (20) | 3 | 4 | 5 | 3 | 3 | 2 |
| Precedente PBX (15) | 3 | 5 | 4 | 2 | 1 | 1 |
| Hardware viejo / un solo build (15) | 4 | 5 | 5 | 1 | 5 | 5 |
| **Instalador /100** | **83** | **86** | **97** | **71** | **55** | **46** |
| Distribución /100 (doc 05) | 81 | 78 | 77 | 62 | 69 | 70 |
| **Combinado** | **82** | **80** | **83** | **65** | **65** | **63** |

"Hardware viejo / un solo build": Alma 10 cubre equipos v2 pero obliga a construir dos ISOs; Debian y Ubuntu cubren todo con uno solo.

**Actualización 2026-11-14 — el equipo confirmó hardware moderno (con AVX2):** el criterio "hardware viejo / un solo build" pasa a 5 para Alma 10 (basta un ISO x86_64) y para Rocky 10.

| | Instalador | Distribución | Combinado |
|---|---|---|---|
| Alma/Rocky 9 | 97 | 77 | 83.0 (solo prototipo) |
| **AlmaLinux 10** | **86** | 81 | **82.5** |
| Debian 13 | 86 | 78 | 80.4 |
| Rocky 10 | 83 | 71 | 74.6 |
| Ubuntu 24.04 | 55 | 69 | 64.8 |
| Ubuntu 26.04 | 46 | 70 | 62.8 |

Con hardware moderno, la sección 7 se simplifica: un solo ISO x86_64 y una sola prueba de arranque en QEMU (`-cpu Haswell` o superior).

**Lectura (con la tabla original):**
- **Alma/Rocky 9 tiene el mejor instalador:** es casi el mismo proceso que el de Issabel 5 sobre Rocky 8. Pero como distribución vence pronto (soporte activo hasta 2027-05, PHP tope 8.3). Sirve como **escalón de prototipo**, no como destino.
- **Debian 13 tiene mejor instalador que Alma 10** (86 contra 83): un solo ISO para todo hardware, herramientas estables y el precedente de FreePBX.
- **AlmaLinux 10 sigue siendo el mejor destino final** sumando las dos dimensiones (82 contra 80), porque pesa más la distribución (conservar RPM, actualización en sitio). La diferencia es chica: con estos números, la decisión entre ambas depende de las tres preguntas de la sección 9 de `05-distro-evaluation.md`.

## 7. Recomendación de diseño (AlmaLinux 10)

1. **Repositorio:** `repo.issabel` propio con los RPM de Issabel, Asterisk 24, DAHDI (rama master, DKMS), hylafax+/iaxmodem/festival/libpri empaquetados, firmado con GPG. Builds para x86_64 y x86_64_v2, y `BUILD_NATIVE` desactivado en Asterisk.
2. **ISO:** Alma 10 minimal (v3 y v2) + repo local + `issabel.ks`, armado con `mkksiso`. Pide solo disco, red y root. El `%post` instala `@issabel`, activa servicios y deja firstboot listo.
3. **Script `issabel-netinstall.sh` para Alma 10:** agrega el repo, `dnf install @issabel`. **Sin Remi**, porque PHP 8.3/8.4 viene de AppStream. Y sin desactivar SELinux: escribir la política.
4. **firstboot:** convertir a unidad systemd `issabel-firstboot.service` (oneshot, `ConditionPathExists` de un archivo marcador), quitar la dependencia de `/etc/sysconfig/network` y `chkconfig`, mantener `dialog` en tty1.
5. **CI:** GitHub Actions con contenedor `almalinux:10` (`--privileged` si `mkksiso` lo requiere) que construye RPMs → repo → dos ISOs → `implantisomd5` → checksums firmados. Prueba de arranque automatizada en QEMU con CPU v2 (`-cpu Nehalem`) y v3 (`-cpu Haswell`).
6. **Migración de la base instalada:** documentar Rocky 8 → Alma 8 (almalinux-deploy) → ELevate 8→9→10. No va en el ISO.

**Si se eligiera Debian 13:** mismo diseño copiando `freepbx/sngfd12` (netinst + preseed + pool aptly + Ansible). Es una sola ISO para todo hardware, pero hay que reempaquetar todo a `.deb`.

## 8. Riesgos a validar con un prototipo

| Riesgo | Distribución | Cómo validarlo |
|---|---|---|
| Branding con `product.img` en Anaconda EL10 | Alma 10 | Prototipo de ISO con mkksiso + product.img |
| El layout del ISO cambia entre versiones menores (10.1 → 10.2) | Alma 10 | Build de CI contra cada nueva versión menor |
| `mkksiso` necesita loop devices en contenedor | Alma 10 | Probar en runner con y sin `--privileged` |
| Instalación remota solo por RDP (sin VNC) | Alma 10 | Documentar `inst.rdp` para soporte técnico |
| Firma de los módulos DAHDI con Secure Boot | Todas | Probar inscripción MOK en hardware real |
| simple-cdd / cdrom en `sources.list` | Debian 13 | Usar remaster con xorriso en lugar de simple-cdd |
