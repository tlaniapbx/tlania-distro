# Correo: Cyrus IMAP 3.10 + sasl2-bin + postfix-lmdb en trixie

## Estado
**Hecho (2026-11-21, CT 211, LXC de Debian 13).** Dos intentos anteriores fallaron (evidencia:
`<home>/d13/spike-logs/s-mail-1.log`, `s-mail-2-failure.log`); esta ejecución parte del
snapshot `clean`, corrige la causa raíz y completa el ciclo entero (crear → entregar → leer). Después,
el CT se revirtió a `clean` y quedó en marcha; todos los cambios hechos dentro se listan en Método.
Las contraseñas de prueba eran desechables y aquí están ocultas.

## Pregunta
¿Funciona la pila de correo de Tlania en trixie (Cyrus IMAP 3.10 con las cuentas en la base de datos
SASL, entrega desde el postfix local por LMTP y un webmail que lee `localhost:143`) con las rutas del
inventario §3 (`/etc/sasldb2`, `/var/spool/cyrus`, `/var/lib/cyrus`)? ¿Qué se rompe, qué configuración
necesita la migración, y se mantiene la decisión de conservar Cyrus (sin cambio a Dovecot)?

## Método
Comportamiento del producto leído del código (rama `debian13`, tlania-email_admin):
- `setup/usr/lib/tlania-email/imapd.settings`: ediciones por clave en `/etc/imapd.conf`:
  `admins: cyrus`, `virtdomains: yes`, `servername`/`defaultdomain: example.com`,
  `unixhierarchysep: yes`, `altnamespace: yes`, `sasl_pwcheck_method: auxprop`,
  `sasl_auxprop_plugin: sasldb`, `sasl_sasldb_path: /etc/sasl2/sasldb2`, `allowplaintext: yes`.
- `setup/usr/lib/tlania-email/postfix-main.settings`: `virtual_transport = lmtp:unix:/run/cyrus/socket/lmtp`,
  dominios/mapas virtuales mantenidos por el helper `email_account`; `tlania-email-config` aplica ambos
  archivos de ajustes en el sitio, comenta los servicios `http(s)` de cyrus en `/etc/cyrus.conf` y
  añade un servicio `submission` a `master.cf`.
- `setup/usr/share/tlania/privileged/email_account:181,215`: cuentas mediante
  `saslpasswd2 -p -c <user>`; sasldb esperado en `/etc/sasl2/sasldb2` (ruta por defecto en EL),
  legible por el grupo `mail`.
- `setup/usr/lib/tlania-email/tlania-webmail-config`: Roundcube: `imap_host localhost:143`,
  `smtp_host localhost:25`, base de datos `roundcubedb`, archivos en `/etc/roundcubemail` (rutas de
  EPEL, grupo `apache`), jail de fail2ban `roundcube-auth` sobre el log de inicio de sesión del webmail.

Ejecutado en el CT 211 como root (ssh mediante `lab_guest_ssh "$CT211_IP"`, helpers de
`docs/proxmox-lab.md`; todos los cambios listados):
1. `apt-get update` (las listas de paquetes del snapshot estaban obsoletas: todas las descargas daban 404).
2. `apt-get install -y cyrus-imapd cyrus-admin sasl2-bin` → arrancar la unidad de serie (RED).
3. `apt-get install -y cyrus-pop3d cyrus-nntpd cyrus-caldav postfix-lmdb` → reiniciar (GREEN).
4. Ediciones por clave en `/etc/imapd.conf` (mismo algoritmo que `imapd.settings`; copia de seguridad
   `/etc/imapd.conf.spike-orig`): fijar `admins: cyrus`, `virtdomains: yes`,
   `servername: example.com`, `defaultdomain: example.com`, `unixhierarchysep: yes`,
   `altnamespace: yes`, `sasl_auxprop_plugin: sasldb` (`sasl_pwcheck_method: auxprop` es el valor por
   defecto en trixie). NO se fijaron: `sasl_sasldb_path` (el valor por defecto en trixie es
   `/etc/sasldb2`, ver Resultado), ni las claves `autocreate_*`/`anysievefolder` (la máquina requiere
   crear el buzón de forma explícita).
