# Correo

Tlania incluye un servidor de correo para los buzones de los usuarios: Postfix (SMTP), Cyrus IMAP
y el webmail Roundcube, todos paquetes de Debian 13 configurados por el módulo
`tlania-email-admin`. Se administra en el menú **Email**. Úselo, por ejemplo, para recibir los
mensajes de voz y los faxes por correo.

## Ruta rápida

1. **Email → Dominios** (*Domains*): cree el dominio de correo.
2. **Email → Cuentas** (*Accounts*): cree los buzones (usuario `buzón@dominio`).
3. Los usuarios leen el correo en **Email → Webmail** o en `https://<servidor>/mail/`.

## Servicios y puertos

| Servicio | Puerto | Notas |
|---|---|---|
| SMTP (recepción) | 25 | Postfix |
| Envío autenticado (*submission*) | 587 | STARTTLS obligatorio; usuario `buzón@dominio` y contraseña del buzón; vigilado por la jaula `postfix-sasl` |
| IMAP / IMAPS | 143 / 993 | Cyrus (`cyrus-imapd`) |
| POP3 / POP3S | 110 / 995 | Cyrus (`cyrus-pop3d`) |
| Webmail | 443, ruta `/mail/` | Roundcube de Debian |

El [firewall](09-firewall-fail2ban-portknock.md#puertos-definidos-por-defecto) abre por defecto
todos menos el 587: si los usuarios envían correo desde fuera del servidor (programa de correo o
teléfono), agregue una regla para TCP 587.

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
proveedor) en **Email → SMTP Remoto** (*Remote SMTP*).

> El envío hacia Internet **no se ha probado** (falta un relay de salida en el laboratorio). Ver
> [Límites conocidos](15-limites-conocidos.md).
