# Repositorio APT de Tlania: estructura, firma, publicación y tamaño

Decisiones D35 (aptly, suites `tlania-13-testing` y `tlania-13`, paquete de anillo de claves y
`Signed-By` en deb822, clave RSA-4096 existente con firmas SHA-512) y D36 (alojamiento según el tamaño
medido) del plan `odd/tasks/tlania-debian13.md`; tareas T16.2, T16.3 y T16.5. El texto anterior, del
repositorio dnf de la línea EL10, sigue legible en la etiqueta `el10-final`.

## Cadenas fijadas

| Elemento | Valor |
|---|---|
| Suites | `tlania-13-testing` (pruebas, habilitada en `tlania.sources`), `tlania-13` (estable, publicada vacía y deshabilitada hasta la primera versión no alpha, D21) |
| `Origin` / `Label` | `Tlania` / `Tlania` |
| Componente / arquitecturas | `main` / `amd64` y fuentes |
| URL base | `https://tlaniapbx.github.io/tlania-repo` (árbol APT en `/debian`) |
| Anillo de claves en el cliente | `/usr/share/keyrings/tlania-archive-keyring.pgp` (paquete `tlania-archive-keyring`) |
| Clave primaria | `A6D2 4829 7AB2 E6CE E70A 5C5E 755F C777 9BC9 9E1A` |
| Subclave de firma | `F612 2142 67D8 87A1 4FCB 03FA 8FB5 7350 DD0C F4F7` (ver `key-rotation.md`) |

## Estructura del árbol publicado

```
/index.html                          instrucciones en español y huella de la clave
/tlania-archive-keyring.asc          anillo de claves público, armado
/tlania-archive-keyring.pgp          el mismo, binario (= archivo del paquete tlania-archive-keyring)
/tlania-archive-keyring.pgp.sha256   suma que comprueba el netinstall (T17.4)
/release-manifest.txt(.asc)          instantánea actual de cada suite + sha256 de cada archivo publicado, firmado
/manifests/<instantánea>.txt(.asc)   archivos del pool de cada instantánea publicada, firmado
/debian/dists/tlania-13-testing/     InRelease, Release, Release.gpg, main/binary-amd64, main/source, Contents
/debian/dists/tlania-13/             igual; vacía durante la alpha
/debian/pool/main/<p>/<fuente>/      .deb, .dsc y tarballs (solo se añade, nunca se borra)
```

Observado con aptly 1.6.1 (2026-11-21): los paquetes `Architecture: all` aparecen dentro de
`main/binary-amd64/Packages` (no se genera `binary-all`) y `Release` dice `Architectures: amd64`
(las fuentes no figuran en esa línea; su índice es `main/source/Sources`). `Release` lleva bloques
`MD5Sum`, `SHA1`, `SHA256` y `SHA512`; apt 3.0 solo da por válidos los SHA-256/SHA-512.

## Firma

`InRelease` (firma en claro) y `Release.gpg` (firma separada, armada) de cada suite, con la subclave de
firma y **SHA-512** (`digest algo 10`), igual que en el ensayo S-KEY. aptly 1.6.1 pasa
`--digest-algo SHA256` a gpg por su cuenta, así que `repo/publish.sh` publica con aptly sin firma
(`-skip-signing`) y firma él mismo cada `Release` que cambió:

```bash
gpg --batch --pinentry-mode loopback --passphrase-file "$TLANIA_PASSPHRASE_FILE" \
    --digest-algo SHA512 --local-user "<subclave>!" --clearsign -o InRelease Release
gpg ... --digest-algo SHA512 --local-user "<subclave>!" --armor --detach-sign -o Release.gpg Release
```

El script no tiene ninguna opción para omitir la firma: si no puede firmar, se detiene antes de escribir
nada (firma de prueba previa, verificada con el anillo público dado). Los paquetes no se firman uno a uno:
apt confía en el `InRelease` firmado y en las sumas que contiene. Las pruebas firman solo con claves
desechables generadas dentro de la prueba.

## Herramientas (`repo/`)

| Archivo | Función |
|---|---|
| `publish.sh` | crea la instantánea, publica con aptly, firma, escribe manifiestos y archivos raíz |
| `collect.sh` | comprueba los artefactos de CI de los componentes y los reúne en un directorio plano |
| `check-key.sh` | barrera previa a la firma en el flujo de publicación |
| `aptly.conf` | plantilla; `publish.sh` rellena `rootDir` y el destino `FileSystemPublishEndpoints` con las variables de entorno del llamador (nada dentro del árbol de trabajo), `gpgProvider: gpg`, `architectures: ["amd64"]` |
| `components.list` | los 22 repositorios de código de una versión (con `tlania-sounds-es-mx`) |
| `site/index.html.in` | plantilla de `/index.html` |
| `tests/` | `publish_test.sh`, `collect_test.sh`, `rotation_test.sh`, `workflow_test.sh`, `client_test.sh` |

## Llamadas exactas de `publish.sh`

