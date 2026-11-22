# docs/debian — Investigación y spikes de Tlania sobre Debian 13

Esta carpeta reúne la evidencia de la línea Debian 13 (trixie) + Asterisk 24 LTS: el informe de
investigación inicial, el inventario de supuestos de EL/RPM en el código y los spikes de la Fase 13
(T13.2 y T13.3) que confirman o ajustan las decisiones D27-D35 del plan. El plan y sus decisiones
viven en `odd/tasks/tlania-debian13.md`; los documentos de aquí son la evidencia en la que se apoyan.

## Archivos

| Archivo | Qué es |
|---|---|
| `research-2026-11-21.md` | Informe de investigación del 2026-11-21: ciclo de vida de Debian 13, paquetes de trixie, Asterisk 24, DAHDI, lecciones de FreePBX 17, ISO, repositorio APT y firma, empaquetado, AppArmor, red y logs, migración desde RPM. Cada afirmación lleva la marca [V] verificada, [I] inferencia o [NC] no confirmada. Termina con la tabla de puntos de decisión que el plan recogió después en sus decisiones. |
| `el-assumptions-inventory.md` | Inventario de solo lectura de los supuestos EL/RPM en los 22 repositorios (gestor de paquetes, nombres de unidades, rutas, usuarios, SELinux, scriptlets, firewall y logs, DAHDI, detección del sistema operativo, instalador, CI, Docker), con rutas `archivo:línea` y los 15 riesgos principales de la migración. Es la entrada del plan v3 (D22). |
| `packaging-guide.md` | Guía de empaquetado de la fase 15 (T15.3): reglas R1-R10 con su forma de cumplirlas, tabla R1 de nombres de Debian 13 confirmados con `apt-cache policy`, plantillas copiables de `debian/` (control, rules, install, module.conf, scripts del mantenedor, sysusers, tmpfiles, ucf, lintian-overrides, copyright), el mecanismo de activadores de los módulos con los hechos medidos, el contrato de CI y pruebas (`TLANIA_DEB_DIR`), la política de lintian/piuparts, los errores de los pilotos y el ensayo con tlania-extras. Es el contrato de los escritores de T15.4. |
| `spikes/ENV-docker.md` | Entornos Docker de Debian 13 (T13.2): imagen de construcción `tlania/deb-build:13` y base de pruebas `tlania/base:deb13`. |
| `spikes/S-*.md` | Un documento por spike de T13.3, con la estructura fija Estado / Pregunta / Método / Salida observada / Resultado / Decisión / Pendientes. |

## Estado de los spikes

Estados y decisiones tomados de cada documento (2026-11-21).

| Spike | Entorno | Estado | Decisión | Qué confirmó |
|---|---|---|---|---|
| [ENV-docker](spikes/ENV-docker.md) | Máquina de desarrollo (Docker) | Hecho | D26 confirmada; D28 confirmada en parte | El `.deb` de prueba se construye sin avisos de lintian y se instala en la base; systemd `running`; el pool `www` de serie se neutraliza con un drop-in `zz-`. |
| [S-WEB](spikes/S-WEB.md) | Contenedor `tl13-base-1` | Hecho | D28 confirmada (y D26 para esta superficie) | Apache como `www-data` + pool de php-fpm `tlania` como `asterisk`: login, módulos, sesiones, subidas, helper por sudo y SSE funcionan; la alternativa `User asterisk` se rechaza (503). |
| [S-DB](spikes/S-DB.md) | Contenedor `tl13-base-1` | Hecho | Sin decisión D propia; D22/D23/D30 no afectadas | Valores por defecto de MariaDB 11.8; tres correcciones de plataforma para T14.1 (sentencia de root, ruta de `pidof`, ruta/nombre del driver ODBC). |
| [S-MAIL](spikes/S-MAIL.md) | CT 211 (LXC Debian 13) | Hecho | D30 confirmada | Cyrus IMAP 3.10 + Postfix (LMTP) + sasl2-bin funcionan sin cambiar el código fuente; seis diferencias de configuración para T14. |
| [S-NET](spikes/S-NET.md) | VM 201 | Hecho | D29 confirmada (con ajuste) | NetworkManager toma la interfaz principal tras comentar la stanza de ifupdown y reiniciar NetworkManager; sobrevive a un reinicio. |
| [S-F2B](spikes/S-F2B.md) | VM 201 | Hecho | D31 confirmada | fail2ban 1.1 usa el backend del journal para sshd; sin rsyslog no hay `mail.log`; la acción nftables funciona en una tabla propia. |
| [S-DAHDI](spikes/S-DAHDI.md) | VM 202 (destruida) | Hecho, bloqueado en parte por el hardware del laboratorio | D33 confirmada, con un cambio en los hechos | `dahdi-dkms` 3.1.0 compila en 6.12.117 y `wctdm24xxp` carga; la TDM410 no se puede pasar a una VM (RMRR del BIOS del host): bloqueo nuevo para T19.4. |
| [S-KEY](spikes/S-KEY.md) | Host de desarrollo + contenedor `debian:13` | Hecho | D35 confirmada | La clave RSA-4096 existente (firmas SHA-512) pasa apt 3.0.4/sqv 1.3.0 sin avisos. |
| [S-APPARMOR](spikes/S-APPARMOR.md) | VM 201 | Hecho | D32 confirmada | AppArmor habilitado de serie no confina ningún proceso de la pila de Tlania y no registra ningún DENIED. |
| [S-AST](spikes/S-AST.md) | Contenedor desechable + QEMU local (TCG) | Hecho | D27 y D8 confirmadas | Asterisk 24.0.0 compila en trixie sin ajuste nativo de CPU y arranca en x86-64-v1 emulada (`-accel tcg -cpu qemu64`); directorio de módulos `/usr/lib/asterisk/modules`. |
| S-ISO | QEMU local (BIOS, UEFI, UEFI + Secure Boot) | Hecho ([`spikes/S-ISO.md`](spikes/S-ISO.md)) | D34 confirmada | Remasterización de la netinst con xorriso, pool firmado en el disco y preseed; instalación sin red. |

