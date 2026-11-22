# Actualizaciones

Tlania se actualiza con `apt`, como cualquier Debian 13. El sistema base son paquetes de Debian sin
modificar, de los espejos de Debian; Tlania solo añade sus propios paquetes desde su repositorio,
firmado con la clave de Tlania.

## Ruta rápida

```sh
apt update
apt full-upgrade
```

Haga antes un [respaldo](08-respaldo-restauracion.md) si la actualización incluye Asterisk o
paquetes `tlania-*`, y aplíquela fuera del horario de llamadas. Una actualización nunca reinicia
Asterisk (ver abajo).

## Qué se actualiza solo y qué no

| Qué | Cómo se actualiza |
|---|---|
| Actualizaciones de seguridad de Debian (`Debian-Security`) | Solas, cada día, con `unattended-upgrades` |
| Resto de actualizaciones de Debian | Cuando el administrador ejecuta `apt` |
| Paquetes de Tlania (origen `Tlania`) | Solo cuando el administrador actualiza: página de actualizaciones de la interfaz web o `apt` |
| Núcleo con DAHDI instalado (`tlania-dahdi-dkms`) | Nunca de forma automática |
| Reinicio del equipo | Nunca automático |
| Reinicio de Asterisk | Nunca automático: queda la marca «reinicio pendiente» |

Los archivos que aplican esta política los instala `tlania-release` como archivos propios
(`/etc/apt/apt.conf.d/52tlania-unattended-upgrades`, `/etc/needrestart/conf.d/50-tlania.conf`,
`/etc/apt/preferences.d/tlania`); ningún archivo de configuración de otro paquete se edita.
Comprobar:

```sh
apt-config dump | grep 'Origins-Pattern::'     # una sola línea: la de Debian-Security
apt-config dump | grep -E 'Automatic-Reboot|Package-Blacklist'   # Automatic-Reboot "false"
```

## Canales

El origen de Tlania está en `/etc/apt/sources.list.d/tlania.sources` (formato deb822), con
`Signed-By: /usr/share/keyrings/tlania-archive-keyring.pgp` en cada estrofa:

| Suite | Estado | Contenido |
|---|---|---|
| `tlania-13-testing` | habilitada | Tlania 0.1.0 alpha y sus actualizaciones; el único canal con paquetes durante la alfa |
| `tlania-13` | `Enabled: no` | Vacía hasta la primera versión que no sea alpha |
| `tlania-13-testing` (`deb-src`) | `Enabled: no` | Paquetes fuente |

- Los paquetes del origen `Tlania` tienen prioridad 600 (`/etc/apt/preferences.d/tlania`): ganan a
  cualquier paquete de Debian con el mismo nombre.
- Cambiar de canal es cambiar `Enabled:` en la estrofa correspondiente, a mano o desde la interfaz
  web. Una actualización de `tlania-release` conserva sus cambios en ese archivo.
- No se promete una ruta de actualización entre compilaciones alpha más allá de `apt full-upgrade`;
  una compilación alpha puede exigir reinstalar.

## Firma del repositorio

`apt` comprueba la firma de los índices con el anillo de claves
`/usr/share/keyrings/tlania-archive-keyring.pgp` (paquete `tlania-archive-keyring`); un índice
alterado se rechaza. Huella de la clave primaria:
`A6D2 4829 7AB2 E6CE E70A  5C5E 755F C777 9BC9 9E1A`.

Cuando la clave se renueve, una versión nueva de `tlania-archive-keyring` trae el certificado
actualizado con la actualización normal, firmada todavía con la subclave anterior. No hace falta
importar nada a mano.

## Reiniciar Asterisk a mano

Una actualización nunca reinicia Asterisk, para no cortar llamadas: ni la de `tlania-asterisk` ni la
de una biblioteca que use (`needrestart` lo excluye). Reinicie en una ventana sin llamadas:

```sh
asterisk -rx 'core show channels count'   # 0 llamadas activas
systemctl restart asterisk
```

## Volver a una versión anterior de un paquete de Tlania

Todas las versiones publicadas siguen en el repositorio:

```sh
apt list -a tlania-framework                 # versiones disponibles
apt install tlania-framework=<versión>       # apt pide confirmar el cambio a una versión menor
```

Más detalle (cómo llega un arreglo a `tlania-13-testing`, núcleo con DAHDI):
[`../release/updates.md`](../release/updates.md).

## Fuentes

| Dato o comando | Fuente |
|---|---|
| Base Debian sin modificar; Tlania solo añade sus paquetes | `odd/tasks/tlania-debian13.md` D23; `docs/release/updates.md:7-9` |
| Tabla de qué se actualiza solo; reinicios | `docs/release/updates.md:13-22` (T16.4); `odd/tasks/tlania-debian13.md` D46 |
| Archivos de la política y prueba (`apt-config dump`, needrestart sin reiniciar el stub `asterisk.service`) | `docs/release/updates.md:26-43`; `odd/tasks/tlania-debian13/phase-16-apt-repo-release.md` T16.4 Evidencia (28c886c: 8/0) |
| `tlania.sources`: estrofas, `Signed-By`, `Enabled:` | `tlania-release/src/tlania.sources:1-16`; `phase-16-apt-repo-release.md` T16.1 |
| Prioridad 600 | `phase-16-apt-repo-release.md` T16.1 (`src/tlania.pref`) |
| `apt-get update` con el origen firmado y `tlania.sources`: 0, prioridad 600, índice alterado rechazado | `phase-16-apt-repo-release.md` T16.1 Evidencia (28c886c, ejecución 44982618963) |
| Cambio de canal conservado al actualizar (ucf) | `phase-16-apt-repo-release.md` T16.1 Evidencia; `docs/release/repository.md:186-192` |
| Sin ruta prometida entre compilaciones alpha; `apt full-upgrade` | `docs/release/updates.md:66-75` |
| Huella y anillo de claves | `docs/release/key-rotation.md:14,18`; `odd/tasks/tlania-debian13.md` D35; `docs/debian/spikes/S-KEY.md` |
| Renovación de la clave por el paquete del anillo | `docs/release/key-rotation.md:99-106` |
| Reiniciar Asterisk; volver a una versión anterior | `docs/release/updates.md:77-99` |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `apt update` + `apt full-upgrade` ejecutados en la VM instalada contra el repositorio publicado | T19.3 |
| Comprobación de la política en el sistema de costura (`Origins-Pattern` = 1, Asterisk sin reinicio tras `apt-get upgrade`) | T15.5 |