Variables de entorno (todas obligatorias; ninguna puede apuntar dentro del árbol de trabajo):
`TLANIA_APTLY_ROOT` (base de datos de aptly; puede ser nueva en cada ejecución), `TLANIA_PUBLISH_ROOT`
(árbol publicado), `TLANIA_SIGNING_KEY_FPR` (huella de la subclave, 40 hexadecimales),
`TLANIA_PASSPHRASE_FILE`, `TLANIA_KEYRING` (anillo público tal como lo instala
`tlania-archive-keyring`, binario o armado) y `GNUPGHOME` (con la subclave secreta y el `gpg.conf`
SHA-512 de `key-rotation.md`). Opcional: `TLANIA_FIRST_RELEASE` (`true` solo en la primera publicación,
el único caso en que `TLANIA_PUBLISH_ROOT` puede estar vacío; por defecto `false`).

```bash
repo/publish.sh testing  <instantánea> <directorio-con-.deb-y-.dsc>   # nueva instantánea en tlania-13-testing
repo/publish.sh promote  <instantánea>                                # la misma instantánea en tlania-13
repo/publish.sh rollback <instantánea-anterior>                       # tlania-13-testing vuelve a esa instantánea
```

`testing` ejecuta, en este orden: `aptly repo create -distribution=tlania-13-testing -component=main
tlania-13-testing` → `aptly repo add` de los archivos de la instantánea actual (tomados del pool
publicado) → `aptly repo add tlania-13-testing <directorio>` → `aptly snapshot create <nombre> from repo
tlania-13-testing` → la primera vez `aptly publish snapshot -distribution=tlania-13-testing -origin=Tlania
-label=Tlania -architectures=amd64,source -skip-signing <nombre> filesystem:tlania:debian`, después
`aptly publish switch -skip-signing -skip-cleanup tlania-13-testing filesystem:tlania:debian <nombre>`
→ firma SHA-512. En la primera ejecución publica además `tlania-13` como suite vacía firmada (instantánea
`empty`), de modo que la estrofa deshabilitada de `tlania.sources` es válida el día que un administrador la
habilite. Rechaza (código distinto de cero, árbol sin cambios): un canal desconocido, un nombre de
instantánea inválido o ya publicado, una clave ausente o una frase de paso incorrecta, un anillo que no
verifica la subclave, un árbol existente cuyo `release-manifest.txt` no verifica, un árbol vacío (o solo con
`.nojekyll`) sin `TLANIA_FIRST_RELEASE=true` y `TLANIA_FIRST_RELEASE=true` sobre un árbol ya publicado
(FX-37: una descarga fallida del árbol publicado nunca se toma por la primera versión).

### Estado entre ejecuciones

En CI no se conserva ninguna base de datos de aptly. Cada ejecución reconstruye el repositorio local a
partir de los archivos de la instantánea actual, listados en `manifests/<instantánea>.txt` (firma
verificada con el anillo público y cada sha256 comprobado), más los artefactos nuevos. Así:

- todas las versiones anteriores siguen en `Packages` y se pueden instalar (`apt install paquete=<versión>`);
- una versión retirada con `rollback` no vuelve en la ejecución siguiente;
- el pool solo crece: aptly nunca limpia (`-skip-cleanup`) y nada publicado se borra (un paquete malo se
  sustituye por una versión mayor);
- `release-manifest.txt` registra la instantánea de cada suite y el sha256 de cada archivo publicado,
  firmado (heredado de T8.4).

Con una base de datos persistente (uso local) el resultado es el mismo: el repositorio local se vuelve a
crear desde el manifiesto en cada ejecución.

### Promoción y reversión

- `promote <nombre>` publica la misma instantánea (sin recompilar) en `tlania-13`. No se usa durante la
  alpha (D21); el flujo de publicación rechaza el canal `stable` mientras la versión lleve `alpha`.
  Promover una instantánea anterior es también la reversión de `tlania-13`.
- `rollback <nombre-anterior>` vuelve a publicar `tlania-13-testing` con una instantánea anterior y firma de
  nuevo su `Release`: los clientes ven el índice anterior en el siguiente `apt-get update`.

## Flujo de publicación (`.github/workflows/release.yml`, T16.3)

Solo `workflow_dispatch`, con las entradas `tag` (una etiqueta de versión presente en los 22 repositorios
de `repo/components.list`), `channel` (`testing`; `stable` se rechaza mientras la versión lleve `alpha`),
`dry_run` (por defecto `true`: el árbol firmado queda como artefacto `tlania-repo-tree` y nunca llega al
alojamiento) y `first_release` (por defecto `false`; ver abajo). Permisos de nivel superior
`contents: read`; acciones fijadas por SHA de commit. El dueño de los repositorios es la variable `OWNER`
del flujo (`tlaniapbx`).

