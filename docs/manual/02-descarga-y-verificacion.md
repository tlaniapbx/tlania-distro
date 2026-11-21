# Descarga y verificación de la ISO

Antes de grabar la ISO, compruebe dos cosas: que el archivo está completo (suma SHA-256) y que la
lista de sumas la firmó Tlania (firma OpenPGP con la clave de Tlania). Si alguna de las dos falla,
no use la imagen.

## Ruta rápida

1. Descargue de `<<T11.7: URL de descarga>>` tres archivos: `tlania-0.1.0-alpha.1-x86_64.iso`
   (unos 1,89 GiB), `SHA256SUMS` y `SHA256SUMS.asc`.
2. Descargue la clave pública `RPM-GPG-KEY-Tlania` de la raíz del repositorio:
   `https://tlaniapbx.github.io/tlania-repo/RPM-GPG-KEY-Tlania`.
3. Verifique la huella de la clave, la firma y la suma (abajo).

## Huella de la clave de Tlania

```
Tlania Release Signing Key (https://github.com/tlaniapbx/tlania-distro)
Primaria:          A6D2 4829 7AB2 E6CE E70A  5C5E 755F C777 9BC9 9E1A
Subclave de firma: F612 2142 67D8 87A1 4FCB  03FA 8FB5 7350 DD0C F4F7
```

La misma huella aparece en las notas de la versión, en el README de `tlania-release` y en
`/etc/yum.repos.d/tlania.repo` de todo sistema instalado. Compárela por un canal distinto del
sitio de descarga.

## Verificación

En cualquier Linux con GnuPG, en el directorio de la descarga:

```sh
gpg --import RPM-GPG-KEY-Tlania
gpg --fingerprint A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A   # debe coincidir con la huella de arriba
gpg --verify SHA256SUMS.asc SHA256SUMS                      # firma correcta de Tlania Release Signing Key
sha256sum -c SHA256SUMS                                     # tlania-0.1.0-alpha.1-x86_64.iso: La suma coincide
```

`SHA256SUMS.asc` es una firma separada (no una firma en claro): `gpg --verify` necesita los dos
archivos.

Resultado esperado: `gpg --verify` informa una firma correcta hecha con la subclave
`8FB57350DD0CF4F7` de la clave primaria `A6D2…9E1A`; `sha256sum -c` responde `La suma coincide`
(o `OK` con el sistema en inglés). GnuPG puede avisar de que la clave no está certificada por una
firma de confianza: es normal si no firmó usted la clave; lo que importa es que la huella coincida.

La ISO también lleva una suma MD5 interna: la entrada de menú "Test this media & install Tlania
0.1.0 alpha" la comprueba antes de instalar (ver [Instalación desde la ISO](03-instalacion-iso.md)).

## Grabar la ISO en una memoria USB

```sh
dd if=tlania-0.1.0-alpha.1-x86_64.iso of=/dev/<dispositivo> bs=4M status=progress oflag=sync
```

`<dispositivo>` es la memoria USB completa (por ejemplo `sdb`, no `sdb1`); `dd` borra todo su
contenido. En máquinas virtuales, conecte la ISO directamente como unidad óptica.

## Fuentes

| Dato o comando | Fuente |
|---|---|
| Nombre del archivo `tlania-0.1.0-alpha.1-x86_64.iso` | `iso/build-iso.sh:42`; `docs/installer/results.md:15` |
| Tamaño 2025193472 bytes (1,89 GiB) | `docs/installer/results.md:22` |
| `SHA256SUMS` y firma separada `SHA256SUMS.asc` | `iso/build-iso.sh:269-275` (`--detach-sign`, verificación con la clave pública) |
| `gpg --verify SHA256SUMS.asc SHA256SUMS`, `sha256sum -c SHA256SUMS` ejecutados con solo la clave pública: "La suma coincide", firma correcta | `docs/installer/results.md:23-24,144` |
| Suma MD5 interna (`implantisomd5`, `checkisomd5`: PASS) | `iso/build-iso.sh:28,264-265`; `docs/installer/results.md:22` |
| URL de la clave en la raíz del repositorio | `docs/release/repository.md:10`, `tlania-release/src/tlania.repo:7` |
| Huellas y UID de la clave | `docs/release/key-rotation.md:71-75`, `tlania-release/README.md:35-38` |
| Huella en `tlania.repo` | `tlania-release/src/tlania.repo:1-2` |
| Subclave `8fb57350dd0cf4f7` en las firmas | `docs/release/repository.md:39` |
| `dd` | comando estándar de coreutils; **no ejecutado en las fases 9-10** (las instalaciones de prueba usaron la ISO como unidad óptica virtual; pendiente de traza, `<<T10.7>>`) |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `<<T11.7: URL de descarga>>` | T11.7 (publicación; anfitrión de la ISO según U6) |
| `<<T10.7>>` (traza de `dd`) | T10.7 (instalación nueva en hardware o VM) |
