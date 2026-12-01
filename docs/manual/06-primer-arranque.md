# Primer arranque y primer acceso

En el primer arranque, antes de la pantalla de login, Tlania pide sus contraseñas en la consola
(`tty1`), termina la instalación de la PBX, crea el certificado del equipo y activa su firewall. No
hay contraseñas predeterminadas: hasta completar este paso nadie puede entrar a la interfaz web.

## Ruta rápida

1. Encienda el equipo recién instalado. En la consola (`tty1`) aparece primero
   `Installing TlaniaPBX, please wait...`: Tlania instala los módulos de la PBX (el `install_amp`
   diferido), sin conexión a Internet.
2. Después aparecen los diálogos **Tlania password configuration** (en inglés, *Screen 1 of 4* a
   *4 of 4*): escriba dos veces la **contraseña de `root` de MariaDB** y dos veces la del
   **usuario web `admin`**.
3. Elija el idioma de la PBX si se le pregunta (viene propuesto el español; `Enter` lo acepta). El
   canal SIP es siempre PJSIP, así que no hay que elegir controlador. Espere a que termine: Tlania
   aplica las contraseñas, crea el certificado, carga el firewall y reinicia Asterisk.
   El primer arranque no sigue hasta que responda: mientras tanto `systemctl is-system-running` dice `starting`
   (la interfaz web ya funciona, pero los módulos no se terminan de cargar). Con `Enter` sigue en unos 30 segundos.
4. La consola muestra `Tlania 0.1.0 alpha` y la dirección de la interfaz web
   (`Interfaz web: https://<servidor>/`).
5. En un navegador, abra esa dirección y entre con el usuario `admin` y la contraseña que acaba de
   escribir. Acepte el certificado: es autofirmado y se genera en cada equipo (abajo).

## Las contraseñas

| Contraseña | Para qué sirve |
|---|---|
| `root` del sistema | Entrar al sistema operativo (consola, SSH). Se fija en el instalador |
| `root` de MariaDB | Administración de la base de datos; Tlania la guarda en `/etc/tlania.conf` (modo 0600) |
| `admin` (web) | Interfaz web de Tlania; también la usan el administrador de la PBX y la AMI de Asterisk |

- Solo se aceptan letras, números, espacios y `.@=_!-`. Se rechazan las contraseñas vacías y las
  de diccionario.
- En Debian, `root` de MariaDB conserva además el acceso por el socket local: Tlania fija la
  contraseña con `ALTER USER … IDENTIFIED VIA unix_socket OR mysql_native_password`.
- La contraseña web se guarda con un hash PBKDF2-SHA256 con sal.

## Sin consola: archivo de respuestas

Para instalaciones automatizadas, cree antes del primer arranque el archivo
`/etc/tlania-firstboot.answers` (dueño `root`, modo `0600`) con dos líneas:

```text
TLANIA_MARIADB_PASSWORD=<contraseña-mariadb>
TLANIA_ADMIN_PASSWORD=<contraseña-admin>
```

- El archivo **se conserva hasta que el primer arranque termina** y se borra entonces. Si falla un
  paso o se corta la luz en medio de la instalación de la PBX, el siguiente arranque continúa solo,
  con las mismas respuestas.
- Las contraseñas nunca van en la línea de comandos ni en el journal.
- Un archivo con otro dueño o modo, o incompleto, se borra sin usarse y se muestran los diálogos.

También se pueden fijar sin terminal, desde el entorno del proceso (las dos variables de arriba):

```sh
tlania-admin-passwords --cli init
```

## Qué hace el primer arranque

El servicio `tlania-firstboot` solo corre mientras quede trabajo pendiente. Cada paso tiene su
marcador y lo conserva hasta terminar bien, así un arranque posterior reintenta solo el paso que
falló (nunca vuelve a pedir contraseñas ya fijadas).

| Marcador | Paso pendiente |
|---|---|
| `/var/lib/tlania-firstboot/pending` | Contraseñas sin definir |
| `/var/lib/tlania-firstboot/firewall-pending` | Activar el firewall de Tlania |
| `/installamp` | Instalar los módulos de la PBX (`install_amp`) |

- **Instalación de la PBX:** si `install_amp` falla, no se fijan las contraseñas y se reintenta en
  el siguiente arranque. Tras 3 fallos (contador
  `/var/lib/tlania-firstboot/installamp-attempts`) ya no se reintenta solo.