## Relación con las decisiones D27-D35

Varias decisiones del plan nombran el spike que las confirma o las cambia. Esta es la correspondencia:

| Decisión | Tema | Spike que la prueba | Estado |
|---|---|---|---|
| D27 | Paquete `tlania-asterisk` (24.x, pjproject incluido, lista de D8, sin indicadores nativos de CPU, `/usr/lib/asterisk/modules`) | S-AST | Confirmada |
| D28 | Pila web: Apache `www-data` + pool de php-fpm `tlania` como `asterisk` | S-WEB (ENV-docker en parte) | Confirmada |
| D29 | Red mediante NetworkManager con traspaso de la entrada de ifupdown en el primer arranque | S-NET | Confirmada; el traspaso debe reiniciar NetworkManager |
| D30 | Correo Cyrus IMAP + Postfix + sasl2-bin; sin extensión IMAP de PHP | S-MAIL (S-DB aporta los puntos de base de datos) | Confirmada |
| D31 | Logs: fail2ban con valores de Debian; rsyslog solo mientras las estadísticas lean `mail.log` | S-F2B (con datos de S-MAIL) | Confirmada |
| D32 | AppArmor como lo entrega Debian, sin perfiles en enforce de Tlania | S-APPARMOR | Confirmada |
| D33 | DAHDI opcional y experimental (`tlania-dahdi-dkms`) | S-DAHDI | Confirmada; la validación con hardware de T19.4 queda bloqueada por el host |
| D34 | ISO por remasterización de la netinst con xorriso + pool firmado + preseed | S-ISO | Confirmada |
| D35 | Repositorio APT con aptly; reutilizar la clave RSA-4096 si pasa apt 3.0/sqv | S-KEY | Confirmada |

Además, ENV-docker confirma D26 (solo drop-ins, sin editar conffiles de otros paquetes) y S-AST
confirma D8 en trixie (el bloque configure/menuselect se traslada salvo `--libdir=/usr/lib64`).

## Pendientes que se derivan de los spikes

Los pendientes concretos están en la sección Pendientes de cada spike. Agrupados por fase:

- **T14.1 (plataforma):** sentencia de contraseña de root de MariaDB y ruta de `pidof` (S-DB),
  driver ODBC (S-DB), bashismo `==` de `/usr/bin/tlania-helper` (S-WEB).
- **T14 (correo y logs):** las diferencias 2–6 de S-MAIL y las fuentes de log en el journal (S-F2B, D31).
- **Fase 15 (paquetes):** `index.html` de serie de Debian y `upload_tmp_dir` (S-WEB), segundo
  tarball orig de pjproject y reproducibilidad de Asterisk (S-AST), traspaso de red en el primer
  arranque (S-NET). Las reglas y plantillas para empaquetar cada componente están en
  `packaging-guide.md`.
- **Fase 16 (repositorio):** firma SHA-512 y renovación de la subclave antes del 2028-11-20 (S-KEY).
- **T19.4 (hardware):** camino de la TDM410 en el host del laboratorio (S-DAHDI).
