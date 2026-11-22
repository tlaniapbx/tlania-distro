# Clave de firma de Tlania: custodia y rotación

Decisión D11 del plan anterior (`odd/tasks/tlania-distro.md`, tarea T8.2), confirmada para Debian 13 por
D35 y el ensayo S-KEY (`docs/debian/spikes/S-KEY.md`); tarea T16.3 del plan
`odd/tasks/tlania-debian13.md`. La versión para dnf/rpm de este documento sigue legible en la etiqueta
`el10-final`.

## Clave actual

| Elemento | Valor |
|---|---|
| UID | `Tlania Release Signing Key (https://github.com/tlaniapbx/tlania-distro)` (sin dirección de correo: la clave es pública) |
| Primaria | RSA-4096, uso **solo certificar**, creada 2026-11-21, caduca 2031-11-20 |
| Huella de la primaria | `A6D2 4829 7AB2 E6CE E70A  5C5E 755F C777 9BC9 9E1A` |
| Subclave de firma | RSA-4096, uso **firmar**, creada 2026-11-21, caduca 2028-11-20 |
| Huella de la subclave | `F612 2142 67D8 87A1 4FCB  03FA 8FB5 7350 DD0C F4F7` |
| Preferencias | hash SHA-512, SHA-384, SHA-256; autofirmas y firmas de vinculación SHA-512 (ningún SHA-1: sqv 1.3.0 de trixie lo rechaza, igual que rpm-sequoia en EL10) |
| Clave pública | `tlania-release/src/tlania-archive-keyring.asc` (mismos bytes que el antiguo `RPM-GPG-KEY-Tlania`), instalada desarmada por `tlania-archive-keyring` como `/usr/share/keyrings/tlania-archive-keyring.pgp`; también `tlania-archive-keyring.asc`, `.pgp` y `.pgp.sha256` en la raíz del sitio del repositorio |

Comprobado en S-KEY (2026-11-21): apt 3.0.4 verifica con sqv 1.3.0 un `InRelease` firmado por la
subclave con SHA-512, sin avisos.

### Dónde está fijada la huella

Al rotar o sustituir la clave se actualiza en el mismo cambio:

| Lugar | Qué |
|---|---|
| `tlania-release/tests/deb_test.sh` | huella de la primaria |
| `tlania-release/src/tlania.sources` | comentario de cabecera con la huella |
| `tlania-release/README.md` | bloque de la clave |
| `tlania-distro/.github/workflows/release.yml` | `SIGNING_SUBKEY` (subclave) y `PRIMARY_KEY` (primaria) |
| netinstall (T17.4) | suma de `tlania-archive-keyring.pgp` (`.pgp.sha256` del sitio) |
| este documento y `docs/release/repository.md` | tablas de la clave |

## Custodia

- La clave se generó el 2026-11-21 en un `GNUPGHOME` temporal (`mktemp -d`, fuera de todo repositorio),
  con GnuPG 2.4.9; ese directorio se destruyó tras la exportación.
- Entregada en `/home/desarrollo/tlania-lab/keys/signing/` (directorio 0700, archivos 0600), nunca en un
  repositorio:
  - `tlania-primary-secret.asc`: material secreto de la primaria y la subclave (protegido por frase de paso);
  - `tlania-revocation-cert.asc`: certificado de revocación de la primaria (generado por GnuPG; su primera
    línea está comentada con `:` para que importarlo por accidente no revoque);
  - `tlania-signing-subkey-secret.asc`: `--export-secret-subkeys` de la subclave de firma solamente (la
    primaria es un esbozo): el único secreto que va a CI;
  - `passphrase.txt`: 40 caracteres aleatorios que protegen las dos exportaciones secretas;
  - `RPM-GPG-KEY-Tlania.pub.asc`: copia de la clave pública.
- El usuario lleva la exportación de la primaria, el certificado de revocación y una copia de la frase de
  paso a almacenamiento sin conexión (dos copias, por ejemplo dos memorias USB cifradas guardadas por
  separado) y las borra del equipo de desarrollo (U5). En línea solo quedan la exportación de la subclave
  y la frase de paso, como secretos de GitHub Actions `TLANIA_SIGNING_KEY` y `TLANIA_SIGNING_PASSPHRASE`
  del entorno `release` de tlania-distro, creados por el mantenedor, no por scripts. El revisor obligatorio
  de ese entorno no está disponible con repositorios privados en el plan gratuito; se añade en T20.6.

## Uso de la subclave (CI o una máquina de publicación)

El flujo `.github/workflows/release.yml` hace exactamente esto; a mano:

```bash
export GNUPGHOME=$(mktemp -d)
# Sin estas líneas GnuPG firma con SHA-256 (su valor por defecto para RSA), no con SHA-512
printf 'digest-algo SHA512\npersonal-digest-preferences SHA512\ncert-digest-algo SHA512\n' > "$GNUPGHOME/gpg.conf"
gpg --batch --import < tlania-signing-subkey-secret.asc      # debe verse sec# = primaria ausente
(umask 077; cp passphrase.txt "$GNUPGHOME/passphrase")
repo/check-key.sh F612214267D887A14FCB03FA8FB57350DD0CF4F7 90   # primaria ausente, subclave fijada, >= 90 días
export TLANIA_SIGNING_KEY_FPR=F612214267D887A14FCB03FA8FB57350DD0CF4F7 \
       TLANIA_PASSPHRASE_FILE=$GNUPGHOME/passphrase \
       TLANIA_KEYRING=/usr/share/keyrings/tlania-archive-keyring.pgp \
       TLANIA_APTLY_ROOT=$(mktemp -d) TLANIA_PUBLISH_ROOT=/ruta/al/arbol
repo/publish.sh testing <etiqueta> <directorio-con-.deb-y-.dsc>
gpgconf --kill all; find "$GNUPGHOME" -type f -exec shred -u {} +; rm -rf "$GNUPGHOME"
```

