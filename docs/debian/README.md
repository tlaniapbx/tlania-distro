# docs/debian: investigación y pruebas de viabilidad de Tlania sobre Debian 13

Esta carpeta reúne la evidencia de la línea Debian 13 (trixie) + Asterisk 24 LTS: el informe de
investigación inicial, el inventario de supuestos de EL/RPM en el código y las pruebas de viabilidad
(estudios acotados que se ejecutaron antes de empaquetar) que confirman o ajustan las decisiones de diseño
de la distribución. Cada documento de aquí es la evidencia en la que se apoyan esas decisiones.

## Archivos

| Archivo | Qué es |
|---|---|
| `research-2026-11-21.md` | Informe de investigación del 2026-11-21: ciclo de vida de Debian 13, paquetes de trixie, Asterisk 24, DAHDI, lecciones de FreePBX 17, ISO, repositorio APT y firma, empaquetado, AppArmor, red y logs, migración desde RPM. Cada afirmación lleva la marca [V] verificada, [I] inferencia o [NC] no confirmada. Termina con la tabla de puntos de decisión que después se recogieron como decisiones de diseño. |
| `el-assumptions-inventory.md` | Inventario de solo lectura de los supuestos EL/RPM en los 22 repositorios (gestor de paquetes, nombres de unidades, rutas, usuarios, SELinux, scriptlets, firewall y logs, DAHDI, detección del sistema operativo, instalador, CI, Docker), con rutas `archivo:línea` y los 15 riesgos principales de la migración. Fue la entrada para decidir pasar a Debian 13 con Asterisk 24 LTS. |
| `packaging-guide.md` | Guía de empaquetado de los paquetes Debian: diez reglas con su forma de cumplirlas, tabla de nombres de Debian 13 confirmados con `apt-cache policy`, plantillas copiables de `debian/` (control, rules, install, module.conf, scripts del mantenedor, sysusers, tmpfiles, ucf, lintian-overrides, copyright), el mecanismo de activadores de los módulos con los hechos medidos, el contrato de CI y pruebas (`TLANIA_DEB_DIR`), la política de lintian/piuparts, los errores de los paquetes piloto y el ensayo con tlania-extras. Es el contrato para quien empaqueta cada componente. |
| `spikes/ENV-docker.md` | Entornos Docker de Debian 13: imagen de construcción `tlania/deb-build:13` y base de pruebas `tlania/base:deb13`. |
| `spikes/S-*.md` | Un documento por prueba de viabilidad, con la estructura fija Estado / Pregunta / Método / Salida observada / Resultado / Decisión / Pendientes. |

## Estado de las pruebas de viabilidad

Estados y decisiones tomados de cada documento (2026-11-21). Las decisiones se describen por su contenido; la tabla de la sección siguiente reúne cada una con la prueba que la respalda.

| Prueba | Entorno | Estado | Decisión | Qué confirmó |
|---|---|---|---|---|
| [entornos Docker](spikes/ENV-docker.md) | Máquina de desarrollo (Docker) | Hecho | Confirma la decisión de configurar solo con drop-ins; confirma en parte la pila web | El `.deb` de prueba se construye sin avisos de lintian y se instala en la base; systemd `running`; el pool `www` de serie se neutraliza con un drop-in `zz-`. |
| [pila web](spikes/S-WEB.md) | Contenedor `tl13-base-1` | Hecho | Confirma la pila web (y la regla de solo drop-ins para esta superficie) | Apache como `www-data` + pool de php-fpm `tlania` como `asterisk`: login, módulos, sesiones, subidas, helper por sudo y SSE funcionan; la alternativa `User asterisk` se rechaza (503). |
| [MariaDB](spikes/S-DB.md) | Contenedor `tl13-base-1` | Hecho | Sin decisión propia; no afecta a las demás | Valores por defecto de MariaDB 11.8; tres correcciones de plataforma para el port a Debian (sentencia de root, ruta de `pidof`, ruta/nombre del driver ODBC). |
| [correo](spikes/S-MAIL.md) | CT 211 (LXC Debian 13) | Hecho | Confirma la pila de correo | Cyrus IMAP 3.10 + Postfix (LMTP) + sasl2-bin funcionan sin cambiar el código fuente; seis diferencias de configuración para el port. |
| [red](spikes/S-NET.md) | VM 201 | Hecho | Confirma la red con NetworkManager (con ajuste) | NetworkManager toma la interfaz principal tras comentar la stanza de ifupdown y reiniciar NetworkManager; sobrevive a un reinicio. |
| [fail2ban](spikes/S-F2B.md) | VM 201 | Hecho | Confirma la política de logs y fail2ban | fail2ban 1.1 usa el backend del journal para sshd; sin rsyslog no hay `mail.log`; la acción nftables funciona en una tabla propia. |
| [DAHDI](spikes/S-DAHDI.md) | VM 202 (destruida) | Hecho, bloqueado en parte por el hardware del laboratorio | Confirma DAHDI opcional, con un cambio en los hechos | `dahdi-dkms` 3.1.0 compila en 6.12.117 y `wctdm24xxp` carga; la TDM410 no se puede pasar a una VM (RMRR del BIOS del host): bloqueo nuevo para la validación con hardware real. |
| [clave de firma](spikes/S-KEY.md) | Host de desarrollo + contenedor `debian:13` | Hecho | Confirma reutilizar la clave de firma | La clave RSA-4096 existente (firmas SHA-512) pasa apt 3.0.4/sqv 1.3.0 sin avisos. |
| [AppArmor](spikes/S-APPARMOR.md) | VM 201 | Hecho | Confirma AppArmor como lo entrega Debian | AppArmor habilitado de serie no confina ningún proceso de la pila de Tlania y no registra ningún DENIED. |
| [Asterisk](spikes/S-AST.md) | Contenedor desechable + QEMU local (TCG) | Hecho | Confirma el paquete `tlania-asterisk` y la lista de módulos de Asterisk | Asterisk 24.0.0 compila en trixie sin ajuste nativo de CPU y arranca en x86-64-v1 emulada (`-accel tcg -cpu qemu64`); directorio de módulos `/usr/lib/asterisk/modules`. |
| ISO | QEMU local (BIOS, UEFI, UEFI + Secure Boot) | Hecho ([`spikes/S-ISO.md`](spikes/S-ISO.md)) | Confirma la ISO remasterizada | Remasterización de la netinst con xorriso, pool firmado en el disco y preseed; instalación sin red. |

