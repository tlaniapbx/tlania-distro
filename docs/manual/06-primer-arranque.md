# Primer arranque y primer acceso

En el primer arranque, antes de la pantalla de login, Tlania pide dos contraseñas en la consola
(`tty1`) y activa su firewall. No hay contraseñas predeterminadas: hasta completar este paso nadie
puede entrar a la interfaz web (en las pruebas se rechazaron `admin` con contraseña vacía y las
contraseñas predeterminadas habituales de las distribuciones de origen).

## Ruta rápida

1. Unos dos o tres minutos después de reiniciar aparecen los diálogos en la consola. Escriba la
   **contraseña de `root` de MariaDB** (dos veces) y la del **usuario web `admin`** (dos veces).
2. Elija el idioma de la PBX y el controlador SIP (`chan_pjsip`, predeterminado y el único de
   Asterisk 24).
3. Espere a que termine (unos 8 minutos en una VM de 2 vCPU): Tlania instala los módulos de la PBX,
   aplica las contraseñas, reemplaza firewalld por su propio firewall e inicia los servicios. La
   consola muestra `Tlania 0.1.0 alpha` y la dirección de la interfaz web
   (`Interfaz web: https://<servidor>/`).
4. En un navegador, abra esa dirección y entre con el usuario `admin` y la contraseña que acaba de
   escribir.
