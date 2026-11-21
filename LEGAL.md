# Aviso legal de Tlania

## English summary

- **What Tlania is:** a free software PBX distribution derived from Issabel (itself derived from
  Elastix), built for AlmaLinux OS 10. Modernization and Tlania distribution: Evert Daniel Romero
  Garrido.
- **Licenses:** every component keeps its original license; nothing was relicensed. Issabel/Elastix
  code is GPL-2.0-only and GPL-3.0-or-later (per file header), issabelPBX is GPL-2.0-or-later and
  GPL-3.0-or-later (FreePBX 2.x lineage), Asterisk is GPL-2.0-only, new Tlania code is
  GPL-3.0-or-later. The license text of each repository is in its `LICENSE`/`COPYING` file.
- **Trademarks:** Tlania is distributed with packages of AlmaLinux OS 10; Tlania is not AlmaLinux
  OS and is not endorsed by the AlmaLinux OS Foundation. AlmaLinux is a trademark of the AlmaLinux
  OS Foundation. Asterisk is a trademark of Sangoma Technologies. Issabel and Elastix belong to
  their respective owners. Tlania is not affiliated with any of them.
- **Source code:** source RPMs for every Tlania binary are in the signed dnf repository
  (`el10/SRPMS`), and the source of every Tlania component is in its public Git repository.
  Packages from AlmaLinux OS and EPEL keep their own source offers.
- **No warranty:** Tlania is provided "as is", without any warranty, as stated in the GNU GPL.

El texto en español que sigue es el aviso completo.

## Qué es Tlania

Tlania es una distribución de central telefónica (PBX) de software libre basada en Issabel, que a
su vez deriva de Elastix, construida para AlmaLinux OS 10. Modernización y distribución Tlania:
Evert Daniel Romero Garrido.

## Linaje

| Proyecto | Titular | Relación |
|---|---|---|
| Elastix | PaloSanto Solutions S.A. | Origen de Issabel |
| Issabel | Issabel Foundation y colaboradores | Origen de Tlania |
| FreePBX 2.x | sus respectivos autores | Origen de issabelPBX (hoy `tlaniaPBX`) |
| AlmaLinux OS 10 | AlmaLinux OS Foundation | Sistema operativo con el que se distribuye Tlania, sin modificar |
| Asterisk | Sangoma Technologies | Motor de telefonía, empaquetado como `tlania-asterisk` |

Los créditos y avisos de copyright originales se conservan en las cabeceras de cada archivo, en el
historial de Git y en los `%changelog` de los paquetes. El texto de linaje está en `NOTICE`.

## Licencias

Ningún archivo se cambió de licencia. Cada repositorio conserva sus textos de licencia (`LICENSE`,
`COPYING`, `NOTICE`, `THIRD_PARTY.md`).

| Parte | Licencia |
|---|---|
| Módulos de Issabel/Elastix (framework, pbx, system, security, email_admin, reports, storage...) | GPL-2.0-only (cabeceras de Elastix) y GPL-3.0-or-later (cabeceras de Issabel 4/5), según cada archivo |
| tlaniaPBX (linaje FreePBX 2.x) | GPL-2.0-or-later y GPL-3.0-or-later |
| agenda, endpointconfig2, my_extension, extras, panel de operador | GPL-2.0-only |
| geoip, packetbl | GPL-2.0-or-later (geoip incluye geoip-api-c, LGPL-2.1-or-later) |
| firstboot, config_helpers, portknock, prosody-auth | GPL-3.0-or-later |
| Asterisk (`tlania-asterisk`) | GPL-2.0-only, con el texto de excepciones de Digium/Sangoma del paquete original |
| Código nuevo de Tlania (tlania-release, renombrador, scripts de construcción) | GPL-3.0-or-later |
| Bibliotecas incluidas de terceros (Smarty, PEAR, Ember, Handlebars...) | Su propia licencia, conservada junto al código incluido (`THIRD_PARTY.md` donde existe) |
| Paquetes de AlmaLinux OS y EPEL | Su propia licencia (campo `License` de cada paquete) |

La tabla completa, con la evidencia por repositorio, está en `docs/baseline/licenses.md`.

## Marcas

- Tlania se distribuye con paquetes de AlmaLinux OS 10; Tlania no es AlmaLinux OS ni está
  respaldada por la AlmaLinux OS Foundation. AlmaLinux es una marca de la AlmaLinux OS Foundation.
