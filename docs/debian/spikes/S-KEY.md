# Clave de firma: la clave RSA-4096 existente de Tlania frente a apt 3.0/sqv en trixie

## Estado
**Hecho (2026-11-21).** Queda confirmada la decisión de reutilizar la clave RSA-4096 existente. Las autofirmas y las
firmas de `InRelease`/`Release.gpg` son SHA-512 (digest algo 10) y pasan la política por defecto de
sqv 1.3.0; `apt update` + instalación funcionan sin ningún aviso de algoritmo débil. Evidencia
temporal: `<home>/d13/key-spike/` (repositorios desechables `apt-repo-full`,
`apt-repo-sha512only`; el keybox temporal `gnupg/` de ese directorio contiene claves secretas
importadas y debe borrarse cuando ya no haga falta; las claves originales nunca salieron de
`<home>/keys/signing/`).

## Pregunta
¿Verifica la clave de firma RSA-4096 existente de Tlania un `InRelease` con apt 3.0/sqv en trixie
(firmas SHA-512, hash de la autofirma), o debe cambiarse a una clave nueva (por ejemplo, ed25519)?

## Método
Solo se inspeccionaron paquetes de clave pública (`gpg --show-keys`, `gpg --list-packets` sobre la
exportación pública); no se imprimió material de clave privada, ni se copió a un contenedor, ni se
colocó en una ruta legible por todos. La firma se hizo en el host de desarrollo en un `GNUPGHOME`
temporal (`<home>/d13/key-spike/gnupg`, modo 700, frase de paso mediante `--passphrase-file`,
nunca mostrada); solo el anillo de claves público exportado entró en el contenedor (montaje de solo
lectura).

Datos de la clave (de `<home>/keys/signing/RPM-GPG-KEY-Tlania.pub.asc`):

```
pub   rsa4096 2026-11-21 [C] [expires: 2031-11-20]
      A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A
uid     Tlania Release Signing Key (https://github.com/tlaniapbx/tlania-distro)
sub   rsa4096 2026-11-21 [S] [expires: 2028-11-20]
      F612214267D887A14FCB03FA8FB57350DD0CF4F7
```
`gpg --list-packets` (archivo público): la autofirma del uid (clase 0x13), la vinculación de la
subclave (0x18) y la vinculación primaria incrustada (0x19) usan todas **digest algo 10 = SHA-512**;
algoritmos de hash preferidos `10 9 8` (SHA-512/384/256). Ningún SHA-1 en todo el certificado.

Repositorio construido fuera de todos los repositorios (el directorio temporal de arriba), con un
paquete trivial: `tlania-hello_5.0.0.1_all.deb` construido desde `docker/deb-build/hello/` dentro
de `tlania/deb-build:13` (`dpkg-buildpackage -us -uc -b`). Índice: `dpkg-scanpackages --arch amd64 pool/`
(+ `gzip -9n`); `apt-ftparchive release` con `Origin/Suite/Codename=tlania-13-testing`,
`Architectures=amd64`, `Components=main` (dos variantes, ver abajo). Firma en el host (gpg 2.4.9):

```bash
gpg --batch --pinentry-mode loopback --passphrase-file <keys>/passphrase.txt \
    --digest-algo SHA512 --clearsign      -o InRelease   Release
gpg --batch --pinentry-mode loopback --passphrase-file <keys>/passphrase.txt \
    --digest-algo SHA512 --armor --detach-sign -o Release.gpg Release
gpg --export 755FC7779BC99E1A > tlania-archive-keyring.gpg      # public only, for apt
```
Verificación en `sudo docker run --rm -v <scratch>:/spike:ro debian:13`: clave pública copiada a
`/etc/apt/keyrings/`, fuente deb822 con `Signed-By:`, `apt-get update` + instalación; ejecuciones
explícitas de `sqv`; además, una variante de `Release` solo con SHA-512 y una prueba de manipulación.

## Salida observada
Entorno apt/sqv en la imagen `debian:13` de serie (13.7):
```
$ apt --version                    → apt 3.0.4 (amd64)
$ dpkg -l sqv                      → ii  sqv 1.3.0-3+b2 (installed in the base image)
$ apt-cache depends apt | grep -E "sqv|gpgv"   → Depends: sqv
$ command -v gpgv                  → absent;  /usr/lib/apt/methods/sqv  exists (gpgv method too)
$ apt-config dump | grep -i weak   → Acquire::AllowWeakRepositories "0";
```
Es decir, el apt de trixie verifica las firmas de los repositorios con Sequoia/sqv; gpgv ni
siquiera está instalado.