Etiquetas y ref (FX-38): el flujo solo corre desde `main` o desde una etiqueta de versión de tlania-distro
(`github.ref`; cualquier otra rama o ref de PR se rechaza en `collect` y otra vez en `deploy`). `tag` debe
cumplir `TAG_RE` (`v<x.y.z>[-alpha.N|-beta.N][-rcN]` o `tlania-<lo mismo>`, por ejemplo `v0.1.0-alpha.3` o
`tlania-0.1.0-alpha.3-rc1`): nunca un nombre de rama ni un SHA. Cada repositorio resuelve la etiqueta solo
con `gh api repos/<dueño>/<repo>/git/ref/tags/<tag>` (exige `ref` = `refs/tags/<tag>`; una etiqueta anotada
se pela con `git/tags/<sha>` hasta su commit), nunca con `commits/<tag>`, que acepta ramas y SHA.

Árbol publicado y primera versión (FX-37): `collect` lee `tlaniapbx/tlania-repo` con `git ls-remote`; un
error (token, permisos, red) detiene el flujo, nunca se toma por «primera versión». Un repositorio vacío
(`ls-remote` sale con 0 sin salida) solo se acepta con `first_release: true`, y `first_release: true` se
rechaza si ya hay un árbol publicado. Lo mismo comprueban `repo/publish.sh` (`TLANIA_FIRST_RELEASE`) y
`deploy` (el clon del sitio debe estar vacío exactamente cuando `first_release` es `true`). Así una
publicación posterior nunca sustituye el sitio entero ni pierde las instantáneas anteriores.

| Trabajo | Secretos | Qué hace |
|---|---|---|
| `collect` | `TLANIA_ARTIFACTS_TOKEN` | comprueba la ref y las entradas; para cada repositorio resuelve la etiqueta a un commit (`git/ref/tags`), exige una ejecución `deb13` correcta en ese commit exacto, descarga su artefacto `debs-<repo>-<sha>`, descarga el árbol publicado actual (fallando cerrado), lo contrasta con `first_release` y ejecuta `repo/collect.sh` |
| `publish` (entorno `release`) | `TLANIA_SIGNING_KEY`, `TLANIA_SIGNING_PASSPHRASE` | herramientas de firma en versiones fijas; `GNUPGHOME` desechable en `/dev/shm` (memoria) con las tres líneas SHA-512; importa la subclave desde el secreto por la entrada estándar (`set +x`, nunca se escribe ni se muestra); frase de paso en ese directorio con modo 0600; `repo/check-key.sh`; `repo/publish.sh testing <tag>`; el último paso, con `if: always()`, ejecuta `gpgconf --kill all`, destruye los archivos con `shred` y borra el directorio |
| `verify` | ninguno | contenedor `debian:13` limpio con solo `tlania-archive-keyring` y `tlania-release` de esta ejecución, árbol servido en `127.0.0.1`, `apt-get update` sin líneas `W:`/`E:` y `apt-get install -y tlania-branding` |
| `deploy` (solo si `dry_run` es `false`, entorno `release`) | `TLANIA_REPO_DEPLOY_KEY` (secreto del entorno `release`, no del repositorio) | empuja el árbol a `tlaniapbx/tlania-repo` (rama `main`, origen de GitHub Pages); solo su último paso tiene la credencial de escritura; confía solo en las claves de host publicadas por GitHub; si el árbol no cambió no hace commit y sale con 0 («nothing to commit» en el registro) |

`repo/check-key.sh` detiene el trabajo antes de firmar si la clave primaria secreta está presente (debe
verse `sec#`), si la subclave no es la fijada en el flujo (`SIGNING_SUBKEY`) o si caduca en menos de
90 días (el plazo de `key-rotation.md`). El paso del anillo comprueba que el paquete
`tlania-archive-keyring` de la versión contiene la clave primaria fijada (`PRIMARY_KEY`).

Credencial para leer artefactos de repositorios privados hermanos: las claves de despliegue de solo
lectura existentes solo sirven para clonar; la API de artefactos necesita un token. Se usa un token
*fine-grained* `TLANIA_ARTIFACTS_TOKEN` con permisos de **solo lectura** `Actions` y `Contents` sobre los
22 repositorios de `repo/components.list` (incluido `tlania-sounds-es-mx`, añadido en L63: un token creado
antes no lo alcanza y el flujo falla en ese repositorio con «tag not found») y `tlania-repo`, guardado como
secreto del repositorio y referenciado solo en el trabajo `collect`; nunca llega a `publish`. `gh` lo lee de
`GH_TOKEN`; `git` lo recibe de un *credential helper* definido en el entorno (`GIT_CONFIG_*`), nunca en una
URL, en la línea de órdenes ni en `.git/config` (FX-40). Cuando los repositorios sean públicos (T20.6) deja
de hacer falta. Lo crea el mantenedor, no un script.

