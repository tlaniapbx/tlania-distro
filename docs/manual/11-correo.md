# Correo

Tlania incluye un servidor de correo para los buzones de los usuarios: Postfix (SMTP), Cyrus IMAP
y el webmail Roundcube, todos paquetes de Debian 13 configurados por el módulo
`tlania-email-admin`. Se administra en el menú **Email**. Úselo, por ejemplo, para recibir los
mensajes de voz y los faxes por correo.

## Ruta rápida

1. **Email → Domains**: cree el dominio de correo.
2. **Email → Accounts**: cree los buzones (usuario `buzón@dominio`).
3. Los usuarios leen el correo en **Email → Webmail** o en `https://<servidor>/mail/`.

## Servicios y puertos

| Servicio | Puerto | Notas |
|---|---|---|
| SMTP (recepción) | 25 | Postfix |
| Envío autenticado (*submission*) | 587 | STARTTLS obligatorio; usuario `buzón@dominio` y contraseña del buzón; vigilado por la jaula `postfix-sasl` |
| IMAP / IMAPS | 143 / 993 | Cyrus (`cyrus-imapd`) |
| POP3 / POP3S | 110 / 995 | Cyrus (`cyrus-pop3d`) |
| Webmail | 443, ruta `/mail/` | Roundcube de Debian |

Todos están en los puertos por defecto del [firewall](09-firewall-fail2ban-portknock.md).

## Cómo está montado en Debian

| Pieza | Detalle |
|---|---|
| Cyrus | `tlania-email-admin` depende de `cyrus-pop3d`: el `cyrus.conf` de Debian arranca el servicio `pop3` y, sin su programa, `cyrus-imapd` no arranca. Las herramientas de Cyrus están en `/usr/lib/cyrus/bin` |
| Configuración de Cyrus | `/etc/imapd.conf` y `/etc/cyrus.conf` son de `cyrus-common`; el paquete los desvía y edita su propia copia. Al purgar se devuelven los originales |
| Postfix | `main.cf` y `master.cf` se editan con `postconf`; mapas `lmdb` |
| Contraseñas de los buzones | Solo en la base SASL `/etc/sasldb2` |
| Relay de salida | Su contraseña se guarda solo en `/etc/postfix/sasl/passwd` (root) |
| Estadísticas | Se calculan cada hora (minuto 01) con el temporizador `tlania-postfix-stats.timer`, leyendo el journal (Debian no escribe `/var/log/mail.log` sin rsyslog) |

Desinstalar el módulo conserva los buzones, la base SASL y la configuración de Postfix y Cyrus;
purgarlo borra solo `email.db` y lo que generó el paquete. Los buzones y la base SASL nunca se
borran.

## Webmail (Roundcube)

El metapaquete `tlania` recomienda el paquete `roundcube` de Debian, así que `apt` lo instala con
Tlania salvo que se excluyan las recomendaciones.

- `/etc/roundcube/config.inc.php` es de Roundcube (`roundcube-core`) y Tlania no lo modifica.
- Los ajustes de Tlania (base `roundcubedb`, IMAP y SMTP locales) están en
  `/etc/tlania/roundcube/config.inc.php`, que Roundcube lee después del suyo mediante la variable
  `RCUBE_CONFIG_PATH`.
- Para personalizar ese archivo, quite su línea marcadora: a partir de ahí una actualización no lo
  reescribe.
- La ruta `/mail/` la publica `/etc/apache2/conf-available/zz-tlania-webmail.conf`.
- Los inicios de sesión fallidos los vigila la jaula de fail2ban `roundcube-auth` (5 intentos,
  baneo de 12 horas).

## Correo hacia Internet

Para enviar correo a otros dominios, configure un relay de salida (el servidor SMTP de su
proveedor) en **Email → Remote SMTP**.

> El envío hacia Internet **no se ha probado** (falta un relay de salida en el laboratorio). Ver
> [Límites conocidos](15-limites-conocidos.md).

## Fuentes

| Dato o comando | Fuente |
|---|---|
| Pila Cyrus 3.10 + Postfix `lmdb` + SASL en Debian 13; `postconf`; webmail en `/mail` con `zz-tlania-webmail.conf` | `tlania-email_admin/README.md:32-39` |
| Dependencia de `cyrus-pop3d` (78/CONFIG sin él) | `tlania-email_admin/README.md:85-86`; `tlania-email_admin/debian/control:19`; `docs/debian/spikes/S-APPARMOR.md:71-73`; `odd/tasks/tlania-debian13.md` L45 |
| Desvío de `imapd.conf`/`cyrus.conf`; remove y purge | `tlania-email_admin/README.md:78-82` |
| Temporizador `tlania-postfix-stats.timer` | `tlania-email_admin/README.md:83-84`; `tlania-email_admin/debian/tlania-email-admin.tlania-postfix-stats.timer` |
| Estadísticas desde el journal; sin `mail.log` sin rsyslog | `tlania-config_helpers/platform/platform.d/debian13.conf:141-143`; `docs/debian/spikes/S-F2B.md:100-105` |
| Roundcube con `RCUBE_CONFIG_PATH`, `/etc/tlania/roundcube`, línea marcadora | `tlania-email_admin/README.md:87-91`; `odd/tasks/tlania-debian13.md` L45 |
| Paquete `roundcube` de trixie y sus rutas | `docs/debian/spikes/S-MAIL.md:125-128` |
| `roundcube` en Recommends del metapaquete y de `tlania-email-admin` | `odd/tasks/tlania-debian13/phase-16-apt-repo-release.md` T16.1 (metapaquete); `tlania-email_admin/debian/control:30` |
| `roundcube-auth` (5 intentos, 43200 s) | `tlania-email_admin/setup/usr/lib/tlania-email/tlania-webmail-config:172-191` |
| Puerto 587 con STARTTLS; jaula `postfix-sasl` | `tlania-email_admin/README.md:122` |
| Puertos de correo del firewall | `tlania-security/setup/db/install/iptables/1_schema.sql:40-47` |
| Base SASL `/etc/sasldb2` | `tlania-config_helpers/platform/platform.d/debian13.conf:85` |
| Relay en `/etc/postfix/sasl/passwd` | `tlania-email_admin/README.md:119` |
| Herramientas en `/usr/lib/cyrus/bin` | `tlania-config_helpers/platform/platform.d/debian13.conf:120-123` |
| Menús Domains, Accounts, Remote SMTP, Webmail (`/mail/`) | `tlania-email_admin/menu.xml:5,10,25,30` |
| Correo hacia Internet sin probar | `odd/tasks/tlania-debian13/phase-20-publication.md` T20.1 (fila 11: "se conserva 'correo hacia Internet no probado' salvo que se pruebe") |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| Entrega, IMAP y webmail de extremo a extremo en un sistema instalado desde la ISO (`mail_e2e.py`, `webmail_e2e.py`) | T19.2 |
