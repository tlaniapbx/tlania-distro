# Lista de defectos y correcciones (fixes)

Pedido del usuario (2026-11-22, literal): "ve anotando los defectos para corregirlos has una lista de  fixes"

Registro vivo de los defectos encontrados durante las fases 15-20. Cada defecto se anota en cuanto
aparece, con su evidencia, y se mueve a "Corregidos" con su commit cuando queda verificado.
Estado: `abierto` · `en curso` (hay un worker asignado) · `bloqueado` (depende de algo externo).

## Abiertos

| ID | Repo / área | Defecto | Evidencia | Estado |
|---|---|---|---|---|
| FX-01 | tlania-system | Restaurar un respaldo desde la GUI reemplaza `/var/www/db/acl.db` y le devuelve el grupo `asterisk`: XMPP deja de autenticar hasta que corre `prosodygroup` | worker de migración D4, known-limits L11 | corregido en db21db0 |
| FX-02 | tlania-email_admin | Encola la creación de la base del webmail en el spool de tlania-firstboot sin depender de tlania-firstboot; funciona solo por el orden de instalación | worker del preseed, punto abierto 4 | corregido en 04bfa37 |
| FX-03 | tlania-framework | `debian/man/tlania-import.8` menciona "Issabel" y hace fallar `no_issabel_test.sh` (falta excepción en keep.txt o redactarlo) | CI local de tlania-framework, 1 hit | corregido en tlania-framework 8d6f23f |
| FX-04 | tlania-framework | `tlania_export_test.sh` y `tlania_import_test.sh` superan el timeout de 600 s por prueba en el host con HDD; la prueba de importación además exige un usuario con entrada en passwd | CI local 45/3; import > 30 min | abierto |
| FX-05 | tlania-email_admin | `deb_lifecycle_test.sh: purge exits 0` falló una vez en CI (40/1); aislado pasa 41/0. Posible prueba inestable | worker de GUI | abierto |
| FX-06 | tlania-security | `mod_csrf_test.php`: 10 comprobaciones de letsencrypt fallan dentro del contenedor de CI; en el árbol pasan 180/0 | worker de GUI, causa no confirmada | abierto |
| FX-07 | tlania-distro ISO | OVMF a veces no lee `\EFI\BOOT\grubx64.efi` del CD ("Device Error") y no arranca el instalador; un reintento lo resuelve (F8) | QEMU local, primer intento UEFI | abierto |
| FX-08 | tlania-distro ISO | Con la red desactivada en d-i, `hostname --fqdn` no tiene dominio y postfix queda con `myhostname = <host>.UNKNOWN` | worker del preseed, punto abierto 3 | abierto |
| FX-09 | tlania-distro ISO | Faltan filas de la matriz T17.5: dos verdes seguidos con todas las etapas (bloqueado por FX-22/23/24), qemu64 en UEFI (FX-28). Ya probados: Secure Boot (SecureBoot enabled), Nehalem 44/0, ruta atendida | phase-17 T17.5 | abierto (tras FX-22..24) |
| FX-10 | tlania-distro netinstall | La base QEMU sale del ISO de laboratorio con preseed, no del kernel/initrd del netinst con `url=` como pide la spec | worker de netinstall | abierto |
| FX-11 | docs (varios repos) | URLs `github.com/tlaniapbx/...` en la documentación deben pasar a `github.com/tlaniapbx/...` (LEGAL.md, docs/release/*, docs/manual/02, docs/debian/*) | `grep -rl github.com/tlaniapbx` | corregido en 22 repos + distro 594bff3 (resto en FX-45) |
| FX-12 | docs | Modo del archivo sasldb documentado distinto del que deja el paquete | cola del orquestador | corregido en tlania-email_admin 61b8b6a (README; seguimiento FX-46) |
| FX-13 | tlania-email_admin (docker) | `roundcube-gc.service` falla con 217/USER en docker (falta CAP_SYS_ADMIN); solo afecta al entorno de pruebas | worker de GUI | abierto (solo docker) |
| FX-14 | publicación | Confirmar que el plan de ElevenLabs permite redistribuir el audio de las voces de Tania antes de publicar (T20.3) | T15.7 | abierto |
| FX-15 | tlaniapbx (GitHub) | Repos sin crear todavía: tlania-prosody-auth, tlania-portknock, tlania-packetbl; después, claves de despliegue, secretos y sincronización del workflow | official-retry.log | corregido: 23 repos en tlaniapbx, claves de despliegue, secretos y workflow sincronizados (CI-DONE) |
| FX-16 | laboratorio | Disco del host Proxmox con errores de E/S, raíz en solo lectura: bloquea el ensayo T18.5 en laboratorio, la fila de laboratorio de T17.4/T17.5 y la fase 19 | dmesg ~450 errores | bloqueado (usuario) |
| FX-17 | laboratorio | Al reparar el host: destruir las VMs 200, 201, 220, 240-244, 246 y los CT 210, 211 (apagadas, sin uso) | qm list / pct list | bloqueado (FX-16) |
| FX-18 | CI esqueleto (todas las forks) | `deb13.sh` construye solo binarios (`-b`) y `deb13.yml` sube solo `*.deb`: sin `.dsc`, tarballs ni `SHA256SUMS`, el `collect.sh` del release real se detiene en "SHA256SUMS: missing" | dry run fase 16, defecto 2 | corregido en 22 repos (CI completo + SHA256SUMS) |
| FX-19 | tlania-distro `docker/deb/Dockerfile` | La imagen conserva la fuente de construcción `file:/opt/tlania-repo`; en el sistema de costura `apt-get update` da `Err: … Is a directory` | dry run fase 16, defecto 3 | corregido en distro 594bff3 |
| ~~FX-20~~ | tlania-asterisk (T15.7) | El tarball de los sonidos extra es-MX pesa 162 MB: supera el límite de 100 MB por archivo de GitHub y suma ~260 MB por release al repo apt en GitHub Pages (D36) | dry run fase 16, defecto 4 | corregido en aa2f1d6 (tarballs por formato, máx. 18,4 MB) |
| FX-21 | validación | En docker `/proc/<pid>/maps` no es legible: needrestart no detecta bibliotecas reemplazadas; la prueba "Asterisk no se reinicia" a nivel de bibliotecas necesita VM/LXC | dry run fase 16, defecto 5 | bloqueado (FX-16 o QEMU) |
| FX-22 | tlania-framework | `tlania-module-sync.service` corre en el primer arranque antes de que exista `asteriskuser` (`After=mariadb.service` solamente): los GRANT de meetme y endpointconfig fallan (`ERROR 1133`) de forma no determinista; rompe la conferencia 1044 y endpointconfig2 | matriz ISO, invitado dev-uefi-host | corregido en framework 5f6140d |
| FX-23 | tlania-distro ISO | El pool de la ISO tiene versiones viejas (tlania-system 5.0.0.30, tlania-email-admin 5.0.0.18, sin los arreglos de prosody-auth/framework): reconstruir la ISO con los paquetes corregidos antes de repetir la matriz | matriz ISO | abierto (tras T15.7) |
| FX-24 | tlania-control-panel | Etapa 11 de la batería: `control_panel: live data shows trunk2` falla en el invitado de la ISO | matriz ISO | no es defecto del producto (control-panel 18d2251 agrega la prueba); la batería pasa a FX-47 |
| FX-25 | tlania-distro ISO | Tras instalar desde la ISO no queda ninguna fuente de Debian (solo el pool de la ISO y el repo Tlania aún no publicado): sin actualizaciones de seguridad | matriz ISO, defecto 6 | corregido en distro 3358b58 |
| FX-26 | tlania-distro ISO | Instalación atendida: `usuario` no queda en el grupo `sudo` y `sudo` dice "unable to resolve host tlania" | matriz ISO, atendida | corregido en distro 3358b58 |
| FX-27 | tlania-distro docker/tests | `gui_functional_a.sh`: `md5sum $REPOS` con `$REPOS` vacío lee el resto del script por stdin y la suite termina en silencio con rc 0 | matriz ISO, H1 | corregido en distro 3358b58 |
| FX-28 | entorno de pruebas | Con CPU qemu64, el OVMF 202608 de Arch se cuelga en el logo de TianoCore; la fila qemu64 queda sin probar en UEFI | matriz ISO | abierto (solo prueba) |
| FX-29 | tlania-asterisk / alojamiento | Las fuentes de las voces de Tania apuntan al release privado `tlaniapbx/asterisk-sounds-es-mx` v1.0.0, que solo tiene los tarballs gsm por formato (faltan ulaw, alaw y g722); además los .deb de sonidos (~82 MB) se vuelven a subir con cada revisión de tlania-asterisk. Decisión: paquete fuente propio `tlania-sounds-es-mx` en tlaniapbx con los 8 tarballs como assets de su release | worker T15.7, pendientes 1-3 | corregido en 15acd0b + tlaniapbx/tlania-sounds-es-mx |
| FX-30 | tlaniaPBX | DAHDI (`dahdiconfig`) sigue con `language en` por defecto | worker T15.7, pendiente 4 | corregido en tlaniaPBX d3aa4e6a |
| FX-31 | tlania-firstboot | `--cli init` desatendido no pasa por el diálogo de idioma: Asterisk queda en español pero la interfaz web en inglés | worker T15.7, pendiente 5 | corregido en tlania-firstboot e2a67dd |
| FX-32 | tlania-framework / tlaniaPBX | R8: `tlania-name-migration --scan` sale con código 2 en el destino de la fuente (b); con la fuente (a) sale 0 | ensayo T18.5 en QEMU | corregido en distro a6353bb |
| FX-33 | tlania-distro tests/migration | R9: el desvío de llamada que la etapa 05 deja en el origen viaja con astdb y la batería espera que conteste 7902 (contesta 7903); además la grabación de la llamada queda en 0 bytes | ensayo T18.5 | corregido en distro a6353bb (causa real: zona horaria; L12) |
| FX-34 | varios | Etapa 11 de la batería tras importar: XMPP `not-authorized`, "restore: asterisk tables identical" falla y dos comprobaciones de aprovisionamiento de teléfonos fallan | ensayo T18.5, R16 | parcial: need_reload corregido (framework da6c104), XMPP no era defecto; resto en FX-47 |
| FX-35 | tlania-distro tests/migration | R13: `compare.sh` marca el archivo de cuota de Cyrus (`user.mig1`, límite L5) y `mail-cyrus-domain` aunque el correo se entrega y se lee | ensayo T18.5 | corregido en framework da6c104 + distro a6353bb |
| FX-36 | entorno de pruebas | `tlania-docker-init` de `tlania/controlpanel:alma10` supera su timeout de 15 min en el host con HDD | ensayo T18.5 | abierto (solo prueba) |
| FX-37 | tlania-distro release.yml | **Bloqueante.** Si el `git ls-remote` del árbol publicado falla (token, permisos, red) se trata como "primer release": se omiten las comprobaciones de downgrade, se pierden los snapshots anteriores y el deploy reemplaza todo el sitio (`release.yml:104-107,171,301`, `publish.sh:101`) | verificador fase 16, B1 | corregido en distro ba3a790 |
| FX-38 | tlania-distro release.yml | **Bloqueante.** "Deploy solo con etiquetas" no se cumple: `gh api …/commits/$TAG` acepta ramas y SHA y la regex acepta `main`; no se comprueba la ref de tlania-distro que ejecuta (`release.yml:83,95`) | verificador fase 16, B2 | corregido en distro ba3a790 |
| FX-39 | tlania-distro release.yml | GNUPGHOME y archivo de passphrase en `/tmp` del contenedor (disco), no en `/dev/shm` (N1); paquetes de firma instalados sin fijar en lugar de la imagen `tlania/deb-build:13` por digest (N2) | verificador fase 16 | corregido en distro ba3a790 (herramientas fijadas sobre el digest de debian:13; deb-build:13 no está en un registro) |
| FX-40 | tlania-distro release.yml | El token de artefactos va en la URL de clonado (argv y `.git/config`) (N3); `StrictHostKeyChecking=accept-new` en lugar de la clave fijada de github.com (N4); el `git commit` del deploy falla si el árbol no cambió (N5) | verificador fase 16 | corregido en distro ba3a790 |
| FX-41 | tlania-distro, tlania-release | Dueño `tlaniapbx/` fijo en `release.yml`, `src/tlania.origins` y las URIs de `tlania.sources`; debe pasar a `tlaniapbx` en ambos repos a la vez (contrato entre repos) (N6) | verificador fase 16 | corregido en distro ba3a790 + tlania-release a431014 |
| FX-42 | pruebas | Convertir las sondas del verificador en pruebas de regresión: Packages alterado sin refirmar → hash mismatch; resolución de tag por `git/ref/tags/`; `ls-remote` que falla cerrado; árbol vacío en un release posterior debe fallar | verificador fase 16 | corregido en distro ba3a790 |
| FX-43 | tlania-distro | `release.yml` y `docs/release/*.md` dicen "21 repositorios"; el token de release debe alcanzar el repo nuevo tlania-sounds-es-mx; el manual sigue apuntando a `tlaniapbx/asterisk-sounds-es-mx`; README de tlania-firstboot sin el comportamiento de idioma de `--cli init` | worker de sonidos | corregido en distro ba3a790 + ea2b330 |
| FX-44 | tlania-release | El UID de la clave de firma real incluye `https://github.com/tlaniapbx/tlania-distro`: hay que reemitir el UID (o la clave) con la URL de tlaniapbx antes de publicar; mientras, la documentación que cita el UID conserva la URL vieja | lote de fixes, FX-11 | abierto |
| FX-45 | varios | Quedan URLs `tlaniapbx`: los 21 `SECURITY.md` y `CONTRIBUTING.md`, los README de módulos de tlaniaPBX, constantes de código (`PRODUCT_URL` en tlania-framework, `TLANIAPBX_*_URL` en tlaniaPBX, applet de noticias de tlania-system con su prueba), `components.list`, `iso/*`, `lab/*`; y el repo apt publicado `tlaniapbx.github.io/tlania-repo` (404) necesita su nuevo hogar en tlaniapbx | lote de fixes, FX-11 | corregido en 20 repos + distro (quedan las URLs del repo apt, ligadas a FX-41) |
| FX-46 | tlania-email_admin | `dpkg-statoverride` sigue registrando `/etc/sasldb2` como `root sasl 660` mientras el producto lo deja 0640; el comentario de `backupengine:3730` dice `root:mail`; `deb_lifecycle_test.sh:73` vuelve a ejecutar `tlania-email-config` y no prueba lo que deja el paquete solo | lote de fixes, FX-12 | corregido en tlania-email_admin 5.0.0.22 |
| FX-47 | tlaniaPBX tests/real-server | `11_services.sh` fija `/tftpboot` en cuatro lugares (debe ser `/srv/tftp`, `dir.tftp_root`); su chequeo de restauración falla si hay un Apply Config pendiente antes del respaldo; `control_panel: live data shows trunk2` espera una troncal que la fuente no tiene | migración FX-34 | corregido en tlaniaPBX be13e77d |
| FX-48 | tlania-distro tests/migration | `compare.sh` falla `mariadb-asterisk` por dos cambios intencionales sin documentar: `ampusers.password_sha1` (la importación aplica el secreto AMI del destino) y `module_xml.time` | migración FX-34 | corregido en distro 74e6461 (L13, L14) |
| FX-49 | tlania-system | La restauración de respaldo por GUI (`postrestore_em_mailbox` en backupengine) probablemente tiene el mismo problema de buzón vacío de Cyrus que tapa al restaurado (FX-35) | migración FX-35 | no es defecto (la restauración reemplaza la partición); prueba de regresión tlania-system ddc18ea |
| FX-50 | verificación | Confirmar R16 (restauración) y la importación con paquetes reconstruidos (la prueba usó una copia en caliente de `TlaniaImport.class.php`) | migración | abierto (tras reconstruir la ISO) |
| FX-51 | todos los repos | `Maintainer:` de los 22 `debian/control` es `taniapbx@gmail.com` pero las entradas nuevas del changelog usan la identidad oficial `taniapbx@gmail.com`: lintian lo marca como NMU. Decisión: el Maintainer pasa a la identidad oficial del proyecto (Evert Daniel Romero Garrido <taniapbx@gmail.com>) | worker FX-45/46 | corregido en 21 repos (control, copyright y entrada de changelog firmada con la identidad oficial); tlania-release lo hace con FX-41 |
| FX-52 | tlania-distro netinstall | `netinstall/tlania-netinstall.sh:37-39` fija `KEYRING_VERSION=0.1.0~alpha1`, su sha256 y `OFFICIAL_REPO=https://tlaniapbx.github.io/...`: al publicar el primer release en tlaniapbx hay que actualizar versión, suma y URL juntas; además el token `TLANIA_ARTIFACTS_TOKEN` debe incluir tlania-sounds-es-mx | worker de release | abierto (al publicar, fase 20) |
| FX-53 | tlania-distro release.yml | Defensa en profundidad: el deploy acepta cualquier `refs/tags/*` sin aplicar `TAG_RE`, y no comprueba que el sitio clonado siga en el commit que vio collect (un push manual entre collect y deploy se sobrescribiría sin aviso) | verificador fase 16 (recheck) | abierto (no bloqueante) |
| FX-54 | tlania-distro docs/release | `notes-0.1.0-alpha.md` (≈158-165) todavía describe el camino puente retirado (`tlania-migrate-from-issabel`); reescribir con la migración export/import antes de publicar | worker B4 | abierto |
| FX-55 | pruebas de ciclo de vida (varios repos) | El helper `check()` de las pruebas `deb_lifecycle_test.sh` siempre devuelve 0 (termina con un echo), así que `check … && paso` nunca condiciona nada | worker B2 | abierto |

## Corregidos

| ID | Repo | Defecto | Commit | Verificación |
|---|---|---|---|---|
| B1 | tlania-system | `/var/www/backup` propiedad de root | f7b0e0b | packaging_test 178/4 → 182/0 |
| B2 | tlania-system | Falta `tracepath` | f7b0e0b | packaging_test |
| B3 | tlania-system | `meet.db` vacío de root (lo creaba la prueba); `dahdiconfig` abría `hardware_detector.db` en escritura como root | f7b0e0b, distro 0bf2370 | dahdiconfig_readonly_test 7/7 |
| B4 | tlania-security | fail2ban fallaba en el primer arranque (no existía el log de Asterisk) | 6715db4 | packaging_test 205/2 → 207/0 |
| B5 | tlania-email_admin | cyrus-imapd fallaba por nntp durante la instalación | 7c10d0f | e1_packaging_test; CT 231 |
| M-D1 | tlaniaPBX, tlania-framework | `install_amp` moría con ajustes importados (`__()` indefinida, valor vacío) | 293dfd2b, e6f69f8 | test PHP 4 FAIL → pass; statements 84/0 |
| M-D2 | tlania-framework | Importación de Roundcube fallaba por tablas de sesión/caché | e6f69f8 | tlania_import_test (verde pendiente) |
| M-D3 | tlania-email_admin | Cyrus sin STARTTLS ni IMAPS | 9403dd8 | login 143-starttls y 993-ssl OK |
| M-D4 | tlania-prosody-auth, tlania-framework | XMPP no autenticaba: Prosody no podía leer `acl.db` 0640 | a60294f, e6f69f8 | `not-authorized` → `SUCCESS` |
| M-D6 | tlania-framework | Dueño de los archivos de TFTP en el mapa de rutas | e6f69f8 | mapas idénticos |
| I-D1/D4 | tlania-distro | roundcube intentaba crear su base sin MariaDB durante d-i | 6242bf4 | instalación BIOS/UEFI 43/0 |
| I-D2 | tlania-distro | Faltaba `postfix/mailname` en el preseed | 6242bf4 | `/etc/mailname` = hostname |
| I-D3 | tlania-distro | Faltaba `cyrus-common/removespools` | 6242bf4 | preseed_test 27/0 |
| I-D5 | tlania-distro | Pregunta "continuar sin réplica en red" | 6242bf4 | `Value: true` en el registro del instalador |
| I-D6 | tlania-distro | Restos `rc` de exim4 y systemd-timesyncd tras la instalación | 6242bf4 | 928/936 paquetes `ii` |
| R-1 | tlania-distro | `release.yml` verify instalaba tlania-release con `dpkg -i` (faltaba `ucf`) | 291c5b3 | workflow_test 35/2 → 37/0; dry run success |