- **Asterisk** se reinicia después de instalar la PBX, para cargar la configuración generada.
- **Firewall:** se carga la tabla nftables `inet tlania`. Mientras carga, una tabla temporal
  (`inet tlania_firstboot_guard`) solo deja pasar el tráfico ya establecido y el local; esa tabla
  se quita siempre, también si la carga falla. Detalles en
  [Firewall](09-firewall-fail2ban-portknock.md).

## El certificado

El primer arranque crea una sola vez el par TLS del equipo:

| Archivo | Contenido |
|---|---|
| `/etc/ssl/tlania/tlania.crt` | Certificado autofirmado, con `subjectAltName` `DNS:<nombre del equipo>` y uso de servidor y cliente |
| `/etc/ssl/tlania/tlania.key` | Clave privada, modo `0640`, dueño `root:ssl-cert` |

El certificado no viene en la ISO: dos instalaciones nunca lo comparten. Al crearlo se habilita el
sitio HTTPS de Tlania (`tlania-ssl`) y se recarga Apache (`apache2`). Si el par ya existe, no se
toca.

## Idioma

El español es el idioma por defecto de Tlania. Las locuciones en español (buzón de voz, IVR,
números, conferencias…) son la voz de **Tania**, la mascota VTuber de Tlania: un set propio en
español de México con 598 locuciones del núcleo de Asterisk y 1344 del paquete *extra*, en los
formatos GSM, G.711 (u-law y a-law) y G.722 (paquetes `tlania-asterisk-sounds-core-es` y
`tlania-asterisk-sounds-extra-es`). Las locuciones en inglés siguen instaladas
(`tlania-asterisk-sounds-core-en`).

- En el primer arranque, el diálogo de idioma de la PBX propone español; se puede elegir inglés,
  portugués (Brasil), francés o persa.
- Asterisk usa `defaultlanguage = es` (`/etc/asterisk/asterisk.conf`): una extensión o troncal sin
  idioma propio habla en español. El idioma de una extensión concreta se fija en su página de la
  PBX (campo *Language Code*, por ejemplo `en`).
- Para cambiar después el idioma de toda la PBX: `tlania-change-language en` (o `es`) como root.
- El idioma de la interfaz web sigue al de la PBX elegido en el primer arranque; se cambia en
  **Sistema → Preferencias → Idioma** (*System → Preferences → Language*).

Comprobación:

```sh
asterisk -rx 'core show settings' | grep 'Default language'   # es
asterisk -rx 'core show sound vm-intro'                       # Language es: gsm,ulaw,alaw,g722
```

La voz de Tania se generó con síntesis de voz de ElevenLabs a partir de una voz propia del
proyecto; los textos adaptan al español de México los de las locuciones de Asterisk
(CC-BY-SA-3.0) y el set se distribuye con esa misma licencia (atribución completa en
`/usr/share/doc/tlania-asterisk-sounds-core-es/copyright`).

## Comprobaciones

```sh
systemctl is-system-running                # running
systemctl --failed                         # (vacío)
systemctl is-active asterisk apache2 php8.4-fpm mariadb cyrus-imapd postfix \
    fail2ban prosody tlania-firewall       # todos active
nft list table inet tlania                 # la tabla del firewall de Tlania
cat /sys/module/apparmor/parameters/enabled   # Y (AppArmor de Debian, ver la página 10)
ls /var/lib/tlania-firstboot/              # sin pending ni firewall-pending
```

## Si algo falla

| Síntoma | Causa y solución |
|---|---|
| Los diálogos no aparecen y el login web no funciona | Revise `journalctl -u tlania-firstboot`. El siguiente arranque reintenta solo el paso que falló |
| La instalación de módulos de la PBX falló tres veces | Ya no se reintenta al arrancar; el motivo está en el journal y en `/var/log/install_tlaniaPBX.log`. Corrija la causa y borre el contador `/var/lib/tlania-firstboot/installamp-attempts` |
| Tras un corte durante la instalación de la PBX, el siguiente intento falla una vez | Problema conocido de esta alfa: el reintento siguiente termina bien. Ver [Límites conocidos](15-limites-conocidos.md) |
| No se reinicia Asterisk o no recarga Apache | El aviso queda en el journal y en `/var/log/install_tlaniaPBX.log` con el nombre de la unidad |
