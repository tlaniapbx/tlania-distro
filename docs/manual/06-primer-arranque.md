# Primer arranque y primer acceso

En el primer arranque, antes de la pantalla de login, Tlania pide dos contraseñas en la consola
(`tty1`) y activa su firewall. No hay contraseñas predeterminadas: hasta completar este paso nadie
puede entrar a la interfaz web.

## Ruta rápida

1. En la consola, escriba la **contraseña de `root` de MariaDB** y luego la del **usuario web
   `admin`**.
2. Espere a que termine: Tlania aplica las contraseñas, reemplaza firewalld por su propio
   firewall e inicia los servicios.
3. En un navegador, abra `https://<servidor>/` (la consola muestra la dirección) y entre con el
   usuario `admin`.
4. Acepte el certificado: es autofirmado, generado en este equipo `<<T9.6>>`. Para un
   certificado válido, ver [WebRTC](13-webrtc.md#certificado).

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

## Fuentes

| Dato o comando | Fuente |
|---|---|
| Diálogos en `tty1` antes del login; marcadores; firewall en el mismo paso; reintentos; archivo de respuestas | `tlania-firstboot/README.md:60-77`; `odd/tasks/tlania-distro/phase-02-packaging.md` T2.6 |
| Sin contraseñas predeterminadas; certificado autofirmado por instalación | `odd/tasks/tlania-distro/phase-09-installer.md` T9.6 |
| URL web en la consola | `tlania-distro/docs/installer/prototypes.md:72` |
| Usos de cada contraseña; caracteres permitidos; `--cli init` con variables de entorno | `tlaniaPBX/docs/modernization/install-el10/06-contrasenas.md:3-24`; `tlania-firstboot/README.md:86,115-116` |
| Hash PBKDF2 y `/etc/tlania.conf` | `install-el10/06-contrasenas.md:47-49`; `tlania-firstboot/README.md:51,55-57` |
| firewalld de AlmaLinux 10 (ssh, cockpit, dhcpv6-client) | `tlaniaPBX/docs/modernization/install-el10/10-firewall.md:88-94` |
| Menú Language | `tlania-framework/framework/menu.xml:37,42` |
| Pruebas en inglés y español | `install-el10/12-pruebas-modulos.md:236-244` |
| Comprobaciones | `install-el10/08-reinicio.md:58-62`; `10-firewall.md:137-138`; `selinux.md:72` |
| Nombres `tlania-*`, `TLANIA_*`, `/etc/tlania.conf`, `inet tlania` | `tlania-distro/rename/map.tsv:36-38,44,72,76-78` (reglas genéricas y entradas persistidas) |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `<<T9.6>>` (certificado autofirmado generado en cada instalación) | T9.6 |