5. `echo <pw> | saslpasswd2 -c -p -u example.com cyrus` (admin) y lo mismo para `spike`
   (usuario de prueba); `systemctl restart cyrus-imapd`; buzón mediante
   `cyradm -u cyrus -w <throwaway> --auth PLAIN localhost` → `cm user/spike`.
6. Postfix (misma semántica que `postfix-main.settings`): `postconf -e
   virtual_mailbox_domains=example.com virtual_mailbox_maps=lmdb:/etc/postfix/vmailbox
   virtual_transport=lmtp:unix:/run/cyrus/socket/lmtp`; `spike@example.com OK` en el mapa vmailbox,
   `postmap lmdb:`; `adduser postfix mail`; un campo de la línea `lmtp` de `/etc/postfix/master.cf`
   cambiado de `y`→`n` (copia de seguridad `master.cf.spike-orig`); entrega con
   `sendmail -f root@example.com spike@example.com`.
7. Lectura con `imaplib` de python3 en `127.0.0.1:143`, exactamente como lo hace el webmail.
8. Comprobación de las fuentes de journal/log; `apt-cache policy roundcube` + listado del paquete para el webmail.

## Salida observada
Causa raíz de los fallos anteriores (`s-mail-2-failure.log`, reproducida):
- Debian reparte los demonios de Cyrus en varios paquetes. `cyrus-imapd` 3.10.2-1+deb13u2 `Depends:
  cyrus-common (= …)` y solo `Recommends: rsync`. `cyrus-common` trae `/etc/cyrus.conf`, que arranca
  `imap`, `pop3`, `nntp`, `http`, `lmtpunix`, `sieve`, `notify`, pero con `cyrus-imapd` solo vienen
  `imapd`, `lmtpd`, `timsieved` …: `pop3d` está en **cyrus-pop3d**, `nntpd` en **cyrus-nntpd** y
  `httpd` en **cyrus-caldav**.
- Con solo el conjunto base instalado, `/usr/sbin/cyrmaster -C /etc/imapd.conf` (el
  `cyrus-imapd.service` de serie) muere en un bucle de reinicios:
  ```
  cyrus/master[…]: cannot find executable for service 'pop3'
  systemd[1]: cyrus-imapd.service: Main process exited, code=exited, status=78/CONFIG
  ```
- Después de `apt-get install -y cyrus-pop3d cyrus-nntpd cyrus-caldav`: `active`, y
  `ss -ltnp` muestra 143 (imap), 110 (pop3), 119 (nntp), 8008 (http/dav) más los sockets unix
  `/run/cyrus/socket/lmtp` y `…/notify` (directorio `drwxr-x--- cyrus:mail`).

Versiones: cyrus-{common,imapd,admin,pop3d,nntpd,caldav} 3.10.2-1+deb13u2, sasl2-bin +
libsasl2-modules 2.1.28+dfsg1-9, postfix + postfix-lmdb 3.10.13-0+deb13u1.

SASL (rutas del inventario §3): `sasldblistusers2` → `cyrus@example.com: userPassword`,
`spike@example.com: userPassword`; `/etc/sasldb2` es `-rw-rw---- root:sasl` y en trixie **no** existe
el directorio `/etc/sasl2` (`saslpasswd2` escribe `/etc/sasldb2` por defecto, a diferencia de EL, donde
el valor por defecto es `/etc/sasl2/sasldb2`). El usuario `cyrus` está en los grupos `mail,sasl`, así
que lee la base de datos sin el chown `root:mail 0640` del producto.

Buzón: `cyradm … cm user/spike` y luego `lam user/spike` → `spike lrswipkxtecdan`.