## Decisiones de diseño y la prueba que las respalda

Varias decisiones de diseño de la distribución nombran la prueba que las confirma o las cambia. Esta es la correspondencia:

| Decisión de diseño | Prueba que la respalda | Estado |
|---|---|---|
| Paquete `tlania-asterisk` (24.x, pjproject incluido, la lista de módulos de Asterisk acordada, sin indicadores nativos de CPU, `/usr/lib/asterisk/modules`) | [Asterisk](spikes/S-AST.md) | Confirmada |
| Pila web: Apache `www-data` + pool de php-fpm `tlania` como `asterisk` | [pila web](spikes/S-WEB.md) ([entornos Docker](spikes/ENV-docker.md) en parte) | Confirmada |
| Red mediante NetworkManager con traspaso de la entrada de ifupdown en el primer arranque | [red](spikes/S-NET.md) | Confirmada; el traspaso debe reiniciar NetworkManager |
| Correo Cyrus IMAP + Postfix + sasl2-bin; sin extensión IMAP de PHP | [correo](spikes/S-MAIL.md) ([MariaDB](spikes/S-DB.md) aporta los puntos de base de datos) | Confirmada |
| Logs: fail2ban con valores de Debian; rsyslog solo mientras las estadísticas lean `mail.log` | [fail2ban](spikes/S-F2B.md) (con datos de [correo](spikes/S-MAIL.md)) | Confirmada |
| AppArmor como lo entrega Debian, sin perfiles en enforce de Tlania | [AppArmor](spikes/S-APPARMOR.md) | Confirmada |
| DAHDI opcional y experimental (`tlania-dahdi-dkms`) | [DAHDI](spikes/S-DAHDI.md) | Confirmada; la validación con hardware queda bloqueada por el host |
| ISO por remasterización de la netinst con xorriso + pool firmado + preseed | [ISO](spikes/S-ISO.md) | Confirmada |
| Repositorio APT con aptly; reutilizar la clave RSA-4096 si pasa apt 3.0/sqv | [clave de firma](spikes/S-KEY.md) | Confirmada |

Además, [entornos Docker](spikes/ENV-docker.md) confirma la regla de configurar solo con drop-ins, sin editar conffiles de otros paquetes, y [Asterisk](spikes/S-AST.md)
confirma en trixie la lista de módulos de Asterisk (el bloque configure/menuselect se traslada salvo `--libdir=/usr/lib64`).

## Pendientes que se derivan de las pruebas

Los pendientes concretos están en la sección Pendientes de cada documento. Agrupados por tema:

- **Port de la plataforma a Debian:** sentencia de contraseña de root de MariaDB y ruta de `pidof` ([MariaDB](spikes/S-DB.md)),
  driver ODBC ([MariaDB](spikes/S-DB.md)), bashismo `==` de `/usr/bin/tlania-helper` ([pila web](spikes/S-WEB.md)).
- **Correo y logs:** las diferencias 2 a 6 de [correo](spikes/S-MAIL.md) y las fuentes de log en el journal ([fail2ban](spikes/S-F2B.md)).
- **Paquetes:** `index.html` de serie de Debian y `upload_tmp_dir` ([pila web](spikes/S-WEB.md)), segundo
  tarball orig de pjproject y reproducibilidad de Asterisk ([Asterisk](spikes/S-AST.md)), traspaso de red en el primer
  arranque ([red](spikes/S-NET.md)). Las reglas y plantillas para empaquetar cada componente están en
  `packaging-guide.md`.
- **Repositorio:** firma SHA-512 y renovación de la subclave antes del 2028-11-20 ([clave de firma](spikes/S-KEY.md)).
- **Hardware:** camino de la TDM410 en el host del laboratorio ([DAHDI](spikes/S-DAHDI.md)).
