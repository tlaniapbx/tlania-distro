# Tlania 1.0: notas de la versión

Fecha: `<<T11.7: fecha de publicación>>`

Tlania 1.0 es la primera versión de Tlania, una distribución de central telefónica (PBX) de
software libre basada en Issabel, construida para AlmaLinux OS 10. Se instala desde una ISO sin
conexión a Internet o con un netinstall sobre AlmaLinux 10, y reemplaza en sitio a un Issabel
modernizado sobre AlmaLinux 10.

Tlania se distribuye con paquetes de AlmaLinux OS 10; Tlania no es AlmaLinux OS ni está respaldada
por la AlmaLinux OS Foundation.

## Lo esencial

| Tema | Resumen |
|---|---|
| Base | AlmaLinux OS 10.3 sin modificar, SELinux `enforcing` |
| Telefonía | Asterisk 24.0.0 LTS empaquetado por Tlania (`tlania-asterisk`), solo PJSIP |
| Instalación | ISO sin red (modo texto por defecto) y netinstall |
| Nombres | Todo lo que se llamaba `issabel` se llama `tlania` (paquetes, rutas, comandos, servicios, tablas) |
| Nube | Sin servicios de Issabel: Tlania no contacta servidores de Issabel |
| Actualización | En sitio desde Issabel modernizado en AlmaLinux 10; desde Issabel 5 (Rocky 8) por respaldo y restauración |

## Versiones

| Componente | Versión |
|---|---|
| Sistema operativo | AlmaLinux OS 10.3 (kernel 6.12) |
| Asterisk | 24.0.0 (pjproject 2.17 incluido), paquete `tlania-asterisk` 24.0.0 |
| PHP, instalaciones nuevas | 8.4 de AppStream (`php8.4-*`, 8.4.27 al publicar) |
| PHP, sistemas actualizados desde Issabel modernizado | 8.5 de Remi (se conserva; la actualización no cambia PHP) |
| MariaDB | 11.8 |
| Roundcube (webmail, EPEL 10) | 1.6.20 |
| Componentes de Tlania | Continúan la numeración de los componentes de Issabel modernizado (por ejemplo `tlania-framework` 5.0.0-27); "Tlania 1.0" es la versión del producto, en `tlania-release` |

Lista completa de paquetes y versiones de la ISO: `<<T9.4: lista de paquetes con origen>>`.

## Cambios incompatibles respecto de Issabel

### Nombres

| Antes (Issabel) | Ahora (Tlania) |
|---|---|
| Paquetes `issabel-*`, `issabelPBX`, `issabel-control-panel` | `tlania-*`, `tlaniaPBX`, `tlania-control-panel` (con `Obsoletes`/`Provides` de los nombres viejos) |
| `/etc/issabel.conf`, `/etc/issabelpbx.conf`, `/etc/asterisk/issabelpbx.conf`, `/etc/issabel.key` | `/etc/tlania.conf`, `/etc/tlaniapbx.conf`, `/etc/asterisk/tlaniapbx.conf`, `/etc/tlania.key` |
| `/usr/share/issabel`, `/var/lib/issabel`, `/var/log/issabel`, `/var/log/asterisk/issabelpbx.log` | `/usr/share/tlania`, `/var/lib/tlania`, `/var/log/tlania`, `/var/log/asterisk/tlaniapbx.log` |
| Comandos `issabel-*` (por ejemplo `issabel-admin-passwords`, `/usr/bin/issabel-helper`) | `tlania-*` (`tlania-admin-passwords`, `/usr/bin/tlania-helper`) |
| Servicios `issabel-firewall`, `issabel-portknock`, `issabel-firstboot`, `issabel-geoip-update.timer` | `tlania-firewall`, `tlania-portknock`, `tlania-firstboot`, `tlania-geoip-update.timer` |
| Tablas MariaDB `issabelpbx_settings`, `issabelpbx_log`, `issabelpbx_users`, `issabelpbx_users_settings` | `tlaniapbx_*` (la migración las renombra) |
| Tabla nftables `inet issabel`, módulo SELinux `issabel`, jails `issabel-gui`, acción `nftables-issabel` | `inet tlania`, `tlania`, `tlania-gui`, `nftables-tlania` |
| Respaldos `issabelbackup-*.tar` | `tlaniabackup-*.tar` (Tlania restaura los dos) |
| AGI `issabel-tts.agi`, contexto `issabel-conference-booking` | `tlania-tts.agi`, `tlania-conference-booking` |