Credencial de escritura de `deploy` (`TLANIA_REPO_DEPLOY_KEY`): una clave de despliegue SSH con
escritura en `tlaniapbx/tlania-repo` y nada más. Su parte privada es un **secreto del entorno
`release`** de `tlaniapbx/tlania-distro`, nunca un secreto del repositorio: así solo la reciben los
trabajos con `environment: release` (`deploy`), y `lab/go-public.sh`, que en el paso 3 borra los 8
secretos hermanos por nombre, no la ve ni la toca (su `--check` bloquea si existe como secreto del
repositorio en `tlania-distro`). La crea el mantenedor, no un script, cuando `tlania-repo` ya existe
(`lab/go-public.sh --apply`, paso 2b) y antes del primer `deploy`:

```sh
d=$(mktemp -d /dev/shm/tlania-repo-key.XXXXXX)      # en memoria
ssh-keygen -q -t ed25519 -N '' -C tlania-repo-deploy -f "$d/key"
gh repo deploy-key add "$d/key.pub" --repo tlaniapbx/tlania-repo --allow-write --title release-deploy
gh secret set TLANIA_REPO_DEPLOY_KEY --repo tlaniapbx/tlania-distro --env release < "$d/key"
shred -u "$d/key" "$d/key.pub"; rmdir "$d"
gh secret list --repo tlaniapbx/tlania-distro --env release   # TLANIA_REPO_DEPLOY_KEY
gh secret list --repo tlaniapbx/tlania-distro                 # sin TLANIA_REPO_DEPLOY_KEY
```

En la interfaz web: `tlania-repo` → Settings → Deploy keys → Add deploy key con «Allow write access»;
`tlania-distro` → Settings → Environments → `release` → Environment secrets → Add secret. Si existe
por error en Settings → Secrets and variables → Actions → Repository secrets, se crea primero el del
entorno y después se borra ese. La clave privada no se guarda en ningún otro sitio: para rotarla se
genera otra, se sustituye el secreto y se borra la clave de despliegue anterior.

Material de la clave (FX-39): `GNUPGHOME` y el archivo de la frase de paso viven en `/dev/shm` (tmpfs, en
memoria) del contenedor del trabajo. Si `/dev/shm` no existe o no es un tmpfs escribible, el paso escribe
un `::warning::` y usa `/tmp` (disco del contenedor desechable); el último paso los destruye igual.
`tlania/deb-build:13` es una imagen local (`docker/deb-build`) sin copia en ningún registro, así que el
trabajo no puede usarla: corre en la misma imagen `debian:13` fijada por digest e instala `aptly`,
`gnupg`, `gpg`, `gpg-agent`, `gpgv` y `dpkg-dev` en las versiones exactas de esa imagen
(`aptly=1.6.1+ds1-3`, `gnupg=2.4.7-21+deb13u1`, `gpg*=2.4.7-21+deb13u1+b5`, `dpkg-dev=1.22.22`). Si una
versión puntual de Debian retira una de ellas, el paso falla: se actualizan a la vez el flujo y la imagen.
Cuando exista una copia de la imagen en un registro, el trabajo pasa a usarla fijada por digest.

Claves de host (FX-40): `deploy` escribe un `known_hosts` con las tres claves de `github.com` publicadas
por GitHub (SHA256 `+DiY3wvvV6TuJJhbpZisF/zLDA0zPMSvHdkr4UvCOqU` ed25519,
`p2QAMXNIC1TJYWeIOttrVc98/R1BUFWu3/LiyKgUfQM` ecdsa, `uNiVztksCsDhcc0u9e8BujQXVUpKZIDTMczCvj3tD2s` rsa) y
usa `StrictHostKeyChecking=yes`. Si GitHub rota una clave, se actualizan el flujo y
`repo/tests/workflow_test.sh`.

Contrato con el CI de cada componente: el artefacto `debs-<repo>-<sha>` debe contener los `.deb`, el
paquete fuente (`.dsc` y sus tarballs) y `SHA256SUMS` (formato `sha256sum`) que cubra todos ellos.
`repo/collect.sh <salida> <pool-publicado> <artefacto>...` rechaza, nombrando el archivo, una suma que no
coincide, un archivo ausente, un `.deb` no listado, un `.deb` sin su `.dsc`, una versión menor que la ya
publicada y la misma versión con otros bytes.

Revisor obligatorio en el entorno `release`: el plan de repositorios privados no lo permite (evidencia de
T8.2); se añade en T20.6. Hasta entonces toda ejecución que no sea de prueba la inicia el usuario o se
hace con su visto bueno explícito.

## Configuración manual del cliente

Lo normal es instalar `tlania-archive-keyring` y `tlania-release` (el instalador y el netinstall lo
hacen). A mano, en Debian 13 amd64:

