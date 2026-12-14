# docs/debian: Tlania sobre Debian 13

Esta carpeta reúne la documentación técnica de la línea Debian 13 (trixie) + Asterisk 24 LTS.

## Archivos

| Archivo | Qué es |
|---|---|
| `packaging-guide.md` | Guía de empaquetado de los paquetes Debian: reglas y su forma de cumplirlas, tabla de nombres de Debian 13, plantillas copiables de `debian/` (control, rules, install, scripts del mantenedor, sysusers, tmpfiles, ucf, lintian-overrides, copyright) y el mecanismo de activadores de los módulos. |
| `el-assumptions-inventory.md` | Inventario de solo lectura de los supuestos de EL/RPM del código heredado (gestor de paquetes, nombres de unidades, rutas, usuarios, SELinux, scriptlets, firewall y logs, DAHDI, detección del sistema operativo, instalador, CI, Docker), con rutas `archivo:línea` y los principales riesgos del paso a Debian 13. |

## Decisiones de diseño vigentes

| Decisión | Detalle |
|---|---|
| Paquete `tlania-asterisk` | Asterisk 24.x con pjproject incluido, lista de módulos acordada, sin indicadores nativos de CPU y módulos en `/usr/lib/asterisk/modules`. |
| Pila web | Apache como `www-data` y un pool de php-fpm `tlania` como `asterisk`. |
| Configuración | Solo con archivos drop-in; no se editan los conffiles de otros paquetes. |
| Red | NetworkManager, con traspaso de la entrada de ifupdown en el primer arranque (el traspaso reinicia NetworkManager). |
| Correo | Cyrus IMAP, Postfix y sasl2-bin; sin extensión IMAP de PHP. |
| Logs | fail2ban con los valores de Debian; rsyslog solo mientras las estadísticas lean `mail.log`. |
| AppArmor | Como lo entrega Debian, sin perfiles en enforce de Tlania. |
| DAHDI | Opcional y experimental (`tlania-dahdi-dkms`). |
| ISO | Remasterización de la netinst con xorriso, repositorio firmado en el disco y preseed. |
| Repositorio APT | aptly, con firma RSA-4096 (SHA-512). |