Revise los archivos propios (`/etc/asterisk/*_custom.conf`, scripts, crons) que usen los nombres
viejos: la migración solo los reporta, no los edita. Lista completa: `rename/map.tsv`.

### Sesiones

La cookie de sesión cambia de nombre (`tlaniaSession`): después de actualizar, todos los usuarios
web inician sesión una vez más.

### Integraciones

| Cambio | Qué hacer |
|---|---|
| Espacio de nombres SOAP: `urn:tlania:webservices` (antes `cloud.issabel.org/webservices`) | Actualizar los clientes SOAP |
| Doble factor: el emisor del código TOTP pasa a "Tlania" | Nada: es solo la etiqueta; los códigos ya enrolados siguen siendo válidos |
| Agenda de los teléfonos: nombre "Tlania Phonebook - Internal" | Se actualiza al reaprovisionar; las URL de aprovisionamiento no cambian |

### Funciones de Issabel eliminadas o desactivadas

| Función | En Tlania 1.0 |
|---|---|
| Registro en la nube de Issabel (módulo de registro) | Eliminado |
| Registro de tarjetas en el applet de hardware de telefonía | Eliminado (detección local solamente) |
| Repositorio de módulos en línea (`MODULE_REPO`) e identificador de instalación | Vacío por defecto; la actualización vacía un valor que apunte a Issabel. Los módulos se actualizan con `dnf`; la carga local de módulos sigue funcionando |
| Noticias del panel | Fuente de noticias configurable, por defecto las versiones de Tlania; se puede desactivar |
| Noticias y eventos de Issabel enviados a los teléfonos | Eliminados |
| Detección automática de IP pública (SIP NAT) | Requiere configurar `NAT_IP_DETECTION_URL` (vacío por defecto); la IP externa manual no cambia |
| Listas RBL (packetbl) | Desactivadas por defecto; lista configurable |
| Mapa GeoIP | Se calcula en el servidor con la base local (el navegador ya no consulta servicios externos) |
| Diálogo de Patreon del primer arranque | Eliminado |

### Sistema

- **Firewall:** en instalaciones nuevas el firewall de Tlania reemplaza a firewalld en el primer
  arranque.
- **PHP:** las instalaciones nuevas fijan `excludepkgs=php*-8.3.*` en `/etc/dnf/dnf.conf` para no
  pasar a PHP 8.3 al instalar extensiones.
- **Sin chan_sip:** Asterisk 24 solo tiene PJSIP; las troncales y extensiones `chan_sip` se
  recrean como PJSIP.

## Límites conocidos

- **Sin DAHDI:** las tarjetas telefónicas (FXO/FXS, E1/T1) no funcionan en 1.0; DAHDI está
  planificado para 1.1. Use pasarelas SIP.
- **Panel de operador:** funciona, con una interfaz antigua (jQuery 1.8.3, Ember 1.5.1); rediseño
  después de 1.0.
- **Sin probar por falta de equipo:** migración desde Issabel 5 en Rocky 8, proveedor SIP de
  Internet, correo hacia Internet, teléfonos Digium serie D, tarjetas DAHDI.
- **Fuera de 1.0:** `callcenter`, `ai_assistant`, `addons`, `ledcontrol`.
- **GeoIP:** necesita una clave de MaxMind.

Lista completa: manual, [Límites conocidos](../manual/15-limites-conocidos.md).

## Descarga y verificación

| Archivo | SHA-256 |
|---|---|
| `<<T9.4: nombre del archivo ISO>>` | `<<T11.7: suma SHA-256 de la ISO>>` |

Tamaño: `<<T9.4: tamaño de la ISO>>`. Descarga: `<<T11.7: URL de descarga>>`.

Clave de firma de Tlania (`SHA256SUMS.asc`, paquetes y repositorio):