- Asterisk es una marca de Sangoma Technologies.
- Issabel y Elastix pertenecen a sus respectivos titulares.
- Tlania no está afiliada a la AlmaLinux OS Foundation, a Sangoma, a la Issabel Foundation ni a
  PaloSanto Solutions.

Uso de las marcas en la distribución:

| Punto | Cómo se cumple |
|---|---|
| Sistema operativo | Paquetes de AlmaLinux OS 10 sin modificar (`almalinux-release`, `almalinux-logos`, kernel, shim, GRUB); `/etc/os-release` sigue diciendo AlmaLinux. Tlania añade sus propios paquetes `tlania-release` y `tlania-branding` |
| Instalador | Arranca en modo texto por defecto, sin logotipos de AlmaLinux en pantalla. `<<U2: aplicar la respuesta de AlmaLinux si llega; si no, se mantiene esta configuración conservadora (D2)>>` |
| Logotipos | Los logotipos de Issabel se reemplazan por los de Tlania |
| Nombre | El producto se llama Tlania; "Issabel" solo aparece en créditos, avisos de copyright, historiales y en el código que migra instalaciones y respaldos de Issabel |

## PHP y Remi

La ISO y las instalaciones nuevas usan el PHP 8.4 de AlmaLinux AppStream: no incluyen paquetes de
Remi. Los servidores actualizados desde Issabel modernizado que ya usaban PHP 8.5 de Remi lo
conservan; esos paquetes vienen del repositorio de Remi, no de Tlania.

## Oferta de código fuente

- **Paquetes fuente:** todo paquete binario que publica Tlania tiene su SRPM en el repositorio
  firmado `https://tlaniapbx.github.io/tlania-repo/el10/SRPMS/` (repositorio `tlania-source` de
  `tlania.repo`, deshabilitado por defecto).
- **Repositorios Git públicos:** `https://github.com/tlaniapbx/tlania-distro` y un repositorio
  `tlania-*` por componente `<<T11.6: lista final de URL públicas>>`.
- **ISO:** la raíz de la ISO incluye `LICENSE`, `NOTICE` y `SOURCES.md` con el origen de cada
  paquete `<<T9.4/T8.6: confirmar contenido>>`.
- Los paquetes de AlmaLinux OS y EPEL incluidos en la ISO tienen su código fuente en los
  repositorios de esos proyectos `<<T8.6: oferta de fuentes para los paquetes de terceros en la ISO>>`.

## Privacidad

Tlania no envía datos a Issabel ni a terceros: se eliminaron el registro en la nube, el
identificador de instalación del actualizador de módulos y las consultas a servidores de Issabel.
Las funciones que consultan servicios externos (noticias, detección de IP pública, listas RBL)
están desactivadas o apuntan a valores configurables.

## Garantía

Tlania se distribuye con la esperanza de que sea útil, pero **sin ninguna garantía**, ni siquiera
la garantía implícita de comerciabilidad o de idoneidad para un propósito particular. Ver la GNU
General Public License.

## Fuentes de este aviso

| Dato | Fuente |
|---|---|
| Linaje, créditos, frase de AlmaLinux | `NOTICE:1-12`; decisión D1 |
| Licencias por repositorio | `docs/baseline/licenses.md:10-34` |
| Sistema operativo sin modificar, `tlania-release`, `/etc/os-release` | decisión D1; `tlania-release/README.md:13-20` |
| Modo texto sin logotipos | decisión D2; `docs/installer/prototypes.md:92,111-121` |
| Logotipos de Tlania | decisión D15 |
| Lista de excepciones del nombre Issabel | spec S9 del plan |
| PHP de AppStream, Remi conservado | decisión D9 (revisada, respuesta U3 del usuario 2026-11-20); `docs/installer/prototypes.md:128` |
| SRPM en `el10/SRPMS`, `tlania-source` | `docs/release/repository.md:12,16`; `tlania-release/src/tlania.repo:13-19` |
| `LICENSE`/`NOTICE`/`SOURCES.md` en la ISO | `odd/tasks/tlania-distro/phase-09-installer.md` T9.4 ("Outputs") |
| Sin llamadas a Issabel | decisión D12; `odd/tasks/tlania-distro/phase-03-external-endpoints.md` T3.1-T3.9 |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `<<U2: ...>>` | T11.3 con la respuesta de AlmaLinux (U2) |
| `<<T11.6: lista final de URL públicas>>` | T11.6 |
| `<<T9.4/T8.6: confirmar contenido>>`, `<<T8.6: oferta de fuentes ...>>` | T8.6, T9.4 |
