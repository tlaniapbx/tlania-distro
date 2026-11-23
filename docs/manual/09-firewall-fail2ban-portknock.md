# Firewall, fail2ban y portknock

Tlania protege la central con tres piezas que trabajan juntas: su **firewall** (nftables, tabla
`inet tlania`, servicio `tlania-firewall`), **fail2ban** (banea direcciones que fallan el login) y
**portknock** (abre puertos solo a quien envía la secuencia correcta). El firewall de Tlania es el
único que se carga en el equipo.

## Firewall

El primer arranque lo activa ([Primer arranque](06-primer-arranque.md)). Se administra en
**Seguridad → Cortafuegos → Reglas del Cortafuegos** y **Definir Puertos** (*Security → Firewall →
Firewall Rules* y *Define Ports*). `tlania-firewall.service` vuelve a
cargar las reglas desde la base `/var/www/db/iptables.db` en cada arranque.

Orden de evaluación de la entrada: lista blanca, bloqueos de fail2ban (cortan también las
conexiones ya establecidas), conexiones establecidas, filtrado por país (GeoIP) y las reglas del
administrador. La tabla cubre IPv4 e IPv6.

### Puertos definidos por defecto

| Servicio | Protocolo y puerto |
|---|---|
| SSH | TCP 22 |
| HTTP / HTTPS | TCP 80 / 443 |
| SIP | UDP 5004-5082, TCP 5060 (SIP-TCP), TCP 5061 (SIP-TLS) |
| RTP | UDP 10000-20000 |
| IAX | UDP 4569 (y 5036, IAX1) |
| MGCP | UDP 2727 |
| XMPP | TCP 5222 |
| OpenFire | TCP 9090 |
| Correo | TCP 25, 110, 143, 993, 995 |
| TFTP | UDP 69 (aprovisionamiento de teléfonos) |
| DNS | Respuestas UDP desde el puerto 53 |

**WebRTC y envío de correo autenticado:** en una instalación nueva, las reglas por defecto no abren
TCP 8088-8089 ([WebRTC](13-webrtc.md)) ni TCP 587 ([Correo](11-correo.md)). Si los usa, defina el
puerto en **Definir Puertos** y agregue una regla de entrada que lo acepte en **Reglas del
Cortafuegos**, limitada a las redes que lo necesitan.

**Recomendación:** limite SSH, la web y SIP a las redes que los necesitan (oficinas, proveedor
SIP) en lugar de "cualquier origen".

Una regla nueva se inserta antes del rechazo general de su cadena, así tiene efecto de inmediato.

### Comprobar

```sh
systemctl is-active tlania-firewall      # active
nft list table inet tlania               # la tabla con sus cadenas y conjuntos
```

Una actualización del paquete `tlania-security` recarga el firewall activo sin dejar un hueco;
quitar el paquete (`remove`) borra la tabla `inet tlania`.

## fail2ban

Menú **Seguridad → Fail2Ban** (**Administrador** e **IPs Bloqueadas**; *Admin* y *Banned IPs*). fail2ban viene de Debian con sus valores
por defecto (la jaula `sshd` lee el journal de systemd). Tlania agrega sus jaulas en
`/etc/fail2ban/jail.d/tlania.conf`, todas con la acción `nftables-tlania`, que pone las direcciones
en los conjuntos `f2b_v4` y `f2b_v6` de la tabla `inet tlania`.

| Jaulas de Tlania | Valores por defecto |
|---|---|
| `asterisk`, `asterisk-ami` (log `/var/log/asterisk/messages`), `tlania-gui` (interfaz web), `sshd`, `postfix`, `postfix-sasl`, las jaulas `apache-*` y, si el webmail está instalado, `roundcube-auth` | 5 intentos, baneo de 12 horas (43200 s); `127.0.0.1` y `::1` nunca se banean |

- La interfaz web cambia las jaulas solo a través de un ayudante que valida los valores; el
  archivo lo gestiona `ucf`, así que una actualización conserva sus cambios.
- **Lista blanca:** los teléfonos y equipos de confianza van en **Seguridad → Cortafuegos → Lista
  Blanca** (*White List*); la lista blanca se evalúa antes de los bloqueos de fail2ban. Un teléfono mal configurado
  puede fallar registros y terminar baneado.
- Comprobar la configuración:

```sh
fail2ban-client -t                        # la configuración es válida
```

- Probar un baneo y quitarlo (use una dirección de documentación, no una real):

```sh
fail2ban-client set sshd banip 192.0.2.10
fail2ban-client status sshd               # Banned IP list: 192.0.2.10
fail2ban-client set sshd unbanip 192.0.2.10
```

Justo después de `systemctl restart fail2ban`, `fail2ban-client` puede responder `Failed to access
socket path`: el servidor tarda unos segundos en quedar listo; vuelva a intentarlo.

## Portknock

Menú **Seguridad → Cortafuegos → Interfaces Golpeo de Puertos** y **Usuarios Golpeo de Puertos**
(*Port Knocking Interfaces* y *Port Knocking Users*). Un usuario
autorizado envía su secuencia de golpes y el firewall le abre los puertos configurados durante un
tiempo. El servicio es `tlania-portknock`.

- Elija la interfaz que protege según los nombres de su equipo (`ip link`): en Debian las
  interfaces tienen nombres como `ens18`; el valor `eth0` normalmente no existe.
- Las limpiezas periódicas corren desde `/etc/cron.d/tlania-portknock`.

## GeoIP

**Seguridad → Cortafuegos → GeoIP KEY** y **Mapa GeoIP** (*GeoIP Map*): el filtrado por país carga los países como
conjuntos nftables desde el CSV GeoLite2-Country (`/usr/share/GeoIP/GeoLite2-Country-CSV`), que
necesita una clave gratuita de MaxMind. Sin esos datos las reglas por país se omiten con un aviso y
el resto del firewall carga.