5. Acepte el certificado: es autofirmado y se genera en cada equipo al instalar (no viene en la
   ISO; dos instalaciones nunca comparten certificado). Para un certificado válido, ver
   [WebRTC](13-webrtc.md#certificado).

## Las contraseñas

| Contraseña | Para qué sirve |
|---|---|
| `root` del sistema | Entrar al sistema operativo (consola, SSH). Se fija en el instalador |
| `root` de MariaDB | Administración de la base de datos; Tlania la guarda en `/etc/tlania.conf` (modo 0600) |
| `admin` (web) | Interfaz web de Tlania; también la usan el administrador de la PBX y la AMI de Asterisk |

Solo se aceptan letras, números, espacios y `.@=_!-`. La contraseña web se guarda con un hash
PBKDF2-SHA256 con sal (sin MD5).

## Sin consola: archivo de respuestas

Para instalaciones automatizadas, cree antes del primer arranque el archivo
`/etc/tlania-firstboot.answers` (dueño `root`, modo `0600`):

```sh
umask 077
cat > /etc/tlania-firstboot.answers <<'EOF'
TLANIA_MARIADB_PASSWORD=<contraseña-mariadb>
TLANIA_ADMIN_PASSWORD=<contraseña-admin>
EOF
```

El primer arranque lo lee una sola vez y lo borra antes de aplicar las contraseñas; nunca aparecen
en la línea de comandos ni en el journal. Un archivo con otro dueño o modo se borra sin usarse y se
muestran los diálogos.

También se pueden fijar sin terminal, desde el entorno del proceso:

```sh
set -a; . ./credenciales.txt; set +a      # archivo 0600 con las dos líneas TLANIA_*_PASSWORD=
tlania-admin-passwords --cli init
```

## El firewall en el primer arranque

AlmaLinux trae firewalld, que solo deja pasar SSH, Cockpit y DHCPv6: con él no se llega a la web
ni a SIP. El primer arranque activa el firewall de Tlania (tabla nftables `inet tlania`) y
desactiva firewalld, sin dejar el equipo sin filtrar en ningún momento. Si las reglas no cargan,
firewalld vuelve a arrancar. SSH sigue permitido. Detalles en
[Firewall](09-firewall-fail2ban-portknock.md).

## Idioma

El idioma de la interfaz web se cambia en **System → Preferences → Language**. Las pruebas
funcionales se ejecutaron con la interfaz en inglés y en español.

## Comprobaciones

```sh
systemctl is-system-running                # running
systemctl --failed                         # (vacío)
systemctl is-active asterisk mariadb httpd php-fpm prosody fail2ban cyrus-imapd \
    postfix tlania-portknock tlania-firewall   # todos active
nft list tables                            # table inet tlania
getenforce                                 # Enforcing
```

## Si algo falla

| Síntoma | Causa y solución |
|---|---|
| Los diálogos no aparecen y el login web no funciona | Revise `journalctl -u tlania-firstboot`. Cada paso conserva su marcador hasta terminar bien: el siguiente arranque reintenta solo el paso que falló |
| La instalación de módulos de la PBX falló tres veces | Ya no se reintenta al arrancar; el motivo está en el journal. Corrija la causa y borre el contador `/var/lib/tlania-firstboot/installamp-attempts` |
| Durante el primer arranque la consola muestra `PHP Warning: unlink(...roundcubedb_webmail.sh): No such file or directory` | Aviso conocido de esta alfa; el primer arranque continúa y el acceso web funciona |
| En una instalación nueva, el administrador de la PBX pide su propio inicio de sesión en lugar de usar la sesión de la interfaz de Tlania | Problema conocido de esta alfa en instalaciones nuevas desde la ISO; se está corrigiendo. Ver [Límites conocidos](15-limites-conocidos.md) |
| Al teclear mientras no hay un diálogo abierto, las teclas aparecen en la consola | Escriba las contraseñas solo dentro de los diálogos |

## Fuentes

| Dato o comando | Fuente |
|---|---|
| Diálogos en `tty1` antes del login; marcadores; firewall en el mismo paso; reintentos; archivo de respuestas | `tlania-firstboot/README.md:60-77`; `odd/tasks/tlania-distro/phase-02-packaging.md` T2.6 |
| Sin contraseñas predeterminadas (contraseñas probadas y rechazadas) | `docs/installer/results.md:49-50`; `odd/tasks/tlania-distro/phase-09-installer.md` T9.6 |
| Diálogos: MariaDB y `admin` dos veces cada una, idioma de la PBX, controlador SIP; tiempos (~150 s, ~8 min) | `docs/installer/results.md:44-46,51-52` |
| Aviso de consola `Tlania 0.1.0 alpha` e `Interfaz web: https://…/` | `docs/installer/results.md:52-54`; `odd/tasks/tlania-distro/phase-09-installer.md` T9.6 (`tlania-release` e17104e) |
| Certificado autofirmado distinto en cada instalación (4 instalaciones, 4 huellas) | `docs/installer/results.md:55` |
| Login web con la contraseña del primer arranque | `docs/installer/results.md:56` |
| Aviso `PHP Warning: unlink(...)`; teclas visibles en `tty1` | `docs/installer/results.md:93-97` |
| Administrador de la PBX con inicio de sesión propio en instalaciones nuevas | `docs/installer/results.md:81-92` |
| Usos de cada contraseña; caracteres permitidos; `--cli init` con variables de entorno | `tlaniaPBX/docs/modernization/install-el10/06-contrasenas.md:3-24`; `tlania-firstboot/README.md:86,115-116` |
| Hash PBKDF2 y `/etc/tlania.conf` | `install-el10/06-contrasenas.md:47-49`; `tlania-firstboot/README.md:51,55-57` |
| firewalld de AlmaLinux 10 (ssh, cockpit, dhcpv6-client) | `tlaniaPBX/docs/modernization/install-el10/10-firewall.md:88-94` |
| Menú Language | `tlania-framework/framework/menu.xml:37,42` |
| Pruebas en inglés y español | `install-el10/12-pruebas-modulos.md:236-244` |
| Comprobaciones | `install-el10/08-reinicio.md:58-62`; `10-firewall.md:137-138`; `selinux.md:72` |
| Nombres `tlania-*`, `TLANIA_*`, `/etc/tlania.conf`, `inet tlania` | `tlania-distro/rename/map.tsv:36-38,44,72,76-78` (reglas genéricas y entradas persistidas) |

## Marcadores pendientes

Ninguno.