Árbol del repositorio servido al contenedor:
```
dists/tlania-13-testing/InRelease  Release  Release.gpg  main/binary-amd64/Packages{,.gz}
pool/main/t/tlania-hello/tlania-hello_5.0.0.1_all.deb
```
Material de firma: cabecera de `InRelease` `-----BEGIN PGP SIGNED MESSAGE----- / Hash: SHA512`;
`gpg --list-packets Release.gpg` → `:signature packet: algo 1, keyid 8FB57350DD0CF4F7 … digest
algo 10` (RSA, SHA-512, hecha por la subclave de firma). `gpg --verify` (host): "Good signature"
tanto para `InRelease` como para el `Release.gpg` separado.

`apt-get update` con `signed-by` (Release con todos los hashes: MD5Sum/SHA1/SHA256/SHA512):
```
Get:1 file:/spike/apt-repo-full tlania-13-testing InRelease [2010 B]
Get:3 file:/spike/apt-repo-full tlania-13-testing/main amd64 Packages [466 B]
Reading package lists...            (exit 0; no weak-algorithm or key warnings)
$ apt-get install -y --no-install-recommends tlania-hello && tlania-hello
Setting up tlania-hello (5.0.0.1) ...
tlania-hello ok on Debian 13.7
```
sqv 1.3.0 de forma explícita (su CLI exige indicar el modo):
```
$ sqv --keyring /etc/apt/keyrings/tlania-archive-keyring.gpg --cleartext \
      --output /tmp/verified .../InRelease
A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A        (exit 0; /tmp/verified == Release)
$ sqv --keyring ... --signature-file .../Release.gpg .../Release
A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A        (exit 0)
```
`Release` solo con SHA-512 (secciones MD5Sum/SHA1/SHA256 eliminadas, vuelto a firmar): update,
instalación y `tlania-hello` funcionan; las sumas SHA-512 bastan por sí solas para apt 3.0.4. En los
diagnósticos del propio apt, las líneas SHA-256/SHA-1/MD5 se marcan `[weak]` y la de SHA-512 no:
```
Err:3 file:/tmp/tampered tlania-13-testing/main amd64 Packages
  Hash Sum mismatch
  Hashes of expected file:
   - SHA512:94f90141...cbe8
   - SHA256:48f96679...f2a6 [weak]
   - MD5Sum:d6ebfd0a...ab7ec [weak]
```
(ese bloque es la prueba de manipulación: se editó un campo de `Packages.gz` después de firmar →
update falla con exit 100; las sumas del `Release` firmado se hacen cumplir).

## Resultado
La clave RSA-4096 existente verifica en trixie: las autofirmas y las firmas de `InRelease` son
SHA-512, sqv 1.3.0 las acepta con su política por defecto (rechazaría SHA-1/SHA-224/v3; este
certificado no contiene ninguno), apt 3.0.4 (`Depends: sqv`) actualiza e instala desde el
repositorio firmado sin ningún aviso de algoritmo débil, y un `Release` solo con SHA-512 es
plenamente utilizable.

## Decisión
**Decisión confirmada: reutilizar la clave RSA-4096 existente** (`A6D2 4829 7AB2 E6CE E70A 5C5E 755F
C777 9BC9 9E1A`); no hace falta una clave nueva, siempre que la publicación del repositorio siga firmando con SHA-512
(`--digest-algo SHA512` / `-gpg-options` de aptly) como se observó aquí.

## Pendientes
- La subclave de firma caduca el **2028-11-20** (la primaria el 2031-11-20): extenderla o rotarla
  con el procedimiento descrito en [key-rotation.md](../../release/key-rotation.md) al montar el repositorio, no más adelante como emergencia.
- Flujo de firma del repositorio: mantener `InRelease` (clearsign) + `Release.gpg` (armor separado),
  ambos SHA-512; entregar el anillo de claves exactamente como se probó (`gpg --export` binario,
  `Signed-By` en deb822).
- Nota sobre apt-ftparchive para scripts: `release` calcula los hashes de cualquier archivo `Release`
  que ya esté en el árbol escaneado (entrada obsoleta de sí mismo) e ignora `FileList`; generar en
  `/tmp` o en un árbol nuevo. No afecta a producción (aptly), pero hay que evitar la trampa en las
  herramientas desechables.
- `sqv` 1.3.0 necesita un modo explícito (`--cleartext` / `--signature-file` / `--message`) más
  `--output` para inline/cleartext; registrarlo en las notas de depuración del repositorio.
