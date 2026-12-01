# Descarga y verificación de la ISO

Antes de grabar la ISO, compruebe dos cosas: que la lista de sumas la firmó Tlania (firma OpenPGP
con la clave de Tlania) y que la imagen está completa (suma SHA-256). Si alguna de las dos falla,
no use la imagen.

## Ruta rápida

1. Descargue tres archivos de `https://github.com/tlaniapbx/tlania-distro/releases/tag/v0.1.0-alpha.3`: la ISO
   `tlania-0.1.0-alpha.3-amd64.iso` (unos 1,4 GB), `SHA256SUMS` y `SHA256SUMS.asc`.
2. Descargue la clave pública `tlania-archive-keyring.pgp` de
   `https://tlaniapbx.github.io/tlania-repo/tlania-archive-keyring.pgp`.
3. Compruebe la huella de la clave, la firma y la suma (abajo).
4. Grabe la ISO en una memoria USB o conéctela a la máquina virtual.

## La clave de Tlania

La misma clave firma la lista de sumas de la ISO, el repositorio de paquetes y los paquetes de
actualización.

| Elemento | Valor |
|---|---|
| Huella de la clave primaria | `A6D2 4829 7AB2 E6CE E70A  5C5E 755F C777 9BC9 9E1A` (RSA-4096, vence el 2031-11-20) |
| Huella de la subclave de firma | `F612 2142 67D8 87A1 4FCB  03FA 8FB5 7350 DD0C F4F7` (RSA-4096, vence el 2028-11-20) |
| Archivos en `https://tlaniapbx.github.io/tlania-repo/` | `tlania-archive-keyring.pgp` (binario), `tlania-archive-keyring.asc` (armado), `tlania-archive-keyring.pgp.sha256` |
| En un sistema instalado | `/usr/share/keyrings/tlania-archive-keyring.pgp` (paquete `tlania-archive-keyring`) |

Compare la huella por un canal distinto del sitio de descarga: aparece también en las
[notas de la versión](../release/notes-0.1.0-alpha.md#descarga-y-verificación) y en la cabecera de
`/etc/apt/sources.list.d/tlania.sources` de todo sistema instalado.

## Verificación

En un Debian 13 (o cualquier Linux con GnuPG), en el directorio de la descarga:

```sh
gpg --show-keys tlania-archive-keyring.pgp                              # A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A
gpgv --keyring ./tlania-archive-keyring.pgp SHA256SUMS.asc SHA256SUMS   # Good signature
sha256sum -c SHA256SUMS                                                  # tlania-0.1.0-alpha.3-amd64.iso: OK
```

- Con el sistema en español, `gpgv` escribe `Firma correcta` y `sha256sum` escribe
  `La suma coincide`.
- `SHA256SUMS.asc` es una firma separada: `gpgv` necesita los dos archivos.
- Si la firma o la suma fallan, la orden termina con un código distinto de 0: no use la imagen.

## Grabar la ISO

- **Máquina virtual:** conecte la ISO como unidad óptica (CD/DVD) y arranque desde ella.
- **Equipo físico:** la ISO de Tlania es una ISO híbrida, como la de Debian en la que se basa:
  se graba en una memoria USB copiándola completa, byte a byte, sobre el dispositivo (no como un
  archivo dentro de la memoria). Siga el procedimiento de la guía de instalación de Debian 13,
  [«Preparación de ficheros para el arranque desde un dispositivo de memoria USB»](https://www.debian.org/releases/trixie/amd64/ch04s03.es.html).
  Grabar la memoria borra todo lo que contenía.

Para comprobar el medio ya grabado, el instalador de Debian ofrece en su menú principal una opción
que verifica la integridad del disco de instalación.

## Después de instalar: el origen de paquetes

Un sistema instalado lee los paquetes de Tlania de `/etc/apt/sources.list.d/tlania.sources`
(formato deb822, `Signed-By` con el anillo de arriba). Detalles en
[Actualizaciones](14-actualizaciones.md).