```bash
base=https://tlaniapbx.github.io/tlania-repo/debian
# 1. Anillo de claves: comprobar la suma y la huella contra un canal que no dependa de la clave
#    (README de tlania-release, notas de la versión)
wget https://tlaniapbx.github.io/tlania-repo/tlania-archive-keyring.pgp{,.sha256}
sha256sum -c tlania-archive-keyring.pgp.sha256
gpg --show-keys tlania-archive-keyring.pgp     # A6D2 4829 7AB2 E6CE E70A  5C5E 755F C777 9BC9 9E1A
# 2. Cadena Release: InRelease firmado -> Packages -> .deb
wget "$base/dists/tlania-13-testing/InRelease" "$base/dists/tlania-13-testing/main/binary-amd64/Packages"
sqv --keyring tlania-archive-keyring.pgp --cleartext --output Release InRelease
awk '/^SHA512:/ {f = 1; next} /^[^ ]/ {f = 0} f && $3 == "main/binary-amd64/Packages" {print $1}' Release
sha512sum Packages                                    # las dos sumas deben coincidir
# 3. Descargar los dos paquetes (ruta Filename: de Packages) y comprobar su SHA256 con Packages
wget "$base/pool/main/t/tlania-release/tlania-archive-keyring_<versión>_all.deb" \
     "$base/pool/main/t/tlania-release/tlania-release_<versión>_all.deb"
sha256sum tlania-*.deb
# 4. Instalar: tlania-release deja /etc/apt/sources.list.d/tlania.sources con Signed-By
sudo apt install ./tlania-archive-keyring_<versión>_all.deb ./tlania-release_<versión>_all.deb
sudo apt update
```

`/index.html` del sitio da la variante con un origen provisional `tlania-bootstrap.sources`, que se borra
después de instalar los dos paquetes (dos orígenes con la misma URI y distinto `Signed-By` hacen fallar
`apt-get update`).

## Cambio de canal

`/etc/apt/sources.list.d/tlania.sources` tiene tres estrofas: `tlania-13-testing` (`Enabled: yes`),
`tlania-13` (`Enabled: no`) y `deb-src` de `tlania-13-testing` (`Enabled: no`). Cambiar de canal es cambiar
`Enabled:` en la estrofa cuyo `Suites:` corresponde, a mano o con el módulo de la interfaz web
(`betachannel`, que llama al ayudante privilegiado de T14.2); el archivo es un conffile de `tlania-release`
y una actualización del paquete conserva los valores del administrador.

## Verificar una descarga

```bash
apt-get download tlania-framework                     # o cualquier paquete de Tlania
apt-cache show tlania-framework | grep -E '^(Version|SHA256):'
sha256sum tlania-framework_*.deb                      # debe coincidir con SHA256 de Packages
```

La cadena completa: `InRelease` (firma SHA-512 de la subclave, comprobada por sqv con el anillo de
`Signed-By`) → sumas `SHA512` de `Packages` dentro de `Release` → `SHA256` de cada `.deb` en `Packages`.
`release-manifest.txt` (firmado) lista además el sha256 de cada archivo del árbol.

## Presupuesto de tamaño (D36, medido 2026-11-21)

Todavía no existe ningún `.deb` de los componentes (Fase 15), así que el árbol se estimó con partes
medidas: los tarballs originales de Asterisk que usará `tlania-asterisk` (D41), los paquetes binarios
equivalentes de la línea EL10 (sin depuración) y el tarball fuente nativo de cada componente
(`git archive` de la rama `debian13` comprimido con `xz -6`, como `dpkg-source`). El flujo imprime el
`du -sb` real de cada publicación; el primer ensayo real sustituye esta estimación.

| Parte | Tamaño |
|---|---|
| Fuentes de `tlania-asterisk`: `asterisk-24.0.0.tar.gz` 26,5 MB, `pjproject-2.17.tar.bz2` 9,0 MB, `asterisk-moh-opsound-wav-2.03` 15,4 MB, sonidos `core-en-gsm` 2,5 MB y `core-es-gsm` 3,0 MB | 56,3 MB |
| Binarios de `tlania-asterisk` (proxy EL10: principal 5,6, moh 15,1, sonidos en 2,5 y es 3,1, devel 0,5) | 26,9 MB |
| Fuentes nativas de los 20 paquetes restantes (mayores: tlaniaPBX 22,6, tlania-pbx 12,3, tlania-framework 8,3, tlania-system 6,5, tlania-reports 5,5 MB) | 67,3 MB |
| Binarios de esos 20 (proxy EL10: árbol `x86_64` 92,4 MB menos Asterisk) | ~65,5 MB |
| Índices, `Contents`, manifiestos | < 5 MB |
| **Una versión completa** | **~216 MB** |
| Cada versión siguiente (pool solo crece; los tarballs originales de Asterisk se reutilizan mientras no cambie la versión de Asterisk; peor caso: todos los componentes cambian) | ~160 MB |
| Dos versiones retenidas | ~376 MB |
| Cinco mayores archivos | `asterisk-24.0.0.tar.gz` 26,5 MB; binario tlaniaPBX ~24,6 MB; fuente tlaniaPBX ~22,6 MB; tarball moh 15,4 MB; binario moh ~15,1 MB |
| Archivos de más de 100 MB | ninguno |
| Versiones que caben bajo 800 MB | 4 (216 + 3 × 160 = 696 MB); la quinta pasa de 800 MB |

