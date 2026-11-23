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
| Paquetes de Tlania (origen `Tlania`) | Solo cuando el administrador actualiza: **Sistema → Actualizaciones → Paquetes** (*System → Updates → Packages*) o `apt` |
| Núcleo con DAHDI instalado (`tlania-dahdi-dkms`) | Nunca de forma automática |
| Reinicio del equipo | Nunca automático |
| Reinicio de Asterisk | Nunca automático: `needrestart -b` lo informa como servicio pendiente de reinicio |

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
- Cambiar de canal es cambiar `Enabled:` en la estrofa correspondiente, a mano o desde
  **Sistema → Canal Beta** (*System → Beta Channel*), que activa o desactiva la suite
  `tlania-13-testing`. Una actualización de `tlania-release` conserva sus cambios en ese archivo.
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
de una biblioteca que use (`needrestart` lo excluye). Para saber si Asterisk usa una biblioteca ya
reemplazada (en esta versión no hay un aviso en la interfaz web):

```sh
needrestart -b                            # NEEDRESTART-SVC: asterisk.service si hace falta reiniciar
```

Reinicie en una ventana sin llamadas:

```sh
asterisk -rx 'core show channels count'   # 0 active calls
systemctl restart asterisk
```

## Volver a una versión anterior de un paquete de Tlania

Todas las versiones publicadas siguen en el repositorio:

```sh
apt list -a tlania-framework                 # versiones disponibles
apt install tlania-framework=<versión>       # apt pide confirmar el cambio a una versión menor
```

Más detalle (cómo llega un arreglo a `tlania-13-testing`, núcleo con DAHDI):
[política de actualizaciones](../release/updates.md).
