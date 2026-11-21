# Descarga y verificación de la ISO

Antes de grabar la ISO, compruebe dos cosas: que el archivo está completo (suma SHA-256) y que la
lista de sumas la firmó Tlania (firma OpenPGP con la clave de Tlania). Si alguna de las dos falla,
no use la imagen.

## Ruta rápida

1. Descargue de `<<T11.7: URL de descarga>>` tres archivos: `<<T9.4: nombre del archivo ISO>>`,
   `SHA256SUMS` y `SHA256SUMS.asc`.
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
gpg --verify SHA256SUMS.asc SHA256SUMS                      # "Firma correcta de Tlania Release Signing Key" <<T9.4: firma separada>>
sha256sum -c SHA256SUMS --ignore-missing                    # <<T9.4: nombre del archivo ISO>>: La suma coincide
```

Resultado esperado: `gpg --verify` informa una firma correcta hecha con la subclave
`8FB57350DD0CF4F7`; `sha256sum -c` responde `La suma coincide` (o `OK` con el sistema en
inglés). GnuPG puede avisar de que la clave no está certificada por una firma de confianza: es
normal si no firmó usted la clave; lo que importa es que la huella coincida.

## Grabar la ISO en una memoria USB

```sh
dd if=<<T9.4: nombre del archivo ISO>> of=/dev/<dispositivo> bs=4M status=progress oflag=sync
```

`<dispositivo>` es la memoria USB completa (por ejemplo `sdb`, no `sdb1`); `dd` borra todo su
contenido. En máquinas virtuales, conecte la ISO directamente como unidad óptica.

## Fuentes

| Dato o comando | Fuente |
|---|---|
| `SHA256SUMS`, `SHA256SUMS.asc` como salida de la construcción | `odd/tasks/tlania-distro/phase-09-installer.md` T9.4 ("Outputs") |
| URL de la clave en la raíz del repositorio | `tlania-distro/docs/release/repository.md:10`, `tlania-release/src/tlania.repo:7` |
| Huellas y UID de la clave | `tlania-distro/docs/release/key-rotation.md:71-75`, `tlania-release/README.md:35-38` |
| Huella en `tlania.repo` | `tlania-release/src/tlania.repo:1-2` |
| `sha256sum` contra la lista de sumas y `gpg --verify` (método usado con la ISO de AlmaLinux) | `tlania-distro/docs/installer/prototypes.md:17-18,167-168` |
| Subclave `8fb57350dd0cf4f7` en las firmas | `tlania-distro/docs/release/repository.md:39` |
| `dd` | comando estándar de coreutils; **no ejecutado en las fases 9-10** (pendiente de traza, `<<T10.7>>`) |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `<<T11.7: URL de descarga>>` | T11.7 (publicación; anfitrión de la ISO según U6) |
| `<<T9.4: nombre del archivo ISO>>` | T9.4 (`iso/build-iso.sh`) |
| `<<T9.4: firma separada>>` | T9.4: confirmar que `SHA256SUMS.asc` es una firma separada (si es firma en claro, el comando es `gpg --verify SHA256SUMS.asc`) |
| `<<T10.7>>` (traza de `dd`) | T10.7 (instalación nueva en hardware o VM) |