Entrega: RED con el servicio `lmtp` de serie de Debian (en chroot):
```
lmtp      unix  -       -       y       -       -       lmtp            # stock master.cf
postfix/lmtp[…]: to=<spike@example.com>, relay=none, dsn=4.4.1, status=deferred
  (connect to tl13-ct211.localdomain[/run/cyrus/socket/lmtp]: No such file or directory)
```
(el chroot hace que postfix busque bajo `/var/spool/postfix`, donde el socket no existe; que el
directorio del socket sea `750 cyrus:mail` es el motivo por el que postfix se añadió al grupo `mail`).
GREEN después de editar ese único campo `y`→`n` y ejecutar `postqueue -f`:
```
postfix/lmtp[…]: to=<spike@example.com>, relay=tl13-ct211.localdomain[/run/cyrus/socket/lmtp],
  delay=14, dsn=2.1.5, status=sent (250 2.1.5 Success SESSIONID=<cyrus-…>)
```

Rutas de spool y metadatos (inventario §3): el mensaje es
`/var/spool/cyrus/mail/uuid/o/r/oraux4ol3tu7dxiype9efjuw/1.` (RFC822 completo, `Received: … by
example.com (Cyrus 3.10.2-Debian-3.10.2-1+deb13u2) with LMTPA`) junto a `cyrus.header`,
`cyrus.index`, `cyrus.cache`; metadatos en `/var/lib/cyrus/` (`mailboxes.db`, `deliver.db`,
`annotations.db`, `db/`, `db.backup1/2`). **Hecho: Cyrus 3.10 guarda los directorios de buzón en
`/var/spool/cyrus/mail/uuid/<h>/<hh>/<uniqueid>/`**: rutas por identificador único, no directorios
`user/<name>`, incluso con el valor por defecto de trixie `hashimapspool: true` (en
`/etc/imapd.conf` no aparece ninguna clave `mailbox_uniqueid_paths`).

Lectura (camino del webmail, PLAIN en localhost:143; `allowplaintext: yes` es el valor por defecto en trixie):
```python
m = imaplib.IMAP4("127.0.0.1", 143)
m.login("spike@example.com", "<throwaway>")   # OK ... User logged in
m.select("INBOX")                             # OK [b'1']
m.search(None, "ALL")                         # OK [b'1']
m.fetch(b"1", "(RFC822.TEXT)")                # OK ['S-MAIL body: hello from postfix lmtp']
```

Hecho sobre los logs: no hay rsyslog en trixie (`dpkg-query: no packages found matching rsyslog`);
`/var/log/mail.log`, `/var/log/maillog` y `/var/log/auth.log` no existen. Postfix
(`journalctl -u postfix`, etiquetas `postfix/lmtp`, `postfix/smtpd`, …) y Cyrus
(`journalctl -u cyrus-imapd`, etiquetas `cyrus/imap`, … mediante `syslog_prefix: cyrus`) registran
solo en el journal. `tlania-email_admin/setup/usr/share/tlania/email/postfix_stats.php` (cron horario
del módulo email_stats) analiza `/var/log/maillog` y sus rotaciones; en trixie ese archivo nunca
existe, así que contaría 0 conexiones (entrada para la prueba de fail2ban y la política de logs: la fuente debe pasar a ser el journal).

Paquete de webmail en trixie: `roundcube` / `roundcube-core` / `roundcube-mysql`
**1.6.21+dfsg-0+deb13u1**. Rutas de Debian según el listado del paquete: configuración
`/etc/roundcube/` (13 archivos, `config.inc.php`), código `/usr/share/roundcube/`, directorio de log
propio `/var/log/roundcube/`, alias de Apache `/roundcube` mediante su propia conf. Roundcube 1.6 usa
las claves de configuración `imap_host`/`smtp_host` que escribe `tlania-webmail-config`, pero los
destinos de EPEL del script son otros: `/usr/share/roundcubemail`, `/etc/roundcubemail`,
`/var/log/roundcubemail`, grupo `apache`, `usermod -a -G apache asterisk`.

## Resultado
- El `cyrus-imapd.service` de serie falla (exit 78/CONFIG) salvo que todos los demonios nombrados en
  `/etc/cyrus.conf` tengan su binario: en trixie eso significa `cyrus-pop3d` (+ `cyrus-nntpd`,
  `cyrus-caldav`, o desactivar esos servicios; `tlania-email-config` ya comenta los servicios
  `http(s)` de cyrus; la línea nntp necesita la misma decisión).
