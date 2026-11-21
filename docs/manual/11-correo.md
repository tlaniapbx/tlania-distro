# Correo

Tlania incluye un servidor de correo para los buzones de los usuarios: Postfix (SMTP), Cyrus IMAP
y el webmail Roundcube. Se administra en el menú **Email**. Úselo, por ejemplo, para recibir los
mensajes de voz y los faxes por correo.

## Ruta rápida

1. **Email → Domains**: cree el dominio de correo.
2. **Email → Accounts**: cree los buzones (usuario `buzón@dominio`).
3. Los usuarios leen el correo en **Email → Webmail** o en `https://<servidor>/mail/`.

## Servicios y puertos

| Servicio | Puerto | Notas |
|---|---|---|
| SMTP (recepción) | 25 | Sin autenticación |
| Envío autenticado (*submission*) | 587 | STARTTLS obligatorio; usuario `buzón@dominio` y contraseña del buzón |
| IMAP / IMAPS | 143 / 993 | Cyrus |
| POP3 / POP3S | 110 / 995 | Cyrus |
| Webmail | 443, ruta `/mail/` | Roundcube de EPEL 10 |

## Webmail (Roundcube)

`tlania-email_admin` recomienda `roundcubemail` y dnf lo instala con él. Si no está:

```sh
dnf -y install roundcubemail
```

La configuración se genera sola al instalar o actualizar Roundcube: base `roundcubedb` con
contraseña aleatoria, IMAP y SMTP locales, y fail2ban (`roundcube-auth`: 5 intentos fallidos
banean la dirección 12 horas). Un `config.inc.php` modificado a mano no se toca.

## Correo hacia Internet

Para enviar correo a otros dominios, configure un relay de salida (el servidor SMTP de su
proveedor) en **Email → Remote SMTP**; su contraseña se guarda solo en `/etc/postfix/sasl/passwd`.

> El envío hacia Internet **no se probó en el laboratorio** (falta un relay de salida): el correo
> se validó dentro de la red (puerto 587, webmail, fax a correo). Ver
> [Límites conocidos](15-limites-conocidos.md).

## Fuentes

| Dato o comando | Fuente |
|---|---|
| Roundcube, `/mail/`, `roundcubedb`, configuración, fail2ban `roundcube-auth`, `dnf -y install roundcubemail` | `tlaniaPBX/docs/modernization/install-el10/12-pruebas-modulos.md:205-229` |
| Puerto 587 con STARTTLS; 25 sin AUTH | `install-el10/12-pruebas-modulos.md:310` |
| Puertos de correo del firewall | `install-el10/10-firewall.md:107-111` |
| Contraseñas de buzones en `sasldb2`, relay en `/etc/postfix/sasl/passwd` | `install-el10/12-pruebas-modulos.md:264` |
| Correo hacia Internet sin probar | `tlaniaPBX/docs/modernization/MODERNIZATION_STATUS.md:67` |
| Menús Domains, Accounts, Remote SMTP, Webmail | `tlania-email_admin/menu.xml:1-46` |
| Nombre `tlania-email_admin` | `odd/tasks/tlania-distro.md` (mapa de repositorios y paquetes, D5) |

## Marcadores pendientes

Ninguno.
