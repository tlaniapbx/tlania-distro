# Descarga y verificación de la ISO

> **Pendiente de verificación: T17.5 / T19 / T20.7** — faltan el tamaño de la ISO final, la URL de
> descarga y la suma SHA-256 publicadas, y la prueba de grabación en una memoria USB. Lo demás de
> esta página (clave, firma, archivo de fuentes) ya está fijado.

Antes de grabar la ISO, compruebe dos cosas: que la lista de sumas la firmó Tlania (firma OpenPGP
con la clave de Tlania) y que el archivo está completo (suma SHA-256). Si alguna de las dos falla,
no use la imagen.

## Ruta rápida

1. Descargue tres archivos de `<pendiente T20.7: URL de descarga>`:
   `tlania-0.1.0-alpha.1-amd64.iso` (tamaño: `<pendiente T17.5/T19>`), `SHA256SUMS` y
   `SHA256SUMS.asc`.
2. Descargue la clave pública `tlania-archive-keyring.pgp` de la raíz del sitio del repositorio
   (abajo).
3. Compruebe la huella de la clave, la firma y la suma.

## La clave de Tlania

| Elemento | Valor |
|---|---|
| UID | `Tlania Release Signing Key (https://github.com/tlaniapbx/tlania-distro)` |
| Huella de la primaria | `A6D2 4829 7AB2 E6CE E70A  5C5E 755F C777 9BC9 9E1A` |
| Huella de la subclave de firma | `F612 2142 67D8 87A1 4FCB  03FA 8FB5 7350 DD0C F4F7` |
| Archivos en la raíz del sitio del repositorio | `tlania-archive-keyring.pgp` (binario), `tlania-archive-keyring.asc` (armado), `tlania-archive-keyring.pgp.sha256` |
| En un sistema instalado | `/usr/share/keyrings/tlania-archive-keyring.pgp` (paquete `tlania-archive-keyring`) |

La URL base del sitio fijada en el paquete es `https://tlaniapbx.github.io/tlania-repo`; el sitio
público queda activo con la publicación (`<pendiente T20.7>`). La misma huella aparece en las notas
de la versión, en el README de `tlania-release` y en el comentario de cabecera de
`/etc/apt/sources.list.d/tlania.sources` de todo sistema instalado. Compárela por un canal distinto
del sitio de descarga.

## Verificación

En un Debian 13 (o cualquier Linux con GnuPG), en el directorio de la descarga:

```sh
gpg --show-keys tlania-archive-keyring.pgp                      # huella A6D2 4829 … 9BC9 9E1A
gpgv --keyring ./tlania-archive-keyring.pgp SHA256SUMS.asc SHA256SUMS   # firma correcta
sha256sum -c SHA256SUMS                                          # tlania-0.1.0-alpha.1-amd64.iso: OK
```

- `SHA256SUMS.asc` es una firma separada (SHA-512): `gpgv` necesita los dos archivos.
- Si la firma o la suma fallan, la orden termina con un código distinto de 0: no use la imagen.

## Después de instalar: el origen de paquetes

Un sistema instalado lee los paquetes de Tlania de `/etc/apt/sources.list.d/tlania.sources`
(formato deb822, `Signed-By` con el anillo de arriba). Detalles en
[Actualizaciones](14-actualizaciones.md).

## Grabar la ISO

`<pendiente T17.5/T19: procedimiento de grabación en USB probado>`. En máquinas virtuales, conecte
la ISO como unidad óptica.

## Fuentes

| Dato o comando | Fuente |
|---|---|
| Nombre `tlania-0.1.0-alpha.1-amd64.iso`, `SHA256SUMS`, `SHA256SUMS.asc` (firma separada, SHA-512) | `iso/README.md:26-28`; `iso/build-iso.sh:10`; `odd/tasks/tlania-debian13.md` D34 |
| Firma y suma comprobadas con solo la clave pública (`gpgv --keyring … SHA256SUMS.asc SHA256SUMS`, `sha256sum -c SHA256SUMS`); archivo alterado rc 1 | `iso/build-iso.sh:459-468` (`PUBRING` = `tlania-archive-keyring.pgp`, línea 95); `odd/tasks/tlania-debian13/phase-17-installer.md` T17.1/T17.2 Evidencia (50a92f3) |
| UID y huellas de la clave | `docs/release/key-rotation.md:12-16` |
| Archivos de la clave en la raíz del sitio | `docs/release/repository.md:23-26`; `docs/release/key-rotation.md:18` |
| URL base del sitio | `docs/release/repository.md:15`; `odd/tasks/tlania-debian13/phase-16-apt-repo-release.md` T16.2 Evidencia |
| `gpg --show-keys` sobre el anillo binario imprime la huella primaria | `phase-16-apt-repo-release.md` T16.1 (pruebas de `tlania-archive-keyring`) |
| Anillo en `/usr/share/keyrings/`; `tlania.sources` con la huella en la cabecera | `tlania-release/src/tlania.sources:1-3,16`; `phase-16-apt-repo-release.md` T16.1 |
| Clave existente aceptada por apt 3.0 / sqv | `docs/debian/spikes/S-KEY.md`; `odd/tasks/tlania-debian13.md` D35 |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `<pendiente T20.7: URL de descarga>` y sitio del repositorio público | T20.7 (publicación) |
| `<pendiente T17.5/T19>` (tamaño de la ISO final) | T17.5 / T19 (ISO de la versión) |
| `<pendiente T17.5/T19: procedimiento de grabación en USB probado>` | T17.5 / T19 (instalación en hardware) |