Regla (supuesto heredado de EL10 sobre el «margen»): GitHub Pages mientras dos versiones retenidas queden
por debajo de 800 MB y ningún archivo llegue a 100 MB. Ambas se cumplen: **GitHub Pages de
`tlaniapbx/tlania-repo`** (árbol APT en `/debian/`). Pages no está disponible para repositorios privados
en el plan gratuito: se publica cuando los repositorios sean públicos (T20.6); hasta entonces el árbol se
construye y se prueba como artefacto. Antes de la quinta versión hay que decidir una poda (o el respaldo
de D36, SourceForge) porque el pool nunca se borra solo. Más formatos de sonido (ulaw, alaw, g722) o un
`Asterisk` nuevo cambian la cuenta: volver a medir.

## Disponibilidad de fuentes (T16.5)

- Cada componente publica su paquete fuente (`.dsc` y tarballs) en la misma suite; con la estrofa
  `deb-src` en `Enabled: yes`, `apt-get source tlania-framework` lo descarga. `publish_test.sh` comprueba
  que cada binario de `Packages` tiene su fuente en `Sources` con la misma versión (0 huérfanos) y que el
  tarball descargado coincide con el sha256 de `Sources`; `collect.sh` rechaza un `.deb` sin su `.dsc`.
- ISO: `iso/sources-list.sh packages.tsv > SOURCES.md` (columnas binario, versión, paquete fuente, versión
  fuente, origen; las filas de Debian apuntan a sources.debian.org y snapshot.debian.org para esa versión
  exacta, las de Tlania a la suite y al repositorio en la etiqueta `TLANIA_TAG`).
- SBOM: `iso/sbom.sh packages.tsv` → `tlania-0.1.0-alpha.3-amd64.spdx.json` (SPDX 2.3 JSON; trixie no
  empaqueta ningún generador ni validador SPDX, así que el script lo escribe; determinista con
  `SOURCE_DATE_EPOCH`). Se publica como artefacto de la versión.
- `packages.tsv` (lo escribe la construcción de la ISO, T17.1): una fila por paquete binario, separada por
  tabuladores: nombre, versión, origen (`debian`, `debian-security`, `tlania`), sha256 del `.deb`, paquete
  fuente, versión fuente; las líneas que empiezan por `#` son comentarios.

Texto de la oferta escrita para `LEGAL.md` (se entrega para T20.3; no se edita aquí):

> **Oferta escrita de código fuente.** Durante al menos tres años desde la última distribución de esta
> versión de Tlania, el publicador de Tlania facilitará a cualquier tercero que lo solicite, por un coste no
> superior al de realizar físicamente la distribución, una copia completa en formato legible por máquina
> del código fuente correspondiente de cada programa incluido en la ISO que esté sujeto a la licencia GNU
> GPL versión 2 (sección 3, apartado b) u otra licencia que lo exija, en un soporte habitual para el
> intercambio de software. La solicitud se hace a través del gestor de incidencias de
> https://github.com/tlaniapbx/tlania-distro indicando la versión de la ISO. El código fuente de esos
> programas también está disponible sin coste, para la versión exacta incluida, en los lugares indicados en
> `SOURCES.md`.

## ISO de la versión: snapshot de Debian fijado (FX-95)

La ISO de una versión se construye siempre con `--snapshot`: sin él, `iso/build-iso.sh` toma los
paquetes de Debian del espejo deb.debian.org en vivo y la misma entrada da otra ISO al día siguiente
(rondas 4 y 5 de `docs/installer/results.md`). Regla:

1. Antes de etiquetar la rc se elige la marca de tiempo (`YYYYMMDDTHHMMSSZ`, UTC) y se confirma en
   `iso/lib/iso-build.sh` como `TLANIA_DEBIAN_SNAPSHOT`, con las dos líneas `Date:` que resuelve en el
   comentario. Cómo elegirla: posterior a la versión puntual de la netinst y a la última actualización
   de seguridad que deba llevar la ISO, nunca en el futuro;
   `curl -fsS https://snapshot.debian.org/archive/debian/STAMP/dists/trixie/InRelease | grep -E '^(Version|Date):'`
   debe mostrar la versión puntual de la netinst (`Version: 13.8` para `debian-13.8.0`), y lo mismo con
   `archive/debian-security/STAMP/dists/trixie-security/InRelease` para la fecha de seguridad. Detalle
   en `docs/installer/README.md`, «Debian snapshot rule (FX-95)».
2. La etiqueta de la rc congela esa línea. `lab/from-zero.sh` (etapa 8) la lee con `fz_rc_snapshot` y
   construye la ISO de laboratorio con el mismo `--snapshot`.