`publish.sh` firma cada `Release` con `--digest-algo SHA512 --local-user <subclave>!` (`InRelease` en claro
y `Release.gpg` separado). Comprobación en una máquina que solo tiene el anillo público:

```bash
sqv --keyring tlania-archive-keyring.pgp --cleartext --output Release.verificado InRelease
sed -n '/BEGIN PGP SIGNATURE/,/END PGP SIGNATURE/p' InRelease | gpg --list-packets | grep 'digest algo'   # digest algo 10
```

## Rotación ordinaria de la subclave (antes del 2028-11-20)

Empezar al menos tres meses antes de la caducidad (el flujo se niega a firmar con menos de 90 días), o de
inmediato si la subclave o el secreto de CI pudieron filtrarse.

Qué falla si se llega tarde (observado 2026-11-21 con apt 3.0.4 / sqv 1.3.0, `repo/tests/rotation_test.sh`):
apt sigue aceptando un `InRelease` firmado mientras la subclave era válida, incluso después de su
caducidad, porque sqv comprueba la validez en el momento de la firma. Lo que se pierde es la capacidad
de firmar: gpg rechaza una subclave caducada («Unusable secret key»), así que no hay nueva publicación, ni
`rollback`, ni `promote` (todos vuelven a firmar `Release`), y los arreglos de seguridad de Tlania quedan
bloqueados hasta rotar.

1. Traer la primaria a una máquina sin conexión: `gpg --import tlania-primary-secret.asc`.
2. Añadir la subclave nueva: `gpg --quick-add-key A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A rsa4096 sign 2y`.
3. Si la subclave anterior se filtró: `gpg --edit-key <primaria>` → `key N` → `revkey` (motivo
   «compromised») y seguir la sección de compromiso. Si no, dejarla caducar.
4. Exportar el certificado público actualizado (primaria + las dos subclaves) a
   `tlania-release/src/tlania-archive-keyring.asc` y construir una versión nueva de
   `tlania-archive-keyring`. La huella de la primaria no cambia: `deb_test.sh` sigue válido; actualizar la
   huella de la subclave en el README y aquí.
5. Publicar ese paquete **firmado todavía con la subclave anterior** (`repo/publish.sh testing`). Los
   sistemas instalados obtienen el certificado nuevo con la actualización normal; como el certificado
   contiene las dos subclaves, ambas son de confianza durante el solapamiento.
6. Esperar el solapamiento (supuesto: al menos una versión publicada y 30 días), para que los sistemas
   instalados hayan recibido el anillo nuevo.
7. Exportar solo la subclave nueva (`--export-secret-subkeys <huella-subclave-nueva>!`), sustituir el
   secreto `TLANIA_SIGNING_KEY` (y la frase de paso si cambia) y `SIGNING_SUBKEY` en `release.yml`.
8. Firmar con la subclave nueva: la siguiente publicación vuelve a firmar todas las suites que toca.
9. Quitar de nuevo la primaria de la máquina (`gpg --delete-secret-keys`) y destruir el directorio temporal.

Pines que se actualizan: ver la tabla «Dónde está fijada la huella» (`deb_test.sh`, comentario de
`tlania.sources`, README, flujo, suma del netinstall).

`repo/tests/rotation_test.sh` cubre, con claves desechables, lo que este procedimiento supone: un anillo
con A+B acepta `InRelease` firmado por A y por B, un anillo con solo A rechaza B, una subclave caducada ya
no puede firmar y `publish.sh` se detiene sin escribir nada.

## Nueva clave primaria (rotación completa)

Igual que la rotación ordinaria, pero en el paso 4 el anillo del paquete contiene **los dos certificados
concatenados** (el antiguo y el nuevo) durante el solapamiento; la huella nueva se fija en todos los
lugares de la tabla; el certificado antiguo se retira del anillo en una versión posterior, cuando ya no se
firma con él.

## Extender la primaria (antes del 2031-11-20)

`gpg --quick-set-expire A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A 5y` en la máquina sin conexión, después
los pasos 4 y 5. Extender conserva la huella, así que los sistemas instalados siguen confiando.

## Compromiso de la primaria

1. Publicar el certificado de revocación (importarlo quitando antes el `:` inicial de la línea
   `-----BEGIN`) y la clave pública revocada en `tlania-release` (`tlania-archive-keyring`) y en el sitio
   del repositorio.
2. Generar una clave nueva con este mismo procedimiento (huella nueva), volver a publicar todas las suites
   firmadas con ella, publicar `tlania-archive-keyring` con la clave nueva y anunciar la huella nueva por un
   canal que no dependa de la clave antigua (README de cada repositorio, notas de la versión).
3. Actualizar la huella fijada en todos los lugares de la tabla «Dónde está fijada la huella».

## Comprobaciones hechas en la generación (2026-11-21)

Ver la evidencia de T8.2 en `odd/tasks/tlania-distro/phase-08-repo-signing-release.md` y, para apt/sqv en
trixie, `docs/debian/spikes/S-KEY.md`.
