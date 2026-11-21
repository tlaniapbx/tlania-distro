# Firewall, fail2ban y portknock

Tlania protege la central con tres piezas que trabajan juntas: su **firewall** (nftables, tabla
`inet tlania`, servicio `tlania-firewall`), **fail2ban** (banea direcciones que fallan el login) y
**portknock** (abre puertos solo a quien envía la secuencia correcta). El firewall de Tlania
reemplaza a firewalld: no pueden funcionar a la vez.

## Firewall

El primer arranque lo activa y desactiva firewalld ([Primer arranque](06-primer-arranque.md)). Se
administra en **Security → Firewall → Firewall Rules** y **Define Ports**.

### Reglas por defecto

Aceptan desde cualquier origen: SSH (22), HTTP/HTTPS, SIP UDP 5004-5082, SIP TCP 5060, SIP-TLS
5061, RTP 10000-20000, IAX2 4569, XMPP 5222/5281, WebRTC 8088-8089, correo (25, 110, 143, 993,
995), DNS, TFTP, DHCP, ICMP y las conexiones establecidas; rechazan el resto.

**Recomendación:** limite SSH, la web y SIP a las redes que los necesitan (oficinas, proveedor
SIP) en lugar de "cualquier origen".

Una regla nueva se inserta antes del rechazo general de su cadena, así tiene efecto de inmediato.
Las reglas se vuelven a cargar desde la base en cada arranque.

### Comprobar

```sh
systemctl is-active firewalld tlania-firewall    # inactive active
nft list tables                                   # table inet tlania
sqlite3 -header /var/www/db/iptables.db "select * from filter order by rule_order"
```

### Volver a firewalld (no recomendado)

`fwconfig` no carga las reglas mientras firewalld está activo. Si alguien reactiva firewalld,
desde la red dejan de llegar la web, SIP y RTP; fail2ban se detiene con firewalld (su unidad tiene
`PartOf=firewalld.service`).

## fail2ban

Menú **Security → Fail2Ban** (**Admin**, **Banned IPs**). Los baneos se aplican en el firewall de
Tlania. Jails incluidos, entre otros: `sshd`, `asterisk`, la interfaz web y el webmail
(`roundcube-auth`: 5 intentos, 12 h).

- **Lista blanca:** los teléfonos y equipos de confianza van en **Security → Firewall → White
  List**; la lista blanca se evalúa antes del bloqueo de fail2ban. Un teléfono mal configurado (por
  ejemplo, con un servidor de respaldo que ya no existe) puede fallar registros y terminar baneado.
- Probar un baneo y quitarlo (use una dirección de documentación, no una real):

```sh
fail2ban-client set sshd banip 192.0.2.66
nft list set inet tlania f2b_v4          # contiene 192.0.2.66
fail2ban-client set sshd unbanip 192.0.2.66
```

## Portknock

Menú **Security → Firewall → Port Knocking Interfaces** y **Port Knocking Users**. Un usuario
autorizado envía su secuencia de golpes y el firewall le abre los puertos configurados durante un
tiempo. El servicio es `tlania-portknock`.

- Elija la interfaz que protege según los nombres de su equipo (`ip link`); el valor heredado de
  Issabel es `eth0`, que en AlmaLinux 10 normalmente no existe (las interfaces se llaman `ens18`,
  `enp1s0`...).
- Funciona también en enlaces PPP.

## GeoIP

**Security → Firewall → GeoIP KEY** y **GeoIP Map**: el filtrado por país usa los datos GeoLite2 de
MaxMind, que necesitan una clave gratuita de MaxMind. Sin clave, el temporizador de actualización
queda programado pero no descarga datos. El mapa se calcula en el servidor (el navegador no consulta
servicios externos).

## Fuentes

| Dato o comando | Fuente |
|---|---|
| Firewall, tabla nft, incompatibilidad con firewalld, `PartOf=` | `tlaniaPBX/docs/modernization/install-el10/10-firewall.md:96-103,120-122` |
| Reglas por defecto | `install-el10/10-firewall.md:107-116` |
| Inserción antes del rechazo | `install-el10/12-pruebas-modulos.md:168` |
| Recarga en cada arranque | `install-el10/10-firewall.md:142` |
| Comprobaciones | `install-el10/10-firewall.md:114,137-138` |
| Menús Security | `tlania-security/menu.xml:4-55` |
| `roundcube-auth` | `install-el10/12-pruebas-modulos.md:224-225` |
| Lista blanca antes de fail2ban; teléfono baneado | `install-el10/12-pruebas-modulos.md:191-197` |
| `banip`/`unbanip`, set `f2b_v4` | `tlaniaPBX/docs/modernization/install-el10/selinux.md:60-61` |
| portknock: solo `eth0` por defecto; PPP | `install-el10/12-pruebas-modulos.md:28-29,291` |
| GeoLite2 con clave de MaxMind | `install-el10/12-pruebas-modulos.md:112-113`; `odd/tasks/tlania-distro/phase-02-packaging.md` T2.10 |
| Mapa sin consultas externas | `odd/tasks/tlania-distro/phase-03-external-endpoints.md` T3.8 |
| Nombres `tlania-firewall`, `inet tlania`, `tlania-portknock` | `tlania-distro/rename/map.tsv:72,76,78` |

## Marcadores pendientes

Ninguno.