3. La construcción de la versión pasa el valor fijado:
   `iso/build-iso.sh ... --snapshot "$(sed -n 's/^TLANIA_DEBIAN_SNAPSHOT=//p' iso/lib/iso-build.sh)"`.
   Sin `--lab-key` y sin `--snapshot` el script se niega antes de escribir nada; `--no-snapshot-dev`
   (solo desarrollo) lo permite y deja escrito «no snapshot (development build, not reproducible)».
   Una versión con `--snapshot` distinto del fijado también se rechaza; `--snapshot-dev-override` (solo
   desarrollo) la permite y deja escrito «differs from the rc pin PIN: development build, not a release
   build». Ningún flujo de `.github/` puede pasar `--no-snapshot-dev` ni `--snapshot-dev-override`
   (`tests/release/snapshot_guard_test.sh`).
4. Antes de publicar se comprueba que la marca de tiempo figura en los cuatro registros de la salida:
   `build.log` (`build-iso: Debian archive: snapshot.debian.org STAMP`), la línea `# debian:` de
   `packages.tsv`, la sección «Archivo de Debian» de `SOURCES.md` y `creationInfo.comment` del SBOM.
   Una ISO sin snapshot no se publica.

## Constantes fijadas del netinstall (FX-52)

`netinstall/tlania-netinstall.sh` lleva tres constantes que se revisan juntas en cada versión:

| Constante | Valor | De dónde sale |
|---|---|---|
| `OFFICIAL_REPO` | `https://tlaniapbx.github.io/tlania-repo/debian` | la línea `URIs:` de `src/tlania.sources` de tlania-release (`OWNER: tlaniapbx` de `release.yml`); `netinstall/tests/preconditions_test.sh` comprueba que son iguales |
| `KEYRING_VERSION` | versión del paquete fuente tlania-release de la versión (`debian/changelog`) | el `.deb` es `pool/main/t/tlania-release/tlania-archive-keyring_<versión>_all.deb` |
| `KEYRING_SHA256` | sha256 de ese `.deb` | el artefacto `tlania-repo-tree` de la ejecución en seco del flujo de publicación con las etiquetas de la rc |

Cuándo (T20.7): las dos constantes del anillo se actualizan **antes de etiquetar la rc de
tlania-distro**, una vez etiquetado tlania-release y terminada la ejecución en seco de la rc. La
publicación promueve ese snapshot sin reconstruir, así que el `.deb` publicado es el mismo byte a byte; un
cambio de `netinstall/` después de la rc obliga a una rc nueva (regla de mismo commit de T20.7). Nunca se
escribe una suma a mano: las constantes se reescriben con `tools/release/pin-keyring.sh` a partir del
`.deb` de ese artefacto (necesita `dpkg-deb`, `gpg` y `sha256sum`; Debian o la imagen
`tlania/ci-deb13:local`):

```bash
deb=tlania-repo-tree/debian/pool/main/t/tlania-release/tlania-archive-keyring_<versión>_all.deb
tools/release/pin-keyring.sh "$deb"                       # KEYRING_VERSION y KEYRING_SHA256
tools/release/pin-keyring.sh "$deb" --repo-url https://…  # además OFFICIAL_REPO (https, host DNS, sin / final)
git diff netinstall/tlania-netinstall.sh                  # solo cambian esas líneas
```

El netinstall instala ese `.deb` con `dpkg -i` como root, así que todo se comprueba con listas de lo
permitido, nunca de lo prohibido. El script lee el `.deb` una sola vez a una copia privada y solo
comprueba y suma esa copia (un cambio del fichero durante la ejecución no puede colar otra suma). Antes
de escribir comprueba:

- **Área de control**: solo los miembros `control` y `md5sums` (ningún `preinst`/`postinst`/`prerm`/
  `postrm`/`config`, `triggers` ni `conffiles`); `control` es un único párrafo bien formado que
  `dpkg-deb -f` lee, cuyos campos (sin distinguir mayúsculas) son solo los del paquete real
  (`Package`, `Source`, `Version`, `Architecture`, `Maintainer`, `Installed-Size`, `Section`,
  `Priority`, `Multi-Arch`, `Homepage`, `Description`), cada uno una vez: ningún `Depends`,
  `Pre-Depends`, `Recommends`, `Conflicts`, `Breaks`, `Replaces`, `Provides` ni `Essential`.
  `Package: tlania-archive-keyring`, `Architecture: all` y versión sin época.
- **Contenido**: solo ficheros normales y directorios (ningún enlace simbólico, enlace duro, dispositivo
  ni FIFO), y solo estas rutas: `usr/share/keyrings/tlania-archive-keyring.pgp`, ficheros directamente
  en `usr/share/doc/tlania-archive-keyring/` (el paquete real lleva `changelog.gz` y `copyright`) y sus
  directorios padre. Cualquier otra ruta (`etc/apt/…`, un `.sources` con la clave en línea, un
  `apt.conf.d`, una unidad de systemd, `../`) se rechaza.