```
Tlania Release Signing Key (https://github.com/tlaniapbx/tlania-distro)
Primaria:          A6D2 4829 7AB2 E6CE E70A  5C5E 755F C777 9BC9 9E1A  (RSA-4096, vence 2031-11-20)
Subclave de firma: F612 2142 67D8 87A1 4FCB  03FA 8FB5 7350 DD0C F4F7  (RSA-4096, vence 2028-11-20)
```

Verificación paso a paso: manual, [Descarga y verificación](../manual/02-descarga-y-verificacion.md).

## Actualizar desde Issabel modernizado (AlmaLinux 10)

1. Respaldo completo, copiado fuera del servidor (y una instantánea si es una VM).
2. Instalar la versión puente de los paquetes `issabel-*`: `<<T7.10>>`.
3. `tlania-migrate-from-issabel --check`, luego `--prepare`.
4. Añadir el repositorio de Tlania y ejecutar `dnf upgrade`: `<<T7.10>>`.
5. `tlania-migrate-from-issabel --finish` (corre solo al final de `dnf`) y `--status`.
6. Iniciar sesión de nuevo en la web y revisar la lista de archivos propios con nombres viejos.

Detalles y recuperación ante interrupciones: manual,
[Actualización desde Issabel](../manual/07-actualizacion-desde-issabel.md).

Desde Issabel 5 en Rocky Linux 8: respaldo en Issabel 5, instalación nueva de Tlania y
restauración (no probado en el laboratorio).

## Créditos

Tlania está basada en Issabel (y antes en Elastix). Modernización y distribución Tlania: Evert
Daniel Romero Garrido. Licencias, marcas y oferta de código fuente: [`LEGAL.md`](../../LEGAL.md).

## Fuentes

| Dato | Fuente |
|---|---|
| Versiones (AlmaLinux 10.3, Asterisk 24.0.0, pjproject 2.17, PHP, MariaDB 11.8) | spec S7 y decisiones D8, D9 del plan; `docs/installer/prototypes.md:128`; `tlaniaPBX/docs/modernization/install-el10/00-servidor.md:37-38` |
| Roundcube 1.6.20 | `tlaniaPBX/docs/modernization/install-el10/12-pruebas-modulos.md:207` |
| Numeración de componentes | decisión D5 |
| Tabla de nombres | `rename/map.tsv:36-87` |
| Cookie y relogin | `rename/map.tsv:67-69` |
| `*_custom.conf` solo reportados | decisión D18 |
| SOAP, MODULE_REPO, registro, hardware, RBL, NAT, feeds | `odd/tasks/tlania-distro/phase-03-external-endpoints.md:103` y T3.1-T3.11 |
| Emisor TOTP | `phase-03-external-endpoints.md` T3.10 |
| Agenda de teléfonos y URL de aprovisionamiento | `rename/map.tsv:87`; `rename/inventory.md:55` |
| Firewall en el primer arranque | `odd/tasks/tlania-distro/phase-02-packaging.md` T2.6 |
| `excludepkgs` | `docs/installer/prototypes.md:147-161` |
| chan_sip | `tlaniaPBX/docs/modernization/ASTERISK24_COMPATIBILITY.md:25-27` |
| Límites | decisiones D13, D14; `odd/tasks/tlania-distro/phase-12-post-release.md` T12.1, T12.2; `tlaniaPBX/docs/modernization/MODERNIZATION_STATUS.md:62-67` |
| Clave | `docs/release/key-rotation.md:71-75` |
| Pasos de actualización | `odd/tasks/tlania-distro/phase-07-upgrade-migration.md` T7.2, T7.3, T7.10 |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `<<T11.7: fecha de publicación>>`, `<<T11.7: suma SHA-256 de la ISO>>`, `<<T11.7: URL de descarga>>` | T11.7 |
| `<<T9.4: lista de paquetes con origen>>`, `<<T9.4: nombre del archivo ISO>>`, `<<T9.4: tamaño de la ISO>>` | T9.4 |
| `<<T7.10>>` (×2) | T7.10 (`docs/upgrade/from-issabel.md`) |