- Con el conjunto de paquetes instalado, toda la pila funciona **sin cambiar el código fuente**:
  buzón creado con `cyradm`, entregado por postfix mediante `lmtp:unix:/run/cyrus/socket/lmtp`
  (la ruta del socket que el producto ya configura; aquí el valor por defecto de Debian coincide con
  el de EL10) y leído por IMAP como user@domain con PLAIN.
- Diferencias de migración que hay que llevar al port a Debian y al empaquetado (todas de configuración):
  1. paquetes: `cyrus-imapd` + `cyrus-pop3d` (+ nntpd/caldav o editar los servicios) + `cyrus-admin`
     + `sasl2-bin` + `postfix-lmdb` + `roundcube` (+ `roundcube-mysql`);
  2. `master.cf` de postfix: el servicio `lmtp` de Debian está en chroot (`y`); debe ejecutarse sin
     chroot para el socket LMTP, y postfix debe estar en el grupo `mail` para atravesar
     `/run/cyrus/socket` (el servicio `submission` que añade `tlania-email-config` ya es `n`);
  3. ruta de sasldb: el valor por defecto de Debian es `/etc/sasldb2` (sin `/etc/sasl2`); elegir un
     lado: fijar `sasl_sasldb_path: /etc/sasldb2` en `imapd.settings` + actualizar la ruta del helper
     `email_account`/`emailHelper`, o mantener `/etc/sasl2/sasldb2` y pasar `-f` a `saslpasswd2`;
  4. la organización del spool se basa en identificadores únicos (`…/mail/uuid/…`): hay que adaptar
     `backupengine` (recorre los directorios de usuario de `/var/spool/imap`) y todo lo que suponga
     rutas `user/<name>`;
  5. webmail: `tlania-webmail-config` necesita las rutas de Debian (ya existen las sustituciones
     `RC_DIR=/usr/share/roundcube`, `RC_ETC=/etc/roundcube`, `RC_LOG=/var/log/roundcube`), el grupo
     `www-data` en lugar de `apache` y un alias `/mail/` en `apache2/conf-available` (la conf propia
     de Debian define el alias `/roundcube`);
  6. las fuentes de las estadísticas de correo y de fail2ban pasan a ser el journal (ver la prueba de fail2ban, `S-F2B.md`, y su política de logs).
- POP3: el demonio escucha en el 110 después de instalar `cyrus-pop3d`; solo se probó de extremo a
  extremo el camino IMAP (que es el que usa el webmail).
- Nota de laboratorio: las listas de apt del snapshot del CT quedan obsoletas frente al mirror (todas
  las descargas dan 404 hasta `apt-get update`); las pruebas que parten de `clean` deben actualizar primero.

## Decisión
**Decisión confirmada.** El correo sigue siendo Cyrus IMAP (3.10 en trixie) + Postfix + sasl2-bin para la
alfa; no hace falta migrar a Dovecot. Se confirma que la extensión IMAP de PHP no es necesaria
(webmail = Roundcube 1.6.21 de Debian, IMAP por localhost:143). Las seis diferencias de migración
anteriores son trabajo de configuración del port a Debian, no motivos para cambiar la pila.

## Pendientes
- Rutas de correo: implementar las diferencias 2–6 (chroot de master.cf + grupo mail, elección
  de la ruta de sasldb, rutas uuid del spool en `backupengine`, rutas/grupo/alias de roundcube,
  fuentes de log en el journal).
- Decidir si Tlania entrega o depende de `cyrus-nntpd` y `cyrus-caldav`, o si comenta esos servicios
  en `/etc/cyrus.conf` (los http ya lo están, por el conflicto de puerto con Apache).
- Logs: definir el sustituto de las estadísticas de correo (consulta al journal de las líneas
  connect de `postfix/smtpd`) y los backends de las jails de fail2ban sobre el journal.
- `postfix_stats.php` lee `/var/log/maillog`: redirigirlo o eliminarlo según la política de logs sobre rsyslog.
- Repetir este ciclo completo dentro de la instalación empaquetada (instalación de integración de
  los paquetes); esta prueba se ejecutó con configuración aplicada a mano en un CT desechable.