- **Anillo**: contiene exactamente la clave de publicación, la primaria `TLANIA_KEY_FPR` y la subclave
  `TLANIA_SUBKEY` de `iso/lib/iso-build.sh`, sin revocar ni caducar y sin material secreto; y sus bytes
  son exactamente los de `gpg --export` de esa clave importada en un `GNUPGHOME` temporal (binario, no
  armadura ASCII; sin basura, identidades sin firmar ni subclaves sin firma de enlace, que gpg descarta al
  importar). Se compara con la exportación canónica y no con `iso/lib/tlania-archive-keyring.pgp` porque
  la identidad ya la fijan las huellas, y así renovar las autofirmas de la clave (p. ej. ampliar la
  caducidad) no obliga a cambiar a la vez la copia de la ISO.
- **`--repo-url`**: `https://`, un host hecho de etiquetas DNS, ruta opcional sin segmentos `.` ni `..`,
  sin `/` final ni caracteres especiales. **`--script`** no puede ser un enlace simbólico.

Un paquete con otro nombre, una clave de laboratorio o de usar y tirar, la clave de Tlania acompañada de
otra, o cualquier cosa fuera de esas listas se rechaza (salida 1, mensaje `pin-keyring: …`) sin tocar el
script; un error de uso (incluido un `--repo-url` inválido) sale con 2. La suma es la `sha256sum` del
`.deb` entero. Con el mismo paquete una segunda vez el script queda idéntico byte a byte («unchanged»);
`--script RUTA` reescribe otra copia (para ensayos). Pruebas: `tests/release/pin_keyring_test.sh`
(paquetes de prueba hechos con `dpkg-deb -b` o montados con `ar`, uno con la forma del real, el anillo
real y claves de usar y tirar en un `GNUPGHOME` temporal; cada truco del área de control, del contenido y
del anillo, y un cambio del `.deb` durante la ejecución).

El `.deb` del anillo es reproducible: `dpkg-buildpackage` fija `SOURCE_DATE_EPOCH` a la fecha de
`debian/changelog` y `dpkg-deb` acota con ella las fechas y ordena el contenido, así que el mismo commit de
tlania-release construido con las mismas versiones de `dpkg`/`debhelper`/`xz` da la misma suma (dos
reconstrucciones de 0.1.0~alpha3 en `tlania/deb-build:13`, dpkg 1.22.22, dieron la suma del pool de la
pre-rc, `6c319988c59727c9418f2873dae816dc2e2910967a44fda6ecaff2a0c26362f6`). Aun así la suma que se fija
es la del artefacto de la rc, nunca una calculada en otra máquina.

Después de publicar, la verificación externa de T20.7 vuelve a calcularla sobre la URL pública
(`curl -fsSL "$OFFICIAL_REPO/pool/main/t/tlania-release/tlania-archive-keyring_<versión>_all.deb" | sha256sum`)
y el netinstall se ejecuta sin `--keyring-url`. Estado al escribir esto: el script fija `0.1.0~alpha1`
mientras tlania-release está en `0.1.0~alpha3` (la del primer lanzamiento público, 0.1.0-alpha.3, D-L182);
la suma de alpha3 no existe hasta la ejecución en seco de la rc, así que este par queda pendiente para T20.7.

## Pruebas

```bash
cd tlania-distro
img=tlania/deb-build:13
sudo docker run --rm -v "$PWD:/src/tlania-distro:ro" $img bash /src/tlania-distro/repo/tests/publish_test.sh
sudo docker run --rm -v "$PWD:/src/tlania-distro:ro" $img bash /src/tlania-distro/repo/tests/collect_test.sh
sudo docker run --rm -v "$PWD:/src/tlania-distro:ro" $img bash /src/tlania-distro/repo/tests/rotation_test.sh
DOCKER="sudo docker" bash repo/tests/client_test.sh     # contenedor debian:13 limpio, HTTP en 127.0.0.1
sudo docker run --rm -v "$PWD:/src/tlania-distro:ro" $img bash /src/tlania-distro/repo/tests/workflow_test.sh
bash repo/tests/act_release_test.sh                      # necesita python3 con PyYAML
bash iso/tests/sbom_test.sh
bash iso/tests/snapshot_test.sh                          # FX-95, sin red
bash tests/release/snapshot_guard_test.sh
sudo docker run --rm -v "$PWD:/src/tlania-distro:ro" tlania/ci-deb13:local bash /src/tlania-distro/tests/release/pin_keyring_test.sh
```

`client_test.sh` cubre el cliente limpio: `apt-get update` correcto con `Signed-By`, instalación, versión
anterior instalable, y fallo con error de firma (sin instalar nada) cuando cambia un byte de `InRelease`,
cuando `Release` se sustituye sin volver a firmar y cuando el anillo contiene otra clave; y fallo con `E:`
de suma (*hash mismatch*) cuando `Packages` cambia sin volver a firmar (FX-42). `workflow_test.sh` ejecuta
los scripts del flujo contra `gh`/`git` simulados: resolución por `git/ref/tags`, `ls-remote` que falla
cerrado, `first_release`, ref de ejecución, el token fuera de URL y argumentos, y un `deploy` sobre un
repositorio desnudo local (vacío, primera versión, árbol sin cambios → sale con 0 sin commit).
